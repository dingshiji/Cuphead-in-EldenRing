@echo off
setlocal
set "PS7=%ProgramFiles%\PowerShell\7\pwsh.exe"
if not exist "%PS7%" (
 echo Install PowerShell 7.4 or later from Microsoft first.
 pause
 exit /b 1
)
"%PS7%" -NoProfile -ExecutionPolicy Bypass -File "%~dp0Start.ps1" -CheckOnly
set "result=%errorlevel%"
pause
exit /b %result%
