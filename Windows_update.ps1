#First open powershell in admin mode and run below command
Install-Module PSWindowsUpdate -Force


#Now we can update windows with this script.
Import-Module PSWindowsUpdate

Get-WindowsUpdate

$answer = Read-Host "Install available updates? (yes/no)"

if ($answer -eq "yes") {
    Install-WindowsUpdate -AcceptAll -IgnoreReboot
}

#This will update all other software as well
winget upgrade

$answer = Read-Host "Update all software? (yes/no)"

if ($answer -eq "yes") {
    winget upgrade --all
}

