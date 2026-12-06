#!/bin/sh
# Rebuild everything Kinea ships and package it:
# - the patched plugins (plasma-desktop, plasma-workspace, KSvg, libplasma) from
#   build/src/* (their git trees hold the patch series), copied stripped into
#   build/out (QML plugins also without their build RUNPATH), with the other
#   files of their QML modules taken from the stock packages;
# - the shell package copy, the org.eggnos.kinea QML module and the Kinea app;
# - the .deb (scripts/build-deb.sh).
# Bump packaging/revision (local test builds) or packaging/version first.
# Needs the build container and source trees from scripts/setup-build.sh.
set -eu

PROJECT=$(dirname "$(dirname "$(readlink -f "$0")")")
. "$PROJECT/scripts/common.sh"
OUT=$PROJECT/build/out
start_container

build() { # source package, targets...
    src=$(source_dir "$1")
    shift
    [ -d "$PROJECT/build/src/$src/obj-x86_64-linux-gnu" ] || {
        echo "build/src/$src is not set up; run scripts/setup-build.sh." >&2
        exit 1
    }
    echo "building $src: $*"
    podman exec "$CONTAINER" sh -c "cd /build/src/$src/obj-x86_64-linux-gnu && CCACHE_DIR=/build/ccache cmake --build . -j${KINEA_BUILD_JOBS:-6} --target $*" >/dev/null
}

build plasma-desktop org.kde.plasma.taskmanager org.kde.panel
build plasma-workspace org.kde.plasma.systemtray org.kde.plasma.digitalclock
build kf6-ksvg corebindingsplugin
build libplasma corebindingsplugin

# Start from an empty output tree, so nothing stale gets packaged.
rm -rf "$OUT"

mkdir -p "$OUT/lib/qt6/plugins/plasma/applets"
for p in plasma-desktop:org.kde.plasma.taskmanager plasma-desktop:org.kde.panel \
         plasma-workspace:org.kde.plasma.systemtray plasma-workspace:org.kde.plasma.digitalclock; do
    src=$(source_dir "${p%%:*}")
    name=${p##*:}
    cp "$PROJECT/build/src/$src/obj-x86_64-linux-gnu/bin/plasma/applets/$name.so" "$OUT/lib/qt6/plugins/plasma/applets/"
    objcopy --strip-debug --strip-unneeded "$OUT/lib/qt6/plugins/plasma/applets/$name.so"
done

# QML plugins: the patched plugin, plus the module's other files (qmldir,
# qmltypes, QML files) exactly as in the stock package.
sh "$PROJECT/scripts/fetch-stock.sh"
QMLDIR=usr/lib/x86_64-linux-gnu/qt6/qml
for p in kf6-ksvg:qml6-module-org-kde-ksvg:org/kde/ksvg libplasma:plasma-desktoptheme:org/kde/plasma/core; do
    src=$(source_dir "${p%%:*}")
    rest=${p#*:}
    stock=${rest%%:*}
    dir=${rest#*:}
    mkdir -p "$OUT/lib/qt6/qml/$dir"
    find "$PROJECT/build/stock/$stock/$QMLDIR/$dir" -maxdepth 1 -type f ! -name 'libcorebindingsplugin.so' \
        -exec cp {} "$OUT/lib/qt6/qml/$dir/" \;
    cp "$PROJECT/build/src/$src/obj-x86_64-linux-gnu/bin/$dir/libcorebindingsplugin.so" "$OUT/lib/qt6/qml/$dir/"
    objcopy --strip-debug --strip-unneeded "$OUT/lib/qt6/qml/$dir/libcorebindingsplugin.so"
    podman exec "$CONTAINER" patchelf --remove-rpath "/build/out/lib/qt6/qml/$dir/libcorebindingsplugin.so"
done

sh "$PROJECT/scripts/build-shell-package.sh" >/dev/null
sh "$PROJECT/scripts/build-kinea-qml.sh" >/dev/null
sh "$PROJECT/scripts/build-kinea-app.sh" >/dev/null
sh "$PROJECT/scripts/build-deb.sh" | tail -1
