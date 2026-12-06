#!/bin/sh
# Unpack the stock packages the overlay takes files from, at the exact
# versions in the stamp, into build/stock/<package>/:
# - qml6-module-org-kde-ksvg, plasma-desktoptheme: the QML module files next to
#   the patched KSvg and libplasma plugins (qmldir, qmltypes, QML files);
# - plasma-desktop-data, kubuntu-settings-desktop: the desktop shell package
#   (scripts/build-shell-package.sh).
# Packages already unpacked at the right version are skipped.
set -eu

PROJECT=$(dirname "$(dirname "$(readlink -f "$0")")")
. "$PROJECT/scripts/common.sh"

PACKAGES="qml6-module-org-kde-ksvg plasma-desktoptheme plasma-desktop-data kubuntu-settings-desktop"

start_container
mkdir -p "$PROJECT/build/stock"

for pkg in $PACKAGES; do
    version=$(stamp_version "$pkg")
    dest=$PROJECT/build/stock/$pkg
    if [ "$(cat "$dest/.version" 2>/dev/null)" = "$version" ]; then
        continue
    fi
    echo "fetching $pkg $version"
    rm -rf "$dest"
    podman exec "$CONTAINER" sh -c '
        set -e
        tmp=$(mktemp -d)
        cd "$tmp"
        apt-get download -q "$1=$2" >/dev/null
        dpkg-deb -x ./*.deb "/build/stock/$1"
        rm -rf "$tmp"' sh "$pkg" "$version"
    echo "$version" > "$dest/.version"
done
