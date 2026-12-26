function Invoke-RestMethod { param([string]$Uri,[string]$Method,[object]$Body,[switch]$NoProxy,[string]$ContentType,[int]$TimeoutSec) return @{done_reason='stop';response='{"tipo":"revisar","indice":0}'} }
. "E:/Onedrive LG/OneDrive - LG INFORMATICA S.A/Documentos/Central Local/rotinas/Classificar.ps1"
$a = Classify @{body='O problema do acesso foi resolvido ontem.'; title='Entrega do relatorio mensal'; author='Usuario'; src='inbox'}
Write-Host "Cenario A tipo=$($a.tipo) (esperado: diferente de concluido)"
$b = Classify @{body='O relatorio mensal foi finalizado e entregue.'; title='Entrega do relatorio mensal'; author='Usuario'; src='inbox'}
Write-Host "Cenario B tipo=$($b.tipo) (esperado: concluido)"
