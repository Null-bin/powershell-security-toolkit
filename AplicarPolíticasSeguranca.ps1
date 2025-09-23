# 02-Apply-SecurityPolicies.ps1
# Password Policy
secedit /export /cfg baseline.cfg
(gc baseline.cfg) -replace 'MinimumPasswordLength = .*','MinimumPasswordLength = 14' | Out-File baseline.cfg
(gc baseline.cfg) -replace 'PasswordComplexity = .*','PasswordComplexity = 1' | Out-File baseline.cfg
(gc baseline.cfg) -replace 'LockoutBadCount = .*','LockoutBadCount = 5' | Out-File baseline.cfg
secedit /configure /db baseline.sdb /cfg baseline.cfg /areas SECURITYPOLICY

# Audit Policy — exemplos
auditpol /set /subcategory:"Logon" /success:enable /failure:enable
auditpol /set /subcategory:"Account Lockout" /success:enable /failure:enable
auditpol /set /subcategory:"Privilege Use" /success:disable /failure:enable
auditpol /set /subcategory:"System Integrity" /success:enable /failure:enable
auditpol /set /subcategory:"Process Creation" /success:enable /failure:disable
auditpol /set /subcategory:"File System" /success:enable /failure:enable           
auditpol /set /subcategory:"Registry" /success:enable /failure:enable
auditpol /set /subcategory:"Authentication Policy Change" /success:enable /failure:enable   
auditpol /set /subcategory:"Authorization Policy Change" /success:enable /failure:enable
auditpol /set /subcategory:"Security System Extension" /success:enable /failure:enable      
auditpol /set /subcategory:"Other Object Access Events" /success:enable /failure:enable
auditpol /set /subcategory:"Audit Policy Change" /success:enable /failure:enable        
auditpol /set /subcategory:"Filtering Platform Connection" /success:enable /failure:enable
auditpol /set /subcategory:"Filtering Platform Packet Drop" /success:enable /failure:enable
auditpol /set /subcategory:"Detailed File Share" /success:enable /failure:enable
auditpol /set /subcategory:"File Share" /success:enable /failure:enable
auditpol /set /subcategory:"Handle Manipulation" /success:enable /failure:enable
auditpol /set /subcategory:"Kernel Object" /success:enable /failure:enable
auditpol /set /subcategory:"DPAPI Activity" /success:enable /failure:enable
auditpol /set /subcategory:"Credential Validation" /success:enable /failure:enable
auditpol /set /subcategory:"Special Logon" /success:enable /failure:enable
auditpol /set /subcategory:"User Account Management" /success:enable /failure:enable        
auditpol /set /subcategory:"Security Group Management" /success:enable /failure:enable
auditpol /set /subcategory:"Computer Account Management" /success:enable /failure:enable
auditpol /set /subcategory:"Distribution Group Management" /success:enable /failure:enable
auditpol /set /subcategory:"Application Group Management" /success:enable /failure:enable
auditpol /set /subcategory:"Directory Service Access" /success:enable /failure:enable
auditpol /set /subcategory:"Directory Service Changes" /success:enable /failure:enable
auditpol /set /subcategory:"Account Management" /success:enable /failure:enable
auditpol /set /subcategory:"Logoff" /success:enable /failure:disable
auditpol /set /subcategory:"Other Logon/Logoff Events" /success:enable
auditpol /set /subcategory:"Network Policy Server" /success:enable /failure:enable
auditpol /set /subcategory:"MPSSVC Rule-Level Policy Change" /success:enable    
auditpol /set /subcategory:"MPSSVC Policy Change" /success:enable /failure:enable
auditpol /set /subcategory:"User Rights Assignment" /success:enable /failure:enable
auditpol /set /subcategory:"Security State Change" /success:enable /failure:enable
auditpol /set /subcategory:"System" /success:enable /failure:enable
auditpol /set /subcategory:"Time Service" /success:enable /failure:enable
auditpol /set /subcategory:"Authentication Policy Change" /success:enable /failure:enable
auditpol /set /subcategory:"Authorization Policy Change" /success:enable /failure:enable
auditpol /set /subcategory:"Security System Extension" /success:enable /failure:enable
auditpol /set /subcategory:"System Integrity" /success:enable /failure:enable
auditpol /set /subcategory:"Audit Policy Change" /success:enable /failure:enable
auditpol /set /subcategory:"User Account Management" /success:enable /failure:enable
auditpol /set /subcategory:"Computer Account Management" /success:enable /failure:enable
auditpol /set /subcategory:"Security Group Management" /success:enable /failure:enable
auditpol /set /subcategory:"Distribution Group Management" /success:enable /failure:enable
auditpol /set /subcategory:"Application Group Management" /success:enable /failure:enable
auditpol /set /subcategory:"Directory Service Access" /success:enable /failure:enable
auditpol /set /subcategory:"Directory Service Changes" /success:enable /failure:enable
auditpol /set /subcategory:"Account Lockout" /success:enable /failure:enable
auditpol /set /subcategory:"Logon" /success:enable /failure:enable
auditpol /set /subcategory:"Logoff" /success:enable /failure:disable
auditpol /set /subcategory:"Special Logon" /success:enable /failure:enable
auditpol /set /subcategory:"Other Logon/Logoff Events" /success:enable
auditpol /set /subcategory:"Network Policy Server" /success:enable /failure:enable
auditpol /set /subcategory:"MPSSVC Rule-Level Policy Change" /success:enable
auditpol /set /subcategory:"MPSSVC Policy Change" /success:enable /failure:enable
auditpol /set /subcategory:"User Rights Assignment" /success:enable /failure:enable
auditpol /set /subcategory:"Security State Change" /success:enable /failure:enable
auditpol /set /subcategory:"System" /success:enable /failure:enable 
auditpol /set /subcategory:"Time Service" /success:enable /failure:enable
# Recomendado instalar Sysmon com uma config saneada (SwiftOnSecurity ou Olaf Hartong).
# Recomendado configurar o Windows Defender para logging avançado.  
# Recomendado configurar o Windows Firewall para logging avançado.
# --- IGNORE ---    
# 03-Remove-UnnecessaryServices.ps1
# Executar em PowerShell elevado
$servicesToDisable = @(
    "Fax",
    "XblGameSave",
    "RemoteRegistry",
    "MapsBroker",
    "WMPNetworkSvc",
    "RetailDemo",
    "DiagTrack", # Telemetria
    "dmwappushservice",
    "WerSvc", # Windows Error Reporting
    "SNMP", # se não usar
    "SSDPSRV",
    "upnphost"
)
foreach ($svc in $servicesToDisable) {
    if (Get-Service -Name $svc -ErrorAction SilentlyContinue) {
        Set-Service -Name $svc -StartupType Disabled -ErrorAction SilentlyContinue
        Stop-Service -Name $svc -Force -ErrorAction SilentlyContinue
        Write-Host "Serviço $svc desabilitado."
    }
}       
# --- IGNORE ---
# 04-Remove-UnnecessaryFeatures.ps1
# Executar em PowerShell elevado    
$featuresToRemove = @(
    "XPSViewer",
    "WorkFolders-Client",
    "WindowsMediaPlayer",
    "Windows-Identity-Foundation",
    "WCF-Services45",               
    "WCF-HTTP-Activation45",
    "WCF-TCP-PortSharing45",
    "WCF-Pipe-Activation45",
    "WCF-MSMQ-Activation45",
    "SimpleTCP",
    "Printing-Foundation-Features",
    "Printing-PrintToPDFServices-Features",
    "Printing-XPSServices-Features",
    "Print-Server",
    "Print-Mgmt-Console",
    "Print-InternetPrinting-Client",
    "PowerShell-ISE",
    "MediaPlayback",
    "Internet-Explorer-Optional-amd64",
    "InkAndHandwritingServices",
    "HostGuardian",
    "FS-SMB1",
    "FS-Data-Deduplication",
    "Containers-DisposableClientVM",
    "Client-DeviceLockdown",
    "AppLocker",
    "AppServer-Client-Licensing",
    "AppServer-Remote-Desktop-Services",
    "AppServer-RDS-Server",
    "AppServer-RDS-Connection-Broker",
    "AppServer-RDS-Web-Access",
    "AppServer-RDS-Licensing",
    "AppServer-RDS-Virtualization",
    "AppServer-RDS-Gateway",
    "AD-Domain-Services",
    "ADLDS",
    "WDS",
    "TelnetClient",
    "TFTP",
    "SNMP-Service",
    "SimpleTCP",
    "RemoteAccess",
    "RAS",
    "Printing-Foundation-Features",
    "Print-Server",
    "Print-Mgmt-Console",
    "Print-InternetPrinting-Client",
    "PeerDist",
    "LPR-PortMonitor",
    "Internet-Explorer-Optional-amd64",
    "Holographic",
    "Fax",
    "Embedded-Mode",
    "EFS",
    "DDC",
    "Containers-DisposableClientVM",
    "Client-DeviceLockdown",
    "BitLocker-DrivePreparationTool",
    "AppLocker",
    "AppServer-Client-Licensing",
    "AppServer-Remote-Desktop-Services",
    "AppServer-RDS-Server", 
    "AppServer-RDS-Connection-Broker",
    "AppServer-RDS-Web-Access",
    "AppServer-RDS-Licensing",
    "AppServer-RDS-Virtualization",
    "AppServer-RDS-Gateway",
    "WDS",  
    "TelnetClient",
    "TFTP",
    "SNMP-Service",                 
    "RemoteAccess",
    "RAS",
    "LPR-PortMonitor",
    "InkAndHandwritingServices",
    "HostGuardian",
    "FS-SMB1",
    "FS-Data-Deduplication",
    "DHCP",
    "DDC",
    "BitLocker-DrivePreparationTool"
)
foreach ($feature in $featuresToRemove) {                   
    if (Get-WindowsOptionalFeature -Online -FeatureName $feature -ErrorAction SilentlyContinue) {
        Disable-WindowsOptionalFeature -Online -FeatureName $feature -NoRestart -ErrorAction SilentlyContinue
        Write-Host "Feature $feature removida."
    }
}                                                   
