# DevNode01 PC Live — Release Gates

The PC Live image is an engineering milestone, not a production release. The product is limited to one x86_64 PC Live edition; Server and installer work are deferred.

## Alpha.5 build gates

- Kernel source and detached signature validated against the pinned signing-key fingerprint.
- BusyBox 1.38.0 source archive SHA-256 verified.
- Kernel has built-in CD-ROM/removable-media, ISO9660, loop, SquashFS-Zstd, OverlayFS and user-namespace support.
- The initramfs remains small and does not embed the large SquashFS image; the ISO carries `/boot/rootfs.squashfs` separately.
- Debian Trixie desktop package manifest is recorded from the fixed 2026-12-15 snapshot.
- llama.cpp source pinned to commit 1579b02545274244eb159d204218d8dfab37baf0.
- Llama 3.2 1B Instruct Q4_K_M GGUF SHA-256 verified before inclusion.
- Meta Llama 3.2 Community License and attribution NOTICE included in the image.
- UI prominently displays **Built with Llama**.
- Athena text bridge has no API-key dependency or external model endpoint.
- Go tests, Python unit tests and JavaScript syntax validation pass.
- The raw USB image contains a GPT layout, FAT32 EFI System Partition, removable-media UEFI fallback loader, small initramfs and separate read-only SquashFS root.
- QEMU/OVMF UEFI USB boot mounts the RAM Live root, starts the Python desktop gateway, Xorg and kiosk browser, and verifies the bundled model path.
- ISO, SquashFS, model and source checksums and build metadata are produced.

## Graphical PC Desktop gates

- Python desktop gateway starts on loopback 127.0.0.1:8080.
- Xorg and Openbox start without a display manager or network-listening X server.
- Firefox ESR launches the DevNode01 shell in kiosk mode as an unprivileged user.
- The GUI works with no external UI assets or remote web fonts.
- The Go Athena bridge remains loopback-only and is reachable through the Python gateway.
- AMDGPU/Radeon, Mesa, firmware, input, network and audio paths are validated on physical hardware.
- The keyboard Control Center works as a recovery path if Xorg or the browser fails.

## Software Center gates

- Python backend and browser UI tests pass.
- GitHub URL and ref validation reject non-HTTPS and shell-injection inputs.
- Source commit is pinned and recorded before build.
- User explicitly confirms source and license review.
- CMake, Meson, Cargo and Go builds run only inside bubblewrap; no fallback to unsandboxed execution is allowed.
- Build sandbox has user/PID/network/IPC/UTS namespaces, no network and no writable system/home mount.
- Cargo requires vendored crates and Cargo vendor configuration; Go requires vendored modules.
- Output rejects symlinks, setuid/setgid files and oversized packages.
- Installation stages only into /run/devnode01/apps and creates a per-user launcher.
- User can choose graphical or xterm CLI launch from the Apps screen and Rofi.
- Reboot clears source checkouts, build outputs and installed applications.
- Physical test confirms bubblewrap works with the shipped kernel and selected projects launch without root.

## Athena local inference gates

- Verify clean model load and health endpoint on hardware.
- Measure first-token latency, token throughput, peak RAM and CPU load on HP t630.
- Test English and Greek prompts, documenting quality limitations.
- Test no-network operation after boot.
- Test malformed requests, oversized prompts, local Host/Origin checks and bridge failure paths.
- Confirm neither bridge nor model server listens on LAN interfaces.
- Verify prompt and system snapshot data remain local; no cloud route exists in this release.

## HP t630 physical QA gates

- Preserve the existing antiX install and internal SSD.
- Boot USB using x86_64 UEFI on physical HP t630 and reference PCs without touching the internal disk. Legacy BIOS is outside this build's scope.
- Test Realtek Ethernet and Intel Wi-Fi discovery.
- Validate AMD display path, WebGL acceleration, keyboard, mouse and audio.
- Exercise local Athena model and collect RAM/CPU/latency metrics.
- Confirm at least 1.5 GB RAM headroom under typical desktop + Athena use; adjust model/context or minimum requirements if it does not.

## Later roadmap gates

- Offline voice only after STT/TTS models, audio routing, microphone consent and resource tests exist.
- Persistent OS and package/update system only after a separate architecture review.
- Server edition is deferred.
- Installer is not part of this Live product plan.

QEMU boot success is not a substitute for physical PC validation or a production readiness review.
