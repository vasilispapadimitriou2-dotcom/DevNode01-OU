# DevNode01 OÜ — Ownership, use and release notice

**Creator and developer:** DevNode01 OÜ  
**Product:** DevNode01 PC Live  
**Notice date:** 19 December 2026  
**Release status:** 0.1.0-alpha.5 engineering preview (Build #112)

## 1. Ownership of original DevNode01 materials

DevNode01 OÜ is the creator and developer of the original DevNode01 OS project materials. The copyright notice for those original materials is:

**Copyright © 2026 DevNode01 OÜ. All rights reserved.**

This applies to original DevNode01 project code, configuration, boot and runtime integration, build orchestration, original interface assets, documentation and branding to the extent created by DevNode01 OÜ or otherwise lawfully held by it.

This notice does not claim ownership of Linux, Debian, BusyBox, musl, GNU GRUB, Go, Python, Xorg, Openbox, Firefox, llama.cpp, Llama model materials, firmware or other third-party work. Those components remain subject to their own copyright and licences. See [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

The DevNode01 name, logos and brand identifiers are not licensed for third-party commercial use or for implying endorsement, affiliation or certification. This notice does not claim that a trademark registration exists.

## 2. Public visibility is not an open-source licence

This repository is public for source inspection. Public visibility does not grant a general licence to copy, modify, redistribute, sublicense, sell or create derivative products from original DevNode01 materials.

Unless DevNode01 OÜ grants a separate written licence, no general reuse or commercial licence is granted to original DevNode01 code, artwork, documentation, branding or product identity. Third-party components remain governed exclusively by their own applicable licences and notices. Nothing in this document removes rights that those third-party licences grant.

## 3. Alpha software — use at your own risk

DevNode01 0.1.0-alpha.5 is an engineering preview, not production-ready. It has not completed physical hardware qualification, full security review, accessibility review, comprehensive data-loss testing or production support validation.

- Target platform: x86_64 PC using 64-bit UEFI removable-media boot.
- Legacy BIOS, 32-bit UEFI, ARM64 and Secure Boot are outside this build's verified scope.
- Hardware support varies by device, driver and firmware. A successful QEMU/OVMF test does not establish compatibility with a physical PC.
- The image is a non-installer Live environment with a read-only SquashFS root and RAM-backed session overlay.
- Do not use it for production, critical infrastructure, regulated workloads, irreplaceable data or security-sensitive operations.

The software and image are provided “AS IS” to the maximum extent permitted by applicable law. No warranty of merchantability, fitness for a particular purpose, uninterrupted operation or compatibility is promised. Nothing here excludes rights or remedies that cannot lawfully be excluded.

## 4. USB writing and data-loss warning

The raw disk image is not an ordinary document. Writing it to a USB device overwrites that target device and destroys existing data on it. Identify the target by model, capacity and device path; never guess. Never select the host computer's internal SSD or system disk. Back up the USB device first.

## 5. Third-party software, firmware and AI model

Third-party components may impose attribution, source-code, notice, acceptable-use or redistribution conditions. Read [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) and each upstream licence.

The Build #112 image includes a Llama 3.2 model under Meta's separate Llama 3.2 Community License and Acceptable Use Policy. Required attribution and the “Built with Llama” notice must be retained where required.

The third-party inventory is preliminary. The Build #112 prebuilt image must not be treated as approved for general public mirroring, commercial redistribution or repackaging until exact package and firmware inventory, licence texts, notices, corresponding-source obligations and an SPDX SBOM have been reviewed.

## 6. Security and support

Do not publish exploitable vulnerabilities, credentials, personal data or sensitive device logs in public issues. Follow the repository's [SECURITY.md](../../SECURITY.md) policy. No service-level agreement, security response time, maintenance commitment or support entitlement is provided by this engineering preview.

This document is a project notice, not a substitute for a reviewed commercial EULA, legal opinion or a complete third-party compliance audit.
