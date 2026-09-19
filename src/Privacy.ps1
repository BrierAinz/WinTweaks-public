# Privacy.ps1
# Telemetry, advertising ID, Cortana, tailored experiences.

function Apply-Privacy {
    Write-Section 'Privacy: telemetry & advertising'

    # 1. Disable Telemetry
    $tel = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection'
    if (-not (Test-Path $tel)) { New-Item -Path $tel -Force | Out-Null }
    Set-RegDword -Path $tel -Name 'AllowTelemetry' -Value 0
    Log-OK 'Telemetry: disabled.'

    # 2. Disable Advertising ID
    $ad = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\AdvertisingInfo'
    if (-not (Test-Path $ad)) { New-Item -Path $ad -Force | Out-Null }
    Set-RegDword -Path $ad -Name 'Enabled' -Value 0
    Log-OK 'Advertising ID: disabled.'

    # 3. Disable Tailored Experiences
    $te = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Privacy'
    if (-not (Test-Path $te)) { New-Item -Path $te -Force | Out-Null }
    Set-RegDword -Path $te -Name 'TailoredExperiencesWithDiagnosticDataEnabled' -Value 0
    Log-OK 'Tailored Experiences: disabled.'

    # 4. Disable Cortana
    $cor = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search'
    if (-not (Test-Path $cor)) { New-Item -Path $cor -Force | Out-Null }
    Set-RegDword -Path $cor -Name 'AllowCortana' -Value 0
    Log-OK 'Cortana: disabled.'

    # 5. Disable Location
    $loc = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\LocationAndSensors'
    if (-not (Test-Path $loc)) { New-Item -Path $loc -Force | Out-Null }
    Set-RegDword -Path $loc -Name 'DisableLocation' -Value 1
    Set-RegDword -Path $loc -Name 'DisableLocationScripting' -Value 1
    Log-OK 'Location: disabled.'

    # 6. Disable Feedback requests
    $fb = 'HKCU:\Software\Microsoft\Siuf\Rules'
    if (-not (Test-Path $fb)) { New-Item -Path $fb -Force | Out-Null }
    Set-RegDword -Path $fb -Name 'NumberOfSIUFInPeriod' -Value 0
    Log-OK 'Feedback requests: disabled.'

    # 7. Disable Windows Tips
    Set-RegDword -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager' -Name 'SubscribedContent-338389Enabled' -Value 0
    Set-RegDword -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager' -Name 'SilentInstalledAppsEnabled'     -Value 0
    Set-RegDword -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager' -Name 'SoftLandingEnabled'             -Value 0
    Set-RegDword -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager' -Name 'SystemPaneSuggestionsEnabled'  -Value 0
    Log-OK 'Windows Tips & suggestions: disabled.'

    # 8. Disable Bing in Start Menu
    $bing = 'HKCU:\Software\Policies\Microsoft\Windows\Explorer'
    if (-not (Test-Path $bing)) { New-Item -Path $bing -Force | Out-Null }
    Set-RegDword -Path $bing -Name 'DisableSearchBoxSuggestions' -Value 1
    Log-OK 'Bing in Start Menu: disabled.'
}

function Restore-Privacy {
    Write-Section 'Restoring privacy defaults'
    Remove-RegValue -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection' -Name 'AllowTelemetry'
    Set-RegDword -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\AdvertisingInfo' -Name 'Enabled' -Value 1
    Remove-RegValue -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Privacy' -Name 'TailoredExperiencesWithDiagnosticDataEnabled'
    Remove-RegValue -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search' -Name 'AllowCortana'
    Remove-RegValue -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\LocationAndSensors' -Name 'DisableLocation'
    Remove-RegValue -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\LocationAndSensors' -Name 'DisableLocationScripting'
    Log-OK 'Privacy defaults restored.'
}
