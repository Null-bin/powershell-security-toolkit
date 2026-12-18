#Requires -RunAsAdministrator
<#
.SYNOPSIS
  Golden Image 05 - Desativa protocolos legados e fortalece RDP/SMB/TLS.
.DESCRIPTION
  - SMBv1 desligado e assinatura SMB obrigatória
  - Somente NTLMv2 (LmCompatibilityLevel 5) e sem hash LM armazenado
  - LLMNR e WPAD desligados (vetores de relay/poisoning)
  - RDP: NLA obrigatório, Assistência Remota desligada (o RDP NÃO é habilitado aqui)
  - SCHANNEL: TLS 1.0/1.1 desligados e TLS 1.2 habilitado
.NOTES
  Reinicie após aplicar. Teste aplicações legadas antes de usar em produção.
#>
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'

function Write-RegistryDword($Path, $Name, $Value) {
    if (-not (Test-Path $Path)) { New-Item -Path $Path -Force | Out-Null }
    New-ItemProperty -Path $Path -Name $Name -Value $Value -PropertyType DWord -Force | Out-Null
}

# SMB
Set-SmbServerConfiguration -EnableSMB1Protocol $false -RequireSecuritySignature $true -Force
Set-SmbClientConfiguration -RequireSecuritySignature $true -Force
Disable-WindowsOptionalFeature -Online -FeatureName SMB1Protocol -NoRestart -ErrorAction SilentlyContinue | Out-Null

# NTLM / LM
$lsa = 'HKLM:\SYSTEM\CurrentControlSet\Control\Lsa'
Write-RegistryDword $lsa LmCompatibilityLevel 5
Write-RegistryDword $lsa NoLMHash 1

# LLMNR e WPAD
Write-RegistryDword 'HKLM:\SOFTWARE\Policies\Microsoft\Windows NT\DNSClient' EnableMulticast 0
Write-RegistryDword 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Internet Settings\WinHttp' DisableWpad 1

# RDP: endurece, mas não habilita
$ts = 'HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server'
Write-RegistryDword "$ts\WinStations\RDP-Tcp" UserAuthentication 1
Write-RegistryDword "$ts\WinStations\RDP-Tcp" MinEncryptionLevel 3
Write-RegistryDword $ts fAllowToGetHelp 0

# SCHANNEL
$base = 'HKLM:\SYSTEM\CurrentControlSet\Control\SecurityProviders\SCHANNEL\Protocols'
$protocols = @{ 'SSL 3.0' = $false; 'TLS 1.0' = $false; 'TLS 1.1' = $false; 'TLS 1.2' = $true }
foreach ($p in $protocols.Keys) {
    foreach ($side in 'Client', 'Server') {
        $key = "$base\$p\$side"
        Write-RegistryDword $key Enabled ([int]$protocols[$p])
        Write-RegistryDword $key DisabledByDefault ([int](-not $protocols[$p]))
    }
}
# .NET usar TLS do sistema (evita apps presos em TLS 1.0)
foreach ($net in 'HKLM:\SOFTWARE\Microsoft\.NETFramework\v4.0.30319', 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\.NETFramework\v4.0.30319') {
    Write-RegistryDword $net SchUseStrongCrypto 1
    Write-RegistryDword $net SystemDefaultTlsVersions 1
}

Write-Output 'Protocolos legados desativados. Reinicie o servidor para aplicar.'
