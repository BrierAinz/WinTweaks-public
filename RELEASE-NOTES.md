# WinTweaks v1.0 — Initial Release

Open-source Windows gaming optimization toolkit. Replaces the $50-200 services
like NideOS with a documented, reversible, MIT-licensed set of registry tweaks,
service hardening, and power plan optimizations.

## What's in the box

- **3 modes** with progressive risk/reward:
  - **Safe** — 26 services disabled, Ultimate power plan, mouse accel off, Game DVR off
  - **Competitive** — Safe + SysMain off, MPO off, HAGS on, BCD timer tweaks, Nagle off, NIC power off
  - **Full** — Competitive + telemetry off, bloat UWP apps removed, Cortana off, visual FX off
- **Self-healing registry backups** with type-aware restore
- **3 rollback paths**: granular reg log, system restore point, or selective Restore-* helpers
- **Honest documentation** — no fake benchmarks, no "10x FPS" claims

## Honest numbers

If you already have a clean Windows install with NVIDIA/AMD drivers installed,
expect **0-5% improvement**. The biggest gains come from removing factory bloat
(McAfee, Candy Crush, etc.) and fixing misconfigured power plans.

## Tested on

- Windows 10 22H2
- Windows 11 23H2

## Files

- `WinTweaks.ps1` — main script
- `WinTweaks-Restore.ps1` — full rollback
- `README.md` — full docs
- `src/` — 12 tweak modules (Power, Services, Registry, BCD, MPO, Bloatware, Privacy, etc.)
- `LICENSE` — MIT

## CI

GitHub Actions runs PowerShell syntax check on every push and PR.

## Caveats

- **Run as Administrator.** The script refuses to run otherwise.
- **Create a restore point** before first run. The script can do this automatically when System Protection is on.
- **Test on a non-production machine first** if you're paranoid.
- You break it, you own both halves. MIT licensed, no warranty.
