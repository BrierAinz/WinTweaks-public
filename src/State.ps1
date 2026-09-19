# Typed before-state and restore contracts. Provider adapters are injected so
# tests never touch the host; live apply remains disabled until every adapter
# is wired to a verified capture implementation.

function New-WinTweaksBeforeState {
    [CmdletBinding()]
    param(
        [object[]]$Registry = @(),
        [object[]]$Services = @(),
        [object[]]$Bcd = @(),
        [Parameter(Mandatory)] [object]$Power,
        [object[]]$Appx = @()
    )

    return [pscustomobject]@{
        Schema = 'wintweaks-before-state/v1'
        SnapshotId = [guid]::NewGuid().ToString('N')
        CreatedAtUtc = [DateTime]::UtcNow.ToString('o')
        Registry = @($Registry)
        Services = @($Services)
        Bcd = @($Bcd)
        Power = $Power
        Appx = [pscustomobject]@{
            Recovery = 'manual-external'
            Automatic = $false
            Packages = @($Appx)
        }
    }
}

function Test-WinTweaksBeforeState {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [object]$State)

    $errors = [System.Collections.Generic.List[string]]::new()
    if ($State.Schema -ne 'wintweaks-before-state/v1') { $errors.Add('unsupported schema') }
    if ([string]::IsNullOrWhiteSpace([string]$State.SnapshotId)) { $errors.Add('snapshot id missing') }
    if ($null -eq $State.Registry) { $errors.Add('registry collection missing') }
    if ($null -eq $State.Services) { $errors.Add('services collection missing') }
    if ($null -eq $State.Bcd) { $errors.Add('bcd collection missing') }
    if ($null -eq $State.Power) { $errors.Add('power state missing') }
    if ($null -eq $State.Appx -or $State.Appx.Automatic -ne $false -or $State.Appx.Recovery -ne 'manual-external') {
        $errors.Add('Appx must be manual-external')
    }

    foreach ($entry in @($State.Registry)) {
        if ([string]::IsNullOrWhiteSpace([string]$entry.Path) -or [string]::IsNullOrWhiteSpace([string]$entry.Name)) {
            $errors.Add('registry identity missing')
        }
        if ($entry.Exists -and $entry.Kind -notin @('String','ExpandString','Binary','DWord','MultiString','QWord')) {
            $errors.Add("unsupported registry kind: $($entry.Kind)")
        }
    }
    foreach ($entry in @($State.Services)) {
        if ($entry.StartMode -notin @('Automatic','Manual','Disabled')) { $errors.Add("invalid service start mode: $($entry.Name)") }
        if ($entry.State -notin @('Running','Stopped')) { $errors.Add("invalid service state: $($entry.Name)") }
    }
    foreach ($entry in @($State.Bcd)) {
        if ([string]::IsNullOrWhiteSpace([string]$entry.Key)) { $errors.Add('BCD key missing') }
    }
    if ([string]::IsNullOrWhiteSpace([string]$State.Power.ActiveScheme)) { $errors.Add('active power scheme missing') }
    if ($null -eq $State.Power.HibernateEnabled) { $errors.Add('hibernation state missing') }

    return [pscustomobject]@{ Valid = ($errors.Count -eq 0); Errors = @($errors) }
}

function Save-WinTweaksBeforeState {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [object]$State,
        [Parameter(Mandatory)] [string]$Path
    )
    $validation = Test-WinTweaksBeforeState -State $State
    if (-not $validation.Valid) { throw "Invalid before-state: $($validation.Errors -join '; ')" }
    $json = $State | ConvertTo-Json -Depth 12
    $Path = [IO.Path]::GetFullPath($Path)
    $parent = Split-Path -Parent $Path
    if (-not (Test-Path -LiteralPath $parent)) { New-Item -ItemType Directory -Path $parent -Force | Out-Null }
    $temporary = Join-Path $parent ('.' + [IO.Path]::GetFileName($Path) + '.' + [guid]::NewGuid().ToString('N') + '.tmp')
    try {
        [IO.File]::WriteAllText($temporary, $json + [Environment]::NewLine, [Text.UTF8Encoding]::new($false))
        if (Test-Path -LiteralPath $Path -PathType Leaf) {
            $backup = $Path + '.replace-backup.' + [guid]::NewGuid().ToString('N')
            try { [IO.File]::Replace($temporary, $Path, $backup) }
            finally { if (Test-Path -LiteralPath $backup) { Remove-Item -LiteralPath $backup -Force } }
        } else {
            [IO.File]::Move($temporary, $Path)
        }
    } finally {
        if (Test-Path -LiteralPath $temporary) { Remove-Item -LiteralPath $temporary -Force }
    }
}

function Invoke-WinTweaksStateRestore {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [object]$State,
        [Parameter(Mandatory)] [hashtable]$Adapter
    )
    $validation = Test-WinTweaksBeforeState -State $State
    if (-not $validation.Valid) { throw "Invalid before-state: $($validation.Errors -join '; ')" }
    foreach ($required in @('SetRegistry','RemoveRegistry','SetService','SetBcd','RemoveBcd','SetPower','VerifyState')) {
        if (-not $Adapter.ContainsKey($required) -or $Adapter[$required] -isnot [scriptblock]) {
            throw "Restore adapter missing: $required"
        }
    }

    $journal = [System.Collections.Generic.List[object]]::new()
    try {
        foreach ($entry in @($State.Registry)) {
            if ($entry.Exists) { & $Adapter.SetRegistry $entry } else { & $Adapter.RemoveRegistry $entry }
            $journal.Add([pscustomobject]@{ Type = 'registry'; Identity = "$($entry.Path)|$($entry.Name)"; Status = 'restored' })
        }
        foreach ($entry in @($State.Services)) {
            & $Adapter.SetService $entry
            $journal.Add([pscustomobject]@{ Type = 'service'; Identity = $entry.Name; Status = 'restored' })
        }
        foreach ($entry in @($State.Bcd)) {
            if ($entry.Present) { & $Adapter.SetBcd $entry } else { & $Adapter.RemoveBcd $entry }
            $journal.Add([pscustomobject]@{ Type = 'bcd'; Identity = $entry.Key; Status = 'restored' })
        }
        & $Adapter.SetPower $State.Power
        $journal.Add([pscustomobject]@{ Type = 'power'; Identity = $State.Power.ActiveScheme; Status = 'restored' })
        $verified = & $Adapter.VerifyState $State
        if ($verified -ne $true) {
            throw 'Semantic readback did not match the declared before-state.'
        }
        $journal.Add([pscustomobject]@{ Type = 'verification'; Identity = $State.SnapshotId; Status = 'verified_exact' })
    } catch {
        return [pscustomobject]@{ Status = 'partial'; Error = [string]$_; Journal = @($journal); Appx = 'manual-external' }
    }
    return [pscustomobject]@{ Status = 'restored_exact'; Error = $null; Journal = @($journal); Appx = 'manual-external' }
}
