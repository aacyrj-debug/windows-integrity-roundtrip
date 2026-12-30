@echo off
setlocal
where pwsh.exe >nul 2>&1 || exit /b 2
if not "%~2"=="" exit /b 2
if "%~1"=="" goto normal
if /I not "%~1"=="--negative" exit /b 2
pwsh.exe -NoProfile -NonInteractive -File "%~dp0Invoke-IntegrityRoundTrip.ps1" -SimulateCorruption
exit /b %errorlevel%
:normal
pwsh.exe -NoProfile -NonInteractive -File "%~dp0Invoke-IntegrityRoundTrip.ps1"
exit /b %errorlevel%
