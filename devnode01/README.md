# DevNode01 OS — Arch Live + Calamares

**Owner:** DevNode01 OÜ  
**Target:** x86_64 PC · UEFI  
**Build:** 0.2.0-alpha.1 engineering preview

DevNode01 OS is a lightweight Arch Linux desktop distribution with an installable target system. The Live ISO is built with ArchISO. Calamares installs a separate clean Arch root filesystem assembled with `pacstrap`; it does not copy the temporary Live session onto the computer.

## Product scope

- x86_64 UEFI PC Live ISO and Calamares installation.
- IceWM desktop with LightDM.
- Lightweight desktop focused on launching DevNode01 Cloud Workspaces.
- Desktop shortcut opens https://workspaces.devnode01.eu.
- AppImage runtime compatibility through FUSE 2 and FUSE 3.
- Same DevNode01 logo artwork is used for desktop wallpaper and Plymouth boot branding.
- No Athena, Llama, Vosk or offline AI services are included in this build.
- The installer presents disk/partition choices through Calamares. No disk is written automatically by the build script.

## Build

Build on an up-to-date Arch Linux x86_64 host:

```bash
sudo pacman -Syu --needed archiso arch-install-scripts squashfs-tools git python-pillow
git clone https://github.com/vasilispapadimitriou2-dotcom/DevNode01-OU.git
cd DevNode01-OU
git checkout devnode01/arch-live
bash devnode01/scripts/build.sh
```

The build script:
1. Fetches the ALCI upstream repository and records the exact reference commit.
2. Validates package names against the enabled Arch repositories.
3. Creates a clean install root with pacstrap.
4. Embeds that root as a SquashFS image for Calamares' unpackfs module.
5. Builds the UEFI ISO with ArchISO and writes SHA-256 checksums.

Output: `devnode01/dist/`

The build uses the local configuration under `devnode01/calamares/` and package manifest `devnode01/packages/arch-live-packages.txt`.

## Safety and testing

- The build script does not write to USB devices or internal disks.
- Calamares is an installer and can erase or repartition a disk only after the user selects the target and confirms the installation.
- Test the ISO in QEMU/OVMF before installing on physical hardware.
- Physical hardware, Wi-Fi, graphics, audio, AppImage execution, Calamares partitioning and post-install boot still require validation. An ISO build completing successfully is not by itself proof that installation works on every PC.
- Secure Boot is not configured in this development release.

## Upstream

The Calamares/ArchISO integration approach is informed by the Arch Linux Calamares Installer project: https://github.com/arch-linux-calamares-installer/alci-iso. DevNode01 maintains its own package manifest, branding and Calamares configuration.
