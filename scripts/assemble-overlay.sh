#!/bin/sh
# Assemble the installable overlay tree in build/stage/root from the
# hand-written files in overlay/ plus the built plugins in build/out/.
# Then copy build/stage/ to the target and run install-overlay.sh there.
set -eu

PROJECT=$(dirname "$(dirname "$(readlink -f "$0")")")
STAGE=$PROJECT/build/stage

rm -rf "$STAGE"
mkdir -p "$STAGE/root/opt/kinea"
cp -r "$PROJECT/overlay/." "$STAGE/root/"
if [ -d "$PROJECT/build/out" ]; then
    cp -r "$PROJECT/build/out/." "$STAGE/root/opt/kinea/"
fi
cp "$PROJECT/scripts/install-overlay.sh" "$STAGE/"

(cd "$STAGE/root" && find . -type f | sort)
