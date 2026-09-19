# VisualEffects.ps1
# Sets visual effects to "Best performance" while keeping ClearType-readable fonts.

function Apply-VisualEffects {
    Write-Section 'Visual effects: best performance'

    $perfPath = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\VisualEffects'
    if (-not (Test-Path $perfPath)) { New-Item -Path $perfPath -Force | Out-Null }

    # 2 = Custom (we control which)
    Set-RegDword -Path $perfPath -Name 'VisualFXSetting' -Value 2

    # Disable all "visual" effects explicitly (the ones that matter for FPS)
    $desktops = 'HKCU:\Control Panel\Desktop'
    if (-not (Test-Path $desktops)) { New-Item -Path $desktops -Force | Out-Null }
    Set-RegString -Path $desktops -Name 'UserPreferencesMask' -Value '9012038010000000'
    Set-RegDword -Path $desktops -Name 'WindowMetrics'      -Value 0
    Log-OK 'Visual effects: best performance (ClearType kept).'

    # Taskbar animations off
    $advPath = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'
    if (-not (Test-Path $advPath)) { New-Item -Path $advPath -Force | Out-Null }
    Set-RegDword -Path $advPath -Name 'TaskbarAnimations' -Value 0
    Log-OK 'Taskbar animations: off.'

    # Transparency off
    $transPath = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize'
    if (-not (Test-Path $transPath)) { New-Item -Path $transPath -Force | Out-Null }
    Set-RegDword -Path $transPath -Name 'EnableTransparency' -Value 0
    Log-OK 'Transparency: off.'

    # Show file extensions in Explorer (UX win, no perf impact)
    Set-RegDword -Path $advPath -Name 'Hidden' -Value 1
    Log-OK 'Show hidden files: on (UX, no perf).'
}

function Restore-VisualEffects {
    Write-Section 'Restoring visual effects'
    $perfPath = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\VisualEffects'
    Set-RegDword -Path $perfPath -Name 'VisualFXSetting' -Value 1   # 1 = Windows chooses

    $desktops = 'HKCU:\Control Panel\Desktop'
    Set-RegString -Path $desktops -Name 'UserPreferencesMask' -Value '9E3E078012000000'

    Remove-RegValue -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' -Name 'TaskbarAnimations'
    Set-RegDword -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' -Name 'EnableTransparency' -Value 1
    Log-OK 'Visual effects restored to default.'
}
