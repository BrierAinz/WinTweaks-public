<picture><source media="(prefers-color-scheme: light)" srcset="./assets/hero-dia.svg"><img src="./assets/hero-noche.svg" width="100%" alt="WinTweaks · A watchmaker’s clock"></picture>

[Español](./README.es.md)

**Preview Windows settings changes without applying them.**

Run WinTweaks in PowerShell to compare three plans. Competitive adds network settings to Safe. Full adds privacy settings too. DryRun needs no administrator rights and creates no logs or backups.

<picture><source media="(prefers-color-scheme: light)" srcset="./assets/badges-dia.svg"><img src="./assets/badges-noche.svg" width="100%" alt="PowerShell · Plan only · MIT"></picture>

<img src="./assets/terminal.png" width="100%" alt="Safe, Competitive and Full all report False for MutatesSystem and RequiresAdministrator">

Only DryRun is enabled. Actual output of `.\WinTweaks.ps1 -Mode DryRun | Format-Table Mode,MutatesSystem,RequiresAdministrator`. These rows describe plans. All three apply modes are disabled.

## Why use it?

See which settings a mode would touch and where automatic recovery stops. Removing an Appx package, for example, requires manual follow-up.

## First minute · Quick start

Open PowerShell in the repository directory. No administrator rights are required for this command.

```powershell
.\WinTweaks.ps1 -Mode DryRun
```

Inspect the plan before considering any changes. [PowerShell syntax checks](https://github.com/BrierAinz/WinTweaks-public/actions) cover syntax only.

<picture><source media="(prefers-color-scheme: light)" srcset="./assets/divider-dia.svg"><img src="./assets/divider-noche.svg" width="100%" alt=""></picture>

<p><picture><source media="(prefers-color-scheme: light)" srcset="./assets/flow-dia.svg"><img src="./assets/flow-noche.svg" width="100%" alt="DryRun → plan → inspect"></picture></p>

## How the plan works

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



## Important

Safe, Competitive and Full refuse to run before loading the mutation modules. Legacy restore cannot guarantee exact recovery. No performance gain has been established for this snapshot.

## Roadmap

Verify capture and restore in a disposable VM before enabling any apply path. Appx removal remains `manual-external`.

## Historical reference

The entries below describe the disabled implementation. They are not instructions for changing your machine. The original procedure called for a manual restore point (`sysdm.cpl` → System Protection → Create) and testing away from production. The legacy apply path attempted restore-point creation, wrote to `logs/` and exported registry backups to `backups/<timestamp>.reg`.

<details>
<summary>Disabled PowerShell commands and legacy restore</summary>

```text
# Historical apply commands (currently disabled):
# From an elevated PowerShell (Win+X → "Terminal (Admin)")
cd "PROJECT_DIR"
Set-ExecutionPolicy -Scope Process Bypass
.\WinTweaks.ps1 -Mode Safe          # Legacy baseline
.\WinTweaks.ps1 -Mode Competitive   # May affect other applications
.\WinTweaks.ps1 -Mode Full          # Everything including privacy/telemetry

# Legacy partial recovery:
.\WinTweaks-Restore.ps1
```

</details>

### Modes explained

| Disabled mode | Proposed changes | Risks to review |
|---|---|---|
| Safe | Services, Ultimate Performance, Game DVR, mouse acceleration and network throttling | Power use and loss of service functionality |
| Competitive | Safe plus SysMain, MPO, HAGS, BCD timers, Nagle, NIC power and mouse polling | Games and streaming tools may misbehave |
| Full | Competitive plus telemetry, Cortana, UWP apps and visual effects | Search and Store apps may break |

## Tweaks Reference

### Power (all modes)

- **Ultimate Performance power plan** — unlocks the hidden plan and activates
  it. Default Balanced/High Performance plans throttle CPU. Source: Microsoft
  *powercfg* docs.
- **Disable hibernation** (`powercfg -h off`) — removes the hibernation file. You lose Hibernate as a power option (Sleep still works).
- **Disable Windows wake timers** — prevents scheduled tasks from waking the
  PC during gameplay.
- **USB selective suspend → Disabled** — prevents USB power saving which
  can stutter keyboards/mice/headsets.

### Services (Safe+)

Services targeted by the legacy modes. Check dependencies before considering any service change.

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
| `WerSvc` | Windows Error Reporting |
| `PcaSvc` | Program Compatibility Assistant |
| `SCardSvr` | Smart cards |
| `WbioSrvc` | Biometric |
| `RetailDemo` | Retail demo content |
| `Sgrmbroker` | System Guard runtime monitor |

### Registry: Gaming (all modes)

- **GameDVR / Game Bar OFF** — targets background recording. Source: MS docs, community testing.
- **Hardware-Accelerated GPU Scheduling (HAGS)** — let GPU manage its own
  memory. Results depend on the GPU and driver. **Requires reboot.**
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
- `disabledhcp yes` — skip DHCP from boot.

### Bloatware Removal (Full only)

Uninstalls default UWP apps: Candy Crush, Disney+, TikTok, Spotify ad,
LinkedIn, Microsoft Solitaire, etc. Uses `Get-AppxPackage` and removes for
**current user only** (system apps are protected). Recovery may require manual reinstallation from the Microsoft Store.

### MPO Disable (Competitive+)

`HKLM\SOFTWARE\Microsoft\Windows\.../MultiPlaneOverlay\...` = 0

Disables Multi-Plane Overlay. Reported symptoms under investigation include
- Chrome/firefox/edge flicker on Win11 22H2+
- Random stutter on RTX 30/40 + some drivers
- Black screen flashes

**Risk:** may disrupt desktop compositing.

### Visual Effects (Full only)

Sets `SystemPropertiesPerformance` to "Adjust for best performance" then
re-enables **smooth edges of screen fonts** (ClearType) for readability.
You lose: window animations, taskbar transparency, fade effects.

---

## Project Structure

```
WinTweaks/
├── README.md                  ← you are here
├── WinTweaks.ps1              ← main entry point
├── WinTweaks-Restore.ps1      ← legacy restore script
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
└── logs/                      ← auto-populated with .log files (legacy apply)
```

---

## Reference sources

| Tweak | Source / Tested |
|-------|-----------------|
| Ultimate Performance GUID | Microsoft `powercfg` official docs |
| GameDVR registry path | Microsoft Game Bar docs, verified on Win10/11 |
| `MouseSpeed` etc. | Microsoft KB 2688847, Chris Titus Tech |
| `SystemProfile\Tasks\Games` keys | Multiple community sources, MS intern forum posts |
| `bcdedit /set useplatformtick` | Microsoft BCD documentation |
| Services to disable | AtlasOS / ReviOS / Ghost Spectre service lists (cross-referenced) |
| MPO registry path | Microsoft DirectX docs, NVIDIA/AMD community posts |

## Credits / Sources

- Chris Titus Tech — Windows utility philosophy
- AtlasOS / ReviOS / Ghost Spectre — debloat service lists
- Microsoft Docs — `powercfg`, `bcdedit`, registry key meanings
- Carrot Industries / OptimalWindows / TechPowerUp forum wisdom

## License

[MIT](./LICENSE) · No warranty.
