# Building DevNode01 OS Cloud Workspaces Client

## Host and dependencies

The documented builder is Ubuntu 24.04 x86_64. The GitHub Actions workflow installs the complete build toolchain and is the reference CI path.

For a local build, install the dependencies listed in [cloud-workspaces-client/README.md](cloud-workspaces-client/README.md), then run:

```sh
cd cloud-workspaces-client
JOBS=2 ./scripts/build-raw-image.sh
./scripts/smoke-test-raw-image.sh ./dist/devnode01-usb-x86_64-0.1.0-alpha.9.img
```

The build verifies the pinned Linux kernel signature and BusyBox checksum, builds the kernel and generic hardware modules, creates the Debian Trixie LXDE root, generates SPDX/copyright/source materials and writes a raw GPT/FAT32 UEFI USB image with SHA-256 checksums.

## CI release gates

The workflow `.github/workflows/cloud-workspaces-client.yml` is scoped to the `devnode01/cloud-workspaces-client` branch. It must pass:

1. Shell/JavaScript/Python syntax and GPT/client-boundary tests.
2. Kernel/source verification and raw IMG construction.
3. GPT, EFI, FAT32 and embedded boot-file checks.
4. QEMU/OVMF UEFI USB boot with an actual Firefox X11 window.
5. Validated non-black PNG screenshot and SHA-256.
6. SPDX SBOMs, Debian package/source indexes, firmware package inventory and copyright/license archives.

The Draft Release step is gated on all image, GUI and compliance assets being present. QEMU does not replace physical PC/GPU or live Kasm acceptance.

## Safety

The product is a non-installable Live USB client. Writing the raw image overwrites the selected USB drive. Verify the device by model and capacity; never select the host's internal system disk. No support for Legacy BIOS, ARM64 or 32-bit UEFI is claimed.
