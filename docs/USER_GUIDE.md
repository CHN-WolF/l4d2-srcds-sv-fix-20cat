[中文](使用教程.md) | **English** · [← Back to README](README_EN.md)

# User Guide

## 1. First Launch & Pre-Check

Before installing or after uninstalling, run `环境检测与旧方案卸载工具.bat` in the root folder (it requests Administrator privileges via UAC). On startup it performs a **read-only** check of 9 items without modifying the system:

| # | Item | Clean State | Notes |
|---|---|---|---|
| 1 | Windows version | — | OS caption and build number |
| 2 | `GlobalTimerResolutionRequests` | `未设置 (默认)` | Windows 11 kernel global timer resolution switch |
| 3 | BCD timer entries | `原生默认 (无定时器调试条目)` | Checks `useplatformclock`, `useplatformtick`, `disabledynamictick` |
| 4 | HPET in Device Manager | `正常启用 (OK)` | Reads both `Status` and `DEVPKEY_Device_ConfigFlags` (detects pending-reboot disable state) |
| 5 | 20Cat running processes | `无 (干净)` | Checks only `dpclat.exe`, `SetTimerResolutionService.exe`, and `nssm.exe` owned by `DPCLat` / `%ProgramFiles%\NSSM` |
| 6 | Services / driver (`DPCLat`, `STR`, `dpclat_driver`) | `未安装 (干净)` | Checks both background services and the kernel driver extracted by DPC Latency Checker |
| 7 | `NSSM` install folder | `不存在 (干净)` | Distinguishes 20Cat files, empty directory, and unrelated user files |
| 8 | Kernel driver file | `不存在 (干净)` | Checks `system32\drivers\dpclat_driver.sys`, `system32\dpclat_driver.sys`, and `PendingFileRenameOperations` |
| 9 | Other leftovers | `无 (干净)` | Checks `EventLog\STR`, `EventLog\NSSM` (only when no other NSSM service exists), `Thesycon` registry keys, and `%SystemDrive%\BCDBackup` |

---

## 2. Detailed Workflows

### 2.1 One-Click Install & Automatic HPET Disable

1. Double-click `解决《求生之路2》Windows SRCDS开服锁SV问题.bat` and accept the UAC prompt.
2. Press **`Y`** on the main screen, then press **`Y`** again to confirm (or `N` to return).
3. The script automatically runs the following steps in order:
   - Verifies the 6 bundled files under `所用软件/` and system `bcdedit.exe` (if anything is missing, it returns to the main menu **without making any system changes**).
   - Copies `nssm.exe`, `dpclat.exe`, `SetTimerResolutionService.exe`, and `1SetTimerResolutionService.exe.ini` to `%ProgramFiles%\NSSM\`, registers `DPCLat` via NSSM and `STR` via `InstallUtil.exe`, and verifies both services exist.
   - Exports a clean BCD backup to `%SystemDrive%\BCDBackup\BCDBackup_<timestamp>.bcd`, applies the 3 BCD timer entries (`useplatformclock no`, `useplatformtick yes`, `disabledynamictick yes`), and verifies each entry.
   - Automatically rolls back service and BCD changes if service creation or BCD verification fails (e.g., blocked by antivirus).
   - Automatically disables the High Precision Event Timer (`ACPI\PNP0103\*`) using `Disable-PnpDevice`, falling back to `pnputil /disable-device`, and re-queries device status and `ConfigFlags` to verify.
4. Follow the completion prompt:
   - **Auto-disabled / already disabled / HPET not present**: simply **reboot** to apply all changes.
   - **Auto-disable blocked by hardware/policy**: press any key to open Device Manager, expand **System devices**, right-click **High precision event timer** → **Disable device**, then **reboot**.

### 2.2 Verifying the Result

After rebooting, right-click `验证工具MeasureSleep.exe` and choose **Run as administrator**:
- Confirm the output shows `Resolution: 0.5000ms` and `slept 1.xxxxms` (`1–2 ms` is normal on laptops or power-saving modes). SRCDS can now exceed the 64 / 512 SV cap.

### 2.3 On-Demand 0.5 ms Only While `srcds.exe` Runs (Optional)

By default, `SetTimerResolutionService` keeps 0.5 ms globally active. To restrict it to when `srcds.exe` is running:
1. Open `%ProgramFiles%\NSSM\` (usually `C:\Program Files\NSSM\`).
2. Rename `1SetTimerResolutionService.exe.ini` to `SetTimerResolutionService.exe.ini` (remove the leading `1`).
3. Reboot. Rename it back and reboot to restore global mode.

### 2.4 Recovery Mode & Full Uninstall

Use either of the two full-removal paths:

- **Method A: Standalone Uninstaller (Recommended for one-step zero-leftover cleanup)**
  1. Run `环境检测与旧方案卸载工具.bat` and review the 9 items.
  2. Enter `2`, then type `YES` and wait for all 7 steps to finish.
  3. **Reboot**, then reopen the tool and choose `1` to verify all 9 items report clean / default / `OK`.
- **Method B: Main Script Recovery Mode (Restores BCD from backup)**
  1. Run `解决《求生之路2》Windows SRCDS开服锁SV问题.bat` and press **`A`** for Recovery Mode.
  2. Press **`Y`**: if a backup exists under `%SystemDrive%\BCDBackup`, it imports the `.bcd` backup via `bcdedit /import` (falling back to deleting the 3 timer flags if import fails), removes services/driver/files/registry leftovers, and re-enables HPET.
  3. **Reboot**. Once Windows starts normally, optionally reopen the main script and press **`A`** → **`C`** to delete `%SystemDrive%\BCDBackup`.

> [!NOTE]
> The main script's Recovery Mode prefers importing the `.bcd` backup and keeps `%SystemDrive%\BCDBackup` until you press `C` after rebooting; the standalone uninstaller deletes the 3 BCD values directly and removes `%SystemDrive%\BCDBackup` in the same run.

---

## 3. System Changes & Uninstall Scope

| Area | Installed / Changed | How Uninstall Reverses It |
|---|---|---|
| BCD entries | `useplatformclock no`, `useplatformtick yes`, `disabledynamictick yes` | Main script imports `.bcd` backup (fallback: delete values); standalone tool runs `bcdedit /deletevalue` |
| BCD backup | `%SystemDrive%\BCDBackup\BCDBackup_*.bcd` & `*.lastrun` | Removed immediately by standalone tool; kept by main script until cleared via `A` → `C` |
| Services | `DPCLat` (NSSM) and `STR` (SetTimerResolutionService) | Stops only 20Cat processes → `nssm remove` / `InstallUtil /u` → `sc delete` |
| Kernel driver | Service `dpclat_driver` & `system32\drivers\dpclat_driver.sys` | `sc stop` + `sc delete`; if locked by the kernel, calls Win32 `MoveFileEx(..., IntPtr.Zero, 4)` to register deletion in `PendingFileRenameOperations` before next boot |
| Install folder | 20Cat files under `%ProgramFiles%\NSSM\` | Deletes only known 20Cat files; removes `nssm.exe` only if no other service uses it; runs `rd` (without `/s`) so unrelated files are never wiped |
| Registry | `EventLog\Application\STR`, `EventLog\Application\NSSM`, `Thesycon` (`HKCU` / `HKLM` / `WOW6432Node`) | Deletes `STR` and `Thesycon` keys; removes `EventLog\Application\NSSM` only when no other NSSM service exists |
| HPET device | Disables `ACPI\PNP0103\*` in Device Manager | Runs `Enable-PnpDevice` (fallback: `pnputil /enable-device`) and re-verifies status and `ConfigFlags` |
| System `PATH` | **Never modified** (process-local fallback only if `System32` is missing) | `SystemVaribleFix.reg` is never imported; user environment variables remain untouched |

---

## 4. FAQ & Troubleshooting

### Auto-disable HPET didn't take effect and Device Manager opened

Some motherboards or OS policies block disabling HPET via PnP commands. In the Device Manager window that opens, expand **System devices**, right-click **High precision event timer** → **Disable device**, and reboot. If the entry does not exist, HPET is already disabled in BIOS/UEFI and no manual step is needed.

### After uninstall, item `[8]` says scheduled for deletion on reboot, or item `[6]` still lists a service

Expected behavior. Because `dpclat_driver.sys` is a kernel driver, the kernel may keep a handle open until shutdown. The uninstaller registers it in `PendingFileRenameOperations` via `MoveFileEx` so Windows deletes it before boot. **Reboot** and press `1` in the health-check tool to confirm everything is clean.

### Will uninstalling affect other NSSM services on my PC?

No. Process termination only targets `nssm.exe` instances belonging to `DPCLat` or `%ProgramFiles%\NSSM\`. If other Windows services depend on `%ProgramFiles%\NSSM\nssm.exe` or another NSSM installation, `nssm.exe`, unrelated files in that folder, and `EventLog\Application\NSSM` are preserved.

### Can I still uninstall via the main script if `所用软件/` was deleted?

Yes. Installer file verification only runs when you press `Y` to install, so you can always open the menu and press `A` for Recovery Mode. Recovery Mode works without `InstallUtil.exe` by falling back to `sc delete` and direct cleanup.

### Why is `所用软件\SystemVaribleFix.reg` still in the folder? Will it wipe my `PATH`?

No. It is kept only as part of the original 20Cat archive; neither script imports it, and your system `PATH` is never overwritten.

### SV is still capped or unstable after rebooting

1. Run `验证工具MeasureSleep.exe` as Administrator and confirm `Resolution: 0.5000ms` and `slept` around `1–2 ms`.
2. Check launch options and `server.cfg` to make sure `fps_max` is not capped (use `fps_max 0` or your target cap).
3. Switch Windows power plan to High Performance / Ultimate Performance (especially on laptops).
4. Run `环境检测与旧方案卸载工具.bat` to confirm item `[3]` shows all 3 BCD flags and item `[4]` shows HPET disabled.

### What was fixed compared to the original 20Cat script?

- Aligned resource paths with `所用软件/`, removed the missing `步骤2图示.png` dependency, and added verified automatic HPET disable/enable;
- Fixed startup initialization so missing installer files no longer block Recovery Mode or trigger accidental rollback;
- Fixed the wrong `dpclat_driver.sys` path (`system32\drivers\`) and fixed PowerShell 5.1 `MoveFileEx` passing `$null` as empty string `""` (which previously caused silent `ERROR_PATH_NOT_FOUND` failures);
- Replaced blind `rd /s /q "%ProgramFiles%\NSSM"` with per-file cleanup + non-recursive `rd`, preventing both user-file deletion and unremovable leftovers, and stopped killing unrelated `nssm.exe` processes;
- Added `dpclat_driver` removal, automatic HPET re-enable with verification, and `EventLog` / `Thesycon` registry cleanup;
- Disabled `SystemVaribleFix.reg` import (`PATH` wipe risk), fixed BCD verification, backup timestamps, and GBK/CRLF encoding.
