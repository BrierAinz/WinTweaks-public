# BCD.ps1
# bcdedit tweaks for timer accuracy. ALL require a reboot.

function Apply-BCD {
    Write-Section 'BCD: timer accuracy (reboot required)'

    Invoke-BcdEdit 'disabledynamictick yes'
    Invoke-BcdEdit 'useplatformtick yes'
    Invoke-BcdEdit 'tscsyncpolicy enhanced'
    Invoke-BcdEdit 'useplatformclock false'

    Log-Warn 'BCD changes take effect on next reboot. Restart when done.'
}

function Restore-BCD {
    Write-Section 'Restoring BCD'
    Invoke-BcdEdit 'disabledynamictick no'
    Invoke-BcdEdit 'useplatformtick no'
    Invoke-BcdEdit 'useplatformclock true'
    # tscsyncpolicy is the default, no explicit restore needed
    Log-OK 'BCD restored. Reboot to apply.'
}
