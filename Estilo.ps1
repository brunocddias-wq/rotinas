# Perfil por usuário. Nunca copiar trechos livres das mensagens para outros rascunhos.
function ChaveEstilo([string]$valor){
 [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData([Text.Encoding]::UTF8.GetBytes($valor))).Substring(0,32)
}
function GravarLocal($file,$obj){
 $temp="$file.$PID.tmp"
 [IO.File]::WriteAllText($temp,($obj|ConvertTo-Json -Depth 12))
 [IO.File]::Move($temp,$file,$true)
}
function PartesEstilo([string]$texto){
 $t=[net.webutility]::HtmlDecode(($texto -replace '(?i)<br\s*/?>',"`n" -replace '<[^>]*>',' ')).Trim()
 $t=($t -split '(?im)(?:^|\s)(?:De:|From:|Assunto:|Sent:|Enviado:|Em .{1,80} escreveu:|---+|>)',2)[0].Trim()
 $t=($t -split '(?i)(?:^|\s)(?:Att\.?,?|Atenciosamente|Abraços|Cordialmente)\s*(?:,|\s|$)',2)[0].Trim()
 $partes=[ordered]@{}
 if($t -match '^(Olá|Oi|Bom dia|Boa tarde|Boa noite|Prezados|Prezadas e prezados|Pessoal)(?:,?\s+(pessoal|equipe|todos|prezados))?([!,.]?)(?=\s|$)'){
  $saud=$Matches[1]
  if($saud -in 'Bom dia','Boa tarde','Boa noite'){ $saud='{horario}' }
  if($Matches[2]){$saud+=', '+$Matches[2]}
  $partes.saudacao=$saud+$Matches[3]
  $t=$t.Substring($Matches[0].Length).Trim()
 }
 if($t -match '^(Tudo bem|Tudo certo|Como estão)\?\s*'){
  $partes.abertura=$Matches[1]+'?'
  $t=$t.Substring($Matches[0].Length).Trim()
 }
 # Só aceitar uma frase completa, formada por palavras de cobrança de uso comum.
 $frase=(($t -replace '\s+',' ') -split '(?<=[?.!])\s',2)[0]
 if($frase.Length -le 150 -and $frase -match '(retorno|retornar|posição|posicionamento|atualização|novidades|previsão|verificar|avaliar|andamento|resposta|validar|avançar|analisar|atualizar|prazo|conferir|validaram|analisaram)' -and $frase -match '^[\p{L} ,]+[?.!]$'){
  $vocab='a ao aos as o os da das de do dos em na nas no nos para por favor gentileza se possível poderiam poderia podem pode conseguem consegue conseguiram conseguiu vocês você nos me dar passar enviar informar apoiar ajudar retornar retorno posição posicionamento atualização novidades previsão verificar avaliar validar analisar andamento atualizar resposta avançar sobre quanto à às com referente solicitação demanda questão situação pendência assunto tema ponto chamado abaixo acima esta este esse essa dessa desse desta deste minha nossa última mensagem algum alguma alguma um uma novo nova temos tem ter há já ainda tiveram teve oportunidade chance estamos estou ficamos fico aguardando aguardo seu sua nosso dessa vocês disso disso relação respeito como está estamos tudo bem gostaria saber seria peço solicito reforço pedido preciso preciso saber prazo conferir validaram analisaram quando puder puderem compartilhar sinalizar andamento desse email caso algo disso daí aqui pendente nos dar enviar conseguem nos passar desse assunto e ou obrigado obrigada desde agradeço'
  $fora=@(($frase.TrimEnd('?','.','!') -split '[ ,]+')|Where-Object {$_ -and $_ -notin ($vocab -split ' ')})
  if(!$fora.Count){
   $partes.pedido=$frase
   $partes.abertura=[string]$partes.abertura
   $partes.saudacao=[string]$partes.saudacao
   $partes.espaco=if($texto -match '\r?\n\s*\r?\n'){2}elseif($texto -match '\n'){1}else{2}
   $partes.tom=if($frase -match 'gentileza|poderia|solicito|seria possível'){'formal'}elseif($frase -match 'favor|consegu|pode'){'cordial'}else{'direto'}
  }
 }
 return $partes
}
function TracosResposta([string]$texto){
 $limpo=($texto -split '(?im)(?:^|\s)(?:De:|From:|Assunto:|Sent:|Enviado:|Em .{1,80} escreveu:|---+|>)',2)[0].Trim()
 $p=PartesEstilo $limpo
 $t=@{}
 if($p.saudacao){$t.saudacao=$p.saudacao}
 if($p.abertura){$t.abertura=$p.abertura}
 if($limpo -match '\n'){$t.espaco=if($limpo -match '\n\s*\r?\n'){2}else{1}}
 if($limpo -match '(?i)\b(Fico à disposição(?: caso precisem de algum apoio| para esclarecimentos| em caso de dúvidas)?|Qualquer dúvida, estou à disposição|Permaneço à disposição|Agradeço desde já)\.'){$t.apoio=$Matches[1]+'.'}
 return $t
}
function AtualizarEstilo($pasta){
 $arquivo="$PSScriptRoot\estilo.json"
 $controle="$PSScriptRoot\estilo-controle.json"
 $cfg=Get-Content "$PSScriptRoot\assistido.json" -Raw|ConvertFrom-Json
 $estado=if(Test-Path $controle){Get-Content $controle -Raw|ConvertFrom-Json -AsHashtable -DateKind String}else{@{vistos=@{};pedidos=@{};desde='1900-01-01T00:00:00Z'}}
 $perfil=if(Test-Path $arquivo){Get-Content $arquivo -Raw|ConvertFrom-Json -AsHashtable -DateKind String}else{
  if(Test-Path $controle){$estado.desde=[datetimeoffset]::UtcNow.ToString('o');$estado.pedidos=@{}}
  [ordered]@{aprender=$true;fixar=[ordered]@{saudacao='';abertura='';pedido='';espaco=0};aprendido=@{};historico=@();edicoes=0}
 }
 $padrao=[ordered]@{saudacao='Olá!';abertura='';pedido='Poderiam nos dar um retorno sobre a solicitação abaixo?';espaco=2;tom='formal'}
 $mensagens=@{};$entradas=@{};$processados=@{}
 $lotes=Get-ChildItem -LiteralPath $pasta -File -Filter 'msg-*.json'|Where-Object Name -Match '^msg-\d{14}\.json$'|Sort-Object Name -Descending|Select-Object -First 60
 foreach($f in $lotes){
  $b=Get-Content $f.FullName -Raw|ConvertFrom-Json -DateKind String
  if(!$cfg.instancia -or $b.instancia -cne $cfg.instancia -or $b.schema -ne 'msg1' -or $b.teamsStatus -ne 'Succeeded'){continue}
  foreach($e in $b.inbox){if($e.conv -and $e.at){$k=ChaveEstilo $e.conv;if(!$entradas[$k] -or [datetimeoffset]$e.at -gt [datetimeoffset]$entradas[$k]){$entradas[$k]=$e.at}}}
  foreach($e in $b.sentitems){
   if(!$e.id -or !$e.at -or !$e.conv){continue}
   $k=ChaveEstilo $e.id
   if(!$mensagens.ContainsKey($k)){$mensagens[$k]=@{id=$k;conv=(ChaveEstilo $e.conv);at=$e.at;body=$e.body}}
  }
 }
 $ultimos=@{}
 foreach($m in $mensagens.Values){
  if(!$ultimos[$m.conv] -or [datetimeoffset]$m.at -gt [datetimeoffset]$ultimos[$m.conv]){$ultimos[$m.conv]=$m.at}
 }
 if(!$perfil.Contains('tipos')){$perfil.tipos=@{}}
 $mudou=$false
 foreach($ch in @($estado.pedidos.Keys)){
  $p=$estado.pedidos[$ch]
  $rec=Get-ChildItem -LiteralPath $pasta -Filter "ret-$ch-*.json" -File|Sort-Object Name -Descending|Select-Object -First 20
  foreach($r in $rec){
   $dados=Get-Content $r.FullName -Raw|ConvertFrom-Json -DateKind String
   if($dados.estado -eq 'criado' -and $dados.modelo -and $p.modelos[$dados.modelo] -and $dados.criadoEm){
    $p.inicio=$dados.criadoEm;$p.original=$p.modelos[$dados.modelo];break
   }
  }
  if(!$p.inicio){continue}
  $candidatos=@($mensagens.Values|Where-Object {$_.conv -eq $p.conv -and [datetimeoffset]$_.at -gt [datetimeoffset]$p.inicio})
  if(!$candidatos.Count){continue}
  foreach($m in $candidatos){$processados[$m.id]=$true}
  if($candidatos.Count -eq 1 -and (!$entradas[$p.conv] -or [datetimeoffset]$entradas[$p.conv] -le [datetimeoffset]$p.inicio)){
   $m=$candidatos[0]
   if($p.original.tipo){
    if($perfil.aprender -and !$estado.vistos[$m.id] -and $m.body -match '(?i)\bAtt\.,'){
     $categoria=$p.original.tipo
     $tracos=TracosResposta $m.body
     $alterou=$false
     if(!$perfil.tipos[$categoria]){$perfil.tipos[$categoria]=@{}}
     foreach($campo in $tracos.Keys){
      if($tracos[$campo] -cne $p.original[$campo]){
       $perfil.tipos[$categoria][$campo]=$tracos[$campo];$alterou=$true
      }
     }
     if($alterou){$perfil.edicoes++}
    }
    $estado.pedidos.Remove($ch)
    continue
   }
   $partes=PartesEstilo $m.body
   if($perfil.aprender -and $partes.pedido -and !$estado.vistos[$m.id]){
    $delta=@{}
    foreach($campo in $partes.Keys){if($partes[$campo] -cne $p.original[$campo]){$delta[$campo]=$partes[$campo]}}
    if($delta.Count){
     $perfil.edicoes++
     $perfil.historico=@($perfil.historico)+@(@{peso=12;partes=$delta})
     $mudou=$true
    }
   }
  }
  $estado.pedidos.Remove($ch)
 }
 foreach($m in ($mensagens.Values|Sort-Object at)){
  if($estado.vistos[$m.id]){continue}
  $estado.vistos[$m.id]=$m.at
  if(!$perfil.aprender -or $processados[$m.id] -or [datetimeoffset]$m.at -le [datetimeoffset]$estado.desde){continue}
  $partes=PartesEstilo $m.body
  if($partes.Count){
   $perfil.historico=@($perfil.historico)+@(@{peso=1;partes=$partes})
   $mudou=$true
  }
 }
 $perfil.historico=@($perfil.historico|Select-Object -Last 80)
 if($mudou){
  foreach($campo in $padrao.Keys){
   $votos=@{};$melhor=0;$i=0
   foreach($a in $perfil.historico){
    $i++
    if(!$a.partes.Contains($campo)){continue}
    $valor=[string]$a.partes[$campo]
    $votos[$valor]+=[double]$a.peso*[math]::Pow(0.9,($perfil.historico.Count-$i))
    if($votos[$valor] -ge $melhor){$melhor=$votos[$valor];$perfil.aprendido[$campo]=$a.partes[$campo]}
   }
  }
 }
 foreach($campo in @($padrao.Keys)){
  if($perfil.aprendido.Contains($campo)){$padrao[$campo]=$perfil.aprendido[$campo]}
  if($perfil.fixar[$campo]){$padrao[$campo]=$perfil.fixar[$campo]}
 }
 foreach($campo in 'saudacao','abertura','pedido'){
  if($padrao[$campo] -eq '-'){$padrao[$campo]=''}
  if($padrao[$campo] -match '[<>\r\n@]|https?:|(?i)\batt\b' -or $padrao[$campo].Length -gt 180){throw 'Revise o perfil de escrita local.'}
 }
 if(!$padrao.pedido -or $padrao.espaco -notin 1,2){throw 'Perfil inválido'}
 $hora=(Get-Date).Hour
 $cumprimento=if($hora -lt 12){'Bom dia'}elseif($hora -lt 18){'Boa tarde'}else{'Boa noite'}
 $abertura=(@($padrao.saudacao.Replace('{horario}',$cumprimento),$padrao.abertura)|Where-Object {$_}) -join ' '
 $texto=(@($abertura,$padrao.pedido,'Att.,')|Where-Object {$_}) -join ([Environment]::NewLine*[int]$padrao.espaco)
 foreach($k in @($estado.vistos.Keys)){if(!$mensagens.ContainsKey($k) -and [datetimeoffset]$estado.vistos[$k] -lt [datetimeoffset]::UtcNow.AddDays(-90)){$estado.vistos.Remove($k)}}
 foreach($k in @($estado.pedidos.Keys)){if([datetimeoffset]$estado.pedidos[$k].ultimo -lt [datetimeoffset]::UtcNow.AddDays(-45)){$estado.pedidos.Remove($k)}}
 $voz=@{saudacao=$padrao.saudacao;abertura=$padrao.abertura;pedido=$padrao.pedido;espaco=$padrao.espaco;tipos=($perfil.tipos|ConvertTo-Json -Depth 8|ConvertFrom-Json -AsHashtable)}
 foreach($tipo in $voz.tipos.Keys){
  foreach($campo in 'saudacao','abertura','espaco'){
   if($perfil.fixar[$campo]){$voz.tipos[$tipo][$campo]=$padrao[$campo]}
  }
 }
 GravarLocal "$PSScriptRoot\voz.json" $voz
 GravarLocal $arquivo $perfil
 return @{controle=$controle;estado=$estado;texto=$texto;partes=$padrao;modelo=(ChaveEstilo $texto);enviados=$ultimos;recebidos=$entradas;instancia=$cfg.instancia}
}


