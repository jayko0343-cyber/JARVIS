# J.A.R.V.I.S. Developer Guide — 2.2.0

## Toolchain baseline

- Electron 45.8.2 (current supported stable line at the time of this build).
- electron-builder 26.18.0.
- Vite 8.4.5 with `@vitejs/plugin-react` 6.3.1.
- Node.js 24.24.0 on CI; minimum local build version 22.12.0.

## Architecture

- Electron main process owns the desktop window, tray, permissions, random API bearer token, loopback port, backend process lifecycle, and backend log files.
- Preload exposes a narrow set of window controls, app version, and the API token/port to the isolated renderer.
- React/Vite renderer provides the dashboard, push-to-talk capture, audio visualization, assistant TTS playback, and camera preview.
- Three.js renders the interactive globe.
- FastAPI serves telemetry, deterministic system actions, Ollama chat, voice, vision, weather, and persistence.
- SQLite stores memories, notes, reminders, settings, activity, and recent chat messages.
- Faster-Whisper provides CPU/int8 local transcription. pyttsx3 uses installed Windows voices. MediaPipe Hands and OpenCV perform local frame-based hand landmarks and basic finger-count recognition.
- PyInstaller packages the backend as a one-folder runtime; Electron Builder creates the NSIS installer.

## Trust boundaries

1. Renderer Node integration is disabled; context isolation and sandbox are enabled.
2. Backend binds to `127.0.0.1` only.
3. Electron generates a per-run 256-bit bearer token; all routes except `/health` require it.
4. Microphone and camera permissions are granted only to the app's own file/dev origin and only after renderer user interaction.
5. Camera frames are processed in memory and not stored.
6. App launches use a fixed allowlist; there is no generic shell endpoint.
7. Website navigation is restricted to HTTP/HTTPS and external links open outside the app.
8. Model IDs are validated before requests are sent to Ollama.
9. Chat history and user data are stored locally and bounded to the latest 500 messages.

The API token is exposed to the renderer because it must authenticate local requests. Do not load untrusted remote pages inside the Electron window. Review CSP and permission handling before changing origins.

## Data model

SQLite tables: `memories`, `notes`, `reminders`, `settings`, `activity`, and `chat_messages`. Database path: `%LOCALAPPDATA%\JARVIS\database\jarvis.sqlite3` on Windows. WAL mode and foreign-key enforcement are enabled.

## Voice flow

1. User presses the microphone button.
2. Renderer obtains microphone access and records a short WebM/Opus clip using MediaRecorder.
3. On second press, recording stops and the clip is posted to `/voice/transcribe`.
4. Faster-Whisper loads the selected local model (default `base`) on first request and transcribes on CPU/int8.
5. Transcript is inserted into the input for user review; it is not sent automatically.
6. Assistant message Speak action calls `/voice/speak`; pyttsx3 renders WAV using an installed system voice.

No wake-word or always-on audio capture is implemented. Keep transcription model sizes configurable and communicate first-run download/storage requirements.

## Vision flow

1. User opens VISION and presses Start Camera.
2. Electron permission handler allows camera access for the local app origin.
3. Renderer captures JPEG frames at a throttled interval.
4. Frames are posted to `/vision/hand-gesture`; the backend decodes them with OpenCV and runs MediaPipe Hands.
5. Landmark coordinates, handedness, and a basic finger-count label are returned. The renderer draws the skeleton overlay.
6. Frames are not written to disk. Stop Camera closes all media tracks.

## Build pipeline

`Build-JARVIS.cmd` and `.github/workflows/build-windows.yml`:
- Resolve npm dependencies and run `npm ci`.
- Install Python 3.11 x64 dependencies.
- Run Python tests, Node tests, and Python compilation.
- Build the backend with `backend/jarvis_backend.spec`.
- Build Vite frontend.
- Package Electron x64 NSIS installer.
- Generate SHA256.
- Optional PowerShell smoke test installs, launches, checks `/health`, uninstalls, and checks data retention.

## Local test commands

```powershell
npm test
.venv\Scripts\python -m pytest backend\tests -q
.venv\Scripts\python -m compileall -q backend
```

## Release checklist

- Commit `package-lock.json` generated on the build host after review.
- Build on Windows 10/11 x64 with Python 3.11 and Node 24.24.0.
- Validate PyInstaller collection of CTranslate2, PyAV, tokenizers, MediaPipe, OpenCV, pyttsx3, and Windows COM dependencies.
- Run installer smoke test on clean Windows 10 and Windows 11 VMs.
- Verify app launch, backend health, local Ollama chat, voice transcription, speech playback, camera permission, hand detection, reminders, volume/media controls, and tray behavior.
- Test install paths containing spaces and non-ASCII characters, standard-user install, upgrade, uninstall, and retained data.
- Test with no microphone, no camera, no battery, Ollama stopped, no internet, and model download failure.
- Audit package/model licenses, installer size, antivirus false positives, signing, and update strategy.
- Do not claim the app is a finished public release until these checks pass.

## Engineering constraints

- Do not convert model output into shell commands.
- Keep all system operations behind typed validation and allowlists.
- Never silently enable camera/microphone.
- Do not store raw camera frames or audio recordings unless a future feature explicitly requires it and obtains consent.
- Treat network model downloads as untrusted inputs; validate URLs/checksums and handle interrupted downloads.
- Keep user data outside the install directory and preserve it on uninstall.