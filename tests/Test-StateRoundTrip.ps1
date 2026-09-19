[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
. (Join-Path (Split-Path -Parent $PSScriptRoot) 'src\State.ps1')

$state = New-WinTweaksBeforeState -Registry @(
    [pscustomobject]@{ Path='HKCU:\Demo'; Name='String'; Exists=$true; Kind='String'; Value='text' },
    [pscustomobject]@{ Path='HKCU:\Demo'; Name='Expand'; Exists=$true; Kind='ExpandString'; Value='%TEMP%' },
    [pscustomobject]@{ Path='HKCU:\Demo'; Name='Binary'; Exists=$true; Kind='Binary'; Value='AAEC/w==' },
    [pscustomobject]@{ Path='HKCU:\Demo'; Name='DWord'; Exists=$true; Kind='DWord'; Value=42 },
    [pscustomobject]@{ Path='HKCU:\Demo'; Name='Multi'; Exists=$true; Kind='MultiString'; Value=@('a','b') },
    [pscustomobject]@{ Path='HKCU:\Demo'; Name='QWord'; Exists=$true; Kind='QWord'; Value=4294967297 },
    [pscustomobject]@{ Path='HKCU:\Demo'; Name='Absent'; Exists=$false; Kind=$null; Value=$null }
) -Services @(
    [pscustomobject]@{ Name='auto-running'; StartMode='Automatic'; State='Running'; DelayedAutoStart=$false },
    [pscustomobject]@{ Name='manual-stopped'; StartMode='Manual'; State='Stopped'; DelayedAutoStart=$false },
    [pscustomobject]@{ Name='disabled-stopped'; StartMode='Disabled'; State='Stopped'; DelayedAutoStart=$false }
) -Bcd @(
    [pscustomobject]@{ Key='disabledynamictick'; Present=$true; Value='Yes' },
    [pscustomobject]@{ Key='useplatformtick'; Present=$false; Value=$null }
) -Power ([pscustomobject]@{
    ActiveScheme='scheme-before'; HibernateEnabled=$true
    Settings=@([pscustomobject]@{ Subgroup='sub'; Setting='setting'; AC=10; DC=20 })
}) -Appx @([pscustomobject]@{ PackageFullName='example_1.0_x64'; Recovery='Store required' })

$validation = Test-WinTweaksBeforeState -State $state
if (-not $validation.Valid) { throw ($validation.Errors -join '; ') }
$snapshotPath = Join-Path $env:TEMP ('wintweaks-state-' + [guid]::NewGuid().ToString('N') + '.json')
try {
    Save-WinTweaksBeforeState -State $state -Path $snapshotPath
    $snapshotBytes = [IO.File]::ReadAllBytes($snapshotPath)
    if ($snapshotBytes.Length -ge 3 -and $snapshotBytes[0] -eq 0xEF -and $snapshotBytes[1] -eq 0xBB -and $snapshotBytes[2] -eq 0xBF) { throw 'Snapshot has UTF-8 BOM' }
    Get-Content -Raw -LiteralPath $snapshotPath | ConvertFrom-Json | Out-Null
} finally {
    if (Test-Path -LiteralPath $snapshotPath) { Remove-Item -LiteralPath $snapshotPath -Force }
}

$observed = @{ Registry=@{}; Services=@{}; Bcd=@{}; Power=$null }
$adapter = @{
    SetRegistry = { param($e) $observed.Registry["$($e.Path)|$($e.Name)"] = $e }
    RemoveRegistry = { param($e) $observed.Registry["$($e.Path)|$($e.Name)"] = $null }
    SetService = { param($e) $observed.Services[$e.Name] = $e }
    SetBcd = { param($e) $observed.Bcd[$e.Key] = $e.Value }
    RemoveBcd = { param($e) $observed.Bcd[$e.Key] = $null }
    SetPower = { param($e) $observed.Power = $e }
    VerifyState = {
        param($expected)
        if ($observed.Registry.Count -ne @($expected.Registry).Count) { return $false }
        if ($observed.Services.Count -ne @($expected.Services).Count) { return $false }
        if ($observed.Bcd.Count -ne @($expected.Bcd).Count) { return $false }
        foreach ($entry in @($expected.Registry)) {
            $key = "$($entry.Path)|$($entry.Name)"
            if (-not $observed.Registry.ContainsKey($key)) { return $false }
            if ($entry.Exists -and (($observed.Registry[$key] | ConvertTo-Json -Depth 8 -Compress) -cne ($entry | ConvertTo-Json -Depth 8 -Compress))) { return $false }
            if (-not $entry.Exists -and $null -ne $observed.Registry[$key]) { return $false }
        }
        foreach ($entry in @($expected.Services)) {
            if (($observed.Services[$entry.Name] | ConvertTo-Json -Depth 8 -Compress) -cne ($entry | ConvertTo-Json -Depth 8 -Compress)) { return $false }
        }
        foreach ($entry in @($expected.Bcd)) {
            $expectedValue = if ($entry.Present) { $entry.Value } else { $null }
            if ($observed.Bcd[$entry.Key] -ne $expectedValue) { return $false }
        }
        return (($observed.Power | ConvertTo-Json -Depth 8 -Compress) -ceq ($expected.Power | ConvertTo-Json -Depth 8 -Compress))
    }
}
$result = Invoke-WinTweaksStateRestore -State $state -Adapter $adapter
if ($result.Status -ne 'restored_exact') { throw "Unexpected restore status: $($result.Status)" }
if ($observed.Registry.Count -ne 7 -or $observed.Services.Count -ne 3 -or $observed.Bcd.Count -ne 2) { throw 'Restore coverage mismatch' }
if ($observed.Power.ActiveScheme -ne 'scheme-before' -or $observed.Power.HibernateEnabled -ne $true) { throw 'Power restore mismatch' }
if ($result.Appx -ne 'manual-external' -or $state.Appx.Automatic -ne $false) { throw 'Appx recovery must remain non-automatic' }

$failingAdapter = $adapter.Clone()
$failingAdapter.SetService = { param($e) throw "injected service failure: $($e.Name)" }
$partial = Invoke-WinTweaksStateRestore -State $state -Adapter $failingAdapter
if ($partial.Status -ne 'partial' -or $partial.Journal.Count -ne 7) { throw 'Partial journal is not resumable' }

$silentAdapter = $adapter.Clone()
$silentAdapter.SetPower = { param($e) }
$observed.Power = [pscustomobject]@{ ActiveScheme='wrong'; HibernateEnabled=$false; Settings=@() }
$silent = Invoke-WinTweaksStateRestore -State $state -Adapter $silentAdapter
if ($silent.Status -ne 'partial' -or $silent.Error -notmatch 'Semantic readback') {
    throw 'Silent adapter drift was falsely certified exact.'
}

'STATE_ROUNDTRIP_PASS registry=7 services=3 bcd=2 power=1 appx=manual-external'
