#Requires -RunAsAdministrator
<#
.SYNOPSIS
  Libera, apenas para o servidor Veeam, as portas usadas na instalação remota
  e no tráfego de backup do agente.
.EXAMPLE
  .\Allow-VeeamAgentPorts.ps1 -VeeamServer 10.0.0.20
.NOTES
  Confira as portas na documentação da sua versão do Veeam (Used Ports).
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string[]]$VeeamServer
)

$rules = @(
    @{ Name = 'Veeam-RPC-135';            Protocol = 'TCP'; Port = '135' },
    @{ Name = 'Veeam-SMB-445';            Protocol = 'TCP'; Port = '445' },
    @{ Name = 'Veeam-NetBIOS-139';        Protocol = 'TCP'; Port = '139' },
    @{ Name = 'Veeam-NetBIOS-NS-137';     Protocol = 'UDP'; Port = '137' },
    @{ Name = 'Veeam-NetBIOS-DGM-138';    Protocol = 'UDP'; Port = '138' },
    @{ Name = 'Veeam-Agent-Control-10006';Protocol = 'TCP'; Port = '10006' },
    @{ Name = 'Veeam-Data-2500-5000';     Protocol = 'TCP'; Port = '2500-5000' }
)

foreach ($r in $rules) {
    Get-NetFirewallRule -Name $r.Name -ErrorAction SilentlyContinue | Remove-NetFirewallRule
    New-NetFirewallRule -Name $r.Name -DisplayName $r.Name -Direction Inbound -Protocol $r.Protocol `
        -LocalPort $r.Port -RemoteAddress $VeeamServer -Action Allow | Out-Null
    Write-Output "Regra $($r.Name) criada (origem: $($VeeamServer -join ', '))."
}
