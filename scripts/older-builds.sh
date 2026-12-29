#!/bin/sh
# Get the older builds for the next package:
#   sh scripts/older-builds.sh <target>
# A package holds up to MAX_BUILDS builds of Kinea. Only the one for the
# newest package versions is compiled. The others are taken unchanged from the
# last published package (targets/<target>/published), so people who don't have
# the newest Plasma yet, or whose distribution hasn't released it, keep a build
# that fits. The build that the new one replaces (the same versions) is left
# out, and so are the oldest ones beyond MAX_BUILDS.
# Result: build/<target>/older/<build>/ and build/<target>/older/list, newest
# first; and for a published package up to 1.3.1 the name of its build in
# build/<target>/older/old-layout.
#
# The published package is looked for in build/<target>/<format>/ and
# build/<target>/published/, else downloaded from Kinea's releases. Settings
# (environment):
#   KINEA_OLDER_BUILDS=no  leave the older builds out, for a package that is
#                          only used on an up-to-date system
#   KINEA_RELEASES_URL     where to download from
set -eu

PROJECT=$(dirname "$(dirname "$(readlink -f "$0")")")
. "$PROJECT/scripts/common.sh"
load_target "${1:-}"
MAX_BUILDS=3
DEST=$BUILD/older
RELEASES=${KINEA_RELEASES_URL:-https://github.com/egg400/kinea/releases/download}

rm -rf "$DEST"
mkdir -p "$DEST"
: > "$DEST/list"
[ "${KINEA_OLDER_BUILDS:-yes}" != no ] || exit 0

# File name, SHA-256 and (up to 1.3.1) the code fingerprint of the package.
# A new target has none yet.
[ -f "$TDIR/published" ] || exit 0
read -r file sha256 code <<END
$(list_entries "$TDIR/published")
END
[ -n "$file" ] || exit 0
version=$(echo "$file" | sed -nE 's/^kinea[_-]([0-9.]+-[0-9]+)[.~].*/\1/p')
[ -n "$version" ] && [ -n "$sha256" ] || { echo "targets/$TARGET/published: cannot read \"$file\"." >&2; exit 1; }

package=$FORMAT/$file
[ -f "$BUILD/$package" ] || package=published/$file
if [ ! -f "$BUILD/$package" ]; then
    echo "downloading $file" >&2
    mkdir -p "$BUILD/published"
    # GitHub writes a "~" in a file name as ".".
    curl -fsSL --retry 2 -o "$BUILD/$package.part" "$RELEASES/v${version%-*}/$(echo "$file" | tr '~' '.')" || {
        echo "Cannot download $file. Put it in build/$TARGET/published/, or set KINEA_OLDER_BUILDS=no to build without older builds." >&2
        exit 1
    }
    mv "$BUILD/$package.part" "$BUILD/$package"
fi
echo "$sha256  $BUILD/$package" | sha256sum -c --quiet - >&2 || {
    echo "build/$TARGET/$package is not the published package." >&2
    exit 1
}

# Unpack it, with the times of its files.
start_container
mkdir "$DEST/.unpacked"
case $FORMAT in
deb) podman exec "$CONTAINER" dpkg-deb -x "/build/$package" /build/older/.unpacked ;;
rpm) podman exec -w /build/older/.unpacked "$CONTAINER" sh -c 'rpm2cpio "$1" | cpio -idm --quiet' sh "/build/$package" ;;
esac
K=$DEST/.unpacked/opt/kinea

# Packages up to 1.3.1 hold one build, directly in /opt/kinea, without a
# fingerprint of its code. Give it the layout of the others.
if [ ! -d "$K/builds" ]; then
    [ -n "$code" ] || { echo "targets/$TARGET/published: $file needs its code fingerprint." >&2; exit 1; }
    name=$(build_name "$K/stamp")
    B=$K/builds/$name
    mkdir -p "$B"
    echo "$name" > "$K/builds/list"
    echo "$name" > "$DEST/old-layout"
    mv "$K/stamp" "$B/"
    cp "$PARTS" "$B/"
    printf 'version %s\ncode %s\n' "$version" "$code" > "$B/info"
    for move in lib/qt6/plugins/plasma/applets/org.kde.plasma.taskmanager.so:plasma-desktop/plugins/plasma/applets \
                lib/qt6/plugins/plasma/applets/org.kde.panel.so:plasma-desktop/plugins/plasma/applets \
                lib/qt6/plugins/plasma/applets/org.kde.plasma.systemtray.so:plasma-workspace/plugins/plasma/applets \
                lib/qt6/plugins/plasma/applets/org.kde.plasma.digitalclock.so:plasma-workspace/plugins/plasma/applets \
                lib/qt6/qml/org/kde/ksvg:kf6-ksvg/qml/org/kde lib/qt6/qml/org/kde/plasma:libplasma/qml/org/kde \
                lib/qt6/qml/org/eggnos:kinea/qml/org bin/kinea:kinea/bin \
                share/plasma:plasma-desktop/share "share/$KWIN_DATA:kwin/share"; do
        mkdir -p "$B/${move#*:}"
        mv "$K/${move%%:*}" "$B/${move#*:}/"
    done
    left=$(find "$K/lib" "$K/share" -type f)
    [ -z "$left" ] || { echo "$file has files that belong to no part: $left" >&2; exit 1; }
    # Its library dependencies, from the package: everything that is not in
    # the package's own list.
    case $FORMAT in
    deb)
        podman exec "$CONTAINER" dpkg-deb -f "/build/$package" Depends | tr ',' '\n' | sed 's/^ *//' > "$DEST/.depends"
        sed -n 's/^Depends: //p' "$PROJECT/packaging/control.in" | tr ',' '\n' | sed 's/^ *//' | grep -vxFf - "$DEST/.depends" > "$B/depends"
        ;;
    rpm)
        podman exec "$CONTAINER" rpm -qp --nosignature --requires "/build/$package" > "$DEST/.depends"
        grep -E '\.so[.0-9]*\(|^rtld\(' "$DEST/.depends" | LC_ALL=C sort -u > "$B/depends"
        ;;
    esac
fi

# Take the builds the package has room for.
new=$(build_name "$STAMP")
new_code=$(code_id)
room=$((MAX_BUILDS - 1))
while read -r name; do
    [ "$name" != "$new" ] || { echo "older builds: $name (Kinea $(sed -n 's/^version //p' "$K/builds/$name/info")) is replaced by the new build" >&2; continue; }
    [ "$room" -gt 0 ] || { echo "older builds: no room for $name" >&2; continue; }
    [ "$(build_name "$K/builds/$name/stamp")" = "$name" ] || { echo "$file: the build $name has another stamp." >&2; exit 1; }
    mv "$K/builds/$name" "$DEST/"
    echo "$name" >> "$DEST/list"
    room=$((room - 1))
    note=""
    grep -qxF "code $new_code" "$DEST/$name/info" || note="; Kinea's code has changed since, so its parts are not combined with the new build's"
    echo "older builds: $name (Kinea $(sed -n 's/^version //p' "$DEST/$name/info"))$note" >&2
done < "$K/builds/list"
rm -rf "$DEST/.unpacked" "$DEST/.depends"
