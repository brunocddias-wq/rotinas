# Bootstrap para Windows PowerShell 5.1. Sem privilégios administrativos.
$ErrorActionPreference='Stop'
if(!$env:LOCALAPPDATA -or ![Environment]::Is64BitOperatingSystem){throw 'Windows x64 necessário.'}
Write-Host '[1/5] Conferindo o computador antes dos downloads.'
$dirApp=Join-Path $env:LOCALAPPDATA PainelRotinas
$perfil=Join-Path $dirApp assistido.json
if(!(Test-Path "$env:WINDIR\Microsoft.NET\Framework64\v4.0.30319\csc.exe")){throw 'O compilador do Windows x64 não está disponível. Nenhum download iniciado.'}
if(!(Get-Command Get-ScheduledTask -ErrorAction SilentlyContinue)){throw 'O Agendador de Tarefas não está disponível.'}
if((Test-Path $dirApp) -and !(Test-Path $perfil)){throw 'A pasta de instalação já está ocupada. Os arquivos foram preservados.'}
if(!(Test-Path $perfil) -and (Get-ScheduledTask -TaskName 'Painel Rotinas - Revisão local' -ErrorAction SilentlyContinue)){throw 'Já existe uma tarefa com este nome. Instalação interrompida antes de baixar os programas.'}
$ativa=[Net.NetworkInformation.IPGlobalProperties]::GetIPGlobalProperties().GetActiveTcpListeners()|Where-Object Port -eq 8771
if($ativa){
 $proprio=$false
 if(Test-Path $perfil){
  try{$proprio=(Invoke-RestMethod 'http://localhost:8771/saude' -TimeoutSec 3 -MaximumRedirection 0) -eq 'rotinas-v4'}catch{}
 }
 if(!$proprio){throw 'A porta 8771 está ocupada. Se estiver atualizando o Rotinas, use Parar servidor.bat da instalação anterior. Não interrompa outros serviços.'}
}
$livre=([IO.DriveInfo]::new([IO.Path]::GetPathRoot($dirApp))).AvailableFreeSpace
Write-Host ("Espaço livre no perfil: {0:N1} GB" -f ($livre/1GB))
if($livre -lt 12GB){Write-Warning 'Se ainda precisa baixar as dependências e o modelo, reserve 12 GB de espaço livre.'}
Write-Host '[2/5] Verificando PowerShell e Ollama. Downloads já validados serão reaproveitados.'
$cfg=Get-Content "$PSScriptRoot\config.json" -Raw -Encoding UTF8|ConvertFrom-Json
$tools=Join-Path $env:LOCALAPPDATA PainelLocalFerramentas
New-Item -ItemType Directory -Force $tools|Out-Null
function ObterPacote($nome,$url,$hash,$pasta,$programa){
 $dest=Join-Path $tools $pasta
 if(Test-Path "$dest\$programa"){return "$dest\$programa"}
 $fontes=@($url)
 if($cfg.repositorio -match '^https://github\.com/[\w.-]+/[\w.-]+$'){
 $fontes+=($cfg.repositorio+'/releases/download/dependencias-v1/'+$nome)
 }
 $arquivo=Join-Path $tools $nome
 $parcial=$arquivo+'.parcial'
 do{
 $ok=$false
 if((Test-Path $arquivo) -and (Get-FileHash $arquivo -Algorithm SHA256).Hash -eq $hash){$ok=$true;break}
 foreach($link in $fontes){
 Write-Host "Obtendo $nome de $link"
 try{
 if(Get-Command curl.exe -ErrorAction SilentlyContinue){
 $opcoes=@('--fail','--location','--proto','=https','--proto-redir','=https','--connect-timeout','30','--max-time','3600','--retry','2','--output',$parcial)
 if((Test-Path $parcial) -and (Get-Item $parcial).Length -gt 0){
  Write-Host 'Tentando retomar o download interrompido.'
  & curl.exe @opcoes --continue-at '-' $link
  if($LASTEXITCODE -in 22,33,36){& curl.exe @opcoes $link}
 }else{& curl.exe @opcoes $link}
 if($LASTEXITCODE){throw 'Download incompleto'}
 }else{Invoke-WebRequest -UseBasicParsing -Uri $link -OutFile $parcial -TimeoutSec 3600}
 }catch{Write-Warning 'Fonte indisponível. Confira a rede e se o download é autorizado.';continue}
 if((Get-FileHash -Algorithm SHA256 $parcial).Hash -ne $hash){
 Move-Item -LiteralPath $parcial -Destination ($parcial+'.invalido-'+[guid]::NewGuid().ToString('N'))
 throw 'SHA-256 divergente. O pacote foi isolado sem execução. Confira a origem antes de tentar novamente.'
 }
 Move-Item -LiteralPath $parcial -Destination $arquivo -Force
 $ok=$true;break
 }
 if(!$ok -and (Read-Host 'Download não concluído. Corrija a conexão e digite S para tentar outra vez') -ne 'S'){throw 'Pendente de download'}
 }until($ok)
 $tmp=Join-Path $tools ([guid]::NewGuid().ToString())
 Expand-Archive -LiteralPath $arquivo -DestinationPath $tmp
 if(!(Test-Path "$tmp\$programa")){throw 'Pacote incompatível.'}
 Move-Item -LiteralPath $tmp -Destination $dest
 return "$dest\$programa"
}
$ps=(Get-Command pwsh.exe -ErrorAction SilentlyContinue).Source
if(!$ps -or $ps -like '*OpenAI.Codex*' -or [version](& $ps -NoProfile -Command '$PSVersionTable.PSVersion.ToString()') -lt [version]'7.5'){
 $ps=ObterPacote 'PowerShell-7.6.3-win-x64.zip' 'https://github.com/PowerShell/PowerShell/releases/download/v7.6.3/PowerShell-7.6.3-win-x64.zip' '07DDB0D00B660459560EF82A9841DA7705B27CD5DCCA5A0D7B025A98ECA29ECA' 'ps763' 'pwsh.exe'
}
$oll=(Get-Command ollama.exe -ErrorAction SilentlyContinue).Source
if(!$oll){$oll=ObterPacote 'ollama-windows-amd64.zip' 'https://github.com/ollama/ollama/releases/download/v0.40.25/ollama-windows-amd64.zip' '200af8fb0c11526e1f35fff6302edd18908e571da77d30a228eeed49a73b0ec1' 'ollama04025' 'ollama.exe'}
$env:PAINEL_OLLAMA=$oll
Write-Host '[3/5] Identificando o OneDrive de trabalho.'
$od="$env:LOCALAPPDATA\Microsoft\OneDrive\OneDrive.exe"
if(!(Test-Path $od)){$od="$env:ProgramFiles\Microsoft OneDrive\OneDrive.exe"}
if(!(Test-Path $od) -and !$env:OneDriveCommercial){
 Write-Host 'Obtendo o cliente OneDrive assinado pela Microsoft para o usuário atual.'
 $setup=Join-Path $tools OneDriveSetup.exe
 Invoke-WebRequest -UseBasicParsing 'https://go.microsoft.com/fwlink/?linkid=844652' -OutFile $setup
 $sig=Get-AuthenticodeSignature $setup
 if($sig.Status -ne 'Valid' -or $sig.SignerCertificate.Subject -notmatch 'CN=Microsoft Corporation,'){throw 'Assinatura do OneDrive inválida'}
 Start-Process $setup -Wait -WindowStyle Normal
}
do{
 $contas=@(Get-ItemProperty 'HKCU:\Software\Microsoft\OneDrive\Accounts\Business*' -ErrorAction SilentlyContinue|Where-Object {$_.UserFolder -and (Test-Path $_.UserFolder)})
 if($contas.Count -gt 1){
 for($i=0;$i -lt $contas.Count;$i++){Write-Host "$($i+1) $($contas[$i].UserFolder)"}
 do{$n=Read-Host 'Número da conta corporativa para os fluxos'}until($n -match '^\d{1,2}$' -and [int]$n -ge 1 -and [int]$n -le $contas.Count)
 $env:OneDriveCommercial=$contas[[int]$n-1].UserFolder
 }elseif($contas.Count -eq 1){$env:OneDriveCommercial=$contas[0].UserFolder}
 if($env:OneDriveCommercial -and (Test-Path $env:OneDriveCommercial)){break}
 Write-Host 'Abra o OneDrive no menu Iniciar. Entre com sua conta de trabalho, conclua a sincronização e volte aqui.'
 if(!$abriuOD -and (Test-Path $od)){Start-Process $od -WindowStyle Normal;$abriuOD=$true}
 Write-Host 'Conferência automática em 10 segundos. Ctrl+C para sair.';Start-Sleep -Seconds 10
}while($true)
& $ps -NoLogo -NoProfile -File "$PSScriptRoot\Instalar.ps1"
exit $LASTEXITCODE




