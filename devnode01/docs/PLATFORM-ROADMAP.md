# DevNode01 — PC Live Development Roadmap

DevNode01 is an independently developed operating-system product using pinned upstream source components. The immediate product is one x86_64 PC Live edition. A Server edition and installable product are explicitly out of scope.

## Phase 0 — Custom PC Live base

- Verified Linux kernel source and GRUB for Legacy BIOS + UEFI.
- Static BusyBox/musl initramfs.
- Read-only SquashFS root with a RAM-backed OverlayFS upper layer.
- Custom root init and keyboard recovery Control Center.
- Read-only hardware, network and storage diagnostics.
- Bundled Llama 3.2 1B Instruct quantized local model.
- llama.cpp runtime and loopback-only Athena bridge.
- Checksums, provenance and QEMU firmware boot tests.

## Phase 1 — Graphical PC Live desktop

- Fixed Debian Trixie package snapshot for Xorg, Openbox, Firefox ESR, Mesa, firmware, audio, networking, Python and build toolchains.
- Ported the LegOS Pro local UI-server/session pattern to a new DevNode01 Python gateway at 127.0.0.1:8080.
- Xorg starts without TCP listening; Openbox and Firefox ESR kiosk run as the unprivileged devnode user.
- The Python gateway serves the custom DevNode01 WebGL shell, local system telemetry, installed app list and Software Center APIs.
- Rofi exposes application entries created by the Software Center; CLI tools can launch in xterm.
- The keyboard Control Center remains the recovery path if graphics initialization fails.
- Validate displays, keyboards, pointing devices, networking, audio and GPU support on HP t630 plus a reference PC.
- Benchmark memory pressure with Firefox and the bundled local model.

## Phase 2 — User-selected source Software Center

- Allow public HTTPS GitHub repositories and optional branch/tag/commit selection.
- Pin and record exact source commit before build.
- Detect supported CMake, Meson, Cargo-vendor and Go-vendor projects without executing source during inspection.
- Require explicit source/license review confirmation.
- Compile with fixed DevNode01 build commands inside bubblewrap with no network namespace.
- Reject unsafe build output and stage selected executables only into the RAM Live session.
- Allow the user to choose graphical or xterm-based CLI launch.
- Validate launchers and confirm all build artifacts disappear at reboot.
- Expand build systems only after adding tests and deterministic dependency handling.

## Phase 3 — Athena local intelligence

- Improve Greek and multilingual behavior with measured, compatible local models.
- Add local conversation context without silently persisting user data.
- Evaluate lightweight offline speech recognition and synthesis separately.
- Only consider OS actions through a typed, least-privilege permission broker with explicit confirmation.

## Deferred product lines

- Server profile and headless Server edition: deferred until the PC Live product is stable.
- Disk installer and persistent deployment: not included in the current product scope.
- Package repository and persistent software update system: future architecture milestone.

## Release requirements

Signed source/model provenance, full license compliance package, reproducible build metadata, BIOS/UEFI tests, physical HP t630 validation, documented hardware compatibility, memory/performance benchmarks and security review. No feature is considered production-ready based only on a design mockup or a successful CI build.
