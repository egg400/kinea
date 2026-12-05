#!/bin/sh
# Build the kinea .deb from overlay/ + build/out/.
# Version (Eggnos Apps, "Apps built per distro release"):
#   <packaging/version>-<packaging/revision>~<ID><VERSION_ID>, e.g. 0.1.0-1~ubuntu26.10,
# the distro release being the build container's (/etc/os-release). Every
# build that is published is a new app version; packaging/revision only
# counts local test builds of the same version.
# Output: build/deb/kinea_<version>_amd64.deb
set -eu

PROJECT=$(dirname "$(dirname "$(readlink -f "$0")")")
STAGE=$PROJECT/build/stage
OUT=$PROJECT/build/deb

sh "$PROJECT/scripts/assemble-overlay.sh" >/dev/null
ROOT=$STAGE/root

# KWin/KPackage reject metadata.json with JSON errors (e.g. trailing commas)
# and silently fall back to the stock copy, so check strictly.
find "$ROOT" -name '*.json' -print0 | xargs -0 -r -n1 python3 -c '
import json, sys
try:
    json.load(open(sys.argv[1]))
except Exception as e:
    sys.exit("Invalid JSON in %s: %s" % (sys.argv[1], e))
'

CONTAINER=${KINEA_BUILD_CONTAINER:-kinea-build}
# The container stops when this PC restarts; start it (no-op if running).
podman start "$CONTAINER" >/dev/null || { echo "Cannot start build container $CONTAINER." >&2; exit 1; }

app_version=$(cat "$PROJECT/packaging/version")
rev=$(cat "$PROJECT/packaging/revision")
distro=$(podman exec "$CONTAINER" sh -c '. /etc/os-release; echo "$ID$VERSION_ID"')
[ -n "$distro" ] || { echo "Cannot read the build container's distro release." >&2; exit 1; }
VERSION="${app_version}-${rev}~${distro}"

# The stamp must match what the plugins were actually built against.
grep -vE '^\s*(#|$)' "$ROOT/opt/kinea/stamp" | while read -r pkg want; do
    # Installed in the container (a library), or built from source there (plasma-desktop)?
    have=$(podman exec "$CONTAINER" dpkg-query -W -f='${db:Status-Status} ${Version}' "$pkg" 2>/dev/null \
        | sed -n 's/^installed //p')
    if [ -z "$have" ]; then
        have=$(podman exec "$CONTAINER" sh -c "for d in /build/src/$pkg-*/; do [ -f \"\$d/debian/control\" ] && grep -qx 'Source: $pkg' \"\$d/debian/control\" && dpkg-parsechangelog -l \"\$d/debian/changelog\" -S Version && break; done; true" 2>/dev/null)
    fi
    [ -n "$have" ] || continue   # not in the build container (e.g. kwin-data): nothing to compare
    if [ "$have" != "$want" ]; then
        echo "Stamp says $pkg $want, but the build container has $have. Update overlay/opt/kinea/stamp." >&2
        exit 1
    fi
done

# Library dependencies of the built plugins, computed in the build container.
# Exact-version private-ABI dependencies are left out on purpose: they would
# block stock Qt updates. The version guard (stamp) covers them instead.
SHLIBS=""
if [ -d "$PROJECT/build/out" ] && [ -n "$(find "$PROJECT/build/out" -name '*.so')" ]; then
    SHLIBS=$(podman exec "$CONTAINER" sh -c '
        set -e
        T=$(mktemp -d); mkdir "$T/debian"
        printf "Source: kinea\n\nPackage: kinea\nArchitecture: any\n" > "$T/debian/control"
        cd "$T"
        dpkg-shlibdeps -O $(find /build/out \( -name "*.so" -o -path "/build/out/bin/kinea" \) | sed "s/^/-e/") 2>/dev/null
        rm -rf "$T"' | sed -n 's/^shlibs:Depends=//p' \
        | tr ',' '\n' | sed 's/^ *//' | grep -v -- '-private-abi' | paste -sd, | sed 's/,/, /g')
fi
[ -n "$SHLIBS" ] || { echo "Could not compute library dependencies." >&2; exit 1; }

PKG=$OUT/kinea_${VERSION}_amd64
rm -rf "${PKG:?}" "${PKG:?}.deb"
mkdir -p "$PKG"
cp -r "$ROOT/." "$PKG/"

# Documentation required by Debian policy.
mkdir -p "$PKG/usr/share/doc/kinea"
cp "$PROJECT/packaging/copyright" "$PKG/usr/share/doc/kinea/copyright"
gzip -9n -c "$PROJECT/packaging/changelog" > "$PKG/usr/share/doc/kinea/changelog.gz"

# Normalise permissions: executables 755, everything else 644, dirs 755.
find "$PKG" -type d -exec chmod 755 {} +
find "$PKG" -type f -exec sh -c 'for f; do if [ -x "$f" ]; then chmod 755 "$f"; else chmod 644 "$f"; fi; done' sh {} +
# Plugins don't need the executable bit.
find "$PKG" -type f -name '*.so' -exec chmod 644 {} +

mkdir -p "$PKG/DEBIAN"
size=$(du -sk --exclude=DEBIAN "$PKG" | cut -f1)
sed -e "s/@VERSION@/$VERSION/" -e "s/@SIZE@/$size/" -e "s/@SHLIBS@/$SHLIBS/" "$PROJECT/packaging/control.in" > "$PKG/DEBIAN/control"

# Everything under /etc is a conffile (Debian policy).
(cd "$PKG" && find etc -type f | sed 's|^|/|' | sort) > "$PKG/DEBIAN/conffiles"
(cd "$PKG" && find . -path ./DEBIAN -prune -o -type f -print | sed 's|^\./||' | sort | xargs md5sum) > "$PKG/DEBIAN/md5sums"
chmod 644 "$PKG/DEBIAN/control" "$PKG/DEBIAN/conffiles" "$PKG/DEBIAN/md5sums"

dpkg-deb --root-owner-group -Zxz --build "$PKG" "$PKG.deb" >/dev/null
rm -rf "${PKG:?}"
echo "$PKG.deb"
