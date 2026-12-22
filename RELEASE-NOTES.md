# DevNode01 OS Cloud Workspaces Client — 0.1.0-alpha.9

Engineering preview for x86_64 UEFI removable USB.

- Dedicated Kasm Workspaces thin client using Debian Trixie LXDE, Xorg, NetworkManager and Firefox ESR.
- No local AI model, Athena daemon, workspace server or provider API credentials.
- Intel i915/Xe DRM modules, Mesa OpenGL/Vulkan ANV, Intel Media Driver and legacy i965 VA-API, plus selected Intel/AMD firmware from Debian non-free-firmware.
- Intel Wi-Fi firmware is copied to the early initramfs using Debian's actual root-level `iwlwifi-*.ucode` layout.
- Raw GPT/FAT32 UEFI IMG, read-only SquashFS and RAM OverlayFS. No installer or persistent internal-disk write path.

Release status: engineering preview only. A successful CI/QEMU run is not physical hardware certification and does not prove DNS/TLS, Kasm sign-in, workspace launch or Athena deployment. Do not promote until HP t630 and reference-PC USB acceptance has passed.
