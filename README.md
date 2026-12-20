# DevNode01 OS — Linux PC Live Operating System with Athena AI

![Official DevNode01 OÜ logo](assets/devnode01-logo.webp)

**Created and developed by DevNode01 OÜ**  
**Product:** DevNode01 PC Live  
**Current engineering pre-release:** 0.1.0-alpha.5 — Build #112  
**Official website:** https://devnode01.odoo.com  
**Source repository:** https://github.com/vasilispapadimitriou2-dotcom/DevNode01-OU

DevNode01 is an independently developed x86_64 Linux PC Live operating-system project. It is designed to boot from removable USB media on 64-bit UEFI PCs and provides a lightweight graphical desktop with a custom DevNode01 interface and Athena local-AI integration.

The original DevNode01 project work includes its custom kernel configuration, boot and initramfs integration, RAM-backed Live runtime, desktop gateway, user interface, Athena integration, source-build Software Center, product configuration and build orchestration. The graphical root filesystem uses selected Debian Trixie binary packages from a fixed snapshot for hardware, browser and development-tool components. DevNode01 is not a renamed Debian desktop ISO or a Debian Live image.

## Mobile development

DevNode01 Mobile is a separate development workstream for mobile phones. The first legacy-device research target is the Nokia N9 (RM-696 / Lankku), while Nura is being evaluated as an upstream reference for modern supported Linux phones. The Nokia N9 is not currently listed on Nura's installation page; do not confuse it with the Nokia N900.

The mobile work is currently at the research and device-bring-up planning stage. No mobile image has been built or flashed. See [Mobile development overview](mobile/README.md), [upstream research](mobile/UPSTREAM-RESEARCH.md), and the [Nokia N9 port plan](mobile/nokia-n9/README.md).

## Download the latest DevNode01 PC Live build

**Version:** 0.1.0-alpha.5  
**Build:** #112  
**Release date:** 19 December 2026  
**Target:** x86_64 PC with 64-bit UEFI firmware  
**Format:** Compressed ZIP containing a raw GPT USB disk image  
**ZIP size:** 1,817,489,593 bytes (about 1.82 GB)

- **[Open the DevNode01-OU GitHub release](https://github.com/vasilispapadimitriou2-dotcom/DevNode01-OU/releases/tag/v0.1.0-alpha.5-build112)**
- **[Download the Build #112 USB image ZIP](https://github.com/vasilispapadimitriou2-dotcom/ChonOS/releases/download/v0.1.0-alpha.5-build112/devnode01-usb-x86_64-0.1.0-alpha.5.img.zip)**
- [Download the ZIP SHA-256 checksum](https://github.com/vasilispapadimitriou2-dotcom/ChonOS/releases/download/v0.1.0-alpha.5-build112/devnode01-usb-x86_64-0.1.0-alpha.5.img.zip.sha256)
- [View the original Build #112 release and build evidence](https://github.com/vasilispapadimitriou2-dotcom/ChonOS/releases/tag/v0.1.0-alpha.5-build112)
- [View GitHub Actions workflow run #112](https://github.com/vasilispapadimitriou2-dotcom/ChonOS/actions/runs/50336612585)

The release entry in this repository is the DevNode01 project release announcement. The large prebuilt image remains hosted at its original build-release location in the ChonOS repository; it is linked here rather than duplicated or repackaged.

## Build #112 features

- x86_64 PC Live boot from removable USB media using GPT and a FAT32 EFI System Partition.
- Read-only SquashFS system root with a RAM-backed OverlayFS session.
- Xorg and Openbox lightweight graphical desktop.
- Custom DevNode01 / Athena interface.
- Firefox ESR kiosk session.
- Local Athena inference using llama.cpp and the Llama 3.2 1B Instruct model.
- Source-build Software Center with a constrained build workflow.

## Compatibility and validation

Build #112 targets x86_64 PCs with 64-bit UEFI firmware. Legacy BIOS, 32-bit UEFI, ARM64, Secure Boot, installation to internal storage, persistent disk installation and a Server edition are not supported by this build.

The engineering image passed the documented QEMU/OVMF UEFI USB boot smoke test. Physical HP t630 validation and broader real-hardware testing are not yet certified. QEMU success does not guarantee compatibility with every physical PC.

This is an experimental engineering preview, not a production-ready operating system. Do not use it for critical workloads, regulated systems, security-sensitive operations or irreplaceable data.

## Build from source

See [BUILDING.md](BUILDING.md) and the source tree under [devnode01/](devnode01/). Build prerequisites, pinned upstream inputs and output validation are documented there. The repository does not include the prebuilt Build #112 disk image or bundled model binary.

## Documentation

- [Build instructions](BUILDING.md)
- [Technical overview](devnode01/README.md)
- [Architecture](devnode01/docs/ARCHITECTURE.md)
- [Release gates and validation](devnode01/docs/RELEASE-GATES.md)
- [Copyright and ownership](COPYRIGHT.md)
- [Proprietary source notice](LICENSE)
- [Public use and safety notice](PUBLIC-NOTICE.md)
- [Third-party notices](devnode01/THIRD_PARTY_NOTICES.md)
- [SBOM status and release compliance gate](SBOM-STATUS.md)
- [Security policy](SECURITY.md)
- [Privacy statement](PRIVACY.md)
- [Release notes](RELEASE-NOTES.md)

## Ownership and licensing

Original DevNode01-specific code, documentation, interface assets, product identity and branding are created and maintained by DevNode01 OÜ and are reserved to the extent the company holds the relevant rights. **All Rights Reserved** applies only to original DevNode01 materials. It does not replace, override or restrict any third-party licence. See [COPYRIGHT.md](COPYRIGHT.md), [LICENSE](LICENSE) and [THIRD_PARTY_NOTICES.md](devnode01/THIRD_PARTY_NOTICES.md).

Public visibility of this repository does not grant a general licence to copy, modify, redistribute, sublicense, sell or create derivative products from original DevNode01 materials. Third-party components remain governed by their own licences.

## Safe-use warning

This is a Live USB engineering image, not an installer. Writing a raw image to a USB drive overwrites that USB drive. Verify the target device by model, capacity and device path; never select the host computer's internal SSD or system disk. Back up the target USB drive first.

The prebuilt image and bundled AI model are not approved by this repository notice for general mirroring, commercial redistribution or repackaging. Read [PUBLIC-NOTICE.md](PUBLIC-NOTICE.md) and [THIRD_PARTY_NOTICES.md](devnode01/THIRD_PARTY_NOTICES.md) before redistribution or commercial use.
