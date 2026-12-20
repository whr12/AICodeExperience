@echo off
setlocal
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -ExecutionPolicy RemoteSigned -File "%~dp0Scripts\Install.ps1"
set "rc=%errorlevel%"
if /i not "%~1"=="/quiet" pause
exit /b %rc%
