Get-WmiObject Win32_LogicalDisk -Filter "DriveType = 3" | ForEach-Object {
    $total = [math]::Round($_.Size / 1GB, 2)
    $livre = [math]::Round($_.FreeSpace / 1GB, 2)
    $usado = [math]::Round($total - $livre, 2)
    $porcentagem = if ($total -eq 0) { 0 } else { [math]::Round(($usado / $total) * 100, 2) }

    [PSCustomObject]@{
        'Hostname'           = $env:COMPUTERNAME
        'Letra da Unidade'   = $_.DeviceID
        'Nome do Volume'     = $_.VolumeName
        'Tamanho Total (GB)' = $total
        'Espaço Livre (GB)'  = $livre
        'Espaço Usado (GB)'  = $usado
        'Uso (%)'            = "$porcentagem %"
        'Data Coleta'        = (Get-Date).ToString("yyyy-MM-dd HH:mm")
    }
} | Format-Table -AutoSize
