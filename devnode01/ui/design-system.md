# DevNode01 UI/UX Design System

## Product experience

DevNode01 is one operating system with two profiles: Desktop and Server. Both share identity, settings, app catalog, updates and security concepts. Desktop prioritizes discoverability and multitasking. Server prioritizes operational clarity, remote access and low resource use.

The first ISO uses a keyboard-first text control center. The HTML/CSS prototype is the visual direction for the future graphical shell; it is not falsely presented as a running desktop session.

## Visual language

- Base surfaces: deep graphite/navy backgrounds, layered neutral panels.
- Accent: restrained turquoise for primary actions and focus.
- Status: green for healthy, amber for attention, red only for critical faults.
- Typography: system sans-serif; tabular figures for telemetry.
- Layout: persistent navigation rail, compact top status bar, content canvas, contextual assistant panel.
- Shape: rounded medium-radius surfaces, thin low-contrast borders, minimal shadows.
- Motion: short, low-amplitude transitions; respect reduced-motion preferences.

## Navigation

1. Overview — machine identity, system health, last boot and quick actions.
2. System — hardware, storage, network, power and users.
3. Applications — installed apps, profiles, updates and software center.
4. Athena — assistant conversation and permission requests.
5. Installer — compatibility checks, disk selection, reviewed install plan and explicit confirmation.
6. Server — services, remote access, security and logs; visible in Server profile.

## Interaction rules

- No destructive action is a one-click action.
- Installer separates inspect, choose target, review, typed confirmation and execution.
- A target disk must be identified by model, size and device path; never preselect a disk.
- Storage pages default to read-only.
- Athena explains proposed actions and requests a separate OS permission before a tool can run.
- API credentials are stored outside the ISO and source repository with restrictive file permissions.
- Network or cloud use is visibly indicated.
- Core navigation and installer review states are keyboard-accessible.

## Responsive behavior

- Large screens: left navigation rail, three-column overview and right-hand Athena/context panel.
- Small screens: collapsible navigation, single-column cards and bottom action rail.
- Server profile: compact density, strong status hierarchy, keyboard operation and remote-console compatibility.

Open desktop-shell.html in a browser to inspect the interactive prototype. It contains illustrative values, not live system telemetry.
