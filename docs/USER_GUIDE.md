[中文](使用教程.md) | **English** · [← Back to README](README_EN.md)

# User Guide

## 1. First Launch & Pre-Check

### 1.1 Windows 11 Pre-Run Pitfalls

Windows 11 works out of the box with this tool, but two OS security features require attention before running it:

> [!WARNING]
> **Pitfall 1: BitLocker Device Encryption (especially on Win11 laptops / OEM PCs)**
> This tool modifies BCD boot entries via `bcdedit`. On systems with BitLocker enabled, rebooting after BCD changes **may trigger the BitLocker recovery key screen**. Check **Settings → Privacy & security → Device encryption / BitLocker** beforehand, and **back up your 48-digit recovery key or temporarily suspend BitLocker protection** before running the installer.

> [!WARNING]
> **Pitfall 2: Core Isolation → Memory Integrity (HVCI) may block `dpclat_driver.sys`**
> `dpclat.exe` embeds a legacy 2015 Symantec-signed kernel driver (`dpclat_driver.sys`). On Windows 11 systems with Memory Integrity (HVCI) or the Microsoft Vulnerable Driver Blocklist enabled by default, the driver may fail to load, leaving `MeasureSleep.exe` unable to reach stable `0.5 ms`.
> - If that happens, disable **Memory Integrity** under **Windows Security → Device security → Core isolation** and reboot.
> - If you prefer not to touch BCD, HVCI, or BitLocker on Windows 11, use the zero-driver in-process plugin instead: [CHN-WolF/srcds-timer-unlock](https://github.com/CHN-WolF/srcds-timer-unlock).

### 1.2 Run the 10-Item Read-Only Health Check

Before installing or after uninstalling, run `环境检测与旧方案卸载工具.bat` (auto-elevates via UAC). It performs a **read-only** check of 10 items without changing the system:

| # | Item | Clean State | Notes |
|---|---|---|---|
| 1 | Windows version | — | OS caption and build number |
| 2 | `GlobalTimerResolutionRequests` | `未设置 (默认)` | Win11 global timer resolution switch (`1` after installing on Win11) |
| 3 | BCD timer entries | `原生默认 (无定时器调试条目)` | Checks `useplatformclock`, `useplatformtick`, `disabledynamictick` |
| 4 | HPET in Device Manager | `正常启用 (OK)` | Reads both `Status` and `DEVPKEY_Device_ConfigFlags` (detects pending-reboot disable state) |
| 5 | 20Cat running processes | `无 (干净)` | Checks only `dpclat.exe`, `SetTimerResolutionService.exe`, and `nssm.exe` owned by `DPCLat` / `%ProgramFiles%\NSSM` |
| 6 | Services / driver (`DPCLat`, `STR`, `dpclat_driver`) | `未安装 (干净)` | Checks both background services and the kernel driver extracted by DPC Latency Checker |
| 7 | `NSSM` install folder | `不存在 (干净)` | Distinguishes 20Cat files, empty directory, and unrelated user files |
| 8 | Kernel driver file | `不存在 (干净)` | Checks `system32\drivers\dpclat_driver.sys`, `system32\dpclat_driver.sys`, and `PendingFileRenameOperations` |
| 9 | Other leftovers | `无 (干净)` | Checks `EventLog\STR`, `EventLog\NSSM` (only when no other NSSM service exists), `Thesycon` registry keys, and `%SystemDrive%\BCDBackup` |
| 10 | `srcds` power throttling | `未设置 (默认)` | Lists `srcds.exe` paths exempted in `powercfg /powerthrottling list` |

---

## 2. Detailed Workflows

### 2.1 One-Click Install (Auto-HPET + Win11 Automation)

1. Double-click `解决《求生之路2》Windows SRCDS开服锁SV问题.bat` and accept the UAC prompt.
2. Press **`Y`** on the main screen, then **`Y`** again to confirm (or `N` to return).
3. The script automates every step with no manual command-line work required:
   - Verifies the 6 bundled files under `所用软件/` and system `bcdedit.exe` (returns to the menu **without making changes** if anything is missing).
   - Copies files to `%ProgramFiles%\NSSM\`, registers `DPCLat` via NSSM and `STR` via `InstallUtil.exe`, and verifies both services exist.
   - Exports a clean BCD backup to `%SystemDrive%\BCDBackup\BCDBackup_<timestamp>.bcd`, applies and verifies `useplatformclock no`, `useplatformtick yes`, and `disabledynamictick yes` (automatically rolling back services and BCD on failure).
   - Automatically disables HPET (`ACPI\PNP0103\*`) via `Disable-PnpDevice` with `pnputil /disable-device` fallback and verifies the resulting device state.
   - **Win11 global timer switch**: On Windows 11 (Build ≥ 22000), automatically sets `GlobalTimerResolutionRequests = 1`; skipped cleanly on Windows 10.
   - **Automatic `srcds.exe` power-throttling exemption**: Scans running `srcds.exe` processes and all Steam libraries (`libraryfolders.vdf`) and applies `powercfg /powerthrottling disable /path ...` to prevent minimized consoles from dropping to 64 SV. Afterwards, you can optionally drag-and-drop any custom SteamCMD `srcds.exe` or server folder (or press Enter to skip).
4. Follow the completion screen:
   - **Auto-disabled / already disabled / HPET not present**: **reboot** to apply all changes.
   - **Auto-disable blocked by hardware/policy**: press any key to open Device Manager, expand **System devices**, right-click **High precision event timer** → **Disable device**, then **reboot**.

### 2.2 Managing `srcds.exe` Power Throttling Separately (Main Menu `[P]`)

Press **`P`** in the main script at any time to manage exemptions without re-running the installer:
- `[1]` Auto-scan running processes and Steam libraries and exempt all found `srcds.exe`;
- `[2]` Drag-and-drop or paste `srcds.exe` or a server folder (including `left4dead2` subfolder) to disable power throttling;
- `[3]` Drag-and-drop or paste a path to reset power throttling to default;
- `[4]` Reset all exempted `srcds.exe` entries at once;
- `[5]` Display `powercfg /powerthrottling list`.

### 2.3 Verifying the Result

After rebooting, **right-click** `验证工具MeasureSleep.exe` → **Run as administrator**:
- Confirm `Resolution: 0.5000ms` and `slept 1.xxxxms` (`1–2 ms` is normal on laptops or power-saving modes).

> [!IMPORTANT]
> `验证工具MeasureSleep.exe` embeds an `asInvoker` manifest and exits immediately if launched without Administrator rights (`administrator privileges required`). Do **not** simply double-click it; right-click **Run as administrator**, or run `验证工具MeasureSleep.exe --samples 10` from an elevated prompt.

### 2.4 On-Demand 0.5 ms Only While `srcds.exe` Runs (Optional)

By default, 0.5 ms is held globally. To apply it only while `srcds.exe` is running:
1. Open `%ProgramFiles%\NSSM\` (usually `C:\Program Files\NSSM\`).
2. Rename `1SetTimerResolutionService.exe.ini` to `SetTimerResolutionService.exe.ini`.
3. Reboot. Rename it back and reboot to restore global mode.

### 2.5 Recovery Mode & Full Uninstall

Both removal options also restore the Win11 global timer switch and reset `srcds.exe` power-throttling exemptions:

- **Method A: Standalone Uninstaller (Recommended for one-step zero-leftover cleanup)**
  1. Run `环境检测与旧方案卸载工具.bat` and review the 10 items.
  2. Enter `2`, type `YES`, and wait for all 8 steps to finish.
  3. **Reboot**, reopen the tool, and press `1` to confirm all 10 items report clean / default / `OK`.
- **Method B: Main Script Recovery Mode (Restores BCD from backup)**
  1. Run `解决《求生之路2》Windows SRCDS开服锁SV问题.bat` and press **`A`**.
  2. Press **`Y`**: imports the `.bcd` backup if present (fallback: deletes the 3 timer flags), removes services/driver/files/registry leftovers, resets `GlobalTimerResolutionRequests` and `srcds.exe` power throttling, and re-enables HPET.
  3. **Reboot**. After confirming Windows boots cleanly, optionally press **`A`** → **`C`** to remove `%SystemDrive%\BCDBackup`.

---

## 3. System Changes & Uninstall Scope

| Area | Installed / Changed | How Uninstall Reverses It |
|---|---|---|
| BCD entries | `useplatformclock no`, `useplatformtick yes`, `disabledynamictick yes` | Main script imports `.bcd` backup (fallback: deletes values); standalone tool runs `bcdedit /deletevalue` |
| BCD backup | `%SystemDrive%\BCDBackup\BCDBackup_*.bcd` & `*.lastrun` | Removed immediately by standalone tool; kept by main script until cleared via `A` → `C` |
| Win11 global switch | `HKLM\...\Session Manager\kernel\GlobalTimerResolutionRequests = 1` (Win11 only) | Deleted by both Recovery Mode and standalone uninstaller to restore OS default |
| `srcds` power throttling | `powercfg /powerthrottling disable /path "<srcds.exe>"` (tracked in `powerthrottling_paths.txt`) | Reset via `/powerthrottling reset` by Recovery Mode, standalone uninstaller, and `[P] → [4]` |
| Services | `DPCLat` (NSSM) and `STR` (SetTimerResolutionService) | Stops only 20Cat processes → `nssm remove` / `InstallUtil /u` → `sc delete` |
| Kernel driver | Service `dpclat_driver` & `system32\drivers\dpclat_driver.sys` | `sc stop` + `sc delete`; if locked by the kernel, calls Win32 `MoveFileEx(..., IntPtr.Zero, 4)` to register deletion in `PendingFileRenameOperations` before next boot |
| Install folder | 20Cat files under `%ProgramFiles%\NSSM\` | Deletes only known 20Cat files (including `powerthrottling_paths.txt`); removes `nssm.exe` only if no other service uses it; uses non-recursive `rd` so unrelated files are never wiped |
| Registry | `EventLog\Application\STR`, `EventLog\Application\NSSM`, `Thesycon` (`HKCU` / `HKLM` / `WOW6432Node`) | Deletes `STR` and `Thesycon` keys; removes `EventLog\Application\NSSM` only when no other NSSM service exists |
| HPET device | Disables `ACPI\PNP0103\*` in Device Manager | Runs `Enable-PnpDevice` (fallback: `pnputil /enable-device`) and re-verifies status and `ConfigFlags` |
| System `PATH` | **Never modified** (process-local fallback only if `System32` is missing) | `SystemVaribleFix.reg` is never imported; user environment variables remain untouched |

---

## 4. FAQ & Troubleshooting

### Double-clicking `验证工具MeasureSleep.exe` does nothing

Its manifest uses `asInvoker` (no automatic UAC prompt), yet the binary exits immediately with `administrator privileges required` when not elevated, closing the console window in milliseconds. Right-click → **Run as administrator**, or run `验证工具MeasureSleep.exe --samples 10` from an elevated prompt. If nothing appears even after accepting UAC, check Windows Security → Protection history or third-party antivirus logs.

### On Windows 11, `MeasureSleep.exe` still cannot reach 0.5 ms or `slept` fluctuates heavily

1. Run `环境检测与旧方案卸载工具.bat` and verify `[2]` `GlobalTimerResolutionRequests = 1`, `[3]` all 3 BCD flags, `[4]` HPET disabled, and `[6]` `dpclat_driver` is `Running`.
2. If `dpclat_driver` failed to load, Windows 11 **Core Isolation → Memory Integrity (HVCI)** is likely blocking the 2015-signed driver. Turn off Memory Integrity and reboot, or switch to the driverless plugin [CHN-WolF/srcds-timer-unlock](https://github.com/CHN-WolF/srcds-timer-unlock).

### On Windows 11, SV drops back to 64 when the SRCDS console is minimized

That `srcds.exe` path is not exempted from power throttling yet. Run the main script, press **`P`** → **`2`**, and drag-and-drop your `srcds.exe` or server folder (takes effect immediately without rebooting).

### Auto-disable HPET didn't take effect and Device Manager opened

Some motherboards or OS policies block PnP disabling. In the Device Manager window that opens, expand **System devices**, right-click **High precision event timer** → **Disable device**, and reboot. If the device isn't listed, HPET is already off in BIOS/UEFI.

### After uninstall, item `[8]` says scheduled for deletion on reboot, or item `[6]` still lists a service

Expected behavior while the kernel holds a handle to `dpclat_driver.sys`. It has been registered in `PendingFileRenameOperations` via `MoveFileEx`; **reboot** and press `1` in the health-check tool to verify everything is clean.

### Will uninstalling affect other NSSM services, or fail if `所用软件/` was deleted?

No. Only `nssm.exe` instances owned by `DPCLat` / `%ProgramFiles%\NSSM\` are stopped, and any `nssm.exe`, custom files, or `EventLog\Application\NSSM` used by other services are preserved. Even without `所用软件/`, Recovery Mode (`[A]`) remains accessible and performs a full uninstall.

### Why is `所用软件\SystemVaribleFix.reg` still present? Will it wipe `PATH`?

No. It is kept only as part of the original 20Cat package; neither script imports it, and system `PATH` is never overwritten.
