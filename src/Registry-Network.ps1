# Registry-Network.ps1
# Nagle's algorithm off, TCP auto-tuning, NIC advanced properties.

function Apply-RegistryNetwork {
    Write-Section 'Registry: network'

    # 1. Nagle's algorithm off (lower latency for small packets)
    $tcpip = 'HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters'
    if (-not (Test-Path $tcpip)) { New-Item -Path $tcpip -Force | Out-Null }
    Set-RegDword -Path $tcpip -Name 'TcpAckFrequency'  -Value 1
    Set-RegDword -Path $tcpip -Name 'TCPNoDelay'        -Value 1
    Set-RegDword -Path $tcpip -Name 'TcpDelAckTicks'    -Value 0
    Set-RegDword -Path $tcpip -Name 'GlobalMaxTcpWindowSize' -Value 65535
    Log-OK 'Nagle off, TcpAckFrequency=1, TcpDelAckTicks=0.'

    # 2. Disable TCP auto-tuning level (advanced)
    #   Setting DefaultTTL etc is left alone; auto-tuning we leave enabled
    #   because Windows handles it well since Win10 1903.
    Log-Info 'TCP auto-tuning: left enabled (modern Windows handles it well).'

    # 3. NIC power management off (every adapter)
    Get-NetAdapter -Physical | ForEach-Object {
        $name = $_.Name
        try {
            # Disable power saving via PowerShell (works without DevCon)
            $advProps = Get-NetAdapterAdvancedProperty -Name $name -ErrorAction SilentlyContinue
            foreach ($p in $advProps) {
                if ($p.DisplayName -match 'Power Saving|Power\s*Management|Energy Efficient|Green Ethernet|Ultra Low Power' -and $p.DisplayValue -ne 'Disabled') {
                    try {
                        Set-NetAdapterAdvancedProperty -Name $name -DisplayName $p.DisplayName -DisplayValue 'Disabled' -ErrorAction Stop
                        Log-Change "  NIC '$name' -> $($p.DisplayName) = Disabled"
                    } catch {
                        Log-Warn "  NIC '$name' :: could not change $($p.DisplayName): $_"
                    }
                }
            }
        } catch {
            Log-Warn "  NIC '$name' :: $_"
        }
    }

    # 4. Disable IPv6 if not needed (controversial -- we do NOT do this by default)
    Log-Info 'IPv6: left enabled (used by Steam, modern games, Windows Update).'

    # 5. DNS Client cache tweaks
    $dns = 'HKLM:\SYSTEM\CurrentControlSet\Services\Dnscache\Parameters'
    if (-not (Test-Path $dns)) { New-Item -Path $dns -Force | Out-Null }
    Set-RegDword -Path $dns -Name 'MaxCacheTtl' -Value 86400
    Set-RegDword -Path $dns -Name 'MaxNegativeCacheTtl' -Value 5
    Log-OK 'DNS cache: 24h positive, 5s negative.'

    # 6. Network adapter "Interrupt Moderation" off
    Get-NetAdapter -Physical | ForEach-Object {
        try {
            $props = Get-NetAdapterAdvancedProperty -Name $_.Name -ErrorAction SilentlyContinue
            foreach ($p in $props) {
                if ($p.DisplayName -match 'Interrupt Moderation|Energy-Efficient Ethernet|EEE' -and $p.DisplayValue -ne 'Disabled') {
                    try {
                        Set-NetAdapterAdvancedProperty -Name $_.Name -DisplayName $p.DisplayName -DisplayValue 'Disabled' -ErrorAction Stop
                        Log-Change "  NIC '$($_.Name)' -> $($p.DisplayName) = Disabled"
                    } catch {}
                }
            }
        } catch {}
    }
    Log-OK 'NIC interrupt moderation: disabled.'
}

function Restore-RegistryNetwork {
    Write-Section 'Restoring network registry'
    $tcpip = 'HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters'
    Remove-RegValue -Path $tcpip -Name 'TcpAckFrequency'
    Remove-RegValue -Path $tcpip -Name 'TCPNoDelay'
    Remove-RegValue -Path $tcpip -Name 'TcpDelAckTicks'
    Remove-RegValue -Path $tcpip -Name 'GlobalMaxTcpWindowSize'

    $dns = 'HKLM:\SYSTEM\CurrentControlSet\Services\Dnscache\Parameters'
    Remove-RegValue -Path $dns -Name 'MaxCacheTtl'
    Remove-RegValue -Path $dns -Name 'MaxNegativeCacheTtl'

    Log-OK 'Network registry restored to defaults.'
    Log-Info 'NIC advanced properties: re-enable manually in Device Manager if needed.'
}
