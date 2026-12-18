#Requires -RunAsAdministrator
<#
.SYNOPSIS
  Golden Image 03 - Telemetria para detecção: Sysmon, linha de comando em 4688 e
  logging de PowerShell.
.PARAMETER SysmonConfigPath
  Caminho de uma configuração do Sysmon revisada (ex.: SwiftOnSecurity ou
  olafhartong/sysmon-modular). Sem ela o Sysmon não é instalado.
.NOTES
  O binário do Sysmon é baixado da Microsoft e só é executado se a assinatura
  Authenticode for válida e emitida pela Microsoft.
#>
[CmdletBinding()]
param(
    [string]$SysmonConfigPath,
    [int]$SecurityLogMaxSizeMB = 1024
)

$ErrorActionPreference = 'Stop'

# 1. Sysmon
if ($SysmonConfigPath) {
    if (-not (Test-Path $SysmonConfigPath)) { throw "Configuração do Sysmon não encontrada: $SysmonConfigPath" }
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    $tmp  = Join-Path $env:TEMP ("sysmon-" + [guid]::NewGuid())
    $zip  = "$tmp.zip"
    try {
        Invoke-WebRequest -Uri 'https://download.sysinternals.com/files/Sysmon.zip' -OutFile $zip -UseBasicParsing
        Expand-Archive -Path $zip -DestinationPath $tmp -Force
        $exe = Join-Path $tmp 'Sysmon64.exe'
        $sig = Get-AuthenticodeSignature $exe
        if ($sig.Status -ne 'Valid' -or $sig.SignerCertificate.Subject -notmatch 'O=Microsoft Corporation') {
            throw "Assinatura inválida no Sysmon64.exe ($($sig.Status)). Abortando."
        }
        if (Get-Service -Name Sysmon64 -ErrorAction SilentlyContinue) {
            & $exe -c $SysmonConfigPath | Out-Null   # atualiza a configuração
        } else {
            & $exe -accepteula -i $SysmonConfigPath | Out-Null
        }
        Write-Output 'Sysmon instalado/atualizado.'
    }
    finally {
        Remove-Item $zip, $tmp -Recurse -Force -ErrorAction SilentlyContinue
    }
} else {
    Write-Warning 'Sysmon ignorado: informe -SysmonConfigPath com uma configuração revisada.'
}

# 2. Linha de comando nos eventos 4688 (Process Creation)
$audit = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System\Audit'
New-Item -Path $audit -Force | Out-Null
Set-ItemProperty -Path $audit -Name ProcessCreationIncludeCmdLine_Enabled -Value 1 -Type DWord
auditpol /set /subcategory:"Process Creation" /success:enable | Out-Null

# 3. PowerShell: Script Block Logging (4104) e Module Logging
$ps = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\PowerShell'
New-Item -Path "$ps\ScriptBlockLogging" -Force | Out-Null
Set-ItemProperty -Path "$ps\ScriptBlockLogging" -Name EnableScriptBlockLogging -Value 1 -Type DWord
New-Item -Path "$ps\ModuleLogging\ModuleNames" -Force | Out-Null
Set-ItemProperty -Path "$ps\ModuleLogging" -Name EnableModuleLogging -Value 1 -Type DWord
Set-ItemProperty -Path "$ps\ModuleLogging\ModuleNames" -Name '*' -Value '*'

# 4. Tamanho do log de Segurança (o padrão de 20 MB sobrescreve evidências em horas)
wevtutil sl Security /ms:($SecurityLogMaxSizeMB * 1MB) | Out-Null
wevtutil sl 'Microsoft-Windows-PowerShell/Operational' /ms:(256MB) | Out-Null

Write-Output 'Logging de detecção habilitado.'
