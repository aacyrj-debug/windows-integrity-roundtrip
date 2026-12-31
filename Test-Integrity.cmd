@echo off
setlocal EnableExtensions DisableDelayedExpansion
set "ERRORLEVEL="
rem Capture the caller's literal option text once. Never CALL or evaluate it.
set INTEGRITY_CMD_OPTIONS=%*
if defined INTEGRITY_CMD_OPTIONS exit /b 2
if not exist "%~dp0Test-Integrity.ps1" exit /b 2
where.exe pwsh.exe >nul 2>&1 || exit /b 2
pwsh.exe -NoProfile -NonInteractive -File "%~dp0Test-Integrity.ps1"
exit /b %errorlevel%
