# Installer status — Calamares integration

The former Athena installer concept is retired. DevNode01 OS no longer depends on Athena, Llama, Vosk or any offline AI service during boot or installation.

The current installable PC edition uses the Arch Linux Calamares Installer (ALCI) project as its ArchISO/Calamares integration reference. DevNode01 maintains its own Calamares settings, module configuration, branding, package manifest and clean target root filesystem.

The build creates a separate Arch installation root with pacstrap and embeds it as a SquashFS payload. Calamares uses the unpackfs module to install that root onto the partitions explicitly selected by the user. The live session itself is not copied to the installed system.

The installer must never select or erase a disk by default. The partition page starts with no preselected installation action. Physical installation remains gated on QEMU/OVMF testing and subsequent hardware validation.

See:
- ../scripts/build.sh
- ../calamares/settings.conf
- ../calamares/modules/
- ../packages/arch-live-packages.txt
