# Core.ps1
# Helpers: admin check, logging, registry backup, system restore point.
# Sourced by WinTweaks.ps1 and WinTweaks-Restore.ps1.

$Script:ProjectRoot = Split-Path -Parent $PSScriptRoot
$Script:LogDir      = Join-Path $Script:ProjectRoot 'logs'
$Script:BackupDir   = Join-Path $Script:ProjectRoot 'backups'
$Script:Timestamp   = Get-Date -Format 'yyyyMMdd-HHmmss'
$Script:LogFile     = Join-Path $Script:LogDir "wintweaks-$Script:Timestamp.log"
$Script:RegBackup   = Join-Path $Script:BackupDir "wintweaks-$Script:Timestamp.reg"

# Ensure dirs exist (also when sourced from a UNC path or read-only share)
@($Script:LogDir, $Script:BackupDir) | ForEach-Object {
    if (-not (Test-Path $_)) { New-Item -ItemType Directory -Path $_ -Force | Out-Null }
}

function Assert-Administrator {
    $id = [Security.Principal.WindowsIdentity]::GetCurrent()
    $pr = New-Object Security.Principal.WindowsPrincipal($id)
    if (-not $pr.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
        Write-Host ''
        Write-Host '  [X] Need to run as Administrator.' -ForegroundColor Red
        Write-Host '      Right-click PowerShell -> Run as Administrator.' -ForegroundColor Yellow
        Write-Host ''
        exit 1
    }
}

function Assert-Windows {
    if ($env:OS -ne 'Windows_NT') {
        Write-Host ''
        Write-Host '  [X] This toolkit is for Windows. Detected: $env:OS' -ForegroundColor Red
        Write-Host ''
        exit 1
    }
}

function Write-Banner {
    $banner = @'

  __        __ ___  _    _ _____   __        _______        _      
  \ \      / /|_ _|| |  | | ____|  \ \      / / ____| ___  | | ___ 
   \ \ /\ / /  | | | |__| |  _|    \ \ /\ / /|  _|  / _ \ | |/ _ \
    \ V  V /   | | |  __  | |___    \ V  V / | |___| (_) || |  __/
     \_/\_/   |___||_|  |_|_____|    \_/\_/  |_____|\___/ |_|\___|
                                                                  
  Open-source Windows gaming tweaks. The real one.
'@
    Write-Host $banner -ForegroundColor Cyan
}

function Write-Section {
    param([string]$Name)
    Write-Host ''
    Write-Host "  -- $Name --" -ForegroundColor DarkCyan
}

function Log-Info    { param($m) Write-Host "  [i] $m" -ForegroundColor Cyan;       "INFO  $m" | Out-File $Script:LogFile -Append }
function Log-OK      { param($m) Write-Host "  [OK] $m" -ForegroundColor Green;      "OK    $m" | Out-File $Script:LogFile -Append }
function Log-Warn    { param($m) Write-Host "  [!] $m" -ForegroundColor Yellow;      "WARN  $m" | Out-File $Script:LogFile -Append }
function Log-Err     { param($m) Write-Host "  [X] $m" -ForegroundColor Red;          "ERROR $m" | Out-File $Script:LogFile -Append }
function Log-Skip    { param($m) Write-Host "  [-] $m" -ForegroundColor DarkGray;     "SKIP  $m" | Out-File $Script:LogFile -Append }
function Log-Change  { param($m) Write-Host "  [+] $m" -ForegroundColor Magenta;     "CHANGE $m" | Out-File $Script:LogFile -Append }

function New-RestorePoint {
    [CmdletBinding()]
    param([string]$Description = "WinTweaks pre-apply snapshot")

    try {
        # Ensure System Protection is enabled on C:
        $sysDrive = $env:SystemDrive
        Enable-ComputerRestore -Drive "$($sysDrive)\" -ErrorAction SilentlyContinue

        Checkpoint-Computer -Description $Description -RestorePointType "MODIFY_SETTINGS" -ErrorAction Stop
        Log-OK "Restore point created: $Description"
        return $true
    } catch {
        Log-Warn "Could not create restore point (run 'sysdm.cpl' -> System Protection -> Configure and enable). Continuing."
        return $false
    }
}

function Backup-RegistryValue {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [string]$Path,
        [Parameter(Mandatory)] [string]$Name
    )

    if (-not (Test-Path 'HKLM:') -and -not (Test-Path 'HKCU:')) {
        # Not on Windows; nothing to do. Caller should have asserted.
        return
    }

    $regPath = $Path -replace '^HKLM:\\', 'HKEY_LOCAL_MACHINE\' `
                      -replace '^HKCU:\\', 'HKEY_CURRENT_USER\'

    try {
        $value = Get-ItemProperty -Path $Path -Name $Name -ErrorAction Stop
        $rawValue = $value.$Name
        # Escape pipe characters in the value to keep the pipe-delimited log format unambiguous.
        # We use a backslash-escape: '|' -> '\|' on the way out, and undo on restore.
        $valueStr = if ($null -eq $rawValue) { '' } else { [string]$rawValue -replace '\\', '\\\\' -replace '\|', '\|' }
        $typeName = if ($null -eq $rawValue) { 'String' } else { $rawValue.GetType().Name }
        # Append to a single .reg-style log file
        $line = "REG|{0}|{1}|{2}|{3}" -f $Path, $Name, $valueStr, $typeName
        $line | Out-File $Script:RegBackup -Append
    } catch {
        # Value doesn't exist yet - record a "tombstone" so restore knows
        $line = "TOMBSTONE|$Path|$Name"
        $line | Out-File $Script:RegBackup -Append
    }
}

function Set-RegDword {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [string]$Path,
        [Parameter(Mandatory)] [string]$Name,
        [Parameter(Mandatory)] [int]   $Value
    )
    if (-not (Test-Path $Path)) { New-Item -Path $Path -Force | Out-Null }
    Backup-RegistryValue -Path $Path -Name $Name
    Set-ItemProperty -Path $Path -Name $Name -Value $Value -Type DWord -Force
    Log-Change "DWORD  $Path\$Name = $Value"
}

function Set-RegString {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [string]$Path,
        [Parameter(Mandatory)] [string]$Name,
        [Parameter(Mandatory)] [string]$Value
    )
    if (-not (Test-Path $Path)) { New-Item -Path $Path -Force | Out-Null }
    Backup-RegistryValue -Path $Path -Name $Name
    Set-ItemProperty -Path $Path -Name $Name -Value $Value -Force
    Log-Change "STRING  $Path\$Name = $Value"
}

function Set-RegBinary {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [string]$Path,
        [Parameter(Mandatory)] [string]$Name,
        [Parameter(Mandatory)] [byte[]]$Value
    )
    if (-not (Test-Path $Path)) { New-Item -Path $Path -Force | Out-Null }
    Backup-RegistryValue -Path $Path -Name $Name
    Set-ItemProperty -Path $Path -Name $Name -Value $Value -Force
    Log-Change "BINARY  $Path\$Name ($($Value.Length) bytes)"
}

function Remove-RegValue {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [string]$Path,
        [Parameter(Mandatory)] [string]$Name
    )
    if (Test-Path $Path) {
        if ((Get-Item -Path $Path).Property -contains $Name) {
            Backup-RegistryValue -Path $Path -Name $Name
            Remove-ItemProperty -Path $Path -Name $Name -Force -ErrorAction SilentlyContinue
            Log-Change "REMOVED  $Path\$Name"
        } else {
            Log-Skip "$Path\$Name (not present)"
        }
    }
}

function Set-ServiceState {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [string]$Name,
        [Parameter(Mandatory)] [ValidateSet('Disabled','Manual','Automatic')] [string]$Startup,
        [bool]$Stop = $true
    )

    $svc = Get-Service -Name $Name -ErrorAction SilentlyContinue
    if (-not $svc) {
        Log-Skip "Service '$Name' not found on this Windows build."
        return
    }

    # Backup current startup type
    $line = "SVC|$Name|$($svc.StartType)"
    $line | Out-File $Script:RegBackup -Append

    try {
        Set-Service -Name $Name -StartupType $Startup -ErrorAction Stop
        if ($Stop -and $svc.Status -eq 'Running') {
            Stop-Service -Name $Name -Force -ErrorAction Stop
        }
        Log-Change "Service '$Name' -> $Startup (stopped: $Stop)"
    } catch {
        Log-Warn "Failed to set service '$Name': $_"
    }
}

function Invoke-BcdEdit {
    [CmdletBinding()]
    param([string]$Argument)
    $line = "BCD|$Argument"
    $line | Out-File $Script:RegBackup -Append
    $out = & bcdedit.exe /set $Argument 2>&1
    if ($LASTEXITCODE -eq 0) {
        Log-Change "bcdedit /set $Argument"
    } else {
        Log-Warn "bcdedit /set $Argument -> $out"
    }
}

# Console size hint for nicer output on small terminals (PS 5.x syntax that actually works)
# NOTE: WindowSize is read-only in Windows PowerShell 5.x; only BufferSize is writable.
# Setting WindowSize on a console that doesn't have focus or that exceeds the screen will throw.
try {
    if ($Host.Name -eq 'ConsoleHost' -and $Host.UI.RawUI.WindowSize.Width -lt 100) {
        $raw = $Host.UI.RawUI
        # Resize the buffer to be at least 100 wide so wrapped output doesn't truncate
        if ($raw.BufferSize.Width -lt 100) {
            $newBuf = $raw.BufferSize
            $newBuf.Width = 100
            $raw.BufferSize = $newBuf
        }
        # Try to resize the window too; silently fail if the terminal disallows it.
        try {
            $newWin = $raw.WindowSize
            $newWin.Width = 100
            $raw.WindowSize = $newWin
        } catch { }
    }
} catch { }
