#!/bin/sh
# Xorg client session. Browser and window manager always run as devnode.
set -eu
PATH=/usr/local/bin:/usr/bin:/bin:/usr/local/sbin:/usr/sbin:/sbin
export PATH
export DISPLAY=:0
export XDG_RUNTIME_DIR=/run/user/1000
export DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus
export XDG_CURRENT_DESKTOP=DevNode01
export GTK_USE_PORTAL=1

echo "DEVNODE01_XORG_OK" > /dev/console
mkdir -p "$XDG_RUNTIME_DIR"
chown devnode:devnode "$XDG_RUNTIME_DIR"
chmod 0700 "$XDG_RUNTIME_DIR"

# Resolve the browser while still privileged so boot diagnostics can be
# written to /dev/console. The unprivileged desktop user does not need
# write access to the console device.
BROWSER=""
BROWSER_KIND=""
for candidate in /usr/bin/firefox-esr /usr/lib/firefox-esr/firefox-esr /usr/bin/firefox /usr/lib/firefox/firefox; do
  if [ -x "$candidate" ]; then
    BROWSER="$candidate"
    BROWSER_KIND="firefox"
    break
  fi
done
if [ -z "$BROWSER" ] && [ -x /usr/bin/chromium ]; then
  BROWSER=/usr/bin/chromium
  BROWSER_KIND=chromium
fi

if [ -n "$BROWSER" ]; then
  echo "DEVNODE01_BROWSER_FOUND: $BROWSER" > /dev/console
  echo "DEVNODE01_BROWSER_STARTING" > /dev/console
else
  echo "DEVNODE01_BROWSER_MISSING: PATH=$PATH" > /dev/console
  ls -l /usr/bin/firefox* /usr/lib/firefox-esr /usr/bin/chromium > /run/devnode01/browser-diagnostic.log 2>&1 || true
fi

exec setpriv --reuid=devnode --regid=devnode --init-groups -- env \
  PATH="$PATH" HOME=/home/devnode DISPLAY=:0 XDG_RUNTIME_DIR=/run/user/1000 \
  DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus \
  XDG_CURRENT_DESKTOP=DevNode01 GTK_USE_PORTAL=1 \
  DEVNODE01_BROWSER="$BROWSER" DEVNODE01_BROWSER_KIND="$BROWSER_KIND" \
  /bin/sh -eu -c '
    umask 077
    if command -v pipewire >/dev/null 2>&1; then pipewire >/run/user/1000/pipewire.log 2>&1 & fi
    if command -v wireplumber >/dev/null 2>&1; then wireplumber >/run/user/1000/wireplumber.log 2>&1 & fi
    openbox-session >/run/user/1000/openbox.log 2>&1 &
    wm_pid=$!
    if command -v tint2 >/dev/null 2>&1; then tint2 >/run/user/1000/tint2.log 2>&1 & fi
    if command -v lxpolkit >/dev/null 2>&1; then lxpolkit >/run/user/1000/lxpolkit.log 2>&1 & fi
    if command -v nm-applet >/dev/null 2>&1; then nm-applet --indicator >/run/user/1000/nm-applet.log 2>&1 & fi
    sleep 1

    result=0
    if [ "$DEVNODE01_BROWSER_KIND" = "firefox" ] && [ -x "$DEVNODE01_BROWSER" ]; then
      "$DEVNODE01_BROWSER" --no-remote --profile /run/devnode01/firefox-profile --kiosk --private-window http://127.0.0.1:8080 || result=$?
    elif [ "$DEVNODE01_BROWSER_KIND" = "chromium" ] && [ -x "$DEVNODE01_BROWSER" ]; then
      "$DEVNODE01_BROWSER" --user-data-dir=/run/devnode01/chromium-profile --kiosk --incognito --no-first-run --disable-sync http://127.0.0.1:8080 || result=$?
    else
      echo "No supported browser executable is available." > /run/user/1000/browser-error.log
      result=127
    fi

    kill "$wm_pid" >/dev/null 2>&1 || true
    exit "$result"
  '
