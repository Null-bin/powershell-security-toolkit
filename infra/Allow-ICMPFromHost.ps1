#Requires -RunAsAdministrator
<#
.SYNOPSIS
  Libera ICMP (ping) de entrada somente a partir de hosts específicos (ex.: monitoração).
.EXAMPLE
  .\Allow-ICMPFromHost.ps1 -RemoteAddress 10.0.0.50
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string[]]$RemoteAddress
)

$name = 'Allow-ICMPv4-From-Monitoring'
Get-NetFirewallRule -Name $name -ErrorAction SilentlyContinue | Remove-NetFirewallRule
New-NetFirewallRule -Name $name -DisplayName $name -Direction Inbound -Protocol ICMPv4 -IcmpType 8 `
    -RemoteAddress $RemoteAddress -Action Allow -Profile Any | Out-Null
Write-Output "ICMP echo liberado para: $($RemoteAddress -join ', ')"
