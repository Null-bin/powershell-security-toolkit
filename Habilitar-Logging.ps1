# 03-Enable-Logging.ps1
# Instalar Sysmon com config segura
$url = "https://download.sysinternals.com/files/Sysmon.zip"
$dest = "$env:TEMP\Sysmon.zip"
Invoke-WebRequest $url -OutFile $dest
Expand-Archive $dest -DestinationPath "$env:TEMP\Sysmon" -Force
Start-Process -FilePath "$env:TEMP\Sysmon\Sysmon64.exe" -ArgumentList "-accepteula -i sysmonconfig.xml" -Wait
Remove-Item $dest       
Remove-Item "$env:TEMP\Sysmon" -Recurse -Force
# Habilitar Advanced Audit Policy (alguns exemplos essenciais)
auditpol /set /subcategory:"Logon" /success:enable /failure:enable      
auditpol /set /subcategory:"Logoff" /success:enable /failure:disable
auditpol /set /subcategory:"Account Lockout" /success:enable /failure:enable
auditpol /set /subcategory:"Special Logon" /success:enable /failure:enable
auditpol /set /subcategory:"File Share" /success:enable /failure:enable
auditpol /set /subcategory:"Detailed File Share" /success:enable /failure:enable
auditpol /set /subcategory:"File System" /success:enable /failure:enable
auditpol /set /subcategory:"Filtering Platform Connection" /success:enable /failure:enable
auditpol /set /subcategory:"Other Object Access Events" /success:enable /failure:enable
auditpol /set /subcategory:"Security System Extension" /success:enable /failure:enable
auditpol /set /subcategory:"System Integrity" /success:enable /failure:enable
auditpol /set /subcategory:"Audit Policy Change" /success:enable /failure:enable       
