# HP t630 — PC Live Hardware Validation

**Target:** HP t630 thin client  
**Edition:** DevNode01 x86_64 PC Live, non-installable  
**Firmware target:** 64-bit UEFI only  
**Status:** physical testing required

Preserve any existing host operating system and internal storage. Boot DevNode01 only from removable media. The Live root is SquashFS with a RAM-backed overlay; application builds and app installs are temporary. Do not run any partitioning, formatting or installation operation.

## Boot and desktop validation

1. Verify the raw USB image SHA-256.
2. Write the raw image to a removable USB device using a safe imaging method; carefully identify the target by model, capacity and device path.
3. Boot the USB using x86_64 UEFI firmware.
4. Confirm the DevNode01 graphical shell opens in Firefox ESR kiosk mode.
5. If graphics fails, confirm the keyboard Control Center recovery UI appears.
6. Confirm the test has not modified the host computer's internal storage.

Legacy BIOS, 32-bit UEFI, ARM64 and Secure Boot are outside the verified scope of Build #112.

## Athena local inference test

1. Open Athena in the desktop shell.
2. Wait until the local model health indicator reports READY.
3. Test an English prompt, then a short Greek prompt.
4. Disconnect Ethernet/Wi-Fi and verify Athena still responds.
5. Record RAM use, CPU load, first-token delay and response speed.
6. Check /run/devnode01/llama-server.log if the model server does not become ready.

The first version is text-only. No microphone, wake word or offline speech synthesis is claimed.

## Software Center test

1. Connect Ethernet or Wi-Fi; network access is needed to clone a selected GitHub repository.
2. Select a small, trusted public GitHub project with a supported build manifest.
3. Review its source and license.
4. Confirm the exact commit SHA shown by the Software Center.
5. Explicitly approve the build.
6. Confirm compilation runs in bubblewrap and fails closed if the sandbox is unavailable.
7. Install a resulting executable to the current RAM session as either a graphical app or CLI tool.
8. Launch it from the Apps screen or Rofi; verify it runs as the unprivileged devnode user.
9. Reboot and confirm source checkouts, build outputs, launchers and installed applications are gone.

## Hardware checks

Record detection and behavior for AMD Embedded GX-420GI CPU and memory; AMD Radeon graphics, WebGL acceleration and display output; Realtek Ethernet and Intel Wi-Fi; USB keyboard, mouse and removable storage; HDA audio, speakers/headphones and microphone; and Bluetooth if present.

The image includes Mesa and common AMD/Intel/Realtek firmware, but physical GPU acceleration, Wi-Fi association, audio routing and power management must be measured on the actual device.

## Memory and performance

The model weights, desktop root, Firefox, Xorg and build toolchains increase RAM use compared with the earlier TUI bootstrap. Measure idle desktop, Athena model loaded and a source build separately. Do not assume the 8 GB t630 has sufficient headroom until measured.

## Storage safety

Do not run dd, fdisk, parted, mkfs, wipefs or any installer against the host's internal storage during this milestone. The alpha has no installer or disk-writing feature.