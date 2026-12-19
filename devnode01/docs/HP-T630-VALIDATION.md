# HP t630 — PC Live Hardware Validation

**Target:** HP t630 thin client  
**Existing host OS:** antiX Linux 64-bit — preserve it  
**DevNode01 edition:** x86_64 PC Live, non-installable  
**Status:** physical testing required

The HP t630 internal SSD must remain unchanged. Boot DevNode01 only from removable media. The Live root is SquashFS with a RAM-backed overlay; application builds and app installs are temporary. Do not run any partitioning, formatting or installation operation.

## Boot and desktop validation

1. Verify the ISO SHA-256.
2. Write it to a removable USB using a safe image-writing method, checking the destination device carefully.
3. Boot in Legacy BIOS mode.
4. Boot in UEFI mode, if enabled on the device.
5. Confirm the DevNode01 graphical shell opens in Firefox ESR kiosk mode.
6. If graphics fails, confirm the keyboard Control Center recovery UI appears.
7. Verify the internal SSD is visible only in read-only inventory and remains untouched.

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

Do not run dd, fdisk, parted, mkfs, wipefs or any installer against the internal SSD during this milestone. The alpha has no installer or disk-writing feature.
