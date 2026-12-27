[中文](README.md) | **English** · [User Guide](USER_GUIDE.md)

# L4D2 Windows SRCDS SV Cap Fix — 20Cat Fixed Edition (`l4d2-srcds-sv-fix-20cat`)

![Platform](https://img.shields.io/badge/Platform-Windows%2010%2F11-0078D6?style=flat-square&logo=windows)
![Script](https://img.shields.io/badge/Script-Batch%20%2B%20PowerShell-4D4D4D?style=flat-square&logo=windowsterminal)
![Game](https://img.shields.io/badge/Game-Left%204%20Dead%202-B22222?style=flat-square)
![HPET](https://img.shields.io/badge/HPET-Auto%20Toggle-2E8B57?style=flat-square)

Fixes Left 4 Dead 2 SRCDS server FPS (SV) being capped at 64 or 512 on Windows 10 and Windows 11. Built on the original 20Cat package with full bug fixes for directory paths, incomplete uninstallation, locked kernel driver cleanup, and `PATH` overwrite risks, plus automatic HPET disabling/enabling and a standalone 9-item health check and uninstaller. Run [`解决《求生之路2》Windows SRCDS开服锁SV问题.bat`](../解决《求生之路2》Windows%20SRCDS开服锁SV问题.bat) to configure or recover, or [`环境检测与旧方案卸载工具.bat`](../环境检测与旧方案卸载工具.bat) for read-only inspection and full cleanup.

---

## Key Features

- **One-Click Setup + Automatic HPET Disable**: Backs up BCD and sets the 3 timer flags, installs `DPCLat` (NSSM + DPC Latency Checker) and `STR` (SetTimerResolutionService), and automatically disables the High Precision Event Timer (HPET) via `Disable-PnpDevice` / `pnputil` (automatically falling back to Device Manager if hardware or policy blocks auto-disable).
- **Clean, Zero-Leftover Uninstall**: Both the main script's Recovery Mode (`[A]`) and [`环境检测与旧方案卸载工具.bat`](../环境检测与旧方案卸载工具.bat) stop only 20Cat processes (leaving unrelated NSSM services intact), remove `DPCLat`/`STR`/`dpclat_driver`, reliably schedule locked kernel driver deletion on next boot via `MoveFileEx`, remove only 20Cat files inside `%ProgramFiles%\NSSM`, clean EventLog and Thesycon registry keys, restore BCD, and re-enable HPET with verification.
- **9-Item Read-Only Health Check**: Launching [`环境检测与旧方案卸载工具.bat`](../环境检测与旧方案卸载工具.bat) inspects OS build, Windows 11 `GlobalTimerResolutionRequests`, BCD timer flags, HPET `Status` / `ConfigFlags`, running 20Cat processes, services/drivers, `%ProgramFiles%\NSSM`, driver file & `PendingFileRenameOperations` status, and registry/backup leftovers without changing the system.
- **Original 20Cat Bug Fixes**: Aligned with the current `所用软件/` layout; Recovery Mode stays reachable even if installer binaries are missing without triggering accidental rollback; `SystemVaribleFix.reg` import is permanently disabled (never wipes system `PATH`); all `.bat` scripts use strict GBK + CRLF protected by `.gitattributes`.

---

## Requirements

| Item | Details |
|---|---|
| OS | Windows 10 (tested on 21H2 LTSC / 22H2) / Windows 11 (tested on 24H2) |
| Privileges | Administrator (scripts auto-elevate via UAC) |
| Built-in Components | `bcdedit.exe`, Windows PowerShell 5.1+, .NET Framework 4.0+ |
| Reboot | Required once after installation and once after uninstallation/recovery |

---

## Quick Start

1. **Install & Unlock SV**: Double-click [`解决《求生之路2》Windows SRCDS开服锁SV问题.bat`](../解决《求生之路2》Windows%20SRCDS开服锁SV问题.bat) → press `Y` to confirm → **reboot** when done.
2. **Verify Timer Resolution**: After rebooting, run [`验证工具MeasureSleep.exe`](../验证工具MeasureSleep.exe) as Administrator and confirm `Resolution: 0.5000ms` and `slept 1.xxxxms`.
3. **Inspect or Uninstall**: Run [`环境检测与旧方案卸载工具.bat`](../环境检测与旧方案卸载工具.bat) to check all 9 items, then choose `2` and type `YES` (or press `A` in the main script for Recovery Mode), and reboot.

See the [User Guide](USER_GUIDE.md) for detailed workflows, per-process `srcds.exe` mode, full cleanup scope, and troubleshooting.

---

## Directory Layout

```text
解决求生Windows开服锁SV问题/
├── 解决《求生之路2》Windows SRCDS开服锁SV问题.bat   # Fixed main script (install / auto-HPET / recovery uninstall)
├── 环境检测与旧方案卸载工具.bat                      # 9-item read-only health check + full uninstaller
├── 验证工具MeasureSleep.exe                         # Timer resolution & Sleep(1) verification tool
├── 使用说明.txt                                      # Original 20Cat notes (Chinese)
├── 所用软件/
│   ├── nssm.exe                                     # NSSM service manager (x64)
│   ├── dpclat.exe                                   # DPC Latency Checker 1.4.0
│   ├── SetTimerResolutionService.exe                # SetTimerResolutionService V2
│   ├── 1SetTimerResolutionService.exe.ini           # Process filter template (for srcds.exe-only mode)
│   ├── SystemVaribleFix.reg                         # Legacy file from original package (disabled; never imported)
│   └── InstallUtil/
│       ├── InstallUtil.exe                          # .NET Framework 4.0 service installer
│       └── InstallUtilLib.dll
├── docs/                                             # Bilingual documentation (CN / EN)
├── .gitattributes                                    # Preserves CRLF line endings for .bat/.cmd
└── .gitignore
```

---

## Quick Operations

```bat
:: Optional: apply 0.5 ms only while srcds.exe is running (run as Admin, then reboot)
ren "%ProgramFiles%\NSSM\1SetTimerResolutionService.exe.ini" SetTimerResolutionService.exe.ini

:: Revert to global always-on 0.5 ms mode (run as Admin, then reboot)
ren "%ProgramFiles%\NSSM\SetTimerResolutionService.exe.ini" 1SetTimerResolutionService.exe.ini
```
