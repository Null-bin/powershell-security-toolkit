# Definir IP do servidor Veeam
$VeeamServer = "<IP_DO_SERVIDOR_VEEAM>"

# Abrir portas de instalação remota (RPC, SMB, NetBIOS)
New-NetFirewallRule -DisplayName "Veeam RPC (135)" -Direction Inbound -Protocol TCP -LocalPort 135 -RemoteAddress $VeeamServer -Action Allow
New-NetFirewallRule -DisplayName "Veeam SMB (445)" -Direction Inbound -Protocol TCP -LocalPort 445 -RemoteAddress $VeeamServer -Action Allow
New-NetFirewallRule -DisplayName "Veeam NetBIOS (139)" -Direction Inbound -Protocol TCP -LocalPort 139 -RemoteAddress $VeeamServer -Action Allow
New-NetFirewallRule -DisplayName "Veeam NetBIOS Name Service (137)" -Direction Inbound -Protocol UDP -LocalPort 137 -RemoteAddress $VeeamServer -Action Allow
New-NetFirewallRule -DisplayName "Veeam NetBIOS Datagram (138)" -Direction Inbound -Protocol UDP -LocalPort 138 -RemoteAddress $VeeamServer -Action Allow

# Abrir porta de controle do agente (10006)
New-NetFirewallRule -DisplayName "Veeam Agent Control (10006)" -Direction Inbound -Protocol TCP -LocalPort 10006 -RemoteAddress $VeeamServer -Action Allow

# Abrir faixa de portas para tráfego de dados de backup (2500–5000)
New-NetFirewallRule -DisplayName "Veeam Backup Data Ports" -Direction Inbound -Protocol TCP -LocalPort 2500-5000 -RemoteAddress $VeeamServer -Action Allow
