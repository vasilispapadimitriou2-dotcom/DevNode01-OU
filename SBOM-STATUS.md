# Software Bill of Materials (SBOM) status

**Status:** Pending — no complete release SBOM is published yet.  
**Product:** DevNode01 PC Live 0.1.0-alpha.5 — Build #112

This repository publishes the DevNode01 source tree and project documentation. It does not include the prebuilt Build #112 disk image, the bundled GGUF model binary or generated build output. A complete SBOM must describe the exact contents of a specific build artifact; a partial source-tree inventory must not be presented as a complete image SBOM.

## Required inputs before publishing an image SBOM

1. The exact installed package manifest generated for the image, including package names, versions, architectures, repositories and source package references.
2. Exact hashes and provenance for every downloaded source archive, binary package, firmware package, bootloader, kernel module and generated component.
3. The full set of applicable licence texts, copyright notices and redistribution conditions.
4. Corresponding source and source-offer information where required by third-party licences.
5. The exact model identifier, quantization, source/distributor, checksum, licence and required attribution for the Llama 3.2 model asset.
6. Build provenance linking the SBOM to the source commit, builder workflow, toolchain, package snapshot, configuration and final image checksum.

## Current known inventory

See [THIRD_PARTY_NOTICES.md](devnode01/THIRD_PARTY_NOTICES.md) for the preliminary known component inventory and outstanding licence review. The build process records a package manifest and checksums under `devnode01/dist/`; those generated release records are intentionally excluded from Git.

## Release gate

Do not publish or commercially redistribute the prebuilt ISO/IMG or bundled model as a generally reusable download until an accurate machine-readable SBOM (SPDX or another explicitly identified supported format), the required notices, redistribution rights and corresponding-source obligations have been reviewed for that exact artifact.

This status page is a transparent compliance checklist. It is not itself an SBOM and does not certify third-party licence compliance.
