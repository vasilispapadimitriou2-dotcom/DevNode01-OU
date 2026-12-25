# DevNode01 OS — Arch Live Track

This branch is the Arch Linux-native PC Live direction. It is intentionally separate from
`devnode01/cloud-workspaces-client`, which remains the Kasm-oriented thin-client track.

## Base and boot

- Arch Linux x86_64 packages and kernel, built from the official ArchISO `releng` profile.
- systemd service lifecycle and pacman package ecosystem.
- UEFI systemd-boot only in this profile.
- Non-installable Live image with the ArchISO volatile overlay; no internal-disk installer or
  automatic write path.
- The build outputs a hybrid ISO and a byte-identical `.img` filename for USB-writing workflows.
- The build script does not write to USB devices. The user writes the image manually after
  checking the target device.

## Included product components

- **Athena AI:** the existing Go bridge plus the local Llama 3.2 1B Instruct GGUF Q4_K_M model
  and Arch's `llama-cpp` package. Inference is local and text-only in this milestone. The
  services bind to loopback; no cloud API key or remote inference is required.
- **DevNode01 UI/UX:** the project's own WebGL/HTML/CSS/JavaScript shell, including its
  navy/cyan design system, navigation rail, Athena view, system telemetry, Apps view and
  responsive layout. Firefox runs in kiosk mode to present this shell as the Live desktop.
- **Software Store:** the existing local Python source-build interface. It inspects public
  GitHub repositories, pins the selected commit, supports CMake/Meson/Cargo-with-vendor/
  Go-with-vendor workflows, requires explicit license review, and compiles inside bubblewrap
  with network isolation. Apps are staged in the volatile Live session only.
- **Desktop:** Xorg, Openbox, Tint2, PipeWire and NetworkManager.

## Boundaries and limitations

- Athena is not yet a voice assistant: microphone capture, wake word, speech recognition and
  speech synthesis are outside this build.
- Greek answers from the bundled small Llama model are experimental.
- The Software Store is a controlled source-build workflow, not a general pacman/AUR GUI.
  It does not execute arbitrary project install scripts as root.
- The UI is currently the existing project WebGL shell hosted locally in Firefox kiosk. The
  uploaded desktop/mobile references are the target visual direction; further UI refinements
  can be made without replacing the underlying Athena and Software Store services.
- Mobile responsiveness is included in the shell CSS; this image is still an x86_64 PC Live OS,
  not an Android/mobile OS image.

## Build and verification

On an up-to-date Arch Linux x86_64 host:

```bash
git clone --branch devnode01/arch-live --single-branch \
  https://github.com/vasilispapadimitriou2-dotcom/DevNode01-OU.git
cd DevNode01-OU/devnode01
bash scripts/build-arch-live.sh
```

The script asks before installing missing host build dependencies, runs Athena Go tests,
verifies the model SHA-256, assembles the ArchISO profile, and builds the ISO. It then boots
the generated USB image in QEMU with OVMF and requires serial markers for the graphical
desktop, Athena model readiness and Software Store readiness, plus a verified non-black PNG
screenshot. It does not claim success or create a release if those gates fail.

QEMU validation is not physical hardware validation. HP t630 GPU/DisplayPort, Wi-Fi, audio,
model performance and USB behavior must still be checked on the actual device.
