function Calendario([string]$arquivo,[int]$intervalo){
 $zip=[IO.Compression.ZipFile]::Open($arquivo,[IO.Compression.ZipArchiveMode]::Update)
 try{
 $entry=$zip.Entries|Where-Object FullName -like '*/definition.json'
 $reader=[IO.StreamReader]::new($entry.Open())
 try{$flow=$reader.ReadToEnd()|ConvertFrom-Json -AsHashtable -DateKind String}finally{$reader.Dispose()}
 $def=$flow.properties.definition
 $def.triggers.Recurrence.recurrence.schedule.hours=@($cfg.inicio..$cfg.fim|Where-Object {($_-$cfg.inicio)%$intervalo -eq 0}|ForEach-Object {[string]$_})
 if($def.actions.Contains('Drafts')){
 $def.actions.Inbox.inputs.parameters.top=300
 $params=$def.actions.Cada.actions.Pendente.actions.Criar.inputs.parameters
 $def.actions.Cada.actions.Original.inputs.from="@if(equals(items('Cada')?['origem'],'inbox'),body('Inbox')?['value'],body('SentItems')?['value'])"
 $params['draftMessage/To']="@if(equals(items('Cada')?['origem'],'inbox'),first(body('Original'))?['from'],first(body('Original'))?['toRecipients'])"
 $params.comment="@items('Cada')?['texto']"
 $params['draftMessage/Body']="@items('Cada')?['html']"
 $pend=$def.actions.Cada.actions.Pendente
 $pend.actions.Resultado.inputs.modelo="@items('Cada')?['modelo']"
 $pend.actions.Resultado.inputs.criadoEm="@utcNow()"
 if($pend.expression.and.Count -eq 1){
  $pend.expression.and+=@(@{equals=@("@and(not(empty(items('Cada')?['modelo'])),not(empty(items('Cada')?['texto'])),not(empty(items('Cada')?['html'])),endsWith(coalesce(items('Cada')?['texto'],''),'Att.,'))",$true)})
 }
 $def.actions.Ler.inputs.parameters.path='/'+$cfg.pasta+'/pedidos.bin'
 $def.actions.Cada.actions.Pendente.actions.Registrar.inputs.parameters.folderPath='/'+$cfg.pasta
 $def.actions.Cada.actions.Pendente.else.actions.Gravar.inputs.parameters.folderPath='/'+$cfg.pasta
 $hostRef=$def.actions.Cada.actions.Pendente.actions.Registrar.inputs.host
 $def.actions.Comprovante=@{type='OpenApiConnection';runAfter=@{Cada=@('Succeeded')};inputs=@{host=$hostRef;authentication="@parameters('"+'$authentication'+"')";parameters=@{folderPath='/'+$cfg.pasta;name=('ok-estilo2-'+$cfg.instancia+'-@{formatDateTime(utcNow(),''yyyyMMddHHmmss'')}.txt');body='OK'}}}
 }else{
 $def.actions.dados.inputs.instancia=$cfg.instancia
 $def.actions.arquivo.inputs.parameters.folderPath='/'+$cfg.pasta
 }
 $writer=$entry.Open()
 try{$writer.SetLength(0);$writer.Write([Text.Encoding]::UTF8.GetBytes(($flow|ConvertTo-Json -Depth 90 -Compress)))}finally{$writer.Dispose()}
 }finally{$zip.Dispose()}
}



