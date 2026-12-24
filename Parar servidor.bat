@echo off
setlocal
set "EXE=%LOCALAPPDATA%\PainelRotinas\v4\painel-rotinas.exe"
if exist "%EXE%" start "" /wait "%EXE%" "%~dp0." --parar




