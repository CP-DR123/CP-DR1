Get-MpComputerStatus

$answer = Read-Host "Update antivirus and run scan? (yes/no)"

if ($answer -eq "yes") {
    Update-MpSignature
    Start-MpScan -ScanType QuickScan
}

Get-MpThreatDetection

