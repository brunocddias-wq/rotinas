$env:OLLAMA_HOST='127.0.0.1:11434'
$env:OLLAMA_NO_CLOUD='1'
$env:POWERSHELL_TELEMETRY_OPTOUT='1'
$env:DOTNET_CLI_TELEMETRY_OPTOUT='1'
$exe=$env:PAINEL_OLLAMA
if(Test-Path "$PSScriptRoot\ollama.txt"){$exe=(Get-Content "$PSScriptRoot\ollama.txt" -Raw).Trim()}
if(!$exe -or !(Test-Path $exe)){throw 'Ollama ausente. Execute Instalar.bat novamente.'}
function Modelos {Invoke-RestMethod 'http://127.0.0.1:11434/api/tags' -NoProxy -TimeoutSec 4}
try{$m=Modelos}catch{
 Start-Process -FilePath $exe -ArgumentList 'serve' -WindowStyle Hidden
 for($i=0;$i -lt 20;$i++){Start-Sleep 2;try{$m=Modelos;break}catch{}}
}
if(!$m){throw 'Ollama indisponível na porta local 11434.'}
while($m.models.name -notcontains 'qwen3:4b'){
 Write-Host 'Baixando o modelo qwen3:4b pelo registro oficial do Ollama. O download pode levar vários minutos.'
 & $exe pull qwen3:4b
 $m=Modelos
 if($m.models.name -notcontains 'qwen3:4b'){
 if(!(Test-Path "$PSScriptRoot\Instalar.ps1")){throw 'Modelo indisponível'}
 [void](Read-Host 'Download pendente. Verifique a rede, depois Enter para repetir ou Ctrl+C para sair')
 }
}
