<# Created by: Null.bin
.SYNOPSIS
  Triagem pós-incidente em Windows.

.DESCRIPTION
  Coleta indicadores de:
   - Força bruta RDP/SMB
   - Acesso a shares administrativos
   - Tamper/hijack em System32 (sethc/utilman/osk)
   - Acesso/extração do SAM e deleção de shadow copies
   - Limpeza de logs
   - Ransomware (extensões e comandos comuns)
   - Serviços/Tarefas/Grupos privilegiados

.PARAMETER Hours
  Janela em horas (padrão: 72)

.PARAMETER OutDir
  Pasta de saída (padrão: .\IR-Report-<timestamp>)
#>

[CmdletBinding()]
param(
  [int]$Hours = 72,
  [string]$OutDir
)

function New-OutputDir {
  if (-not $script:OutPath) {
    $script:OutPath = if ($OutDir) { $OutDir } else { Join-Path -Path (Get-Location) -ChildPath ("IR-Report-" + (Get-Date -Format "yyyyMMdd-HHmmss")) }
    New-Item -ItemType Directory -Path $script:OutPath -Force | Out-Null
  }
}

function Export-Table {
  param($Data, $Name)
  if ($Data) { $Data | Export-Csv -NoTypeInformation -Path (Join-Path $script:OutPath "$Name.csv") -Encoding UTF8 }
}

$ErrorActionPreference = 'SilentlyContinue'
New-OutputDir
$startTime = (Get-Date).AddHours(-1 * $Hours)

Write-Host ">> Coletando evidências desde $startTime ..."
# -------------------------------------------------------------------
#  A. BRUTE FORCE / RDP / SMB
# -------------------------------------------------------------------
function Get-BruteforceIndicators {
  $filter4625 = @{
    LogName = 'Security'
    Id      = 4625    # Failed logon
    StartTime = $startTime
  }
  $failed = Get-WinEvent -FilterHashtable $filter4625 -ErrorAction SilentlyContinue |
    ForEach-Object {
      $xml = [xml]$_.ToXml()
      [pscustomobject]@{
        TimeCreated = $_.TimeCreated
        TargetUser  = ($xml.Event.EventData.Data | Where-Object {$_.Name -eq 'TargetUserName'}).'#text'
        IpAddress   = ($xml.Event.EventData.Data | Where-Object {$_.Name -eq 'IpAddress'}).'#text'
        LogonType   = ($xml.Event.EventData.Data | Where-Object {$_.Name -eq 'LogonType'}).'#text'
        Status      = ($xml.Event.EventData.Data | Where-Object {$_.Name -eq 'Status'}).'#text'
        SubStatus   = ($xml.Event.EventData.Data | Where-Object {$_.Name -eq 'SubStatus'}).'#text'
      }
    }

  $filter4624 = @{
    LogName = 'Security'
    Id      = 4624    # Successful logon
    StartTime = $startTime
  }
  $success = Get-WinEvent -FilterHashtable $filter4624 -ErrorAction SilentlyContinue |
    ForEach-Object {
      $xml = [xml]$_.ToXml()
      [pscustomobject]@{
        TimeCreated = $_.TimeCreated
        TargetUser  = ($xml.Event.EventData.Data | Where-Object {$_.Name -eq 'TargetUserName'}).'#text'
        IpAddress   = ($xml.Event.EventData.Data | Where-Object {$_.Name -eq 'IpAddress'}).'#text'
        LogonType   = ($xml.Event.EventData.Data | Where-Object {$_.Name -eq 'LogonType'}).'#text'
        Elevated    = ($xml.Event.EventData.Data | Where-Object {$_.Name -eq 'ElevatedToken'}).'#text'
      }
    }

  Export-Table $failed  "A1_FailedLogons_4625"
  Export-Table $success "A2_SuccessLogons_4624"

  # Top origens de falha (possível brute force)
  $topFail = $failed | Where-Object { $_.IpAddress -and $_.IpAddress -ne '-' } |
    Group-Object IpAddress | Sort-Object Count -Descending | Select-Object -First 20
  Export-Table $topFail "A3_TopFailedByIP"
}
Get-BruteforceIndicators

# -------------------------------------------------------------------
#  B. FILE SHARE / ADMIN SHARES (ADMIN$, C$, IPC$)
# -------------------------------------------------------------------
function Get-AdminShareAccess {
  # 5140 = A network share object was accessed
  # 5145 = Detailed File Share (se habilitado)
  $f1 = Get-WinEvent -FilterHashtable @{LogName='Security'; Id=5140; StartTime=$startTime} -ErrorAction SilentlyContinue |
    Where-Object { $_.Message -match 'ADMIN\$|C\$|IPC\$' }

  $f2 = Get-WinEvent -FilterHashtable @{LogName='Security'; Id=5145; StartTime=$startTime} -ErrorAction SilentlyContinue |
    Where-Object { $_.Message -match 'ADMIN\$|C\$|IPC\$' }

  Export-Table ($f1 | Select TimeCreated, Id, ProviderName, Message) "B1_ShareAccess_5140"
  Export-Table ($f2 | Select TimeCreated, Id, ProviderName, Message) "B2_ShareAccessDetailed_5145"
}
Get-AdminShareAccess

# -------------------------------------------------------------------
#  C. SYSTEM32 TAMPER / ACCESSIBILITY HIJACK
# -------------------------------------------------------------------
function Get-AccessibilityHijack {
  $targets = @('sethc.exe','utilman.exe','osk.exe','magnify.exe','narrator.exe','display-switch.exe','atbroker.exe')
  $rows = foreach ($t in $targets) {
    $p = Join-Path $env:WINDIR ("System32\"+$t)
    if (Test-Path $p) {
      $sig = Get-AuthenticodeSignature $p
      $fi  = Get-Item $p
      [pscustomobject]@{
        File = $t
        Path = $p
        Exists = $true
        Size  = $fi.Length
        LastWriteTime = $fi.LastWriteTime
        SignatureStatus = $sig.Status
        Signer = $sig.SignerCertificate.Subject
      }
    } else {
      [pscustomobject]@{ File=$t; Path=$p; Exists=$false; Size=$null; LastWriteTime=$null; SignatureStatus='Missing'; Signer=$null }
    }
  }
  Export-Table $rows "C1_AccessibilityFiles_Status"

  # IFEO debuggers (Image File Execution Options) — indicador clássico de hijack
  $ifeoKey = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options'
  $ifeo = foreach ($t in $targets) {
    $k = Join-Path $ifeoKey $t
    if (Test-Path $k) {
      $dbg = (Get-ItemProperty -Path $k -ErrorAction SilentlyContinue).Debugger
      if ($dbg) { [pscustomobject]@{ Image=$t; IFEO_Debugger=$dbg } }
    }
  }
  Export-Table $ifeo "C2_IFEO_Debugger_Overrides"

  # Alterações recentes em System32 na janela analisada
  $changed = Get-ChildItem "$env:WINDIR\System32" -Recurse -ErrorAction SilentlyContinue |
             Where-Object { $_.LastWriteTime -ge $startTime } |
             Select-Object FullName, Length, LastWriteTime
  Export-Table $changed "C3_System32_RecentWrites"
}
Get-AccessibilityHijack

# -------------------------------------------------------------------
#  D. SAM ACCESS / SHADOW COPY / LOG CLEAR
# -------------------------------------------------------------------
function Get-SAMandLogTamper {
  $samPaths = @("\Windows\System32\config\SAM","\Windows\System32\config\SYSTEM","\Windows\System32\config\SECURITY")

  # 4663 (Object Access) – requer auditoria habilitada; ainda assim tentamos
  $e4663 = Get-WinEvent -FilterHashtable @{LogName='Security'; Id=4663; StartTime=$startTime} -ErrorAction SilentlyContinue |
           Where-Object { $samPaths | ForEach-Object { $_ } | ForEach-Object { $_ -and ($_.ToLower() -as [string]) } ; $_.Message -match 'config\\SAM|config\\SYSTEM|config\\SECURITY' }
  Export-Table ($e4663 | Select TimeCreated, Id, Message) "D1_ObjectAccess_4663_SAM"

  # 1102 = Audit log cleared (Security)
  $e1102 = Get-WinEvent -FilterHashtable @{LogName='Security'; Id=1102; StartTime=$startTime} -ErrorAction SilentlyContinue
  Export-Table ($e1102 | Select TimeCreated, Id, Message) "D2_AuditLogCleared_1102"

  # 104 = The System log was cleared
  $sys104 = Get-WinEvent -FilterHashtable @{LogName='System'; Id=104; StartTime=$startTime} -ErrorAction SilentlyContinue
  Export-Table ($sys104 | Select TimeCreated, Id, Message) "D3_SystemLogCleared_104"

  # Comandos suspeitos (Sysmon EID 1 ou, se não houver, Security 4688 quando habilitado)
  $procEvents = @()
  try {
    $procEvents = Get-WinEvent -FilterHashtable @{LogName='Microsoft-Windows-Sysmon/Operational'; Id=1; StartTime=$startTime} -ErrorAction Stop
  } catch {}

  if (-not $procEvents) {
    try { $procEvents = Get-WinEvent -FilterHashtable @{LogName='Security'; Id=4688; StartTime=$startTime} -ErrorAction SilentlyContinue } catch {}
  }

  $patterns = @(
    'reg(\.exe)?\s+save\s+HKLM\\SAM',
    'reg(\.exe)?\s+save\s+HKLM\\SYSTEM',
    'copy\s+.+\\System32\\config\\SAM',
    'ntdsutil',
    'vssadmin(\.exe)?\s+delete\s+shadows',
    'wbadmin(\.exe)?\s+delete\s+catalog',
    'wevtutil(\.exe)?\s+cl',
    'cipher(\.exe)?\s+/w'
  )

  $sus = foreach ($ev in $procEvents) {
    $msg = $ev.Message
    if ($patterns | Where-Object { $msg -match $_ }) {
      [pscustomobject]@{ TimeCreated=$ev.TimeCreated; Provider=$ev.ProviderName; Message=$msg }
    }
  }
  Export-Table $sus "D4_SuspiciousProcessCommands"
}
Get-SAMandLogTamper

# -------------------------------------------------------------------
#  E. RANSOMWARE SIGNALS
# -------------------------------------------------------------------
function Get-RansomIndicators {
  # extensões comuns (lista resumida — ajuste conforme cenário)
  $exts = @('.locked','.encrypted','.enc','.crypt','.cry','.lock','.pay','.payt','.lol','.dark','.nop','.lockbit','.blackcat','.royal','.play')
  $recentFiles = Get-ChildItem -Path $env:SystemDrive\ -Recurse -ErrorAction SilentlyContinue -File |
                 Where-Object { $_.LastWriteTime -ge $startTime }
  $susExt = $recentFiles | Where-Object { $exts -contains $_.Extension.ToLower() } |
            Select FullName, Length, LastWriteTime
  Export-Table $susExt "E1_RecentFiles_SuspiciousExtensions"

  # VSS deletions já mapeadas em D4 (vssadmin/wbadmin). Aqui só consolidamos contagem:
  $d4 = Import-Csv (Join-Path $script:OutPath "D4_SuspiciousProcessCommands.csv") -ErrorAction SilentlyContinue
  if ($d4) {
    $vss = $d4 | Where-Object { $_.Message -match 'vssadmin|wbadmin' }
    Export-Table ($vss | Group-Object Message | Sort-Object Count -Descending) "E2_VSS_Delete_Counts"
  }
}
Get-RansomIndicators

# -------------------------------------------------------------------
#  F. PERSISTÊNCIA: SERVIÇOS, TAREFAS, GRUPOS
# -------------------------------------------------------------------
function Get-PersistenceChanges {
  # 7045 Service Installed (System)
  $svcInstalled = Get-WinEvent -FilterHashtable @{LogName='System'; Id=7045; StartTime=$startTime} -ErrorAction SilentlyContinue
  Export-Table ($svcInstalled | Select TimeCreated, Id, Message) "F1_ServiceInstalled_7045"

  # 4697 Service Installed (Security)
  $svcSec = Get-WinEvent -FilterHashtable @{LogName='Security'; Id=4697; StartTime=$startTime} -ErrorAction SilentlyContinue
  Export-Table ($svcSec | Select TimeCreated, Id, Message) "F2_ServiceInstalled_4697"

  # 4698/4702 Scheduled Tasks (create/updated)
  $tskCreate = Get-WinEvent -FilterHashtable @{LogName='Security'; Id=4698; StartTime=$startTime} -ErrorAction SilentlyContinue
  $tskUpdate = Get-WinEvent -FilterHashtable @{LogName='Security'; Id=4702; StartTime=$startTime} -ErrorAction SilentlyContinue
  Export-Table ($tskCreate | Select TimeCreated, Id, Message) "F3_ScheduledTaskCreated_4698"
  Export-Table ($tskUpdate | Select TimeCreated, Id, Message) "F4_ScheduledTaskUpdated_4702"

  # Grupos privilegiados – 4672 Special Privs; 4732 Adicionado a grupo local (Administrators)
  $sp = Get-WinEvent -FilterHashtable @{LogName='Security'; Id=4672; StartTime=$startTime} -ErrorAction SilentlyContinue
  Export-Table ($sp | Select TimeCreated, Id, Message) "F5_SpecialPrivileges_4672"

  $addAdmin = Get-WinEvent -FilterHashtable @{LogName='Security'; Id=4732; StartTime=$startTime} -ErrorAction SilentlyContinue |
              Where-Object { $_.Message -match 'Administrators' }
  Export-Table ($addAdmin | Select TimeCreated, Id, Message) "F6_AddedToAdministrators_4732"
}
Get-PersistenceChanges

# -------------------------------------------------------------------
#  G. RESUMO
# -------------------------------------------------------------------
$summary = @"
IR Quick Check — Resumo
Janela: últimas $Hours horas
Saída:  $script:OutPath

Arquivos gerados (CSV):
 - A1_FailedLogons_4625.csv
 - A2_SuccessLogons_4624.csv
 - A3_TopFailedByIP.csv
 - B1_ShareAccess_5140.csv
 - B2_ShareAccessDetailed_5145.csv
 - C1_AccessibilityFiles_Status.csv
 - C2_IFEO_Debugger_Overrides.csv
 - C3_System32_RecentWrites.csv
 - D1_ObjectAccess_4663_SAM.csv
 - D2_AuditLogCleared_1102.csv
 - D3_SystemLogCleared_104.csv
 - D4_SuspiciousProcessCommands.csv
 - E1_RecentFiles_SuspiciousExtensions.csv
 - E2_VSS_Delete_Counts.csv
 - F1_ServiceInstalled_7045.csv
 - F2_ServiceInstalled_4697.csv
 - F3_ScheduledTaskCreated_4698.csv
 - F4_ScheduledTaskUpdated_4702.csv
 - F5_SpecialPrivileges_4672.csv
 - F6_AddedToAdministrators_4732.csv
"@
$summary | Set-Content (Join-Path $script:OutPath "SUMMARY.txt") -Encoding UTF8

Write-Host ">> Concluído. Relatórios em: $script:OutPath"
