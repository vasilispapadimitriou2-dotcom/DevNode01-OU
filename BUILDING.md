# Building DevNode01 OS

This guide describes the alpha.5 source build path. Build #112 is a UEFI x86_64 removable-media engineering preview.

## Host requirements

The documented build environment is Ubuntu 24.04 x86_64 with an Internet connection for retrieving pinned source archives, package snapshots and model assets. The build requires a working C/C++ toolchain, kernel build dependencies, GRUB EFI tools, filesystem/image utilities, QEMU/OVMF, Go, Python 3, Git, CMake, debootstrap and SquashFS tools.

Install the dependencies listed in [devnode01/README.md](devnode01/README.md). Package names may change across Ubuntu releases; use the documented host version when reproducing alpha.5.

## Build

From the repository root:

```sh
cd devnode01
JOBS=2 ./scripts/build-raw-image.sh
```

The build script verifies pinned source inputs and checksums, configures and builds the kernel and supporting userspace, assembles the desktop root from the documented Debian Trixie snapshot, creates the Live image and writes build metadata under `devnode01/dist/`.

## Validation

Run the repository's available tests and image smoke test:

```sh
bash -n scripts/build-raw-image.sh
bash -n scripts/smoke-test-raw-image.sh
python3 scripts/test-gpt-validator.py
```

After a successful build, run:

```sh
./scripts/smoke-test-raw-image.sh
```

The recorded Build #112 validation passed in QEMU/OVMF. That is not equivalent to physical hardware certification.

## Important limits

- Build #112 targets x86_64 UEFI removable media.
- It is not a disk installer and must not be written to a host internal disk.
- Physical HP t630 and wider reference-PC testing remain outstanding.
- The model binary and generated image are not stored in this source repository.
- Reproducibility requires the exact pinned source inputs, package snapshot, toolchain and model asset checksum recorded by the build metadata.
- Before redistributing a built image, complete the SPDX SBOM, package and firmware licence audit, model licence review, attribution checks and corresponding-source obligations.

Review [PUBLIC-NOTICE.md](PUBLIC-NOTICE.md) and [devnode01/THIRD_PARTY_NOTICES.md](devnode01/THIRD_PARTY_NOTICES.md) before using or redistributing outputs.