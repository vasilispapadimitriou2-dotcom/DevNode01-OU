#!/usr/bin/env bash
set -Eeuo pipefail

ROOTFS="${1:?Usage: build-desktop-rootfs.sh ROOTFS_PATH}"
ROOTFS="$(mkdir -p "$(dirname "$ROOTFS")" && cd "$(dirname "$ROOTFS")" && pwd)/$(basename "$ROOTFS")"
ARCH=amd64
SUITE=trixie
DEBIAN_SNAPSHOT=20261215T000000Z
MIRROR=https://snapshot.debian.org/archive/debian/20261215T000000Z/
SECURITY_MIRROR=https://snapshot.debian.org/archive/debian-security/20261215T000000Z/

as_root() {
  if [[ "$(id -u)" -eq 0 ]]; then "$@"; else sudo "$@"; fi
}
require_command() {
  command -v "$1" >/dev/null 2>&1 || { echo "Missing required command: $1" >&2; exit 1; }
}
require_command debootstrap
require_command chroot
require_command dpkg-deb
test -s /usr/share/keyrings/debian-archive-keyring.gpg || {
  echo "Install debian-archive-keyring on the build host." >&2
  exit 1
}

as_root rm -rf "$ROOTFS"
as_root mkdir -p "$ROOTFS"
echo "[desktop-rootfs] Creating a fixed Debian Trixie snapshot root for DevNode01 PC Live"
as_root debootstrap --variant=minbase --arch="$ARCH" --include=ca-certificates \
  --components=main,contrib,non-free,non-free-firmware \
  --keyring=/usr/share/keyrings/debian-archive-keyring.gpg \
  "$SUITE" "$ROOTFS" "$MIRROR"

as_root rm -f "$ROOTFS/etc/resolv.conf"
as_root tee "$ROOTFS/etc/apt/sources.list" >/dev/null <<SOURCES
deb [check-valid-until=no] $MIRROR $SUITE main contrib non-free non-free-firmware
deb [check-valid-until=no] $SECURITY_MIRROR ${SUITE}-security main contrib non-free non-free-firmware
SOURCES
as_root tee "$ROOTFS/etc/resolv.conf" >/dev/null <<'RESOLV'
nameserver 1.1.1.1
nameserver 8.8.8.8
RESOLV

packages=(
  ca-certificates curl wget git python3 python3-venv
  bubblewrap build-essential cmake meson ninja-build pkg-config
  golang-go rustc cargo
  xserver-xorg-core xserver-xorg-video-all xserver-xorg-video-amdgpu xserver-xorg-input-libinput xinit openbox picom
  firefox-esr rofi tint2 xterm
  dbus dbus-x11 udev util-linux kmod
  network-manager network-manager-applet lxpolkit wpasupplicant
  pipewire pipewire-pulse wireplumber alsa-utils
  thunar
  fonts-dejavu-core fonts-noto-core fonts-noto-color-emoji
  libgl1-mesa-dri libglx-mesa0 libegl1 libgbm1 mesa-vulkan-drivers
  firmware-amd-graphics firmware-intel-graphics firmware-intel-sound firmware-misc-nonfree
  firmware-iwlwifi firmware-realtek firmware-atheros firmware-brcm80211 firmware-mediatek firmware-linux-free
  iproute2 pciutils usbutils procps busybox
  x11-xserver-utils x11-utils x11-xkb-utils wmctrl
)
package_line="$(printf '%s ' "${packages[@]}")"
echo "[desktop-rootfs] Installing fixed desktop, browser, firmware, audio, network and source-build toolchains"
as_root chroot "$ROOTFS" /usr/bin/apt-get -o Acquire::Check-Valid-Until=false update
as_root chroot "$ROOTFS" /usr/bin/env DEBIAN_FRONTEND=noninteractive \
  /usr/bin/apt-get install -y --no-install-recommends $package_line

# Verify the browser launcher is present inside the actual rootfs rather than
# assuming that apt's package database alone guarantees a usable desktop.
if ! as_root test -x "$ROOTFS/usr/bin/firefox-esr"; then
  echo "Firefox ESR launcher is missing after package installation." >&2
  as_root chroot "$ROOTFS" /usr/bin/dpkg-query -L firefox-esr >&2 || true
  exit 1
fi

as_root chroot "$ROOTFS" /usr/bin/apt-get clean
as_root rm -rf "$ROOTFS/var/lib/apt/lists/"* "$ROOTFS/var/cache/apt/archives/"*.deb

if ! as_root chroot "$ROOTFS" /usr/sbin/useradd --create-home --uid 1000 --user-group --shell /bin/bash devnode 2>/dev/null; then
  as_root chroot "$ROOTFS" /usr/sbin/usermod --uid 1000 --shell /bin/bash devnode
fi
for group in audio video render netdev; do
  if as_root chroot "$ROOTFS" /usr/bin/getent group "$group" >/dev/null 2>&1; then
    as_root chroot "$ROOTFS" /usr/sbin/usermod -aG "$group" devnode
  fi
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

as_root install -d -m 0755 "$ROOTFS/home/devnode/.config/openbox"
as_root tee "$ROOTFS/home/devnode/.config/openbox/rc.xml" >/dev/null <<'OPENBOX'
<?xml version="1.0" encoding="UTF-8"?>
<openbox_config xmlns="http://openbox.org/3.4/rc">
  <keyboard>
    <keybind key="A-F3"><action name="Execute"><command>rofi -show drun</command></action></keybind>
    <keybind key="W-space"><action name="Execute"><command>rofi -show drun</command></action></keybind>
    <keybind key="A-F4"><action name="Close"/></keybind>
  </keyboard>
</openbox_config>
OPENBOX
as_root chown -R 1000:1000 "$ROOTFS/home/devnode/.config"

as_root install -d -m 0755 "$ROOTFS/usr/share/devnode01/ui" \
  "$ROOTFS/usr/share/devnode01/models" "$ROOTFS/usr/share/licenses/devnode01" \
  "$ROOTFS/usr/local/lib/devnode01/software-center" "$ROOTFS/usr/local/bin" \
  "$ROOTFS/usr/sbin" "$ROOTFS/run/devnode01"
as_root rm -f "$ROOTFS/sbin/init"
as_root install -d -m 0755 "$ROOTFS/sbin"
as_root chown -R "$(id -u):$(id -g)" "$ROOTFS"
echo "[desktop-rootfs] Debian suite=$SUITE snapshot=$DEBIAN_SNAPSHOT; base desktop root ready: $ROOTFS"
