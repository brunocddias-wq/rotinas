param([string]$PastaColeta=((Get-Content "$PSScriptRoot\assistido.json" -Raw|ConvertFrom-Json).entrada),[switch]$Simular,[switch]$SemIA,[int]$Dias=0,[int]$Limite=3,[string]$Modelo='qwen3:4b')
$ErrorActionPreference='Stop'
if($Modelo -ne 'qwen3:4b'){throw 'Somente qwen3:4b'}
$d=$PSScriptRoot
$file="$d\follow-ups.json"
$lock=[Threading.Mutex]::new($false,'Local\PainelRotinasScan')
try{$entered=$lock.WaitOne(0)}catch [Threading.AbandonedMutexException]{$entered=$true}
if(!$entered){throw 'Varredura em andamento'}
function HashId($s){[Convert]::ToHexString([Security.Cryptography.SHA256]::HashData([Text.Encoding]::UTF8.GetBytes($s))).Substring(0,24)}
function NormalizaTexto($s){
 $t=([string]$s -replace '[^\p{L}\d\s]',' ').ToLowerInvariant()
 $t=([text.encoding]::utf8.GetString([text.encoding]::utf8.GetBytes(($t -replace '[^\x00-\x7F]',''))))
 $t=($t -split '\s+')|Where-Object {$_}
 return ($t -join ' ').Trim()
}
function SetField($o,$n,$value){$o|Add-Member NoteProperty $n $value -Force}
. "$PSScriptRoot\Classificar.ps1"
try{
 if(!(Test-Path -LiteralPath $PastaColeta -PathType Container)){throw 'Pasta ausente. Marcador preservado.'}
 $hash=(Get-FileHash $file).Hash
 $db=Get-Content $file -Raw|ConvertFrom-Json -DateKind String
 $last=if($db.lastScanAt){[datetimeoffset]$db.lastScanAt}else{[datetimeoffset]::MinValue}
 $since=if($Dias -gt 0){[datetimeoffset]::UtcNow.AddDays(-$Dias)}elseif($db.lastScanAt){$last.AddMinutes(-30)}else{[datetimeoffset]::MinValue}
 $seen=@{};foreach($k in $db.processedEvidence){$seen[$k]=$true}
 $rev=@($db.revisaoLocal|Where-Object {$_});foreach($x in $rev){$seen[$x.id]=$true}
 $list=[Collections.Generic.List[object]]::new()
 $read=0;$valid=0;$skip=0;$dup=0;$hi=$last
 $files=Get-ChildItem -LiteralPath $PastaColeta -File -Filter 'msg-*.json'|Where-Object Name -Match '^msg-\d{14}\.json$'|Sort-Object Name
 foreach($f in $files){
 $fd=[datetimeoffset]::ParseExact($f.BaseName.Substring(4)+'Z','yyyyMMddHHmmssK',$null)
 if($fd -lt $since -and !$Dias -and $f.LastWriteTimeUtc -lt ([datetimeoffset]$db.updatedAt).UtcDateTime -and $f.Name -ne $db.lastValidFile){continue}
 $b=Get-Content $f.FullName -Raw -Encoding utf8 |ConvertFrom-Json -DateKind String
 if($b.instancia -ne (Get-Content "$d\assistido.json" -Raw|ConvertFrom-Json).instancia){continue}
 if($b.schema -ne 'msg1' -or $b.teamsStatus -ne 'Succeeded' -or !$b.at){throw 'Coleta parcial ou inválida. Marcador preservado.'}
 $t=[datetimeoffset]$b.at
 if($t -gt [datetimeoffset]::UtcNow.AddMinutes(5)){throw 'Data futura'}
 $ok=0
 foreach($src in 'inbox','sentitems','teams'){
 if($b.$src -isnot [array]){throw "Fonte inválida $src"}
 $pos=-1
 foreach($e in $b.$src){
 $pos++;$read++
 if(!$e.id -or !$e.at){throw 'Sem identificador ou data'}
 $dt=[datetimeoffset]$e.at
 $body=([net.webutility]::HtmlDecode(($e.body -replace '<[^>]*>',' ')) -replace '[<>]','').Trim()
 if(!$body){$skip++;continue}
 $ok++;$valid++
 $cid=if($src -eq 'teams'){'chat'+$e.conv+'/'+$e.id}else{'email'+$(if($e.conv){$e.conv}else{$e.id})}
 $id=HashId ($cid+$e.id+$(if($src -eq 'teams'){$dt.UtcDateTime.ToString('o')}))
 if($seen[$id]){$dup++;continue}
 if($dt -lt $since -and $Dias -gt 0){continue}
 $seen[$id]=$true
 $list.Add([pscustomobject]@{id=$id;src=$src;arquivo=$f.Name;pos=$pos;author=$e.author;title=([string]$e.subject -replace '[<>]','');at=$e.at;body=$body.Substring(0,[Math]::Min(1200,$body.Length));origin=$e.id;conv=$e.conv})
 }
 }
 if($ok -and $t -ge $hi){$hi=$t;SetField $db lastValidFile $f.Name}
 }
 "Lidos=$read Validos=$valid Vazios=$skip Duplicados=$dup Novos=$($list.Count) UltimaColeta=$($hi.ToString('o'))"
 if(!$valid){'Coleta vazia. Marcador preservado.';return}
 $map=@{}
 foreach($m in $list){
 $map[$m.id]=$m
 $rev+=[pscustomobject]@{id=$m.id;canal=if($m.src -eq 'teams'){'Teams'}else{'Outlook'};pasta=$m.src;data=$m.at;assunto=$m.title;remetente=$m.author;arquivo=$m.arquivo;pos=$m.pos;clienteSugerido='';resumo='';acaoSugerida='';responsavel='';prazoSugerido='';status='pendente-ia';tentativas=0}
 }
 . "$PSScriptRoot\Perfil.ps1"
 $cfg=Get-Content "$PSScriptRoot\preferencias.json" -Raw|ConvertFrom-Json
 $nomes=@($rev|ForEach-Object remetente|Where-Object {$_}|Sort-Object -Unique)
 $resolved=Resolver $cfg $nomes
 $order=@($rev|Where-Object status -eq 'pendente-ia'|Sort-Object tentativas,@{Expression={Peso $_ $cfg $resolved}},@{Expression='data';Descending=$true})
 $n=0;$fail=0;$start=Get-Date
 if(!$SemIA){foreach($x in $order){
 if($n -ge $Limite -or (Get-Date) -gt $start.AddMinutes(5)){break}
 if($x.status -ne 'pendente-ia'){continue}
 $n++
 try{
 $m=$map[$x.id]
 if(!$m){
 if($x.arquivo -notmatch '^msg-\d{14}\.json$' -or $x.pasta -notin 'inbox','sentitems','teams'){throw 'Origem inválida'}
 $raw=Get-Content (Join-Path $PastaColeta $x.arquivo) -Raw|ConvertFrom-Json -DateKind String
 $src=$x.pasta;$ev=$raw.$src[$x.pos]
 if(!$ev.body -or $ev.at -ne $x.data){throw 'Origem alterada'}
 $m=@{body=([net.webutility]::HtmlDecode(($ev.body -replace '<[^>]*>',' ')));author=$x.remetente;src=$src;title=$x.assunto;conv=$e.conv;origin=$e.id}
 }
 $r=Classify $m
 if($r.tipo -eq 'informativo' -and $r.resumo -match '^(Aviso automático do Teams|Saudação sem|obrigad[oa][.! ]*$|ok[!. ]*$)'){$r.tipo='ruido'}
 $base=if($m.conv){$m.conv}else{$m.origin}
 $demandaId=HashId ($base+'|'+(NormalizaTexto $r.resumo))
 $x|Add-Member NoteProperty demandaId $demandaId -Force
 SetField $x tipo $r.tipo;$x.clienteSugerido=$r.cliente;$x.resumo=$r.resumo;$x.acaoSugerida=$r.acao;$x.responsavel=$r.responsavel;$x.prazoSugerido=$r.prazo;$x.status='aguardando-revisao'
 if($Simular){$r|ConvertTo-Json -Compress}
 }catch{$fail++;$x.tentativas++;if($x.tentativas -ge 3){$x.status='revisao-manual'};Write-Warning "Classificação pendente na linha $($_.InvocationInfo.ScriptLineNumber)"}
 }}
 if($Simular){return}
 $drafts=@($db.rascunhosCobranca|Where-Object {$_})
 $changes=0
 foreach($draft in $drafts){
 if($draft.status -eq 'apagado' -and $draft.cobrancaPendente -eq $true -and !$draft.enviado -and !$draft.agendado -and !$draft.retornoRecebido){
 SetField $draft responderTodos $true
 SetField $draft texto ("Boa tarde."+[Environment]::NewLine+[Environment]::NewLine+"Poderiam nos dar um retorno sobre a solicitação abaixo?"+[Environment]::NewLine+[Environment]::NewLine+"Att.,")
 $draft.status='aguardando-criacao';$changes++
 }}
 if(!$list.Count -and !$n -and !$changes -and $hi -le $last){'Sem novidades';return}
 if(!$db.lastScanAt -and !$list.Count){return}
 $db.processedEvidence=@($db.processedEvidence)+@($list|ForEach-Object id)
 SetField $db revisaoLocal $rev
 SetField $db rascunhosCobranca $drafts
 $db.pendingReads=@($db.pendingReads|Where-Object {$_.id -notin 'inbox','sentitems','teams'})
 $db.lastScanAt=$hi.UtcDateTime.ToString('o')
 $db.updatedAt=[datetime]::UtcNow.ToString('o')
 $db.agendamento.hora='Intervalo de '+$cfg.intervalo+' h'
 $wait=@($rev|Where-Object status -eq 'pendente-ia').Count
 SetField $db localReport "Fila de revisão $($rev.Count) · Aguardando IA $wait · Falhas no lote $fail"
 $stamp=Get-Date -Format yyyyMMdd-HHmmssfff
 $temp="$file.$stamp.tmp"
 $db|ConvertTo-Json -Depth 70|Set-Content $temp -Encoding utf8NoBOM
 & "$d\validar.exe" $temp
 if($LASTEXITCODE -or (Get-FileHash $file).Hash -ne $hash){throw 'Base inválida ou modificada'}
 [IO.File]::Replace($temp,$file,"$file.pre-scan-$stamp.bak")
 "$stamp $($db.localReport)" |Set-Content "$d\estado.txt"
 if($wait -and $n -and $fail -lt $n){exit 3}
}finally{$lock.ReleaseMutex();$lock.Dispose()}







