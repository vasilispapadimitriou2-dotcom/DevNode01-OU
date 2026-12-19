# Release Notes

## 0.1.0-alpha.5 — Build #112

**Status:** Engineering preview  
**Target:** x86_64 PC, 64-bit UEFI removable-media boot

### Included

- Custom DevNode01 boot and Live runtime integration.
- Read-only SquashFS system root with RAM-backed OverlayFS session.
- Xorg + Openbox desktop and custom Athena interface.
- Firefox ESR kiosk session.
- Local Athena inference through llama.cpp and the Llama 3.2 1B Instruct GGUF model.
- Source-build Software Center with a constrained build workflow.
- QEMU/OVMF UEFI USB boot smoke test.

### Validation

The Build #112 image passed the documented QEMU/OVMF UEFI USB boot smoke test. Physical HP t630 validation and wider real-hardware testing are outstanding.

### Known scope limitations

- x86_64 UEFI only for this build.
- Legacy BIOS, 32-bit UEFI, ARM64 and Secure Boot are not supported.
- No installer, persistent internal-disk deployment or Server edition.
- Athena's Greek-language output is experimental.
- Model performance and resource use require physical-device measurements.
- The Software Center build sandbox is not a complete runtime sandbox.
- The prebuilt image and bundled AI model have not been cleared for general public mirroring, commercial redistribution or repackaging.

See [PUBLIC-NOTICE.md](PUBLIC-NOTICE.md), [BUILDING.md](BUILDING.md) and [devnode01/docs/RELEASE-GATES.md](devnode01/docs/RELEASE-GATES.md).