<#
.SYNOPSIS
    WinTweaks-Restore - undoes every change made by WinTweaks.ps1.

.DESCRIPTION
    Reads the most recent registry backup log (or the one you specify
    with -BackupFile) and restores all values, services, BCD settings,
    and removes all tweaks applied by the main script.

.PARAMETER BackupFile
    Optional path to a specific backup file. Defaults to the most recent
    in the backups/ folder.

.PARAMETER RestorePoint
    Use Windows' built-in System Restore to roll back to the most recent
    checkpoint. Bypasses the registry log entirely.
#>

[CmdletBinding()]
param(
    [string]$BackupFile = '',
    [switch]$RestorePoint
)

$ErrorActionPreference = 'Stop'
$Script:ProjectRoot = Split-Path -Parent $PSCommandPath
$Script:SrcDir      = Join-Path $Script:ProjectRoot 'src'
$Script:BackupDir   = Join-Path $Script:ProjectRoot 'backups'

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

Assert-Windows
Assert-Administrator
Write-Banner

# Option 1: System Restore
if ($RestorePoint) {
    Get-ComputerRestorePoint | Sort-Object -Property SequenceNumber -Descending | Select-Object -First 5 | Format-Table -AutoSize
    $seq = (Read-Host 'Enter the SequenceNumber of the WinTweaks restore point (or blank to cancel)')
    if ([string]::IsNullOrWhiteSpace($seq)) { exit 0 }
    Restore-Computer -RestorePoint ([int]$seq)
    exit 0
}

# Option 2: registry log replay
if (-not $BackupFile) {
    $latest = Get-ChildItem -Path $Script:BackupDir -Filter 'wintweaks-*.reg' -ErrorAction SilentlyContinue |
              Sort-Object LastWriteTime -Descending | Select-Object -First 1
    if (-not $latest) {
        Log-Warn 'No backup log found. Run WinTweaks.ps1 at least once.'
        Log-Info 'Or pass -RestorePoint to use System Restore.'
        exit 1
    }
    $BackupFile = $latest.FullName
}
if (-not (Test-Path $BackupFile)) {
    Log-Err "Backup file not found: $BackupFile"
    exit 1
}

Log-Info "Reading backup: $BackupFile"

$reg   = @()
$svcs  = @()
$bcds  = @()

Get-Content $BackupFile | ForEach-Object {
    $parts = $_ -split '(?<!\\)\|', 5
    if ($parts.Count -lt 2) { return }
    # Unescape pipe and backslash characters in the value (last segment may contain them)
    if ($parts.Count -ge 5) {
        $parts[3] = $parts[3] -replace '\\\|', '|' -replace '\\\\', '\'
    }
    switch ($parts[0]) {
        'REG'        { if ($parts.Count -ge 5) { $reg += [pscustomobject]@{ Path=$parts[1]; Name=$parts[2]; Value=$parts[3]; Type=$parts[4] } } }
        'TOMBSTONE'  { if ($parts.Count -ge 2) { $reg += [pscustomobject]@{ Path=$parts[1]; Name=$parts[2]; Tombstone=$true } } }
        'SVC'        { if ($parts.Count -ge 3) { $svcs += [pscustomobject]@{ Name=$parts[1]; Startup=$parts[2] } } }
        'BCD'        { if ($parts.Count -ge 2) { $bcds += $parts[1] } }
    }
}

Write-Section "Restoring $($reg.Count) registry values"
foreach ($r in $reg) {
    if ($r.PSObject.Properties.Name -contains 'Tombstone' -and $r.Tombstone) {
        # Value was added by us; remove it
        Remove-ItemProperty -Path $r.Path -Name $r.Name -Force -ErrorAction SilentlyContinue
        Log-Change "REMOVED (we added it) $($r.Path)\$($r.Name)"
    } else {
        # Try to restore original value; type-aware
        try {
            $currentType = (Get-Item -Path $r.Path -ErrorAction Stop).GetType()
            # Best effort: try original type, fall back to string
            try {
                Set-ItemProperty -Path $r.Path -Name $r.Name -Value $r.Value -Type $r.Type -Force -ErrorAction Stop
            } catch {
                Set-ItemProperty -Path $r.Path -Name $r.Name -Value $r.Value -Force
            }
            Log-Change "RESTORED $($r.Path)\$($r.Name) = $($r.Value)"
        } catch {
            Log-Warn "Could not restore $($r.Path)\$($r.Name): $_"
        }
    }
}

Write-Section "Restoring $($svcs.Count) services"
foreach ($s in $svcs) {
    Set-ServiceState -Name $s.Name -Startup $s.Startup -Stop $false
}

Write-Section "Restoring BCD"
foreach ($b in $bcds) {
    $restoreArg = $b -replace ' yes$', ' no' -replace ' true$', ' false'
    Invoke-BcdEdit $restoreArg
}

# Hardcoded fallbacks: call the per-module Restore-* helpers for anything
# the log might have missed.
Restore-PowerPlan
Restore-RegistryGaming
Restore-RegistryInput
Restore-RegistryNetwork
Restore-BCD
Restore-MPO
Restore-VisualEffects
Restore-Privacy
Restore-Services
Restore-Bloatware

Write-Section 'Summary'
Log-OK 'Restore complete. Reboot recommended.'
Write-Host ''
