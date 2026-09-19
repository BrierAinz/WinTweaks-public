<div align="center">

<img src="./assets/banner.svg" width="100%" alt="WinTweaks - inspectable Windows optimization plans">

<br>

[![Safety](https://img.shields.io/badge/SAFETY-plan--only-73C2FB?style=flat-square)](./README.md#important)
[![Dry run](https://img.shields.io/badge/ENTRYPOINT-DryRun-9BE28F?style=flat-square)](./README.md#quick-start)
[![CI](https://img.shields.io/github/actions/workflow/status/BrierAinz/WinTweaks-public/ps-syntax.yml?branch=main&style=flat-square&label=PowerShell%20Syntax)](https://github.com/BrierAinz/WinTweaks-public/actions)
[![Rollback](https://img.shields.io/badge/ROLLBACK-contract--first-D6B86A?style=flat-square)](./README.md#plan-and-state-contract)
[![License](https://img.shields.io/github/license/BrierAinz/WinTweaks-public?style=flat-square)](./LICENSE)

<h3>Inspectable Windows optimization plans with explicit rollback boundaries.</h3>

</div>

# WinTweaks

> **Pre-release Windows optimization toolkit.** The project is being hardened toward a public/open-source release with an emphasis on dry-run planning, reversibility and clear refusal paths.

The design goal is straightforward: make every tweak inspectable, reversible where technically possible, and backed by an explicit rollback or refusal path rather than opaque "optimizer" behavior.

<img src="./assets/safety-map.svg" width="100%" alt="WinTweaks safety flow: plan, inspect, verify and only then apply">

**Current repository status:** public-safe snapshot · plan-only · mutation paths fail closed pending disposable-VM verification.

---

## ⚠️ Important

- **Current safety state: plan-only.** `-Mode DryRun` is the only enabled
  entrypoint. Safe/Competitive/Full fail closed before loading mutating code
  until exact live capture and restore are verified in a disposable VM.
- DryRun does not require Administrator and creates no logs or backups.
- Appx removal is classified `manual-external`, not automatically reversible.
- **Create a manual restore point** before first run: `sysdm.cpl` → System
  Protection → Create. The script does this automatically when it can.
- **Test on a non-production machine first** if you're paranoid.
- **You break it, you own both halves.** MIT licensed, no warranty.

---

## 🚀 Quick Start

Only the following command is currently enabled; the historical apply examples
below are retained as design documentation and fail closed before mutation.

```powershell
.\WinTweaks.ps1 -Mode DryRun

# Historical apply commands (currently disabled):
# From an elevated PowerShell (Win+X → "Terminal (Admin)")
cd "C:\path\to\WinTweaks"
Set-ExecutionPolicy -Scope Process Bypass
.\WinTweaks.ps1 -Mode Safe          # Conservative, no-regret tweaks
.\WinTweaks.ps1 -Mode Competitive   # Aggressive, max FPS, may break some things
.\WinTweaks.ps1 -Mode Full          # Everything including privacy/telemetry

# To undo everything:
.\WinTweaks-Restore.ps1
```

The script writes to `logs/` and backs up every registry value to
`backups/<timestamp>.reg` before touching it. You can audit everything.

That paragraph describes the disabled legacy apply path. DryRun performs no
filesystem or host writes, and the legacy restore is not certified exact.

### Plan and state contract

`src/Plan.ps1` builds a pure, versioned plan for each mode. Plans describe the
operation and its required recovery data without loading any module that can
change the host. `src/State.ps1` defines the versioned, typed before-state,
validates it, saves it atomically as UTF-8 JSON, and restores it only through
injected adapters followed by semantic readback verification.

The state contract covers exact registry value kinds and absence, service
startup/running state, BCD presence/value, and active power/hibernation/settings.
Appx removal is explicitly marked `manual-external`. Until live capture and
provider adapters have been verified in a disposable VM, all apply modes fail
before `Core.ps1` or any mutating module is loaded. The legacy restore script is
retained for historical compatibility but is not an exact rollback mechanism.

---

## 🧠 Modes Explained

| Mode | What it does | Risk | Expected gain |
|------|--------------|------|---------------|
| **Safe** | Disable bloat services, Ultimate power plan, disable Game DVR, mouse acceleration, network throttling off | 🟢 None | 3-8% 1% lows, lower input lag |
| **Competitive** | Safe + disable SysMain/Superfetch, MPO off, HAGS on, BCD timer tweaks, Nagle off, NIC power off, mouse polling optimization | 🟡 Some games/streaming tools may misbehave | 5-15% on poorly configured systems |
| **Full** | Competitive + telemetry off, Cortana removed, bloat UWP apps uninstalled, all visual effects off | 🔴 Some Windows features broken (search, store apps) | Same FPS as Competitive + cleaner system |

> **Honest numbers:** if you already have a clean Windows install with the
> NVIDIA/AMD drivers installed, you will see **0-5% improvement**. The
> biggest gains come from removing factory bloat (McAfee, Candy Crush, etc.)
> and fixing misconfigured power plans.

---

## 🔧 Tweaks Reference

### Power (all modes)

- **Ultimate Performance power plan** — unlocks the hidden plan and activates
  it. Default Balanced/High Performance plans throttle CPU. Source: Microsoft
  *powercfg* docs.
- **Disable hibernation** (`powercfg -h off`) — frees 4-32 GB of disk, slightly
  faster shutdown. You lose Hibernate as a power option (Sleep still works).
- **Disable Windows wake timers** — prevents scheduled tasks from waking the
  PC during gameplay.
- **USB selective suspend → Disabled** — prevents USB power saving which
  can stutter keyboards/mice/headsets.

### Services (Safe+)

Disabled services and **why** (all safe on a gaming desktop with internet):

| Service | Why disable |
|---------|-------------|
| `DiagTrack` | Telemetry, sends data to MS |
| `dmwappushservice` | WAP push messages (legacy) |
| `SysMain` | Superfetch — useful on HDD, **harmful on SSD + low RAM gaming rigs** |
| `WSearch` | Windows Search indexer — heavy disk usage |
| `MapsBroker` | Downloads map tiles, runs in background |
| `lfsvc` | Geolocation service |
| `XblGameSave` / `XboxNetApiSvc` / `XboxGipSvc` | Xbox sync, useless on PC |
| `WMPNetworkSvc` | Media Player network sharing |
| `PrintSpooler` | If you don't print |
| `Fax` | Fax service (it's 2026) |
| `RemoteRegistry` | Remote registry access (security risk) |
| `TabletInputService` | Touch/pen input |
| `WerSvc` | Windows Error Reporting (you don't need this) |
| `PcaSvc` | Program Compatibility Assistant |
| `SCardSvr` | Smart cards (you don't have one) |
| `WbioSrvc` | Biometric (you don't have one) |
| `RetailDemo` | Retail demo content |
| `Sgrmbroker` | System Guard runtime monitor |

### Registry: Gaming (all modes)

- **GameDVR / Game Bar OFF** — Windows' built-in recording overlay steals
  5-15% of GPU on some games. Source: MS docs, community testing.
- **Hardware-Accelerated GPU Scheduling (HAGS)** — let GPU manage its own
  memory. Helps on RTX 20+/RX 6000+. **Requires reboot.**
- **Games task in SystemProfile** — bump GPU Priority to 8, Priority to 6.
  Tells Windows scheduler to favor games. Source: MS `SystemProfile\Tasks\Games`.
- **NetworkThrottlingIndex = 0xFFFFFFFF** — disable multimedia network
  throttling. Source: MS KB.

### Registry: Input (all modes)

- **Disable mouse acceleration** — `MouseSpeed`, `MouseThreshold1/2` to 0.
  Equivalent to "Enhance pointer precision" OFF in Control Panel, but harder
  for apps to re-enable. **Use raw input in games too** for full effect.
- **Disable Sticky Keys / Filter Keys nag** — `HKCU\...\Accessibility`.

### Registry: Network (Competitive+)

- **TcpAckFrequency=1, TCPNoDelay=1** — Nagle's algorithm off. Lower latency
  for small packets (mouse inputs, game ticks). Hurts bulk throughput — fine
  for gaming, **bad for file transfers**.
- **NetworkThrottlingIndex = ffffffff** — disable scheduler's network
  throttling.
- **Disable TCP auto-tuning** (optional, in script) — only if you have a
  custom MTU.

### Boot Config (Competitive+)

Run via `bcdedit`. **All require reboot.**

- `disabledynamictick yes` — disable HPET migration, use TSC.
- `useplatformtick yes` — use platform timer.
- `tscsyncpolicy enhanced` — better TSC sync across cores.
- `disabledhcp yes` — skip DHCP from boot (unrelated to gaming but harmless).

### Bloatware Removal (Full only)

Uninstalls default UWP apps: Candy Crush, Disney+, TikTok, Spotify ad,
LinkedIn, Microsoft Solitaire, etc. Uses `Get-AppxPackage` and removes for
**current user only** (system apps are protected). Reversible by reinstalling
from Microsoft Store.

### MPO Disable (Competitive+)

`HKLM\SOFTWARE\Microsoft\Windows\.../MultiPlaneOverlay\...` = 0

Disables Multi-Plane Overlay. **Fixes for:**
- Chrome/firefox/edge flicker on Win11 22H2+
- Random stutter on RTX 30/40 + some drivers
- Black screen flashes

**Risk:** very rarely breaks some compositing. Most people never notice.

### Visual Effects (Full only)

Sets `SystemPropertiesPerformance` to "Adjust for best performance" then
re-enables **smooth edges of screen fonts** (ClearType) for readability.
You lose: window animations, taskbar transparency, fade effects.

---

## 📁 Project Structure

```
WinTweaks/
├── README.md                  ← you are here
├── WinTweaks.ps1              ← main entry point
├── WinTweaks-Restore.ps1      ← undo script
├── src/                       ← tweak modules (sourced by main script)
│   ├── Core.ps1               ← admin check, logging, backup, restore point
│   ├── Plan.ps1               ← pure versioned plans; no host I/O
│   ├── State.ps1              ← typed before-state and adapter-based restore
│   ├── PowerPlan.ps1
│   ├── Services.ps1
│   ├── Registry-Gaming.ps1
│   ├── Registry-Input.ps1
│   ├── Registry-Network.ps1
│   ├── BCD.ps1
│   ├── Bloatware.ps1
│   ├── MPO.ps1
│   └── VisualEffects.ps1
├── tests/                     ← dry-run/fail-closed and state round-trip tests
├── backups/                   ← auto-populated with .reg files (legacy apply)
└── logs/                      ← auto-populated with .log files
```

---

## 🧪 What I Verified

| Tweak | Source / Tested |
|-------|-----------------|
| Ultimate Performance GUID | Microsoft `powercfg` official docs |
| GameDVR registry path | Microsoft Game Bar docs, verified on Win10/11 |
| `MouseSpeed` etc. | Microsoft KB 2688847, Chris Titus Tech |
| `SystemProfile\Tasks\Games` keys | Multiple community sources, MS intern forum posts |
| `bcdedit /set useplatformtick` | Microsoft BCD documentation |
| Services to disable | AtlasOS / ReviOS / Ghost Spectre service lists (cross-referenced) |
| MPO registry path | Microsoft DirectX docs, NVIDIA/AMD community posts |

I did **not** invent these. They're well-documented. The NideOS marketing
is the lie, not the tweaks themselves.

---

## 🤝 Credits / Sources

- Chris Titus Tech — Windows utility philosophy
- AtlasOS / ReviOS / Ghost Spectre — debloat service lists
- Microsoft Docs — `powercfg`, `bcdedit`, registry key meanings
- Carrot Industries / OptimalWindows / TechPowerUp forum wisdom
- NideOS — for inspiring the name "the real one"

---

## 📜 License

MIT. Do what you want. If you sell this, you're a con artist. If you share
it, you're helping.
