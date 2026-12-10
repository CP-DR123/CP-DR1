$keep    = @()
$newpass = '6767Rizz@Skibidi:)'

Write-Host "type the names from the readme, separated by spaces"
$admins = @((Read-Host "authorized admins") -split '[\s,;]+' | Where-Object { $_ })
$users  = @((Read-Host "authorized users") -split '[\s,;]+' | Where-Object { $_ })

if (-not ($admins + $users)) {
  Write-Host "no names entered, stopping so nothing gets deleted"
  exit
}

$me = $env:USERNAME
$builtin = @('Administrator','Guest','DefaultAccount','WDAGUtilityAccount','krbtgt')
$isdc = ((Get-CimInstance Win32_ComputerSystem).DomainRole -ge 4)
$pw = ConvertTo-SecureString $newpass -AsPlainText -Force
Write-Host "running as $me, that account wont be touched"
if ($isdc) { Write-Host "this is a domain controller, using AD for users" }
Write-Host "--- users"
$bk = "C:\backup_" + (Get-Date -Format HHmmss)
New-Item -ItemType Directory -Path $bk -Force | Out-Null
secedit /export /cfg "$bk\secpol.cfg" | Out-Null
net user | Out-File "$bk\users.txt"
net localgroup Administrators | Out-File "$bk\admins.txt"
Get-Service | Select-Object Name,Status,StartType | Export-Csv "$bk\services.csv" -NoTypeInformation
Write-Host "backup saved in $bk"
if ($isdc) {
  Import-Module ActiveDirectory
  $all = Get-ADUser -Filter * | Select-Object -ExpandProperty SamAccountName
} else {
  $all = Get-LocalUser | Select-Object -ExpandProperty Name
}
foreach ($u in $all) {
  if ($u -eq $me -or $builtin -contains $u) { continue }
  if (($admins + $users) -notcontains $u) {
    Write-Host "deleting $u (not in readme)"
    if ($isdc) { Remove-ADUser -Identity $u -Confirm:$false } else { Remove-LocalUser -Name $u }
  }
}
foreach ($u in $admins + $users) {
  if ($all -notcontains $u) { Write-Host "WARNING: $u is in the readme but doesnt exist" }
}
if ($isdc) {
  $adminGroups = @('Domain Admins','Enterprise Admins','Schema Admins','Administrators')
  foreach ($g in $adminGroups) {
    foreach ($m in (Get-ADGroupMember $g | Where-Object objectClass -eq 'user')) {
      $n = $m.SamAccountName
      if ($n -eq $me -or $builtin -contains $n) { continue }
      if ($admins -notcontains $n) {
        Write-Host "removing $n from $g"
        Remove-ADGroupMember $g -Members $n -Confirm:$false
      }
    }
  }
  foreach ($u in $admins) {
    if ($all -contains $u) { Add-ADGroupMember 'Domain Admins' -Members $u }
  }
} else {
  $adm = (net localgroup Administrators) | Where-Object { $_ -and $_ -notmatch '^(Alias|Comment|Members|---|The command)' }
  foreach ($m in $adm) {
    $n = $m.Trim().Split('\')[-1]
    if ($n -eq $me -or $builtin -contains $n -or $all -notcontains $n) { continue }
    if ($admins -notcontains $n) {
      Write-Host "removing $n from administrators"
      net localgroup Administrators $n /delete | Out-Null
    }
  }
  foreach ($u in $admins) {
    if ($all -contains $u) { net localgroup Administrators $u /add | Out-Null }
  }
}
Write-Host "--- passwords"
foreach ($u in $all) {
  if ($u -eq $me -or $builtin -contains $u) { continue }
  if (($admins + $users) -notcontains $u) { continue }
  if ($isdc) {
    Set-ADAccountPassword -Identity $u -Reset -NewPassword $pw
    Set-ADUser -Identity $u -PasswordNeverExpires $false -PasswordNotRequired $false -CannotChangePassword $false
  } else {
    Set-LocalUser -Name $u -Password $pw -PasswordNeverExpires $false -UserMayChangePassword $true
  }
}
if ($isdc) { Disable-ADAccount -Identity Guest } else { Disable-LocalUser -Name Guest }
Write-Host "--- password policy"
if ($isdc) {
  Set-ADDefaultDomainPasswordPolicy -Identity (Get-ADDomain).DistinguishedName `
    -MinPasswordLength 10 -MaxPasswordAge 30.00:00:00 -MinPasswordAge 7.00:00:00 `
    -PasswordHistoryCount 24 -ComplexityEnabled $true -ReversibleEncryptionEnabled $false `
    -LockoutThreshold 3 -LockoutDuration 00:30:00 -LockoutObservationWindow 00:30:00
} else {
  net accounts /minpwlen:10 /maxpwage:30 /minpwage:7 /uniquepw:24 /lockoutthreshold:3 /lockoutduration:30 /lockoutwindow:30
  secedit /export /cfg C:\sec.cfg | Out-Null
  (Get-Content C:\sec.cfg) -replace 'PasswordComplexity = 0','PasswordComplexity = 1' -replace 'ClearTextPassword = 1','ClearTextPassword = 0' | Set-Content C:\sec.cfg -Encoding Unicode
  secedit /configure /db C:\Windows\security\local.sdb /cfg C:\sec.cfg /areas SECURITYPOLICY | Out-Null
  Remove-Item C:\sec.cfg
}
Write-Host "--- firewall"
Set-NetFirewallProfile -Profile Domain,Private,Public -Enabled True -DefaultInboundAction Block -DefaultOutboundAction Allow
if ($keep -contains 'TermService') { Enable-NetFirewallRule -DisplayGroup 'Remote Desktop' }
if ($keep -contains 'W3SVC') { New-NetFirewallRule -DisplayName 'web' -Direction Inbound -Protocol TCP -LocalPort 80,443 -Action Allow | Out-Null }
if ($keep -contains 'ftpsvc') { New-NetFirewallRule -DisplayName 'ftp' -Direction Inbound -Protocol TCP -LocalPort 21 -Action Allow | Out-Null }
if ($isdc) { Enable-NetFirewallRule -DisplayGroup 'Active Directory Domain Services','DNS Service','Kerberos Key Distribution Center' -ErrorAction SilentlyContinue }
auditpol /set /category:* /success:enable /failure:enable | Out-Null
Write-Host "--- security options"
function setreg($path, $name, $val, $type = 'DWord') {
  if (-not (Test-Path $path)) { New-Item -Path $path -Force | Out-Null }
  New-ItemProperty -Path $path -Name $name -Value $val -PropertyType $type -Force | Out-Null
}
$lsa = 'HKLM:\SYSTEM\CurrentControlSet\Control\Lsa'
$pol = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System'
setreg $lsa 'LimitBlankPasswordUse' 1
setreg $lsa 'NoLMHash' 1
setreg $lsa 'LmCompatibilityLevel' 5
setreg $lsa 'RestrictAnonymous' 1
setreg $lsa 'RestrictAnonymousSAM' 1
setreg $lsa 'EveryoneIncludesAnonymous' 0
setreg "$lsa\MSV1_0" 'NtlmMinClientSec' 537395200
setreg "$lsa\MSV1_0" 'NtlmMinServerSec' 537395200
setreg 'HKLM:\SYSTEM\CurrentControlSet\Control\SecurityProviders\WDigest' 'UseLogonCredential' 0
setreg $pol 'EnableLUA' 1
setreg $pol 'ConsentPromptBehaviorAdmin' 2
setreg $pol 'ConsentPromptBehaviorUser' 0
setreg $pol 'PromptOnSecureDesktop' 1
setreg $pol 'DontDisplayLastUserName' 1
setreg $pol 'DisableCAD' 0
setreg $pol 'InactivityTimeoutSecs' 900
setreg 'HKLM:\SYSTEM\CurrentControlSet\Services\LanmanServer\Parameters' 'RequireSecuritySignature' 1
setreg 'HKLM:\SYSTEM\CurrentControlSet\Services\LanmanServer\Parameters' 'RestrictNullSessAccess' 1
setreg 'HKLM:\SYSTEM\CurrentControlSet\Services\LanmanWorkstation\Parameters' 'RequireSecuritySignature' 1
setreg 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Explorer' 'NoDriveTypeAutoRun' 255
setreg 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Explorer' 'NoAutorun' 1
setreg 'HKLM:\SYSTEM\CurrentControlSet\Control\Remote Assistance' 'fAllowToGetHelp' 0
if ($isdc) {
  setreg 'HKLM:\SYSTEM\CurrentControlSet\Services\Netlogon\Parameters' 'FullSecureChannelProtection' 1
}
Set-SmbServerConfiguration -EnableSMB1Protocol $false -Force
Disable-WindowsOptionalFeature -Online -FeatureName SMB1Protocol -NoRestart -ErrorAction SilentlyContinue | Out-Null
setreg 'HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server\WinStations\RDP-Tcp' 'UserAuthentication' 1
if (Get-Command Remove-WindowsFeature -ErrorAction SilentlyContinue) { Remove-WindowsFeature Telnet-Client,TFTP-Client -ErrorAction SilentlyContinue | Out-Null }
Write-Host "--- defender"
Set-MpPreference -DisableRealtimeMonitoring $false -DisableBehaviorMonitoring $false -DisableIOAVProtection $false -PUAProtection Enabled
foreach ($x in (Get-MpPreference).ExclusionPath) { Remove-MpPreference -ExclusionPath $x }
foreach ($x in (Get-MpPreference).ExclusionExtension) { Remove-MpPreference -ExclusionExtension $x }
foreach ($x in (Get-MpPreference).ExclusionProcess) { Remove-MpPreference -ExclusionProcess $x }
Remove-ItemProperty 'HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender' -Name DisableAntiSpyware,DisableAntiVirus -ErrorAction SilentlyContinue
Update-MpSignature
Write-Host "--- services"
$badsvc = @('TlntSvr','RemoteRegistry','SNMP','SSDPSRV','upnphost','ftpsvc','W3SVC','simptcp','WebClient','Fax','XblAuthManager','XblGameSave','XboxNetApiSvc','WMPNetworkSvc','icssvc','RemoteAccess','MapsBroker','lfsvc')
foreach ($s in $badsvc) {
  if ($keep -contains $s) { continue }
  if (Get-Service -Name $s -ErrorAction SilentlyContinue) {
    Write-Host "disabling $s"
    Stop-Service $s -Force -ErrorAction SilentlyContinue
    Set-Service $s -StartupType Disabled
  }
}
Write-Host "--- windows update"
setreg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU' 'NoAutoUpdate' 0
setreg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU' 'AUOptions' 4
Set-Service wuauserv -StartupType Manual
Start-Service wuauserv
UsoClient StartScan
UsoClient StartDownload
UsoClient StartInstall
Write-Host ""
Write-Host "--- shares (remove any that dont belong with: Remove-SmbShare name)"
Get-SmbShare | Format-Table Name, Path
Write-Host "--- installed programs (uninstall hacking tools, games, p2p from settings > apps)"
Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*','HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*' | Where-Object DisplayName | Sort-Object DisplayName | Format-Table DisplayName, DisplayVersion
Write-Host "--- media files"
Get-ChildItem C:\Users, C:\inetpub, C:\Temp -Recurse -Include *.mp3,*.mp4,*.avi,*.mkv,*.wav,*.flac,*.mov,*.wmv -ErrorAction SilentlyContinue | Select-Object -ExpandProperty FullName
Write-Host "--- scheduled tasks that are not microsoft's"
Get-ScheduledTask | Where-Object { $_.TaskPath -notlike '\Microsoft*' } | Format-Table TaskName, TaskPath, State
Write-Host "--- startup programs"
Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run','HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run' -ErrorAction SilentlyContinue | Format-List
Write-Host "--- remote desktop users"
net localgroup "Remote Desktop Users"
Write-Host "--- listening ports"
Get-NetTCPConnection -State Listen | Sort-Object LocalPort | ForEach-Object { "{0} {1}" -f $_.LocalPort, (Get-Process -Id $_.OwningProcess -ErrorAction SilentlyContinue).ProcessName }
Write-Host ""
Write-Host "still todo by hand: forensics questions, rdp users, startup programs, browser settings, check the scoring report"
