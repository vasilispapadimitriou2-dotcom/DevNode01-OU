# Third-Party Notices — DevNode01 PC Live Edition 0.1.0-alpha.5

This is a preliminary inventory for the publicly published source repository and the PC Live engineering preview. Before distributing the prebuilt image or bundled model, DevNode01 OÜ must produce an accurate SBOM for that exact artifact, pin every component revision, include all license texts and notices, provide required corresponding source and verify the redistribution terms for all model materials. See [SBOM-STATUS.md](../SBOM-STATUS.md).

| Component | Version | Purpose | License / terms |
|---|---:|---|---|
| Linux kernel | 6.18.68 | Kernel | GPL-2.0-only |
| BusyBox | 1.38.0 | Initial userspace | GPL-2.0-only |
| bzip2 library component | Bundled BusyBox libarchive component | bzip2 decompression | bzip2-1.0.4 |
| musl | Toolchain version recorded by build | Static C runtime for BusyBox | MIT |
| GNU GRUB | Runner package version recorded by build | BIOS/UEFI bootloader | GPL-3.0-or-later and component-specific licenses |
| Go toolchain and standard library | Runner package version recorded by build | Athena local API bridge and CLI | BSD-3-Clause and component-specific notices |
| llama.cpp | 1.1.1, commit `1579b02545274244eb159d204218d8dfab37baf0` | Local CPU inference runtime | MIT |
| Llama 3.2 1B Instruct | GGUF Q4_K_M quantization, distributed by bartowski | Local language model | Llama 3.2 Community License (Meta) |

## Desktop package source and notices

The graphical root filesystem is assembled from a fixed Debian Trixie snapshot dated 2026-12-15; it is not a Debian Live image. The build records exact installed package names and versions in dist/desktop-packages.txt. The image retains package copyright files under /usr/share/doc/*/copyright. The package manifest and notices must accompany every redistribution. Firmware packages may have non-free redistribution terms; verify each package license and the target jurisdiction before publishing the ISO.

## Llama 3.2 attribution

The Live image includes a copy of the Llama 3.2 Community License Agreement and the required attribution notice at `/usr/share/licenses/llama3.2/`.

Required attribution:

> Llama 3.2 is licensed under the Llama 3.2 Community License, Copyright © Meta Platforms, Inc. All Rights Reserved.

The product interface prominently displays **Built with Llama**. The Llama 3.2 Community License Agreement and Acceptable Use Policy apply to the model materials. Verify eligibility and obligations before public redistribution or commercial deployment.

The included GGUF file is `Llama-3.2-1B-Instruct-Q4_K_M.gguf`, from `bartowski/Llama-3.2-1B-Instruct-GGUF`. SHA-256:

`6f85a640a97cf2bf5b8e764087b1e83da0fdb51d7c9fab7d0fece9385611df83`

## Upstream locations

- Linux: https://www.kernel.org/
- BusyBox: https://busybox.net/
- musl: https://musl.libc.org/
- GNU GRUB: https://www.gnu.org/software/grub/
- llama.cpp: https://github.com/ggml-org/llama.cpp
- Llama models and license: https://github.com/meta-llama/llama-models
- Debian snapshot archive: https://snapshot.debian.org/

## Linux kernel verification

The build downloads the official kernel.org release tarball and detached signature. It checks the primary signing-key fingerprint against:

`647F28654894E3BD457199BE38DBBDC86092693E`

The detached signature is verified against the uncompressed tar stream before extraction.

## Distribution obligations

Before public or commercial distribution, DevNode01 OÜ must ensure that:

1. All exact third-party package versions and hashes are recorded.
2. All exact license texts and copyright notices are included.
3. Corresponding source code and build scripts are made available where the relevant license requires it.
4. Llama redistribution conditions and Acceptable Use Policy are satisfied.
5. The product EULA preserves all third-party license rights.
6. Build provenance and the SPDX SBOM are complete.

The alpha image is an engineering artifact, not yet approved for public redistribution.
