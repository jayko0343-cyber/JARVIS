@echo off
setlocal EnableExtensions
cd /d "%~dp0"
echo ============================================
echo   J.A.R.V.I.S. 2.2 - ClickLytics Windows Build
echo ============================================
where node >nul 2>nul || (echo ERROR: Node.js 22.12+ is required on the build machine.& exit /b 1)
where npm >nul 2>nul || (echo ERROR: npm was not found.& exit /b 1)
where py >nul 2>nul || (echo ERROR: Python 3.11 x64 is required on the build machine.& exit /b 1)
node -e "const [a,b]=process.versions.node.split('.').map(Number);if(a<22||(a===22&&b<12))process.exit(1)" || (echo ERROR: Node 22.12 or newer is required.& exit /b 1)
echo [1/8] Resolving and locking frontend dependencies...
if not exist package-lock.json call npm install --package-lock-only --ignore-scripts --no-audit --no-fund
if errorlevel 1 exit /b 1
call npm ci --no-audit --no-fund
if errorlevel 1 exit /b 1
echo [2/8] Creating isolated Python build environment...
if not exist .venv py -3.11 -m venv .venv || exit /b 1
call .venv\Scripts\python -m pip install --upgrade pip || exit /b 1
call .venv\Scripts\python -m pip install -r backend\requirements.txt || exit /b 1
call .venv\Scripts\python -m pip install -r backend\requirements-test.txt || exit /b 1
call .venv\Scripts\python -m pytest backend\tests -q || exit /b 1
echo [3/8] Running frontend metadata tests...
call npm test || exit /b 1
echo [4/8] Building standalone Python backend...
if exist backend\dist rmdir /s /q backend\dist
if exist backend\build rmdir /s /q backend\build
pushd backend
call ..\.venv\Scripts\pyinstaller.exe --noconfirm jarvis_backend.spec || (popd & exit /b 1)
popd
echo [5/8] Building production frontend...
call npm run build || exit /b 1
echo [6/8] Packaging Windows x64 NSIS installer...
call npx electron-builder --win nsis --x64 || exit /b 1
echo [7/8] Generating SHA256 manifest...
if exist release\JARVIS-Setup.exe (
  certutil -hashfile release\JARVIS-Setup.exe SHA256 > release\JARVIS-Setup.sha256.txt
  echo SUCCESS: release\JARVIS-Setup.exe
) else (
  echo ERROR: Expected installer was not produced.
  exit /b 1
)
echo [8/8] Build completed. Run scripts\Smoke-Test-Installer.ps1 on a clean Windows VM.
echo IMPORTANT: The installer is not production-approved until clean-machine tests pass.
exit /b 0