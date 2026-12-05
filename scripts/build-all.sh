#!/bin/sh
# Rebuild everything Kinea ships and package it:
# - the patched plugins (plasma-desktop, plasma-workspace, KSvg, libplasma) from
#   build/src/* (their git trees hold the patch series), copied stripped into
#   build/out (QML plugins also without their build RUNPATH);
# - the shell package copy, the org.eggnos.kinea QML module and the Kinea app;
# - the .deb (scripts/build-deb.sh).
# Bump packaging/revision (local test builds) or packaging/version first.
set -eu

PROJECT=$(dirname "$(dirname "$(readlink -f "$0")")")
CONTAINER=${KINEA_BUILD_CONTAINER:-kinea-build}
OUT=$PROJECT/build/out
podman start "$CONTAINER" >/dev/null

build() { # source dir, targets...
    src=$1
    shift
    echo "building $src: $*"
    podman exec "$CONTAINER" sh -c "cd /build/src/$src/obj-x86_64-linux-gnu && CCACHE_DIR=/build/ccache cmake --build . -j6 --target $*" >/dev/null
}

build plasma-desktop-6.7.5 org.kde.plasma.taskmanager org.kde.panel
build plasma-workspace-6.7.5 org.kde.plasma.systemtray org.kde.plasma.digitalclock
build kf6-ksvg-6.29.0 corebindingsplugin
build libplasma-6.7.5 corebindingsplugin

mkdir -p "$OUT/lib/qt6/plugins/plasma/applets"
for p in plasma-desktop-6.7.5:org.kde.plasma.taskmanager plasma-desktop-6.7.5:org.kde.panel \
         plasma-workspace-6.7.5:org.kde.plasma.systemtray plasma-workspace-6.7.5:org.kde.plasma.digitalclock; do
    src=${p%%:*}
    name=${p##*:}
    cp "$PROJECT/build/src/$src/obj-x86_64-linux-gnu/bin/plasma/applets/$name.so" "$OUT/lib/qt6/plugins/plasma/applets/"
    objcopy --strip-debug --strip-unneeded "$OUT/lib/qt6/plugins/plasma/applets/$name.so"
done

# QML plugins: the qmldir/qmltypes/QML files in build/out stay as they are
# (copied once from the installed modules); only the plugin is replaced.
for p in kf6-ksvg-6.29.0:org/kde/ksvg libplasma-6.7.5:org/kde/plasma/core; do
    src=${p%%:*}
    dir=${p##*:}
    cp "$PROJECT/build/src/$src/obj-x86_64-linux-gnu/bin/$dir/libcorebindingsplugin.so" "$OUT/lib/qt6/qml/$dir/"
    objcopy --strip-debug --strip-unneeded "$OUT/lib/qt6/qml/$dir/libcorebindingsplugin.so"
    podman exec "$CONTAINER" patchelf --remove-rpath "/build/out/lib/qt6/qml/$dir/libcorebindingsplugin.so"
done

sh "$PROJECT/scripts/build-shell-package.sh" >/dev/null
sh "$PROJECT/scripts/build-kinea-qml.sh" >/dev/null
sh "$PROJECT/scripts/build-kinea-app.sh" >/dev/null
sh "$PROJECT/scripts/build-deb.sh" | tail -1
