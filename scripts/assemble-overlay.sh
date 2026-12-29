#!/bin/sh
# Assemble the installable overlay tree in build/<target>/stage/root:
#   sh scripts/assemble-overlay.sh <target>
# from the hand-written files in overlay/ (files with @LIBEXEC@ or @FORMAT@ get
# the target's values) and the builds in /opt/kinea/builds/:
# - the new one: the target's stamp and parts, the KWin effects for its KWin
#   version (kwin-effects/shared/ and kwin-effects/<KWIN_SERIES>/) and the
#   built files in build/<target>/out/;
# - the older ones from the last published package (scripts/older-builds.sh).
# Then copy build/<target>/stage/ to a test system and run install-overlay.sh
# there.
set -eu

PROJECT=$(dirname "$(dirname "$(readlink -f "$0")")")
. "$PROJECT/scripts/common.sh"
load_target "${1:-}"
STAGE=$BUILD/stage
ROOT=$STAGE/root

rm -rf "$STAGE"
mkdir -p "$ROOT"
cp -r "$PROJECT/overlay/." "$ROOT/"

grep -rl -e '@LIBEXEC@' -e '@FORMAT@' "$ROOT" | while read -r f; do
    sed -i -e "s|@LIBEXEC@|$LIBEXEC|g" -e "s|@FORMAT@|$FORMAT|g" "$f"
done

# The new build (read by overlay/opt/kinea/bin/kinea-build).
check_parts
BUILDS=$ROOT/opt/kinea/builds
name=$(build_name "$STAMP")
NEW=$BUILDS/$name
mkdir -p "$NEW"
cp "$STAMP" "$PARTS" "$NEW/"
printf 'version %s-%s\ncode %s\n' "$(cat "$PROJECT/packaging/version")" "$(cat "$PROJECT/packaging/revision")" "$(code_id)" > "$NEW/info"
EFFECTS=$NEW/kwin/share/$KWIN_DATA/effects
mkdir -p "$EFFECTS"
cp -r "$PROJECT/kwin-effects/shared/." "$PROJECT/kwin-effects/$KWIN_SERIES/." "$EFFECTS/"
if [ -d "$BUILD/out" ]; then
    cp -r "$BUILD/out/." "$NEW/"
fi

# The older builds, unchanged, with the times of their files.
sh "$PROJECT/scripts/older-builds.sh" "$TARGET"
echo "$name" > "$BUILDS/list"
while read -r older; do
    cp -a "$BUILD/older/$older" "$BUILDS/"
    echo "$older" >> "$BUILDS/list"
done < "$BUILD/older/list"

# Up to 1.3.1, the only build was directly in /opt/kinea. A session that is
# running while the package is updated from there keeps looking in those
# folders, so link them to the build for the same versions.
if [ -f "$BUILD/older/old-layout" ]; then
    B=$BUILDS/$(cat "$BUILD/older/old-layout")
    (cd "$B" && find ./*/plugins ./*/qml ./*/share -type f) | while read -r f; do
        case ${f#./*/} in
        share/*) link=$ROOT/opt/kinea/${f#./*/} ;;
        *) link=$ROOT/opt/kinea/lib/qt6/${f#./*/} ;;
        esac
        mkdir -p "$(dirname "$link")"
        ln -sr "$B/${f#./}" "$link"
    done
fi

cp "$PROJECT/scripts/install-overlay.sh" "$STAGE/"

(cd "$ROOT" && find . -type f | sort)
