# Shared settings and helpers for the build scripts (sourced, not run).
# Expects PROJECT to be set to the project root.
#
# Every script builds for one target, a distribution release with its own
# folder in targets/ (e.g. targets/kubuntu-26.10/). load_target reads its
# target.conf and sets:
#   TARGET      the target's name
#   TDIR        targets/<target>
#   BUILD       build/<target>, the build container's /build
#   CONTAINER   the build container (kinea-build-<target>)
#   SOURCES     targets/<target>/sources
#   STAMP       targets/<target>/stamp
#   PARTS       targets/<target>/parts

# Load a target, or list the targets and exit if it is missing or unknown.
load_target() { # target
    TARGET=${1:-}
    TDIR=$PROJECT/targets/$TARGET
    if [ -z "$TARGET" ] || [ ! -f "$TDIR/target.conf" ]; then
        [ -z "$TARGET" ] || echo "Unknown target: $TARGET" >&2
        echo "Give a target: $(cd "$PROJECT/targets" && ls -d */ | tr -d / | paste -sd' ' -)" >&2
        exit 1
    fi
    . "$TDIR/target.conf"
    BUILD=$PROJECT/build/$TARGET
    CONTAINER=${KINEA_BUILD_CONTAINER:-kinea-build-$TARGET}
    SOURCES=$TDIR/sources
    STAMP=$TDIR/stamp
    PARTS=$TDIR/parts
}

# Lines of a "<name> <version> ..." list file, without comments and blank lines.
list_entries() { # file
    grep -vE '^\s*(#|$)' "$1"
}

# Version of a source package in the target's sources.
source_version() { # source package
    v=$(list_entries "$SOURCES" | awk -v p="$1" '$1 == p { print $2 }')
    [ -n "$v" ] || { echo "$1 is not in $SOURCES" >&2; return 1; }
    echo "$v"
}

# Patch series of a source package: patches/<package>/<series>/.
source_series() { # source package
    s=$(list_entries "$SOURCES" | awk -v p="$1" '$1 == p { print $3 }')
    [ -n "$s" ] || { echo "$1 has no series in $SOURCES" >&2; return 1; }
    echo "$s"
}

# Folder of a source package under build/<target>/src:
# <package>-<upstream version>, the version without epoch and revision.
source_dir() { # source package
    v=$(source_version "$1") || return 1
    v=${v#*:}
    echo "$1-${v%-*}"
}

# Version of a stock binary package in the stamp.
stamp_version() { # binary package
    v=$(list_entries "$STAMP" | awk -v p="$1" '$1 == p { print $2 }')
    [ -n "$v" ] || { echo "$1 is not in the stamp" >&2; return 1; }
    echo "$v"
}

# Name of a build's folder in /opt/kinea/builds: its Plasma version and a
# fingerprint of the versions in its stamp. So builds for other versions never
# share a folder, and a new build for the same versions replaces the old one.
build_name() { # stamp
    plasma=$(list_entries "$1" | awk '$1 == "plasma-desktop" { print $2 }')
    plasma=${plasma#*:}
    [ -n "$plasma" ] || { echo "plasma-desktop is not in $1" >&2; return 1; }
    echo "${plasma%-*}-$(list_entries "$1" | awk '{ print $1, $2 }' | LC_ALL=C sort | sha256sum | cut -c1-7)"
}

# Fingerprint of the code a build holds: the lines the target's patches change,
# the org.eggnos.kinea module, the KWin effects and the parts. Only builds with
# the same one are combined (see overlay/opt/kinea/bin/kinea-build). Left out is
# what changes without the code: comments, build files, and the context lines
# of the patches, which rebasing onto the next Plasma version changes.
code_id() {
    (
        cd "$PROJECT"
        {
            list_entries "$SOURCES" | while read -r pkg _version series; do
                for p in "patches/$pkg/$series"/*.patch; do
                    [ -f "$p" ] || continue
                    echo "$pkg ${p##*/}"
                    grep -a '^[+-]' "$p" | grep -avE '^(\+\+\+|---) '
                done
            done
            find src/kinea-qml kwin-effects/shared "kwin-effects/$KWIN_SERIES" -type f ! -name CMakeLists.txt \
                | LC_ALL=C sort | while read -r f; do echo "$f"; cat "$f"; done
        } | grep -avE '^[+-]?[[:space:]]*//'
        list_entries "$PARTS"
    ) | sha256sum | cut -c1-12
}

# Every package in the stamp has to belong to a part, and the other way round.
check_parts() {
    list_entries "$PARTS" | awk '{ for (i = 2; i <= NF; i++) print $i }' | sort -u > "$BUILD/.parts"
    list_entries "$STAMP" | awk '{ print $1 }' | sort -u | cmp -s - "$BUILD/.parts" || {
        echo "The packages in targets/$TARGET/parts and targets/$TARGET/stamp are not the same." >&2
        exit 1
    }
    rm -f "$BUILD/.parts"
}

# Library dependencies of a package with several builds, from the "depends"
# file of each: those of the oldest build, as far as every build has them. So
# the package also installs where the newest versions aren't out yet. What only
# some builds need, the stock packages in those builds' stamps bring along.
shared_depends() { # folder of the builds
    awk -v builds="$(wc -l < "$1/list")" '
        { library = $1; sub(/\(.*/, "", library) }
        !((FILENAME, library) in seen) { seen[FILENAME, library] = 1; count[library]++ }
        FILENAME != file { file = FILENAME; lines = 0 }
        { line[++lines] = $0; name[lines] = library }
        END {
            for (i = 1; i <= lines; i++) if (count[name[i]] == builds) print line[i]
            for (library in count) if (count[library] < builds) print "only some builds need " library | "sort >&2"
        }' $(sed "s|.*|$1/&/depends|" "$1/list")
}

start_container() {
    podman start "$CONTAINER" >/dev/null 2>&1 || {
        echo "Cannot start the build container $CONTAINER; create it with scripts/setup-build.sh $TARGET." >&2
        exit 1
    }
}

# KWin/KPackage reject metadata.json with JSON errors (e.g. trailing commas)
# and silently fall back to the stock copy, so check strictly.
check_json() { # folder
    find "$1" -name '*.json' -print0 | xargs -0 -r -n1 python3 -c '
import json, sys
try:
    json.load(open(sys.argv[1]))
except Exception as e:
    sys.exit("Invalid JSON in %s: %s" % (sys.argv[1], e))
'
}

# Software center file: the release's file from the staff portal (Apps ->
# release -> Software center file), kept unchanged. Each release has its own,
# listing that release's changelog, so it must name this version. Copies it
# into the package tree and validates it in the build container.
install_metainfo() { # package tree, its path in the container, app version
    metainfo=$PROJECT/packaging/eggnos/org.eggnos.Kinea.metainfo.xml
    [ -f "$metainfo" ] || { echo "packaging/eggnos/org.eggnos.Kinea.metainfo.xml is missing (Software center file)." >&2; exit 1; }
    newest=$(sed -n 's/.*<release version="\([^"]*\)".*/\1/p' "$metainfo" | head -1)
    if [ "$newest" != "$3" ]; then
        echo "The Software center file is for release ${newest:-?}, not $3; get this release's file from the staff portal." >&2
        exit 1
    fi
    launcher=$(sed -n 's/.*<launchable type="desktop-id">\([^<]*\)<.*/\1/p' "$metainfo")
    [ -f "$1/usr/share/applications/$launcher" ] || {
        echo "The Software center file's launcher ($launcher) is not in the package." >&2
        exit 1
    }
    mkdir -p "$1/usr/share/metainfo"
    cp "$metainfo" "$1/usr/share/metainfo/"
    podman exec "$CONTAINER" appstreamcli validate --no-net --explain \
        "$2/usr/share/metainfo/org.eggnos.Kinea.metainfo.xml" >&2 || {
        echo "The Software center file does not validate." >&2
        exit 1
    }
}
