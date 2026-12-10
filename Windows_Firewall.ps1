# This enable firewall for all users
Set-NetFirewallProfile -Profile Domain,Private,Public -Enabled True

# this shows current firewall status
Get-NetFirewallProfile |
	Select-Object Name, Enabled
Write-Host "Firewall enabled."

