[中文](README.md) | **English** · [User Guide](USER_GUIDE.md)

# L4D2 Windows SRCDS SV Cap Fix — 20Cat Fixed Edition (`l4d2-srcds-sv-fix-20cat`)

![Platform](https://img.shields.io/badge/Platform-Windows%2010%2F11-0078D6?style=flat-square&logo=windows)
![Script](https://img.shields.io/badge/Script-Batch%20%2B%20PowerShell-4D4D4D?style=flat-square&logo=windowsterminal)
![Game](https://img.shields.io/badge/Game-Left%204%20Dead%202-B22222?style=flat-square)
![HPET](https://img.shields.io/badge/HPET-Auto%20Toggle-2E8B57?style=flat-square)

Fixes Left 4 Dead 2 SRCDS server FPS (SV) being capped at 64 or 512 on Windows 10 and Windows 11. Built on the original 20Cat package with full bug fixes, automatic HPET disabling/enabling, integrated Windows 11 global timer switch and `srcds.exe` power-throttling exemption, plus a standalone 10-item health check and zero-leftover uninstaller. Run [`解决《求生之路2》Windows SRCDS开服锁SV问题.bat`](../解决《求生之路2》Windows%20SRCDS开服锁SV问题.bat) to configure or recover, or [`环境检测与旧方案卸载工具.bat`](../环境检测与旧方案卸载工具.bat) for read-only inspection and full cleanup.

---

## Key Features

- **One-Click Setup + Automatic HPET Disable**: Backs up BCD and sets the 3 timer flags, installs `DPCLat` (NSSM + DPC Latency Checker) and `STR` (SetTimerResolutionService), and automatically disables the High Precision Event Timer (HPET) via `Disable-PnpDevice` / `pnputil` (falling back to Device Manager if hardware or policy blocks auto-disable).
- **Integrated Windows 11 Automation**: Automatically sets `GlobalTimerResolutionRequests = 1` on Windows 11 (Build ≥ 22000, skipped on Windows 10), scans running processes and Steam libraries to exempt `srcds.exe` via `powercfg /powerthrottling disable` (preventing minimized consoles from dropping back to 64 SV), and provides a `[P]` menu to drag-and-drop custom server paths anytime.
- **Clean, Zero-Leftover Uninstall**: Both the main script's Recovery Mode (`[A]`) and [`环境检测与旧方案卸载工具.bat`](../环境检测与旧方案卸载工具.bat) stop only 20Cat processes (leaving unrelated NSSM services intact), remove `DPCLat`/`STR`/`dpclat_driver`, reliably schedule locked kernel driver deletion on next boot via `MoveFileEx`, remove only 20Cat files inside `%ProgramFiles%\NSSM`, clean EventLog/Thesycon registry keys, reset BCD / Win11 global timer switch / `srcds.exe` power throttling, and re-enable HPET with verification.
- **10-Item Read-Only Health Check & Bug Fixes**: Launching [`环境检测与旧方案卸载工具.bat`](../环境检测与旧方案卸载工具.bat) inspects all 10 system states without modifying anything; Recovery Mode works even when installer files are missing; `SystemVaribleFix.reg` import is permanently disabled (never wipes system `PATH`); all `.bat` scripts use strict GBK + CRLF protected by `.gitattributes`.

---

## Requirements

| Item | Details |
|---|---|
| OS | Windows 10 (tested on 21H2 LTSC / 22H2) / Windows 11 (tested on 24H2) |
| Privileges | Administrator (scripts auto-elevate via UAC) |
| Built-in Components | `bcdedit.exe`, `powercfg.exe`, Windows PowerShell 5.1+, .NET Framework 4.0+ |
| Reboot | Required once after installation and once after uninstallation/recovery |

> [!WARNING]
> **Windows 11 Pre-Run Pitfalls**: (1) If **BitLocker** is enabled, back up your recovery key or suspend protection before editing BCD; (2) **Core Isolation → Memory Integrity (HVCI)** may block the legacy 2015-signed `dpclat_driver.sys`. See [User Guide](USER_GUIDE.md#11-windows-11-pre-run-pitfalls) for details and the driverless alternative.

---

## Quick Start

1. **Install & Unlock SV**: Double-click [`解决《求生之路2》Windows SRCDS开服锁SV问题.bat`](../解决《求生之路2》Windows%20SRCDS开服锁SV问题.bat) → press `Y` to confirm (drop in any custom non-Steam `srcds.exe` path when prompted at the end) → **reboot**.
2. **Verify Timer Resolution**: After rebooting, **right-click → Run as administrator** on [`验证工具MeasureSleep.exe`](../验证工具MeasureSleep.exe) and confirm `Resolution: 0.5000ms` and `slept 1.xxxxms`.
3. **Inspect or Uninstall**: Run [`环境检测与旧方案卸载工具.bat`](../环境检测与旧方案卸载工具.bat) to check all 10 items, then choose `2` and type `YES` (or press `A` in the main script for Recovery Mode), and reboot.

See the [User Guide](USER_GUIDE.md) for detailed workflows, Windows 11 pitfalls, full cleanup scope, and troubleshooting.

---

## Directory Layout

```text
解决求生Windows开服锁SV问题/
├── 解决《求生之路2》Windows SRCDS开服锁SV问题.bat   # Fixed main script (install / auto-HPET / Win11 powercfg / recovery)
├── 环境检测与旧方案卸载工具.bat                      # 10-item read-only health check + 8-step full uninstaller
├── 验证工具MeasureSleep.exe                         # Timer resolution & Sleep(1) verifier (run as Administrator)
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

:: Collect 10 samples from an elevated prompt and summarize Max / Avg / Min / STDEV
验证工具MeasureSleep.exe --samples 10
```
