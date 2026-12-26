@echo off
rem Buba OS check: double-click this file. It starts buba-check.ps1, which lies in the same folder,
rem as administrator. "ExecutionPolicy Bypass" counts for that one process only, no setting changes.
setlocal DisableDelayedExpansion
set "BUBA_PS=%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe"
set "BUBA_FILE=%~dp0buba-check.ps1"
if not exist "%BUBA_FILE%" goto missing

echo Windows now asks for permission. Click Yes.
"%BUBA_PS%" -NoProfile -Command "$q = [char]34; try { Start-Process $env:BUBA_PS -Verb RunAs -ErrorAction Stop -ArgumentList ('-NoProfile -NoExit -ExecutionPolicy Bypass -File ' + $q + $env:BUBA_FILE + $q) } catch { exit 1 }"
if errorlevel 1 goto refused
exit /b 0

:missing
echo The file buba-check.ps1 is not in the same folder as this file.
echo If you opened a zip file: right-click it, choose "Extract All", then try again.
pause
exit /b 1

:refused
echo The check did not start. Double-click the file again and click Yes when Windows asks.
pause
exit /b 1
