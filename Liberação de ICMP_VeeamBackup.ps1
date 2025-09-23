New-NetFirewallRule -DisplayName "Allow ICMP from $VeeamServer" `
    -Direction Inbound `
    -Protocol ICMPv4 `
    -RemoteAddress $VeeamServer `
    -Action Allow `
    -Profile Any