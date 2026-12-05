#!/bin/sh
# Build the Kinea app (src/kinea-app) in the build container and put it in the
# overlay tree at build/out/bin/kinea.
set -eu

PROJECT=$(dirname "$(dirname "$(readlink -f "$0")")")
CONTAINER=${KINEA_BUILD_CONTAINER:-kinea-build}

podman start "$CONTAINER" >/dev/null

# Shown in the app and in its bug report info.
PACKAGE_VERSION="$(cat "$PROJECT/packaging/version")-$(cat "$PROJECT/packaging/revision")"

# The container only sees build/ (mounted at /build).
rm -rf "$PROJECT/build/src/kinea-app"
cp -r "$PROJECT/src/kinea-app" "$PROJECT/build/src/kinea-app"

podman exec -e PACKAGE_VERSION="$PACKAGE_VERSION" "$CONTAINER" sh -c '
    set -e
    export CCACHE_DIR=/build/ccache
    cmake -S /build/src/kinea-app -B /build/kinea-app-build \
        -DCMAKE_BUILD_TYPE=RelWithDebInfo -DCMAKE_CXX_COMPILER_LAUNCHER=ccache \
        -DKINEA_PACKAGE_VERSION="$PACKAGE_VERSION" >/dev/null
    cmake --build /build/kinea-app-build -j6
'

mkdir -p "$PROJECT/build/out/bin"
cp "$PROJECT/build/kinea-app-build/kinea" "$PROJECT/build/out/bin/kinea"
objcopy --strip-debug --strip-unneeded "$PROJECT/build/out/bin/kinea"
echo "built $PROJECT/build/out/bin/kinea"
