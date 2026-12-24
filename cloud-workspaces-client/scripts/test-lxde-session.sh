#!/usr/bin/env bash
set -Eeuo pipefail
PROJECT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
ROOTFS_BUILD="$PROJECT_DIR/scripts/build-desktop-rootfs.sh"
ROOT_INIT="$PROJECT_DIR/desktop/root-init"
SESSION="$PROJECT_DIR/desktop/session.sh"
BROWSER="$PROJECT_DIR/desktop/launch-kasm-browser.sh"
SMOKE="$PROJECT_DIR/scripts/smoke-test-raw-image.sh"
INITRAMFS_INIT="$PROJECT_DIR/initramfs/init"

for path in "$ROOTFS_BUILD" "$ROOT_INIT" "$SESSION" "$BROWSER" "$SMOKE" "$INITRAMFS_INIT"; do
  test -s "$path" || { echo "Missing LXDE runtime/test file: $path" >&2; exit 1; }
done

for package in lxde-core lxde-common lxterminal lxpolkit xauth wmctrl kbd; do
  grep -Eq "(^|[[:space:]])${package}([[:space:]]|$)" "$ROOTFS_BUILD" || {
    echo "Required desktop package is missing from rootfs build: $package" >&2
    exit 1
  }
done

for command in "window_manager=openbox-lxde" "@lxpanel --profile LXDE" "@pcmanfm --desktop --profile LXDE" "@nm-applet --indicator"; do
  grep -Fq "$command" "$ROOTFS_BUILD" || {
    echo "Required standard LXDE session entry is missing: $command" >&2
    exit 1
  }
done

if grep -Fq "/usr/local/bin/devnode01-launch-browser" "$SESSION"; then
  echo "Firefox must not start automatically from the LXDE session." >&2
  exit 1
fi
AUTOSTART_BLOCK="$(sed -n "/<<'AUTOSTART'/,/^AUTOSTART$/p" "$ROOTFS_BUILD")"
if grep -Eq 'firefox-esr|devnode01-launch-browser' <<<"$AUTOSTART_BLOCK"; then
  echo "Firefox must not be part of LXDE autostart." >&2
  exit 1
fi
grep -Fq 'Exec=/usr/local/bin/devnode01-launch-browser' "$ROOTFS_BUILD"
grep -Fq 'Name=DevNode01 Portal Selector' "$ROOTFS_BUILD"
grep -Fq 'devnode01.papadimitriou.pro' "$ROOTFS_BUILD"
grep -Fq 'workspaces.devnode01.eu' "$ROOTFS_BUILD"
grep -Fq 'desktop-items-0.conf' "$ROOTFS_BUILD"
grep -Fq 'desktop_bg=#163e4d' "$ROOTFS_BUILD"
grep -Fq 'xserver-xorg-video-amdgpu' "$ROOTFS_BUILD"
grep -Fq '/usr/bin/xrandr' "$ROOTFS_BUILD"
grep -Fq '/usr/bin/xsetroot' "$ROOTFS_BUILD"
grep -Fq 'Exec=/usr/local/bin/devnode01-launch-browser https://devnode01.papadimitriou.pro' "$ROOTFS_BUILD"
grep -Fq 'Exec=/usr/local/bin/devnode01-launch-browser https://workspaces.devnode01.eu' "$ROOTFS_BUILD"
grep -Fq 'Hidden=true' "$ROOTFS_BUILD"

grep -Fq '/usr/bin/startlxde' "$SESSION"
grep -Fq 'XAUTHORITY="$XAUTHORITY"' "$SESSION"
grep -Fq 'setpriv --reuid=devnode' "$SESSION"
grep -Fq 'xset q' "$SESSION"
grep -Fq 'xrandr --auto' "$SESSION"
grep -Fq 'xsetroot -solid' "$SESSION"
grep -Fq 'DEVNODE01_DISPLAY_OUTPUT_OK' "$SESSION"
grep -Fq 'display-output-ready' "$SESSION"
grep -Fq 'timeout 10s' "$SESSION"
grep -Fq 'startx /usr/local/bin/devnode-session -- :0 vt1' "$ROOT_INIT"
grep -Fq 'chown root:devnode "$XAUTHORITY"' "$SESSION"
grep -Fq 'chmod 0640 "$XAUTHORITY"' "$SESSION"
if grep -Fq 'xauth -f "$XAUTHORITY" add' "$ROOT_INIT" || grep -Fq -- '-auth "$XAUTHORITY"' "$ROOT_INIT"; then
  echo "Manual X11 auth cookie conflicts with startx-managed authorization." >&2
  exit 1
fi
grep -Fq 'ensure_char_device /dev/tty0 4 0' "$ROOT_INIT"
grep -Fq 'ensure_char_device /dev/tty1 4 1' "$ROOT_INIT"
grep -Fq 'openvt -c 1 -f -s -w -- /bin/sh -c' "$ROOT_INIT"
grep -Fq '/usr/bin/startx /usr/local/bin/devnode-session' "$ROOT_INIT"
grep -Fq -- '-keeptty' "$ROOT_INIT"
grep -Fq 'xorg-session-ready' "$ROOT_INIT"
grep -Fq 'xorg-session-ready' "$SESSION"
grep -Fq 'LXDE_PID=$!' "$SESSION"
grep -Fq 'pgrep -u devnode -x lxpanel' "$SESSION"
grep -Fq 'timeout 4s wmctrl -m' "$SESSION"
grep -Fq 'DEVNODE01_LXDE_COMPONENTS_OK' "$SESSION"
grep -Fq 'DEVNODE01_DESKTOP_READY' "$SESSION"
grep -Fq 'desktop-session-ready' "$SESSION"
grep -Fq 'desktop-session-ready' "$ROOT_INIT"
grep -Fq 'sleep 180' "$ROOT_INIT"
grep -Fq 'ps -ef' "$ROOT_INIT"
grep -Fq '/usr/bin/openvt' "$ROOTFS_BUILD"

# Boot-media discovery must use real sysfs/proc devices, probe partitions
# before whole disks, and never fabricate sd[a-h] nodes by guessed major/minor.
if grep -Fq 'try_fallback_scsi_disks' "$INITRAMFS_INIT"; then
  echo "Unsafe guessed SCSI block-device fallback is still present." >&2
  exit 1
fi
grep -Fq 'DEVNODE01_INITRAMFS_MEDIA_SCAN_BEGIN' "$INITRAMFS_INIT"
grep -Fq 'DEVNODE01_LIVE_MEDIA_FOUND' "$INITRAMFS_INIT"
grep -Fq 'DEVNODE01_SWITCH_ROOT_START' "$INITRAMFS_INIT"
grep -Fq 'exec switch_root /newroot /sbin/init' "$INITRAMFS_INIT"
if grep -Fq 'if ! switch_root /newroot /sbin/init' "$INITRAMFS_INIT"; then
  echo "switch_root must exec from PID 1, not run as a child process." >&2
  exit 1
fi
grep -Fq 'initramfs is not PID 1' "$INITRAMFS_INIT"
grep -Fq 'if [ "$$" -ne 1 ]; then' "$INITRAMFS_INIT"
grep -Fq '(pid=$$)' "$INITRAMFS_INIT"
grep -Fq ' /newroot/proc/mounts' "$INITRAMFS_INIT"
grep -Fq '/sbin/init is missing or not executable' "$INITRAMFS_INIT"
grep -Fq 'DEVNODE01_UDEV_READY' "$ROOT_INIT"
grep -Fq 'for subsystem in drm input net tty; do' "$ROOT_INIT"
grep -Fq -- '--subsystem-match="$subsystem"' "$ROOT_INIT"
grep -Fq 'for pass in partitions disks; do' "$INITRAMFS_INIT"
if grep -Fq 'udevadm trigger --action=add >' "$ROOT_INIT"; then
  echo "Broad udev coldplug would re-probe the mounted Live boot disk." >&2
  exit 1
fi

grep -Fq 'DISPLAY=${DISPLAY:-:0}' "$BROWSER"
grep -Fq 'XAUTHORITY=${XAUTHORITY:-/run/devnode01/Xauthority}' "$BROWSER"
grep -Fq 'exec "$BROWSER" --no-remote --new-instance' "$BROWSER"
if grep -Fq '/dev/console' "$BROWSER"; then
  echo "Unprivileged browser launcher must not write to /dev/console." >&2
  exit 1
fi

grep -Fq 'DEVNODE01_DISPLAY_OUTPUT_OK' "$SMOKE"
grep -Fq 'DEVNODE01_DESKTOP_READY' "$SMOKE"
grep -Fq -- '-device virtio-vga' "$SMOKE"
if grep -Fq 'DEVNODE01_BROWSER_WINDOW_OK' "$SMOKE"; then
  echo "QEMU boot test must not require Firefox auto-start." >&2
  exit 1
fi

if grep -Fq 'openbox-session' "$SESSION" || grep -Fq 'tint2' "$ROOTFS_BUILD"; then
  echo "Old hand-assembled Openbox/tint2 session is still present." >&2
  exit 1
fi

echo "LXDE desktop/session regression tests: PASS"
echo "Active display mode, visible fallback background, dual manual portal shortcuts and QEMU VirtIO GUI gate: present"
