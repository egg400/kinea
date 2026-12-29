#!/bin/sh
# Build the Kinea app (src/kinea-app) in the target's build container and put
# it in the overlay tree at build/<target>/out/kinea/bin/kinea:
#   sh scripts/build-kinea-app.sh <target>
set -eu

PROJECT=$(dirname "$(dirname "$(readlink -f "$0")")")
. "$PROJECT/scripts/common.sh"
load_target "${1:-}"

start_container

# Shown in the app and in its bug report info.
PACKAGE_VERSION="$(cat "$PROJECT/packaging/version")-$(cat "$PROJECT/packaging/revision")"

# The container only sees build/<target> (mounted at /build).
rm -rf "$BUILD/src/kinea-app"
cp -r "$PROJECT/src/kinea-app" "$BUILD/src/kinea-app"

podman exec -e PACKAGE_VERSION="$PACKAGE_VERSION" "$CONTAINER" sh -c '
    set -e
    export CCACHE_DIR=/build/ccache
    cmake -S /build/src/kinea-app -B /build/kinea-app-build \
        -DCMAKE_BUILD_TYPE=RelWithDebInfo -DCMAKE_CXX_COMPILER_LAUNCHER=ccache \
        -DCMAKE_POSITION_INDEPENDENT_CODE=ON -DCMAKE_EXE_LINKER_FLAGS=-pie \
        -DKINEA_PACKAGE_VERSION="$PACKAGE_VERSION" >/dev/null
    cmake --build /build/kinea-app-build -j${KINEA_BUILD_JOBS:-6}
'

# The app has to start after a Qt update too (to say why Kinea is paused).
if objdump -p "$BUILD/kinea-app-build/kinea" | grep -q 'PRIVATE_API'; then
    echo "The Kinea app uses Qt's private API, so it would only start with this Qt version." >&2
    exit 1
fi

mkdir -p "$BUILD/out/kinea/bin"
cp "$BUILD/kinea-app-build/kinea" "$BUILD/out/kinea/bin/kinea"
objcopy --strip-debug --strip-unneeded "$BUILD/out/kinea/bin/kinea"
echo "built $BUILD/out/kinea/bin/kinea"
