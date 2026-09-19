[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$entry = Join-Path $root 'WinTweaks.ps1'

function Get-TreeFingerprint {
    Get-ChildItem -LiteralPath $root -Recurse -Force -File |
        Sort-Object FullName |
        ForEach-Object {
            '{0}|{1}|{2}|{3}' -f $_.FullName, $_.Length, $_.LastWriteTimeUtc.Ticks,
                (Get-FileHash -LiteralPath $_.FullName -Algorithm SHA256).Hash
        }
}

$before = @(Get-TreeFingerprint)
$output = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $entry -Mode DryRun 2>&1
if ($LASTEXITCODE -ne 0) {
    throw "DryRun exited with code $LASTEXITCODE`: $($output -join [Environment]::NewLine)"
}
$after = @(Get-TreeFingerprint)
if (Compare-Object -ReferenceObject $before -DifferenceObject $after -SyncWindow 0) {
    throw 'DryRun changed the project filesystem.'
}

$text = $output -join [Environment]::NewLine
foreach ($expected in @('wintweaks-plan/v1', 'Safe', 'Competitive', 'Full', 'False')) {
    if ($text -notmatch [regex]::Escape($expected)) {
        throw "DryRun output is missing $expected"
    }
}

# Every historical apply mode must fail before Core.ps1 is sourced. Sourcing
# Core creates logs/backups directories, so an unchanged fingerprint proves
# the guard runs before both filesystem and host mutation code.
foreach ($mode in @('Safe', 'Competitive', 'Full')) {
    $beforeBlockedApply = @(Get-TreeFingerprint)
    $previousErrorActionPreference = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    $blockedOutput = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $entry -Mode $mode 2>&1
    $blockedExitCode = $LASTEXITCODE
    $ErrorActionPreference = $previousErrorActionPreference
    if ($blockedExitCode -eq 0) { throw "Apply mode '$mode' was not blocked." }
    if (($blockedOutput -join [Environment]::NewLine) -notmatch 'exact before-state capture is not yet wired') {
        throw "Apply mode '$mode' did not fail with the safety guard."
    }
    $afterBlockedApply = @(Get-TreeFingerprint)
    if (Compare-Object -ReferenceObject $beforeBlockedApply -DifferenceObject $afterBlockedApply -SyncWindow 0) {
        throw "Blocked apply mode '$mode' changed the project filesystem."
    }
}

'DRYRUN_PASS filesystem_unchanged=true admin_not_required=true apply_modes_fail_closed=3'
