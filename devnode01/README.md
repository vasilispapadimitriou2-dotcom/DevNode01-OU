# DevNode01 OS — Arch Live Desktop

**Owner:** DevNode01 OÜ  
**Target:** x86_64 PC · UEFI  
**Build:** 0.3.0-alpha.1 engineering preview

DevNode01 OS is a lightweight, Live-only Arch Linux desktop. It boots directly into an IceWM session and runs from the Live environment. It does not include an installer and is not designed to install itself onto an internal disk.

## Product scope

- x86_64 UEFI PC Live ISO only.
- IceWM desktop with LightDM automatic Live login.
- Lightweight desktop focused on DevNode01 Cloud Workspaces.
- Desktop shortcut opens https://workspaces.devnode01.eu.
- AppImage runtime compatibility through FUSE 2 and FUSE 3.
- Same DevNode01 logo artwork is used for desktop wallpaper and Plymouth boot branding.
- No Calamares, installer, partitioning workflow, Athena, Llama, Vosk or offline AI services.
- The build script does not create an installable target root, partition disks, or write to USB/internal drives.

## Build

Build on an up-to-date Arch Linux x86_64 host (CachyOS is Arch-based):

```bash
sudo pacman -Syu --needed archiso squashfs-tools git python-pillow
git clone https://github.com/vasilispapadimitriou2-dotcom/DevNode01-OU.git
cd DevNode01-OU
git checkout devnode01/arch-live
bash devnode01/scripts/build.sh
```

The build script:
1. Copies the official ArchISO releng profile.
2. Installs the DevNode01 Live package manifest.
3. Configures the devnode Live account, LightDM, IceWM, NetworkManager and desktop shortcut.
4. Applies DevNode01 artwork to the wallpaper and Plymouth theme.
5. Builds a UEFI Live ISO with ArchISO and writes SHA-256 checksums.

Output: `devnode01/dist/`

## Safety and limitations

- This release is Live-only and has no installer.
- Do not use third-party tools to write the image to a disk unless you intend to overwrite that target.
- Test the ISO in QEMU/OVMF and on spare hardware before public release.
- Hardware support, Wi-Fi, graphics, audio, AppImage execution and Plymouth appearance still require validation.
- Secure Boot is not configured in this development release.

## Upstream

The Live image is built with ArchISO's `releng` profile. DevNode01 maintains its own package manifest, branding and Live desktop configuration.
