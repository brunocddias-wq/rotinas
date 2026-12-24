$ErrorActionPreference='Stop'
$bin=(Get-Process -Id $PID).Path
$d=$PSScriptRoot
try{
 $ok=Invoke-RestMethod 'http://localhost:8771/saude' -NoProxy -TimeoutSec 2
}catch{$ok=''}
if($ok -ne 'rotinas-v4'){
 try{& "$d\Dashboard.bat" --quieto}catch{Write-Warning 'Abra Dashboard.bat para recuperar o painel.'}
}
try{$lock=[IO.File]::Open("$d\rodando.lock",'OpenOrCreate','ReadWrite','None')}catch [IO.IOException]{exit 0}
try{
 $at=[datetime]::UtcNow.ToString('o')
 $before=(Get-Content "$d\follow-ups.json" -Raw|ConvertFrom-Json -DateKind String).lastScanAt
 $log="$d\ciclo.txt"
 "$at inicio lastScanAt=$before"|Set-Content $log
 if(Test-Path "$d\Motor.ps1"){& "$d\Motor.ps1"}
 & "$d\Rascunhos.ps1"|Out-Null
 $until=(Get-Date).AddMinutes(45)
 do {
  $lines=& $bin -NoProfile -NonInteractive -File "$d\varredura.ps1" -Limite 8
  $rc=$LASTEXITCODE
  $lines|Where-Object {$_ -match '^Lidos=|^Sem novidades|^Coleta vazia'}|Add-Content $log
  if($rc -notin 0,3){throw "Leitura falhou $rc"}
 }while($rc -eq 3 -and (Get-Date) -lt $until)
 $after=(Get-Content "$d\follow-ups.json" -Raw|ConvertFrom-Json -DateKind String).lastScanAt
 "$([datetime]::UtcNow.ToString('o')) fim lastScanAt=$after"|Add-Content $log
 exit 0
}catch{"$([datetime]::UtcNow.ToString('o')) falha na linha $($_.InvocationInfo.ScriptLineNumber)"|Add-Content "$d\ciclo.txt";exit 1}finally{$lock.Dispose()}



