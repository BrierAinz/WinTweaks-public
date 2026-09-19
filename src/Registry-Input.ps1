# Registry-Input.ps1
# Mouse acceleration off, Sticky Keys nag off, keyboard repeat tweaks.

function Apply-RegistryInput {
    Write-Section 'Registry: input'

    # 1. Disable mouse acceleration (raw input, no Enhance Pointer Precision)
    $mouse = 'HKCU:\Control Panel\Mouse'
    if (-not (Test-Path $mouse)) { New-Item -Path $mouse -Force | Out-Null }
    Set-RegString -Path $mouse -Name 'MouseSpeed'       -Value '0'
    Set-RegString -Path $mouse -Name 'MouseThreshold1'  -Value '0'
    Set-RegString -Path $mouse -Name 'MouseThreshold2'  -Value '0'
    Log-OK 'Mouse acceleration: disabled (raw input).'

    # 2. Disable Sticky Keys / Filter Keys nag
    $acc = 'HKCU:\Control Panel\Accessibility'
    if (-not (Test-Path $acc)) { New-Item -Path $acc -Force | Out-Null }
    Set-RegString -Path $acc -Name 'StickyKeys'  -Value '{00000000-0000-0000-0000-000000000000}'
    $acc2 = 'HKCU:\Control Panel\Accessibility\StickyKeys'
    if (-not (Test-Path $acc2)) { New-Item -Path $acc2 -Force | Out-Null }
    Set-RegString -Path $acc2 -Name 'Flags' -Value '506'
    $acc3 = 'HKCU:\Control Panel\Accessibility\Keyboard Response'
    if (-not (Test-Path $acc3)) { New-Item -Path $acc3 -Force | Out-Null }
    Set-RegString -Path $acc3 -Name 'Flags' -Value '0'
    Set-RegString -Path $acc3 -Name 'DelayBeforeAcceptance' -Value '0'
    Set-RegString -Path $acc3 -Name 'AutoRepeatDelay'       -Value '0'
    Set-RegString -Path $acc3 -Name 'AutoRepeatRate'        -Value '0'
    Log-OK 'Sticky / Filter / Toggle Keys nag: disabled.'

    # 3. Keyboard: lower repeat delay, faster repeat rate (typing comfort)
    $kb = 'HKCU:\Control Panel\Keyboard'
    if (-not (Test-Path $kb)) { New-Item -Path $kb -Force | Out-Null }
    Set-RegString -Path $kb -Name 'KeyboardDelay' -Value '0'
    Set-RegString -Path $kb -Name 'KeyboardSpeed' -Value '31'
    Log-OK 'Keyboard repeat: max responsiveness.'

    # 4. Disable Ctrl+Shift+Win+B shortcut (monitor reset) - we keep it
    #    (useful troubleshooting), but document it
    Log-Info 'Tip: keep Ctrl+Shift+Win+B for emergency monitor reset.'

    # 5. Disable Game Bar FSE behaviour nag on focus loss
    Set-RegDword -Path 'HKCU:\Software\Microsoft\GameBar' -Name 'AutoGameModeEnabled' -Value 1
    Log-OK 'Game Mode: enabled.'
}

function Restore-RegistryInput {
    Write-Section 'Restoring input registry'
    $mouse = 'HKCU:\Control Panel\Mouse'
    Set-RegString -Path $mouse -Name 'MouseSpeed'      -Value '1'
    Set-RegString -Path $mouse -Name 'MouseThreshold1' -Value '6'
    Set-RegString -Path $mouse -Name 'MouseThreshold2' -Value '10'

    Remove-RegValue -Path 'HKCU:\Control Panel\Accessibility\StickyKeys' -Name 'Flags'
    Remove-RegValue -Path 'HKCU:\Control Panel\Accessibility\Keyboard Response' -Name 'Flags'

    $kb = 'HKCU:\Control Panel\Keyboard'
    Set-RegString -Path $kb -Name 'KeyboardDelay' -Value '1'
    Set-RegString -Path $kb -Name 'KeyboardSpeed' -Value '31'

    Log-OK 'Input registry restored.'
}
