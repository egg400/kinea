#!/bin/sh
# Install the Kinea overlay from a staged tree (root/ next to this script,
# laid out like the target filesystem). Run as root:
#   sudo sh install-overlay.sh            install / update
#   sudo sh install-overlay.sh --remove   remove everything it installs
#
# Installs only:
#   /opt/kinea/                                   (replaced as a whole)
#   /usr/share/wayland-sessions/kinea.desktop
#   /etc/xdg/autostart/kinea-notify.desktop
#   /etc/xdg/plasma-workspace/env/kinea-cleanup.sh
#   /usr/share/plasma/desktoptheme/Kinea-{Dark,Light}/   (replaced as a whole)
set -eu

STAGE=$(dirname "$(readlink -f "$0")")
ROOT=$STAGE/root
OUTSIDE_OPT="/usr/share/wayland-sessions/kinea.desktop
/etc/xdg/autostart/kinea-notify.desktop
/etc/xdg/plasma-workspace/env/kinea-cleanup.sh
/usr/share/applications/org.eggnos.Kinea.desktop
/etc/xdg/autostart/org.eggnos.Kinea-firstrun.desktop"

if [ "$(id -u)" -ne 0 ]; then
    echo "Run as root." >&2
    exit 1
fi

if [ "${1:-}" = "--remove" ]; then
    for f in $OUTSIDE_OPT; do rm -f "$f"; done
    rm -rf /opt/kinea /usr/share/plasma/desktoptheme/Kinea-Dark /usr/share/plasma/desktoptheme/Kinea-Light
    echo "REMOVED Kinea overlay"
    exit 0
fi

[ -d "$ROOT/opt/kinea" ] || { echo "No staged tree at $ROOT" >&2; exit 1; }

# Only files under these paths are allowed in the staged tree.
bad=$(cd "$ROOT" && find . -type f | sed 's|^\.||' | while read -r f; do
    case "$f" in
        /opt/kinea/*) ;;
        /usr/share/icons/hicolor/*/apps/org.eggnos.Kinea.png) ;;
        /usr/share/plasma/desktoptheme/Kinea-Dark/*|/usr/share/plasma/desktoptheme/Kinea-Light/*) ;;
        *) echo "$OUTSIDE_OPT" | grep -qxF "$f" || echo "$f" ;;
    esac
done)
if [ -n "$bad" ]; then
    echo "Refusing to install unexpected files:" >&2
    echo "$bad" >&2
    exit 1
fi

# Replace /opt/kinea as a whole so files dropped from the overlay disappear.
rm -rf /opt/kinea /usr/share/plasma/desktoptheme/Kinea-Dark /usr/share/plasma/desktoptheme/Kinea-Light
(cd "$ROOT" && find . -type f) | sed 's|^\./||' | while read -r f; do
    if [ -x "$ROOT/$f" ]; then mode=755; else mode=644; fi
    install -D -o root -g root -m "$mode" "$ROOT/$f" "/$f"
done

echo "== Installed"
find /opt/kinea -type f -exec ls -l {} +
for f in $OUTSIDE_OPT; do ls -l "$f"; done
echo
echo "INSTALL OK"
