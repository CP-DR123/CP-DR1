$apps = @("Steam", "Nmap", "Wireshark")

foreach ($app in $apps) {

    $installed = winget list --name app--exact2>null

    if (LASTEXITCODE-eq0-and(installed -match [regex]::Escape($app))) {

        Write-Host "Found: $app"

        $answer = Read-Host "Remove $app? (yes/no)"

        if ($answer -eq "yes") {
            winget uninstall --name $app --exact
        }
    }
}


