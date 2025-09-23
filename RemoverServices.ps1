# 01-Remove-UnnecessaryServices.ps1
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
