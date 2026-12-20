# DevNode01 OS — Release Notes

## 0.1.0-alpha.5 — Build #112

**Release status:** Engineering pre-release  
**Release date:** 19 December 2026  
**Product:** DevNode01 PC Live  
**Target architecture:** x86_64 PC with 64-bit UEFI firmware  
**Media:** Raw GPT USB disk image, distributed inside a ZIP archive  
**Creator and developer:** DevNode01 OÜ

### Downloads

- **[DevNode01-OU release page](https://github.com/vasilispapadimitriou2-dotcom/DevNode01-OU/releases/tag/v0.1.0-alpha.5-build112)**
- **[Download USB image ZIP](https://github.com/vasilispapadimitriou2-dotcom/ChonOS/releases/download/v0.1.0-alpha.5-build112/devnode01-usb-x86_64-0.1.0-alpha.5.img.zip)**
- [ZIP SHA-256 checksum file](https://github.com/vasilispapadimitriou2-dotcom/ChonOS/releases/download/v0.1.0-alpha.5-build112/devnode01-usb-x86_64-0.1.0-alpha.5.img.zip.sha256)
- [Original build release and complete asset list](https://github.com/vasilispapadimitriou2-dotcom/ChonOS/releases/tag/v0.1.0-alpha.5-build112)

The ZIP is 1,817,489,593 bytes (about 1.82 GB). It contains the raw x86_64 UEFI USB disk image. Extract the archive before writing the image to removable media. Verify the ZIP using its accompanying SHA-256 checksum file.

The prebuilt ZIP remains hosted at the original Build #112 release location in the ChonOS repository. This DevNode01-OU release record links to that canonical asset and does not create a second public binary mirror or alter the image.

### Included

- Custom DevNode01 boot and Live runtime integration.
- GPT USB layout with a FAT32 EFI System Partition and UEFI removable-media fallback loader.
- Read-only SquashFS system root with a RAM-backed OverlayFS session.
- Xorg + Openbox desktop and custom Athena interface.
- Firefox ESR kiosk session.
- Local Athena inference through llama.cpp and the Llama 3.2 1B Instruct GGUF model.
- Source-build Software Center with a constrained build workflow.

### Build provenance

- Original build repository: [vasilispapadimitriou2-dotcom/ChonOS](https://github.com/vasilispapadimitriou2-dotcom/ChonOS)
- GitHub Actions workflow: [Build #112](https://github.com/vasilispapadimitriou2-dotcom/ChonOS/actions/runs/50336612585)
- Build source commit: [33c374ffb2504ea1355eea753c366079dabb92d7](https://github.com/vasilispapadimitriou2-dotcom/ChonOS/commit/33c374ffb2504ea1355eea753c366079dabb92d7)
- Original release tag: [v0.1.0-alpha.5-build112](https://github.com/vasilispapadimitriou2-dotcom/ChonOS/releases/tag/v0.1.0-alpha.5-build112)

### Validation

The Build #112 engineering image passed:
- CI source syntax, Athena tests and Software Center tests.
- GPT/FAT32/UEFI image preflight.
- QEMU/OVMF UEFI USB boot smoke test.

**Physical HP t630 validation and broader real-hardware testing are not yet complete.** QEMU success does not guarantee compatibility with a physical PC.

### Scope and known limitations

- x86_64 UEFI removable media only.
- Legacy BIOS, 32-bit UEFI, ARM64 and Secure Boot are unsupported.
- Non-installable Live image; no installer or internal-disk partitioning is included.
- The system root is read-only SquashFS with a RAM-backed session overlay.
- Persistent installation and a Server edition are not part of this release.
- Athena's Greek-language output is experimental.
- Model performance and resource use still require physical-device measurements.
- The Software Center build sandbox is not a complete runtime sandbox.

### Safety and third-party notices

This is an experimental engineering preview, not production-ready software. Do not use it for critical workloads, regulated systems, security-sensitive operations or irreplaceable data.

Writing the raw image to a USB drive overwrites the selected device. Identify the target by model, capacity and device path; back up the USB drive first; never select the host computer's internal SSD or system disk.

The prebuilt image and bundled AI model have not been cleared by this repository notice for general public mirroring, commercial redistribution or repackaging. Third-party components and the Llama model remain subject to their own licences, attribution and acceptable-use terms. Review [PUBLIC-NOTICE.md](PUBLIC-NOTICE.md), [COPYRIGHT.md](COPYRIGHT.md) and [Third-Party Notices](devnode01/THIRD_PARTY_NOTICES.md) before redistribution or commercial use.
