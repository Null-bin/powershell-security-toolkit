# 🛡️ PowerShell Security Toolkit (Windows)

[![ci](https://github.com/Null-bin/powershell-security-toolkit/actions/workflows/ci.yml/badge.svg)](https://github.com/Null-bin/powershell-security-toolkit/actions/workflows/ci.yml)
![PowerShell](https://img.shields.io/badge/PowerShell-5.1%2B-5391FE?logo=powershell&logoColor=white)
![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)

Scripts autorais para **hardening de Golden Image**, **resposta a incidentes** e **auditoria de Active Directory** em ambientes Windows.

## 📦 Estrutura

| Pasta | Script | Função |
|---|---|---|
| `golden-image/` | `01-Remove-UnnecessaryServices.ps1` | Desabilita serviços desnecessários (suporta `-WhatIf`) |
| | `02-Set-SecurityPolicies.ps1` | Senha (14+ caracteres, complexidade, bloqueio) e **Advanced Audit Policy** sem subcategorias ruidosas |
| | `03-Enable-Logging.ps1` | **Sysmon** (com validação da assinatura Authenticode), linha de comando no 4688, Script Block/Module Logging e logs maiores |
| | `04-Set-Firewall.ps1` | Entrada bloqueada por padrão, logging, RDP/WinRM **só a partir das redes de gerenciamento** |
| | `05-Disable-LegacyProtocols.ps1` | SMBv1 desligado e assinatura SMB obrigatória, só NTLMv2, LLMNR/WPAD desligados, NLA no RDP, TLS 1.0/1.1 desligados |
| `incident-response/` | `Invoke-IRQuickCheck.ps1` | **Triagem pós-incidente** (somente leitura): brute force, admin shares, sticky keys/IFEO hijack, acesso ao SAM, limpeza de logs, deleção de shadow copies, ransomware, serviços e tarefas criados → CSVs + resumo |
| | `Enable-IRAuditPolicy.ps1` | Liga a auditoria mínima que a triagem precisa em hosts sem baseline |
| `active-directory/` | `Invoke-ADAuditReport.ps1` | Relatório HTML de eventos críticos dos DCs: usuários, grupos, computadores, mudanças no diretório e LDAP sem assinatura (2889) |
| `infra/` | `Get-DiskUsage.ps1` | Uso de disco local ou remoto, com alerta por limite e export CSV |
| | `Allow-ICMPFromHost.ps1` | Libera ping apenas para hosts de monitoração |
| | `Allow-VeeamAgentPorts.ps1` | Libera as portas do agente Veeam apenas para o servidor de backup |

## ▶️ Golden Image

Em uma VM limpa e atualizada, abra o PowerShell **como administrador**:

```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
.\golden-image\01-Remove-UnnecessaryServices.ps1 -WhatIf   # revise antes
.\golden-image\01-Remove-UnnecessaryServices.ps1
.\golden-image\02-Set-SecurityPolicies.ps1
.\golden-image\03-Enable-Logging.ps1 -SysmonConfigPath .\sysmonconfig.xml
.\golden-image\04-Set-Firewall.ps1 -ManagementSubnets 10.10.0.0/24
.\golden-image\05-Disable-LegacyProtocols.ps1
Restart-Computer
```

Valide com `auditpol /get /category:*`, `Get-NetFirewallProfile` e `Get-SmbServerConfiguration`. Depois generalize com `sysprep`.

> Para a configuração do Sysmon, use uma base mantida pela comunidade, como [SwiftOnSecurity/sysmon-config](https://github.com/SwiftOnSecurity/sysmon-config) ou [olafhartong/sysmon-modular](https://github.com/olafhartong/sysmon-modular).

## 🚨 Resposta a incidentes

```powershell
.\incident-response\Invoke-IRQuickCheck.ps1 -Hours 72 -OutDir E:\IR\HOST01
```

O script não altera o host. Grave a saída em mídia externa ou share de evidências e preserve a cadeia de custódia.

## 📚 Scripts de auditoria do Microsoft 365

Os relatórios de auditoria do M365/Entra ID que eu uso no dia a dia (admin activity, DLP, PIM, mailbox, SharePoint e Teams) são do excelente projeto **[admindroid-community/powershell-scripts](https://github.com/admindroid-community/powershell-scripts)** (o365reports.com). Use-os direto da fonte original, que é mantida e atualizada pelos autores.

## ⚠️ Aviso

Teste em homologação antes de aplicar em produção. Hardening pode quebrar aplicações legadas, como SMBv1, NTLMv1 e TLS 1.0.

## Licença

[MIT](LICENSE)
