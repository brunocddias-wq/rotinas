$ErrorActionPreference='Stop'
. "$PSScriptRoot\Perfil.ps1"
$cfg=Get-Content "$PSScriptRoot\assistido.json" -Raw|ConvertFrom-Json
$pref=Preferencias $cfg.entrada $cfg
if((Read-Host 'Substituir prioridades? S/N') -eq 'S'){$pref|ConvertTo-Json|Set-Content "$PSScriptRoot\preferencias.json"}
