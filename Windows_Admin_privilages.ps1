Get-LocalGroupMember -Group "Administrators"

$user = Read-Host "Enter username"

$answer = Read-Host "Remove admin access? (yes/no)"

if ($answer -eq "yes") {
    Remove-LocalGroupMember -Group "Administrators" -Member $user
}

Get-LocalGroupMember -Group "Administrators"

