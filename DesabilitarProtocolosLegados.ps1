# 05-Disable-LegacyProtocols.ps1
# SMBv1
Set-SmbServerConfiguration -EnableSMB1Protocol $false -Force
Disable-WindowsOptionalFeature -Online -FeatureName SMB1Protocol -NoRestart

# NTLMv1
New-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Control\Lsa" -Name LmCompatibilityLevel -Value 5 -PropertyType DWORD -Force

# RDP – exigir NLA
Set-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server\WinStations\RDP-Tcp" -Name "UserAuthentication" -Value 1
Set-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server" -Name "fAllowToGetHelp" -Value 0
Set-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server" -Name "fDenyTSConnections" -Value 0
# Desabilitar TLS 1.0 e 1.1, habilitar TLS 1.2 e 1.3
$protocols = @("TLS 1.0", "TLS 1.1",
                "TLS 1.2", "TLS 1.3")   
$protocolsToDisable = @("TLS 1.0", "TLS 1.1")
foreach ($protocol in $protocols) {
    $protocolKey = "HKLM:\SYSTEM\CurrentControlSet\Control\SecurityProviders\SCHANNEL\Protocols\$protocol"
    if (-not (Test-Path $protocolKey)) {
        New-Item -Path $protocolKey -Force | Out-Null
    }
    # Client
    $clientKey = "$protocolKey\Client"
    if (-not (Test-Path $clientKey)) {
        New-Item -Path $clientKey -Force | Out-Null
    }
    if ($protocolsToDisable -contains $protocol) {
        New-ItemProperty -Path $clientKey -Name "Enabled" -Value 0 -PropertyType DWORD -Force | Out-Null
        New-ItemProperty -Path $clientKey -Name "DisabledByDefault" -Value 1 -PropertyType DWORD -Force | Out-Null
    } else {
        New-ItemProperty -Path $clientKey -Name "Enabled" -Value 1 -PropertyType DWORD -Force | Out-Null
        New-ItemProperty -Path $clientKey -Name "DisabledByDefault" -Value 0 -PropertyType DWORD -Force | Out-Null
    }
    # Server
    $serverKey = "$protocolKey\Server"
    if (-not (Test-Path $serverKey)) {
        New-Item -Path $serverKey -Force | Out-Null
    }
    if ($protocolsToDisable -contains $protocol) {
        New-ItemProperty -Path $serverKey -Name "Enabled" -Value 0 -PropertyType DWORD -Force | Out-Null
        New-ItemProperty -Path $serverKey -Name "DisabledByDefault" -Value 1 -PropertyType DWORD -Force | Out-Null
    } else {
        New-ItemProperty -Path $serverKey -Name "Enabled" -Value 1 -PropertyType DWORD -Force | Out-Null
        New-ItemProperty -Path $serverKey -Name "DisabledByDefault" -Value 0 -PropertyType DWORD -Force | Out-Null
    }
}

# Recomendado reiniciar o servidor para aplicar mudanças.
Write-Host "Recomendado reiniciar o servidor para aplicar mudanças."
# --- IGNORE ---
# Recomendado configurar o Windows Defender para logging avançado.
# Recomendado configurar o Windows Firewall para logging avançado.

# --- IGNORE ---