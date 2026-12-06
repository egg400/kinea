#!/bin/sh
# Set up everything scripts/build-all.sh needs, from a fresh clone:
# 1. the build container (rootless podman, the target distro release, this
#    project's build/ mounted at /build), with the build dependencies;
# 2. for every source package in packaging/sources: its source at that exact
#    version in build/src/<package>-<upstream version>/, as a git repository
#    with the unpacked source as the first commit and the series from
#    patches/<package>/ applied on top, configured like the distro package;
# 3. the stock files the overlay copies (scripts/fetch-stock.sh).
# Everything stays inside the container and build/; nothing is installed on
# this system. Steps that are done already are skipped, so it can be run
# again, e.g. after adding a source package.
#
# Needs podman and git. Settings (environment):
#   KINEA_BUILD_CONTAINER  container name (default kinea-build)
#   KINEA_BUILD_IMAGE      image for a new container (default ubuntu:26.10)
set -eu

PROJECT=$(dirname "$(dirname "$(readlink -f "$0")")")
. "$PROJECT/scripts/common.sh"
IMAGE=${KINEA_BUILD_IMAGE:-docker.io/library/ubuntu:26.10}

for tool in podman git; do
    command -v "$tool" >/dev/null || { echo "$tool is needed." >&2; exit 1; }
done

mkdir -p "$PROJECT/build/src" "$PROJECT/build/ccache"

# 1. The container. keep-id: files it writes in build/ belong to this user.
if ! podman container exists "$CONTAINER"; then
    echo "== creating container $CONTAINER from $IMAGE"
    podman run -d --name "$CONTAINER" --userns=keep-id --security-opt label=disable \
        -v "$PROJECT/build:/build" "$IMAGE" sleep infinity >/dev/null
fi
start_container

if ! podman exec "$CONTAINER" test -e /var/lib/kinea-build-ready; then
    echo "== installing build dependencies (takes a while)"
    sources=$(list_entries "$SOURCES" | awk '{ print $1 }' | tr '\n' ' ')
    podman exec -u 0 -e DEBIAN_FRONTEND=noninteractive "$CONTAINER" sh -c '
        set -e
        # Source packages: enable deb-src for every archive entry.
        sed -i "s/^Types: deb$/Types: deb deb-src/" /etc/apt/sources.list.d/ubuntu.sources
        apt-get update -q >/dev/null
        apt-get install -y -q --no-install-recommends \
            build-essential ca-certificates ccache cmake devscripts dpkg-dev \
            extra-cmake-modules fakeroot lintian patchelf pkg-kde-tools quilt \
            qt6-base-dev qt6-declarative-dev libkf6config-dev libkf6coreaddons-dev \
            libkf6i18n-dev libplasma-dev libkirigami-dev kirigami-addons-dev >/dev/null
        apt-get build-dep -y -q $1 >/dev/null
        apt-get clean
        touch /var/lib/kinea-build-ready' sh "$sources"
fi

# 2. The source trees. git runs here (with your git identity); unpacking and
# configuring run in the container.
list_entries "$SOURCES" | while read -r pkg version; do
    src=$(source_dir "$pkg")
    dir=$PROJECT/build/src/$src
    if [ -d "$dir/.git" ]; then
        echo "== $src: there already"
    else
        echo "== $src: fetching $pkg $version"
        rm -rf "$dir"
        podman exec "$CONTAINER" sh -c '
            set -e
            tmp=$(mktemp -d)
            cd "$tmp"
            apt-get source -q --only-source "$1=$2" >/dev/null
            mv "$3" /build/src/
            rm -rf "$tmp"' sh "$pkg" "$version" "$src"

        git -C "$dir" init -q -b master
        printf 'obj-x86_64-linux-gnu/\n.pc/\nconfigure.log\n' >> "$dir/.git/info/exclude"
        git -C "$dir" add -A
        git -C "$dir" commit -q -m "$pkg $version (baseline)"
        if ls "$PROJECT/patches/$pkg/"*.patch >/dev/null 2>&1; then
            git -C "$dir" am -q "$PROJECT/patches/$pkg/"*.patch
            echo "   applied $(ls "$PROJECT/patches/$pkg/"*.patch | wc -l) patches"
        fi
    fi

    if [ ! -f "$dir/obj-x86_64-linux-gnu/CMakeCache.txt" ]; then
        echo "   configuring"
        # The output goes to configure.log in the tree; shown when it fails.
        podman exec "$CONTAINER" sh -c "
            cd /build/src/$src
            CMAKE_CXX_COMPILER_LAUNCHER=ccache CCACHE_DIR=/build/ccache \
                make -f debian/rules override_dh_auto_configure >configure.log 2>&1" || {
            tail -30 "$dir/configure.log" >&2
            echo "Configuring $src failed; the whole output is in build/src/$src/configure.log." >&2
            exit 1
        }
    fi
done

# 3. Stock files.
sh "$PROJECT/scripts/fetch-stock.sh"

echo "== ready: build with  bash scripts/build-all.sh"
