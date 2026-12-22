#!/bin/sh
set -eu
PATH=/usr/local/bin:/usr/bin:/bin:/usr/local/sbin:/usr/sbin:/sbin
export PATH DISPLAY=${DISPLAY:-:0}
export HOME=/home/devnode USER=devnode LOGNAME=devnode
export XDG_RUNTIME_DIR=/run/user/1000
export DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus
export XDG_CURRENT_DESKTOP=LXDE DESKTOP_SESSION=LXDE XDG_SESSION_TYPE=x11
XAUTHORITY=${XAUTHORITY:-/run/devnode01/Xauthority}
export XAUTHORITY

log_console() {
  printf '%s\n' "$*" > /dev/console
}

if [ ! -f "$XAUTHORITY" ]; then
  log_console "DEVNODE01_X11_AUTH_FAILED: startx did not create $XAUTHORITY"
  exit 1
fi
# startx owns the server/client cookie. Keep it root-owned and allow only the
# dedicated desktop group to read it.
if ! chown root:devnode "$XAUTHORITY" || ! chmod 0640 "$XAUTHORITY"; then
  log_console "DEVNODE01_X11_AUTH_FAILED: cannot secure XAUTHORITY"
  exit 1
fi
if ! timeout 10s setpriv --reuid=devnode --regid=devnode --init-groups -- env \
  PATH="$PATH" HOME=/home/devnode USER=devnode LOGNAME=devnode \
  DISPLAY="$DISPLAY" XAUTHORITY="$XAUTHORITY" \
  XDG_RUNTIME_DIR=/run/user/1000 \
  DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus \
  XDG_CURRENT_DESKTOP=LXDE DESKTOP_SESSION=LXDE XDG_SESSION_TYPE=x11 \
  xset q >/run/devnode01/x11-probe.log 2>&1; then
  log_console "DEVNODE01_X11_AUTH_FAILED: unprivileged X11 probe failed"
  cat /run/devnode01/x11-probe.log > /dev/console 2>/dev/null || true
  exit 1
fi

: > /run/devnode01/xorg-session-ready
log_console "DEVNODE01_XORG_OK"
log_console "DEVNODE01_LXDE_STARTING"

# Start only the standard packaged LXDE desktop. Firefox is intentionally
# not launched during boot; the user starts the Kasm portal from Applications.
setpriv --reuid=devnode --regid=devnode --init-groups -- env \
  PATH="$PATH" HOME=/home/devnode USER=devnode LOGNAME=devnode \
  DISPLAY="$DISPLAY" XAUTHORITY="$XAUTHORITY" \
  XDG_RUNTIME_DIR=/run/user/1000 \
  DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus \
  XDG_CURRENT_DESKTOP=LXDE DESKTOP_SESSION=LXDE XDG_SESSION_TYPE=x11 \
  /usr/bin/startlxde >/run/devnode01/lxde-session.log 2>&1 &
LXDE_PID=$!

cleanup_lxde() {
  if kill -0 "$LXDE_PID" 2>/dev/null; then
    kill "$LXDE_PID" 2>/dev/null || true
    wait "$LXDE_PID" 2>/dev/null || true
  fi
}
trap cleanup_lxde EXIT HUP INT TERM

attempt=0
LXDE_READY=0
while [ "$attempt" -lt 60 ]; do
  if ! kill -0 "$LXDE_PID" 2>/dev/null; then
    log_console "DEVNODE01_LXDE_FAILED: startlxde exited before desktop readiness"
    cat /run/devnode01/lxde-session.log > /dev/console 2>/dev/null || true
    exit 1
  fi

  if timeout 4s wmctrl -m >/run/devnode01/wm-check.log 2>&1 \
    && grep -q '^Name: Openbox' /run/devnode01/wm-check.log \
    && timeout 4s pgrep -u devnode -x lxpanel >/dev/null 2>&1 \
    && timeout 4s pgrep -u devnode -x pcmanfm >/dev/null 2>&1; then
    LXDE_READY=1
    break
  fi

  if [ $((attempt % 10)) -eq 0 ]; then
    {
      echo "LXDE readiness attempt=$attempt"
      cat /run/devnode01/wm-check.log 2>/dev/null || true
      ps -u devnode -o pid,comm,args 2>/dev/null || true
    } >> /run/devnode01/lxde-readiness.log
  fi
  sleep 1
  attempt=$((attempt + 1))
done

if [ "$LXDE_READY" -ne 1 ]; then
  log_console "DEVNODE01_LXDE_FAILED: Openbox, LXPanel or PCManFM did not become ready"
  cat /run/devnode01/lxde-readiness.log > /dev/console 2>/dev/null || true
  ps -ef > /run/devnode01/lxde-processes.log 2>&1 || true
  cat /run/devnode01/lxde-processes.log > /dev/console 2>/dev/null || true
  exit 1
fi

# This marker means the graphical desktop is usable; it does not depend on
# Firefox or on a remote network connection.
: > /run/devnode01/desktop-session-ready
log_console "DEVNODE01_LXDE_COMPONENTS_OK"
log_console "DEVNODE01_DESKTOP_READY"
log_console "Firefox is available from Applications > Internet > DevNode01 Kasm Workspace."

# Keep the X session alive for as long as LXDE is running.
if wait "$LXDE_PID"; then
  LXDE_STATUS=0
else
  LXDE_STATUS=$?
fi
exit "$LXDE_STATUS"
