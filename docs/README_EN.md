[中文](README.md) | **English** · [User Guide](USER_GUIDE.md)

# L4D2 Windows SRCDS SV Cap Fix — 20Cat Fixed Edition (`l4d2-srcds-sv-fix-20cat`)

![Platform](https://img.shields.io/badge/Platform-Windows%2010%2F11-0078D6?style=flat-square&logo=windows)
![Script](https://img.shields.io/badge/Script-Batch%20%2B%20PowerShell-4D4D4D?style=flat-square&logo=windowsterminal)
![Game](https://img.shields.io/badge/Game-Left%204%20Dead%202-B22222?style=flat-square)
![HPET](https://img.shields.io/badge/HPET-Auto%20Toggle-2E8B57?style=flat-square)

A fixed edition of the 20Cat SV-unlock toolkit for **Windows 10 / 11 Left 4 Dead 2 SRCDS admins**. Double-click `解决《求生之路2》Windows SRCDS开服锁SV问题.bat` in the repository root to configure or recover in one click, or run [环境检测与旧方案卸载工具.bat](../环境检测与旧方案卸载工具.bat) for a 10-item read-only audit and zero-leftover uninstall.

---

## Problems Solved

| Audience/Scenario | Common Pain Point | How This Tool Solves It |
| :--- | :--- | :--- |
| **Win10 / Win11 Server Admins** | Windows timer quantization locks SRCDS server FPS (SV) at `64` or `512`, while dynamic tick and HPET cause heavy frame jitter | **One-Click Setup + Auto-HPET Disable**: Backs up and configures the 3 BCD timer entries, installs `DPCLat` and `STR` services to lock `0.5 ms` resolution, and disables HPET automatically |
| **Windows 11 Server Admins** | Minimizing or backgrounding the `srcds.exe` console on Windows 11 triggers power throttling and drops SV back to `64` | **Integrated Win11 Automation**: Automatically sets `GlobalTimerResolutionRequests = 1` and exempts `srcds.exe` via `powercfg` (auto-scanning running processes and Steam libraries, plus drag-and-drop menu `[P]`) |
| **Original 20Cat Users** | The legacy script could import `SystemVaribleFix.reg` and wipe system `PATH`, required manual HPET toggling, and broke recovery if installer files were deleted | **Full Legacy Bug Fixes**: Permanently disables `SystemVaribleFix.reg` (never touches `PATH`), keeps Recovery Mode `[A]` usable even without `所用软件/`, and enforces GBK + CRLF batch encoding |
| **Auditing & Clean Removal** | Hard to tell which OS settings were altered, or uninstalling leaves behind orphaned services, kernel drivers, or registry keys | **10-Item Read-Only Audit + Clean Uninstall**: Inspects all 10 system states safely on launch; uninstall stops only 20Cat processes (sparing other NSSM services), cleans locked kernel drivers on reboot, and restores BCD, HPET, and power throttling |

---

## Key Features

### One-Click Unlock: BCD, Timer Services & Auto-HPET
- **Safe BCD Backup & Verification**: Exports a timestamped BCD backup to `%SystemDrive%\BCDBackup\` before writing and verifying `useplatformclock no`, `useplatformtick yes`, and `disabledynamictick yes`, rolling back automatically on error.
- **Dual Resident Timer Services**: Installs and verifies `DPCLat` (NSSM + DPC Latency Checker) and `STR` (SetTimerResolutionService) to maintain `0.5 ms` timer resolution, with optional per-process `srcds.exe`-only mode via `.ini` rename.
- **Automatic HPET Toggle**: Disables High Precision Event Timer (HPET) via `Disable-PnpDevice` / `pnputil` and re-verifies status (opening Device Manager for manual disable only if hardware or policy blocks it), and re-enables HPET on uninstall.

### Windows 11 Automation: Global Timer & Power-Throttling Exemption
- **Global Timer Resolution Switch**: Automatically sets `GlobalTimerResolutionRequests = 1` on Windows 11 (Build ≥ 22000) and skips it cleanly on Windows 10.
- **Auto-Scan & Custom Path Menu**: Scans active `srcds.exe` processes and Steam libraries during install to apply `powercfg /powerthrottling disable`, and provides main-menu **`[P]`** anytime to drag-and-drop custom SteamCMD paths, inspect rules, or reset exemptions.

### Diagnostics & Safe Removal: 10-Item Check & Zero-Leftover Uninstall
- **10-Item Read-Only Health Check**: Running [环境检测与旧方案卸载工具.bat](../环境检测与旧方案卸载工具.bat) inspects OS version, Win11 timer switch, BCD, HPET, 20Cat processes, services/driver, `NSSM` folder, driver file, registry leftovers, and `srcds.exe` power throttling without modifying anything.
- **Zero-Leftover Cleanup**: Both Recovery Mode (`[A]`) and the standalone uninstaller stop only 20Cat processes/files (preserving unrelated NSSM services and user files), schedule locked `dpclat_driver.sys` deletion on reboot via Windows `MoveFileEx`, clean registry keys, and restore every modified OS setting.
- **Safety Hardening**: Permanently disables `SystemVaribleFix.reg` import so system `PATH` is never overwritten; all `.bat` files use GBK + CRLF protected by `.gitattributes`.

---

## Requirements

| Component | Details |
| :--- | :--- |
| OS | Windows 10 (tested on 21H2 LTSC / 22H2) / Windows 11 (tested on 24H2) |
| Privileges | Administrator (scripts auto-elevate via UAC) |
| Built-in Tools | `bcdedit.exe`, `powercfg.exe`, Windows PowerShell 5.1+, .NET Framework 4.0+ |
| Reboot | Required once after installation and once after uninstallation/recovery |

> [!WARNING]
> **Windows 11 Pre-Run Notes**: (1) If **BitLocker** is enabled, back up your 48-digit recovery key or suspend protection before modifying BCD; (2) **Core Isolation → Memory Integrity (HVCI)** may block `dpclat_driver.sys`. See the [User Guide](USER_GUIDE.md) for details.

---

## Quick Start

1. **Install & Unlock SV**: Double-click `解决《求生之路2》Windows SRCDS开服锁SV问题.bat` → press `Y` to confirm (drop in any custom non-Steam `srcds.exe` path when prompted at the end) → **reboot**.
2. **Verify Timer Resolution**: After rebooting, **right-click → Run as administrator** on [验证工具MeasureSleep.exe](../验证工具MeasureSleep.exe) and confirm `Resolution: 0.5000ms` and `slept 1.xxxxms`.
3. **Inspect or Uninstall**: Run [环境检测与旧方案卸载工具.bat](../环境检测与旧方案卸载工具.bat) to audit all 10 items, then enter `2` and type `YES` (or press `A` in the main script for Recovery Mode) and reboot.

> For detailed mechanisms, Windows 11 pitfalls, full system change & cleanup tables, and troubleshooting, see the **[User Guide](USER_GUIDE.md)**.

---

## Directory Layout

```text
l4d2-srcds-sv-fix-20cat/
├── docs/                                            # Bilingual documentation (README & User Guide)
│   ├── README.md                                    # Chinese overview (auto-rendered on GitHub home)
│   ├── README_EN.md                                 # English README
│   ├── 使用教程.md                                   # Detailed User Guide & Troubleshooting (ZH)
│   └── USER_GUIDE.md                                # Detailed User Guide & Troubleshooting (EN)
├── 解决《求生之路2》Windows SRCDS开服锁SV问题.bat      # Fixed main script (install / auto-HPET / Win11 powercfg / recovery)
├── 环境检测与旧方案卸载工具.bat                       # 10-item read-only health check + 8-step full uninstaller
├── 验证工具MeasureSleep.exe                          # Timer resolution & Sleep(1) verifier (run as Administrator)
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
├── .gitattributes                                   # Preserves CRLF line endings for .bat/.cmd
└── .gitignore
```

---

## CLI & Shortcut Usage

```bat
:: Optional: apply 0.5 ms only while srcds.exe is running (run as Admin, then reboot)
ren "%ProgramFiles%\NSSM\1SetTimerResolutionService.exe.ini" SetTimerResolutionService.exe.ini

:: Revert to global always-on 0.5 ms mode (run as Admin, then reboot)
ren "%ProgramFiles%\NSSM\SetTimerResolutionService.exe.ini" 1SetTimerResolutionService.exe.ini

:: Collect 10 samples from an elevated prompt and summarize Max / Avg / Min / STDEV
验证工具MeasureSleep.exe --samples 10
```
