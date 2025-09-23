New-NetFirewallRule -DisplayName "Allow ICMP from <IP SERVER>" `
    -Direction Inbound `
    -Protocol ICMPv4 `
    -RemoteAddress <IP SERVER> `
    -Action Allow `

    -Profile Any
