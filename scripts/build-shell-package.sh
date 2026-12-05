#!/bin/sh
# Build the overlay copy of the desktop shell package in build/out/share/.
#
# Plasma finds a shell package as a whole folder (the first
# plasma/shells/org.kde.plasma.desktop in XDG_DATA_DIRS), so the overlay
# cannot hold just the changed file: it holds a full copy of the installed
# package (plasma-desktop-data plus files other packages add to it, e.g.
# kubuntu-settings-desktop), with our shell-package patches applied.
# Both packages are in the stamp, so an update switches the overlay off.
set -eu

PROJECT=$(dirname "$(dirname "$(readlink -f "$0")")")
SRC=/usr/share/plasma/shells/org.kde.plasma.desktop
DEST=$PROJECT/build/out/share/plasma/shells/org.kde.plasma.desktop
STAMP=$PROJECT/overlay/opt/kinea/stamp

# The copy must come from the exact versions in the stamp.
for pkg in plasma-desktop-data kubuntu-settings-desktop; do
    want=$(awk -v p="$pkg" '$1 == p { print $2 }' "$STAMP")
    have=$(dpkg-query -W -f='${Version}' "$pkg" 2>/dev/null || echo not-installed)
    if [ "$want" != "$have" ]; then
        echo "Stamp says $pkg $want, but this machine has $have." >&2
        exit 1
    fi
done

rm -rf "$DEST"
mkdir -p "$(dirname "$DEST")"
cp -r "$SRC" "$DEST"

# plasma-desktop patches that touch the shell package (desktoppackage/...).
# The patches use a/desktoppackage/contents/..., the copy has contents/...
for p in "$PROJECT"/patches/plasma-desktop/*.patch; do
    grep -q '^+++ b/desktoppackage/' "$p" || continue
    patch -s -p2 -d "$DEST" --no-backup-if-mismatch < "$p"
    echo "applied $(basename "$p")"
done
