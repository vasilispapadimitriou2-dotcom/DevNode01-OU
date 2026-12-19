# DevNode01 Architecture — PC Live Edition

## Product boundary

The product is one x86_64 PC Live image for 64-bit UEFI removable-media boot only. Legacy BIOS, 32-bit UEFI, ARM64 and Secure Boot are outside the verified scope of Build #112. It is non-installable, has no Server profile and provides no partitioning, formatting or internal-disk write operation.

DevNode01 owns its kernel configuration, boot chain, initramfs, RAM overlay, desktop gateway, UI, Athena integration, source-build manager, product defaults and release pipeline. The desktop root is assembled from a fixed Debian Trixie package snapshot for Xorg, Openbox, Firefox ESR, Mesa, firmware, networking, audio and development toolchains. It is not a Debian Live ISO or a renamed Debian desktop; the package-source layer is documented in the build manifest and third-party notices.

## Boot chain

1. GRUB starts from x86_64 UEFI firmware using the removable-media fallback path.
2. The custom Linux 6.18.68 kernel loads the gzip initramfs.
3. BusyBox initramfs mounts procfs, sysfs and devtmpfs, then discovers the removable USB or optical ISO9660 boot medium.
4. The initramfs loop-mounts the separate read-only `/boot/rootfs.squashfs`, creates a tmpfs OverlayFS upper layer and switches root. The ISO mount is retained under `/var/lib/devnode-live/media` because the loop-backed SquashFS uses it as its backing file.
5. The custom root init starts udev, system D-Bus, a per-user D-Bus session, NetworkManager, local Athena services and the Python desktop gateway.
6. Xorg starts on the local VT with TCP listening disabled; Openbox and Firefox ESR launch as the unprivileged devnode user.
7. If graphics initialization fails, the keyboard Control Center remains the recovery path.

## Runtime components

| Layer | PC Live alpha.5 |
|---|---|
| Kernel | Linux 6.18.68, verified upstream signature |
| Initramfs | Small static BusyBox/musl image with removable-media discovery, loop, ISO9660, SquashFS and OverlayFS support |
| Root filesystem | Read-only SquashFS, assembled from a fixed Debian Trixie snapshot |
| Live writes | tmpfs OverlayFS upper layer |
| Desktop | Xorg + Openbox |
| Browser | Firefox ESR kiosk, temporary profile |
| Application launcher | Rofi desktop-entry launcher |
| UI server | Python ThreadingHTTPServer at 127.0.0.1:8080 |
| Athena bridge | Go HTTP server at 127.0.0.1:3000 |
| Local model | llama.cpp server at 127.0.0.1:8081 |
| Model | Llama 3.2 1B Instruct GGUF Q4_K_M |
| Software Center | Python source-build manager, bubblewrap isolation |
| Installer / Server | Not included |

## LegOS Pro UI source integration

DevNode01 provides a local Python desktop gateway for static UI assets, local telemetry, installed-application listing and launch, and the Xorg/Openbox kiosk session. The DevNode01 WebGL shell and the gateway integration are maintained as project-specific components. Privileged remote-administration functionality is not exposed through this gateway.

## Desktop and Athena data path

Firefox loads the custom DevNode01 shell from the local Python gateway. The gateway serves static UI assets, local telemetry, installed-app listing and Software Center endpoints, and proxies /api/health, /api/system and /api/chat to the Go Athena bridge. The Go bridge sends chat completions to the loopback llama.cpp server. No OpenAI API, remote inference, API key or remote web search is used by this PC Live edition.

A read-only system snapshot can be attached only after explicit per-prompt consent. The snapshot sent to the local model omits hostname, IP, MAC, serial numbers and credentials. Athena is not connected to a shell or privileged action API.

## Software Center source workflow

1. The user supplies a public HTTPS GitHub repository and optional branch/tag/ref.
2. The source is cloned without running its scripts; the selected commit SHA is recorded.
3. Supported build manifests are detected without executing project code.
4. The user reviews the source and license and explicitly authorizes the build.
5. Fixed CMake, Meson, Cargo or Go commands run in bubblewrap with user, PID, network, IPC and UTS namespaces.
6. The system view and source are read-only; only the temporary build directory is writable. Network access is unavailable during compilation.
7. Output is checked for symlinks, setuid/setgid files, size limits and executable ELF files.
8. The user selects an executable and chooses GUI or CLI launch. CLI tools use xterm.
9. The build output is staged under /run/devnode01/apps and a per-user desktop launcher is created. The app appears in the Apps page and Rofi.

Cargo projects require a vendor directory plus Cargo vendor configuration. Go projects require vendored modules. CMake/Meson projects that attempt to fetch dependencies during configure/build will fail because the build sandbox has no network. No build runs as root and there is no fallback to unsandboxed execution.

Build isolation reduces exposure but is not a formal guarantee against kernel vulnerabilities. Built apps run as the unprivileged desktop user and are not runtime-sandboxed in this first release. Only build projects the user trusts, keep the kernel updated and review licenses before redistribution.

## Local desktop telemetry

The Python gateway exposes local-only CPU load estimate, RAM pressure, Live-root disk use, first available thermal sensor, audio output volume/mute state and Wi-Fi SSID/signal. These values are displayed locally in the System screen and are not sent to Athena or any cloud endpoint.

## RAM and persistence

The SquashFS lower root is immutable. OverlayFS upper, /run, /tmp, source checkouts, build directories, compiled apps and launchers are RAM-backed. Application installs last only for the current Live session and are removed at reboot. The image contains no installer and no persistent deployment workflow.

## Hardware and security

- AMDGPU/Radeon, common wired NICs, Intel/Realtek Wi-Fi, HDA audio and required Live storage filesystems are built into the kernel where selected in the kernel fragment.
- Firmware, Mesa, Xorg, browser and audio/network packages are included in the rootfs.
- Local services bind only to loopback.
- The X server listens on no TCP port.
- The browser, Python gateway and source-build manager run as the unprivileged devnode user.
- The Software Center build stage is network-isolated and fails closed if bubblewrap cannot run.
- No model output is executed as a command.
- No installer or disk-write code is available.

## Build and verification

The build verifies the kernel signature, BusyBox source checksum, pinned llama.cpp commit and model SHA-256. It records the installed desktop package manifest, SquashFS checksum, ISO checksum and build metadata. CI runs shell, JavaScript and Python checks, Go tests, Software Center unit tests, then QEMU/OVMF UEFI boots. Physical display, GPU acceleration, Wi-Fi, audio, model latency and sandbox behavior remain hardware validation gates.
