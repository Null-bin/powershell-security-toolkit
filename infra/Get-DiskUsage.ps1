<#
.SYNOPSIS
  Uso de disco (volumes fixos) de um ou mais servidores, na tela ou em CSV.
.EXAMPLE
  .\Get-DiskUsage.ps1
.EXAMPLE
  .\Get-DiskUsage.ps1 -ComputerName SRV01, SRV02 -CsvPath \\fileserver\relatorios\discos.csv
#>
[CmdletBinding()]
param(
    [string[]]$ComputerName = @($env:COMPUTERNAME),
    [string]$CsvPath,
    [int]$WarnPercent = 85
)

$collect = {
    Get-CimInstance Win32_LogicalDisk -Filter 'DriveType = 3' | ForEach-Object {
        $total = [math]::Round($_.Size / 1GB, 2)
        $free  = [math]::Round($_.FreeSpace / 1GB, 2)
        $used  = [math]::Round($total - $free, 2)
        [pscustomobject]@{
            Hostname    = $env:COMPUTERNAME
            Unidade     = $_.DeviceID
            Volume      = $_.VolumeName
            TotalGB     = $total
            LivreGB     = $free
            UsadoGB     = $used
            UsoPercent  = if ($total -eq 0) { 0 } else { [math]::Round($used / $total * 100, 1) }
            DataColeta  = (Get-Date).ToString('yyyy-MM-dd HH:mm')
        }
    }
}

$results = foreach ($computer in $ComputerName) {
    try {
        if ($computer -in @($env:COMPUTERNAME, 'localhost', '.')) { & $collect }
        else { Invoke-Command -ComputerName $computer -ScriptBlock $collect -ErrorAction Stop | Select-Object * -ExcludeProperty PSComputerName, RunspaceId, PSShowComputerName }
    } catch {
        Write-Warning "Falha ao coletar de ${computer}: $($_.Exception.Message)"
    }
}

foreach ($r in $results | Where-Object UsoPercent -ge $WarnPercent) {
    Write-Warning "$($r.Hostname) $($r.Unidade) com $($r.UsoPercent)% de uso."
}

if ($CsvPath) {
    $results | Export-Csv -Path $CsvPath -Append -NoTypeInformation -Encoding UTF8
    Write-Output "Resultados gravados em $CsvPath"
} else {
    $results | Format-Table -AutoSize
}
