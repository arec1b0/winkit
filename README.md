# WinKit

Modular PowerShell 7.4+ toolkit for Windows 11 automation: dev environment checks,
system maintenance, and health monitoring. Built as a proper module — not a folder
of loose scripts.

## Design principles

- **Reversibility first.** Every mutating function (`Update-DevTools`,
  `Invoke-SystemCleanup`) implements `SupportsShouldProcess` — `-WhatIf` shows the
  full plan, `-Confirm` gates destructive paths. No blind `winget upgrade --all`,
  no unconditional deletes.
- **Observability.** All functions emit structured JSONL logs to
  `%LOCALAPPDATA%\WinKit\logs\winkit-YYYYMMDD.jsonl` — grep-able, jq-able,
  ship-able to any log pipeline.
- **Config-driven.** Tool lists, winget package pins, and health thresholds live
  in `config/winkit.json`, overridable via `WINKIT_CONFIG` env var.
- **Tested.** Pester 5 unit tests + PSScriptAnalyzer lint, enforced in CI on
  `windows-latest`.

## Layout

```
WinKit/
├── WinKit.psd1              # manifest (explicit FunctionsToExport)
├── WinKit.psm1              # loader: dot-sources Private + Public
├── Private/                 # Write-KitLog, Get-KitConfig (not exported)
└── Public/
    ├── DevEnv/              # Test-DevEnvironment, Update-DevTools
    ├── Maintenance/         # Invoke-SystemCleanup
    └── Monitoring/          # Get-SystemInventory, Export-HealthReport
config/winkit.json           # tools, package pins, thresholds
tests/WinKit.Tests.ps1       # Pester 5
.github/workflows/ci.yml     # lint + test on windows-latest
install.ps1                  # symlink into user module path
```

## Quick start

```powershell
git clone https://github.com/arec1b0/winkit && cd winkit
./install.ps1
Import-Module WinKit

Test-DevEnvironment | Format-Table
Invoke-SystemCleanup -WhatIf                  # dry run — always start here
Export-HealthReport | Select-Object Status, Issues
```

## Scheduled health checks

```powershell
$action  = New-ScheduledTaskAction -Execute 'pwsh' `
    -Argument '-NoProfile -Command "Import-Module WinKit; Export-HealthReport"'
$trigger = New-ScheduledTaskTrigger -Daily -At 09:00
Register-ScheduledTask -TaskName 'WinKit-Health' -Action $action -Trigger $trigger
```

## Functions

| Function | Domain | Mutating | Notes |
|---|---|---|---|
| `Test-DevEnvironment` | DevEnv | no | Verifies toolchain from config |
| `Update-DevTools` | DevEnv | yes (`-WhatIf`) | Pinned winget upgrades only |
| `Invoke-SystemCleanup` | Maintenance | yes (`-WhatIf`, `ConfirmImpact=High`) | Temp dirs + optional `-IncludeDocker` |
| `Get-SystemInventory` | Monitoring | no | OS/CPU/mem/disks/top processes/pending reboot |
| `Export-HealthReport` | Monitoring | no | Threshold-based OK/WARN/CRITICAL JSON report |

## Extending

Add a `.ps1` with a single function under `Public/<Domain>/`, add the name to
`FunctionsToExport` in the manifest, add a Pester test. The loader picks it up
automatically.
