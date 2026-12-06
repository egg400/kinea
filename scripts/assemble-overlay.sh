#!/bin/sh
# Assemble the installable overlay tree in build/<target>/stage/root:
#   sh scripts/assemble-overlay.sh <target>
# from the hand-written files in overlay/, the target's stamp, the KWin
# effects for its KWin version (kwin-effects/shared/ and
# kwin-effects/<KWIN_SERIES>/) and the built files in build/<target>/out/.
# Files with @LIBEXEC@ or @FORMAT@ get the target's values. Then copy
# build/<target>/stage/ to a test system and run install-overlay.sh there.
set -eu

PROJECT=$(dirname "$(dirname "$(readlink -f "$0")")")
. "$PROJECT/scripts/common.sh"
load_target "${1:-}"
STAGE=$BUILD/stage
ROOT=$STAGE/root

rm -rf "$STAGE"
mkdir -p "$ROOT/opt/kinea"
cp -r "$PROJECT/overlay/." "$ROOT/"
cp "$STAMP" "$ROOT/opt/kinea/stamp"

EFFECTS=$ROOT/opt/kinea/share/$KWIN_DATA/effects
mkdir -p "$EFFECTS"
cp -r "$PROJECT/kwin-effects/shared/." "$PROJECT/kwin-effects/$KWIN_SERIES/." "$EFFECTS/"

grep -rl -e '@LIBEXEC@' -e '@FORMAT@' "$ROOT" | while read -r f; do
    sed -i -e "s|@LIBEXEC@|$LIBEXEC|g" -e "s|@FORMAT@|$FORMAT|g" "$f"
done

if [ -d "$BUILD/out" ]; then
    cp -r "$BUILD/out/." "$ROOT/opt/kinea/"
fi
cp "$PROJECT/scripts/install-overlay.sh" "$STAGE/"

(cd "$ROOT" && find . -type f | sort)
