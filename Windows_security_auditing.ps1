auditpol /get /category:*

$answer = Read-Host "Enable login auditing? (yes/no)"

if ($answer -eq "yes") {
    auditpol /set /subcategory:"Logon" /success:enable /failure:enable
}

auditpol /get /subcategory:"Logon"

