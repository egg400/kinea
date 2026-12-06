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
        # The source RPMs, at the exact versions (their build dependencies
        # are installed from them).
        podman exec -u 0 "$CONTAINER" dnf -y -q install dnf-plugins-core >/dev/null
        list_entries "$SOURCES" | while read -r pkg version _series; do
            ls "$BUILD/srpms/$pkg-$version".src.rpm >/dev/null 2>&1 && continue
            mkdir -p "$BUILD/srpms"
            podman exec -e HOME=/build/home -w /build/srpms "$CONTAINER" \
                dnf download -q --source "$pkg-$version" >/dev/null
        done
        podman exec -u 0 "$CONTAINER" sh -c '
            set -e
            rpm -K /build/srpms/*.src.rpm >/dev/null
            dnf -y -q install rpm-build git-core ccache rpmdevtools patchelf binutils cpio \
                python3 appstream cmake extra-cmake-modules qt6-qtbase-devel \
                qt6-qtdeclarative-devel kf6-kconfig-devel kf6-kcoreaddons-devel \
                kf6-ki18n-devel libplasma-devel >/dev/null
            dnf -y -q builddep /build/srpms/*.src.rpm >/dev/null
            dnf clean all >/dev/null
            touch /var/lib/kinea-build-ready'
        ;;
    esac
fi

# 2. The source trees. git runs here (with your git identity); unpacking and
# configuring run in the container.
list_entries "$SOURCES" | while read -r pkg version series; do
    src=$(source_dir "$pkg")
    dir=$BUILD/src/$src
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
            # The spec's own %build section, expanded, up to the build itself.
            # Without Fedora's package notes (the package's name and version
            # written into each binary): these are not Fedora's builds.
            configure="rpmspec -P --define '_package_note_status 0' /build/rpmbuild/$pkg/SPECS/$pkg.spec 2>/dev/null \
                | sed -n '/^%build/,/^%install/p' | sed '1d' \
                | awk '/cmake --build|^%install/ { exit } { print }' > /tmp/configure-$pkg.sh \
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
