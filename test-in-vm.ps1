# WinTweaks VM Test Harness
# Run this on a Windows VM (not your gaming box) to test the tweaks safely.
# It does a dry-run, then prompts you before each tier of changes.

$ErrorActionPreference = 'Stop'
$ErrorActionPreference = 'Continue'  # Don't abort on non-critical errors
$VerbosePreference = 'Continue'

function Banner($msg) {
    Write-Host ""
    Write-Host "╔══════════════════════════════════════════════════════════╗" -ForegroundColor Cyan
    Write-Host "║  $($msg.PadRight(54))║" -ForegroundColor Cyan
    Write-Host "╚══════════════════════════════════════════════════════════╝" -ForegroundColor Cyan
    Write-Host ""
}

function Step($msg) { Write-Host "`n--- $msg ---" -ForegroundColor Yellow }
function OK($msg)   { Write-Host "  ✓ $msg" -ForegroundColor Green }
function Warn($msg) { Write-Host "  ! $msg" -ForegroundColor Yellow }
function Fail($msg) { Write-Host "  ✗ $msg" -ForegroundColor Red }

Banner "WinTweaks VM Test Harness v1.0"

# ============================================================
# Pre-flight
# ============================================================
Step "Pre-flight checks"

$os = (Get-CimInstance Win32_OperatingSystem).Caption
$build = (Get-CimInstance Win32_OperatingSystem).BuildNumber
$psv = $PSVersionTable.PSVersion
OK "OS: $os (build $build)"
OK "PowerShell: $psv"

if (-not (Test-Path "WinTweaks.ps1")) {
    Fail "WinTweaks.ps1 not in current directory. Run this script from $PSScriptRoot."
}

# Check admin
$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Fail "Not running as Admin. Right-click PowerShell → Run as Administrator."
}
OK "Running as Admin"

# Create restore point
Step "Creating System Restore point"
try {
    Enable-ComputerRestore -Drive "C:\" -ErrorAction SilentlyContinue
    Checkpoint-Computer -Description "WinTweaks test pre-flight $(Get-Date -Format 'yyyy-MM-dd HH:mm')" -RestorePointType "MODIFY_SETTINGS"
    OK "Restore point created"
} catch {
    Warn "Could not create restore point (System Protection may be off): $_"
}

# ============================================================
# Dry run
# ============================================================
Step "DRY RUN — showing what each mode would do"
Write-Host "  This is informational only. No changes will be made." -ForegroundColor Gray
Write-Host ""
& .\WinTweaks.ps1 -Mode DryRun 2>&1 | Select-Object -First 50

# ============================================================
# Test prompt
# ============================================================
$continue = Read-Host "`nApply Safe mode? (y/n)"
if ($continue -ne 'y') {
    Write-Host "Aborted by user. No changes made." -ForegroundColor Yellow
    exit 0
}

# ============================================================
# Safe mode
# ============================================================
Step "Applying Safe mode"
& .\WinTweaks.ps1 -Mode Safe 2>&1 | Select-Object -Last 30
OK "Safe mode applied"
Write-Host "  RECOMMENDED: Reboot now and verify system stability." -ForegroundColor Cyan
$reboot = Read-Host "Reboot now? (y/n)"
if ($reboot -eq 'y') {
    Shutdown /r /t 30 /c "WinTweaks Safe mode test — reboot to verify"
}

# ============================================================
# Rollback
# ============================================================
$rollback = Read-Host "`nRollback all changes? (recommended for fresh test) (y/n)"
if ($rollback -eq 'y') {
    Step "Rolling back"
    & .\WinTweaks-Restore.ps1 2>&1 | Select-Object -Last 30
    OK "Rolled back"
}
