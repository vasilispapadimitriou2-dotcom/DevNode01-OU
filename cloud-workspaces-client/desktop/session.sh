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
if [ ! -f "$XAUTHORITY" ]; then
  echo "DEVNODE01_X11_AUTH_FAILED: startx did not create $XAUTHORITY" > /dev/console
  exit 1
fi
# startx has already installed the matching server/client cookie. Preserve
# root ownership while granting the dedicated devnode group read-only access.
if ! chown root:devnode "$XAUTHORITY" || ! chmod 0640 "$XAUTHORITY"; then
  echo "DEVNODE01_X11_AUTH_FAILED: cannot grant devnode read access to XAUTHORITY" > /dev/console
  exit 1
fi
if [ ! -r "$XAUTHORITY" ]; then
  echo "DEVNODE01_X11_AUTH_FAILED: $XAUTHORITY is not readable" > /dev/console
  exit 1
fi
mkdir -p "$XDG_RUNTIME_DIR"
chown devnode:devnode "$XDG_RUNTIME_DIR"
chmod 0700 "$XDG_RUNTIME_DIR"
if timeout 10s setpriv --reuid=devnode --regid=devnode --init-groups -- env PATH="$PATH" HOME=/home/devnode USER=devnode LOGNAME=devnode DISPLAY="$DISPLAY" XAUTHORITY="$XAUTHORITY" XDG_RUNTIME_DIR=/run/user/1000 DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus XDG_CURRENT_DESKTOP=LXDE DESKTOP_SESSION=LXDE XDG_SESSION_TYPE=x11 xset q >/run/devnode01/x11-probe.log 2>&1; then
  :
else
  PROBE_STATUS=$?
  echo "DEVNODE01_X11_AUTH_FAILED: devnode X11 probe exit=$PROBE_STATUS" > /dev/console
  cat /run/devnode01/x11-probe.log > /dev/console 2>/dev/null || true
  exit 1
fi
# Tell the PID 1 startup watchdog that Xorg accepted an unprivileged X11 client.
: > /run/devnode01/xorg-session-ready
echo "DEVNODE01_XORG_OK" > /dev/console
echo "DEVNODE01_LXDE_STARTING" > /dev/console
exec setpriv --reuid=devnode --regid=devnode --init-groups -- env \
  PATH="$PATH" HOME=/home/devnode USER=devnode LOGNAME=devnode DISPLAY="$DISPLAY" \
  XAUTHORITY="$XAUTHORITY" XDG_RUNTIME_DIR=/run/user/1000 \
  DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus \
  XDG_CURRENT_DESKTOP=LXDE DESKTOP_SESSION=LXDE XDG_SESSION_TYPE=x11 \
  /usr/bin/startlxde
