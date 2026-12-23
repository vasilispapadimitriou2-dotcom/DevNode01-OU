# DevNode01 OS - Cloud Workspaces Client — Architecture

## Product boundary

DevNode01 OS - Cloud Workspaces Client is a non-installable x86_64 UEFI Live client for a separately hosted Kasm Workspaces deployment. It does not host Kasm, create containers, manage users, run Athena, expose application APIs or act as a general-purpose local desktop.

Its local responsibilities are limited to booting the PC, identifying hardware, providing network connectivity, presenting a minimal desktop and opening either of the two configured HTTPS entry points:

- https://devnode01.papadimitriou.pro
- https://workspaces.devnode01.eu

## Boot chain

1. UEFI loads the removable-media fallback loader at EFI/BOOT/BOOTX64.EFI.
2. GRUB starts the custom Linux kernel and a small static BusyBox/musl initramfs.
3. The initramfs discovers the boot medium, mounts the read-only SquashFS root, creates a tmpfs OverlayFS upper layer and switches root.
4. The custom root init starts udev, D-Bus and NetworkManager. Missing network connectivity does not stop the local boot.
5. Xorg starts on the local VT with TCP listening disabled. The session activates a connected monitor mode, disables DPMS/blanking, then starts standard LXDE for the unprivileged devnode user.
6. Firefox ESR remains stopped until the user selects the portal selector or one of the desktop shortcuts; it uses a temporary profile.
7. The user opens one of the two configured HTTPS destinations. Authentication and remote workspace lifecycle remain server-side.
8. If graphics or the browser fails, the keyboard Control Center offers read-only diagnostics and an emergency shell.

## Runtime components

| Layer | DevNode01 OS Cloud Workspaces Client |
|---|---|
| Kernel | Linux 6.18.68, verified upstream signature |
| Initramfs | Static BusyBox/musl; removable-media discovery |
| Root filesystem | Read-only SquashFS from fixed Debian Trixie snapshot |
| Session writes | tmpfs OverlayFS upper layer |
| Desktop | Xorg + standard LXDE (Openbox-LXDE, LXPanel, PCManFM) |
| Network | NetworkManager + NetworkManager applet + wpa_supplicant |
| Browser | Firefox ESR kiosk, volatile profile |
| Local landing page | Static HTML/CSS/JS under /usr/share/devnode01/gateway |
| Remote services | Hosted entry points: devnode01.papadimitriou.pro and workspaces.devnode01.eu |
| Local AI / API services | None |
| Installer / Server | Not included |

## Remote workspace and Athena data path

PC hardware
  -> DevNode01 Live Client
  -> NetworkManager
  -> Firefox kiosk
  -> HTTPS portal: devnode01.papadimitriou.pro
  -> Kasm Workspaces authentication and session broker
  -> User-selected Kasm Workspace container
  -> Athena AI interface and hosted AI services

The client must not hold Kasm passwords, provider API keys, model weights or a privileged AI tool executor. User identity, workspace authorization and session policy remain server-side.

Athena is not considered deployed until its dedicated Kasm workspace image and service dependencies are present in the workspace repository and verified through an actual Kasm session.

## Related GitHub projects

- The private Genesis-AI-Studio repository is the Kasm workspace monorepo. Its current workspaces directory contains the AnyDesk workspace image; an Athena-specific workspace image is still a separate implementation task.
- A similarly named private Next.js Genesis AI Studio application uses Genkit and the Google AI plugin with a Gemini 2.5 Flash model setting. That is an AI application, not evidence that an Athena container has already been published or registered in Kasm.
- The old local Athena Go client, llama.cpp runtime, bundled Llama/OLMo model files, local Python gateway, and Software Center are not part of this client image.

## Security and privacy

- The OS root is immutable at runtime; writable session state is memory-backed.
- Firefox runs unprivileged with a temporary profile.
- Browser telemetry, Pocket, Firefox accounts and password saving are disabled by policy.
- NetworkManager stores no preconfigured Wi-Fi secrets; the user supplies network credentials through the normal desktop network UI.
- The image contains no portal password, API key, service token or SSH private key.
- The X server listens only on the local display, not a LAN interface.
- The gateway page contains a fixed HTTPS link and no remote JavaScript, analytics, fonts or third-party assets.
- QEMU verifies UEFI USB boot, the X11/LXDE session, active display mode and screenshot only; it cannot certify physical GPU acceleration, external DNS, TLS, authentication or a Kasm workspace.

## Storage

SquashFS is mounted read-only. OverlayFS changes, /run, /tmp and the Firefox profile are RAM-backed. Reboot discards the client session. No installer is included; the Live image does not intentionally write to the internal SSD.

## Build provenance

The build verifies the pinned Linux kernel signature and BusyBox checksum. It records the Debian package manifest, SBOMs for the root filesystem/initramfs/boot media, upstream source materials and SHA-256 checksums. These automated records are technical inventories, not legal certification.
