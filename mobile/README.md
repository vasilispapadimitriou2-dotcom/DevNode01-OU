# DevNode01 Mobile

**Project:** DevNode01 Mobile OS  
**Maintainer / original project:** DevNode01 OÜ  
**Status:** M1 host-build scaffold committed; execution pending  
**First modern device target:** PINE64 PinePhone (Allwinner A64 / ARM64)  
**First legacy device target:** Nokia N9 (RM-696, codename Lankku)

DevNode01 Mobile is a separate mobile operating-system workstream alongside DevNode01 PC Live. It will share project identity, release discipline, security principles and selected user-space components, but it will not assume that the PC kernel, image layout, boot chain or desktop UI can be reused on phones.

## Two development tracks

### Track A — Supported modern Linux phones

Use **Nura** (formerly postmarketOS) as the primary upstream reference for device-port structure, mobile user interfaces, packaging and mainline-kernel practices. Prefer already-supported devices and upstream work over creating a fork of the complete platform.

Nura is not a universal phone image. Its release page lists device-specific images and explicitly distinguishes community, stable, edge and testing devices. A device must be selected from the current device catalogue before any image is installed.

The first modern target is the original PINE64 PinePhone, not the PinePhone Pro. Its host build and QEMU test scaffold is documented in [mobile/pinephone/README.md](pinephone/README.md). It uses Nura/pmbootstrap with Phosh and remains a Testing-category target upstream; no image is claimed built until the host script completes.

### Track B — Nokia N9 legacy port

The Nokia N9 is a distinct legacy ARM platform. Its hardware profile is TI OMAP3630 / ARMv7, with 1 GB RAM, 480 × 854 display and PowerVR SGX530 graphics. It requires its own boot-chain, kernel, device-tree, firmware and hardware-validation work.

The current Nura install page lists the Nokia **N900**, not the Nokia **N9**. Do not select or flash an N900 image on an N9. The N9 has historical postmarketOS/Nura porting work, but that is not evidence of a maintained, currently installable Nura release for the N9.

The Maemo Leste Nokia N9 device page records codename Lankku, SoC OMAP3630 and 1 GB RAM, while its status is TODO and installation is marked work in progress. This makes its device notes and historical community work useful research material, not a ready-made production image.

## Initial engineering principles

1. **Preserve the original phone.** Keep MeeGo Harmattan recoverable. No partition changes, bootloader replacement, kernel flash or eMMC write until there is a verified backup and a tested recovery route.
2. **Bring up hardware incrementally.** First prove boot, serial/early console, display, touch, storage, USB and charging. Then investigate Wi-Fi, Bluetooth, audio, sensors and telephony. Camera and 3D acceleration are later goals.
3. **Prefer upstream components.** Reuse Linux kernel, device-tree, Nura/postmarketOS, Maemo Leste and open-source drivers where their current state and licences permit.
4. **Do not assume proprietary GPU support.** The PowerVR SGX530 path must be assessed separately; the initial UI must remain usable with software rendering.
5. **Keep the mobile build separate.** Use a device-specific image and cross-build pipeline. Do not change the existing DevNode01 PC Live Build #112 workflow.

## First milestones

- **M0 — Research baseline:** record hardware, boot chain, known ports, source references, risks and exact device identity.
- **M1 — Reproducible host build:** create a cross-build environment and a minimal ARMHF root filesystem; validate the root filesystem without writing to the phone.
- **M2 — Safe boot proof:** confirm a documented recovery path, then attempt a non-destructive boot method where the device supports it.
- **M3 — Minimal usable shell:** display, touchscreen, power management, keyboard, networking and a lightweight mobile shell.
- **M4 — Device services:** audio, Bluetooth, Wi-Fi, sensors, modem, calls, SMS, GPS and camera, each with a separate pass/fail record.
- **M5 — DevNode01 experience:** apply DevNode01 identity and a low-resource mobile interface; integrate Athena only after memory, thermals and offline inference have been measured.

## Current status

No DevNode01 Mobile image has yet been built or flashed. The PinePhone build and QEMU scripts are now staged, but they have not been executed on the Arch PC. The Nokia N9 remains at host-build scaffold stage. The first implementation milestone is a host-side build and emulator test, not a phone flash.

## References

- Nura install and supported-device list: https://nura.eco/install/
- Nura project limitations and device-dependent usability: https://nura.eco/state/
- Nura historical Nokia N9 mainline-port work: https://nura.eco/blog/2018/06/09/one-year/
- Maemo Leste Nokia N9 device page: https://leste.maemo.org/Nokia_N9
- Maemo Leste project overview: https://maemo-leste.github.io/
- Mainline Linux Nokia N9 device tree: https://linux.googlesource.com/linux/kernel/git/davem/net/+/refs/heads/master/arch/arm/boot/dts/omap3-n9.dts
- Nokia N9 archive and recovery material: https://n9.mpw.sh/
