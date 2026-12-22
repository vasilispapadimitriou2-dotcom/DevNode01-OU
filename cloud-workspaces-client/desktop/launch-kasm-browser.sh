#!/bin/sh
set -eu
PATH=/usr/local/bin:/usr/bin:/bin:/usr/local/sbin:/usr/sbin:/sbin
export PATH DISPLAY=${DISPLAY:-:0}
export HOME=/home/devnode USER=devnode LOGNAME=devnode
export XDG_RUNTIME_DIR=/run/user/1000
export DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus
export XDG_CURRENT_DESKTOP=LXDE DESKTOP_SESSION=LXDE
GATEWAY_URL="file:///usr/share/devnode01/gateway/index.html"
LOG=/run/devnode01/lxde-browser.log
BROWSER=/usr/bin/firefox-esr
echo "Waiting for LXDE window manager, panel and desktop..." > "$LOG"
attempt=0
while [ "$attempt" -lt 60 ]; do
  if wmctrl -m >/run/devnode01/wm-check.log 2>&1 && \
     pgrep -u devnode -x lxpanel >/dev/null 2>&1 && \
     pgrep -u devnode -x pcmanfm >/dev/null 2>&1; then
    echo "DEVNODE01_LXDE_COMPONENTS_OK" > /dev/console
    break
  fi
  sleep 1
  attempt=$((attempt + 1))
done
if [ "$attempt" -ge 60 ]; then
  echo "DEVNODE01_LXDE_FAILED: panel/desktop/window manager did not start" > /dev/console
  cat /run/devnode01/wm-check.log > /dev/console 2>/dev/null || true
  pgrep -a -u devnode > /run/devnode01/lxde-processes.log 2>&1 || true
  cat /run/devnode01/lxde-processes.log > /dev/console 2>/dev/null || true
  exit 1
fi
if [ ! -x "$BROWSER" ]; then
  echo "DEVNODE01_BROWSER_MISSING: $BROWSER" > /dev/console
  exit 127
fi
echo "DEVNODE01_BROWSER_STARTING: $BROWSER" > /dev/console
"$BROWSER" --no-remote --profile /run/devnode01/firefox-profile \
  --new-window "$GATEWAY_URL" >> "$LOG" 2>&1 &
browser_pid=$!
attempt=0
while [ "$attempt" -lt 90 ]; do
  if wmctrl -lx 2>/dev/null | grep -qi firefox; then
    wmctrl -r :ACTIVE: -b add,maximized_vert,maximized_horz >/dev/null 2>&1 || true
    : > /run/devnode01/desktop-session-ready
    echo "DEVNODE01_BROWSER_WINDOW_OK" > /dev/console
    break
  fi
  sleep 1
  attempt=$((attempt + 1))
done
if [ "$attempt" -ge 90 ]; then
  echo "DEVNODE01_BROWSER_WINDOW_FAILED: Firefox did not create an X11 window" > /dev/console
  cat "$LOG" > /dev/console 2>/dev/null || true
  wmctrl -lx > /dev/console 2>&1 || true
  exit 1
fi
while wmctrl -lx 2>/dev/null | grep -qi firefox; do sleep 5; done
wait "$browser_pid" 2>/dev/null || true
