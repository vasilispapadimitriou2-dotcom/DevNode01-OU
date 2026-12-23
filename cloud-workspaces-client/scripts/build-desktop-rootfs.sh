#!/usr/bin/env bash
set -Eeuo pipefail
ROOTFS="${1:?Usage: build-desktop-rootfs.sh ROOTFS_PATH}"
ROOTFS="$(mkdir -p "$(dirname "$ROOTFS")" && cd "$(dirname "$ROOTFS")" && pwd)/$(basename "$ROOTFS")"
ARCH=amd64
SUITE=trixie
DEBIAN_SNAPSHOT=20261215T000000Z
MIRROR=https://snapshot.debian.org/archive/debian/20261215T000000Z/
SECURITY_MIRROR=https://snapshot.debian.org/archive/debian-security/20261215T000000Z/
as_root() { if [[ "$(id -u)" -eq 0 ]]; then "$@"; else sudo "$@"; fi; }
for tool in debootstrap chroot dpkg-deb; do command -v "$tool" >/dev/null 2>&1 || { echo "Missing required command: $tool" >&2; exit 1; }; done
test -s /usr/share/keyrings/debian-archive-keyring.gpg || { echo "Install debian-archive-keyring on the build host." >&2; exit 1; }
as_root rm -rf "$ROOTFS"
as_root mkdir -p "$ROOTFS"
echo "[desktop-rootfs] Creating DevNode01 OS Cloud Workspaces Client root"
as_root debootstrap --variant=minbase --arch="$ARCH" --include=ca-certificates --components=main,non-free-firmware --keyring=/usr/share/keyrings/debian-archive-keyring.gpg "$SUITE" "$ROOTFS" "$MIRROR"
as_root rm -f "$ROOTFS/etc/resolv.conf"
as_root tee "$ROOTFS/etc/apt/sources.list" >/dev/null <<SOURCES
deb [check-valid-until=no] $MIRROR $SUITE main non-free-firmware
deb [check-valid-until=no] $SECURITY_MIRROR ${SUITE}-security main non-free-firmware
SOURCES
as_root tee "$ROOTFS/etc/resolv.conf" >/dev/null <<'RESOLV'
nameserver 1.1.1.1
nameserver 8.8.8.8
RESOLV
packages=(
  ca-certificates curl wget
  xserver-xorg-core xserver-xorg-video-all xserver-xorg-video-amdgpu xserver-xorg-video-fbdev xserver-xorg-video-vesa xserver-xorg-input-libinput xinit xauth
  lxde-core lxde-common lxterminal lxpolkit
  firefox-esr
  dbus dbus-x11 udev util-linux kmod kbd
  network-manager network-manager-gnome wpasupplicant iproute2
  pciutils usbutils procps busybox wmctrl
  fonts-dejavu-core fonts-noto-core fonts-noto-color-emoji
  libgl1-mesa-dri libglx-mesa0 libegl1 libgbm1
  libvulkan1 mesa-vulkan-drivers vulkan-tools mesa-utils
  libva2 mesa-va-drivers intel-media-va-driver i965-va-driver vainfo
  firmware-linux-free firmware-amd-graphics firmware-intel-graphics firmware-intel-misc firmware-iwlwifi
  x11-xserver-utils x11-utils x11-xkb-utils xterm
)
package_line="$(printf '%s ' "${packages[@]}")"
echo "[desktop-rootfs] Installing LXDE, the manual Firefox portal launcher and networking stack"
as_root chroot "$ROOTFS" /usr/bin/apt-get -o Acquire::Check-Valid-Until=false update
as_root chroot "$ROOTFS" /usr/bin/env DEBIAN_FRONTEND=noninteractive /usr/bin/apt-get install -y --no-install-recommends $package_line
for executable in /usr/bin/startx /usr/bin/xinit /usr/bin/startlxde /usr/bin/lxpanel /usr/bin/pcmanfm /usr/bin/firefox-esr /usr/bin/wmctrl /usr/bin/xauth /usr/bin/openvt /usr/bin/xrandr /usr/bin/xset /usr/bin/xsetroot; do
  as_root test -x "$ROOTFS$executable" || { echo "Required LXDE/client executable is missing: $executable" >&2; exit 1; }
done
for executable in /usr/bin/glxinfo /usr/bin/vulkaninfo /usr/bin/vainfo; do
  as_root test -x "$ROOTFS$executable" || { echo "Required graphics diagnostic is missing: $executable" >&2; exit 1; }
done
as_root test -d "$ROOTFS/usr/lib/firmware/i915" || { echo "Intel i915 firmware directory is missing." >&2; exit 1; }
as_root test -d "$ROOTFS/usr/lib/firmware/xe" || { echo "Intel Xe firmware directory is missing." >&2; exit 1; }
if ! as_root find "$ROOTFS/usr/lib/firmware" -maxdepth 1 -type f -name 'iwlwifi-*.ucode' -print -quit | grep -q .; then
  echo "Intel Wi-Fi firmware files (iwlwifi-*.ucode) are missing from /usr/lib/firmware." >&2
  exit 1
fi
as_root chroot "$ROOTFS" /usr/bin/apt-get clean
as_root rm -rf "$ROOTFS/var/lib/apt/lists/"* "$ROOTFS/var/cache/apt/archives/"*.deb
if ! as_root chroot "$ROOTFS" /usr/sbin/useradd --create-home --uid 1000 --user-group --shell /bin/bash devnode 2>/dev/null; then
  as_root chroot "$ROOTFS" /usr/sbin/usermod --uid 1000 --shell /bin/bash devnode
fi
for group in audio video render netdev; do
  if as_root chroot "$ROOTFS" /usr/bin/getent group "$group" >/dev/null 2>&1; then as_root chroot "$ROOTFS" /usr/sbin/usermod -aG "$group" devnode; fi
done
as_root install -d -m 0755 "$ROOTFS/usr/lib/firefox-esr/distribution"
as_root tee "$ROOTFS/usr/lib/firefox-esr/distribution/policies.json" >/dev/null <<'POLICY'
{
  "policies": {
    "DisableTelemetry": true,
    "DisableFirefoxStudies": true,
    "DisablePocket": true,
    "DisableFirefoxAccounts": true,
    "PasswordManagerEnabled": false,
    "OfferToSaveLogins": false,
    "DisableAppUpdate": true
  }
}
POLICY
as_root install -d -m 0700 "$ROOTFS/etc/NetworkManager/system-connections"
as_root tee "$ROOTFS/etc/NetworkManager/system-connections/DevNode01-Wired.nmconnection" >/dev/null <<'WIRED'
[connection]
id=DevNode01 Wired
type=ethernet
autoconnect=true

[ipv4]
method=auto

[ipv6]
method=auto
WIRED
as_root chmod 0600 "$ROOTFS/etc/NetworkManager/system-connections/DevNode01-Wired.nmconnection"
# Use packaged LXDE session configuration; no custom desktop shell is shipped.
as_root install -d -m 0755 "$ROOTFS/home/devnode/.config/lxsession/LXDE"
as_root install -d -m 0755 "$ROOTFS/home/devnode/.config/pcmanfm/LXDE"
as_root install -d -m 0755 "$ROOTFS/home/devnode/Desktop"
as_root tee "$ROOTFS/home/devnode/.config/lxsession/LXDE/desktop.conf" >/dev/null <<'DESKTOP'
[Session]
window_manager=openbox-lxde
DESKTOP
as_root tee "$ROOTFS/home/devnode/.config/lxsession/LXDE/autostart" >/dev/null <<'AUTOSTART'
@lxpanel --profile LXDE
@pcmanfm --desktop --profile LXDE
@lxpolkit
@nm-applet --indicator
AUTOSTART
as_root tee "$ROOTFS/home/devnode/.config/pcmanfm/LXDE/desktop-items-0.conf" >/dev/null <<'PCMANFM'
[*]
wallpaper_mode=color
wallpaper=
desktop_bg=#163e4d
desktop_fg=#ffffff
desktop_shadow=#000000
desktop_font=Sans 10
show_wm_menu=1
PCMANFM
# Expose the hosted Kasm portal as an explicit user action in the LXDE menu.
# Firefox is not part of the boot/autostart path.
as_root install -d -m 0755 "$ROOTFS/usr/share/applications"
as_root tee "$ROOTFS/usr/share/applications/devnode01-portal-selector.desktop" >/dev/null <<'PORTAL'
[Desktop Entry]
Version=1.0
Type=Application
Name=DevNode01 Portal Selector
Comment=Choose a DevNode01 hosted entry point
Exec=/usr/local/bin/devnode01-launch-browser
Icon=firefox-esr
Terminal=false
Categories=Network;WebBrowser;
StartupNotify=true
PORTAL
as_root tee "$ROOTFS/home/devnode/Desktop/devnode01-portal.desktop" >/dev/null <<'DEVNODEPORTAL'
[Desktop Entry]
Version=1.0
Type=Application
Name=DevNode01 Portal
Comment=Open the DevNode01 main portal
Exec=/usr/local/bin/devnode01-launch-browser https://devnode01.papadimitriou.pro
Icon=firefox-esr
Terminal=false
Categories=Network;WebBrowser;
StartupNotify=true
DEVNODEPORTAL
as_root tee "$ROOTFS/home/devnode/Desktop/cloud-workspaces.desktop" >/dev/null <<'WORKSPACESPORTAL'
[Desktop Entry]
Version=1.0
Type=Application
Name=Cloud Workspaces
Comment=Open the direct Cloud Workspaces portal
Exec=/usr/local/bin/devnode01-launch-browser https://workspaces.devnode01.eu
Icon=firefox-esr
Terminal=false
Categories=Network;WebBrowser;
StartupNotify=true
WORKSPACESPORTAL
as_root chmod 0755 "$ROOTFS/home/devnode/Desktop/devnode01-portal.desktop" "$ROOTFS/home/devnode/Desktop/cloud-workspaces.desktop"
# Light Locker crashes under the minimal Live session's GLib/DBus setup and
# is not needed for this single-user, volatile USB client. Override its XDG
# autostart entry instead of letting it race desktop/browser initialization.
as_root install -d -m 0755 "$ROOTFS/home/devnode/.config/autostart"
as_root tee "$ROOTFS/home/devnode/.config/autostart/light-locker.desktop" >/dev/null <<'LOCKER'
[Desktop Entry]
Type=Application
Name=Light Locker
Hidden=true
LOCKER
as_root chown -R 1000:1000 "$ROOTFS/home/devnode"
as_root rm -f "$ROOTFS/sbin/init"
as_root install -d -m 0755 "$ROOTFS/sbin"
as_root chown -R "$(id -u):$(id -g)" "$ROOTFS"
echo "[desktop-rootfs] Debian suite=$SUITE snapshot=$DEBIAN_SNAPSHOT; LXDE desktop root ready: $ROOTFS"
