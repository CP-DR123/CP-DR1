net accounts

$answer = Read-Host "Set account lockout policy? (yes/no)"

if ($answer -eq "yes") {
    net accounts /lockoutthreshold:5
    net accounts /lockoutduration:15
    net accounts /lockoutwindow:15
}

net accounts

