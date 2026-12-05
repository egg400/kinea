#!/bin/sh
# Build Kinea's settings QML module (src/kinea-qml, URI org.eggnos.kinea) in
# the build container and put it in the overlay tree at
# build/out/lib/qt6/qml/org/eggnos/kinea/.
set -eu

PROJECT=$(dirname "$(dirname "$(readlink -f "$0")")")
CONTAINER=${KINEA_BUILD_CONTAINER:-kinea-build}
OUT=$PROJECT/build/out/lib/qt6/qml/org/eggnos/kinea

podman start "$CONTAINER" >/dev/null

# The container only sees build/ (mounted at /build).
rm -rf "$PROJECT/build/src/kinea-qml"
cp -r "$PROJECT/src/kinea-qml" "$PROJECT/build/src/kinea-qml"

podman exec "$CONTAINER" sh -c '
    set -e
    export CCACHE_DIR=/build/ccache
    cmake -S /build/src/kinea-qml -B /build/kinea-qml-build \
        -DCMAKE_BUILD_TYPE=RelWithDebInfo -DCMAKE_CXX_COMPILER_LAUNCHER=ccache >/dev/null
    cmake --build /build/kinea-qml-build -j6
'

mkdir -p "$OUT"
SRC=$PROJECT/build/kinea-qml-build/qml/org/eggnos/kinea
cp "$SRC/libkineaplugin.so" "$SRC/kineaplugin.qmltypes" "$SRC/qmldir" "$OUT/"
objcopy --strip-debug --strip-unneeded "$OUT/libkineaplugin.so"
echo "built $OUT"
