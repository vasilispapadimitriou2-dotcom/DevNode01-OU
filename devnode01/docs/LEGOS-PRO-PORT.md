# Porting the uploaded LegOS Pro Python desktop environment

## Source located in the user's Library

The Library contains a Python server.py with an embedded local dashboard, HTTP API, telemetry, application discovery and browser launch; a Debian install.sh that provisions an Xorg/Openbox/Firefox ESR desktop; and an Arch setup.sh that provisions the corresponding Chromium/Openbox environment.

The server source supports both Chromium and Firefox discovery. The Debian installer chooses Firefox ESR; the Arch setup uses Chromium. DevNode01 alpha.5 selects Firefox ESR for its first PC Live image.

## What is reused

The implementation adopts the source's local Python HTTP-server architecture and kiosk-browser model, and ports the useful read-only desktop patterns:
- local CPU, RAM, disk, temperature, audio and Wi-Fi telemetry;
- browser-served desktop interface;
- desktop application listing and launching;
- Xorg/Openbox session and per-user application launchers.

The DevNode01 shell itself remains the project's original WebGL UI. The Python gateway serves that shell, the Software Center and local system metrics. The user-provided source is not copied wholesale; it is adapted into the DevNode01 codebase.

## What is intentionally not ported

The original server also contains broad desktop actions and administrative controls. DevNode01 does not expose arbitrary shell execution, privileged power actions, terminal command endpoints or unrestricted system administration through the browser.

The new Software Center is a separate DevNode01 feature: it inspects public GitHub source, pins a commit, asks the user to confirm license review, and compiles only supported CMake, Meson, Cargo-vendor or Go-vendor projects in a bubblewrap namespace with network disabled. It does not execute a repository's install script as root.

## Product differences

| Area | LegOS Pro source | DevNode01 PC Live |
|---|---|---|
| UI delivery | Python HTTP server + browser | Python gateway + original DevNode01 WebGL shell |
| Browser | Chromium or Firefox | Firefox ESR in alpha.5 |
| Window manager | Openbox | Openbox |
| System status | Local desktop metrics | Local CPU/RAM/disk/temperature/audio/Wi-Fi metrics |
| App handling | Desktop app discovery and launch | RAM-only source-built apps, user-level launchers and Rofi |
| AI | Not the DevNode01 local model | Bundled Llama 3.2 1B via llama.cpp |
| Storage | Installed desktop | Read-only SquashFS + tmpfs overlay; non-installable |
| Privileged actions | Broader action API | No arbitrary commands or browser-driven root actions |

The uploaded files remain the reference source for future UI improvements. The DevNode01 build must still pass syntax, QEMU and physical hardware validation.
