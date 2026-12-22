# DevNode01 OS Cloud Workspaces Client — Ownership, use and release notice

**Project:** DevNode01 OS Cloud Workspaces Client  
**Project publishing identity stated by the maintainer:** DevNode01 OÜ  
**Notice date:** 22 December 2026  
**Release status:** 0.1.0-alpha.9 engineering preview

## 1. Ownership of DevNode01 materials

Proposed copyright notice: Copyright © 2026 DevNode01 OÜ. This statement applies only if DevNode01 OÜ is the legal rights holder or has received valid written assignments of the relevant rights. The repository name and this notice do not, by themselves, prove company registration or the chain of title. Confirm the legal entity and ownership of each original contribution before public publication.

This claim applies only to original DevNode01 materials, such as project-specific branding, original interface assets, integration code, configuration, build orchestration and documentation. It does not claim ownership of Linux, Debian packages, BusyBox, musl, GNU GRUB, Firefox, Xorg, NetworkManager, firmware or any other third-party work.

The DevNode01 name, logos and other brand identifiers are not licensed for third-party commercial use or for implying endorsement, affiliation or certification. Confirm ownership and any registered-trademark status separately; this notice is not evidence of registration.

## 2. Public visibility is not an open-source licence

Making a repository publicly visible does not, by itself, grant permission to copy, modify, redistribute, sublicense, sell or create derivative products from original DevNode01 materials.

Unless a separate written licence signed by the rights holder says otherwise, no licence is granted to original DevNode01 code, artwork, documentation, branding or product identity. Third-party components remain governed exclusively by their own applicable licences and notices. Nothing in this document removes rights that those third-party licences grant.

There is intentionally no blanket open-source licence for the DevNode01-specific materials in this repository. Do not assume that a public GitHub page or a visible source file is permission to reuse it.

## 3. Alpha software — use at your own risk

DevNode01 OS Cloud Workspaces Client 0.1.0-alpha.9 is an engineering preview, not a production-ready operating system or certified Kasm endpoint. It has not completed physical hardware qualification, full security review, accessibility review, data-loss testing or production support validation.

- Target platform: x86_64 PC using 64-bit UEFI removable-media boot.
- Legacy BIOS, 32-bit UEFI, ARM64 and Secure Boot are outside this build's supported scope.
- Hardware support varies by device, driver and firmware. A successful QEMU/OVMF test does not establish compatibility with a physical PC.
- The image is a non-installer Live environment with a read-only SquashFS root and RAM-backed session overlay.
- The client requires a reachable Kasm portal and working network connection for remote workspaces.
- The image does not host Kasm, Athena AI or remote applications.
- Do not use it for production, critical infrastructure, regulated workloads, irreplaceable data or security-sensitive operations.

The software and image are provided AS IS to the maximum extent permitted by applicable law. No warranty of merchantability, fitness for a particular purpose, non-infringement, uninterrupted operation or compatibility is promised. Nothing here excludes rights or remedies that cannot lawfully be excluded.

## 4. USB writing and data-loss warning

The published file is a raw disk image, not an ordinary document. Writing it to a USB device overwrites that target device and destroys existing data on it.

Before writing the image, identify the USB device by model, capacity and device path. Never guess the target. Never select the host computer's internal SSD or system disk. Back up the USB device first. The DevNode01 Live boot design does not include an installer or an intended internal-disk partitioning workflow, but that does not make an incorrectly selected imaging target safe.

## 5. Third-party software and remote services

Third-party components are not owned by DevNode01 OÜ and may impose attribution, source-code, notice or redistribution conditions. Read THIRD_PARTY_NOTICES.md and each upstream licence.

Athena AI is intended to be delivered as a separately managed Kasm Workspace. The DevNode01 client image does not bundle Athena source runtime, AI models, provider credentials or service tokens. Any AI model, hosted provider, remote API, workspace image or user data is governed by the applicable upstream terms, provider terms, Kasm configuration and separate deployment notices. This OS notice does not grant rights to those services or materials.

The current third-party inventory is preliminary. The client image must not be treated as approved for general public mirroring, commercial redistribution or repackaging until the exact package/firmware inventory, licence texts, notices, corresponding-source obligations and an SPDX SBOM have been reviewed and completed.

## 6. Security and support

Do not publish exploitable vulnerabilities, credentials, personal data or sensitive device logs in public issues. Use GitHub's private vulnerability-reporting feature if enabled for the repository; otherwise contact the maintainers through the repository owner's GitHub profile.

No service-level agreement, security response time, maintenance commitment or support entitlement is provided by this engineering preview.

## 7. Relationship to third-party terms

This notice governs only original DevNode01 materials to the extent controlled by the stated rights holder. It does not replace, amend or restrict third-party licences. Where a third-party licence grants rights that cannot be restricted by this notice, that licence governs the relevant component.

This document is a project notice, not a substitute for a reviewed commercial EULA, legal opinion or a complete third-party compliance audit.
