#Requires -RunAsAdministrator
<#
.SYNOPSIS
  Golden Image 04 - Windows Firewall: bloqueio de entrada por padrão e logging.
.PARAMETER ManagementSubnets
  Redes de gerenciamento autorizadas a usar RDP e WinRM (ex.: '10.10.0.0/24').
  Sem esse parâmetro, RDP e WinRM ficam fechados.
#>
[CmdletBinding()]
param(
    [string[]]$ManagementSubnets = @()
)

$ErrorActionPreference = 'Stop'
$profiles = 'Domain', 'Private', 'Public'

Set-NetFirewallProfile -Profile $profiles -Enabled True `
    -DefaultInboundAction Block -DefaultOutboundAction Allow `
    -LogFileName '%systemroot%\system32\LogFiles\Firewall\pfirewall.log' `
    -LogMaxSizeKilobytes 16384 -LogAllowed True -LogBlocked True

# Regras legadas/abrangentes desligadas
foreach ($group in 'File and Printer Sharing', 'Network Discovery', 'Remote Desktop', 'Windows Remote Management', 'Windows Management Instrumentation (WMI)') {
    Get-NetFirewallRule -DisplayGroup $group -ErrorAction SilentlyContinue | Disable-NetFirewallRule
}
Get-NetFirewallRule -DisplayGroup 'Core Networking' -ErrorAction SilentlyContinue | Enable-NetFirewallRule

# Acesso administrativo somente a partir das redes de gerenciamento
if ($ManagementSubnets.Count -gt 0) {
    $rules = @(
        @{ Name = 'MGMT-RDP-In';   Port = 3389 },
        @{ Name = 'MGMT-WinRM-HTTPS-In'; Port = 5986 }
    )
    foreach ($r in $rules) {
        Get-NetFirewallRule -Name $r.Name -ErrorAction SilentlyContinue | Remove-NetFirewallRule
        New-NetFirewallRule -Name $r.Name -DisplayName $r.Name -Direction Inbound -Protocol TCP `
            -LocalPort $r.Port -RemoteAddress $ManagementSubnets -Action Allow -Profile Domain, Private | Out-Null
    }
    Write-Output "RDP e WinRM (HTTPS) liberados apenas para: $($ManagementSubnets -join ', ')"
} else {
    Write-Warning 'Nenhuma rede de gerenciamento informada: RDP e WinRM permanecem bloqueados.'
}

Write-Output 'Firewall configurado.'
