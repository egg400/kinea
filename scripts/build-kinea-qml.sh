#!/bin/sh
# Build Kinea's settings QML module (src/kinea-qml, URI org.eggnos.kinea) in
# the target's build container and put it in the overlay tree at
# build/<target>/out/lib/qt6/qml/org/eggnos/kinea/:
#   sh scripts/build-kinea-qml.sh <target>
set -eu

PROJECT=$(dirname "$(dirname "$(readlink -f "$0")")")
. "$PROJECT/scripts/common.sh"
load_target "${1:-}"
OUT=$BUILD/out/lib/qt6/qml/org/eggnos/kinea

start_container

# The container only sees build/<target> (mounted at /build).
rm -rf "$BUILD/src/kinea-qml"
cp -r "$PROJECT/src/kinea-qml" "$BUILD/src/kinea-qml"

podman exec "$CONTAINER" sh -c '
    set -e
    export CCACHE_DIR=/build/ccache
    cmake -S /build/src/kinea-qml -B /build/kinea-qml-build \
        -DCMAKE_BUILD_TYPE=RelWithDebInfo -DCMAKE_CXX_COMPILER_LAUNCHER=ccache >/dev/null
    cmake --build /build/kinea-qml-build -j${KINEA_BUILD_JOBS:-6}
'

mkdir -p "$OUT"
SRC=$BUILD/kinea-qml-build/qml/org/eggnos/kinea
cp "$SRC/libkineaplugin.so" "$SRC/kineaplugin.qmltypes" "$SRC/qmldir" "$OUT/"
objcopy --strip-debug --strip-unneeded "$OUT/libkineaplugin.so"
echo "built $OUT"
