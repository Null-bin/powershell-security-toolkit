# Lista de servidores
$servidores = @("SERVER1", "SERVER2")  # Edite com os nomes reais

# Caminho da planilha compartilhada
$caminhoCSV = "\\pc-teste\compartilhamento\info_discos.csv"

foreach ($srv in $servidores) {
    try {
        Invoke-Command -ComputerName $srv -ScriptBlock {
            $hostname = $env:COMPUTERNAME

            Get-WmiObject Win32_LogicalDisk -Filter "DriveType = 3" | ForEach-Object {
                $total = [math]::Round($_.Size / 1GB, 2)
                $livre = [math]::Round($_.FreeSpace / 1GB, 2)
                $usado = [math]::Round($total - $livre, 2)
                $porcentagem = if ($total -eq 0) { 0 } else { [math]::Round(($usado / $total) * 100, 2) }

                [PSCustomObject]@{
                    'Hostname'           = $hostname
                    'Letra da Unidade'   = $_.DeviceID
                    'Nome do Volume'     = $_.VolumeName
                    'Tamanho Total (GB)' = $total
                    'Espaço Livre (GB)'  = $livre
                    'Espaço Usado (GB)'  = $usado
                    'Uso (%)'            = "$porcentagem %"
                    'Data Coleta'        = (Get-Date).ToString("yyyy-MM-dd HH:mm")
                }
            }
        } | Export-Csv -Path $caminhoCSV -Append -NoTypeInformation -Encoding UTF8

        Write-Host "Dados coletados de $srv com sucesso." -ForegroundColor Green

    } catch {
        Write-Host "Erro ao conectar com $srv: $_" -ForegroundColor Red
    }
}
