# DevNode01 Software Center — source build workflow

## Product behavior

The Software Center lets the PC Live user select a public GitHub repository, inspect its source tree, choose a detected build system, compile it in an isolated environment and stage the result as an application in the current Live session.

Supported build systems:
- CMake
- Meson
- Cargo with Cargo.lock, a vendor directory and Cargo vendor configuration
- Go with go.mod, go.sum and a vendor directory

The user must review the source repository and its license before building and explicitly confirm that review. The Software Center reports root-level license/notice filenames when found; filename detection is not a legal determination.

## Source and build flow

1. Accept only HTTPS GitHub repository URLs. Credentials, non-GitHub URLs and non-HTTPS schemes are rejected.
2. Clone the repository without running its scripts.
3. Optionally fetch a selected branch/tag/ref after validating its syntax.
4. Resolve and record the exact 40-character Git commit SHA.
5. Detect supported build manifests without executing project code.
6. Ask the user to select one detected build system.
7. Require explicit license-review consent.
8. Run fixed DevNode01 build commands inside bubblewrap.
9. The system view and source are read-only; only its build directory is writable; the network namespace is disabled.
10. Reject output containing symlinks, setuid/setgid files, excessive size or no executable ELF application.
11. Let the user select an executable and choose GUI or CLI launch.
12. Copy the build output to /run/devnode01/apps/<app-id> and create a per-user desktop launcher.
13. Graphical apps launch directly; CLI tools open in xterm. Both run as the unprivileged devnode user, never as root.
14. Installed apps appear in the Apps screen and Rofi launcher.

## Security boundary

- No arbitrary shell command or project-supplied install script is run by the host.
- No sudo, make install to /usr, package-manager command or root action is exposed to the UI.
- If bubblewrap is missing or cannot create the sandbox, the build fails closed. It must never fall back to unsandboxed execution.
- Git clone is the only networked source acquisition stage. Compilation runs without network access.
- Source and build output are size-limited; build time is bounded.
- The browser UI uses a per-boot token and same-origin checks for POST actions.
- The desktop server and all API listeners bind to loopback.
- The build sandbox is not a complete runtime sandbox. The resulting app runs as the normal devnode desktop user and may access that user's session resources. The user must inspect and trust source before launching it.

## Live-session lifetime

Source checkouts, build directories, compiled application files and launchers live in RAM-backed paths. They are deleted at reboot. This matches the non-installable PC Live product and prevents application builds from writing to the internal SSD.

An application can be used during the current Live session only. Exporting a compiled application to removable media is a separate feature and is not included in this initial implementation.

## Runtime requirements

The desktop image packages Python 3, Git, bubblewrap, GCC/G++/make, CMake, Meson, Ninja, pkg-config, Go and Rust/Cargo, plus common system libraries. The desktop image also provides Xorg, Openbox, Firefox ESR, xterm and Rofi.

Projects that require missing system libraries or non-vendored language dependencies cannot be built offline until those dependencies are included in the image. This is intentional: the first release does not run arbitrary dependency-install scripts.

## Verification gates

- Unit tests cover URL/ref validation, path confinement, build-system detection and output validation.
- CI runs Python syntax checks and the Software Center unit tests.
- A physical PC test must confirm bubblewrap user namespaces work with the shipped kernel, the browser opens the desktop shell, and both GUI and xterm CLI applications can launch from the Apps screen.
