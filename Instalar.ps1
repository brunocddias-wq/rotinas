param([switch]$Verificar)
$ErrorActionPreference='Stop'
$root=$PSScriptRoot
$rapida=$env:ROTINAS_MODO -eq 'rapida'
$dest=Join-Path $env:LOCALAPPDATA 'PainelRotinas'
$task='Painel Rotinas - Revisão local'
$files='Motor.ps1','Scan.ps1','Classificar.ps1','Perfil.ps1','Estilo.ps1','Rascunhos.ps1','varredura.ps1','Calendario.ps1','Prioridades.ps1','Prioridades.bat','index.html','servidor-dashboard.cs','validar-base.cs','base-vazia.json','Coleta.zip','Rascunhos.zip','Dashboard.bat','Parar servidor.bat','LEIA-ME.txt'
foreach($f in $files){if(!(Test-Path "$root\$f")){throw "Extraia o ZIP completo. Falta $f."}}
if($Verificar){Write-Host 'Manifesto conferido.';return}
if(!$env:OneDriveCommercial -or !$env:PAINEL_OLLAMA){throw 'Use Instalar.bat'}
& "$root\Motor.ps1"
$bin=(Get-Process -Id $PID).Path
$cfg=Get-Content "$root\config.json" -Raw|ConvertFrom-Json
if((Test-Path $dest) -and !(Test-Path "$dest\assistido.json")){throw 'Pasta ocupada. Instalação preservada.'}
if(!(Test-Path "$dest\assistido.json")){
 if((Get-ScheduledTask -TaskName $task -ErrorAction SilentlyContinue) -or (Get-NetTCPConnection -LocalPort 8771 -State Listen -ErrorAction SilentlyContinue)){throw 'Já existe um painel ou tarefa. Não vou substituir a instalação.'}
 Write-Host 'IA local no Ollama. A coleta usa somente os serviços corporativos Microsoft vinculados. Não compartilhe a pasta do OneDrive.'
 Write-Host "Memória livre agora: $([math]::Round((Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory/1MB,1)) GB."
 Write-Host '1 h = mais ciclos e uso frequente de CPU/GPU. 2 h = frequência intermediária. 4 h = menos ciclos, lotes maiores e maior risco de perder mensagens. O pico de RAM do modelo pode ser igual nas três opções.'
 if($rapida){
 $cfg.intervalo=2
 Write-Host 'Modo rápido. De segunda a sexta, coleta às 8h, 10h, 12h, 14h, 16h e 18h. Prioridades podem ser ajustadas depois.'
 }else{
 do{$n=Read-Host 'Intervalo em horas [1], 2 ou 4'}until(!$n -or $n -in '1','2','4')
 $cfg.intervalo=if($n){[int]$n}else{1}
 do{$nome=Read-Host "Nome da empresa [$($cfg.empresa)]. Use letras, números, espaço, ponto, hífen, _ ou &"}until(!$nome -or $nome -match '^[\p{L}\d .&_-]{1,60}$')
 if($nome){if($nome -notmatch '^[\p{L}\d .&_-]{1,60}$'){throw 'Use somente letras, números, espaços, ponto, hífen ou &.'};$cfg.empresa=$nome}
 do{$mail=Read-Host "Contato corporativo de sugestões [$($cfg.sugestoes)]. Opcional"}until(!$mail -or $mail -match '^[a-zA-Z0-9._+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$')
 if($mail){$cfg.sugestoes=$mail}
 do{$p=Read-Host "Pasta na raiz do OneDrive [$($cfg.pasta)]. Use letras e números"}until(!$p -or $p -match '^[a-zA-Z][a-zA-Z0-9]{2,40}$')
 if($p){$cfg.pasta=$p}
 do{$ini=Read-Host 'Primeira hora do dia, 0 a 22 [8]'}until(!$ini -or ($ini -match '^\d{1,2}$' -and [int]$ini -le 22))
 if($ini.Length){$cfg.inicio=[int]$ini}
 do{$fim=Read-Host 'Última hora, maior do que a inicial, até 23 [18 ou 23]'}until(!$fim -or ($fim -match '^\d{1,2}$' -and [int]$fim -gt $cfg.inicio -and [int]$fim -le 23))
 $cfg.fim=if($fim){[int]$fim}elseif($cfg.inicio -ge 18){23}else{18}
 }
 $cfg.entrada=Join-Path $env:OneDriveCommercial $cfg.pasta
 while((Test-Path $cfg.entrada) -and (!(Test-Path $cfg.entrada -PathType Container) -or (Get-ChildItem $cfg.entrada -Force))){
 if($rapida){$cfg.pasta='Rotinas'+[guid]::NewGuid().ToString('N').Substring(0,8);$cfg.entrada=Join-Path $env:OneDriveCommercial $cfg.pasta;continue}
 do{$nova=Read-Host 'Esta pasta está ocupada. Escolha outro nome com 3 a 41 letras e números, começando por letra'}until($nova -match '^[a-zA-Z][a-zA-Z0-9]{2,40}$')
 $cfg.pasta=$nova
 $cfg.entrada=Join-Path $env:OneDriveCommercial $nova
 }
 if((Test-Path $cfg.entrada) -and (Get-ChildItem $cfg.entrada -Force)){throw 'Pasta ocupada. Execute novamente e escolha outra pasta vazia.'}
 $cfg.instancia=[guid]::NewGuid().ToString('N')
 New-Item -ItemType Directory -Force $dest,$cfg.entrada|Out-Null
 $cfg|ConvertTo-Json|Set-Content "$dest\assistido.json"
 foreach($f in $files){Copy-Item "$root\$f" -Destination $dest}
 Copy-Item "$dest\base-vazia.json" "$dest\follow-ups.json"
}else{$cfg=Get-Content "$dest\assistido.json" -Raw|ConvertFrom-Json}
foreach($f in $files){if($f -ne 'index.html'){Copy-Item "$root\$f" -Destination $dest -Force}}
if(!(Test-Path "$dest\follow-ups.json")){Copy-Item "$dest\base-vazia.json" "$dest\follow-ups.json"}

if((Split-Path $cfg.entrada -Parent) -ne $env:OneDriveCommercial){throw 'Conta diferente da instalação iniciada. Retome com a conta original.'}
New-Item -ItemType Directory -Force $cfg.entrada|Out-Null
if(!(Test-Path "$dest\nome.txt") -or !([string](Get-Content "$dest\nome.txt" -Raw)).Trim()){
 do{$pessoa=([string](Read-Host 'Como quer aparecer na saudação? Digite seu nome, de 1 a 60 caracteres. Depois poderá corrigir em Configurações')).Trim()}until($pessoa.Length -ge 1 -and $pessoa.Length -le 60 -and $pessoa -notmatch '\p{Cc}')
 Set-Content "$dest\nome.txt" $pessoa -NoNewline -Encoding utf8NoBOM
}
$entrada=$cfg.entrada
$bin|Set-Content "$dest\runtime.txt"
$env:PAINEL_OLLAMA|Set-Content "$dest\ollama.txt"
$hours=@($cfg.inicio..$cfg.fim|Where-Object {($_-$cfg.inicio)%$cfg.intervalo -eq 0})
$cfg|ConvertTo-Json|Set-Content "$dest\assistido.json"
. "$dest\Calendario.ps1"
foreach($f in 'Coleta.zip','Rascunhos.zip'){
 Copy-Item "$root\$f" -Destination $dest -Force
 Calendario "$dest\$f" $cfg.intervalo
}
$csc="$env:WINDIR\Microsoft.NET\Framework64\v4.0.30319\csc.exe"
if(!(Test-Path $csc)){throw 'O Windows precisa do .NET Framework x64 com csc. Nenhum privilégio será elevado.'}
if(!(Test-Path "$dest\validar.exe")){
 & $csc /nologo /target:exe "/out:$dest\validar.exe" /r:System.Web.Extensions.dll "$dest\validar-base.cs"
 if($LASTEXITCODE){throw 'Compilação do validador bloqueada'}
}
& "$dest\validar.exe" "$dest\follow-ups.json"
if($LASTEXITCODE){throw 'Base inválida'}
if(!(Test-Path "$entrada\pedidos.bin") -or !(Test-Path "$dest\estilo.json")){& "$dest\Rascunhos.ps1" -PastaColeta $entrada}
function Pronto($tipo){
 try{
 if($tipo -eq 'Coleta'){
 foreach($f in (Get-ChildItem $entrada -Filter 'msg-*.json'|Sort-Object Name -Descending|Select-Object -First 5)){
 $b=Get-Content $f.FullName -Raw|ConvertFrom-Json
 if($b.schema -eq 'msg1' -and $b.instancia -ceq $cfg.instancia -and $b.teamsStatus -eq 'Succeeded' -and $b.inbox -is [array] -and $b.sentitems -is [array] -and $b.teams -is [array]){return $true}
 }
 return $false
 }
 foreach($recibo in (Get-ChildItem $entrada -File -Filter "ok-estilo2-$($cfg.instancia)-*.txt"|Sort-Object Name -Descending|Select-Object -First 5)){
 if(([string](Get-Content $recibo.FullName -Raw)).Trim() -ceq 'OK'){return $true}
 }
 return $false
 }catch{return $false}
}
Write-Host '[4/5] Conexões Microsoft. Mantenha esta janela aberta.'
$importar=Join-Path $dest 'Importar no Power Automate'
New-Item -ItemType Directory -Path $importar -Force|Out-Null
foreach($tipo in 'Coleta','Rascunhos'){Copy-Item "$dest\$tipo.zip" "$importar\$tipo.zip" -Force}
$abriu=$false
$ultimo=''
$tentativa=0
while($true){
 $coleta=Pronto Coleta
 $rascunhos=Pronto Rascunhos
 $faltam=@(if(!$coleta){'Coleta.zip'};if(!$rascunhos){'Rascunhos.zip'})
 $painel="Coleta $(if($coleta){'OK'}else{'pendente'}) | Rascunhos $(if($rascunhos){'OK'}else{'pendente'})"
 if($ultimo -ne $painel -or $tentativa%12 -eq 0){
  Write-Host $painel
  if(!$faltam.Count){break}
  Write-Host "Ainda sem confirmação de $($faltam -join ' e '). Se já importou, não duplique. Confira o histórico e aguarde a sincronização."
  $ultimo=$painel
 }
 if(!$abriu){
  Write-Host "Entre no Power Automate com a conta do OneDrive em $env:OneDriveCommercial."
  Write-Host "Meus fluxos > Importar > Importar pacote (herdado). Selecione apenas os ZIPs pendentes em $importar, um de cada vez."
  Write-Host 'Primeira vez? Escolha Criar como novo. Ao atualizar, desative antes o fluxo antigo e use Atualizar sobre o fluxo correspondente desta instalação.'
  Write-Host 'Vincule suas conexões, importe, ative e execute uma vez. Nunca digite sua senha neste terminal.'
  Write-Host 'O instalador confere automaticamente. Ctrl+C permite retomar depois.'
  Invoke-Item $importar
  Start-Process 'https://make.powerautomate.com/' -WindowStyle Normal
  $abriu=$true
 }
 Start-Sleep -Seconds 5
 $tentativa++
}
Write-Host '[5/5] Conferindo instalação, preferências, agenda, modelo e painel.'
if(!(Test-Path "$dest\preferencias.json")){
 & "$dest\Rascunhos.ps1" -PastaColeta $entrada |Out-Null
 . "$dest\Perfil.ps1"
 $prefs=if($rapida){[ordered]@{pastas=@();pessoas=@();intervalo=$cfg.intervalo}}else{Preferencias $entrada $cfg}
 $prefs|ConvertTo-Json|Set-Content "$dest\preferencias.json"
}
$h=Get-Content "$root\index.html" -Raw
$h=$h.Replace('EMPRESA_CONFIG',[net.webutility]::HtmlEncode($cfg.empresa)).Replace('EMAIL_CONFIG',$cfg.sugestoes).Replace('HORAS_CONFIG',($hours -join ', '))
$h|Set-Content "$dest\index.html" -Encoding utf8NoBOM
$tr=@($hours|ForEach-Object {New-ScheduledTaskTrigger -Weekly -DaysOfWeek Monday,Tuesday,Wednesday,Thursday,Friday -At ((Get-Date).Date.AddHours($_).AddMinutes(30))})
$a=New-ScheduledTaskAction -Execute $bin -Argument ('-WindowStyle Hidden -NoProfile -NonInteractive -File "'+$dest+'\Scan.ps1"') -WorkingDirectory $dest
$opts=New-ScheduledTaskSettingsSet -MultipleInstances IgnoreNew -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -ExecutionTimeLimit (New-TimeSpan -Minutes 57)
$who=New-ScheduledTaskPrincipal -UserId ([Security.Principal.WindowsIdentity]::GetCurrent().Name) -LogonType Interactive -RunLevel Limited
$old=Get-ScheduledTask -TaskName $task -ErrorAction SilentlyContinue
if(!$old){Register-ScheduledTask -TaskName $task -Action $a -Trigger $tr -Settings $opts -Principal $who|Out-Null}
elseif($old.Actions.WorkingDirectory -ne $dest){throw 'Outra tarefa já usa este nome.'}
$w=New-Object -ComObject WScript.Shell
foreach($f in 'Dashboard','Prioridades'){
 $sc=$w.CreateShortcut((Join-Path ([Environment]::GetFolderPath('DesktopDirectory')) "Rotinas - $f.lnk"))
 $sc.TargetPath="$dest\$f.bat";$sc.WorkingDirectory=$dest;$sc.Save()
}
$editor=Join-Path ([Environment]::GetFolderPath('DesktopDirectory')) 'Rotinas - Estilo de escrita.lnk'
$atalho=$w.CreateShortcut($editor)
$atalho.TargetPath="$env:WINDIR\System32\notepad.exe"
$atalho.Arguments='"'+$dest+'\estilo.json"'
$atalho.WorkingDirectory=$dest
$atalho.Save()
$login=Join-Path ([Environment]::GetFolderPath('Startup')) 'Rotinas - Iniciar painel.lnk'
$sc=$w.CreateShortcut($login)
$sc.TargetPath="$dest\Dashboard.bat"
$sc.Arguments='--quieto'
$sc.WindowStyle=7
$sc.WorkingDirectory=$dest
$sc.Save()
& "$dest\Dashboard.bat" --quieto
Start-Sleep -Seconds 3
do{
 $t=Get-ScheduledTask -TaskName $task
 $checks=[ordered]@{Pastas=((Test-Path $dest) -and (Test-Path $entrada));Coleta=(Pronto Coleta);Rascunhos=(Pronto Rascunhos);Agenda=($t.State -in 'Ready','Running' -and $t.Triggers.Count -eq $hours.Count);Ollama=$false;Modelo=$false;Painel=$false}
 try{$m=Invoke-RestMethod http://127.0.0.1:11434/api/tags -NoProxy -TimeoutSec 6;$checks.Ollama=$true;$checks.Modelo=$m.models.name -contains 'qwen3:4b'}catch{}
  $checks.Atalhos=((Test-Path $login) -and (Test-Path "$dest\v4\painel-rotinas.exe") -and (Test-Path (Join-Path ([Environment]::GetFolderPath('DesktopDirectory')) 'Rotinas - Dashboard.lnk')) -and (Test-Path (Join-Path ([Environment]::GetFolderPath('DesktopDirectory')) 'Rotinas - Prioridades.lnk')))
 $checks.Estilo=((Test-Path $editor) -and (Test-Path "$dest\estilo.json") -and (Test-Path "$dest\Estilo.ps1"))
 $checks.Perfil=$false
 try{
 if((Invoke-RestMethod http://localhost:8771/saude -NoProxy -TimeoutSec 4) -eq 'rotinas-v4'){
 $checks.Painel=(Invoke-WebRequest http://localhost:8771/ -NoProxy -TimeoutSec 6).Content.Contains('cfgAbrir')
 $checks.Perfil=((Invoke-RestMethod http://localhost:8771/perfil -NoProxy -TimeoutSec 4) -ceq (Get-Content "$dest\nome.txt" -Raw).Trim())
 }
 }catch{}
 if(!$checks.Painel){Write-Host 'Painel indisponível. Feche outra cópia na porta 8771. Abra Rotinas - Dashboard e veja se aparece algum aviso.'}
 if(!$checks.Agenda){Write-Host 'Confira se a tarefa Painel Rotinas - Revisão local está habilitada no Agendador de Tarefas.'}
 $checks.GetEnumerator()|ForEach-Object {Write-Host "$($_.Key) - $(if($_.Value){'OK'}else{'PENDENTE'})"}
 if($checks.Values -notcontains $false){break}
 Write-Host 'Verificando novamente em 15 segundos. Confira os itens pendentes. Ctrl+C para retomar depois.'
 if(!$checks.Painel){& "$dest\Dashboard.bat" --quieto}
 Start-Sleep -Seconds 15
}while($true)
Write-Host 'Instalação conferida. Clique em Atualizar para analisar a coleta mais recente. Revise cada sugestão. Envio sempre manual.'
Start-Process 'http://localhost:8771/' -WindowStyle Normal








