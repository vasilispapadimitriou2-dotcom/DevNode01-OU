#!/usr/bin/env bash
set -Eeuo pipefail

# DevNode01 OS - ArchISO Live-only image.
# No installer, no target root filesystem, and no disk-writing operation.
# Target: x86_64 UEFI Live desktop.

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd -- "$SCRIPT_DIR/.." && pwd)"
REPO_ROOT="$(cd -- "$PROJECT_DIR/.." && pwd)"
RELEASE="0.3.0-alpha.1"
BUILD_ROOT="${BUILD_ROOT:-$REPO_ROOT/.build-devnode01}"
PROFILE="$BUILD_ROOT/profile"
WORK="$BUILD_ROOT/work"
DIST="${DIST_DIR:-$PROJECT_DIR/dist}"
PKG_FILE="$PROJECT_DIR/packages/arch-live-packages.txt"
BRANDING="$REPO_ROOT/assets/devnode01-logo.webp"

fail(){ printf 'ERROR: %s\n' "$*" >&2; exit 1; }
log(){ printf '\n[DevNode01] %s\n' "$*"; }
need(){ command -v "$1" >/dev/null 2>&1 || fail "Missing command: $1"; }

[[ "$(uname -m)" == x86_64 ]] || fail "Build host must be x86_64."
[[ $EUID -ne 0 ]] || fail "Run as a normal user; sudo is used only for mkarchiso."
for c in pacman sudo mkarchiso sha256sum python3; do need "$c"; done
python3 -c 'from PIL import Image' >/dev/null 2>&1 || fail "Install python-pillow on the build host."
[[ -d /usr/share/archiso/configs/releng ]] || fail "Install archiso."
[[ -s "$PKG_FILE" ]] || fail "Missing package manifest."
[[ -s "$BRANDING" ]] || fail "Missing assets/devnode01-logo.webp."

HOST_PKGS=(archiso squashfs-tools python-pillow)
missing=()
for p in "${HOST_PKGS[@]}"; do pacman -Q "$p" >/dev/null 2>&1 || missing+=("$p"); done
if (("${#missing[@]}")); then sudo pacman -Syu --needed "${missing[@]}"; fi

mapfile -t LIVE_PKGS < <(grep -Ev '^[[:space:]]*(#|$)' "$PKG_FILE" | sed 's/[[:space:]]*$//')
(("${#LIVE_PKGS[@]}")) || fail "Empty package manifest."

mkdir -p "$BUILD_ROOT" "$DIST"
log "Prepare clean ArchISO releng profile"
sudo rm -rf "$PROFILE"
mkdir -p "$PROFILE"
cp -a /usr/share/archiso/configs/releng/. "$PROFILE"
printf '%s\n' "${LIVE_PKGS[@]}" > "$PROFILE/packages.x86_64"

A="$PROFILE/airootfs"
mkdir -p "$A/etc/skel/Desktop" "$A/etc/lightdm/lightdm.conf.d" \
  "$A/usr/share/backgrounds/devnode01" "$A/usr/share/plymouth/themes/devnode01" \
  "$A/etc/plymouth" "$A/usr/local/bin" "$A/usr/share/applications"

log "Install DevNode01 visual identity and Live desktop configuration"
install -m 0644 "$BRANDING" "$A/usr/share/backgrounds/devnode01/devnode01-wallpaper.webp"
install -m 0644 "$BRANDING" "$A/usr/share/plymouth/themes/devnode01/devnode01-boot-branding.webp"
install -m 0644 "$PROJECT_DIR/plymouth/devnode01.plymouth" "$A/usr/share/plymouth/themes/devnode01/devnode01.plymouth"
install -m 0644 "$PROJECT_DIR/plymouth/devnode01.script" "$A/usr/share/plymouth/themes/devnode01/devnode01.script"
python3 - "$BRANDING" "$A/usr/share/plymouth/themes/devnode01/splash.png" <<'PYIMAGE'
from PIL import Image, ImageOps
import sys
with Image.open(sys.argv[1]) as im:
    ImageOps.fit(im.convert("RGBA"), (1920,1080)).save(sys.argv[2], "PNG", optimize=True)
PYIMAGE
printf '[Daemon]\nTheme=devnode01\nShowDelay=0\n' > "$A/etc/plymouth/plymouthd.conf"

cat > "$A/etc/skel/.xprofile" <<'XPROFILE'
#!/bin/sh
feh --bg-fill /usr/share/backgrounds/devnode01/devnode01-wallpaper.webp 2>/dev/null || true
/usr/lib/polkit-gnome/polkit-gnome-authentication-agent-1 >/dev/null 2>&1 &
XPROFILE
cat > "$A/etc/skel/Desktop/DevNode01-Workspaces.desktop" <<'DESKTOP'
[Desktop Entry]
Type=Application
Name=DevNode01 Cloud Workspaces
Comment=Open DevNode01 Cloud Workspaces
Exec=xdg-open https://workspaces.devnode01.eu
Icon=web-browser
Terminal=false
Categories=Network;RemoteAccess;
DESKTOP
chmod 0755 "$A/etc/skel/Desktop/DevNode01-Workspaces.desktop"

cat > "$A/etc/lightdm/lightdm.conf.d/50-devnode01-live.conf" <<'LIGHTDM'
[Seat:*]
autologin-user=devnode
autologin-session=icewm
greeter-session=lightdm-gtk-greeter
LIGHTDM

# ArchISO runs this script inside the image root during mkarchiso.
cat > "$A/root/customize_airootfs.sh" <<'CUSTOMIZE'
#!/usr/bin/env bash
set -Eeuo pipefail
getent group wheel >/dev/null || groupadd wheel
if ! id devnode >/dev/null 2>&1; then
  useradd -m -u 1000 -g users -G wheel,audio,video,render,storage,optical,input -s /bin/bash devnode
fi
passwd -l devnode >/dev/null 2>&1 || true
install -d -m 0750 /etc/sudoers.d
printf '%s\n' 'devnode ALL=(ALL:ALL) NOPASSWD: ALL' > /etc/sudoers.d/10-devnode-live
chmod 0440 /etc/sudoers.d/10-devnode-live
visudo -cf /etc/sudoers.d/10-devnode-live
systemctl enable NetworkManager.service bluetooth.service lightdm.service
printf 'LANG=en_US.UTF-8\n' > /etc/locale.conf
sed -i 's/^#en_US.UTF-8 UTF-8/en_US.UTF-8 UTF-8/' /etc/locale.gen
locale-gen
echo devnode01 > /etc/hostname
printf '127.0.0.1 localhost\n::1 localhost\n127.0.1.1 devnode01.localdomain devnode01\n' > /etc/hosts
install -d /etc/systemd/system/multi-user.target.wants
ln -sfn /usr/lib/systemd/system/graphical.target /etc/systemd/system/default.target
mkdir -p /home/devnode/Desktop
cp -a /etc/skel/. /home/devnode/
chown -R devnode:users /home/devnode
chmod 0700 /home/devnode
CUSTOMIZE
chmod 0755 "$A/root/customize_airootfs.sh"

# Plymouth is added to the Live initramfs hooks when supported by the releng profile.
LIVE_MKINITCPIO="$A/etc/mkinitcpio.conf"
if [[ -s "$LIVE_MKINITCPIO" ]]; then
  sed -i -E '/^HOOKS=/ {
    s/(^|[[:space:]])plymouth([[:space:]]|$)/ /g
    s/[[:space:]]filesystems([[:space:]]|$)/ plymouth filesystems/
  }' "$LIVE_MKINITCPIO"
fi

shopt -s nullglob
for entry in "$PROFILE"/efiboot/loader/entries/*.conf; do
  sed -i -E '/^options[[:space:]]/ {
    s/[[:space:]]+quiet([[:space:]]|$)/ /g
    s/[[:space:]]+splash([[:space:]]|$)/ /g
    s/[[:space:]]+/ /g
    s/[[:space:]]*$//
    s/$/ quiet splash/
  }' "$entry"
done
shopt -u nullglob

python3 - "$PROFILE/profiledef.sh" "$RELEASE" <<'PY'
import pathlib,re,sys
p=pathlib.Path(sys.argv[1]); s=p.read_text()
fields={
 r'^iso_name=.*$':'iso_name="devnode01"',
 r'^iso_label=.*$':'iso_label="DEVNODE01_$(date +%Y%m)"',
 r'^iso_publisher=.*$':'iso_publisher="DevNode01 OÜ"',
 r'^iso_application=.*$':'iso_application="DevNode01 OS - Live Desktop"',
 r'^iso_version=.*$':f'iso_version="{sys.argv[2]}"',
 r'^install_dir=.*$':'install_dir="devnode01"',
}
for pattern,value in fields.items():
    s,n=re.subn(pattern,value,s,count=1,flags=re.M)
    if n != 1: raise SystemExit("Unable to set profile field "+pattern)
# ArchISO releng currently defines bootmodes as a multiline Bash array.
# Keep the upstream UEFI systemd-boot mode; do not assume an "arch=" sentinel.
s,n=re.subn(r"^bootmodes\s*=.*?(?=^[A-Za-z_][A-Za-z0-9_]*\s*=|\Z)",
            "bootmodes=('uefi.systemd-boot')\n",
            s,count=1,flags=re.M|re.S)
if n != 1: raise SystemExit("ArchISO profiledef.sh has no bootmodes array; inspect the installed archiso releng profile")
p.write_text(s)
PY

log "Validate Live-only profile"
bash -n "$SCRIPT_DIR/build.sh"
test -s "$A/root/customize_airootfs.sh"
test -s "$A/usr/share/backgrounds/devnode01/devnode01-wallpaper.webp"
if grep -Eiq 'calamares|alci-calamares|target-root|unpackfs' "$PROFILE/packages.x86_64" "$A/root/customize_airootfs.sh"; then
  fail "Installer-related content detected in the Live-only profile."
fi

log "Build UEFI Live ISO"
sudo rm -rf "$WORK"
mkdir -p "$WORK"
sudo mkarchiso -v -w "$WORK" -o "$DIST" "$PROFILE"
sudo chown -R "$(id -u):$(id -g)" "$DIST"
ISO="$(find "$DIST" -maxdepth 1 -type f -name 'devnode01-*.iso' -print -quit)"
[[ -n "$ISO" && -s "$ISO" ]] || fail "mkarchiso did not produce the ISO."
sha256sum "$ISO" > "$ISO.sha256"
cat > "$DIST/build-info.txt" <<INFO
Product: DevNode01 OS
Release: $RELEASE
Architecture: x86_64 UEFI
Image type: Live-only; non-installable
Desktop: IceWM
Display manager: LightDM (automatic Live session)
Installer: None
AppImage support: FUSE 2 and FUSE 3
Cloud Workspaces: https://workspaces.devnode01.eu
Wallpaper and boot artwork: assets/devnode01-logo.webp
ISO: $(basename "$ISO")
INFO
log "LIVE ISO BUILD COMPLETE"
ls -lh "$ISO" "$ISO.sha256" "$DIST/build-info.txt"
echo "Live-only image: no installer and no disk-writing operation."
