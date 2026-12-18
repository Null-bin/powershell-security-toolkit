#Requires -RunAsAdministrator
<#
.SYNOPSIS
  Golden Image 01 - Desabilita serviços desnecessários (reduz a superfície de ataque).
.NOTES
  Revise a lista para o seu cenário (ex.: SNMP pode ser necessário para monitoração).
  Suporta -WhatIf.
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [string[]]$Services = @(
        'Fax', 'XblGameSave', 'XblAuthManager', 'RemoteRegistry', 'MapsBroker', 'WMPNetworkSvc',
        'RetailDemo', 'DiagTrack', 'dmwappushservice', 'WerSvc', 'SNMP', 'SSDPSRV', 'upnphost'
    )
)

foreach ($name in $Services) {
    $svc = Get-Service -Name $name -ErrorAction SilentlyContinue
    if (-not $svc) { Write-Verbose "Serviço $name não existe neste sistema."; continue }

    if ($PSCmdlet.ShouldProcess($name, 'Parar e desabilitar')) {
        if ($svc.Status -ne 'Stopped') { Stop-Service -Name $name -Force -ErrorAction Continue }
        Set-Service -Name $name -StartupType Disabled
        Write-Output "Serviço $name desabilitado."
    }
}
