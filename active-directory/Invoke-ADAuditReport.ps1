#Requires -Version 5.1
<#
.SYNOPSIS
  Active Directory Audit Report - Eventos críticos de DCs.
.DESCRIPTION
  Coleta contagem de eventos por categoria e gera relatório HTML.
#>

param(
    [string[]]$DomainControllers = @((Get-ADDomainController -Filter * -ErrorAction SilentlyContinue).HostName),
    [int]$Hours = 24,
    [string]$OutputPath = (Join-Path (Get-Location) ("AD_Audit_Report_{0}.html" -f (Get-Date -Format 'yyyyMMdd_HHmmss'))),
    [switch]$Open
)

if (-not $DomainControllers) { throw 'Informe -DomainControllers (ou instale o módulo ActiveDirectory para descoberta automática).' }

$eventMap = @{
    "User Management" = @{
        "User Creation"             = 4720
        "User Deletion"             = 4726
        "User Modification"         = 4738
        "User Enabled"              = 4722
        "User Disabled"             = 4725
        "User Password Set"         = 4724
        "User Password Change"      = 4723
        "Locked out Users"          = 4740
        "Unlocked Users"            = 4767
    }
    "Group Management" = @{
        "Security Group Creation"       = 4731
        "Security Group Deletion"       = 4734
        "Distribution Group Creation"   = 4744
        "Distribution Group Deletion"   = 4747
        "Member Added To Security Group" = 4732
        "Member Removed From Security Group" = 4733
        "Member Added To Distribution Group" = 4745
        "Member Removed From Distribution Group" = 4746
    }
    "Computer Management" = @{
        "Computer Creation"     = 4741
        "Computer Deletion"     = 4743
        "Computer Modification" = 4742
    }
    "Directory Service Changes" = @{
        # 5136/5137/5141 cobrem qualquer objeto do AD (inclusive GPOs);
        # exigem a subcategoria "Directory Service Changes" e SACL nos objetos
        "Object Modified (5136)" = 5136
        "Object Created (5137)"  = 5137
        "Object Deleted (5141)"  = 5141
    }
    "Domain Policy Changes" = @{
        "Domain Policy Changes" = 4739
    }
    "LDAP Auditing" = @{
        # Fica no log "Directory Service", não no Security
        "Unsecure LDAP Binds (Directory Service log)" = 2889
    }
}

$results = @()
$startTime = (Get-Date).AddHours(-$Hours)

function Get-EventCount {
    param (
        [string]$ComputerName,
        [int[]]$EventIDs,
        [datetime]$StartTime,
        [string]$LogName = "Security"
    )
    try {
        $filter = @{
            LogName = $LogName
            Id = $EventIDs
            StartTime = $StartTime
        }
        return @(Get-WinEvent -ComputerName $ComputerName -FilterHashtable $filter -ErrorAction Stop).Count
    } catch [System.Exception] {
        # "No events were found" não é erro: significa zero ocorrências
        if ($_.FullyQualifiedErrorId -like 'NoMatchingEventsFound*') { return 0 }
        Write-Warning "Erro em ${ComputerName} para IDs $($EventIDs -join ','): $($_.Exception.Message)"
        return $null
    }
}

foreach ($dc in $DomainControllers) {
    foreach ($category in $eventMap.Keys) {
        foreach ($eventName in $eventMap[$category].Keys) {
            $eventIDs = $eventMap[$category][$eventName]
            $log = if ($eventIDs -contains 2889) { "Directory Service" } else { "Security" }
            $count = Get-EventCount -ComputerName $dc -EventIDs $eventIDs -StartTime $startTime -LogName $log

            $results += [PSCustomObject]@{
                DC        = $dc
                Category  = $category
                Event     = $eventName
                Count     = $count
            }
        }
    }
}

# ============ HTML Report ==============
$timestamp = Get-Date -Format "yyyy-MM-dd HH:mm"

$style = @"
<style>
body { font-family: Arial; }
h1 { color: #003366; }
table { border-collapse: collapse; width: 100%; }
th, td { border: 1px solid #ccc; padding: 6px; }
th { background-color: #003366; color: #fff; }
tr:nth-child(even) {background-color: #f2f2f2;}
</style>
"@

$html = $results |
    Sort-Object Category, Event |
    ConvertTo-Html -Title "AD Audit Report - $timestamp" -Head $style -PreContent "<h1>AD Audit Summary Report</h1><h3>Gerado: $timestamp (últimas $Hours horas)</h3>" -PostContent "<footer>Count vazio = falha ao consultar o DC (veja os avisos no console).</footer>" |
    Out-String

$html | Out-File $OutputPath -Encoding UTF8

Write-Output "Relatório gerado: $OutputPath"
if ($Open) { Start-Process $OutputPath }
