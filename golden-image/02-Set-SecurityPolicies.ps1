#Requires -RunAsAdministrator
<#
.SYNOPSIS
  Golden Image 02 - Política de senha/bloqueio e Advanced Audit Policy.
.DESCRIPTION
  Senha: mínimo 14 caracteres, complexidade, bloqueio após 5 tentativas por 15 minutos.
  Auditoria: alinhada às recomendações da Microsoft/CIS para detecção, sem subcategorias
  ruidosas (File System, Registry, Handle Manipulation), que só fazem sentido com SACLs
  específicas.
.NOTES
  Em máquinas de domínio, a GPO do domínio sobrescreve a política local de senha.
#>
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$work = Join-Path $env:TEMP ("secpol-" + [guid]::NewGuid())
New-Item -ItemType Directory -Path $work | Out-Null
$cfg = Join-Path $work 'baseline.inf'

try {
    secedit /export /cfg $cfg /areas SECURITYPOLICY | Out-Null
    $content = Get-Content $cfg
    $content = $content -replace '^MinimumPasswordLength = .*', 'MinimumPasswordLength = 14' `
                        -replace '^PasswordComplexity = .*',   'PasswordComplexity = 1' `
                        -replace '^LockoutBadCount = .*',      'LockoutBadCount = 5'
    if ($content -notmatch '^LockoutDuration') { $content = $content -replace '^\[System Access\]', "[System Access]`r`nLockoutDuration = 15`r`nResetLockoutCount = 15" }
    # secedit exige UTF-16 LE (Unicode)
    $content | Set-Content -Path $cfg -Encoding Unicode
    secedit /configure /db (Join-Path $work 'baseline.sdb') /cfg $cfg /areas SECURITYPOLICY /quiet | Out-Null
    Write-Output 'Política de senha e bloqueio aplicada.'
}
finally {
    Remove-Item $work -Recurse -Force -ErrorAction SilentlyContinue
}

# Subcategoria -> @(sucesso, falha)
$audit = [ordered]@{
    'Credential Validation'             = @($true,  $true)
    'Kerberos Authentication Service'   = @($true,  $true)
    'Kerberos Service Ticket Operations'= @($true,  $true)
    'Logon'                             = @($true,  $true)
    'Logoff'                            = @($true,  $false)
    'Account Lockout'                   = @($false, $true)
    'Special Logon'                     = @($true,  $false)
    'Other Logon/Logoff Events'         = @($true,  $true)
    'User Account Management'           = @($true,  $true)
    'Security Group Management'         = @($true,  $true)
    'Computer Account Management'       = @($true,  $true)
    'Process Creation'                  = @($true,  $false)
    'Audit Policy Change'               = @($true,  $true)
    'Authentication Policy Change'      = @($true,  $false)
    'MPSSVC Rule-Level Policy Change'   = @($true,  $true)
    'Sensitive Privilege Use'           = @($true,  $true)
    'Security State Change'             = @($true,  $true)
    'Security System Extension'         = @($true,  $true)
    'System Integrity'                  = @($true,  $true)
    'Detailed File Share'               = @($false, $true)
    'File Share'                        = @($true,  $true)
    'Other Object Access Events'        = @($true,  $true)
    'Removable Storage'                 = @($true,  $true)
    'Directory Service Changes'         = @($true,  $false)  # efetivo apenas em DCs
}

foreach ($sub in $audit.Keys) {
    $s = if ($audit[$sub][0]) { 'enable' } else { 'disable' }
    $f = if ($audit[$sub][1]) { 'enable' } else { 'disable' }
    auditpol /set /subcategory:"$sub" /success:$s /failure:$f | Out-Null
    if ($LASTEXITCODE -ne 0) { Write-Warning "auditpol falhou para '$sub' (código $LASTEXITCODE)." }
}

# Garante que a Advanced Audit Policy prevaleça sobre a política legada
Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\Lsa' -Name SCENoApplyLegacyAuditPolicy -Value 1 -Type DWord
Write-Output 'Advanced Audit Policy aplicada.'
