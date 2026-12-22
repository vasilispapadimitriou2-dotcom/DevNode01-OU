# SBOM and third-party compliance status — Cloud Workspaces Client

**Product:** DevNode01 OS Cloud Workspaces Client 0.1.0-alpha.9  
**Release status:** Engineering preview; no legal certification.

The dedicated build under `cloud-workspaces-client/` generates per-build SPDX inventories for the Debian desktop root, initramfs and UEFI boot media; exact Debian binary/source package indexes; `firmware-packages.tsv`; Debian copyright and common-license archives; source materials and SHA-256 checksums.

The selected firmware packages include Intel graphics, Intel Wi-Fi, Intel miscellaneous and AMD graphics firmware from Debian's `non-free-firmware` repository component. Firmware is binary vendor material subject to package/file-specific redistribution terms and is not licensed under the Linux kernel GPL merely because a kernel driver loads it.

The Intel graphics stack includes Linux `i915` and `xe` modules, Mesa OpenGL/EGL/GBM and Vulkan ANV where supported, Intel Media Driver VA-API and legacy i965 VA-API. Mesa has component-specific licensing; the exact Debian copyright files are part of each build output.

The per-build SBOM and licence archives must be retained with the matching IMG and checksums. Automated inventories are technical evidence only. They do not replace file-level licence review, source-offer compliance, legal review or physical hardware acceptance.
