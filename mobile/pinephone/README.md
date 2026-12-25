# DevNode01 Mobile — PINE64 PinePhone

**Target:** original PINE64 PinePhone (Allwinner A64 / ARM64), not PinePhone Pro  
**Initial UI:** Phosh  
**Upstream:** Nura (formerly postmarketOS), through pmbootstrap  
**Status:** M1 build and emulator scaffold committed; image build and QEMU run pending

## Why this is a separate target

The original PinePhone uses the Allwinner A64 SoC with 64-bit Cortex-A53 CPU cores and 2 or 3 GB RAM. It has a different boot chain, kernel, device tree and peripheral set from DevNode01 PC Live. Do not reuse the x86_64 ArchISO or its kernel/initramfs.

The current Nura v26.12 catalogue lists the original PinePhone in the Testing category and publishes a device-specific image directory with Phosh, GNOME Mobile, Plasma Mobile and Sxmo variants. Treat this target as a development/test build, not a production-ready phone OS.

## Build design

- Build host: Arch Linux x86_64 (CachyOS/Arch-based systems are acceptable when pacman is available).
- Device: pine64-pinephone.
- Architecture: aarch64.
- UI: phosh.
- Build framework: Nura pmbootstrap; its build chroots isolate the Alpine/Nura toolchain from the Arch host.
- Channel: select the current stable Nura channel during the first pmbootstrap init. The device remains in the upstream Testing category, even when building from the stable channel.
- Output: exported build artefacts and SHA-256 manifest under this folder's dist/ directory.
- Emulator: pmbootstrap qemu using QEMU TCG and a Cortex-A53 CPU profile.

This is a Nura-based mobile image, not an Arch Linux ARM root filesystem. The Arch Linux PC is the build and test host. This keeps the first bring-up aligned with the existing DevNode01 Mobile decision to reuse Nura device support rather than fork a complete mobile distribution.

## Build on the Arch PC

From the repository root:

    bash mobile/pinephone/build/setup-host-arch.sh
    bash mobile/pinephone/build/build-pinephone.sh

On the first build, pmbootstrap starts its interactive setup. Select the current stable Nura channel. The script then pins the configuration to device pine64-pinephone and UI phosh, updates Nura's package ports, builds the installation, and exports its files locally.

The pmbootstrap configuration is stored in ~/.config/devnode01-pinephone/; its build cache is stored in ~/.cache/devnode01-pinephone/. These are separate from any other pmbootstrap project configuration.

## Emulator test on the Arch PC

After a successful build:

    bash mobile/pinephone/build/test-pinephone-qemu.sh

The test starts the upstream pmbootstrap QEMU runner with software CPU emulation, Cortex-A53, 2 GiB RAM and a GTK display. Close the emulator window to finish the test. The complete emulator output is saved under mobile/pinephone/test-results/.

QEMU's generic Arm virt machine is not the PinePhone motherboard. This test can validate that the ARM64 environment and selected userspace can run in a virtual machine, but it does not prove PinePhone display, touchscreen, modem, cameras, audio codec, sensors, power management or battery support. A real device boot from microSD is required for those checks.

## Safe testing policy

- The build script never accepts a block-device path and never writes to SD/eMMC.
- Do not use pmbootstrap install --sdcard, pmbootstrap flasher, dd, or any disk-writing command as part of this host build.
- First physical-device test should use a separate microSD card and the upstream documented boot method. Do not touch internal eMMC until a separate reviewed recovery and backup plan exists.
- Do not claim hardware support from QEMU results. Record each peripheral as PASS, FAIL or NOT TESTED on the actual handset.

## Test checklist

### Host/build
- [ ] Arch host dependencies installed.
- [ ] pmbootstrap initialised with stable Nura channel.
- [ ] Device configuration is pine64-pinephone.
- [ ] UI configuration is phosh.
- [ ] pmbootstrap install completed.
- [ ] Export contains image/kernel/rootfs artefacts.
- [ ] SHA-256 manifest generated.

### QEMU
- [ ] QEMU window opens.
- [ ] Guest reaches userspace/login.
- [ ] uname -m reports aarch64.
- [ ] Phosh session starts, if supported by the generic virtual devices.
- [ ] No root filesystem or kernel panic is reported.
- [ ] QEMU log saved.

### Physical PinePhone — not covered by QEMU
- [ ] Boot from microSD without changing eMMC.
- [ ] Display/backlight and touchscreen.
- [ ] Wi-Fi and Bluetooth.
- [ ] Audio and microphone.
- [ ] Modem, calls, SMS and mobile data.
- [ ] Cameras, sensors, GNSS, suspend/resume and battery.

## Upstream references

- Nura install catalogue and device categories: https://nura.eco/install/
- Nura state and stability notice: https://nura.eco/state/
- Nura pmbootstrap installation on Arch: https://docs.nura.eco/pmbootstrap/main/installation.html
- pmbootstrap build/export/QEMU usage: https://docs.nura.eco/pmbootstrap/main/usage.html
- PINE64 PinePhone software catalogue and hardware notes: https://pine64.org/documentation/PinePhone/Software/
- QEMU generic Arm virt machine: https://www.qemu.org/docs/master/system/arm/virt.html
