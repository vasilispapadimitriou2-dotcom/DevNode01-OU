# DevNode01 OS - Cloud Workspaces Client — Kasm Architecture and Athena Integration Boundary

## Purpose

This document defines DevNode01 OS - Cloud Workspaces Client as a clean PC Live client with two configured hosted HTTPS entry points:

- DevNode01 portal: https://devnode01.papadimitriou.pro
- Cloud Workspaces: https://workspaces.devnode01.eu

The PC image is not the Kasm server. It does not host Docker/Podman, the Kasm API, workspace images, Athena inference or user accounts.

## What runs locally

- Custom Linux kernel and static BusyBox initramfs.
- Read-only SquashFS root with a RAM-backed OverlayFS upper layer.
- udev, D-Bus and NetworkManager.
- Xorg, the standard Debian LXDE session (Openbox-LXDE window manager, LXPanel and PCManFM) and Firefox ESR.
- A small local HTML/CSS/JavaScript landing page.
- Read-only diagnostics and an emergency shell.

No local LLM, model weights, llama.cpp, Athena Go service, Python app API, Software Center or provider API key is included. The browser profile is volatile and local writable state is discarded at reboot.

## User flow

1. The PC boots the USB Live image.
2. NetworkManager configures Ethernet or Wi-Fi. The local gateway is available even when the network is down.
3. LXDE starts its standard panel and desktop, with two visible desktop shortcuts and a local portal selector.
4. Firefox ESR remains manual; the user chooses the DevNode01 portal or the direct Cloud Workspaces entry point.
5. The browser connects to the selected HTTPS destination and the user authenticates there.
6. The hosted service authorizes the user and starts the assigned remote Workspace.
7. Athena is accessed inside that remote Workspace, if the Athena workspace has been deployed and assigned to that user.

The local gateway reports only browser/network-interface status; navigator.onLine does not prove DNS, TLS or portal availability.

## Related GitHub repositories discovered

### Kasm workspace monorepo

Private repository: vasilispapadimitriou2-dotcom/Genesis-AI-Studio

Its README describes a private monorepo for Genesis AI Studio components, Kasm workspaces and supporting tools. The workspaces directory currently contains a custom AnyDesk workspace image based on the Kasm Ubuntu Jammy AI/Dev base. No Athena-specific workspace image was present in the tree inspected for this client milestone.

### Separate Genesis AI Studio application

A similarly named private repository contains a Next.js application and Genkit flows for code generation, refactoring, error explanation, CMS page generation, SEO analysis and publishing. The inspected Genkit configuration selects googleai/gemini-2.5-flash. This is not sufficient evidence that the Athena application or its backend is already packaged as a Kasm Workspace.

These two projects should not be conflated. The Athena application source, deployment entrypoint, persistence requirements and backend/provider choice must be identified before creating a production workspace image.

## Athena Workspace implementation checklist

- Define a distinct workspaces/athena directory in the Kasm monorepo.
- Determine whether Athena is a web app served in the Workspace, a remote API app, or both.
- Reuse a supported Kasm base image and pin its exact version.
- Add only Athena's required runtime and dependencies.
- Keep API keys, model/provider credentials and service tokens in server-side secrets; never bake them into the image or client OS.
- Use Kasm user identity and workspace permissions for access control.
- Define persistent home/profile data, workspace expiry, resource limits and session timeout.
- Add build, vulnerability scanning, software bill of materials, license audit and functional smoke tests.
- Publish to the private registry first and register the image in Kasm Admin.
- Validate an actual Kasm login and Athena session before claiming the feature is delivered.

## Network and TLS boundary

The client opens HTTPS only to one of the two configured hostnames: `devnode01.papadimitriou.pro` or `workspaces.devnode01.eu`. It does not bypass certificate validation or embed a private CA or certificate exception. If the domain is not reachable, the user should check DNS, routing, firewall and TLS from the actual deployment environment.

The domain is an intended portal target in the image. Repository changes and QEMU boot tests cannot confirm that its DNS record, reverse proxy, TLS certificate or Kasm service is online.

## Acceptance criteria

- Boot and network configuration work without requiring a network connection during the local startup sequence.
- The X11 authorization cookie is available to the unprivileged desktop user and the display can be queried successfully.
- A physical monitor output is connected and has an active XRandR mode before the desktop-ready marker is emitted.
- The standard LXDE session, panel and PCManFM desktop start as the unprivileged user.
- Firefox ESR creates a visible X11 window on the local gateway as an unprivileged user.
- Portal link uses HTTPS and is exact.
- The browser profile is temporary.
- No local AI model, API credential or Athena server process is present.
- The Kasm login and assigned Workspace work on the deployed portal.
- Athena loads and operates inside the remote Workspace, not on the client.
- Logout/reboot leaves no reusable credentials on the PC.
