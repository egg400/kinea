#!/bin/sh
# Set up everything scripts/build-all.sh needs for one target, from a fresh
# clone:
#   sh scripts/setup-build.sh <target>        e.g. kubuntu-26.10, fedora-45
# 1. the build container kinea-build-<target> (rootless podman, the target's
#    distro release, build/<target>/ mounted at /build), with the build
#    dependencies;
# 2. for every source package in targets/<target>/sources: its source at that
#    exact version, with the distribution's own patches, in
#    build/<target>/src/<package>-<upstream version>/, as a git repository with
#    the distribution's source as the first commit and the series from
#    patches/<package>/<series>/ applied on top, configured like the
#    distribution's package;
# 3. the stock files the overlay copies (scripts/fetch-stock.sh).
# Everything stays inside the container and build/<target>/; nothing is
# installed on this system. Steps that are done already are skipped, so it can
# be run again, e.g. after adding a source package.
#
# Needs podman and git. Settings (environment):
#   KINEA_BUILD_CONTAINER  container name (default kinea-build-<target>)
#   KINEA_BUILD_IMAGE      image for a new container (default: the target's IMAGE)
set -eu

PROJECT=$(dirname "$(dirname "$(readlink -f "$0")")")
. "$PROJECT/scripts/common.sh"
load_target "${1:-}"
IMAGE=${KINEA_BUILD_IMAGE:-$IMAGE}

for tool in podman git; do
    command -v "$tool" >/dev/null || { echo "$tool is needed." >&2; exit 1; }
done

mkdir -p "$BUILD/src" "$BUILD/ccache" "$BUILD/home"

# 1. The container. keep-id: files it writes in build/<target>/ belong to this user.
if ! podman container exists "$CONTAINER"; then
    echo "== creating container $CONTAINER from $IMAGE"
    podman run -d --name "$CONTAINER" --userns=keep-id --security-opt label=disable \
        -v "$BUILD:/build" "$IMAGE" sleep infinity >/dev/null
fi
start_container

sources=$(list_entries "$SOURCES" | awk '{ print $1 }' | tr '\n' ' ')
if ! podman exec "$CONTAINER" test -e /var/lib/kinea-build-ready; then
    echo "== installing build dependencies (takes a while)"
    case $FORMAT in
    deb)
        podman exec -u 0 -e DEBIAN_FRONTEND=noninteractive "$CONTAINER" sh -c '
            set -e
            # Source packages: enable deb-src for every archive entry.
            sed -i "s/^Types: deb$/Types: deb deb-src/" /etc/apt/sources.list.d/ubuntu.sources
            apt-get update -q >/dev/null
            apt-get install -y -q --no-install-recommends \
                build-essential ca-certificates ccache cmake devscripts dpkg-dev \
                extra-cmake-modules fakeroot lintian patchelf pkg-kde-tools quilt appstream \
                qt6-base-dev qt6-declarative-dev libkf6config-dev libkf6coreaddons-dev \
                libkf6i18n-dev libplasma-dev libkirigami-dev kirigami-addons-dev >/dev/null
            apt-get build-dep -y -q $1 >/dev/null
            apt-get clean
            touch /var/lib/kinea-build-ready' sh "$sources"
        ;;
    rpm)
        podman exec -u 0 "$CONTAINER" sh -c '
            set -e
            dnf -y -q install dnf-plugins-core rpm-build git-core ccache rpmdevtools patchelf \
                binutils cpio python3 appstream cmake extra-cmake-modules qt6-qtbase-devel \
                qt6-qtdeclarative-devel kf6-kconfig-devel kf6-kcoreaddons-devel \
                kf6-ki18n-devel libplasma-devel >/dev/null
            touch /var/lib/kinea-build-ready'
        ;;
    esac
fi

# Fedora: download packages of one version into a folder under build/<target>/,
# and check Fedora's signature. An update that is still in testing may not be
# in the test repository yet; then its signed packages come from Fedora's
# build server.
fetch_rpms() { # folder, source package, version, <name>.<architecture or src>...
    podman exec -e HOME=/build/home -w "/build/$1" "$CONTAINER" sh -c '
        source=$2 version=$3
        shift 3
        for package in "$@"; do
            name=${package%.*} arch=${package##*.}
            file=$name-$version.$arch.rpm
            if [ ! -f "$file" ]; then
                case $arch in
                src) dnf download -q --source --enablerepo=updates-testing-source "$name-$version" ;;
                *) dnf download -q --arch "$arch" --enablerepo=updates-testing "$name-$version" ;;
                esac >/dev/null 2>&1
            fi
            for key in $(rpm -q gpg-pubkey --qf "%{version}\n" | grep -oE ".{8}$"); do
                [ ! -f "$file" ] || break
                curl -fsSL --retry 2 -o "$file.part" \
                    "https://kojipkgs.fedoraproject.org/packages/$source/$(echo "$version" | tr - /)/data/signed/$key/$arch/$file" 2>/dev/null \
                    && mv "$file.part" "$file"
            done
            rm -f "$file.part"
            [ -f "$file" ] || { echo "Cannot get $file from Fedora." >&2; exit 1; }
            rpm -K "$file" >/dev/null || { echo "$file is damaged or not signed by Fedora." >&2; exit 1; }
        done' sh "$@"
}

if [ "$FORMAT" = rpm ]; then
    # The source RPMs, at the exact versions, and the build dependencies of each.
    mkdir -p "$BUILD/srpms"
    list_entries "$SOURCES" | while read -r pkg version _series; do
        srpm=$pkg-$version.src.rpm
        [ -f "$BUILD/srpms/$srpm" ] || echo "== fetching $srpm"
        fetch_rpms srpms "$pkg" "$version" "$pkg.src"
        podman exec -u 0 "$CONTAINER" test -e "/var/lib/kinea-build-deps/$srpm" && continue
        podman exec -u 0 "$CONTAINER" sh -c '
            set -e
            dnf -y -q builddep "/build/srpms/$1" >/tmp/dnf.log 2>&1 || { tail -20 /tmp/dnf.log >&2; exit 1; }
            mkdir -p /var/lib/kinea-build-deps
            touch "/var/lib/kinea-build-deps/$1"' sh "$srpm"
    done
    # The plugins link with some of the packages in the stamp. Those the
    # container has in another version get the stamp's, together with the other
    # packages made from the same source.
    list_entries "$STAMP" | while read -r pkg version _rest; do
        have=$(podman exec "$CONTAINER" sh -c 'rpm -q --quiet "$1" && rpm -q --qf "%{VERSION}-%{RELEASE}\n" "$1" | head -1' sh "$pkg") || continue
        [ "$have" != "$version" ] || continue
        srpm=$(podman exec "$CONTAINER" rpm -q --qf '%{SOURCERPM}\n' "$pkg" | head -1)
        source=${srpm%-"$have".src.rpm}
        echo "== updating $source in the container: $have -> $version"
        rm -rf "$BUILD/update"
        mkdir "$BUILD/update"
        fetch_rpms update "$source" "$version" \
            $(podman exec "$CONTAINER" rpm -qa --qf '%{SOURCERPM} %{NAME}.%{ARCH}\n' | awk -v s="$srpm" '$1 == s { print $2 }')
        podman exec -u 0 "$CONTAINER" sh -c '
            dnf -y -q install /build/update/*.rpm >/tmp/dnf.log 2>&1 || { tail -20 /tmp/dnf.log >&2; exit 1; }'
        rm -rf "$BUILD/update"
    done
    podman exec -u 0 "$CONTAINER" dnf clean all >/dev/null
fi

# 2. The source trees. git runs here (with your git identity); unpacking and
# configuring run in the container.
list_entries "$SOURCES" | while read -r pkg version series; do
    src=$(source_dir "$pkg")
    dir=$BUILD/src/$src
    # A tree made from another revision of the distribution's package is moved
    # aside, not deleted: it may hold changes that aren't in patches/ yet.
    if [ -d "$dir/.git" ]; then
        have=$(git -C "$dir" log --format=%s | sed -nE '$s/^(.* )?([^ ]+) \(baseline.*/\2/p')
        if [ -n "$have" ] && [ "$have" != "$version" ]; then
            aside=$pkg-${have#*:}
            [ ! -e "$BUILD/src/$aside" ] || { echo "$src is made from $have, and build/$TARGET/src/$aside exists already; delete one of them." >&2; exit 1; }
            echo "== $src: made from $have, moved to $aside"
            mv "$dir" "$BUILD/src/$aside"
        fi
    fi
    if [ -d "$dir/.git" ]; then
        echo "== $src: there already"
    else
        echo "== $src: fetching $pkg $version"
        rm -rf "$dir"
        case $FORMAT in
        deb)
            podman exec "$CONTAINER" sh -c '
                set -e
                tmp=$(mktemp -d)
                cd "$tmp"
                apt-get source -q --only-source "$1=$2" >/dev/null
                mv "$3" /build/src/
                rm -rf "$tmp"' sh "$pkg" "$version" "$src"
            baseline="$pkg $version (baseline)"
            ;;
        rpm)
            # rpmbuild -bp: the source with the distribution's patches applied.
            podman exec -e HOME=/build/home "$CONTAINER" sh -c '
                set -e
                top=/build/rpmbuild/$1
                rm -rf "$top"
                mkdir -p "$top"
                rpm -i --define "_topdir $top" "/build/srpms/$1-$2.src.rpm" 2>/dev/null
                rpmbuild -bp --nodeps --define "_topdir $top" "$top/SPECS/$1.spec" >"$top/prep.log" 2>&1
                tree=$(find "$top/BUILD" -mindepth 2 -maxdepth 2 -type d ! -name SPECPARTS)
                [ "$(echo "$tree" | wc -l)" = 1 ] || { echo "Cannot find the prepared source of $1." >&2; exit 1; }
                mv "$tree" "/build/src/$3"' sh "$pkg" "$version" "$src"
            baseline="$pkg $version (baseline, the distribution's patches applied)"
            ;;
        esac

        git -C "$dir" init -q -b master
        printf '%s/\n.pc/\nconfigure.log\n' "$CMAKE_BUILD_DIR" >> "$dir/.git/info/exclude"
        git -C "$dir" add -A
        git -C "$dir" commit -q -m "$baseline"
        if ls "$PROJECT/patches/$pkg/$series/"*.patch >/dev/null 2>&1; then
            git -C "$dir" am -q "$PROJECT/patches/$pkg/$series/"*.patch
            echo "   applied $(ls "$PROJECT/patches/$pkg/$series/"*.patch | wc -l) patches (series $series)"
        fi
    fi

    if [ ! -f "$dir/$CMAKE_BUILD_DIR/CMakeCache.txt" ]; then
        echo "   configuring"
        # The output goes to configure.log in the tree; shown when it fails.
        case $FORMAT in
        deb)
            configure="make -f debian/rules override_dh_auto_configure"
            ;;
        rpm)
            # The spec's own %conf and %build sections, expanded, up to the
            # build itself (specs without %conf configure in %build).
            # Without Fedora's package notes (the package's name and version
            # written into each binary): these are not Fedora's builds.
            configure="rpmspec -P --define '_package_note_status 0' /build/rpmbuild/$pkg/SPECS/$pkg.spec 2>/dev/null \
                | awk '/^%(conf|build)[[:space:]]*$/ { on = 1; next } on && /cmake --build|^%install/ { exit } on { print }' > /tmp/configure-$pkg.sh \
                && sh -e /tmp/configure-$pkg.sh"
            ;;
        esac
        podman exec -e HOME=/build/home "$CONTAINER" sh -c "
            cd /build/src/$src
            export CMAKE_C_COMPILER_LAUNCHER=ccache CMAKE_CXX_COMPILER_LAUNCHER=ccache CCACHE_DIR=/build/ccache
            { $configure; } >configure.log 2>&1" || {
            tail -30 "$dir/configure.log" >&2
            echo "Configuring $src failed; the whole output is in build/$TARGET/src/$src/configure.log." >&2
            exit 1
        }
    fi
done

# 3. Stock files.
sh "$PROJECT/scripts/fetch-stock.sh" "$TARGET"

echo "== ready: build with  sh scripts/build-all.sh $TARGET"
