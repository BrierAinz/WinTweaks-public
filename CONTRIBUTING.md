# Contributing

Thanks for considering a contribution to WinTweaks! Before you open a PR, please
read this quick guide.

## Code style

- **PowerShell:** follow the existing style. Use `Verb-Noun` cmdlet names,
  `[CmdletBinding()]` on functions, comment-based help on exported functions,
  4-space indentation (NO tabs).
- **Registry backups:** always call `Backup-RegistryValue` before
  `Set-Reg*` / `Remove-RegValue`. The restore depends on this.
- **Logging:** use `Log-Info` / `Log-OK` / `Log-Warn` / `Log-Err` — never
  `Write-Host` directly. This keeps output consistent and parseable.
- **Commit messages:** imperative mood, 50-char subject, blank line, wrapped body.
  Example:
  ```
  Add MPO disable for AMD GPUs

  AMD's MPO implementation has known frame-pacing bugs on multi-monitor
  setups. Disable via the same registry key as NVIDIA, no GPU detection needed.
  ```

## Adding a new tweak

1. Find the right `src/Registry-*.ps1` or `src/Services.ps1` module
2. Wrap your change in a function with a `Restore-*` counterpart
3. Wire it up in the appropriate `Mode` (Safe/Competitive/Full) in `WinTweaks.ps1`
4. Test with `.\WinTweaks.ps1 -Mode Safe` then `.\WinTweaks-Restore.ps1`
5. Verify the .reg backup file is created and is well-formed
6. Add a row to the "Tweaks Reference" section in README.md

## Testing

There's no automated test suite (yet — see #1). Manual testing on a VM is
the standard. If you have a Windows VM, please test both apply and restore.

## Pull request flow

1. Fork the repo, create a feature branch
2. Make your change
3. Test apply + restore end-to-end
4. Open a PR with a clear description
5. CI will run the PowerShell syntax check
6. Maintainer will review and merge

## Things that won't be accepted

- ❌ Tweaks without a documented rollback path
- ❌ NSFW or unethical registry modifications
- ❌ Telemetry that phones home to third parties
- ❌ Cryptominer or backdoor code
- ❌ Anything that violates the MIT license terms
