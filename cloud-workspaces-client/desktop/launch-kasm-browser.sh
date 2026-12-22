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
LOG=/run/devnode01/lxde-browser.log
BROWSER=/usr/bin/firefox-esr
PROFILE=/run/devnode01/firefox-profile

mkdir -p "$PROFILE"
chmod 0700 "$PROFILE"
{
  echo "DevNode01 Kasm portal launcher started."
  echo "DISPLAY=$DISPLAY"
  echo "XAUTHORITY=$XAUTHORITY"
  echo "Opening the local Kasm gateway page."
} >> "$LOG"

if [ ! -x "$BROWSER" ]; then
  echo "Firefox ESR executable is missing: $BROWSER" >> "$LOG"
  exit 127
fi

# Verify that this menu-launched process can use the current X11 session.
if ! timeout 10s xset q >/run/devnode01/firefox-x11-probe.log 2>&1; then
  echo "Firefox launch refused: X11 display is not available." >> "$LOG"
  cat /run/devnode01/firefox-x11-probe.log >> "$LOG" 2>&1 || true
  exit 1
fi

# No privileged console writes: this script runs as the ordinary desktop user.
# Firefox is launched only when the user selects the Kasm Workspace menu item.
exec "$BROWSER" --no-remote --new-instance --profile "$PROFILE" \
  --new-window "$GATEWAY_URL" >> "$LOG" 2>&1
