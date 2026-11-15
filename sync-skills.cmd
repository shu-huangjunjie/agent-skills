@echo off
setlocal
cd /d "%~dp0"
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0Sync-Skills.ps1" %*
set "syncExitCode=%ERRORLEVEL%"
echo.
if "%syncExitCode%"=="0" (echo Finished successfully.) else (echo Sync stopped. Read the error above.)
pause
exit /b %syncExitCode%
