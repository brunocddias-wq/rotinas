function Invoke-RestMethod { param([string]$Uri,[string]$Method,[object]$Body,[switch]$NoProxy,[string]$ContentType,[int]$TimeoutSec) return @{done_reason='stop';response='{"tipo":"revisar","indice":0}'} }

function HashId($s){$sha=[Security.Cryptography.SHA256]::Create();$bytes=$sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($s));(($bytes|ForEach-Object {$_.ToString('x2')}) -join '').Substring(0,24)}
function NormalizaTexto($s){
  if(-not $s){return ''}
  $n=([string]$s).Normalize([System.Text.NormalizationForm]::FormD)
  $n=$n -replace '\p{Mn}',''
  $n=$n.ToLowerInvariant()
  $n=$n -replace '[^a-z0-9]+',' '
  return $n.Trim()
}
function DemandaId($conv,$evidencia){ HashId ($conv+'|'+(NormalizaTexto $evidencia)) }

$conv='conv-email-duas-obrigacoes'
$relatorio='relat' + [char]0x00F3 + 'rio'

# (a) duas obrigacoes distintas na mesma conversa geram demandaId diferentes
$d1=DemandaId $conv 'enviar o relatorio mensal'
$d2=DemandaId $conv 'agendar a reuniao de alinhamento'
Write-Host "A demandaId1=$d1"
Write-Host "A demandaId2=$d2"
if($d1 -cne $d2){Write-Host "A PASSOU: obrigacoes distintas geram demandaId diferentes"}else{Write-Host "A FALHOU: obrigacoes distintas nao diferenciam";exit 1}

# (b) mesma obrigacao repetida, com diferenca de acento/caixa/espacos, gera o mesmo demandaId
$d3=DemandaId $conv ('Enviar o ' + $relatorio + ' Mensal!')
$d4=DemandaId $conv '  enviar   o relatorio mensal  '
Write-Host "B demandaId3=$d3"
Write-Host "B demandaId4=$d4"
if($d3 -ceq $d4){Write-Host "B PASSOU: mesma obrigacao normalizada gera mesmo demandaId"}else{Write-Host "B FALHOU: normalizacao nao estavel";exit 1}

# (c) mesma obrigacao na mesma conversa, em posicoes diferentes, gera mesmo demandaId
$d5=DemandaId $conv 'enviar o relatorio mensal'
$d6=DemandaId $conv 'resumo do relatorio mensal da semana'
Write-Host "C demandaId1=$d1"
Write-Host "C demandaId5=$d5"
Write-Host "C demandaId6=$d6"
if($d1 -ceq $d5){Write-Host "C PASSOU: mesma obrigacao na mesma conversa gera mesmo demandaId"}else{Write-Host "C FALHOU: obrigacao igual no mesmo conv deveria gerar mesmo demandaId";exit 1}
if($d1 -cne $d6){Write-Host "C2 PASSOU: obrigacao distinta na mesma conversa gera demandaId diferente"}else{Write-Host "C2 FALHOU: obrigacoes distintas no mesmo conv nao diferenciam";exit 1}

Write-Host "TesteCorrecao2: todos os cenarios passaram"
