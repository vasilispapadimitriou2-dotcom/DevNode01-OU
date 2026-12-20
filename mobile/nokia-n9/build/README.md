# M1 — Host-side ARMHF build environment

This stage prepares a reproducible **host-side** toolchain and produces initial build artefacts. It does not install anything on the Nokia N9.

## Supported host

- Debian 12/13 or Ubuntu 22.04/24.04, x86_64.
- 20 GB free disk space recommended for source, toolchain and rootfs.
- 4 CPU threads and 8 GB RAM recommended.
- Network access to Debian mirrors and kernel.org.

Other hosts (including Fedora) can use a Debian/Ubuntu VM or container. The N9's ARMHF user space is separate from the host architecture.

## M1 deliverables

1. ARM Linux cross-compiler and host build dependencies.
2. Mainline OMAP2+ kernel build attempt, including the N9 device tree if it exists in the selected kernel revision.
3. Minimal Debian ARMHF root filesystem for inspection and later integration.
4. SHA256 checksums and a build manifest.

**Important:** a kernel compile is not proof that the N9 boots. The generated kernel and root filesystem are development artefacts only. They are not an installer, recovery image or flashable phone image.

## GitHub-hosted build (recommended)

The repository includes [the Nokia N9 M1 GitHub Actions workflow](../../../../.github/workflows/nokia-n9-m1.yml). It runs on GitHub's `ubuntu-24.04` hosted runner when M1 build files change on `main`, for pull requests, or when manually started from the Actions tab.

The workflow builds the ARM OMAP kernel and DTB candidates, constructs a minimal Debian ARMHF root filesystem, checksums the output and uploads a 14-day artifact named `devnode01-mobile-nokia-n9-m1-<run>`. The artefact is for inspection and further development; it is not a phone installer or a flashable image.

To start a build manually:
1. Open the repository's [Actions page](https://github.com/vasilispapadimitriou2-dotcom/DevNode01-OU/actions/workflows/nokia-n9-m1.yml).
2. Select **DevNode01 Mobile — Nokia N9 M1 ARMHF Build**.
3. Choose **Run workflow** and leave kernel ref at `v6.12` for the initial baseline.
4. Open the completed run and download its M1 artifact.

## Quick start

From the repository root on a Debian/Ubuntu x86_64 host:

```bash
cd mobile/nokia-n9/build
sudo bash ./scripts/setup-host-debian.sh
bash ./scripts/build-kernel.sh
sudo bash ./scripts/build-rootfs-debian.sh
```

The host setup script installs packages using apt. Review it before running. The rootfs script uses debootstrap and qemu-user-static and writes only to the build output directory on the host.

To select a different kernel tag:

```bash
KERNEL_REF=v6.12 ./scripts/build-kernel.sh
```

For reproducible release builds, record the resolved kernel commit in `output/manifest.txt` and pin that commit before distributing artefacts. The initial default is the upstream `v6.12` tag as a conservative baseline, not a claim that it has complete N9 support.

## Output layout

- `output/kernel/`: zImage, discovered N9 DTB (if present), kernel config and build metadata.
- `output/rootfs/`: minimal ARMHF Debian root filesystem.
- `output/checksums.sha256`: checksums of generated files.
- `output/manifest.txt`: host, toolchain, kernel ref and artefact status.

## Validation gates

- Confirm the kernel source contains the N9 DTS before claiming a device-tree build.
- Confirm `file` reports ARM 32-bit EABI artefacts where expected.
- Confirm rootfs reports `armhf` and can execute a basic command under QEMU user emulation.
- Do not flash, repartition or write to the phone in M1.
- Before any physical-device test, complete the backup and recovery gates in the Nokia N9 port README.

## Known limitations

- The generic OMAP2+ defconfig is a starting point, not a validated N9 config.
- Peripheral support, modem, audio, camera, suspend and SGX530 acceleration are not established by this build.
- The rootfs does not yet include a phone stack or graphical shell.
- Kernel firmware requirements and licensing must be audited before redistribution.
