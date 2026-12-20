# DevNode01 Mobile — Upstream Research

Research snapshot: 20 December 2026.

This file distinguishes upstream project facts from DevNode01 engineering decisions. Re-check upstream releases, device support and source locations before pinning any dependency.

## Nura (formerly postmarketOS)

**Potential use:** reference platform and upstream contribution path for modern Linux phones.

The current Nura installation page describes device-specific release images, with stable and edge channels and separate community/testing categories. It lists mobile interfaces including GNOME, Phosh, Plasma Mobile and Sxmo. It also warns users to read the project's state page before installation and says usability and stability vary by device.

**Nokia N9 assessment:** The current installer list includes Nokia N900, but does not list Nokia N9. These are different devices with different SoCs and boot chains. Nura's 2018 update documents historical mainline-kernel work for the N9, and historical postmarketOS packaging included a dedicated N9 kernel package, but these historical references do not establish current release support.

Decision: use Nura for modern device selection, porting methodology, mobile UI evaluation and upstream collaboration. Do not base an N9 installation on an N900 image or assume an N9 image is maintained.

References:
- https://nura.eco/install/
- https://nura.eco/state/
- https://nura.eco/blog/2018/06/09/one-year/
- https://gitlab.com/postmarketOS/pmaports/-/blob/master/device/testing/linux-nokia-n9/APKBUILD

## Maemo Leste

**Potential use:** historical N9 community porting knowledge and a second mobile Linux architecture to study.

The Maemo Leste project describes itself as a Devuan-based mobile Linux distribution with device-specific kernels and an ARMHF package repository. Its current project overview is more cautious about the maturity of device support than a production phone OS. Its Nokia N9 device page records the hardware and describes an installation path based on the community boot tooling, but the page labels the device status TODO and installation WORK IN PROGRESS.

Decision: study the N9 device page, package set, boot flow and historical images as engineering references. Do not assume a documented historical procedure is safe or current. Verify every image, checksum, partition assumption and recovery procedure before testing.

References:
- https://maemo-leste.github.io/
- https://leste.maemo.org/Nokia_N9
- https://leste.maemo.org/Main_Page

## Mainline Linux

The Linux source tree contains a Nokia N9 device-tree file (omap3-n9.dts) and shared OMAP3 N9/N950 definitions. This is a useful starting point for modern kernel bring-up, but a device-tree entry alone does not mean every phone peripheral works.

Decision: use mainline Linux as the long-term kernel target. First compare its current drivers, device-tree bindings and firmware requirements with any historical N9 patches. Avoid rebasing old patches before the exact missing hardware functions have been identified.

Reference:
- https://linux.googlesource.com/linux/kernel/git/davem/net/+/refs/heads/master/arch/arm/boot/dts/omap3-n9.dts

## Nokia N9 community archive

The N9 Archive collects device-specific firmware, developer documentation, service material and recovery guides. It is a useful preservation reference, but archived binaries are not automatically trusted or appropriate for redistribution.

Decision: use the archive for recovery research and original platform documentation. Do not mirror firmware or third-party packages into this repository without checking provenance, checksums and redistribution terms.

Reference:
- https://n9.mpw.sh/

## Base-system decision is still open

Before selecting Alpine/Nura, Devuan/Debian ARMHF, or a smaller custom root filesystem, compare:
- ARMHF package availability and repository longevity.
- Init/service manager and phone-specific service integration.
- Kernel packaging and device-tree integration.
- Memory and storage footprint on 1 GB RAM / 16 GB eMMC.
- Mobile UI dependency footprint.
- Ability to build reproducibly on x86_64.
- Licensing and redistribution conditions for firmware and model assets.

Do not turn this research note into a promise of compatibility. A port is only supported after repeatable boots and device-specific test results exist.
