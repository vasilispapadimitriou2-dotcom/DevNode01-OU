# DevNode01 — PC Edition Roadmap

The current product direction is a lightweight, installable x86_64 Arch Linux desktop focused on the DevNode01 Cloud Workspaces service. The former Athena/Llama/Vosk and Software Center scope is retired from this edition.

## Phase 1 — Arch Live foundation

- ArchISO UEFI x86_64 Live image.
- IceWM desktop with LightDM.
- NetworkManager, common graphics/input support, audio stack and Firefox.
- AppImage execution support through FUSE 2 and FUSE 3.
- DevNode01 Cloud Workspaces desktop shortcut: https://workspaces.devnode01.eu.
- Shared DevNode01 logo artwork for desktop wallpaper and Plymouth boot splash.

## Phase 2 — Calamares installation

- Use the Arch Linux Calamares Installer (ALCI) repository and ArchISO integration pattern.
- Maintain DevNode01-owned Calamares settings, module configuration and branding.
- Build a clean target Arch root filesystem separately with pacstrap.
- Embed the target root as SquashFS and install it through Calamares unpackfs.
- Require explicit user disk/partition selection; no destructive action is preselected.
- Install GRUB for UEFI and generate target initramfs before packaging.
- Verify installation in QEMU/OVMF before physical-device testing.

## Phase 3 — Validation and release

- Verify Live boot and desktop startup in QEMU/OVMF.
- Complete a full Calamares install to a disposable virtual disk.
- Verify first boot, LightDM/IceWM, network, audio, wallpaper and Workspaces launcher.
- Test AppImage execution and FUSE compatibility.
- Validate on HP t630 and at least one reference PC.
- Publish checksums, package manifest, upstream ALCI commit and known limitations.

## Deferred product lines

- Server/headless edition.
- Secure Boot signing and key management.
- Persistent software repository and automatic update service.
- Additional architectures beyond x86_64 UEFI.

A successful ISO build is not sufficient to call the installer production-ready. Installation, first boot and physical hardware validation remain required release gates.
