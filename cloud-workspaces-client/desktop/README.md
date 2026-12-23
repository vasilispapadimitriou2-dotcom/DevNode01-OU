# DevNode01 OS - Cloud Workspaces Client — LXDE desktop runtime

DevNode01 OS Cloud Workspaces Client uses the standard Debian LXDE desktop components from the fixed Debian Trixie snapshot. DevNode01 does not ship a custom desktop shell or a custom window-manager configuration.

## Desktop components

- Xorg runs on the local VT with TCP listening disabled.
- Intel integrated graphics are supported through the modular Linux i915 and xe kernel drivers and the kernel DRM/KMS modesetting path. Intel GPU firmware remains in the live root and is available when udev loads the modules.
- Mesa supplies OpenGL/EGL/GBM and Vulkan. mesa-vulkan-drivers includes the Intel ANV Vulkan implementation for supported GPU generations; vulkan-tools provides vulkaninfo, and mesa-utils provides glxinfo.
- VA-API video acceleration includes intel-media-va-driver for Intel Gen8+ hardware and i965-va-driver for legacy Intel G45/HD Graphics families, alongside mesa-va-drivers and vainfo.
- Intel iwlwifi and Bluetooth are built into the kernel, so their firmware is copied into the early initramfs. Intel Wi-Fi firmware is supplied by firmware-iwlwifi; graphics firmware by firmware-intel-graphics; miscellaneous Intel device firmware by firmware-intel-misc.
- The packaged LXDE session starts the standard Openbox-LXDE window manager, LXPanel and PCManFM desktop/file manager.
- The desktop session disables screen blanking, applies a visible background and runs XRandR auto-configuration; it does not declare the desktop ready until a connected output has an active mode.
- AMDGPU/KMS support includes the Carrizo firmware required by the HP t630 Radeon R7E; the build checks that the Carrizo blobs are present in the early initramfs.
- LXPanel hosts the NetworkManager applet for Ethernet and Wi-Fi configuration.
- Firefox ESR is not launched during boot. The LXDE Applications > Internet menu includes DevNode01 Portal Selector. Two desktop shortcuts open the DevNode01 portal and Cloud Workspaces portal; Firefox runs as the unprivileged devnode user.
- LXTerminal and xterm remain available for normal terminal access and recovery.

## X11 authorization and startup

PID 1 creates a temporary MIT-MAGIC-COOKIE-1 X11 authorization file in /run/devnode01. The file is readable only by root and the devnode group. The session script verifies the user can query the display before starting LXDE. Xorg and xinit logs are retained under /run/devnode01 for the current RAM session.

The QEMU smoke test requires the X11 access probe, a connected XRandR output with an active mode, LXDE window manager/panel/desktop components and an actual non-black desktop framebuffer screenshot. Firefox is deliberately not auto-started and is validated separately through a manual portal selection.

## Local services

There is no local app API, AI bridge, model server or software-build service. The only local HTTP-independent content is the static gateway page stored under /usr/share/devnode01/gateway.

The two configured remote entry points are https://devnode01.papadimitriou.pro and https://workspaces.devnode01.eu. User authentication and remote workspace lifecycle are handled by the hosted services.

## Live storage model

The compressed SquashFS root is immutable. OverlayFS changes, /run, /tmp and the Firefox profile are RAM-backed. No installer is present. No partitioning, formatting or writes to the internal disk are performed by the intended client workflow. Reboot discards the local session and temporary browser profile.

## Network and privacy

NetworkManager starts even when no network is present. Ethernet uses DHCP by default; Wi-Fi can be configured from the LXPanel NetworkManager applet. The user enters their own network credentials through the normal desktop UI.

Firefox policy disables telemetry, studies, Pocket, Firefox account integration and password saving. The client image contains no Kasm password, API key, provider token or private SSH key. The gateway page has no external fonts, analytics, remote JavaScript or third-party assets.

Vulkan hardware acceleration is generation-dependent. A vulkaninfo result showing the software Lavapipe driver is a CPU fallback, not proof of Intel GPU acceleration. Physical hardware qualification must inspect the active kernel driver and renderer; QEMU GUI success alone does not validate Intel 3D acceleration.

The client is not considered secure for deployment until the actual Kasm portal, TLS configuration, workspace authorization and endpoint update process have been reviewed.
