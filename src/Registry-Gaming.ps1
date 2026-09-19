# Registry-Gaming.ps1
# Game Bar / Game DVR / HAGS / Games task scheduler priority.

function Apply-RegistryGaming {
    Write-Section 'Registry: gaming'

    # 1. Disable Game DVR / Game Bar (current user)
    $paths = @(
        'HKCU:\System\GameConfigStore',
        'HKCU:\Software\Microsoft\Windows\CurrentVersion\GameDVR',
        'HKCU:\Software\Microsoft\GameBar',
        'HKLM:\SOFTWARE\Policies\Microsoft\Windows\GameDVR'
    )
    foreach ($p in $paths) {
        if (-not (Test-Path $p)) { New-Item -Path $p -Force | Out-Null }
    }

    Set-RegDword -Path 'HKCU:\System\GameConfigStore'                      -Name 'GameDVR_Enabled'        -Value 0
    Set-RegDword -Path 'HKCU:\System\GameConfigStore'                      -Name 'GameDVR_FSEBehaviorMode' -Value 2
    Set-RegDword -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\GameDVR' -Name 'AppCaptureEnabled'   -Value 0
    Set-RegDword -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\GameDVR' -Name 'AudioCaptureEnabled'  -Value 0
    Set-RegDword -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\GameDVR' -Name 'CursorCaptureEnabled' -Value 0
    Set-RegDword -Path 'HKCU:\Software\Microsoft\GameBar'                  -Name 'UseNexusForGameBarEnabled' -Value 0
    Set-RegDword -Path 'HKCU:\Software\Microsoft\GameBar'                  -Name 'ShowStartupPanel'         -Value 0
    Set-RegDword -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\GameDVR' -Name 'AllowGameDVR'           -Value 0
    Log-OK 'Game DVR / Game Bar: disabled.'

    # 2. Hardware-Accelerated GPU Scheduling (HAGS) -- enable
    $hagsPath = 'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers'
    if (-not (Test-Path $hagsPath)) { New-Item -Path $hagsPath -Force | Out-Null }
    Set-RegDword -Path $hagsPath -Name 'HwSchMode' -Value 2
    Log-OK 'HAGS: enabled (requires reboot, GPU driver >= 2020).'

    # 3. Games task in SystemProfile -- bump priority
    $gamesPath = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Games'
    if (-not (Test-Path $gamesPath)) { New-Item -Path $gamesPath -Force | Out-Null }
    Set-ItemProperty -Path $gamesPath -Name 'GPU Priority'        -Value 8  -Type DWord
    Set-ItemProperty -Path $gamesPath -Name 'Priority'            -Value 6  -Type DWord
    Set-ItemProperty -Path $gamesPath -Name 'Scheduling Category' -Value 'High'
    Set-ItemProperty -Path $gamesPath -Name 'SFIO Priority'       -Value 'High'
    Set-ItemProperty -Path $gamesPath -Name 'Background Only'     -Value 'False'
    Log-OK 'Multimedia\SystemProfile\Tasks\Games: bumped (GPU=8, Priority=6).'

    # 4. Network throttling index (the magic ffffffff)
    $sysProfPath = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile'
    if (-not (Test-Path $sysProfPath)) { New-Item -Path $sysProfPath -Force | Out-Null }
    Set-ItemProperty -Path $sysProfPath -Name 'NetworkThrottlingIndex' -Value 0xffffffff -Type DWord
    Log-OK 'NetworkThrottlingIndex: 0xffffffff (disabled).'

    # 5. Disable Fullscreen Optimizations (global default)
    #   This is the per-app "Disable fullscreen optimizations" checkbox.
    #   We don't enforce it; modern games benefit more from it OFF than ON
    #   for alt-tabbed multi-monitor setups.
    $fsoPath = 'HKCU:\System\GameConfigStore'
    if (-not (Test-Path $fsoPath)) { New-Item -Path $fsoPath -Force | Out-Null }
    Set-RegDword -Path $fsoPath -Name 'GameDVR_DXGIHonorFSEWindowsCompatible' -Value 1
    Set-RegDword -Path $fsoPath -Name 'GameDVR_HonorUserFSEBehaviorMode'     -Value 1
    Set-RegDword -Path $fsoPath -Name 'GameDVR_FSEBehaviorMode'              -Value 2
    Log-OK 'Fullscreen Optimizations: per-app only (left default).'
}

function Restore-RegistryGaming {
    Write-Section 'Restoring gaming registry'

    Remove-RegValue -Path 'HKCU:\System\GameConfigStore'                          -Name 'GameDVR_Enabled'
    Remove-RegValue -Path 'HKCU:\System\GameConfigStore'                          -Name 'GameDVR_FSEBehaviorMode'
    Remove-RegValue -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\GameDVR' -Name 'AppCaptureEnabled'
    Remove-RegValue -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\GameDVR' -Name 'AudioCaptureEnabled'
    Remove-RegValue -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\GameDVR' -Name 'CursorCaptureEnabled'
    Remove-RegValue -Path 'HKCU:\Software\Microsoft\GameBar'                      -Name 'UseNexusForGameBarEnabled'
    Remove-RegValue -Path 'HKCU:\Software\Microsoft\GameBar'                      -Name 'ShowStartupPanel'
    Remove-RegValue -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\GameDVR'     -Name 'AllowGameDVR'
    Remove-RegValue -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers' -Name 'HwSchMode'
    Remove-RegValue -Path 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile' -Name 'NetworkThrottlingIndex'

    $gamesPath = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Games'
    Remove-RegValue -Path $gamesPath -Name 'GPU Priority'
    Remove-RegValue -Path $gamesPath -Name 'Priority'
    Remove-RegValue -Path $gamesPath -Name 'Scheduling Category'
    Remove-RegValue -Path $gamesPath -Name 'SFIO Priority'
    Remove-RegValue -Path $gamesPath -Name 'Background Only'

    Log-OK 'Gaming registry values removed (defaults restored).'
}
