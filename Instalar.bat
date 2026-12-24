@echo off
setlocal
cd /d "%~dp0"
echo ROTINAS 0.9.3 - EDICAO EXTERNA - Windows 10/11 x64
echo Use apenas uma edicao por perfil. O painel ocupa a porta 8771.
echo O estilo e aprendido localmente com previas de enviados. Assinatura e envio manuais.
echo Para revisar ou pausar, abra Rotinas - Estilo de escrita depois de instalar.
echo Extraia antes a pasta completa. Confira a origem e o SHA-256 na release.
echo Nao desligue o antivirus. Se houver bloqueio ou suspeita, pare e confira LEIA-ME.txt.
echo Nao altere a politica de execucao. O programa nao pede senha nem elevacao.
echo A IA trabalha neste PC. A Microsoft sincroniza dados na sua conta corporativa.
echo Use apenas uma conta autorizada. Reserve espaco para o modelo e o Ollama.
echo Serao verificados PowerShell, Ollama, OneDrive e os fluxos da Microsoft.
echo Rapida: a cada 2 horas uteis, das 8h as 18h. Personalizada: escolha 1, 2 ou 4 horas.
echo Conecte o OneDrive de trabalho e importe os dois fluxos personalizados.
echo Use os arquivos indicados na tela. Nao importe os modelos junto deste BAT.
echo O painel iniciara no login e nas varreduras. Abra Rotinas - Dashboard.
echo Se houver falha, corrija o aviso e execute novamente este arquivo.
if not exist "%~dp0Preparar.ps1" (echo Extraia todo o ZIP primeiro.& pause & exit /b 1)
echo R instala automaticamente as dependencias no seu perfil. P permite ajustar as opcoes.
choice /C RPS /M "Instalar: R rapida (recomendada), P personalizada, S sair"
if errorlevel 3 exit /b 0
if not errorlevel 1 exit /b 1
set "ROTINAS_MODO=rapida"
if errorlevel 2 set "ROTINAS_MODO=personalizada"

set "POWERSHELL_TELEMETRY_OPTOUT=1"
set "DOTNET_CLI_TELEMETRY_OPTOUT=1"
set "POWERSHELL_UPDATECHECK=Off"
powershell.exe -NoLogo -NoProfile -File "%~dp0Preparar.ps1"
set "RC=%ERRORLEVEL%"
if not "%RC%"=="0" echo Instalacao pendente. Nao ignore alertas de seguranca. Confira LEIA-ME.txt.
if not "%RC%"=="0" pause
exit /b %RC%





