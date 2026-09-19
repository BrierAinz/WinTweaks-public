# Pure WinTweaks plan construction. This module performs no I/O or host mutation.

function Get-WinTweaksPlan {
    [CmdletBinding()]
    param(
        [ValidateSet('Safe','Competitive','Full')]
        [string]$Mode = 'Safe'
    )

    $operations = @(
        [pscustomobject]@{ Step = 'power'; Action = 'Apply-PowerPlan'; Recovery = 'exact-snapshot-required' }
        [pscustomobject]@{ Step = 'input'; Action = 'Apply-RegistryInput'; Recovery = 'registry-before-state' }
        [pscustomobject]@{ Step = 'gaming'; Action = 'Apply-RegistryGaming'; Recovery = 'registry-before-state' }
        [pscustomobject]@{ Step = 'services'; Action = 'Apply-Services'; Recovery = 'service-before-state' }
    )

    if ($Mode -in @('Competitive','Full')) {
        $operations += @(
            [pscustomobject]@{ Step = 'network'; Action = 'Apply-RegistryNetwork'; Recovery = 'registry-and-adapter-before-state' }
            [pscustomobject]@{ Step = 'bcd'; Action = 'Apply-BCD'; Recovery = 'bcd-before-state' }
            [pscustomobject]@{ Step = 'mpo'; Action = 'Apply-MPO'; Recovery = 'registry-before-state' }
        )
    }

    if ($Mode -eq 'Full') {
        $operations += @(
            [pscustomobject]@{ Step = 'visual-effects'; Action = 'Apply-VisualEffects'; Recovery = 'registry-before-state' }
            [pscustomobject]@{ Step = 'bloatware'; Action = 'Apply-Bloatware'; Recovery = 'manual-external'; Reversible = $false }
            [pscustomobject]@{ Step = 'privacy'; Action = 'Apply-Privacy'; Recovery = 'registry-before-state' }
        )
    }

    foreach ($operation in $operations) {
        if (-not ($operation.PSObject.Properties.Name -contains 'Reversible')) {
            $operation | Add-Member -NotePropertyName Reversible -NotePropertyValue $true
        }
    }

    return [pscustomobject]@{
        Schema = 'wintweaks-plan/v1'
        Mode = $Mode
        MutatesSystem = $false
        RequiresAdministrator = $false
        Operations = $operations
    }
}
