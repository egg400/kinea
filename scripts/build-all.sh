#!/bin/sh
# Rebuild everything Kinea ships for one target and package it:
#   sh scripts/build-all.sh <target>        e.g. kubuntu-26.10
# - the patched plugins (plasma-desktop, plasma-workspace, KSvg, libplasma) from
#   build/<target>/src/* (their git trees hold the patch series), copied
#   stripped into build/<target>/out/<part>/ (QML plugins also without their
#   build RUNPATH), with the other files of their QML modules taken from the
#   stock packages;
# - the shell package copy, the org.eggnos.kinea QML module and the Kinea app;
# - the package (scripts/build-deb.sh), with this build and the older ones from
#   the last published package (scripts/older-builds.sh).
# Bump packaging/revision (local test builds) or packaging/version first.
# Needs the build container and source trees from scripts/setup-build.sh.
set -eu

PROJECT=$(dirname "$(dirname "$(readlink -f "$0")")")
. "$PROJECT/scripts/common.sh"
load_target "${1:-}"
OUT=$BUILD/out
start_container

build() { # source package, targets...
    src=$(source_dir "$1")
    shift
    [ -d "$BUILD/src/$src/$CMAKE_BUILD_DIR" ] || {
        echo "build/$TARGET/src/$src is not set up; run scripts/setup-build.sh $TARGET." >&2
        exit 1
    }
    echo "building $src: $*"
    podman exec "$CONTAINER" sh -c "cd /build/src/$src/$CMAKE_BUILD_DIR && CCACHE_DIR=/build/ccache cmake --build . -j${KINEA_BUILD_JOBS:-6} --target $*" >/dev/null
}

build plasma-desktop org.kde.plasma.taskmanager org.kde.panel
build plasma-workspace org.kde.plasma.systemtray org.kde.plasma.digitalclock
build kf6-ksvg corebindingsplugin
build libplasma corebindingsplugin

# Start from an empty output tree, so nothing stale gets packaged.
rm -rf "$OUT"

for p in plasma-desktop:org.kde.plasma.taskmanager plasma-desktop:org.kde.panel \
         plasma-workspace:org.kde.plasma.systemtray plasma-workspace:org.kde.plasma.digitalclock; do
    src=$(source_dir "${p%%:*}")
    name=${p##*:}
    applets=$OUT/${p%%:*}/plugins/plasma/applets
    mkdir -p "$applets"
    cp "$BUILD/src/$src/$CMAKE_BUILD_DIR/bin/plasma/applets/$name.so" "$applets/"
    objcopy --strip-debug --strip-unneeded "$applets/$name.so"
done

# QML plugins: the patched plugin, plus the module's other files (qmldir,
# qmltypes, QML files) exactly as in the stock package.
sh "$PROJECT/scripts/fetch-stock.sh" "$TARGET"
for p in kf6-ksvg:$STOCK_KSVG_QML:org/kde/ksvg libplasma:$STOCK_PLASMA_CORE_QML:org/kde/plasma/core; do
    src=$(source_dir "${p%%:*}")
    rest=${p#*:}
    stock=${rest%%:*}
    dir=${rest#*:}
    module=${p%%:*}/qml/$dir
    mkdir -p "$OUT/$module"
    find "$BUILD/stock/$stock/$QT_QML/$dir" -maxdepth 1 -type f ! -name 'libcorebindingsplugin.so' \
        -exec cp {} "$OUT/$module/" \;
    cp "$BUILD/src/$src/$CMAKE_BUILD_DIR/bin/$dir/libcorebindingsplugin.so" "$OUT/$module/"
    objcopy --strip-debug --strip-unneeded "$OUT/$module/libcorebindingsplugin.so"
    podman exec "$CONTAINER" patchelf --remove-rpath "/build/out/$module/libcorebindingsplugin.so"
done

sh "$PROJECT/scripts/build-shell-package.sh" "$TARGET" >/dev/null
sh "$PROJECT/scripts/build-kinea-qml.sh" "$TARGET" >/dev/null
sh "$PROJECT/scripts/build-kinea-app.sh" "$TARGET" >/dev/null
sh "$PROJECT/scripts/build-$FORMAT.sh" "$TARGET" | tail -1
