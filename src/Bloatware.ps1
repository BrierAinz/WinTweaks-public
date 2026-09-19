# Bloatware.ps1
# Remove default UWP apps for the current user. Reversible by reinstalling
# from Microsoft Store. Run in -Mode Full only.

$BloatwarePatterns = @(
    '*CandyCrush*',
    '*Disney*',
    '*TikTok*',
    '*SpotifyAB.SpotifyMusic*',
    '*LinkedIn*',
    '*MicrosoftSolitaireCollection*',
    '*Minecraft*',
    '*Twitter*',
    '*Facebook*',
    '*Instagram*',
    '*Amazon*',
    '*Netflix*',
    '*PandoraMedia*',
    '*Caveat*',
    '*iHeartRadio*',
    '*Duolingo*',
    '*Clipchamp*',
    '*BingNews*',
    '*BingWeather*',
    '*BingSports*',
    '*BingFinance*',
    '*Microsoft.YourPhone*',
    '*Microsoft.GetHelp*',
    '*Microsoft.Getstarted*',
    '*Microsoft.MicrosoftOfficeHub*',
    '*Microsoft.MixedReality.Portal*',
    '*Microsoft.People*',
    '*Microsoft.PowerAutomateDesktop*',
    '*Microsoft.ScreenSketch*',
    '*Microsoft.Todos*',
    '*Microsoft.Whiteboard*',
    '*Microsoft.WindowsSoundRecorder*',
    '*Microsoft.YourPhone*',
    '*Microsoft.ZuneMusic*',
    '*Microsoft.ZuneVideo*',
    '*Teams*',
    '*SkypeApp*',
    '*Wallet*',
    '*3DBuilder*',
    '*Print3D*',
    '*MixedReality*',
    '*Office.OneNote*'
)

function Apply-Bloatware {
    Write-Section 'Removing bloatware UWP apps (current user)'
    $removed = 0
    $failed  = 0
    foreach ($pattern in $BloatwarePatterns) {
        $packages = Get-AppxPackage -Name $pattern -ErrorAction SilentlyContinue | Where-Object { -not $_.IsFramework -and $_.NonRemovable -eq $false }
        foreach ($pkg in $packages) {
            try {
                Remove-AppxPackage -Package $pkg.PackageFullName -ErrorAction Stop
                Log-Change "Removed: $($pkg.Name)"
                $removed++
            } catch {
                Log-Skip "Could not remove $($pkg.Name) (system app or in use)."
                $failed++
            }
        }
    }
    Log-OK "Bloatware pass complete. Removed: $removed, Skipped: $failed."
    Log-Info 'Reinstall any app from Microsoft Store if you change your mind.'
}

function Restore-Bloatware {
    Write-Section 'Bloatware restore'
    Log-Warn 'Bloatware UWP apps must be reinstalled manually from Microsoft Store.'
    Log-Info 'Search for the app name in the Store, click Install.'
}
