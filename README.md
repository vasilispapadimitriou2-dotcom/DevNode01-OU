# DevNode01 OS

**Created and developed by DevNode01 OÜ**  
**Product:** DevNode01 PC Live  
**Current engineering preview:** 0.1.0-alpha.5 — Build #112  
**Repository:** https://github.com/vasilispapadimitriou2-dotcom/DevNode01-OU

DevNode01 is an independently developed x86_64 PC Live operating-system project. Its original project work includes the custom kernel configuration, boot and initramfs integration, RAM-backed Live runtime, desktop gateway, user interface, Athena local-AI integration, source-build Software Center, product configuration and build orchestration. The graphical root filesystem uses selected Debian Trixie binary packages from a fixed snapshot for hardware, browser and development-tool components. DevNode01 is not a renamed Debian desktop ISO or a Debian Live image.

## Current release scope

- x86_64 PC systems with 64-bit UEFI firmware.
- Removable-media Live boot from a raw GPT USB disk image.
- Read-only SquashFS system root with a RAM-backed OverlayFS session.
- Xorg + Openbox desktop and custom DevNode01 / Athena interface.
- Firefox ESR in kiosk mode.
- Local Athena inference using llama.cpp and the Llama 3.2 1B Instruct model.
- Source-build Software Center with a constrained build workflow.

**Not supported by Build #112:** Legacy BIOS, 32-bit UEFI, ARM64, Secure Boot, installation to internal storage, persistent disk installation and a Server edition. Do not infer support for every PC from a successful virtual-machine boot.

## Validation status

The Build #112 engineering image passed the documented QEMU/OVMF UEFI USB boot smoke test. Physical HP t630 validation and broader real-hardware testing are not yet certified. This is an experimental engineering preview, not production-ready or suitable for critical workloads.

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

This is a Live engineering image, not an installer. Writing a raw image to a USB drive overwrites that USB drive. Verify the target device by model, capacity and device path; never select the host computer's internal SSD or system disk. Back up the target USB drive first.
