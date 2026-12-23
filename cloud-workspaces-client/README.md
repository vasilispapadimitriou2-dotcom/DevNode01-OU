# DevNode01 OS - Cloud Workspaces Client

**Owner / project identity:** DevNode01 OÜ  
**Target:** x86_64 PC · 64-bit UEFI · removable-media boot  
**Milestone:** 0.1.0-alpha.9 engineering preview  
**Entry point 1:** https://devnode01.papadimitriou.pro  
**Entry point 2:** https://workspaces.devnode01.eu

DevNode01 OS - Cloud Workspaces Client is a purpose-built thin client for hosted Kasm Workspaces. It boots the standard lightweight Debian LXDE desktop and brings up local networking. Firefox is not started automatically; the user opens one of the two portal entry points from the desktop shortcuts or Applications > Internet > DevNode01 Portal Selector.

The OS is not the Kasm server, not a workspace container host, and not an AI inference platform. The hosted Kasm deployment is responsible for authentication, workspace lifecycle, remote applications and Athena AI.

## Product scope

- x86_64 PC boot from a raw USB disk image (GPT + FAT32 EFI System Partition) on 64-bit UEFI firmware.
- Read-only SquashFS system root with RAM-backed OverlayFS session changes.
- Xorg + standard LXDE (Openbox-LXDE, LXPanel and PCManFM); Firefox ESR is available as a manual application-menu launcher.
- NetworkManager for Ethernet and Wi-Fi configuration; a local recovery Control Center remains available.
- A local, static gateway page with two HTTPS entry points: https://devnode01.papadimitriou.pro and https://workspaces.devnode01.eu.
- Desktop shortcuts for both entry points; Firefox starts only after the user selects one.
- Temporary Firefox profile and non-persistent Live session; reboot clears client-side browser/session state.
- Read-only hardware, network and storage diagnostics.
- No installer, persistent deployment, Server profile, local AI model, inference server, Athena daemon, API key or local application server.
- No source-build Software Center or local application installation system.

## Athena and hosted Workspaces

Athena AI is intended to run inside an authenticated Kasm Workspace. The client OS only opens the portal; it does not download or execute Athena locally. User authentication and access control belong to Kasm.

The private Genesis-AI-Studio Kasm workspace monorepo currently contains an AnyDesk workspace image and shared Kasm workspace structure. It does not yet contain a completed Athena-specific workspace image. The separate Next.js Genesis AI Studio application is an AI-enabled development application; its existing Genkit configuration is not, by itself, proof that Athena has been deployed as a Kasm Workspace. This separation is recorded in Kasm Client Architecture.

## Desktop runtime

- Xorg starts on a local VT with TCP listening disabled. The X11 authorization probe is limited to 10 seconds, and startup diagnostics capture xinit output, the Xorg log, LXDE/browser logs and a process snapshot until the LXDE desktop is ready.
- The packaged LXDE session provides Openbox-LXDE, LXPanel and PCManFM; no custom desktop shell is used.
- Firefox ESR runs as the unprivileged devnode user only after the user manually selects Applications > Internet > DevNode01 Portal Selector or one of the desktop shortcuts.
- The selector page presents both HTTPS portal destinations; the desktop shortcuts open each configured address directly.
- The Firefox profile lives under /run and is volatile.
- NetworkManager and its desktop applet provide wired and wireless configuration.
- No local service listens on a LAN interface because there is no local app gateway or AI bridge.
- Browser telemetry, studies, Pocket, Firefox account integration and password saving are disabled by browser policy.

## Live storage and safety

The root filesystem is compressed SquashFS and mounted read-only. A tmpfs OverlayFS upper layer holds session changes. The image contains no installer or disk-writing workflow. The client boot process does not partition, format or intentionally write to the internal disk.

Writing the raw image to a USB device overwrites that selected USB device. Verify the target carefully and back it up first. Never select the host computer's internal SSD.

## Hardware support and known constraints

The package layer uses the fixed Debian Trixie snapshot dated 2026-12-15, with Debian main and non-free-firmware enabled. The image includes Intel i915/Xe kernel modules, Intel GPU firmware, Intel Wi-Fi/Bluetooth firmware, Mesa OpenGL/Vulkan, Intel Media Driver VA-API and the legacy i965 VA-API driver. AMDGPU and Radeon firmware is included for supported devices. The build specifically verifies and stages the Carrizo firmware used by the HP t630 AMD GX-420GI / Radeon R7E GPU into the early initramfs before the real root filesystem is mounted. Vendor firmware remains binary third-party material under its package/file-specific redistribution terms; see THIRD_PARTY_NOTICES.md and the generated firmware-packages.tsv inventory.

The first release target is 64-bit x86 UEFI removable media. Legacy BIOS, 32-bit UEFI, ARM64 and Secure Boot without a signed loader are outside scope. Physical HP t630 and reference-PC validation are required; the QEMU VirtIO VGA test is not hardware certification. On the HP t630, test the DisplayPort connector and confirm the active AMDGPU DRM driver and XRandR mode.

## Build dependencies

On Ubuntu 24.04 x86_64:

    sudo apt update
    sudo apt install -y build-essential linux-libc-dev bc bison flex libssl-dev libelf-dev dwarves cpio xz-utils curl gnupg musl-tools kmod grub-efi-amd64-bin mtools dosfstools parted util-linux ca-certificates debootstrap squashfs-tools debian-archive-keyring

Build the image:

    cd cloud-workspaces-client
    JOBS=2 ./scripts/build-raw-image.sh

The builder verifies the Linux kernel signature and BusyBox source checksum, installs the minimal desktop/network client stack, records the installed package manifest and produces a raw UEFI image, SBOMs and checksums.

## Validation status

The alpha.9 CI pipeline performs source syntax and client-boundary checks, Carrizo firmware preflight, synthetic GPT validator tests, raw image assembly, GPT/EFI partition validation, FAT32 filesystem preflight, embedded boot-file checks, QEMU UEFI VirtIO VGA GUI smoke testing and SHA-256 generation. The GUI gate requires an active connected display mode and a visibly rendered desktop screenshot. QEMU validation does not replace physical HP t630 graphics, USB, input, network or live Kasm acceptance.

The physical USB test must confirm that UEFI starts the image and reaches the LXDE desktop on the HP t630 and a reference x86_64 PC. Then manually launch the Kasm Workspace menu item to verify Firefox and portal access. Also check display, keyboard, mouse, Ethernet, Wi-Fi, recovery after network loss and repeated reboot. End-to-end Kasm validation separately requires working DNS/TLS, sign-in, workspace launch and a completed Athena Workspace image. These runtime behaviors are not established by image construction or structural preflight alone.

See ARCHITECTURE.md, KASM-CLIENT-ARCHITECTURE.md, PLATFORM-ROADMAP.md, HP-T630-VALIDATION.md, RELEASE-GATES.md, desktop runtime and third-party notices.
