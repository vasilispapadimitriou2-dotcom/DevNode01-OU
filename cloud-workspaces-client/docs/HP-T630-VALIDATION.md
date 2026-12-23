# HP t630 — DevNode01 OS - Cloud Workspaces Client validation

## Purpose

This plan validates the thin-client image on the HP t630 without replacing or modifying the existing antiX installation or internal storage.

## Pre-test safeguards

- Keep the existing internal SSD and antiX installation untouched.
- Boot only from a separately prepared USB device.
- Verify the USB device by model and capacity before writing the raw image.
- Do not use any installer or partitioning utility; the DevNode01 image has no installer.

## Hardware checks

- Confirm UEFI boot from USB.
- Confirm the AMD GX-420GI / Carrizo Radeon R7E GPU is bound to the `amdgpu` kernel driver.
- Confirm Carrizo firmware blobs are present in the early initramfs before switching to the SquashFS root.
- Connect the monitor to DisplayPort first and verify `/sys/class/drm` reports the connector as connected.
- Confirm XRandR selects an active mode and LXDE paints a visible desktop. On failure inspect `/run/devnode01/display-output.log`, `/run/devnode01/Xorg.0.log` and GPU/firmware messages in `dmesg`.
- Validate keyboard, mouse and USB connectivity.
- Confirm the Ethernet controller is detected and receives network configuration.
- Test Wi-Fi detection and NetworkManager connection flow, where a compatible adapter/firmware is available.
- Check browser rendering and display scaling.
- Check audio/video redirection inside a real Kasm Workspace, not just on the local gateway page.

## Client and portal checks

- Confirm Firefox ESR opens the local DevNode01 gateway.
- Configure Ethernet/Wi-Fi and test both https://devnode01.papadimitriou.pro and https://workspaces.devnode01.eu.
- Confirm DNS resolution and trusted TLS for each hostname from the actual network.
- Sign in to Kasm and launch an assigned Workspace.
- Validate reconnect, logout and idle timeout behavior.
- Reboot the client and confirm the local browser profile and session state are discarded.

## Performance checks

Record idle and active RAM use for the kernel, Xorg, Openbox, Firefox and NetworkManager. There is no local AI model, so no LLM inference or model-memory benchmark is relevant to this edition.

## Pass criteria

- Boot reaches the gateway without local server or AI runtime processes.
- Ethernet/Wi-Fi can be configured through NetworkManager.
- The portal opens over trusted HTTPS and Kasm sign-in succeeds.
- An assigned Kasm Workspace launches and supports expected keyboard, pointer, clipboard, display and audio/video behavior.
- No local internal-disk write occurs during client boot or session use.

A QEMU boot cannot substitute for these physical and end-to-end Kasm checks.
