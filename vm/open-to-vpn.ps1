# Opens Zammad at http://192.168.20.202:8081 for lab VPN clients (172.16.3.0/24) only.
# Undo: netsh interface portproxy delete v4tov4 listenaddress=192.168.20.202 listenport=8081; Remove-NetFirewallRule -DisplayName 'Zammad (VPN clients only)'
$ErrorActionPreference = 'Stop'
$name = 'Zammad (VPN clients only)'
if (Get-NetTCPConnection -State Listen -LocalPort 8081 -ErrorAction SilentlyContinue) { throw 'port 8081 is already in use on Windows' }
if (-not (Get-NetFirewallRule -DisplayName $name -ErrorAction SilentlyContinue)) {
  New-NetFirewallRule -DisplayName $name -Direction Inbound -Protocol TCP -LocalAddress 192.168.20.202 -LocalPort 8081 -RemoteAddress 172.16.3.0/24 -Action Allow | Out-Null
}
netsh interface portproxy add v4tov4 listenaddress=192.168.20.202 listenport=8081 connectaddress=192.168.252.10 connectport=8081 | Out-Null
Start-Sleep 1
Get-NetFirewallProfile | ForEach-Object { "firewall $($_.Name): on=$($_.Enabled) default inbound=$($_.DefaultInboundAction)" }
"rule allows from: " + (Get-NetFirewallRule -DisplayName $name | Get-NetFirewallAddressFilter).RemoteAddress
"other rules that open 8081: " + @(Get-NetFirewallPortFilter -Protocol TCP | Where-Object { $_.LocalPort -contains '8081' } | Get-NetFirewallRule | Where-Object { $_.DisplayName -ne $name -and $_.Enabled -eq 'True' }).Count
netsh interface portproxy show v4tov4 | Select-String '8081'
