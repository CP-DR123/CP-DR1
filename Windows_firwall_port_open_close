$port = Read-Host "Enter port number"

Write-Host "1. Open Port"
Write-Host "2. Close Port"

$choice = Read-Host "Enter choice"

$rule = "Port_$port"

if ($choice -eq "1") {
    New-NetFirewallRule -DisplayName $rule -Direction Inbound -Protocol TCP -LocalPort $port -Action Allow
    Write-Host "Port $port opened"
}
elseif ($choice -eq "2") {
    Get-NetFirewallRule -DisplayName $rule -ErrorAction SilentlyContinue | Remove-NetFirewallRule
    Write-Host "Port $port rule removed"
}

Get-NetFirewallRule | Where-Object DisplayName -like "Port_*"

