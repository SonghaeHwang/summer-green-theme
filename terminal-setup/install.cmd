@echo off
rem ============================================================
rem  Terminal + Claude Code custom setup (double-click to run)
rem   1) Install PowerShell 7 if missing (winget)
rem   2) Run setup.ps1 with PowerShell 7
rem ============================================================
chcp 65001 >nul
setlocal
set "PWSH=%ProgramFiles%\PowerShell\7\pwsh.exe"

if not exist "%PWSH%" (
  echo [1/2] Installing PowerShell 7 ...
  winget install Microsoft.PowerShell --source winget --accept-package-agreements --accept-source-agreements --disable-interactivity
)
if not exist "%PWSH%" (
  echo PowerShell 7 install failed. Install it from https://aka.ms/powershell and run this again.
  pause
  exit /b 1
)

echo [2/2] Applying settings ...
"%PWSH%" -NoProfile -ExecutionPolicy Bypass -File "%~dp0setup.ps1"
pause
