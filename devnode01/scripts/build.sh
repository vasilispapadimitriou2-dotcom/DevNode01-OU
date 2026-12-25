#!/usr/bin/env bash
set -Eeuo pipefail

# DevNode01 OS - ArchISO + Calamares build, using the ALCI project as reference.
# Upstream: https://github.com/arch-linux-calamares-installer/alci-iso
# Target: x86_64 UEFI. This script never writes to a physical disk.

SCRIPT_DIR="$(cd -- "$(dirname -- "$0")" && pwd)"
PROJECT_DIR="$(cd -- "$SCRIPT_DIR/.." && pwd)"
REPO_ROOT="$(cd -- "$PROJECT_DIR/.." && pwd)"
RELEASE="0.2.0-alpha.1"
BUILD_ROOT="${BUILD_ROOT:-$REPO_ROOT/.build-devnode01}"
PROFILE="$BUILD_ROOT/profile"
WORK="$BUILD_ROOT/work"
TARGET_ROOT="$BUILD_ROOT/target-root"
DIST="${DIST_DIR:-$PROJECT_DIR/dist}"
PKG_FILE="$PROJECT_DIR/packages/arch-live-packages.txt"
CALAMARES_DIR="$PROJECT_DIR/calamares"
BRANDING="$REPO_ROOT/assets/devnode01-logo.webp"
UPSTREAM_URL="https://github.com/arch-linux-calamares-installer/alci-iso"
UPSTREAM_REF="${ALCI_REF:-master}"
PACMAN_CONF="$BUILD_ROOT/pacman.conf"

fail(){ echo "ERROR: $*" >&2; exit 1; }
log(){ printf '\n[DevNode01] %s\n' "$*"; }
need(){ command -v "$1" >/dev/null 2>&1 || fail "Missing command: $1"; }

[[ "$(uname -m)" == x86_64 ]] || fail "Build host must be x86_64."
[[ $EUID -ne 0 ]] || fail "Run as a normal user; sudo is used only for privileged operations."
for c in pacman sudo git mkarchiso pacstrap arch-chroot mksquashfs sha256sum python3; do need "$c"; done
python3 -c "from PIL import Image" >/dev/null 2>&1 || fail "Install python-pillow on the build host."
[[ -d /usr/share/archiso/configs/releng ]] || fail "Install archiso."
[[ -s "$PKG_FILE" ]] || fail "Missing package manifest."
[[ -s "$CALAMARES_DIR/settings.conf" ]] || fail "Missing Calamares settings.conf."
[[ -d "$CALAMARES_DIR/modules" ]] || fail "Missing Calamares modules."
[[ -s "$BRANDING" ]] || fail "Missing assets/devnode01-logo.webp (shared boot/wallpaper artwork)."

HOST_PKGS=(archiso arch-install-scripts squashfs-tools python-pillow)
missing=()
for p in "${HOST_PKGS[@]}"; do pacman -Q "$p" >/dev/null 2>&1 || missing+=("$p"); done
if (("${#missing[@]}")); then sudo pacman -Syu --needed "${missing[@]}"; fi

mapfile -t LIVE_PKGS < <(grep -Ev '^[[:space:]]*(#|$)' "$PKG_FILE" | sed 's/[[:space:]]*$//')
(("${#LIVE_PKGS[@]}")) || fail "Empty package manifest."
INSTALL_PKGS=()
for p in "${LIVE_PKGS[@]}"; do
  case "$p" in archiso|mkinitcpio-archiso|alci-calamares|alci-calamares-config|squashfs-tools|gparted) ;; *) INSTALL_PKGS+=("$p");; esac
done

mkdir -p "$BUILD_ROOT" "$DIST"
cp /etc/pacman.conf "$PACMAN_CONF"
cat >> "$PACMAN_CONF" <<'ALCIREPO'

[alci_repo]
SigLevel = Optional TrustedOnly
Server = https://arch-linux-calamares-installer.github.io/$repo/$arch
ALCIREPO
log "Fetch and pin ALCI upstream reference"
if [[ ! -d "$BUILD_ROOT/alci-iso/.git" ]]; then
  git clone --filter=blob:none --no-checkout "$UPSTREAM_URL" "$BUILD_ROOT/alci-iso"
fi
git -C "$BUILD_ROOT/alci-iso" fetch --depth=1 origin "$UPSTREAM_REF"
ALCI_COMMIT="$(git -C "$BUILD_ROOT/alci-iso" rev-parse FETCH_HEAD)"
git -C "$BUILD_ROOT/alci-iso" checkout --detach "$ALCI_COMMIT"
[[ -s "$BUILD_ROOT/alci-iso/README.md" ]] || fail "ALCI checkout incomplete."

log "Validate package names against enabled Arch repositories"
sudo pacman -Syu --needed --config "$PACMAN_CONF"
for p in "${LIVE_PKGS[@]}"; do pacman --config "$PACMAN_CONF" -Si "$p" >/dev/null 2>&1 || fail "Package '$p' is unavailable from Arch/ALCI repositories; fix the package manifest."; done

log "Create clean installable Arch root using pacstrap"
sudo rm -rf "$TARGET_ROOT"
sudo mkdir -p "$TARGET_ROOT"
sudo pacstrap -C "$PACMAN_CONF" -K -c "$TARGET_ROOT" "${INSTALL_PKGS[@]}"
sudo install -D -m 0644 "$BRANDING" "$TARGET_ROOT/usr/share/backgrounds/devnode01/devnode01-wallpaper.webp"
sudo install -D -m 0644 "$BRANDING" "$TARGET_ROOT/usr/share/plymouth/themes/devnode01/devnode01-boot-branding.webp"
sudo install -D -m 0644 "$PROJECT_DIR/plymouth/devnode01.plymouth" "$TARGET_ROOT/usr/share/plymouth/themes/devnode01/devnode01.plymouth"
sudo install -D -m 0644 "$PROJECT_DIR/plymouth/devnode01.script" "$TARGET_ROOT/usr/share/plymouth/themes/devnode01/devnode01.script"
sudo python3 - "$BRANDING" "$TARGET_ROOT/usr/share/plymouth/themes/devnode01/splash.png" <<'PYIMAGE'
from PIL import Image, ImageOps
import sys
with Image.open(sys.argv[1]) as im:
    ImageOps.fit(im.convert("RGBA"), (1920,1080)).save(sys.argv[2], "PNG", optimize=True)
PYIMAGE
sudo arch-chroot "$TARGET_ROOT" /bin/bash -euc '
  printf "LANG=en_US.UTF-8\n" > /etc/locale.conf
  sed -i "s/^#en_US.UTF-8 UTF-8/en_US.UTF-8 UTF-8/" /etc/locale.gen
  locale-gen
  echo devnode01 > /etc/hostname
  printf "127.0.0.1 localhost\n::1 localhost\n127.0.1.1 devnode01.localdomain devnode01\n" > /etc/hosts
  ln -sf /usr/share/zoneinfo/UTC /etc/localtime
  systemctl enable NetworkManager.service lightdm.service bluetooth.service
  install -d /etc/lightdm/lightdm.conf.d
  printf "[Seat:*]\ngreeter-session=lightdm-gtk-greeter\nuser-session=icewm\n" > /etc/lightdm/lightdm.conf.d/50-devnode01.conf
  install -d /etc/skel/Desktop /etc/plymouth /usr/share/plymouth/themes/devnode01
  printf "#!/bin/sh\nfeh --bg-fill /usr/share/backgrounds/devnode01/devnode01-wallpaper.webp 2>/dev/null || true\n/usr/lib/polkit-gnome/polkit-gnome-authentication-agent-1 >/dev/null 2>&1 &\n" > /etc/skel/.xprofile
  chmod 0644 /etc/skel/.xprofile
  cat > /etc/skel/Desktop/DevNode01-Workspaces.desktop <<'EOF'
[Desktop Entry]
Type=Application
Name=DevNode01 Cloud Workspaces
Comment=Open DevNode01 Cloud Workspaces
Exec=xdg-open https://workspaces.devnode01.eu
Icon=web-browser
Terminal=false
Categories=Network;RemoteAccess;
EOF
  chmod 0755 /etc/skel/Desktop/DevNode01-Workspaces.desktop
  cat > /etc/plymouth/plymouthd.conf <<EOF
[Daemon]
Theme=devnode01
ShowDelay=0
EOF
  if grep -q "^HOOKS=" /etc/mkinitcpio.conf; then
    sed -i -E '/^HOOKS=/ { s/(^|[[:space:]])plymouth([[:space:]]|$)/ /g; s/[[:space:]]filesystems([[:space:]]|$)/ plymouth filesystems/; }' /etc/mkinitcpio.conf
    mkinitcpio -P
  fi
  if grep -q "^HOOKS=" /etc/mkinitcpio.conf; then mkinitcpio -P; fi
  passwd -l root >/dev/null 2>&1 || true
'
sudo test -s "$TARGET_ROOT/boot/vmlinuz-linux" || fail "Target root is missing the Linux kernel."
sudo test -s "$TARGET_ROOT/boot/initramfs-linux.img" || fail "Target root is missing its generated initramfs."
sudo test -x "$TARGET_ROOT/usr/bin/icewm" || fail "Target root is missing IceWM."
sudo test -x "$TARGET_ROOT/usr/bin/lightdm" || fail "Target root is missing LightDM."

log "Prepare ArchISO profile"
sudo rm -rf "$PROFILE"
mkdir -p "$PROFILE"
cp -a /usr/share/archiso/configs/releng/. "$PROFILE/"
cat >> "$PROFILE/pacman.conf" <<'ALCIPROFILE'

[alci_repo]
SigLevel = Optional TrustedOnly
Server = https://arch-linux-calamares-installer.github.io/$repo/$arch
ALCIPROFILE
# Enable Plymouth in the ArchISO initramfs and show the same logo as the desktop wallpaper.
LIVE_MKINITCPIO="$PROFILE/airootfs/etc/mkinitcpio.conf"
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
 r'^iso_application=.*$':'iso_application="DevNode01 OS - Arch Live Installer"',
 r'^iso_version=.*$':f'iso_version="{sys.argv[2]}"',
 r'^install_dir=.*$':'install_dir="devnode01"',
}
for pattern,value in fields.items():
    s,n=re.subn(pattern,value,s,count=1,flags=re.M)
    if n != 1: raise SystemExit("Unable to set profile field "+pattern)
s,n=re.subn(r"^bootmodes=.*?(?=^arch=)",
            "bootmodes=('uefi-x64.systemd-boot.esp' 'uefi-x64.systemd-boot.eltorito')\\n",
            s,count=1,flags=re.M|re.S)
if n != 1: raise SystemExit("Unable to replace the full ArchISO bootmodes block")
p.write_text(s)
PY
printf '%s\n' "${LIVE_PKGS[@]}" > "$PROFILE/packages.x86_64"

A="$PROFILE/airootfs"
mkdir -p "$A/etc/calamares/modules" "$A/etc/calamares/branding" "$A/opt/devnode01" \
 "$A/usr/share/backgrounds/devnode01" "$A/usr/share/plymouth/themes/devnode01" \
 "$A/usr/share/applications" "$A/usr/local/bin" "$A/etc/skel/Desktop" \
 "$A/etc/systemd/system/multi-user.target.wants" "$A/etc/lightdm/lightdm.conf.d"

log "Embed clean install root and Calamares configuration"
sudo mksquashfs "$TARGET_ROOT" "$A/opt/devnode01/target-root.sfs" -noappend -comp zstd
cp -a "$CALAMARES_DIR/." "$A/etc/calamares/"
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
mkdir -p "$A/etc/plymouth"
printf "[Daemon]\nTheme=devnode01\nShowDelay=0\n" > "$A/etc/plymouth/plymouthd.conf"
cp -a "$CALAMARES_DIR/branding/devnode01" "$A/etc/calamares/branding/"
install -m 0644 "$BRANDING" "$A/etc/calamares/branding/devnode01/devnode01-logo.webp"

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

cat > "$A/usr/local/bin/devnode01-installer" <<'INSTALLER'
#!/usr/bin/env bash
set -Eeuo pipefail
exec pkexec calamares
INSTALLER
chmod 0755 "$A/usr/local/bin/devnode01-installer"
cat > "$A/usr/share/applications/devnode01-installer.desktop" <<'DESKTOP'
[Desktop Entry]
Type=Application
Name=Install DevNode01 OS
Comment=Install DevNode01 OS to this computer
Exec=/usr/local/bin/devnode01-installer
Icon=calamares
Terminal=false
Categories=System;
DESKTOP
cat > "$A/etc/lightdm/lightdm.conf.d/50-devnode01-live.conf" <<'LIGHTDM'
[Seat:*]
autologin-user=devnode
autologin-session=icewm
greeter-session=lightdm-gtk-greeter
LIGHTDM

cat > "$A/root/customize_airootfs.sh" <<'CUSTOMIZE'
#!/usr/bin/env bash
set -Eeuo pipefail
getent group wheel >/dev/null || groupadd wheel
if ! id devnode >/dev/null 2>&1; then
  useradd -m -u 1000 -g users -G wheel,audio,video,render,storage,optical,input -s /bin/bash devnode
fi
passwd -l devnode >/dev/null 2>&1 || true
install -d -m 0750 /etc/sudoers.d
printf "%s\n" "devnode ALL=(ALL:ALL) NOPASSWD: ALL" > /etc/sudoers.d/10-devnode-live
chmod 0440 /etc/sudoers.d/10-devnode-live
visudo -cf /etc/sudoers.d/10-devnode-live
install -d -m 0755 /etc/systemd/system/multi-user.target.wants
ln -sfn /usr/lib/systemd/system/NetworkManager.service /etc/systemd/system/multi-user.target.wants/NetworkManager.service
ln -sfn /usr/lib/systemd/system/bluetooth.service /etc/systemd/system/multi-user.target.wants/bluetooth.service
ln -sfn /usr/lib/systemd/system/lightdm.service /etc/systemd/system/display-manager.service
ln -sfn /usr/lib/systemd/system/graphical.target /etc/systemd/system/default.target
mkdir -p /home/devnode/Desktop
cp -a /etc/skel/. /home/devnode/
chown -R devnode:users /home/devnode
chmod 0700 /home/devnode
CUSTOMIZE
chmod 0755 "$A/root/customize_airootfs.sh"

log "Validate Calamares payload and shell syntax"
bash -n "$SCRIPT_DIR/build.sh"
test -s "$A/etc/calamares/settings.conf"
test -s "$A/etc/calamares/modules/unpackfs.conf"
grep -q '/opt/devnode01/target-root.sfs' "$A/etc/calamares/modules/unpackfs.conf"
grep -q 'sourcefs: squashfs' "$A/etc/calamares/modules/unpackfs.conf"

log "Build UEFI ISO"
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
Desktop: IceWM
Installer: Calamares
ALCI upstream: $UPSTREAM_URL
ALCI reference commit: $ALCI_COMMIT
Install root: clean Arch root built by pacstrap, embedded as target-root.sfs
AppImage support: fuse2/fuse3
Cloud Workspaces: https://workspaces.devnode01.eu
Wallpaper and boot artwork: same source image assets/devnode01-logo.webp
ISO: $(basename "$ISO")
INFO
log "BUILD COMPLETE"
ls -lh "$ISO" "$ISO.sha256" "$DIST/build-info.txt"
echo "No physical disk or USB device was written."
