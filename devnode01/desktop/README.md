# DevNode01 PC Live desktop runtime

The desktop runtime is assembled into a custom DevNode01 SquashFS root filesystem. It uses a fixed Debian Trixie package snapshot for Xorg, Openbox, Firefox ESR, Mesa, firmware, audio, networking, Python and source-build toolchains. This is a package-source layer, not a Debian Live ISO or a renamed Debian desktop: DevNode01 supplies its own kernel configuration, boot chain, initramfs, RAM overlay, desktop gateway, UI, Athena integration, Software Center and release process.

## Boot and display

- The initramfs mounts the read-only SquashFS root and creates a tmpfs OverlayFS upper layer.
- The root init starts udev, D-Bus, NetworkManager, local Athena and the Python desktop gateway.
- Xorg starts on the local VT with TCP listening disabled.
- Openbox is the lightweight window manager.
- Firefox ESR is the default kiosk browser; it runs as the unprivileged devnode user with a temporary profile.
- Rofi provides an application launcher for desktop entries created by the Software Center.
- xterm is available for user-selected command-line tools.
- If the graphical session cannot start, the keyboard Control Center is the recovery path.

## Local services

- Python desktop gateway: 127.0.0.1:8080.
- Athena Go bridge: 127.0.0.1:3000.
- llama.cpp inference server: 127.0.0.1:8081.
- No local service listens on a LAN interface.
- The Python gateway serves the UI, local system telemetry, installed-app listing and Software Center API.

## Live storage model

The compressed SquashFS root is immutable. OverlayFS changes, /run, /tmp, Athena runtime state, source checkouts and compiled applications are all RAM-backed. No installer is present. No partitioning, formatting or writes to the internal disk are performed.

## Source build tools

The image includes Git, bubblewrap, GCC/G++, CMake, Meson, Ninja, pkg-config, Go and Rust/Cargo. The Software Center supports fixed build workflows for CMake, Meson, Cargo with vendored dependencies, and Go with vendored modules. Compilation runs in a bubblewrap namespace with no network. GitHub source acquisition is the networked stage and requires user confirmation.

The user chooses whether the resulting executable is a graphical application or a CLI tool launched in xterm. Applications run as the unprivileged desktop user, not as root. The build sandbox is not a complete runtime sandbox; users must inspect and trust source code before launching it.

The image size and RAM requirement are larger than the previous text-only bootstrap because the browser, graphical stack, model and source toolchains are included. Measure actual memory headroom on the HP t630 before calling the release production-ready.
