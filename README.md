# J.A.R.V.I.S. — ClickLytics (2.2.0)

J.A.R.V.I.S. is a local-first Windows desktop assistant built with Electron, React, Three.js, FastAPI, SQLite, Ollama, Faster-Whisper, pyttsx3, OpenCV and MediaPipe.

> **Build status:** source-level checks passed in the available development environment. The Windows installer has not yet been generated or validated. Use the Windows build script or GitHub Actions workflow; do not treat the installer as released until the Windows build and smoke test pass.

## Features
- Electron desktop shell with context isolation, tray controls, single-instance lock, backend supervision and loopback API.
- Authenticated local FastAPI backend and SQLite persistence.
- React dashboard with system telemetry, interactive 3D Earth, memories, notes, reminders, weather, activity, diagnostics and settings.
- Local Ollama chat with streamed responses and allowlisted tool calls behind explicit-intent checks.
- Push-to-talk speech recognition with Faster-Whisper; local text-to-speech via Windows voices and pyttsx3.
- Camera hand tracking with MediaPipe; camera access starts only after user permission.
- PyInstaller backend packaging, Electron Builder NSIS configuration, icons, bundled fonts and Windows Actions workflow.

## Known limitations
- No always-on wake word, continuous listening, conversational interruption or full-duplex voice.
- Hand tracking recognizes basic finger-count poses; it is not a general gesture language.
- Ollama must be installed separately. The selected model is downloaded after Ollama is running.
- Faster-Whisper downloads its selected model on first transcription.
- pyttsx3 uses voices installed in Windows; no voice selector is provided.
- Reminders notify only while JARVIS is running.
- No automatic updater, code signing, repair/rollback workflow or clean-machine acceptance test.
- No arbitrary shell execution; system actions are validated and allowlisted.

## Requirements
- Windows 10/11 x64
- Node.js 22.12+ and npm
- Python 3.11 x64
- Ollama (optional, for local AI chat)
- Internet for package/model downloads, weather and first-time Whisper model download

## Development
1. Install Node.js 22.12+ and Python 3.11 x64.
2. Run `npm install` in the project root.
3. Create a Python environment and install backend dependencies:
   ```powershell
   py -3.11 -m venv .venv
   .venv\Scripts\python -m pip install --upgrade pip
   .venv\Scripts\python -m pip install -r backend\requirements.txt
   .venv\Scripts\python -m pip install -r backend\requirements-test.txt
   ```
4. Activate the environment and run `npm run dev`.

## Build the Windows installer
Run `Build-JARVIS.cmd` on Windows x64, or use **Actions → Build JARVIS Windows x64** in GitHub. The expected output is `release\JARVIS-Setup.exe`. Run `scripts/Smoke-Test-Installer.ps1` on a disposable Windows machine to check install, startup, backend health and uninstall.

The workflow may generate a `package-lock.json` during the build when one is absent. Commit and review that lockfile for reproducible releases.

## Security and privacy
- Chat inference and transcription are local when the corresponding runtimes/models are installed.
- Camera and microphone are accessed only after the user starts the related feature.
- Camera frames are processed in memory and are not persisted by the API.
- Keep the backend bound to `127.0.0.1`; never expose its port publicly.
- Never turn model output into shell input. Keep system actions validated and allowlisted.

## Storage
User data is stored under `%LOCALAPPDATA%\JARVIS\`. Uninstall is configured to preserve user data.
