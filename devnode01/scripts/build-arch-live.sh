#!/usr/bin/env bash
set -Eeuo pipefail

# DevNode01 OS - Arch-native UEFI Live builder.
# Includes the existing offline Athena, DevNode01 WebGL shell and isolated Software Store.

SCRIPT_DIR="$(cd -- "$(dirname -- "$0")" && pwd)"
PROJECT_DIR="$(cd -- "$SCRIPT_DIR/.." && pwd)"
REPO_ROOT="$(cd -- "$PROJECT_DIR/.." && pwd)"
RELEASE="0.2.0-alpha.1-arch"
BUILD_ROOT="${BUILD_ROOT:-$REPO_ROOT/.build-arch-live}"
PROFILE="$BUILD_ROOT/profile"
WORK="$BUILD_ROOT/work"
DIST="${DIST_DIR:-$PROJECT_DIR/dist-arch}"
SRC="$BUILD_ROOT/sources"
MODEL="Llama-3.2-1B-Instruct-Q4_K_M.gguf"
MODEL_SHA="6f85a640a97cf2bf5b8e764087b1e83da0fdb51d7c9fab7d0fece9385611df83"
MODEL_URL="https://huggingface.co/bartowski/Llama-3.2-1B-Instruct-GGUF/resolve/main/$MODEL"
VOICE_MODEL="vosk-model-small-en-us-0.15"
VOICE_MODEL_SHA="30f26242c4eb449f948e42cb302dd7a686cb29a3423a8367f99ff41780942498"
VOICE_MODEL_URL="https://alphacephei.com/vosk/models/$VOICE_MODEL.zip"
VOICE_MODEL_ARCHIVE="$SRC/$VOICE_MODEL.zip"
VOICE_MODEL_DIR="$SRC/$VOICE_MODEL"

fail(){ echo "ERROR: $*" >&2; exit 1; }
log(){ printf '\n[DevNode01 Arch] %s\n' "$*"; }
need(){ command -v "$1" >/dev/null 2>&1 || fail "Missing command: $1"; }

[[ "$(uname -m)" == x86_64 ]] || fail "Build host must be Arch Linux x86_64."
command -v sudo >/dev/null 2>&1 || fail "Install sudo first (as root: pacman -S sudo), then rerun this script."
for p in athena/athena.go athena/go.mod athena-live/main.go athena-live/go.mod software-center/server.py ui/athena-shell.html ui/athena-shell.css ui/athena-shell.js; do
  [[ -s "$PROJECT_DIR/$p" ]] || fail "Missing DevNode01 source: $p"
done

HOST_PACKAGES=(archiso git go qemu-system-x86 edk2-ovmf python-pillow sudo curl)
missing=()
for p in "${HOST_PACKAGES[@]}"; do pacman -Q "$p" >/dev/null 2>&1 || missing+=("$p"); done
if (( ${#missing[@]} )); then
  read -r -p "Install/update host packages with pacman: ${missing[*]} ? [y/N] " answer
  [[ "$answer" =~ ^[Yy]$ ]] || fail "Install the required host packages and rerun."
  sudo pacman -Syu --needed "${missing[@]}"
fi
for p in git go curl sha256sum mkarchiso qemu-system-x86_64 python3; do need "$p"; done
python3 - <<'PY' || fail "Install python-pillow for QEMU screenshot validation."
from PIL import Image, ImageChops
PY
[[ -d /usr/share/archiso/configs/releng ]] || fail "ArchISO releng profile not found. Install archiso."

mkdir -p "$BUILD_ROOT" "$SRC" "$DIST"
log "Run Go tests and compile Athena components"
(
  cd "$PROJECT_DIR/athena"
  go test ./...
  CGO_ENABLED=0 GOOS=linux GOARCH=amd64 GOAMD64=v1 go build -trimpath -ldflags="-s -w" -o "$SRC/athena" .
)
(
  cd "$PROJECT_DIR/athena-live"
  go test ./...
  CGO_ENABLED=0 GOOS=linux GOARCH=amd64 GOAMD64=v1 go build -trimpath -ldflags="-s -w" -o "$SRC/athena-live" .
)
log "Verify the Athena bridge executable on the build host"
[[ -s "$SRC/athena-live" && -x "$SRC/athena-live" ]] || fail "Athena bridge binary is missing or not executable after Go build."
bridge_version="$("$SRC/athena-live" --version)" || fail "The freshly built Athena bridge cannot execute on the build host."
[[ "$bridge_version" == "Athena Local Bridge 0.1.0-alpha.3" ]] || fail "Unexpected Athena bridge version: $bridge_version"
printf '%s\n' "$bridge_version"
python3 -m py_compile "$PROJECT_DIR/software-center/server.py"

log "Download and verify the offline Llama 3.2 model"
if [[ ! -s "$SRC/$MODEL" ]]; then
  curl --fail --location --retry 3 --output "$SRC/$MODEL.part" "$MODEL_URL"
  mv "$SRC/$MODEL.part" "$SRC/$MODEL"
fi
echo "$MODEL_SHA  $SRC/$MODEL" | sha256sum --check -
if [[ ! -s "$SRC/llama-license.txt" ]]; then
  curl --fail --location --retry 3 --output "$SRC/llama-license.txt" \
    https://raw.githubusercontent.com/meta-llama/llama-models/main/models/llama3_2/LICENSE
fi
[[ -s "$SRC/llama-license.txt" ]] || fail "Llama 3.2 license was not downloaded."

log "Download and verify the offline English Vosk voice model"
if [[ ! -s "$VOICE_MODEL_ARCHIVE" ]]; then
  curl --fail --location --retry 3 --output "$VOICE_MODEL_ARCHIVE.part" "$VOICE_MODEL_URL"
  mv "$VOICE_MODEL_ARCHIVE.part" "$VOICE_MODEL_ARCHIVE"
fi
echo "$VOICE_MODEL_SHA  $VOICE_MODEL_ARCHIVE" | sha256sum --check -
if [[ ! -s "$VOICE_MODEL_DIR/am/final.mdl" ]]; then
  rm -rf "$VOICE_MODEL_DIR"
  python3 - "$VOICE_MODEL_ARCHIVE" "$SRC" "$VOICE_MODEL" <<'PYVOICE'
import pathlib, sys, zipfile
archive, destination, expected_root = sys.argv[1:]
destination = pathlib.Path(destination).resolve()
with zipfile.ZipFile(archive) as bundle:
    members = bundle.namelist()
    for name in members:
        target = (destination / name).resolve()
        if target != destination and destination not in target.parents:
            raise SystemExit("Unsafe path in Vosk model archive: " + name)
    bundle.extractall(destination)
model = destination / expected_root
if not (model / "am" / "final.mdl").is_file():
    raise SystemExit("Vosk model archive does not contain the expected English acoustic model.")
PYVOICE
fi
[[ -s "$VOICE_MODEL_DIR/am/final.mdl" ]] || fail "English Vosk model extraction failed."
if [[ ! -s "$SRC/vosk-model-license.txt" ]]; then
  curl --fail --location --retry 3 --output "$SRC/vosk-model-license.txt" https://www.apache.org/licenses/LICENSE-2.0.txt
fi
[[ -s "$SRC/vosk-model-license.txt" ]] || fail "Vosk model license was not downloaded."

log "Create ArchISO profile from the official releng profile"
rm -rf "$PROFILE"
mkdir -p "$PROFILE"
cp -a /usr/share/archiso/configs/releng/. "$PROFILE/"

# Replace upstream ArchISO boot-menu titles with the DevNode01 product identity.
shopt -s nullglob
for entry in "$PROFILE"/efiboot/loader/entries/*.conf; do
  sed -i -E 's/^title[[:space:]]+.*/title DevNode01 OS (UEFI)/' "$entry"
done
shopt -u nullglob

cat > "$PROFILE/packages.x86_64" <<'PKGS'
base
mkinitcpio
mkinitcpio-archiso
mkinitcpio-nfs-utils
nbd
pv
syslinux
linux
linux-firmware
amd-ucode
intel-ucode
archlinux-keyring
bash
sudo
networkmanager
network-manager-applet
wpa_supplicant
bluez
bluez-utils
xorg-server
xorg-xinit
xorg-xrandr
xorg-xsetroot
xf86-video-amdgpu
xf86-video-fbdev
xf86-input-libinput
mesa
vulkan-radeon
vulkan-intel
vulkan-icd-loader
vulkan-tools
libva-mesa-driver
mesa-utils
firefox
openbox
tint2
rofi
xterm
lxsession
polkit
dbus
pipewire
pipewire-alsa
pipewire-pulse
wireplumber
alsa-utils
pavucontrol
thunar
xdg-utils
xdg-user-dirs
python
python-pillow
plymouth
python-vosk
ffmpeg
git
curl
wget
ca-certificates
which
procps-ng
pciutils
usbutils
util-linux
kmod
btrfs-progs
dosfstools
mtools
parted
bubblewrap
cmake
meson
ninja
pkgconf
gcc
make
go
rust
cargo
llama-cpp
ttf-dejavu
ttf-liberation
noto-fonts
noto-fonts-emoji
PKGS

cat >> "$PROFILE/profiledef.sh" <<PROFILEDEF

# DevNode01 product overrides: UEFI-only, Arch-native.
iso_name="devnode01"
iso_label="DEVNODE01_$(date +%Y%m)"
iso_publisher="DevNode01 OÜ"
iso_application="DevNode01 OS - Arch Live"
iso_version="$RELEASE"
install_dir="devnode01"
arch="x86_64"
bootmodes=('uefi.systemd-boot')
PROFILEDEF
shopt -s nullglob
for entry in "$PROFILE"/efiboot/loader/entries/*.conf; do
  # Hide verbose kernel output behind the branded Plymouth splash.
  sed -i -E '/^options[[:space:]]/ {
    s/[[:space:]]+quiet([[:space:]]|$)/ /g
    s/[[:space:]]+splash([[:space:]]|$)/ /g
    s/[[:space:]]+loglevel=[^[:space:]]+//g
    s/[[:space:]]+systemd\.show_status=[^[:space:]]+//g
    s/[[:space:]]+systemd\.log_level=[^[:space:]]+//g
    s/[[:space:]]+systemd\.log_target=[^[:space:]]+//g
    s/[[:space:]]+rd\.udev\.log_level=[^[:space:]]+//g
    s/[[:space:]]+console=ttyS0([^[:space:]]*)//g
    s/[[:space:]]+/ /g
    s/[[:space:]]*$//
    s/$/ quiet splash loglevel=3 systemd.show_status=false rd.udev.log_level=3/
  }' "$entry"
done
shopt -u nullglob

A="$PROFILE/airootfs"
mkdir -p "$A/usr/bin" "$A/usr/share/plymouth/themes/devnode01" "$A/usr/share/devnode01/ui" "$A/usr/share/devnode01/models" "$A/usr/share/devnode01/voice" \
  "$A/usr/share/licenses/devnode01" "$A/usr/share/licenses/llama3.2" "$A/usr/share/licenses/vosk" "$A/usr/share/doc/devnode01" \
  "$A/usr/local/lib/devnode01/software-center" "$A/usr/local/bin" "$A/etc/devnode01" \
  "$A/etc/skel" "$A/etc/systemd/system/multi-user.target.wants" \
  "$A/etc/systemd/system/getty@tty1.service.d" "$A/usr/lib/tmpfiles.d" \
  "$A/etc/systemd/journald.conf.d"

log "Stage Athena, local model, Software Store and DevNode01 UI"
install -m 0755 "$SRC/athena" "$A/usr/bin/athena"
install -m 0755 "$SRC/athena-live" "$A/usr/bin/athena-live"
[[ -x "$A/usr/bin/athena-live" ]] || fail "Staged /usr/bin/athena-live is missing or not executable."
staged_bridge_version="$("$A/usr/bin/athena-live" --version)" || fail "Staged Athena bridge cannot execute; refusing to build an ISO with a broken AI service."
[[ "$staged_bridge_version" == "$bridge_version" ]] || fail "Staged Athena bridge does not match the freshly built executable."
log "Verified staged Athena bridge: $staged_bridge_version"
install -m 0644 "$SRC/$MODEL" "$A/usr/share/devnode01/models/$MODEL"
install -m 0644 "$SRC/llama-license.txt" "$A/usr/share/licenses/llama3.2/LICENSE"
cp -a "$VOICE_MODEL_DIR" "$A/usr/share/devnode01/voice/"
install -m 0644 "$SRC/vosk-model-license.txt" "$A/usr/share/licenses/vosk/LICENSE-2.0.txt"
cat > "$A/usr/share/licenses/vosk/MODEL-NOTICE.txt" <<VOSKNOTICE
Vosk small English (US) speech recognition model: $VOICE_MODEL
Upstream: https://alphacephei.com/vosk/models
Model archive SHA-256: $VOICE_MODEL_SHA
The upstream Vosk model list identifies this model as Apache-2.0.
VOSKNOTICE
install -m 0644 "$PROJECT_DIR/THIRD_PARTY_NOTICES.md" "$A/usr/share/licenses/devnode01/THIRD_PARTY_NOTICES.md"
install -m 0644 "$PROJECT_DIR/PUBLIC-NOTICE.md" "$A/usr/share/licenses/devnode01/PUBLIC-NOTICE.md"
install -m 0644 "$REPO_ROOT/assets/devnode01-logo.webp" "$A/usr/share/plymouth/themes/devnode01/devnode01-logo.webp"
install -m 0644 "$REPO_ROOT/assets/devnode01-boot-branding.webp" "$A/usr/share/plymouth/themes/devnode01/devnode01-boot-branding.webp"
install -m 0644 "$PROJECT_DIR/plymouth/devnode01.plymouth" "$A/usr/share/plymouth/themes/devnode01/devnode01.plymouth"
install -m 0644 "$PROJECT_DIR/plymouth/devnode01.script" "$A/usr/share/plymouth/themes/devnode01/devnode01.script"
install -m 0755 "$SCRIPT_DIR/generate-plymouth-splash.py" "$A/usr/local/bin/devnode01-generate-plymouth-splash"
install -m 0644 "$PROJECT_DIR/ui/athena-shell.html" "$A/usr/share/devnode01/ui/athena-shell.html"
sed -i 's/x86_64 · Legacy BIOS · UEFI/x86_64 · UEFI LIVE/g' "$A/usr/share/devnode01/ui/athena-shell.html"
install -m 0644 "$PROJECT_DIR/ui/athena-shell.css" "$A/usr/share/devnode01/ui/athena-shell.css"
install -m 0644 "$PROJECT_DIR/ui/athena-shell.js" "$A/usr/share/devnode01/ui/athena-shell.js"
install -m 0644 "$PROJECT_DIR/ui/design-system.md" "$A/usr/share/doc/devnode01/design-system.md"
install -m 0644 "$PROJECT_DIR/config/apps.catalog" "$A/etc/devnode01/apps.catalog"
install -m 0755 "$PROJECT_DIR/software-center/server.py" "$A/usr/local/lib/devnode01/software-center/server.py"
install -m 0644 "$PROJECT_DIR/docs/ATHENA-3D-VOICE-UX.md" "$A/usr/share/doc/devnode01/ATHENA-3D-VOICE-UX.md"
install -m 0644 "$PROJECT_DIR/docs/SOFTWARE-CENTER.md" "$A/usr/share/doc/devnode01/SOFTWARE-STORE.md"
echo "$MODEL_SHA  $MODEL" > "$A/usr/share/devnode01/models/model.sha256"

printf 'LANG=en_US.UTF-8\nLC_MESSAGES=en_US.UTF-8\n' > "$A/etc/locale.conf"
printf 'DevNode01 OS - Arch Live\\n\\l\\n' > "$A/etc/issue"

cat > "$A/etc/systemd/system/athena-llama.service" <<'UNIT'
[Unit]
Description=DevNode01 Athena Offline Llama Runtime
After=local-fs.target
Before=athena-live.service
[Service]
Type=simple
User=devnode
Group=devnode
Environment=HOME=/home/devnode
ExecStart=/usr/bin/llama-server -m /usr/share/devnode01/models/Llama-3.2-1B-Instruct-Q4_K_M.gguf --host 127.0.0.1 --port 8081 --ctx-size 2048 --threads 2 --parallel 1
Restart=on-failure
RestartSec=5
NoNewPrivileges=true
PrivateTmp=true
ProtectSystem=strict
ProtectHome=read-only
RestrictAddressFamilies=AF_INET AF_INET6 AF_UNIX
UMask=0077
[Install]
WantedBy=multi-user.target
UNIT
cat > "$A/etc/systemd/system/athena-live.service" <<'UNIT'
[Unit]
Description=DevNode01 Athena Local Bridge
# Keep the local UI/API available even if llama.cpp is still loading or fails.
Wants=athena-llama.service
After=athena-llama.service network.target
StartLimitIntervalSec=180
StartLimitBurst=5
[Service]
Type=simple
User=devnode
Group=devnode
Environment=HOME=/home/devnode
ExecStartPre=/usr/bin/test -x /usr/bin/athena-live
ExecStartPre=/usr/bin/test -r /usr/share/devnode01/ui/athena-shell.html
ExecStart=/usr/bin/athena-live
StandardOutput=journal
StandardError=journal
Restart=on-failure
RestartSec=8
NoNewPrivileges=true
PrivateTmp=true
ProtectSystem=strict
ProtectHome=read-only
RestrictAddressFamilies=AF_INET AF_INET6 AF_UNIX
LockPersonality=true
MemoryDenyWriteExecute=true
UMask=0077
[Install]
WantedBy=multi-user.target
UNIT
cat > "$A/usr/local/bin/devnode01-ready-check" <<'READY'
#!/usr/bin/env bash
set -Eeuo pipefail
end=$((SECONDS + 240))
while (( SECONDS < end )); do
  health="$(curl --fail --silent --max-time 2 http://127.0.0.1:3000/api/health 2>/dev/null || true)"
  if grep -q '"available":true' <<<"$health"; then
    logger -t devnode01 DEVNODE01_ATHENA_READY
    exit 0
  fi
  sleep 2
done
logger -t devnode01 DEVNODE01_ATHENA_NOT_READY
exit 1
READY
chmod 0755 "$A/usr/local/bin/devnode01-ready-check"
cat > "$A/etc/systemd/system/devnode01-ready.service" <<'UNIT'
[Unit]
Description=Verify DevNode01 Athena model readiness
Requires=athena-live.service
After=athena-live.service
[Service]
Type=oneshot
ExecStart=/usr/local/bin/devnode01-ready-check
TimeoutStartSec=250
RemainAfterExit=yes
[Install]
WantedBy=multi-user.target
UNIT

cat > "$A/etc/skel/.bash_profile" <<'PROFILE'
if [[ -z "${DISPLAY:-}" && "$(tty 2>/dev/null || true)" == "/dev/tty1" ]]; then
  mkdir -p /run/devnode01
  printf '\n[DevNode01] Starting graphical session; live Xorg/startx output follows.\n'
  dbus-run-session startx -- -nolisten tcp -noreset 2>&1 | tee /run/devnode01/startx.log
  startx_status=${PIPESTATUS[0]}
  printf '\n[DevNode01] Graphical session exited with status %s.\n' "$startx_status"
  printf '[DevNode01] Last 100 diagnostic lines from /run/devnode01/startx.log:\n'
  tail -n 100 /run/devnode01/startx.log
  printf '\n[DevNode01] The shell remains available for diagnosis.\n'
fi
PROFILE
cat > "$A/etc/skel/.xinitrc" <<'XINIT'
#!/bin/sh
set -eu
export DISPLAY=:0
export XDG_CURRENT_DESKTOP=DevNode01
export XDG_SESSION_TYPE=x11
export GTK_USE_PORTAL=1
uid="$(id -u)"
export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/$uid}"
umask 077
mkdir -p /run/devnode01/firefox-profile "$HOME/.local/share/applications"
pipewire >/run/devnode01/pipewire.log 2>&1 &
wireplumber >/run/devnode01/wireplumber.log 2>&1 &
pipewire-pulse >/run/devnode01/pipewire-pulse.log 2>&1 &
openbox-session >/run/devnode01/openbox.log 2>&1 &
wm_pid=$!
tint2 >/run/devnode01/tint2.log 2>&1 &
lxpolkit >/run/devnode01/lxpolkit.log 2>&1 &
nm-applet --indicator >/run/devnode01/nm-applet.log 2>&1 &
PYTHONPATH= PYTHONDONTWRITEBYTECODE=1 /usr/bin/python3 /usr/local/lib/devnode01/software-center/server.py >/run/devnode01/software-store.log 2>&1 &
store_pid=$!
attempt=0
until curl --fail --silent --max-time 2 http://127.0.0.1:8080/api/software/catalog >/dev/null; do
  attempt=$((attempt + 1))
  if [ "$attempt" -ge 60 ]; then
    logger -t devnode01 DEVNODE01_SOFTWARE_STORE_NOT_READY
    kill "$store_pid" "$wm_pid" 2>/dev/null || true
    exit 1
  fi
  sleep 1
done
logger -t devnode01 DEVNODE01_SOFTWARE_STORE_READY
logger -t devnode01 DEVNODE01_XORG_OK
logger -t devnode01 DEVNODE01_DESKTOP_READY
exec firefox --no-remote --profile /run/devnode01/firefox-profile --kiosk --private-window http://127.0.0.1:8080
XINIT
chmod 0755 "$A/etc/skel/.xinitrc"

mkdir -p "$A/usr/lib/firefox/distribution"
cat > "$A/usr/lib/firefox/distribution/policies.json" <<'POLICY'
{"policies":{"DisableTelemetry":true,"DisableFirefoxStudies":true,"DisablePocket":true,"DisableFirefoxAccounts":true,"PasswordManagerEnabled":false,"OfferToSaveLogins":false,"DisableAppUpdate":true}}
POLICY
cat > "$A/usr/lib/tmpfiles.d/devnode01.conf" <<'TMPFILES'
# Numeric ownership is required here: tmpfiles runs during package installation,
# before customize_airootfs.sh creates the devnode account (fixed UID/GID 1000).
d /run/devnode01 0750 1000 1000 -
d /run/devnode01/apps 0750 1000 1000 -
d /run/devnode01/firefox-profile 0700 1000 1000 -
d /run/devnode01/software-center 0700 1000 1000 -
TMPFILES
cat > "$A/etc/systemd/system/getty@tty1.service.d/autologin.conf" <<'GETTY'
[Service]
ExecStart=
ExecStart=-/usr/bin/agetty --autologin devnode --noclear %I $TERM
GETTY
cat > "$A/etc/systemd/journald.conf.d/devnode01-console.conf" <<'JOURNAL'
[Journal]
ForwardToConsole=yes
TTYPath=/dev/console
MaxLevelConsole=info
JOURNAL

cat > "$A/root/customize_airootfs.sh" <<'CUSTOMIZE'
#!/usr/bin/env bash
set -Eeuo pipefail
for group in wheel audio video render input storage optical; do
  getent group "$group" >/dev/null 2>&1 || groupadd "$group"
done
if ! id devnode >/dev/null 2>&1; then
  if getent passwd 1000 >/dev/null 2>&1; then
    echo "ERROR: UID 1000 is already occupied; cannot safely assign DevNode01 runtime ownership." >&2
    exit 1
  fi
  useradd --create-home --uid 1000 --user-group --groups wheel,audio,video,render,input,storage,optical --shell /bin/bash devnode
else
  if [[ "$(id -u devnode)" != "1000" ]]; then
    echo "ERROR: Existing devnode account must use UID 1000 for runtime tmpfiles ownership." >&2
    exit 1
  fi
  usermod --append --groups wheel,audio,video,render,input,storage,optical devnode
fi
passwd --lock devnode >/dev/null 2>&1 || true
# This is a non-installable, RAM-only Live OS. Enable sudo for the local console user.
# Do not reuse this NOPASSWD policy in an installable or multi-user server image.
install -d -m 0750 /etc/sudoers.d
printf '%s\n' 'devnode ALL=(ALL:ALL) NOPASSWD: ALL' > /etc/sudoers.d/10-devnode-live
chmod 0440 /etc/sudoers.d/10-devnode-live
visudo -cf /etc/sudoers.d/10-devnode-live
# Generate the full-screen branded splash and activate the Plymouth theme.
python3 /usr/local/bin/devnode01-generate-plymouth-splash
ln -sfn /usr/share/plymouth/themes/devnode01/devnode01.plymouth /usr/share/plymouth/themes/default.plymouth
install -d -m 0755 /etc/plymouth
cat > /etc/plymouth/plymouthd.conf <<'PLYMOUTHCONF'
[Daemon]
Theme=devnode01
ShowDelay=0
DeviceTimeout=8
PLYMOUTHCONF
# Load Plymouth from the initramfs before the real root is mounted.
if grep -q '^HOOKS=' /etc/mkinitcpio.conf; then
  sed -i -E '/^HOOKS=/ {
    s/(^|[[:space:]])plymouth([[:space:]]|$)/ /g
    s/[[:space:]]filesystems([[:space:]]|$)/ plymouth filesystems/
  }' /etc/mkinitcpio.conf
  mkinitcpio -P
fi
install -d -o devnode -g devnode -m 0700 /home/devnode/.local/share/applications
cp -f /etc/skel/.bash_profile /home/devnode/.bash_profile
cp -f /etc/skel/.xinitrc /home/devnode/.xinitrc

# Install a global Openbox shortcut; it remains available while Firefox runs in kiosk mode.
install -d -o devnode -g devnode -m 0700 /home/devnode/.config/openbox
python3 - <<'PYOPENBOX'
import pathlib
import xml.etree.ElementTree as ET

source = pathlib.Path("/etc/xdg/openbox/rc.xml")
target = pathlib.Path("/home/devnode/.config/openbox/rc.xml")
if not source.is_file():
    raise SystemExit("Openbox default rc.xml is missing; cannot configure the terminal shortcut.")
tree = ET.parse(source)
root = tree.getroot()
keyboard = root.find("keyboard")
if keyboard is None:
    # Some minimal Openbox configurations omit the optional keyboard node.
    # Create it so the global Ctrl+Alt+T binding can be installed safely.
    keyboard = ET.SubElement(root, "keyboard")
for binding in list(keyboard.findall("keybind")):
    if binding.get("key", "").lower() == "c-a-t":
        keyboard.remove(binding)
binding = ET.SubElement(keyboard, "keybind", {"key": "C-A-t"})
action = ET.SubElement(binding, "action", {"name": "Execute"})
ET.SubElement(action, "command").text = "xterm"
ET.indent(tree, space="  ")
tree.write(target, encoding="UTF-8", xml_declaration=True)
PYOPENBOX
chown -R devnode:devnode /home/devnode/.config
chown -R devnode:devnode /home/devnode
chmod 0700 /home/devnode
mkdir -p /etc/systemd/system/multi-user.target.wants /etc/systemd/system/getty.target.wants
ln -sfn /usr/lib/systemd/system/NetworkManager.service /etc/systemd/system/multi-user.target.wants/NetworkManager.service
for unit in athena-llama.service athena-live.service devnode01-ready.service; do
  ln -sfn "/etc/systemd/system/$unit" "/etc/systemd/system/multi-user.target.wants/$unit"
done
ln -sfn /usr/lib/systemd/system/getty@.service /etc/systemd/system/getty.target.wants/getty@tty1.service
ln -sfn /usr/lib/systemd/system/graphical.target /etc/systemd/system/default.target
sed -i 's/^#en_US.UTF-8 UTF-8/en_US.UTF-8 UTF-8/' /etc/locale.gen
sed -i 's/^#el_GR.UTF-8 UTF-8/el_GR.UTF-8 UTF-8/' /etc/locale.gen
locale-gen
# Set product identity only after pacman has installed the filesystem package.
# /usr/lib/os-release is owned by filesystem; staging it in airootfs causes a pacman conflict.
cat > /usr/lib/os-release <<'OSREL'
NAME="DevNode01 OS"
PRETTY_NAME="DevNode01 OS - Arch Live"
ID=devnode01
ID_LIKE=arch
ANSI_COLOR="0;36"
HOME_URL="https://papadimitriou.pro"
DOCUMENTATION_URL="https://github.com/vasilispapadimitriou2-dotcom/DevNode01-OU"
SUPPORT_URL="https://github.com/vasilispapadimitriou2-dotcom/DevNode01-OU/issues"
VARIANT="PC Live"
VARIANT_ID=pc-live
OSREL
CUSTOMIZE
chmod 0755 "$A/root/customize_airootfs.sh"

cat > "$A/usr/share/devnode01/build-info.txt" <<INFO
Product: DevNode01 OS - Arch Live
Release: $RELEASE
Base: Arch Linux x86_64 (ArchISO, systemd, pacman)
Boot: UEFI systemd-boot; non-installable hybrid ISO/USB
Desktop: Xorg + Openbox + Firefox kiosk with DevNode01 WebGL shell and floating Dock Station
Athena: bundled offline Llama 3.2 1B Instruct GGUF Q4_K_M via llama.cpp; local Go bridge; UI bridge starts independently of model readiness
Software Store: local Python source-build interface; CMake, Meson, Cargo, Go; bubblewrap isolation
Storage: ArchISO Live overlay; no installer or automatic internal-disk write
Model SHA-256: $MODEL_SHA
Voice input: Vosk offline English (US) speech-to-text; maximum recording length 20 seconds
Voice model: $VOICE_MODEL
Voice model SHA-256: $VOICE_MODEL_SHA
INFO

log "Build Arch-native UEFI Live ISO with mkarchiso"
sudo rm -rf "$WORK"; mkdir -p "$WORK"
sudo mkarchiso -v -w "$WORK" -o "$DIST" "$PROFILE"
sudo chown -R "$(id -u):$(id -g)" "$BUILD_ROOT" "$DIST"
ISO="$(find "$DIST" -maxdepth 1 -type f -name "devnode01-$RELEASE-x86_64.iso" -print -quit)"
[[ -n "$ISO" && -s "$ISO" ]] || fail "mkarchiso did not produce the ISO."
IMG="$DIST/devnode01-arch-live-$RELEASE-x86_64.img"
rm -f "$IMG"; ln "$ISO" "$IMG"
sha256sum "$ISO" > "$ISO.sha256"; sha256sum "$IMG" > "$IMG.sha256"

log "QEMU/OVMF UEFI USB and desktop validation"
OVMF_CODE="$(find /usr/share/edk2 -type f \( -name OVMF_CODE.4m.fd -o -name OVMF_CODE.fd \) -print -quit 2>/dev/null || true)"
[[ -n "$OVMF_CODE" ]] || fail "OVMF_CODE not found; install edk2-ovmf."
OVMF_DIR="$(dirname "$OVMF_CODE")"
if [[ "$OVMF_CODE" == *4m.fd ]]; then OVMF_VARS="$OVMF_DIR/OVMF_VARS.4m.fd"; else OVMF_VARS="$OVMF_DIR/OVMF_VARS.fd"; fi
[[ -s "$OVMF_VARS" ]] || fail "Matching OVMF_VARS not found."
QD="$(mktemp -d "${TMPDIR:-/tmp}/devnode01-qemu.XXXXXX")"
QLOG="$DIST/qemu-uefi-usb.log"; PPM="$QD/desktop.ppm"; PNG="$DIST/devnode01-arch-live-qemu-gui.png"
cp "$OVMF_VARS" "$QD/OVMF_VARS.fd"
qemu-system-x86_64 -machine q35,accel=tcg -m 6144 -smp 4 -device virtio-vga \
  -drive "if=none,id=usbboot,format=raw,readonly=on,file=$IMG" \
  -device qemu-xhci,id=usb-controller -device usb-storage,drive=usbboot,bootindex=1 \
  -boot order=c -display vnc=127.0.0.1:1 -serial "file:$QLOG" \
  -monitor "unix:$QD/monitor.sock,server,nowait" -no-reboot \
  -drive "if=pflash,format=raw,unit=0,readonly=on,file=$OVMF_CODE" \
  -drive "if=pflash,format=raw,unit=1,file=$QD/OVMF_VARS.fd" > "$QD/qemu-stderr.log" 2>&1 &
QPID=$!
cleanup(){ kill "$QPID" 2>/dev/null || true; wait "$QPID" 2>/dev/null || true; rm -rf "$QD"; }
trap cleanup EXIT
ready=0; end=$((SECONDS + 360))
while (( SECONDS < end )); do
  if grep -q DEVNODE01_DESKTOP_READY "$QLOG" 2>/dev/null && \
     grep -q DEVNODE01_SOFTWARE_STORE_READY "$QLOG" 2>/dev/null && \
     grep -q DEVNODE01_ATHENA_READY "$QLOG" 2>/dev/null; then ready=1; break; fi
  kill -0 "$QPID" 2>/dev/null || break
  sleep 2
done
if (( ready != 1 )); then
  echo "QEMU did not confirm Desktop + Athena + Software Store readiness." >&2
  cat "$QLOG" >&2 || true; cat "$QD/qemu-stderr.log" >&2 || true
  exit 1
fi
sleep 8
python3 - "$QD/monitor.sock" "$PPM" <<'PYSCREEN'
import os, socket, sys, time
path, ppm = sys.argv[1:3]
s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM); s.settimeout(1)
end = time.monotonic() + 15
while True:
    try: s.connect(path); break
    except OSError:
        if time.monotonic() > end: raise SystemExit("QEMU monitor socket unavailable.")
        time.sleep(.2)
def prompt(label, timeout):
    data = bytearray(); end = time.monotonic() + timeout
    while time.monotonic() < end:
        try: part = s.recv(4096)
        except socket.timeout: continue
        if not part: raise SystemExit("QEMU monitor closed while waiting for " + label)
        data.extend(part)
        if b"(qemu)" in data: return bytes(data)
    raise SystemExit("Timed out waiting for QEMU " + label + ": " + data.decode(errors="replace"))
try:
    prompt("initial prompt", 15)
    s.sendall(("screendump " + ppm + chr(10)).encode())
    reply = prompt("screendump response", 20)
    if b"Error" in reply or b"failed" in reply.lower(): raise SystemExit(reply.decode(errors="replace"))
finally: s.close()
end = time.monotonic() + 10
while not os.path.isfile(ppm) or os.path.getsize(ppm) < 1024:
    if time.monotonic() > end: raise SystemExit("QEMU did not create its PPM screenshot.")
    time.sleep(.2)
PYSCREEN
python3 - "$PPM" "$PNG" <<'PYPNG'
import os, sys
from PIL import Image, ImageChops
src, dst = sys.argv[1:3]
with Image.open(src) as original:
    im = original.convert("RGB"); w, h = im.size
    if w < 800 or h < 600: raise SystemExit(f"Screenshot too small: {w}x{h}")
    flat = Image.new("RGB", im.size, im.getpixel((0,0)))
    if ImageChops.difference(im, flat).getbbox() is None: raise SystemExit("Screenshot is uniform.")
    hist = im.convert("L").histogram(); visible = sum(hist[48:]) / (w*h)
    if visible < .01: raise SystemExit(f"Screenshot effectively black: {visible:.2%}")
    im.save(dst, format="PNG", optimize=True)
with Image.open(dst) as check: check.verify()
print(f"Verified Arch Live desktop screenshot: {w}x{h}; visible={visible:.1%}")
PYPNG
for marker in DEVNODE01_XORG_OK DEVNODE01_DESKTOP_READY DEVNODE01_SOFTWARE_STORE_READY DEVNODE01_ATHENA_READY; do
  grep -q "$marker" "$QLOG" || fail "Missing QEMU marker: $marker"
done
sha256sum "$PNG" > "$PNG.sha256"
cat > "$DIST/build-info.txt" <<INFO
Product: DevNode01 OS - Arch Live
Release: $RELEASE
Base: Arch Linux x86_64 / ArchISO / systemd / pacman
Athena: local/offline Llama 3.2 1B Q4_K_M via llama.cpp
Software Store: source build manager (CMake, Meson, Cargo, Go) sandboxed with bubblewrap
UI: DevNode01 WebGL shell, responsive layout, local-only interface
QEMU UEFI/OVMF: PASS
Desktop: DEVNODE01_DESKTOP_READY
Software Store: DEVNODE01_SOFTWARE_STORE_READY
Athena: DEVNODE01_ATHENA_READY
Voice input: Vosk offline English (US) speech-to-text; microphone test pending
Voice model: $VOICE_MODEL
Voice model SHA-256: $VOICE_MODEL_SHA
Speech output: not included in this alpha
Model SHA-256: $MODEL_SHA
Physical HP t630 validation: pending
INFO
log "BUILD COMPLETE: ISO, USB image alias, checksums and GUI evidence"
ls -lh "$ISO" "$ISO.sha256" "$IMG" "$IMG.sha256" "$PNG" "$PNG.sha256" "$QLOG" "$DIST/build-info.txt"
echo "The script did not write to a USB drive or internal disk."
echo "After checking the target device, write manually, e.g.: sudo dd if='$IMG' of=/dev/sdX bs=4M status=progress conv=fsync && sync"
