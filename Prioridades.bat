@echo off
set /p "PWSH="<"%~dp0runtime.txt"
"%PWSH%" -NoProfile -File "%~dp0Prioridades.ps1"
pause
