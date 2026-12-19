# DevNode01 Base System — Source-First Roadmap

DevNode01 is built from source inputs and its own operating-system integration. The project does not use a prebuilt distribution as its base and does not rebrand an existing ISO.

The immediate bootstrap builds the Linux kernel, musl-linked static BusyBox userspace and DevNode-owned tools into a bootable Legacy BIOS + UEFI ISO. This establishes boot, device discovery and build provenance.

The full persistent base will be assembled from pinned upstream source packages in a controlled build environment. DevNode01 will own the init/service lifecycle, system defaults, package metadata and signing policy, update/recovery process, desktop/server profile definitions, installer and product UX.

The platform is delivered as one shared base with Desktop and Server profiles. See PLATFORM-ROADMAP.md for phases and release gates.
