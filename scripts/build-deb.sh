#!/bin/sh
# Build the kinea .deb for a target with FORMAT=deb, from overlay/ and
# build/<target>/out/:
#   sh scripts/build-deb.sh <target>
# Version (Eggnos Apps, "Apps built per distro release"):
#   <packaging/version>-<packaging/revision>~<ID><VERSION_ID>, e.g. 1.0.0-1~ubuntu26.10,
# the distro release being the build container's (/etc/os-release). Every
# build that is published is a new app version; packaging/revision only
# counts local test builds of the same version.
# Output: build/<target>/deb/kinea_<version>_amd64.deb
set -eu

PROJECT=$(dirname "$(dirname "$(readlink -f "$0")")")
. "$PROJECT/scripts/common.sh"
load_target "${1:-}"
[ "$FORMAT" = deb ] || { echo "$TARGET is not a .deb target." >&2; exit 1; }
STAGE=$BUILD/stage
OUT=$BUILD/deb

sh "$PROJECT/scripts/assemble-overlay.sh" "$TARGET" >/dev/null
ROOT=$STAGE/root
BUILDS=$ROOT/opt/kinea/builds
NEW=$BUILDS/$(build_name "$STAMP")

check_json "$ROOT"

start_container

app_version=$(cat "$PROJECT/packaging/version")
rev=$(cat "$PROJECT/packaging/revision")
distro=$(podman exec "$CONTAINER" sh -c '. /etc/os-release; echo "$ID$VERSION_ID"')
[ -n "$distro" ] || { echo "Cannot read the build container's distro release." >&2; exit 1; }
VERSION="${app_version}-${rev}~${distro}"

# The new build's stamp must match what its plugins were actually built against.
list_entries "$NEW/stamp" | while read -r pkg want _rest; do
    # A source package Kinea patches: the version of its tree in build/<target>/src.
    if list_entries "$SOURCES" | awk '{ print $1 }' | grep -qxF "$pkg"; then
        src=$(source_dir "$pkg")
        have=$(podman exec "$CONTAINER" dpkg-parsechangelog -l "/build/src/$src/debian/changelog" -S Version 2>/dev/null || true)
    else
        # Otherwise a stock package: installed in the container, or unpacked
        # from the archive (scripts/fetch-stock.sh).
        have=$(podman exec "$CONTAINER" dpkg-query -W -f='${db:Status-Status} ${Version}' "$pkg" 2>/dev/null \
            | sed -n 's/^installed //p')
        [ -n "$have" ] || have=$(cat "$BUILD/stock/$pkg/.version" 2>/dev/null || true)
    fi
    [ -n "$have" ] || continue   # not in the build container (e.g. kwin-data): nothing to compare
    if [ "$have" != "$want" ]; then
        echo "Stamp says $pkg $want, but the build has $have. Update targets/$TARGET/stamp." >&2
        exit 1
    fi
done

# Library dependencies of the new build, computed in the build container and
# kept with it for later packages. Exact-version private-ABI dependencies are
# left out on purpose: they would block stock Qt updates. The version guard
# (stamp) covers them instead.
if [ -d "$BUILD/out" ] && [ -n "$(find "$BUILD/out" -name '*.so')" ]; then
    podman exec "$CONTAINER" sh -c '
        set -e
        T=$(mktemp -d); mkdir "$T/debian"
        printf "Source: kinea\n\nPackage: kinea\nArchitecture: any\n" > "$T/debian/control"
        cd "$T"
        dpkg-shlibdeps -O $(find /build/out \( -name "*.so" -o -path "/build/out/kinea/bin/kinea" \) | sed "s/^/-e/") 2>/dev/null
        rm -rf "$T"' | sed -n 's/^shlibs:Depends=//p' \
        | tr ',' '\n' | sed 's/^ *//' | grep -v -- '-private-abi' > "$NEW/depends"
fi
[ -s "$NEW/depends" ] || { echo "Could not compute library dependencies." >&2; exit 1; }
SHLIBS=$(shared_depends "$BUILDS" | paste -sd, | sed 's/,/, /g')
[ -n "$SHLIBS" ] || { echo "The builds have no library dependencies in common." >&2; exit 1; }

PKG=$OUT/kinea_${VERSION}_amd64
rm -rf "${PKG:?}" "${PKG:?}.deb"
mkdir -p "$PKG"
cp -a "$ROOT/." "$PKG/"

# Documentation required by Debian policy.
mkdir -p "$PKG/usr/share/doc/kinea"
cp "$PROJECT/packaging/copyright" "$PKG/usr/share/doc/kinea/copyright"
gzip -9n -c "$PROJECT/packaging/changelog" > "$PKG/usr/share/doc/kinea/changelog.Debian.gz"

install_metainfo "$PKG" "/build/deb/kinea_${VERSION}_amd64" "$app_version"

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

# Eggnos Apps' setup scripts (from the staff portal's Apps -> Packaging, kept
# unchanged): on install they add the Eggnos Apps repository, its key and the
# suite for this distro release (kept in step by an apt update hook), and
# remove them with the last Eggnos app.
for script in postinst postrm; do
    [ -f "$PROJECT/packaging/eggnos/deb/$script" ] || {
        echo "packaging/eggnos/deb/$script is missing (Eggnos Apps setup script)." >&2
        exit 1
    }
    install -m 755 "$PROJECT/packaging/eggnos/deb/$script" "$PKG/DEBIAN/$script"
done

dpkg-deb --root-owner-group -Zxz --build "$PKG" "$PKG.deb" >/dev/null
rm -rf "${PKG:?}"
echo "$PKG.deb"
