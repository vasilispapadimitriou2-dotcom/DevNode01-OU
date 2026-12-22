# Build #112 Distribution Audit

**Product:** DevNode01 PC Live 0.1.0-alpha.5  
**Release tag:** `v0.1.0-alpha.5-build112`  
**Build workflow run:** [50336612585](https://github.com/vasilispapadimitriou2-dotcom/ChonOS/actions/runs/50336612585)  
**Build source commit:** `33c374ffb2504ea1355eea753c366079dabb92d7`  
**Audit date:** 2026-12-20  
**Decision:** **NO-GO for public binary redistribution until the outstanding items below are closed.**

This is a technical distribution audit, not a legal opinion or a substitute for review by qualified counsel.

## 1. Verified build and release facts

- GitHub Actions Build #112 completed successfully.
- The private `ChonOS` release has a ZIP asset `devnode01-usb-x86_64-0.1.0-alpha.5.img.zip`.
- ZIP size: 1,817,489,593 bytes.
- ZIP SHA-256 recorded by GitHub: `d5563cc39770c46b2a72d3c9bc9bcc4122c3651a155ed7380fb7cd9ac9111030`.
- The public `DevNode01-OU` release record has no uploaded binary assets. It currently links to the private `ChonOS` release asset; unauthenticated visitors receive 404.

## 2. Component and source findings

| Component | Build #112 evidence | License / source status |
|---|---|---|
| Linux kernel 6.18.68 | Source tarball and detached signature downloaded; build script verifies the signature against fingerprint `647F28654894E3BD457199BE38DBBDC86092693E`; kernel config is retained in build outputs. | GPL-2.0-only. The build deletes the downloaded source tree and source directory before finishing. The source tarball, signature and complete corresponding source package are not attached to the release. |
| BusyBox 1.38.0 | Upstream tarball SHA-256 pinned to `34f9ea6ff8636f2c9241153b9114eefa9e65674a45318ae1ef95bb5f31c53bb2`; local patch and configuration are in the private source repository. | GPL-2.0-only. The upstream source tree is deleted before finishing; the release contains the checksum file, not the source archive. |
| GNU GRUB EFI | Runner log records `grub-efi-amd64-bin 2.12-1ubuntu7.3`; its `grub-mkstandalone` output is used for the UEFI loader. | GPL-3.0-or-later and component-specific notices. The corresponding source package and build inputs are not included in the release assets. |
| musl | Runner log records `musl-tools 1.2.4-2`; a musl copyright notice is copied into the image where available. | MIT. Preserve the notice. Source code is not generally required by the MIT license. |
| Go toolchain | Runner log records Go 1.22.2-2ubuntu0.5 components; the Debian rootfs also installs Go 1.24.4-1. The Go license is copied into the image. | BSD-3-Clause and component-specific notices. Preserve notices. |
| llama.cpp | Version 1.1.1, commit `1579b02545274244eb159d204218d8dfab37baf0`; its LICENSE is copied into the image. | MIT. Preserve the license and copyright notice. |
| Llama 3.2 1B Instruct GGUF | Model SHA-256 pinned to `6f85a640a97cf2bf5b8e764087b1e83da0fdb51d7c9fab7d0fece9385611df83`; build script downloads the Meta Llama 3.2 license, writes the required attribution NOTICE, and installs both in the image. | Llama 3.2 Community License. Retain the Agreement and attribution, prominently display **Built with Llama**, and comply with the Acceptable Use Policy. The exact downloaded license text has not been separately hash-recorded in the release. |
| Debian Trixie desktop packages | Fixed snapshot `20261215T000000Z`; build creates `desktop-packages.txt` from dpkg-query and retains package copyright directories in the image. The workflow logs show 482 downloaded package records: 473 from `main` and 9 from `non-free-firmware`. | A full SPDX SBOM and per-package license audit are not attached to the release. The 482 download records are not a complete installed-package inventory because debootstrap installed a base system earlier. |

## 3. Firmware packages identified in the Build #112 runner log

The following packages were downloaded from Debian Trixie `non-free-firmware`, each at version `20250410-2`:

- `firmware-amd-graphics`
- `firmware-atheros`
- `firmware-brcm80211`
- `firmware-intel-graphics`
- `firmware-intel-sound`
- `firmware-iwlwifi`
- `firmware-mediatek`
- `firmware-misc-nonfree`
- `firmware-realtek`

The log also records `firmware-linux-free 20241210-2` from Debian `main`.

These firmware packages are not covered by one blanket unrestricted license. Debian's source package `firmware-nonfree 20250410-2` contains per-file licensing terms, including binary-redistribution conditions, required notices, chipset/use limits and restrictions on reverse engineering for some firmware. The package copyright files must remain available with the image, and the actual firmware files included in the image must be checked against those notices. Debian's package presence in `non-free-firmware` is not a substitute for preserving and complying with each applicable license.

Debian source copyright record: https://sources.debian.org/src/firmware-nonfree/20250410-2/debian/copyright

## 4. Current gaps

### 4.1 SPDX SBOM

The release contains `desktop-packages.txt` and source checksum metadata, but no SPDX SBOM. The package list alone does not capture all component identifiers, source-package relationships, declared/concluded licenses or file-level firmware notices.

**Required closure:** extract the exact Build #112 SquashFS root, generate an SPDX 2.3 SBOM from the installed dpkg database and filesystem, inspect Syft license findings, and retain the generated SBOM with the release.

### 4.2 Corresponding source code

The build script explicitly removes `WORK_DIR/sources`, the Linux source tree, BusyBox source tree and llama.cpp source tree before creating the final image. The release asset list contains `source-archives.sha256`, not the source archives themselves.

**Required closure:** create a source bundle for the exact build, including at minimum:
- Linux 6.18.68 source archive, detached signature, kernel configuration and build scripts.
- BusyBox 1.38.0 source archive, local patch, BusyBox configuration and build scripts.
- The exact GRUB 2.12-1ubuntu7.3 corresponding source package and relevant build inputs.
- A source-package index for GPL/LGPL Debian binaries in the installed rootfs, mapped to the matching Debian snapshot source versions.
- License texts, copyright notices and hashes for every source bundle item.

The public distribution must provide corresponding source in a manner consistent with each applicable license. See GPLv2 section 3 and GPLv3 section 6:
- https://www.gnu.org/licenses/old-licenses/gpl-2.0.html
- https://www.gnu.org/licenses/gpl-3.0.html

### 4.3 Model material

The build script includes the Meta license text and attribution NOTICE, and the product documentation states that the UI displays **Built with Llama**. The license text itself is downloaded from a moving `main` branch URL and its exact hash is not recorded in the release metadata.

**Required closure:** extract and preserve the exact license file from the Build #112 image, record its SHA-256, verify the in-image NOTICE and the UI attribution, and preserve the matching Acceptable Use Policy reference.

### 4.4 DevNode01 product terms

The image contains `EULA-DRAFT.md`, marked as a draft and still referring to alpha.1. It is not a final license for the DevNode01 proprietary integration. A public engineering preview needs clear evaluation terms that do not restrict third-party rights; commercial release needs separate legal review.

## 5. Release decision and next technical actions

**Build #112 remains blocked from public binary redistribution.** Do not copy the existing 1.82 GB ZIP to the public `DevNode01-OU` release until all mandatory source and notice requirements are supplied and the firmware/model license checks are documented.

1. Produce the exact-rootfs SPDX 2.3 SBOM and package/license report.
2. Assemble and verify the corresponding-source bundle and Debian source index.
3. Extract and hash the exact Meta license and verify Llama attribution in the image.
4. Review the DevNode01 evaluation terms and obtain legal review before commercial use.
5. Publish the compliance bundle and the image together on the public release only after the above checks pass.

**Important:** this report records the verified status and the remaining conditions. It does not certify legal clearance.
