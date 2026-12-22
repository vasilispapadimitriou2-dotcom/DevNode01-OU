# DevNode01 — Kasm Client Gateway Roadmap

## Phase 0 — Clean client foundation (alpha.8)

- Retain the custom x86_64 kernel, UEFI boot chain, BusyBox initramfs and RAM-backed Live root.
- Remove local AI inference, model weights, llama.cpp, Athena Go bridge and Software Center from the built client image.
- Reduce the desktop root to Xorg, Openbox, Firefox ESR, NetworkManager, certificates, diagnostics and the local static gateway page.
- Launch the local gateway in Firefox kiosk mode and direct users to devnode01.papadimitriou.pro.
- Keep a keyboard recovery Control Center and read-only hardware/network/storage tools.
- Emit build provenance, package manifests, SPDX SBOMs and hashes.

## Phase 1 — Real client validation

- Pass the new alpha.8 CI and QEMU/OVMF build pipeline.
- Test the USB image on the HP t630 and at least one reference x86_64 PC.
- Validate Ethernet and Wi-Fi configuration and recovery after network loss.
- Check browser compatibility, display scaling, keyboard, mouse and audio/video behavior with the target Kasm deployment.
- Confirm that credentials are not persisted across reboot.
- Verify DNS, TLS and Kasm portal sign-in from external networks.

## Phase 2 — Athena inside Kasm

- Add a dedicated Athena workspace image to the Genesis-AI-Studio Kasm monorepo.
- Decide the actual Athena application entrypoint and server-side inference/provider architecture before authoring the image.
- Keep all credentials, service tokens and provider API keys server-side, with a proper secret-management mechanism.
- Build and publish the workspace image to a private registry first.
- Register the image in Kasm and set authorization, persistent profile, resource, timeout and network policies.
- Test Athena entirely inside the Kasm workspace; the client OS remains unchanged.

## Phase 3 — Managed client operations

- Add a controlled update/signing process for the client image.
- Add portal maintenance/failover messaging without embedding account secrets.
- Define remote support and recovery policy.
- Establish release signing, vulnerability response, hardware compatibility and commercial support processes.

## Explicitly out of scope

- Local offline Athena or a bundled local LLM.
- Local Kasm server, container runtime or workspace pool.
- General-purpose desktop development toolchain.
- Local Software Center or source-code build sandbox.
- Disk installer or persistent OS deployment.

The client remains a thin endpoint. The hosted Kasm environment owns workspace applications and Athena.
