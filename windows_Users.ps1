
Get-LocalUser

$user = Read-Host "Enter the username we need to manage"

$account = Get-LocalUser -Name $user -ErrorAction SilentlyContinue
if (-not $account) {
	Write-Host "No users found."
	exit
}

$currentUser = [System.Security.Principal.WindowsIdentity]::GetCurrent().User.Value
if ($account.SID.Value -eq $currentUser) {
	Write-Host "This is our own account. No changes made."
	exit
}

$choice = Read-Host "Enter R to retain, D to disable, or X to remove"
if ($choice -eq "R") {
	Write-Host "User retained."
}
elseif ($choice -eq "D") {
	Disable-LocalUser -Name $user
	Write-Host "User disabled."
}
elseif ($choice -eq "X") {
	$confirm = Read-Host "Type YES to permanently remove this user"
	if ($confirm -ceq "YES") {
    	Remove-LocalUser -Name $user
    	Write-Host "User removed."
	}
}
else {
	Write-Host "There are no changes done."
}

