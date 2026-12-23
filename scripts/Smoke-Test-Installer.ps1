param(
  [Parameter(Mandatory=$true)][string]$InstallerPath,
  [int]$StartupTimeoutSeconds = 75
)
$ErrorActionPreference = 'Stop'
$installer = (Resolve-Path $InstallerPath).Path
$installDir = Join-Path $env:TEMP ("JARVIS-Smoke-" + [guid]::NewGuid().ToString('N'))
$dataDir = Join-Path $env:LOCALAPPDATA 'JARVIS'
$portFile = Join-Path $dataDir 'logs\backend-port.txt'
$installerLog = Join-Path $env:TEMP 'jarvis-smoke-install.log'
Write-Host "Installing into $installDir"
$proc = Start-Process -FilePath $installer -ArgumentList @('/S',("/D=" + $installDir)) -Wait -PassThru
if ($proc.ExitCode -ne 0) { throw "Installer exited with code $($proc.ExitCode)" }
$appExe = Join-Path $installDir 'JARVIS.exe'
if (!(Test-Path $appExe)) { throw "Installed application missing: $appExe" }
$app = Start-Process -FilePath $appExe -PassThru
try {
  $deadline = (Get-Date).AddSeconds($StartupTimeoutSeconds)
  $healthy = $false
  while ((Get-Date) -lt $deadline) {
    if ($app.HasExited) { throw "JARVIS exited during startup with code $($app.ExitCode)" }
    if (Test-Path $portFile) {
      $portText = (Get-Content $portFile -Raw).Trim()
      $port = 0
      if ([int]::TryParse($portText,[ref]$port) -and $port -gt 0 -and $port -lt 65536) {
        try {
          $response = Invoke-RestMethod -Uri "http://127.0.0.1:$port/health" -TimeoutSec 2
          if ($response.ok -eq $true) { $healthy = $true; break }
        } catch {}
      }
    }
    Start-Sleep -Seconds 2
  }
  if (!$healthy) { throw "Local backend did not pass /health within $StartupTimeoutSeconds seconds." }
  Write-Host "PASS: Electron app launched and local backend health endpoint responded."
}
finally {
  if (!$app.HasExited) { Stop-Process -Id $app.Id -Force -ErrorAction SilentlyContinue }
  Get-Process 'jarvis-backend' -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
  Start-Sleep -Seconds 2
  $uninstaller = Join-Path $installDir 'Uninstall JARVIS.exe'
  if (Test-Path $uninstaller) { Start-Process -FilePath $uninstaller -ArgumentList '/S' -Wait }
}
if (Test-Path $dataDir) { Write-Host 'PASS: user data directory remains after uninstall.' }
else { Write-Warning 'User data directory was not created during this smoke test.' }
Remove-Item $installDir -Recurse -Force -ErrorAction SilentlyContinue
Write-Host 'Smoke test finished.'