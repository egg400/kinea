#!/bin/sh
# Build the kinea RPM for a target with FORMAT=rpm, from overlay/ and
# build/<target>/out/:
#   sh scripts/build-rpm.sh <target>
# Version (Eggnos Apps, "Apps built per distro release"):
#   <packaging/version>-<packaging/revision><dist>, e.g. 1.0.0-1.fc45,
# the dist tag being the build container's (%{dist}). Every build that is
# published is a new app version; packaging/revision only counts local test
# builds of the same version.
# Output: build/<target>/rpm/kinea-<version>.x86_64.rpm
set -eu

PROJECT=$(dirname "$(dirname "$(readlink -f "$0")")")
. "$PROJECT/scripts/common.sh"
load_target "${1:-}"
[ "$FORMAT" = rpm ] || { echo "$TARGET is not an RPM target." >&2; exit 1; }
OUT=$BUILD/rpm
WORK=$BUILD/rpmbuild-kinea
PKG=$BUILD/rpmroot

sh "$PROJECT/scripts/assemble-overlay.sh" "$TARGET" >/dev/null
ROOT=$BUILD/stage/root
check_json "$ROOT"

start_container

app_version=$(cat "$PROJECT/packaging/version")
rev=$(cat "$PROJECT/packaging/revision")
dist=$(podman exec "$CONTAINER" rpm --eval '%{?dist}')
[ -n "$dist" ] || { echo "Cannot read the build container's dist tag." >&2; exit 1; }

# The stamp must match what the plugins were actually built against.
list_entries "$ROOT/opt/kinea/stamp" | while read -r pkg want; do
    if list_entries "$SOURCES" | awk '{ print $1 }' | grep -qxF "$pkg"; then
        # A source package Kinea patches: the version its tree was prepared from.
        have=$(source_version "$pkg")
    else
        # Otherwise a stock package: installed in the container, or unpacked
        # from the repository (scripts/fetch-stock.sh).
        have=$(podman exec "$CONTAINER" sh -c 'rpm -q --quiet "$1" && rpm -q --qf "%{VERSION}-%{RELEASE}\n" "$1"' sh "$pkg" \
            | sort -u | paste -sd' ' -)
        [ -n "$have" ] || have=$(cat "$BUILD/stock/$pkg/.version" 2>/dev/null || true)
    fi
    [ -n "$have" ] || continue   # not in the build container (e.g. kwin-common): nothing to compare
    if [ "$have" != "$want" ]; then
        echo "Stamp says $pkg $want, but the build has $have. Update targets/$TARGET/stamp." >&2
        exit 1
    fi
done

rm -rf "$PKG" "$WORK"
mkdir -p "$PKG" "$WORK" "$OUT"
cp -r "$ROOT/." "$PKG/"
install_metainfo "$PKG" /build/rpmroot "$app_version"

# Normalise permissions: executables 755, everything else 644, dirs 755.
find "$PKG" -type d -exec chmod 755 {} +
find "$PKG" -type f -exec sh -c 'for f; do if [ -x "$f" ]; then chmod 755 "$f"; else chmod 644 "$f"; fi; done' sh {} +
# Plugins don't need the executable bit.
find "$PKG" -type f -name '*.so' -exec chmod 644 {} +

# The file list: Kinea's own folders as a whole, files under /etc as
# configuration, everything else file by file.
(
    cd "$PKG"
    echo /opt/kinea
    for d in usr/share/plasma/desktoptheme/*; do echo "/$d"; done
    find . -type f ! -path './opt/kinea/*' ! -path './usr/share/plasma/desktoptheme/*' | sed 's|^\.||' | sort \
        | sed 's|^/etc/|%config(noreplace) /etc/|'
) > "$WORK/files.list"
cp "$PROJECT/packaging/copyright" "$WORK/copyright"

# Eggnos Apps' scriptlets (from the staff portal's Apps -> Packaging, kept
# unchanged): on install they add the Eggnos Apps repository, its key and the
# tree for this Fedora release, and remove them with the last Eggnos app.
for script in post postun; do
    [ -f "$PROJECT/packaging/eggnos/rpm/$script" ] || {
        echo "packaging/eggnos/rpm/$script is missing (Eggnos Apps setup script)." >&2
        exit 1
    }
done

# The spec, with the changelog converted from packaging/changelog (Debian
# format) to RPM's: "* <date> <maintainer> - <version>" and its items.
python3 - "$PROJECT" "$app_version" "$rev" > "$WORK/kinea.spec" <<'EOF'
import email.utils, re, sys
project, version, revision = sys.argv[1:4]
read = lambda p: open(project + '/' + p).read()
entries, entry = [], None
for line in read('packaging/changelog').splitlines():
    head = re.match(r'^kinea \(([^)~]+)', line)
    if head:
        entry = {'version': head.group(1), 'items': []}
        entries.append(entry)
    elif line.startswith('  * ') or line.startswith('    '):
        if line.startswith('  * '):
            entry['items'].append(line[4:])
        else:
            entry['items'][-1] += ' ' + line.strip()
    elif line.startswith(' -- '):
        who, when = line[4:].split('  ', 1)
        date = email.utils.parsedate_to_datetime(when)
        entry['head'] = '* %s %s - %s' % (date.strftime('%a %b %d %Y'), who, entry['version'])
changelog = '\n\n'.join(e['head'] + '\n' + '\n'.join('- ' + i for i in e['items']) for e in entries)
spec = read('packaging/kinea.spec.in')
for key, value in (('@VERSION@', version), ('@REVISION@', revision), ('@CHANGELOG@', changelog),
                   ('@POST@', read('packaging/eggnos/rpm/post').rstrip('\n')),
                   ('@POSTUN@', read('packaging/eggnos/rpm/postun').rstrip('\n'))):
    spec = spec.replace(key, value)
sys.stdout.write(spec)
EOF

podman exec -e HOME=/build/home "$CONTAINER" rpmbuild -bb --quiet \
    --define "_topdir /build/rpmbuild-kinea" \
    --define "kinea_root /build/rpmroot" \
    --define "kinea_files /build/rpmbuild-kinea/files.list" \
    --define "kinea_copyright /build/rpmbuild-kinea/copyright" \
    /build/rpmbuild-kinea/kinea.spec >"$WORK/rpmbuild.log" 2>&1 || {
    tail -30 "$WORK/rpmbuild.log" >&2
    echo "rpmbuild failed; the whole output is in build/$TARGET/rpmbuild-kinea/rpmbuild.log." >&2
    exit 1
}

RPM=kinea-$app_version-$rev$dist.x86_64.rpm
cp "$WORK/RPMS/x86_64/$RPM" "$OUT/$RPM"
rm -rf "$PKG"
echo "$OUT/$RPM"
