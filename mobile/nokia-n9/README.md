# DevNode01 Mobile — Nokia N9 Port

**Device:** Nokia N9  
**Model family:** RM-696  
**Codename:** Lankku  
**Status:** M1 — host build scaffold committed; no build executed and no image flashed

## Goal

Develop a DevNode01 Mobile experience for the Nokia N9 while preserving the original MeeGo Harmattan installation and maintaining a recoverable path back to factory firmware.

This is a device port, not a generic ARM image. The N9 requires an ARMHF user space, device-specific kernel configuration and device tree, boot-chain integration, display/touch configuration and individual validation of each peripheral.

## Verified baseline

- TI OMAP3630 SoC.
- ARM Cortex-A8 / ARMv7 class platform.
- 1 GB DRAM.
- 3.9-inch 480 × 854 AMOLED display.
- PowerVR SGX530 GPU.
- **16 GB internal flash** (selected first test-device variant).

The N9 is not the Nokia N900. The Nura installer currently lists N900, not N9. Never use an N900 image for this device.

## Candidate upstreams

1. **Nura/postmarketOS:** useful for mobile image and device-port architecture. Historical N9 mainline work exists, but the current Nura installer does not publish an N9 image.
2. **Maemo Leste:** useful device documentation, ARMHF/mobile service stack and historical N9 porting references. Its N9 wiki page currently labels status TODO and installation WORK IN PROGRESS.
3. **Mainline Linux:** target kernel base; the source tree contains omap3-n9.dts and shared N9/N950 device definitions.
4. **N9 Archive / Ubiboot community material:** recovery and boot-chain research only. Treat all archived binaries and instructions as untrusted until checksummed and independently verified.

See [../UPSTREAM-RESEARCH.md](../UPSTREAM-RESEARCH.md) for source links and qualification.

## Proposed architecture

- **Kernel:** mainline ARM OMAP3 kernel, with only the minimum device-specific patches justified by current test evidence.
- **Device description:** Nokia N9 device tree, boot arguments, panel orientation and input mappings.
- **Root filesystem:** ARMHF userspace selected after a measured Alpine/Nura vs Devuan/Debian comparison. Keep it small for 1 GB RAM.
- **Init and services:** explicit early boot, udev/device discovery, networking and phone-service units.
- **Graphics:** start with a known-working DRM/framebuffer path and software rendering. Treat SGX530 hardware acceleration as a separate, later project.
- **UI:** lightweight touch-first shell, 480 × 854 layout, large touch targets, swipe navigation and keyboard-free recovery route.
- **Athena:** deferred until the base system is stable; an offline language model may exceed the N9's practical memory/CPU budget.

## Milestones

### M0 — Research and preservation
- [x] Record initial hardware profile.
- [x] Compare Nura, Maemo Leste and mainline Linux sources.
- [ ] Obtain exact device identity (RM-696 variant, 16 GB or 64 GB).
- [ ] Record current firmware, boot state and partition table without modifying the phone.
- [ ] Create and verify a full recovery backup, including user data and original firmware assets.
- [ ] Document a tested recovery procedure for the exact handset.

### M1 — Host-side build
- [x] Add Debian/Ubuntu x86_64 host dependency setup script.
- [x] Add ARM cross-kernel build script using a configurable upstream kernel ref.
- [x] Add minimal Debian ARMHF rootfs build script.
- [x] Add output manifest and checksum generation.
- [ ] Execute the host build and inspect the resulting kernel / N9 DTB availability.
- [ ] Validate the rootfs under QEMU user emulation.
- [ ] Pin the resolved kernel commit and produce an SBOM.

The scripts are committed under [build/](build/). The scaffold has not yet been executed; no compiled artefacts are claimed.

### M2 — Safe boot proof
- [ ] Select the least destructive boot route supported by the exact device.
- [ ] Verify image and bootloader provenance.
- [ ] Capture serial/early-console or kernel diagnostics.
- [ ] Boot without repartitioning or overwriting user data where technically possible.
- [ ] Keep a documented return-to-Harmattan path.

### M3 — Basic phone shell
- [ ] Display and correct orientation.
- [ ] Touchscreen and gesture input.
- [ ] Power, charging and battery reporting.
- [ ] eMMC storage and USB.
- [ ] Wi-Fi and Bluetooth.
- [ ] Responsive low-memory mobile shell.

### M4 — Communications and peripherals
- [ ] Modem detection and firmware requirements.
- [ ] Audio output/input and routing.
- [ ] Cellular registration, calls, SMS and data.
- [ ] GPS and sensors.
- [ ] Camera.
- [ ] Hardware graphics acceleration, if feasible.

### M5 — DevNode01 experience
- [ ] DevNode01 visual identity and mobile UX.
- [ ] Secure update and rollback design.
- [ ] App packaging and permissions.
- [ ] Athena feasibility benchmark, offline-only by default.

## Safety gate

**Do not flash the phone during M0 or M1.** The current repository does not yet contain a verified N9 recovery kit or a validated DevNode01 boot image. Historical Ubiboot instructions can repartition or alter internal eMMC state; do not follow them blindly.

Before any write operation, require:
- exact model / product code and storage capacity;
- complete backup and verified checksums;
- verified firmware and recovery files;
- reviewed partition map;
- exact bootloader and kernel flashing commands for that model;
- independent recovery test or a documented recovery procedure.

## Current deliverables

This folder is planning and device metadata only. It is not an install image, installer or flash script.
