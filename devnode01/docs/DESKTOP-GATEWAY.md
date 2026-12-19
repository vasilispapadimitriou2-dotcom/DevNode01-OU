# Desktop Gateway and UI Integration

## Overview

DevNode01 PC Live combines an original project interface with a local desktop gateway and a kiosk-style graphical session.

The graphical session uses Xorg and Openbox. Firefox ESR launches the DevNode01 shell in kiosk mode. The local Python gateway serves static UI assets, local desktop status, installed-application information and Software Center endpoints.

## Local service boundaries

- The desktop gateway binds to loopback at 127.0.0.1:8080.
- The Athena bridge binds to loopback at 127.0.0.1:3000.
- The local model server binds to loopback at 127.0.0.1:8081.
- The X server is configured without TCP listening.
- The browser, gateway and application build workflow run as the unprivileged desktop user.
- The browser UI does not expose arbitrary shell execution or browser-driven root administration.

## Desktop status and application handling

The System screen can show local CPU, RAM, Live-root storage, thermal, audio and Wi-Fi information. The gateway exposes these values to the local UI; the architecture states that this telemetry is not sent to Athena or a cloud endpoint in this release.

The application launcher discovers system desktop entries and provides access to applications staged in the current RAM-backed Live session. Software Center outputs are temporary and are cleared at reboot.

## Recovery and security notes

The keyboard Control Center is intended as a recovery path if the graphical session fails. The gateway is not a general remote-administration API. Software Center builds are isolated with bubblewrap and network access disabled during compilation, but this build sandbox is not a complete runtime sandbox.

See [ARCHITECTURE.md](ARCHITECTURE.md), [SOFTWARE-CENTER.md](SOFTWARE-CENTER.md) and [RELEASE-GATES.md](RELEASE-GATES.md) for implementation and validation details.