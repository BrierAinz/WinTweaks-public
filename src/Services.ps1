# Services.ps1
# Disable Windows bloat services. All are safe on a gaming desktop.

$Script:ServicesToDisable = @(
    @{ Name = 'DiagTrack';          Desc = 'Connected User Experiences & Telemetry' },
    @{ Name = 'dmwappushservice';   Desc = 'Device Management Wireless Application Protocol' },
    @{ Name = 'SysMain';            Desc = 'Superfetch (harmful on SSD + low RAM gaming rigs)' },
    @{ Name = 'WSearch';            Desc = 'Windows Search indexer' },
    @{ Name = 'MapsBroker';         Desc = 'Downloaded Maps Service' },
    @{ Name = 'lfsvc';              Desc = 'Geolocation Service' },
    @{ Name = 'XblGameSave';        Desc = 'Xbox Live Game Save' },
    @{ Name = 'XboxNetApiSvc';      Desc = 'Xbox Live Networking' },
    @{ Name = 'XboxGipSvc';         Desc = 'Xbox Accessory Management' },
    @{ Name = 'WMPNetworkSvc';      Desc = 'Windows Media Player Network Sharing' },
    @{ Name = 'PrintSpooler';       Desc = 'Print Spooler (only if you dont print)' },
    @{ Name = 'Fax';                Desc = 'Fax Service' },
    @{ Name = 'RemoteRegistry';     Desc = 'Remote Registry (security risk)' },
    @{ Name = 'TabletInputService'; Desc = 'Touch Keyboard / Handwriting Panel' },
    @{ Name = 'WerSvc';             Desc = 'Windows Error Reporting' },
    @{ Name = 'PcaSvc';             Desc = 'Program Compatibility Assistant' },
    @{ Name = 'SCardSvr';           Desc = 'Smart Card' },
    @{ Name = 'WbioSrvc';           Desc = 'Windows Biometric' },
    @{ Name = 'RetailDemo';         Desc = 'Retail Demo Service' },
    @{ Name = 'Sgrmbroker';         Desc = 'System Guard Runtime Monitor Broker' },
    @{ Name = 'CDPUserSvc';         Desc = 'Connected Devices Platform User' },
    @{ Name = 'OneSyncSvc';         Desc = 'Sync Host (Mail/Calendar/Contacts)' },
    @{ Name = 'UnistoreSvc';        Desc = 'User Data Storage' },
    @{ Name = 'PimIndexMaintenanceSvc'; Desc = 'Contact Data' },
    @{ Name = 'UserDataSvc';        Desc = 'User Data Access' },
    @{ Name = 'MessagingService';   Desc = 'Text messaging' }
)

function Apply-Services {
    Write-Section 'Disabling bloat services'
    foreach ($s in $Script:ServicesToDisable) {
        Set-ServiceState -Name $s.Name -Startup 'Disabled' -Stop $true
    }
    Log-OK "$($Script:ServicesToDisable.Count) services processed."
}

function Restore-Services {
    Write-Section 'Restoring bloat services to Manual'
    foreach ($s in $Script:ServicesToDisable) {
        Set-ServiceState -Name $s.Name -Startup 'Manual' -Stop $false
    }
    Log-OK "$($Script:ServicesToDisable.Count) services restored to Manual."
}
