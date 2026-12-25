# Athena — Local AI and 3D Shell UX

Athena in the Arch Live alpha is a local, offline assistant with text chat and English push-to-talk input. It uses Llama 3.2 1B Instruct in GGUF Q4_K_M quantization through llama.cpp. English speech is transcribed locally by Vosk using the small US-English model; audio is not sent to a cloud service. No OpenAI API key or Internet connection is required for voice transcription or model inference. Greek conversations may work, but quality is experimental because Greek is not among the model's officially listed supported languages.

## Inference architecture

- Model: Llama-3.2-1B-Instruct-Q4_K_M.gguf
- Runtime: llama.cpp 1.1.1, pinned source commit.
- Model server: 127.0.0.1:8081.
- Athena bridge: Go HTTP service at 127.0.0.1:3000.
- Desktop gateway: Python HTTP server at 127.0.0.1:8080.
- Browser UI calls the Python gateway; the gateway proxies local Athena routes to the Go bridge.
- No remote endpoints are called for Athena inference.
- Model weights are bundled into the SquashFS root.
- English speech is captured by the browser microphone, recorded as a short audio clip, decoded locally with FFmpeg and transcribed by Vosk at 16 kHz mono.
- Vosk model: vosk-model-small-en-us-0.15 (approximately 40 MB archive); model files are bundled under /usr/share/devnode01/voice/.
- Voice transcription endpoint: POST /api/voice/transcribe on the loopback-only desktop gateway; requests require the local session token and same-origin checks.
- Audio clips are limited to 20 seconds and 8 MiB. The server serializes voice inference to limit RAM use. Raw audio is not retained after the request.

## Data minimization

The system snapshot is off by default. When explicitly selected for one prompt, it is processed by the local model on the same PC. The snapshot contains only kernel, architecture, CPU label, memory totals, network interface names/states and block-device name/model/size/removable flag. It excludes hostname, IP addresses, MAC addresses, serial numbers and credentials.

Conversation messages are held only in the browser page memory. The bridge does not store prompt history. The user should treat the Live session as volatile and avoid entering sensitive personal information in a small local model unless needed.

## UI/UX

The custom WebGL shell has five product sections: Overview with the 3D Athena core; Athena local chat and per-prompt context consent; System with read-only hardware and local performance telemetry; Apps with installed RAM-session apps and launch controls; and Software Center for GitHub source builds.

The desktop gateway serves the UI locally. Xorg and Openbox provide the PC graphical session; Firefox ESR launches in kiosk mode as the unprivileged devnode user. If graphics fails, the keyboard Control Center is the recovery path.

The UI provides a push-to-talk microphone control. The browser asks for microphone permission; recordings stop when the user presses Stop or after 20 seconds. The initial English voice commands are deliberately limited to safe desktop navigation (Overview, Athena, System Center, Applications and Software Center), system refresh, and opening the configured Cloud Workspaces URL. Other recognized speech is submitted as a normal prompt to the local Athena model. Voice input does not run shell commands or perform privileged system changes.

Speech output (text-to-speech), wake-word activation, Greek speech recognition and broader OS automation are not included in this milestone.

## Safety boundary

Athena voice input is a transcription and chat interface plus a small allow-list of desktop navigation intents. Athena cannot run local commands, read arbitrary files, edit files, change services, configure networking or modify storage. Future OS tools must be least-privileged and brokered separately, with explicit confirmation for every action that changes system state.
