function Normalizar([string]$s){
 ($s.Normalize([Text.NormalizationForm]::FormD).ToLowerInvariant() -replace '\p{Mn}','' -replace '[^\p{L}\d]+',' ').Trim()
}
function Aproximado([string]$a,[string]$b){
 if($b.Contains($a)){return $true}
 if($a.Length -lt 4 -or [Math]::Abs($a.Length-$b.Length) -gt 1){return $false}
 if($a.Length -gt $b.Length){$a,$b=$b,$a}
 $i=0
 while($i -lt $a.Length -and $a[$i] -eq $b[$i]){$i++}
 if($a.Length -lt $b.Length){return $a.Substring($i) -eq $b.Substring($i+1)}
 if($a.Substring($i+1) -eq $b.Substring($i+1)){return $true}
 return ($i+1 -lt $a.Length -and $a[$i] -eq $b[$i+1] -and $a[$i+1] -eq $b[$i] -and $a.Substring($i+2) -eq $b.Substring($i+2))
}
function Combina($query,$full){
 $q=Normalizar $query
 $parts=(Normalizar $full) -split ' '
 if($q.Length -lt 3){return $false}
 foreach($word in ($q -split ' ')){
 $hit=$false
 foreach($part in $parts){if(Aproximado $word $part){$hit=$true;break}}
 if(!$hit){return $false}
 }
 return $true
}
function Resolver($config,$nomes){
 $out=@{}
 foreach($q in $config.pessoas){
 $c=@($nomes|Where-Object {Combina $q $_})
 $exact=@($c|Where-Object {(Normalizar $_) -eq (Normalizar $q)})
 if($exact.Count -eq 1){$c=$exact}
 if($c.Count -eq 1){$out[$c[0]]=$true}
 else{Write-Warning "Filtro '$q' com $($c.Count) resultados. Use Prioridades.bat para revisar."}
 }
 return $out
}
function Peso($x,$cfg,$resolved){
 if($x.remetente -and $resolved.ContainsKey([string]$x.remetente)){return 0}
 if($cfg.pastas -contains $x.pasta){return 1}
 return 2
}
function Preferencias($entrada,$anterior){
 $names=@(Get-ChildItem $entrada -Filter 'msg-*.json' -ErrorAction SilentlyContinue|Sort-Object Name -Descending|Select-Object -First 5|ForEach-Object {$b=Get-Content $_.FullName -Raw|ConvertFrom-Json -DateKind String;@($b.teams.author)+@($b.inbox.author)+@($b.sentitems.author)}|Where-Object {$_}|Sort-Object -Unique)
 Write-Host 'Prioridade de análise. As demais mensagens continuam na fila.'
 Write-Host '1 Caixa de entrada    2 Enviados    3 Teams    0 Sem preferência'
 do{$p=Read-Host 'Escolha uma ou mais opções separadas por vírgulas [0]'}until(!$p -or $p -match '^(0|[123](\s*,\s*[123])*)$')
 $folders=@(foreach($v in ($p -split ',')){if($v -and [int]$v){@('inbox','sentitems','teams')[[int]$v-1]}})
 while($true){
 $busca=Read-Host 'Outra prioridade por nome de pasta ou origem (entrada, enviados, Teams). Enter para seguir'
 if(!$busca){break}
 $map=@{'Caixa de entrada Outlook'='inbox';'Itens enviados Outlook'='sentitems';'Conversas Teams'='teams'}
 $opts=@($map.Keys|Where-Object {Combina $busca $_})
 if(!$opts.Count){Write-Host 'Sem correspondência. Só estão disponíveis as três origens coletadas.';continue}
 for($i=0;$i -lt $opts.Count;$i++){Write-Host "$($i+1) $($opts[$i])"}
 $r=Read-Host 'Número ou Enter para repetir'
 if($r -match '^[1-3]$' -and [int]$r -le $opts.Count){$folders+=$map[$opts[[int]$r-1]]}
 }
 if(!$names.Count){Write-Host 'Sem coleta ainda. Os nomes serão comparados após a primeira sincronização. Depois, rode Prioridades.bat para conferir os resultados.'}
 $people=@()
 while($true){
 $q=Read-Host 'Pessoa do Teams ou remetente do Outlook (parte do nome, mínimo 3 letras). Enter para concluir'
 if(!$q){break}
 if((Normalizar $q).Length -lt 3 -or $q.Length -gt 80){continue}
 $hits=@($names|Where-Object {Combina $q $_})
 if(!$hits.Count){Write-Host 'Nome pendente até aparecer nas mensagens coletadas.';$people+=$q;continue}
 for($i=0;$i -lt $hits.Count;$i++){Write-Host "$($i+1) - $($hits[$i])"}
 $choice=Read-Host 'Número da pessoa ou Enter para buscar novamente'
 if($choice -match '^\d{1,4}$' -and [int]$choice -ge 1 -and [int]$choice -le $hits.Count){$people+=$hits[[int]$choice-1]}
 }
 [ordered]@{pastas=$folders;pessoas=@($people|Sort-Object -Unique);intervalo=$anterior.intervalo}
}

