#!/bin/sh
# Build the overlay copy of the desktop shell package in build/out/share/.
#
# Plasma finds a shell package as a whole folder (the first
# plasma/shells/org.kde.plasma.desktop in XDG_DATA_DIRS), so the overlay
# cannot hold just the changed file: it holds a full copy of the installed
# package (plasma-desktop-data plus files other packages add to it, e.g.
# kubuntu-settings-desktop), with our shell-package patches applied.
# Both packages are in the stamp, so an update switches the overlay off; the
# copy is made from those exact versions (scripts/fetch-stock.sh).
set -eu

PROJECT=$(dirname "$(dirname "$(readlink -f "$0")")")
SHELL_PATH=usr/share/plasma/shells/org.kde.plasma.desktop
DEST=$PROJECT/build/out/share/plasma/shells/org.kde.plasma.desktop

# The stock files, at the versions in the stamp.
sh "$PROJECT/scripts/fetch-stock.sh"

rm -rf "$DEST"
mkdir -p "$DEST"
for pkg in plasma-desktop-data kubuntu-settings-desktop; do
    cp -r "$PROJECT/build/stock/$pkg/$SHELL_PATH/." "$DEST/"
done

# plasma-desktop patches that touch the shell package (desktoppackage/...).
# The patches use a/desktoppackage/contents/..., the copy has contents/...
for p in "$PROJECT"/patches/plasma-desktop/*.patch; do
    grep -q '^+++ b/desktoppackage/' "$p" || continue
    patch -s -p2 -d "$DEST" --no-backup-if-mismatch < "$p"
    echo "applied $(basename "$p")"
done
