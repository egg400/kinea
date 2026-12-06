#!/bin/sh
# Unpack the stock packages the overlay takes files from, at the exact
# versions in the stamp, into build/<target>/stock/<package>/:
#   sh scripts/fetch-stock.sh <target>
# - STOCK_KSVG_QML, STOCK_PLASMA_CORE_QML: the QML module files next to the
#   patched KSvg and libplasma plugins (qmldir, qmltypes, QML files);
# - SHELL_PACKAGES: the desktop shell package (scripts/build-shell-package.sh).
# Packages already unpacked at the right version are skipped.
set -eu

PROJECT=$(dirname "$(dirname "$(readlink -f "$0")")")
. "$PROJECT/scripts/common.sh"
load_target "${1:-}"

PACKAGES=$(printf '%s\n' $STOCK_KSVG_QML $STOCK_PLASMA_CORE_QML $SHELL_PACKAGES | awk '!seen[$0]++')

start_container
mkdir -p "$BUILD/stock"

for pkg in $PACKAGES; do
    version=$(stamp_version "$pkg")
    dest=$BUILD/stock/$pkg
    if [ "$(cat "$dest/.version" 2>/dev/null)" = "$version" ]; then
        continue
    fi
    echo "fetching $pkg $version"
    rm -rf "$dest"
    case $FORMAT in
    deb)
        podman exec "$CONTAINER" sh -c '
            set -e
            tmp=$(mktemp -d)
            cd "$tmp"
            apt-get download -q "$1=$2" >/dev/null
            dpkg-deb -x ./*.deb "/build/stock/$1"
            rm -rf "$tmp"' sh "$pkg" "$version"
        ;;
    rpm)
        podman exec -e HOME=/build/home "$CONTAINER" sh -c '
            set -e
            tmp=$(mktemp -d)
            cd "$tmp"
            dnf download -q --arch "$(rpm --eval %_arch)" --arch noarch "$1-$2" >/dev/null
            mkdir -p "/build/stock/$1"
            rpm2cpio ./*.rpm | (cd "/build/stock/$1" && cpio -idm --quiet)
            rm -rf "$tmp"' sh "$pkg" "$version"
        ;;
    esac
    echo "$version" > "$dest/.version"
done
