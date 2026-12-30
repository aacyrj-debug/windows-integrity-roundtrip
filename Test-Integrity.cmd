@echo off
setlocal
call "%~dp0Run-Example.cmd"
if not "%errorlevel%"=="0" exit /b 10
call "%~dp0Run-Example.cmd" --negative
if not "%errorlevel%"=="3" exit /b 11
call "%~dp0Run-Example.cmd" --unknown
if not "%errorlevel%"=="2" exit /b 12
call "%~dp0Run-Example.cmd" --negative extra
if not "%errorlevel%"=="2" exit /b 13
echo Four expected exit codes validated.
exit /b 0
