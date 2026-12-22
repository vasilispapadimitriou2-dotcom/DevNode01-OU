# DevNode01 OS Cloud Workspaces Client

**DevNode01 OS Cloud Workspaces Client** is the dedicated x86_64 UEFI Live thin client for the hosted Kasm Workspaces service at <https://devnode01.papadimitriou.pro>.

## Current branch and release

- Branch: `devnode01/cloud-workspaces-client`
- Engineering release: `0.1.0-alpha.9`
- Target: x86_64 PC, 64-bit UEFI removable USB
- Desktop: Debian Trixie LXDE, Xorg and Firefox ESR
- Storage: read-only SquashFS with RAM-backed OverlayFS; no installer
- Graphics: Intel i915/Xe, Mesa OpenGL/Vulkan ANV and VA-API stack; AMD/NVIDIA modules remain available subject to hardware/firmware support
- AI boundary: **no local model, inference server or Athena daemon**. Athena is intended to run in a separately deployed Kasm Workspace.

The source and build pipeline are under [cloud-workspaces-client/](cloud-workspaces-client/). Read its [technical README](cloud-workspaces-client/README.md), [release gates](cloud-workspaces-client/docs/RELEASE-GATES.md), [public notice](cloud-workspaces-client/PUBLIC-NOTICE.md) and [third-party notices](cloud-workspaces-client/THIRD_PARTY_NOTICES.md).

## Build and validate

The dedicated GitHub Actions workflow runs source syntax and boundary tests, builds the raw USB image, validates GPT/EFI/FAT32 layout, boots the image in QEMU/OVMF through USB mass-storage, captures and validates a non-black GUI screenshot, and only then creates a Draft Release with checksums, SPDX inventories, firmware package records and source materials.

Open the [Cloud Workspaces Client workflow](https://github.com/vasilispapadimitriou2-dotcom/DevNode01-OU/actions/workflows/cloud-workspaces-client.yml).

A successful QEMU test validates the virtualized boot/desktop path only. Physical Intel/AMD GPU, Wi-Fi, display, input and live Kasm acceptance are still required before promotion beyond alpha.

## Legacy project scope

The repository's original `main` branch retains the older DevNode01 PC Live alpha.5 project and separate mobile/Nokia workstreams. That legacy build included local Athena components and is **not** the Cloud Workspaces Client described by this branch. This branch is the dedicated Kasm-only client edition; do not use the legacy alpha.5 image as its release artifact.

## Ownership and licensing

Original DevNode01 materials remain subject to the proprietary-source notice and the applicable ownership documentation. Third-party components retain their own licences. Selected Intel/AMD firmware comes from Debian's `non-free-firmware` component and remains subject to package/file-specific redistribution terms. The build's SPDX and copyright files are technical inventories, not a legal certification.

This is experimental software, not production-certified. Writing its raw image overwrites the selected USB device; never select the host's internal SSD.
