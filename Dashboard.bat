@echo off
setlocal
cd /d "%~dp0"
set "CSC=%WINDIR%\Microsoft.NET\Framework64\v4.0.30319\csc.exe"
if not exist "%CSC%" set "CSC=%WINDIR%\Microsoft.NET\Framework\v4.0.30319\csc.exe"
set "DEST=%LOCALAPPDATA%\PainelRotinas\v4"
set "EXE=%DEST%\painel-rotinas.exe"
if not exist "%DEST%" mkdir "%DEST%"
if not exist "%EXE%" (
  "%CSC%" /nologo /target:winexe /out:"%EXE%" /r:System.Windows.Forms.dll /r:System.Web.Extensions.dll "%~dp0servidor-dashboard.cs" > "%~dp0erro-compilacao.txt" 2>&1
  if errorlevel 1 (
    echo Falha ao preparar a Central. Consulte erro-compilacao.txt.
    if /i not "%~1"=="--quieto" pause
    exit /b 1
  )
)
if /i "%~1"=="--quieto" (
  start "" "%EXE%" "%~dp0." --quieto
) else (
  start "" "%EXE%" "%~dp0."
)




