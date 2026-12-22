# DevNode01 OS Cloud Workspaces Client — Release Gates

The DevNode01 OS Cloud Workspaces Client alpha.9 image is an engineering preview, not a production-certified endpoint. The product is limited to one x86_64 UEFI removable-media edition. Server and installer work are out of scope.

## Build and artifact gates

- Linux kernel archive and detached signature verify against the pinned signing-key fingerprint.
- BusyBox 1.38.0 archive checksum verifies.
- The kernel includes the removable-media, USB/storage/filesystem, loop, SquashFS-Zstd and OverlayFS features required to boot the Live image.
- The initramfs remains small and stores no model weights or application payloads.
- Debian Trixie package manifest is recorded from the fixed 2026-12-15 snapshot.
- Build scripts do not download or bundle Llama, OLMo, GGUF weights, llama.cpp, local Athena binaries or a local application server.
- Rootfs/initramfs/boot-media SPDX SBOMs, package/source indexes, copyright archives, source bundle and checksums are generated.
- Raw image is GPT + FAT32 EFI System Partition with the x86_64 UEFI fallback loader.
- The build validates the raw image with the GPT validator: protective MBR, primary/backup GPT structures and CRCs, partition bounds and non-overlap, and exactly one EFI System Partition.
- The FAT32/UEFI preflight confirms the EFI fallback loader, kernel, initramfs, SquashFS and Live marker are present and readable.
- CI runs the actual raw USB image in QEMU with OVMF UEFI firmware and USB xHCI mass-storage transport. The smoke test asserts the Live root, Kasm gateway, X11 authorization, Xorg, LXDE components (window manager, panel and desktop) and a real Firefox X11 window. It then captures the QEMU VGA framebuffer as a PNG, verifies that the image decodes, is at least 640×480, is not a uniform frame and is not effectively black, and records its SHA-256. The serial log, screenshot and screenshot checksum are required release assets.

## Local client gates

- The Debian LXDE core session starts through startlxde as the unprivileged devnode user.
- LXPanel, PCManFM desktop and the standard Openbox-LXDE window manager are active.
- The NetworkManager applet is available in LXPanel for Ethernet and Wi-Fi configuration.
- X11 authorization is explicitly passed from the root-started Xorg server to the devnode user; the unprivileged xset probe has a 10-second timeout and logs its exit status.
- Firefox ESR is present in the generated root filesystem and creates a real X11 window as the unprivileged devnode user; the QEMU smoke test requires the corresponding runtime marker and a valid PNG framebuffer capture that is not effectively black before passing.
- Firefox loads the local, static gateway page without remote fonts, analytics or JavaScript dependencies.
- The gateway links only to https://devnode01.papadimitriou.pro.
- Browser profile and writable session state are RAM-backed and are discarded at reboot.
- NetworkManager starts even if the device has no active connection.
- Wired and Wi-Fi setup is reachable through NetworkManager applet / network settings.
- Xorg listens on no TCP port.
- The recovery Control Center provides read-only hardware/network/storage diagnostics.
- The image contains no embedded Kasm account, password, API key, SSH key or service token.
- Boundary tests fail if local model weights, llama.cpp, local Athena executables, Software Center or AI server services are reintroduced.

## External Kasm gates — not proved by QEMU

- DNS for the configured portal resolves from the target networks.
- The portal is reachable over HTTPS with a valid trusted TLS certificate.
- The Kasm login flow works in the shipped Firefox ESR version.
- User identity, MFA/SSO and workspace authorization are configured server-side.
- A user can launch, reconnect to and close an assigned Kasm Workspace.
- Clipboard, keyboard, mouse, display scaling and supported audio/video redirection behave correctly.
- Remote session disconnect and timeout policy behave as intended.
- The client contains no persistent authentication material after reboot.

## Athena Workspace gates

- A dedicated Athena workspace definition/image exists in the Genesis-AI-Studio Kasm monorepo.
- Image build is reproducible and pinned to a trusted base image.
- Athena service configuration, model/provider access, secrets and persistent data are handled server-side.
- No provider API key is copied into the DevNode01 client rootfs.
- Athena UI loads inside the Kasm session and can communicate with the server-side service.
- Access control, user isolation, workspace persistence, resource limits, logging and data retention are reviewed.
- A full login -> workspace launch -> Athena conversation -> logout/reconnect flow passes on the real Kasm deployment.

## Physical hardware QA

- Preserve the existing OS and internal SSD on the HP t630.
- Boot from removable USB only; verify both USB ports and UEFI selection.
- Validate Intel and AMD display output, keyboard, mouse, Ethernet and Wi-Fi configuration.
- On Intel hardware, inspect lspci -nnk for the active i915 or xe driver; use glxinfo -B, vulkaninfo --summary and vainfo to record OpenGL, Vulkan and VA-API capability.
- Count Vulkan as hardware-accelerated only when the Intel ANV device is selected; Lavapipe is a software renderer. A GPU generation without supported Vulkan capability must be recorded as such, not mistaken for a boot failure.
- Measure RAM use for the minimal browser/kiosk session; no local model memory is required.
- Confirm the client recovers after loss of network and can reopen the portal after reconnection.
- Validate suspend/resume and repeated reboot behavior where supported.

QEMU GUI smoke-test success proves that the virtualized UEFI boot and desktop session reached a real Firefox X11 window and that a decodable, non-uniform screenshot was captured. It does not prove physical Intel i915/Xe driver binding, hardware OpenGL/Vulkan acceleration or VA-API video decode. The screenshot is a visual review aid, not proof of correct physical GPU output. QEMU is not a substitute for physical PC validation, input/network hardware testing or end-to-end Kasm/Athena testing. The configured portal URL is a target, not a claim that the DNS record or service is currently available.
