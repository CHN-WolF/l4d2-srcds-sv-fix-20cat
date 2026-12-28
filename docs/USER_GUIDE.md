[中文](使用教程.md) | **English** · [← Back to README](README_EN.md)

# L4D2 Windows SRCDS SV Cap Fix (20Cat Fixed Edition) · User Guide

This guide is written for **Windows 10 / 11 Left 4 Dead 2 SRCDS admins**, covering pre-run safety checks, the 10-item read-only health audit, why SRCDS caps SV and how this fix works, one-click installation, `srcds.exe` power-throttling management, zero-leftover uninstallation, and troubleshooting.

---

## 1. Pre-Run Checks & 10-Item Health Audit

### 1. Windows 11 Pre-Run Pitfalls

Windows 11 works directly with this toolkit, but two OS security mechanisms require checking before you run it:

> [!WARNING]
> **Pitfall 1: BitLocker Device Encryption (especially on Win11 laptops / OEM PCs)**
> This tool modifies BCD boot entries via `bcdedit`. If BitLocker is enabled, rebooting after BCD changes **may trigger the BitLocker recovery key screen**. Check **Settings → Privacy & security → Device encryption / BitLocker** beforehand, and **back up your 48-digit recovery key or temporarily suspend BitLocker protection** until the system boots normally again.

> [!WARNING]
> **Pitfall 2: Core Isolation → Memory Integrity (HVCI) may block `dpclat_driver.sys`**
> `dpclat.exe` embeds a legacy 2015 Symantec-signed kernel driver (`dpclat_driver.sys`). On Windows 11 systems with Memory Integrity (HVCI) or the Microsoft Vulnerable Driver Blocklist enabled by default, the driver may fail to load, leaving `验证工具MeasureSleep.exe` unable to reach stable `0.5 ms`.
> - If that occurs, disable **Memory Integrity** under **Windows Security → Device security → Core isolation** and reboot.
> - If you prefer not to edit BCD, disable HVCI, or risk BitLocker prompts on Windows 11, use the zero-driver in-process plugin instead: [CHN-WolF/srcds-timer-unlock](https://github.com/CHN-WolF/srcds-timer-unlock).

### 2. Run the 10-Item Read-Only Health Check

Before installing or after uninstalling, run [环境检测与旧方案卸载工具.bat](../环境检测与旧方案卸载工具.bat) (auto-elevates via UAC). It performs a **read-only** inspection of 10 system items without modifying anything:

| # | Item | Clean State | Notes |
| :--- | :--- | :--- | :--- |
| 1 | Windows version | — | OS caption and build number |
| 2 | `GlobalTimerResolutionRequests` | `未设置 (默认)` | Win11 global timer resolution switch (`1` after installing on Win11) |
| 3 | BCD timer entries | `原生默认 (无定时器调试条目)` | Checks `useplatformclock`, `useplatformtick`, `disabledynamictick` |
| 4 | HPET in Device Manager | `正常启用 (OK)` | Reads both `Status` and `DEVPKEY_Device_ConfigFlags` (detects pending-reboot disable state) |
| 5 | 20Cat running processes | `无 (干净)` | Checks only `dpclat.exe`, `SetTimerResolutionService.exe`, and `nssm.exe` owned by `DPCLat` / `%ProgramFiles%\NSSM` |
| 6 | Services / driver (`DPCLat`, `STR`, `dpclat_driver`) | `未安装 (干净)` | Checks both background services and the kernel driver loaded by DPC Latency Checker |
| 7 | `NSSM` install folder | `不存在 (干净)` | Distinguishes 20Cat files, empty directory, and unrelated user files |
| 8 | Kernel driver file | `不存在 (干净)` | Checks `system32\drivers\dpclat_driver.sys`, `system32\dpclat_driver.sys`, and `PendingFileRenameOperations` |
| 9 | Other leftovers | `无 (干净)` | Checks `EventLog\STR`, `EventLog\NSSM` (only when no other NSSM service exists), `Thesycon` registry keys, and `%SystemDrive%\BCDBackup` |
| 10 | `srcds` power throttling | `未设置 (默认)` | Parses `powercfg /powerthrottling list` for exempted `srcds.exe` paths |

---

## 2. How It Works & Detailed Workflows

### 1. Why SRCDS Caps SV & How This Tool Works
- **Pain Point**: Running `srcds.exe` directly on Windows 10 / 11 often caps server FPS (SV) at `64` or `512`, or causes SV to drop back to `64` with heavy jitter whenever the console is minimized.
- **Root Cause**: Windows 10 / 11 uses dynamic ticks, HPET, and per-process power/timer throttling, while `srcds.exe` cannot sustain `0.5 ms` timer resolution on its own. On Windows 11, per-process timer resolution requests are no longer global by default and minimized consoles get throttled automatically.
- **How It Works**:
  1. Disables dynamic tick and platform timer overrides in BCD (`useplatformclock no`, `useplatformtick yes`, `disabledynamictick yes`) and disables HPET in Device Manager.
  2. Installs `DPCLat` and `STR` as resident Windows services so system timer resolution holds steady at `0.5 ms`.
  3. On Windows 11, also enables `GlobalTimerResolutionRequests = 1` and exempts `srcds.exe` via `powercfg /powerthrottling disable`.
- **Outcome**: After rebooting, `Resolution: 0.5000ms` and `slept 1.xxxxms` hold steadily, allowing SRCDS to break past the `64` / `512` SV cap even while minimized.

### 2. One-Click Install (Auto-HPET & Win11 Automation)

1. Double-click `解决《求生之路2》Windows SRCDS开服锁SV问题.bat` and accept the UAC prompt.
2. Press **`Y`** on the main screen, then **`Y`** again to confirm (or `N` to return).
3. The script automates all steps sequentially:
   - Verifies the 6 bundled components under `所用软件/` and system `bcdedit.exe` (returns to the menu **without modifying the system** if anything is missing).
   - Copies files into `%ProgramFiles%\NSSM\`, registers `DPCLat` via NSSM and `STR` via `InstallUtil.exe`, and verifies both services exist.
   - Exports a clean BCD backup to `%SystemDrive%\BCDBackup\BCDBackup_<timestamp>.bcd`, writes and verifies all 3 BCD flags (automatically rolling back services and BCD on error).
   - Disables HPET (`ACPI\PNP0103\*`) via `Disable-PnpDevice` with `pnputil /disable-device` fallback and re-checks the device state.
   - **Win11 global timer switch**: Sets `GlobalTimerResolutionRequests = 1` on Windows 11 (Build ≥ 22000); skips cleanly on Windows 10.
   - **Automatic `srcds.exe` power-throttling exemption**: Scans active `srcds.exe` processes and Steam libraries (`libraryfolders.vdf`) to run `powercfg /powerthrottling disable /path ...`. Afterwards, you can optionally drag-and-drop any custom SteamCMD `srcds.exe` or server folder (or press Enter to skip).
4. Follow the completion prompt:
   - **Auto-disabled / already disabled / HPET not present**: **reboot** to apply all changes.
   - **Auto-disable blocked by hardware/policy**: press any key to open Device Manager, expand **System devices**, right-click **High precision event timer** → **Disable device**, then **reboot**.

### 3. Managing `srcds.exe` Power Throttling Separately (Main Menu `[P]`)

Press **`P`** on the main screen anytime to manage exemptions without re-running the installer:
- `[1]` Auto-scan running processes and Steam libraries and exempt all detected `srcds.exe` binaries;
- `[2]` Drag-and-drop or paste `srcds.exe` or a server folder (including a `left4dead2` subfolder) to disable power throttling;
- `[3]` Drag-and-drop or paste a path to reset power throttling to default;
- `[4]` Reset all exempted `srcds.exe` paths at once;
- `[5]` Display `powercfg /powerthrottling list`.

### 4. Verifying the Result

After rebooting, **right-click** [验证工具MeasureSleep.exe](../验证工具MeasureSleep.exe) → **Run as administrator**:
- Confirm `Resolution: 0.5000ms` and `slept 1.xxxxms` (`1–2 ms` is normal on laptops or power-saving plans).

> [!IMPORTANT]
> `验证工具MeasureSleep.exe` embeds an `asInvoker` manifest and exits immediately with `administrator privileges required` when not elevated. Do **not** double-click it directly; right-click **Run as administrator**, or run `验证工具MeasureSleep.exe --samples 10` from an elevated prompt.

### 5. On-Demand 0.5 ms Only While `srcds.exe` Runs (Optional)

By default, `0.5 ms` is held globally. To apply it only while `srcds.exe` is running:
1. Open `%ProgramFiles%\NSSM\` (usually `C:\Program Files\NSSM\`).
2. Rename `1SetTimerResolutionService.exe.ini` to `SetTimerResolutionService.exe.ini`.
3. Reboot to apply; rename it back and reboot to restore global mode.

### 6. Recovery Mode & Full Uninstall

Both removal methods also restore the Win11 global timer switch and reset `srcds.exe` power-throttling exemptions:

- **Method A: Standalone Uninstaller (Recommended for one-step zero-leftover cleanup)**
  1. Run [环境检测与旧方案卸载工具.bat](../环境检测与旧方案卸载工具.bat) and review all 10 items.
  2. Enter `2`, type `YES`, and wait for all 8 steps to complete.
  3. **Reboot**, reopen the tool, and press `1` to verify all 10 items report clean / default / `OK`.
- **Method B: Main Script Recovery Mode (Restores BCD from backup)**
  1. Run `解决《求生之路2》Windows SRCDS开服锁SV问题.bat` and press **`A`**.
  2. Press **`Y`**: imports the `.bcd` backup if present (fallback: deletes the 3 timer flags), removes services/driver/files/registry leftovers, resets `GlobalTimerResolutionRequests` and `srcds.exe` power throttling, and re-enables HPET.
  3. **Reboot**. After confirming Windows boots cleanly, optionally press **`A`** → **`C`** to remove `%SystemDrive%\BCDBackup`.

---

## 3. System Changes & Uninstall Scope

| Area | Installed / Changed | How Uninstall Reverses It |
| :--- | :--- | :--- |
| BCD entries | `useplatformclock no`, `useplatformtick yes`, `disabledynamictick yes` | Main script imports `.bcd` backup (fallback: deletes values); standalone tool runs `bcdedit /deletevalue` |
| BCD backup | `%SystemDrive%\BCDBackup\BCDBackup_*.bcd` & `*.lastrun` | Removed immediately by standalone tool; kept by main script until cleared via `A` → `C` |
| Win11 global switch | `HKLM\...\Session Manager\kernel\GlobalTimerResolutionRequests = 1` (Win11 only) | Deleted by both Recovery Mode and standalone uninstaller to restore OS default |
| `srcds` power throttling | `powercfg /powerthrottling disable /path "<srcds.exe>"` (tracked in `powerthrottling_paths.txt`) | Reset via `/powerthrottling reset` by Recovery Mode, standalone uninstaller, and `[P] → [4]` |
| Services | `DPCLat` (NSSM) and `STR` (SetTimerResolutionService) | Stops only 20Cat processes → `nssm remove` / `InstallUtil /u` → `sc delete` |
| Kernel driver | Service `dpclat_driver` & `system32\drivers\dpclat_driver.sys` | `sc stop` + `sc delete`; if locked by the kernel, schedules deletion on next boot via Windows `MoveFileEx` (`PendingFileRenameOperations`) |
| Install folder | 20Cat files under `%ProgramFiles%\NSSM\` | Deletes only known 20Cat files (including `powerthrottling_paths.txt`); removes `nssm.exe` only if unused by other services; removes directory only when empty so user files are never deleted |
| Registry | `EventLog\Application\STR`, `EventLog\Application\NSSM`, `Thesycon` (`HKCU` / `HKLM` / `WOW6432Node`) | Deletes `STR` and `Thesycon` keys; removes `EventLog\Application\NSSM` only when no other NSSM service exists |
| HPET device | Disables `ACPI\PNP0103\*` in Device Manager | Runs `Enable-PnpDevice` (fallback: `pnputil /enable-device`) and re-verifies status and `ConfigFlags` |
| System `PATH` | **Never modified** (process-local fallback only if `System32` is missing) | `SystemVaribleFix.reg` is never imported; user environment variables remain untouched |

---

## 4. FAQ & Troubleshooting

### 1. Double-clicking `验证工具MeasureSleep.exe` does nothing?
- **Root Cause**: Its manifest uses `asInvoker` (no automatic UAC prompt), yet the binary exits immediately with `administrator privileges required` when not elevated, closing the window instantly.
- **Solution**: Right-click → **Run as administrator**, or run `验证工具MeasureSleep.exe --samples 10` from an elevated prompt. If nothing appears even after accepting UAC, check Windows Security → Protection history or third-party antivirus logs.

### 2. On Windows 11, `MeasureSleep.exe` still cannot reach `0.5 ms` or `slept` fluctuates heavily?
- **Root Cause**: Usually caused by Windows 11 **Core Isolation → Memory Integrity (HVCI)** blocking the legacy 2015-signed `dpclat_driver.sys`, or a BCD / Win11 switch change awaiting reboot.
- **Solution**: Run [环境检测与旧方案卸载工具.bat](../环境检测与旧方案卸载工具.bat) and verify `[2]` `GlobalTimerResolutionRequests = 1`, `[3]` all 3 BCD flags, `[4]` HPET disabled, and `[6]` `dpclat_driver` is `Running`. If `dpclat_driver` is not running, disable Memory Integrity and reboot, or switch to the driverless plugin [CHN-WolF/srcds-timer-unlock](https://github.com/CHN-WolF/srcds-timer-unlock).

### 3. On Windows 11, SV drops back to `64` when the SRCDS console is minimized?
- **Root Cause**: That `srcds.exe` executable path has not been exempted from Windows power throttling yet, so minimizing the console reduces its timer resolution.
- **Solution**: Run the main script, press **`P`** → **`2`**, and drag-and-drop your actual `srcds.exe` or server folder (takes effect immediately without rebooting).

### 4. Auto-disable HPET didn't take effect and Device Manager opened?
- **Root Cause**: Some motherboard firmware or OS policies block PnP disabling for HPET.
- **Solution**: In the Device Manager window that opens, expand **System devices**, right-click **High precision event timer** → **Disable device**, and reboot. If the device is not listed, HPET is already disabled in BIOS/UEFI.

### 5. After uninstall, item `[8]` says scheduled for deletion on reboot or item `[6]` still lists a service?
- **Root Cause**: The Windows kernel may still hold an active handle to `dpclat_driver.sys` until shutdown.
- **Solution**: Expected behavior—deletion has already been registered in `PendingFileRenameOperations` via `MoveFileEx`. **Reboot** and press `1` in the health-check tool to verify everything is clean.

### 6. Will uninstalling affect other NSSM services, or fail if `所用软件/` was deleted?
- **How It Works**: Only `nssm.exe` instances owned by `DPCLat` / `%ProgramFiles%\NSSM\` are stopped; any `nssm.exe`, custom files, or `EventLog\Application\NSSM` used by other services are preserved.
- **Solution**: No impact at all. Even if `所用软件/` has been deleted, Recovery Mode (`[A]`) remains accessible and performs a full cleanup.

### 7. Why is `所用软件\SystemVaribleFix.reg` still present? Will it wipe `PATH`?
- **Explanation**: It is kept solely as part of the original 20Cat package. Both scripts permanently skip importing it, and system `PATH` is never modified.
