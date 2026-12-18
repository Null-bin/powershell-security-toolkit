#Requires -RunAsAdministrator
<#
.SYNOPSIS
  Prepara um host para investigação: liga a auditoria mínima que o
  Invoke-IRQuickCheck.ps1 precisa (logons, compartilhamentos, processos com
  linha de comando, PowerShell 4104) e aumenta o log de Segurança.
.NOTES
  Use em hosts sem baseline. Na Golden Image, prefira 02-Set-SecurityPolicies.ps1
  e 03-Enable-Logging.ps1.
#>
[CmdletBinding()]
param([int]$SecurityLogMaxSizeMB = 1024)

$subcategories = @{
    'Logon'                      = 'enable', 'enable'
    'Logoff'                     = 'enable', 'disable'
    'Account Lockout'            = 'disable', 'enable'
    'Special Logon'              = 'enable', 'disable'
    'Credential Validation'      = 'enable', 'enable'
    'Process Creation'           = 'enable', 'disable'
    'File Share'                 = 'enable', 'enable'
    'Detailed File Share'        = 'disable', 'enable'
    'Other Object Access Events' = 'enable', 'enable'
    'Security Group Management'  = 'enable', 'enable'
    'User Account Management'    = 'enable', 'enable'
    'Security System Extension'  = 'enable', 'enable'
    'System Integrity'           = 'enable', 'enable'
    'Audit Policy Change'        = 'enable', 'enable'
}
foreach ($s in $subcategories.Keys) {
    auditpol /set /subcategory:"$s" /success:$($subcategories[$s][0]) /failure:$($subcategories[$s][1]) | Out-Null
    if ($LASTEXITCODE -ne 0) { Write-Warning "auditpol falhou para '$s'." }
}

$audit = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System\Audit'
New-Item -Path $audit -Force | Out-Null
Set-ItemProperty -Path $audit -Name ProcessCreationIncludeCmdLine_Enabled -Value 1 -Type DWord

$sbl = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\PowerShell\ScriptBlockLogging'
New-Item -Path $sbl -Force | Out-Null
Set-ItemProperty -Path $sbl -Name EnableScriptBlockLogging -Value 1 -Type DWord

wevtutil sl Security /ms:($SecurityLogMaxSizeMB * 1MB) | Out-Null
Write-Output 'Auditoria para resposta a incidentes habilitada.'
