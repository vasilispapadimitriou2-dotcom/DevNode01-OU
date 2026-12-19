# DevNode01 OS — PC Live Edition

**Owner:** DevNode01 OÜ  
**Target:** x86_64 PC · UEFI-only  
**Milestone:** 0.1.0-alpha.5 engineering preview

DevNode01 is an independently developed operating-system product. It has its own kernel configuration, boot chain, RAM Live root, init scripts, desktop gateway, UI, local AI integration, Software Center and release process. The graphical root uses selected Debian Trixie binary packages from a fixed snapshot for hardware, browser and toolchain components; it is not a Debian Live image or a renamed desktop ISO.

## Product scope

- x86_64 PC boot from raw USB disk image (GPT + FAT32 EFI System Partition) on 64-bit UEFI firmware.
- General-purpose UEFI removable-media fallback path (`EFI/BOOT/BOOTX64.EFI`); Legacy BIOS, 32-bit UEFI and ARM64 firmware are outside this release target.
- Broad x86_64 PC hardware baseline: boot-critical USB/storage/filesystem drivers are built into the kernel; common Intel/Realtek/Broadcom/Atheros/MediaTek network, Intel/NVIDIA graphics, and USB-serial drivers are built as optional modules and auto-loaded by udev. Exact device support depends on the controller, kernel driver and available firmware.
- Read-only SquashFS system root with a RAM-backed OverlayFS session.
- No disk installer, partitioner, formatter or Server profile.
- Xorg + Openbox graphical desktop, with Firefox ESR in kiosk mode.
- Python desktop gateway at 127.0.0.1:8080, adapted from the local Python-server/browser approach in the user's LegOS Pro source.
- Custom WebGL Athena shell: Overview, Athena, System, Apps and Software Center.
- Local Athena AI using Llama 3.2 1B Instruct GGUF Q4_K_M and llama.cpp.
- Offline text inference; no API key or Internet connection is required by Athena.
- Source-build Software Center for user-selected public GitHub projects.
- Keyboard Control Center as a recovery path if the graphical session fails.

The bundled model is approximately 808 MB on disk. Greek responses are experimental because Greek is not among the model's officially listed supported languages. The first release is text-only; offline speech recognition and speech generation are not included.

## Desktop and local services

- Xorg runs on the local VT with TCP listening disabled.
- Openbox is the lightweight window manager.
- Firefox ESR is the default kiosk browser; the session uses a temporary browser profile. Chromium is not packaged in alpha.5.
- Python serves the UI, local telemetry and Software Center on 127.0.0.1:8080.
- The Go Athena bridge listens on 127.0.0.1:3000.
- llama.cpp listens on 127.0.0.1:8081.
- All three local services bind to loopback only. No UI assets, fonts or analytics are fetched from remote sites.
- Rofi provides an application launcher for user-installed desktop entries.
- Local telemetry includes CPU load estimate, RAM pressure, Live-root disk use, thermal sensor, audio output and Wi-Fi connection.

## Athena offline design

Llama 3.2 1B Instruct Q4_K_M is bundled in the Live root and llama.cpp performs CPU inference locally. No OpenAI API, cloud model, remote web search or API credential is used. Optional system context is off by default and limited to redacted read-only telemetry. Athena has no shell execution, arbitrary file access or privileged OS action interface.

Missing optional hardware drivers or firmware (for example, Wi-Fi, Bluetooth, audio or accelerated graphics) are treated as non-fatal: the system records diagnostics and continues to the desktop or text recovery UI. The USB host-controller, storage, FAT32, loop and SquashFS drivers required to read the Live image are built into the kernel; if firmware cannot expose the USB device or the required boot-storage path is unavailable, the system cannot mount its own root and falls back to the initramfs recovery shell. Firmware Secure Boot is not supported by this unsigned development loader and may need to be disabled.

The Live image includes the Llama 3.2 Community License and attribution notice. The interface displays **Built with Llama**. See THIRD_PARTY_NOTICES.md. Legal review is required before commercial redistribution.

## Software Center

A user can enter a public HTTPS GitHub repository, optionally choose a branch, tag or commit, inspect the detected build system and review the reported license filenames. The exact commit SHA is recorded before building. The initial supported systems are CMake, Meson, Cargo with vendored dependencies and Go with vendored modules.

The user must explicitly confirm that they reviewed the source and its license. Build commands run inside bubblewrap with the system read-only, source read-only, a dedicated writable build directory and no network namespace. The build fails closed if bubblewrap is unavailable. No project install script is run as root.

After compilation, the user selects an executable and chooses either a graphical application or a command-line tool (opened in xterm). The application is copied into /run/devnode01/apps and appears in the Installed Applications list and Rofi launcher. It runs as the unprivileged desktop user, not as root. The build sandbox is not a complete runtime sandbox; users must inspect and trust source code before building and launching it.

Applications, source checkouts and build output are RAM-only and disappear at reboot. GitHub source acquisition requires a network connection; the compile stage itself has no network access. Projects needing unavailable system libraries or non-vendored dependencies cannot be built in the first release. Private GitHub repositories require a per-user read-only credential and are not enabled in alpha.5.

## Live storage and safety

The root filesystem is compressed SquashFS and mounted read-only. A tmpfs OverlayFS upper layer holds session changes. The image contains no installer or disk-writing workflow. The internal SSD is never modified by DevNode01 boot or application compilation.

The HP t630 antiX system remains the physical test host. Boot DevNode01 from removable media only; do not format, repartition or modify the internal SSD.

## Reproducible desktop package layer

The desktop root is assembled from a fixed Debian Trixie snapshot dated 2026-12-15. The exact installed package names and versions are recorded in dist/desktop-packages.txt. This package layer supplies Xorg, Openbox, Firefox ESR, Mesa, firmware, networking, audio, Python and development toolchains. DevNode01 provides the custom kernel configuration, initramfs, SquashFS/OverlayFS boot, desktop gateway, UI, Athena integration, Software Center and release pipeline.

The package set includes non-free firmware packages for common AMD, Intel, Realtek, Broadcom, Atheros and MediaTek PC hardware. Missing optional drivers or firmware do not abort the boot; the affected function may remain unavailable and details are written to local diagnostics. The release target is 64-bit x86 UEFI removable media, not every firmware implementation: Legacy BIOS, 32-bit UEFI, ARM64 and Secure Boot without a signed loader are not supported. No single generic driver set can guarantee every PC device. Their individual redistribution terms must be reviewed before publishing the ISO.

## Build dependencies

On Ubuntu 24.04 x86_64:

    sudo apt update
    sudo apt install -y build-essential g++ linux-libc-dev bc bison flex libssl-dev libelf-dev dwarves cpio xz-utils curl gnupg musl-tools kmod grub-efi-amd64-bin mtools dosfstools parted util-linux qemu-system-x86 ovmf golang-go ca-certificates git cmake debootstrap squashfs-tools debian-archive-keyring

Build the image:

    cd devnode01
    JOBS=2 ./scripts/build-raw-image.sh

The builder verifies the kernel signature, BusyBox archive checksum, pinned llama.cpp commit and Llama GGUF SHA-256. It also builds and installs the enabled kernel module set into the Live root, then generates the module dependency index so udev can load optional hardware drivers when matching devices are detected. It creates the desktop root from the fixed Debian snapshot, records the installed package manifest, and places the read-only SquashFS plus a small BusyBox initramfs on a single GPT FAT32 EFI System Partition. The raw `.img` contains a protective MBR, GPT and the UEFI removable-media fallback loader at `EFI/BOOT/BOOTX64.EFI`. At boot, /init discovers the FAT32 partition using the `.devnode01-live` marker and loop-mounts the SquashFS before creating the RAM OverlayFS. Checksums and provenance are written to dist/.

## Validation status

CI syntax tests, synthetic GPT validator unit tests, Athena tests and Software Center unit tests run before the image build. QEMU boots the generated raw image as a USB mass-storage device under OVMF and verifies the GPT/FAT32 ESP, RAM root mount, bundled model, local desktop gateway, Xorg and kiosk browser startup. Physical graphics acceleration, browser behavior, Wi-Fi, audio, Llama performance and Software Center sandbox behavior still require HP t630 and reference-PC validation.

See docs/ARCHITECTURE.md, docs/ATHENA-3D-VOICE-UX.md, docs/LEGOS-PRO-PORT.md, docs/SOFTWARE-CENTER.md, docs/PLATFORM-ROADMAP.md, docs/HP-T630-VALIDATION.md, docs/RELEASE-GATES.md, desktop/README.md and THIRD_PARTY_NOTICES.md.
