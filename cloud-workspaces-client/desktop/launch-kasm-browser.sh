#!/bin/sh
set -eu
PATH=/usr/local/bin:/usr/bin:/bin:/usr/local/sbin:/usr/sbin:/sbin
export PATH DISPLAY=${DISPLAY:-:0}
export HOME=/home/devnode USER=devnode LOGNAME=devnode
XAUTHORITY=${XAUTHORITY:-/run/devnode01/Xauthority}
export XAUTHORITY
export XDG_RUNTIME_DIR=/run/user/1000
export DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus
export XDG_CURRENT_DESKTOP=LXDE DESKTOP_SESSION=LXDE XDG_SESSION_TYPE=x11
export MOZ_ENABLE_WAYLAND=0
export GDK_BACKEND=x11

GATEWAY_URL="file:///usr/share/devnode01/gateway/index.html"
DEVNODE01_PORTAL_URL="https://devnode01.papadimitriou.pro"
WORKSPACES_PORTAL_URL="https://workspaces.devnode01.eu"
TARGET_URL="${1:-$GATEWAY_URL}"
LOG=/run/devnode01/lxde-browser.log
BROWSER=/usr/bin/firefox-esr
PROFILE=/run/devnode01/firefox-profile

case "$TARGET_URL" in
  "$GATEWAY_URL"|"$DEVNODE01_PORTAL_URL"|"$WORKSPACES_PORTAL_URL") ;;
  *) echo "Rejected unconfigured portal URL: $TARGET_URL" >> "$LOG"; exit 64 ;;
esac

mkdir -p "$PROFILE"
chmod 0700 "$PROFILE"
{
  echo "DevNode01 portal launcher started."
  echo "DISPLAY=$DISPLAY"
  echo "XAUTHORITY=$XAUTHORITY"
  echo "Opening: $TARGET_URL"
} >> "$LOG"

if [ ! -x "$BROWSER" ]; then
  echo "Firefox ESR executable is missing: $BROWSER" >> "$LOG"
  exit 127
fi
if ! timeout 10s xset q >/run/devnode01/firefox-x11-probe.log 2>&1; then
  echo "Firefox launch refused: X11 display is not available." >> "$LOG"
  cat /run/devnode01/firefox-x11-probe.log >> "$LOG" 2>&1 || true
  exit 1
fi

# Firefox is launched only after a manual selection from the desktop/menu.
exec "$BROWSER" --no-remote --new-instance --profile "$PROFILE" \
  --new-window "$TARGET_URL" >> "$LOG" 2>&1
