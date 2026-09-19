<#
.SYNOPSIS
    WinTweaks - open-source Windows gaming optimization toolkit.

.DESCRIPTION
    Applies a curated set of registry, service, bcdedit, and power tweaks
    for competitive gaming. Every change is logged and backed up so
    WinTweaks-Restore.ps1 can undo it.

.PARAMETER Mode
    Safe        - Conservative tweaks, near-zero risk
    Competitive - Aggressive tweaks, may break some apps
    Full        - Everything including bloatware removal and telemetry off
    DryRun      - Show what would be applied, change nothing

.EXAMPLE
    .\WinTweaks.ps1 -Mode Safe
    .\WinTweaks.ps1 -Mode Competitive
    .\WinTweaks.ps1 -Mode Full
    .\WinTweaks.ps1 -Mode DryRun
#>

[CmdletBinding()]
param(
    [ValidateSet('Safe','Competitive','Full','DryRun')]
    [string]$Mode = 'Safe'
)

$ErrorActionPreference = 'Stop'
$Script:ProjectRoot   = Split-Path -Parent $PSCommandPath
$Script:SrcDir        = Join-Path $Script:ProjectRoot 'src'

# DryRun exits before Core or any mutating module is sourced. It neither
# requires elevation nor creates logs, backups, or directories.
if ($Mode -eq 'DryRun') {
    . (Join-Path $Script:SrcDir 'Plan.ps1')
    foreach ($plannedMode in @('Safe','Competitive','Full')) {
        Get-WinTweaksPlan -Mode $plannedMode
    }
    return
}

# The legacy apply path cannot yet produce the exact typed before-state
# required by State.ps1. Keep host mutation fail-closed until live provider
# capture and semantic restore verification are completed in a disposable VM.
throw "Apply mode '$Mode' is disabled: exact before-state capture is not yet wired. Use -Mode DryRun."

# Source modules
. (Join-Path $Script:SrcDir 'Core.ps1')

. (Join-Path $Script:SrcDir 'PowerPlan.ps1')
. (Join-Path $Script:SrcDir 'Services.ps1')
. (Join-Path $Script:SrcDir 'Registry-Gaming.ps1')
. (Join-Path $Script:SrcDir 'Registry-Input.ps1')
. (Join-Path $Script:SrcDir 'Registry-Network.ps1')
. (Join-Path $Script:SrcDir 'BCD.ps1')
. (Join-Path $Script:SrcDir 'MPO.ps1')
. (Join-Path $Script:SrcDir 'VisualEffects.ps1')
. (Join-Path $Script:SrcDir 'Bloatware.ps1')
. (Join-Path $Script:SrcDir 'Privacy.ps1')

# Preflight
Assert-Windows
Assert-Administrator
Write-Banner
Log-Info "Project root: $Script:ProjectRoot"
Log-Info "Log file:     $Script:LogFile"
Log-Info "Reg backup:   $Script:RegBackup"
Log-Info "Mode:         $Mode"

# Restore point
New-RestorePoint -Description "WinTweaks $Mode applied $(Get-Date -Format 'u')"

# Always-on: power plan
Apply-PowerPlan

# Always-on: input tweaks
Apply-RegistryInput

# Always-on: gaming registry
Apply-RegistryGaming

# Mode-specific
switch ($Mode) {
    'Safe' {
        Apply-Services
        # Network throttling already on by gaming block; nothing more.
    }
    'Competitive' {
        Apply-Services
        Apply-RegistryNetwork
        Apply-BCD
        Apply-MPO
    }
    'Full' {
        Apply-Services
        Apply-RegistryNetwork
        Apply-BCD
        Apply-MPO
        Apply-VisualEffects
        Apply-Bloatware
        Apply-Privacy
    }
}

# Wrap up
Write-Section 'Summary'
Log-OK "Mode '$Mode' applied. See log: $Script:LogFile"
Log-OK "Registry backup: $Script:RegBackup"
Log-Warn 'REBOOT recommended (HAGS, BCD, services).'
Write-Host ''
Write-Host '  To undo everything:  .\WinTweaks-Restore.ps1' -ForegroundColor Yellow
Write-Host '  To open a benchmark: fire up your favourite FPS and feel the diff.' -ForegroundColor DarkGray
Write-Host ''
