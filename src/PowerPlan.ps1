# PowerPlan.ps1
# Power, hibernation, USB suspend, wake timers.

function Apply-PowerPlan {
    Write-Section 'Power plan & hibernation'

    # 1. Unlock and activate Ultimate Performance
    $ultGuid = 'e9a42b02-d5df-448d-aa00-03f14749eb61'
    $exists  = powercfg -list | Select-String -SimpleMatch $ultGuid
    if (-not $exists) {
        powercfg -duplicatescheme $ultGuid | Out-Null
        Log-Info 'Unlocked hidden Ultimate Performance plan.'
    } else {
        Log-Info 'Ultimate Performance plan already present.'
    }
    powercfg -setactive $ultGuid
    Log-OK 'Active plan: Ultimate Performance.'

    # 2. Disable hibernation (frees 4-32 GB on disk, faster shutdown)
    powercfg -h off 2>&1 | Out-Null
    Log-OK 'Hibernation disabled (hiberfil.sys removed).'

    # 3. Disable wake timers
    powercfg -changefromstandby 0 -standby-timeout-ac 0
    powercfg -changefromstandby 0 -standby-timeout-dc 0
    powercfg -setacvalueindex scheme_current 238c9fa8-0aad-41ed-83f4-97be242c8f20 29ccb55a-9c8b-4a4d-8a73-5d8c5c5b3e94 0
    powercfg -setdcvalueindex scheme_current 238c9fa8-0aad-41ed-83f4-97be242c8f20 29ccb55a-9c8b-4a4d-8a73-5d8c5c5b3e94 0
    Log-OK 'Wake timers: disabled.'

    # 4. Disable USB selective suspend
    powercfg -setacvalueindex scheme_current 2a737441-1930-4402-8d77-b2bebba308a3 48e6b7a6-50f5-4782-a5d4-53bb8f07e226 0
    powercfg -setdcvalueindex scheme_current 2a737441-1930-4402-8d77-b2bebba308a3 48e6b7a6-50f5-4782-a5d4-53bb8f07e226 0
    Log-OK 'USB selective suspend: disabled.'

    # 5. PCI Express link state power management: Off
    powercfg -setacvalueindex scheme_current 501a4d13-42af-4429-9fd1-a8218c268e20 ee12f906-d277-404b-b6da-e5fa1a576df5 0
    powercfg -setdcvalueindex scheme_current 501a4d13-42af-4429-9fd1-a8218c268e20 ee12f906-d277-404b-b6da-e5fa1a576df5 0
    Log-OK 'PCIe ASPM: Off.'

    # 6. Processor performance: 100% min, 100% max
    powercfg -setacvalueindex scheme_current 54533251-82be-4824-96c1-47b60b740d00 893dee8e-2bef-41e0-89c6-b55d0929964c 100
    powercfg -setacvalueindex scheme_current 54533251-82be-4824-96c1-47b60b740d00 bc5038f7-23e0-4960-96da-33abaf5935ec 100
    powercfg -setdcvalueindex scheme_current 54533251-82be-4824-96c1-47b60b740d00 893dee8e-2bef-41e0-89c6-b55d0929964c 100
    powercfg -setdcvalueindex scheme_current 54533251-82be-4824-96c1-47b60b740d00 bc5038f7-23e0-4960-96da-33abaf5935ec 100
    Log-OK 'Processor min/max performance: 100% on AC and DC.'

    powercfg -setactive $ultGuid | Out-Null
}

function Restore-PowerPlan {
    Write-Section 'Restoring power plan'
    $balGuid = '381b4222-f694-41f0-9685-ff5bb260df2e'
    powercfg -setactive $balGuid 2>&1 | Out-Null
    Log-OK 'Active plan: Balanced (default).'
    Log-Info 'Hibernation was left disabled to preserve disk space. Re-enable with: powercfg -h on'
}
