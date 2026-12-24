param([string]$PastaColeta=((Get-Content "$PSScriptRoot\assistido.json" -Raw|ConvertFrom-Json).entrada))
$ErrorActionPreference='Stop'
$path="$PSScriptRoot\follow-ups.json"
$hash=(Get-FileHash $path).Hash
$db=Get-Content $path -Raw|ConvertFrom-Json -DateKind String
$seen=[Collections.Generic.HashSet[string]]::new()
$dirty=$false
. "$PSScriptRoot\Estilo.ps1"
$estilo=AtualizarEstilo $PastaColeta
$items=@(foreach($x in ($db.revisaoLocal|Where-Object {$_.pasta -in 'sentitems','inbox' -and $_.cobrar -eq $true}|Sort-Object data -Descending)){
 if($x.id -cnotmatch '^[0-9A-F]{24}$' -or $x.arquivo -notmatch '^msg-\d{14}\.json$'){continue}
 $ret=Get-ChildItem -LiteralPath $PastaColeta -Filter "ret-$($x.id)-*.json"|Sort-Object Name -Descending|Select-Object -First 1
 if($ret){
 $rec=Get-Content $ret.FullName -Raw|ConvertFrom-Json -DateKind String
 if($rec.estado -in 'existente','criado','revisar','retorno-ou-envio' -and $x.recibo -ne $ret.Name){
 $x|Add-Member NoteProperty recibo $ret.Name -Force
 $x|Add-Member NoteProperty estadoRascunho $rec.estado -Force
 $x|Add-Member NoteProperty idRascunho $rec.id -Force
 $dirty=$true
 if($rec.estado -eq 'retorno-ou-envio'){$x.cobrar=$false;$x.PSObject.Properties.Remove('textoResposta');continue}
 }}
 if($x.enviado -or $x.agendado -or $x.retornoRecebido -or $x.concluido){continue}
 $b=Get-Content (Join-Path $PastaColeta $x.arquivo) -Raw|ConvertFrom-Json -DateKind String
 if($b.instancia -cne $estilo.instancia){continue}
 $e=$b.($x.pasta)[$x.pos]
 if(!$e.conv -or !$e.id -or $e.at -ne $x.data -or !$seen.Add($e.conv)){continue}
 $id=[Convert]::ToHexString([Security.Cryptography.SHA256]::HashData([Text.Encoding]::UTF8.GetBytes('email'+$e.conv+$e.id))).Substring(0,24)
 if($id -cne $x.id){continue}
 $conv=ChaveEstilo $e.conv
 if(($estilo.enviados[$conv] -and [datetimeoffset]$estilo.enviados[$conv] -gt [datetimeoffset]$e.at) -or ($estilo.recebidos[$conv] -and [datetimeoffset]$estilo.recebidos[$conv] -gt [datetimeoffset]$e.at)){
  $x.cobrar=$false
  $x|Add-Member NoteProperty estadoRascunho 'retorno-ou-envio' -Force
  $dirty=$true
  continue
 }
 $pend=$estilo.estado.pedidos
 if(!$pend[$id]){$pend[$id]=@{conv=$conv;modelos=@{}}}
 $pend[$id].ultimo=[datetimeoffset]::UtcNow.ToString('o')
 $texto=$estilo.texto
 $modelo=$estilo.modelo
 $partes=$estilo.partes
 if($x.textoResposta){
  $texto=([string]$x.textoResposta).Trim()
  if($texto.Length -gt 1500 -or $texto -notmatch '\nAtt\.,$' -or $texto -match '\[nome do workflow\]' -or $x.tipoResposta -notmatch '^[a-z]{3,24}$'){continue}
  $modelo=ChaveEstilo ($x.tipoResposta+$texto)
  $partes=TracosResposta $texto
  $partes.tipo=$x.tipoResposta
 }elseif($x.pasta -eq 'inbox'){continue}
 $pend[$id].modelos[$modelo]=$partes
 [ordered]@{key=$x.id;conv=$e.conv;id=$e.id;at=$e.at;origem=$x.pasta;modelo=$modelo;texto=$texto;html=([net.webutility]::HtmlEncode($texto) -replace '\r?\n','<br>')}
})
if((Get-FileHash $path).Hash -ne $hash){throw 'Base alterada'}
if($dirty){
 $tmp="$path.$PID.tmp"
 $db.updatedAt=[datetime]::UtcNow.ToString('o')
 $db|ConvertTo-Json -Depth 70|Set-Content $tmp -Encoding utf8NoBOM
 & "$PSScriptRoot\validar.exe" $tmp
 if($LASTEXITCODE -or (Get-FileHash $path).Hash -ne $hash){throw 'Conflito'}
 [IO.File]::Replace($tmp,$path,"$path.pre-recibo-$([DateTime]::UtcNow.Ticks).bak")
}
GravarLocal $estilo.controle $estilo.estado
$dest=Join-Path $PastaColeta 'pedidos.bin'
$payload=@{expires=[datetime]::UtcNow.AddMinutes(42).ToString('o');items=$items}|ConvertTo-Json -Depth 6 -Compress
[IO.File]::WriteAllText("$dest.$PID.tmp",$payload)
[IO.File]::Move("$dest.$PID.tmp",$dest,$true)
"Conversas para conferir: $($items.Count)"



