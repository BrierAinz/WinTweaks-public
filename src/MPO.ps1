# MPO.ps1
# Multi-Plane Overlay. Fixes flicker / stutter on some GPUs.
# See: https://learn.microsoft.com/en-us/windows-hardware/drivers/display/multiplane-overlay

function Apply-MPO {
    Write-Section 'Multi-Plane Overlay (MPO)'

    $mpoPath = 'HKLM:\SOFTWARE\Microsoft\Windows\Dwm'
    if (-not (Test-Path $mpoPath)) { New-Item -Path $mpoPath -Force | Out-Null }

    # HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\Dwm\OverlayTestMode (DWORD) = 5
    # OR: HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\Dwm\Composition = 0 (full DWM off)
    # The safer, well-documented path is OverlayTestMode = 5
    Set-RegDword -Path $mpoPath -Name 'OverlayTestMode' -Value 5
    Log-OK 'MPO OverlayTestMode = 5 (disables MPO for troubleshooting).'
    Log-Warn 'If you had no flicker before, you do NOT need this. Reboot to apply.'
}

function Restore-MPO {
    Write-Section 'Restoring MPO'
    Remove-RegValue -Path 'HKLM:\SOFTWARE\Microsoft\Windows\Dwm' -Name 'OverlayTestMode'
    Log-OK 'MPO default restored.'
}
