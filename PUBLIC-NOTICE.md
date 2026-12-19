# DevNode01 OS — Public Use and Safety Notice

**Creator:** DevNode01 OÜ  
**Product:** DevNode01 PC Live  
**Engineering preview:** 0.1.0-alpha.5 — Build #112  
**Notice date:** 19 December 2026

## 1. Experimental software

DevNode01 0.1.0-alpha.5 is an engineering preview, not a production-ready operating system. It has not completed physical hardware qualification, full security review, accessibility review, comprehensive data-loss testing or production support validation.

Build #112 targets x86_64 PCs using 64-bit UEFI removable-media boot. Legacy BIOS, 32-bit UEFI, ARM64 and Secure Boot are outside the verified scope of this build. A successful QEMU/OVMF boot does not establish compatibility with a physical PC.

This edition is a non-installer Live environment. It uses a read-only SquashFS system root and a RAM-backed session overlay. It is not designed to install to or repartition the host's internal disk.

Do not use this engineering preview for production, critical infrastructure, regulated workloads, security-sensitive operations or irreplaceable data.

## 2. Raw image and data-loss warning

A raw disk image is not an ordinary document. Writing it to a USB device overwrites the selected target device and destroys existing data on it.

Before writing an image, identify the USB device by model, capacity and device path. Back up the target first. Never guess the device path and never select the host computer's internal SSD or system disk. The fact that DevNode01 is intended to boot as a Live system does not protect an incorrectly selected imaging target.

## 3. Third-party software, firmware and AI model

The OS uses third-party software and packages that are not owned by DevNode01 OÜ. They may impose attribution, notice, source-code, acceptable-use or redistribution conditions. Read [THIRD_PARTY_NOTICES.md](devnode01/THIRD_PARTY_NOTICES.md) and each upstream licence.

The Build #112 image has used a Llama 3.2 model under Meta's separate Llama 3.2 Community License and Acceptable Use Policy. Required model attribution and the “Built with Llama” notice must be retained where applicable. These model terms are separate from DevNode01's proprietary source terms.

The third-party inventory in this repository is a preliminary engineering inventory. It is not yet a complete SPDX SBOM. The prebuilt image and bundled model are not approved by this repository notice for general mirroring, commercial redistribution or repackaging until exact package versions, hashes, firmware terms, model terms, notices and corresponding-source obligations have been reviewed.

## 4. Warranty and support

The engineering preview and original DevNode01 materials are provided “AS IS” to the maximum extent permitted by applicable law. No warranty of merchantability, fitness for a particular purpose, non-infringement, uninterrupted operation, security or compatibility is promised. No service-level agreement, fixed security response time, maintenance commitment or support entitlement is provided.

Nothing in this notice excludes rights or remedies that cannot lawfully be excluded.

## 5. Third-party rights

The proprietary terms for original DevNode01 materials do not replace, amend or restrict third-party licences. Where a third-party licence grants rights that cannot be restricted by this notice, that licence governs the relevant component.

This document is a project notice, not a substitute for a reviewed commercial EULA, legal opinion or a complete software supply-chain compliance audit.