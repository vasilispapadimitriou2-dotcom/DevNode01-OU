# Third-Party Notices — DevNode01 OS Cloud Workspaces Client 0.1.0-alpha.9

**Creator of original DevNode01 materials:** DevNode01 OÜ  
**Release class:** Engineering pre-release  
**Target:** x86_64 PC, 64-bit UEFI, non-installable Live USB  
**Debian snapshot:** Trixie 20261215T000000Z (main + non-free-firmware)

This notice identifies major upstream components and the compliance records generated for this build. It is not a substitute for reviewing every installed package's copyright file and every firmware file's redistribution terms.

## Graphics and hardware stack

| Component | Purpose | License / terms |
|---|---|---|
| Linux kernel 6.18.68, including Intel i915 and xe DRM drivers | Kernel-mode graphics driver, DRM/KMS | GPL-2.0-only for the kernel; the corresponding kernel source and COPYING file are included in the source materials. |
| Mesa (OpenGL, EGL, GBM and Vulkan ANV) | Intel and other GPU userspace graphics; Vulkan ANV on supported Intel generations | Mesa is primarily MIT-licensed, but individual components/files have different copyrights and licenses. See Mesa's component licensing and the Debian copyright archive. |
| Intel Media Driver (intel-media-va-driver) | VA-API video acceleration for Intel Gen8+ GPUs | MIT, with portions under BSD-3-Clause. |
| Legacy Intel VA-API (i965-va-driver) | VA-API for older Intel G45/HD Graphics families | Use the exact Debian package copyright file supplied in the release; do not assume one licence for all included components. |
| libva and VA-API utilities | VA-API loader/API and diagnostics | Upstream libva/libva-utils are MIT-licensed; Debian package copyright files are included. |
| Vulkan loader and tools (libvulkan1, vulkan-tools) | Vulkan loader and capability diagnostics | See the package-specific Debian copyright files and SPDX inventory. |
| Intel GPU firmware (firmware-intel-graphics) | Intel iGPU/IPU firmware used by i915/Xe-supported hardware | Debian non-free-firmware; binary firmware carries file/vendor-specific terms. It is not represented as GPL or generally open-source software. |
| Intel Wi-Fi firmware (firmware-iwlwifi) | Firmware for supported Intel wireless adapters | Debian non-free-firmware; binary firmware carries file/vendor-specific terms. |
| Intel miscellaneous firmware (firmware-intel-misc) | Firmware for supported Intel miscellaneous devices, including Bluetooth-related firmware | Debian non-free-firmware; inspect the included per-package copyright file. |
| AMD/ATI GPU firmware (firmware-amd-graphics) | Firmware for supported AMD/ATI GPUs | Debian non-free-firmware; binary firmware carries file/vendor-specific terms. |

## Other major upstream components

| Component | Build pin / version | License / terms |
|---|---|---|
| BusyBox | 1.38.0 | GPL-2.0-only; source bundle includes the patch and configuration. |
| GNU GRUB EFI | Exact Ubuntu source package version in source bundle | GPL-3.0-or-later and component-specific notices. |
| musl | Build runner package version recorded in build metadata | MIT; package/source attribution is included in the build materials. |
| Xorg / LXDE / Openbox | Debian Trixie snapshot 2026-12-15 | Individual component licences; see installed-package SBOM and copyright archive. |
| Firefox ESR | Debian Trixie snapshot 2026-12-15 | Mozilla Public License 2.0 and component-specific notices. |
| NetworkManager | Debian Trixie snapshot 2026-12-15 | GPL-2.0-or-later and component-specific notices. |
| Debian packages | Pinned Debian Trixie snapshot 2026-12-15 | Per-package licence metadata and copyright files in the release inventory. |

## Debian repository components and firmware disclosure

The build enables Debian main and non-free-firmware. It does not enable contrib or the general non-free component. The installed firmware packages are enumerated with exact versions and source-package references in firmware-packages.tsv and debian-packages.tsv.

Firmware is binary vendor material, not Linux kernel source and not covered by the kernel's GPL licence merely because a kernel driver loads it. Redistribution must follow the package/file-specific firmware terms. The release includes the Debian copyright files, common license texts and package/source indexes to support a review of those conditions.

## Compliance materials attached to the release

The private draft release is intended to include:
- SPDX inventories for the Debian root filesystem, early initramfs and UEFI boot media.
- Exact installed Debian binary-package versions and Debian source-package index.
- firmware-packages.tsv, with the exact selected firmware package versions and sections.
- Debian per-package copyright files, common license texts and additional DevNode01/third-party notices.
- Pinned Linux and BusyBox sources, GNU GRUB corresponding source, build inputs and SHA-256 checksums.
- COMPLIANCE-STATUS.md and compliance-summary.txt.

SPDX generation and package inventories are technical records. Automated license identification can be incomplete or ambiguous, and these files do not constitute legal certification or a completed commercial redistribution audit.

## Project-specific materials and AI boundary

Copyright © 2026 DevNode01 OÜ applies only to original DevNode01 materials to the extent that the company is the rights holder or has received valid assignments. No blanket open-source licence is provided for original DevNode01 code, artwork, branding or product identity. Public visibility does not grant a general right to reuse those materials.

No Llama or OLMo model weights, llama.cpp inference engine, local Athena runtime or Software Center is bundled in this client milestone. Athena AI is intended to run in the hosted Kasm Workspace environment. Any remote model/provider/API remains subject to its own terms and separate deployment review.

Upstream references:
- Linux: https://www.kernel.org/
- BusyBox: https://busybox.net/
- GNU GRUB: https://www.gnu.org/software/grub/
- Mesa licensing: https://docs.mesa3d.org/license.html
- Intel Media Driver: https://github.com/intel/media-driver
- Intel libva: https://github.com/intel/libva
- Debian Trixie firmware packages: https://packages.debian.org/trixie/firmware-intel-graphics and https://packages.debian.org/trixie/firmware-iwlwifi
- Debian package snapshot: https://snapshot.debian.org/archive/debian/20261215T000000Z/

Third-party components remain governed by their own licences. Corresponding source, notices and attribution must accompany the relevant binaries as required by those licences. This notice is not a legal opinion, does not guarantee that every package's licence has been correctly classified, and does not replace qualified legal review before commercial distribution.
