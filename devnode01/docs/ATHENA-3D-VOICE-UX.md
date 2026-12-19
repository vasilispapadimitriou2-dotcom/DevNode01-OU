# Athena — Local AI and 3D Shell UX

Athena in PC Live alpha.5 is a local, offline, text-only assistant. It uses Llama 3.2 1B Instruct in GGUF Q4_K_M quantization through llama.cpp. No OpenAI API key, cloud inference service or Internet connection is required to send prompts to the bundled model. Greek conversations may work, but quality is experimental because Greek is not among the model's officially listed supported languages.

## Inference architecture

- Model: Llama-3.2-1B-Instruct-Q4_K_M.gguf
- Runtime: llama.cpp 1.1.1, pinned source commit.
- Model server: 127.0.0.1:8081.
- Athena bridge: Go HTTP service at 127.0.0.1:3000.
- Desktop gateway: Python HTTP server at 127.0.0.1:8080.
- Browser UI calls the Python gateway; the gateway proxies local Athena routes to the Go bridge.
- No remote endpoints are called for Athena inference.
- Model weights are bundled into the SquashFS root.

## Data minimization

The system snapshot is off by default. When explicitly selected for one prompt, it is processed by the local model on the same PC. The snapshot contains only kernel, architecture, CPU label, memory totals, network interface names/states and block-device name/model/size/removable flag. It excludes hostname, IP addresses, MAC addresses, serial numbers and credentials.

Conversation messages are held only in the browser page memory. The bridge does not store prompt history. The user should treat the Live session as volatile and avoid entering sensitive personal information in a small local model unless needed.

## UI/UX

The custom WebGL shell has five product sections: Overview with the 3D Athena core; Athena local chat and per-prompt context consent; System with read-only hardware and local performance telemetry; Apps with installed RAM-session apps and launch controls; and Software Center for GitHub source builds.

The desktop gateway serves the UI locally. Xorg and Openbox provide the PC graphical session; Firefox ESR launches in kiosk mode as the unprivileged devnode user. If graphics fails, the keyboard Control Center is the recovery path.

The UI does not make a claim that Athena can control the operating system. There are no microphone permissions, wake-word services or voice sessions in alpha.5.

## Later offline voice milestone

Offline voice requires separate speech-recognition and speech-synthesis models, an audio routing stack, mic/speaker device support, clear mic activation/mute indicators and measured CPU/RAM limits. None of those parts are included in this text-only Athena alpha.

## Safety boundary

Athena cannot run local commands, read arbitrary files, edit files, change services, configure networking or modify storage. Future OS tools must be typed, least-privileged and brokered separately, with explicit confirmation for every action that changes system state.
