#!/bin/sh
set -eu
PATH=/usr/local/bin:/usr/bin:/bin:/usr/local/sbin:/usr/sbin:/sbin
export PATH DISPLAY=QQ{DISPLAY:-:0}
export HOME=/home/devnode USER=devnode LOGNAME=devnode
export XDG_RUNTIME_DIR=/run/user/1000
export DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus
export XDG_CURRENT_DESKTOP=LXDE DESKTOP_SESSION=LXDE XDG_SESSION_TYPE=x11
export MOZ_ENABLE_WAYLAND=0
export GDK_BACKEND=x11

GATEWAY_URL="file:///usr/share/devnode01/gateway/index.html"
LOG=/run/devnode01/lxde-browser.log
WINDOWS_LOG=/run/devnode01/firefox-windows.log
BROWSER=/usr/bin/firefox-esr
PROFILE=/run/devnode01/firefox-profile

{
  echo "DevNode01 Kasm browser supervisor started."
  echo "DISPLAY=$DISPLAY"
  echo "XAUTHORITY=$XAUTHORITY"
  echo "Waiting for verified LXDE desktop..."
} > "$LOG"

if [ ! -x "$BROWSER" ]; then
  echo "DEVNODE01_BROWSER_MISSING: $BROWSER" > /dev/console
  exit 127
fi
if [ ! -d "$PROFILE" ]; then
  mkdir -p "$PROFILE"
fi
chmod 0700 "$PROFILE"

# Independent defensive check: do not start Firefox on an absent WM/session.
if ! timeout 5s wmctrl -m >/run/devnode01/wm-check-browser.log 2>&1 \
  || ! grep -q '^Name: Openbox' /run/devnode01/wm-check-browser.log; then
  echo "DEVNODE01_BROWSER_FAILED: Openbox is not available" > /dev/console
  cat /run/devnode01/wm-check-browser.log > /dev/console 2>/dev/null || true
  exit 1
fi
if ! timeout 5s pgrep -u devnode -f '(^|/)lxpanel([[:space:]]|$)' >/dev/null 2>&1 \
  || ! timeout 5s pgrep -u devnode -f '(^|/)pcmanfm([[:space:]]|$)' >/dev/null 2>&1; then
  echo "DEVNODE01_BROWSER_FAILED: LXDE panel or desktop process is missing" > /dev/console
  ps -u devnode -o pid,comm,args > /dev/console 2>&1 || true
  exit 1
fi

echo "DEVNODE01_BROWSER_STARTING: $BROWSER" > /dev/console
echo "Launching Firefox ESR on the local Kasm gateway." >> "$LOG"
"$BROWSER" --no-remote --new-instance --profile "$PROFILE" \
  --new-window "$GATEWAY_URL" >> "$LOG" 2>&1 &
browser_pid=$!
echo "Firefox launcher PID=$browser_pid" >> "$LOG"

attempt=0
while [ "$attempt" -lt 90 ]; do
  if timeout 5s wmctrl -lx > "$WINDOWS_LOG" 2>&1 && grep -qi firefox "$WINDOWS_LOG"; then
    timeout 5s wmctrl -r :ACTIVE: -b add,maximized_vert,maximized_horz >/dev/null 2>&1 || true
    : > /run/devnode01/desktop-session-ready
    echo "DEVNODE01_BROWSER_WINDOW_OK" > /dev/console
    echo "Firefox X11 window detected after $attempt seconds." >> "$LOG"
    break
  fi

  if ! kill -0 "$browser_pid" 2>/dev/null; then
    if wait "$browser_pid"; then
      echo "Firefox launcher exited before creating an X11 window." >> "$LOG"
    else
      status=$?
      echo "Firefox launcher exited with status=$status before creating an X11 window." >> "$LOG"
    fi
    break
  fi

  if [ $((attempt % 10)) -eq 0 ]; then
    {
      echo "Firefox window wait attempt=$attempt"
      cat "$WINDOWS_LOG" 2>/dev/null || true
      pgrep -a -u devnode -f 'firefox|Firefox' 2>/dev/null || true
    } >> "$LOG"
  fi
  sleep 1
  attempt=$((attempt + 1))
done

if [ ! -e /run/devnode01/desktop-session-ready ]; then
  echo "DEVNODE01_BROWSER_WINDOW_FAILED: Firefox did not create an X11 window" > /dev/console
  cat "$LOG" > /dev/console 2>/dev/null || true
  ps -u devnode -o pid,comm,args > /dev/console 2>&1 || true
  exit 1
fi

# Stay attached to the Firefox window lifetime; closing the browser returns
# control to the still-running LXDE desktop.
while timeout 5s wmctrl -lx > "$WINDOWS_LOG" 2>&1 && grep -qi firefox "$WINDOWS_LOG"; do
  sleep 5
done
wait "$browser_pid" 2>/dev/null || true
