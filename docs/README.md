**中文** | [English](README_EN.md) · [使用教程](使用教程.md)

# L4D2 Windows 开服锁 SV 修复工具（20Cat 修复版） (`l4d2-srcds-sv-fix-20cat`)

![Platform](https://img.shields.io/badge/Platform-Windows%2010%2F11-0078D6?style=flat-square&logo=windows)
![Script](https://img.shields.io/badge/Script-Batch%20%2B%20PowerShell-4D4D4D?style=flat-square&logo=windowsterminal)
![Game](https://img.shields.io/badge/Game-Left%204%20Dead%202-B22222?style=flat-square)
![HPET](https://img.shields.io/badge/HPET-Auto%20Toggle-2E8B57?style=flat-square)

用于解决 Windows 10 / Windows 11 下《求生之路2》SRCDS 开服时服务器帧率（SV）被锁在 64 或 512 的问题。本包基于 20Cat 原版工具全面修复，已内置自动禁用/启用 HPET、Windows 11 全局定时器开关与 `srcds.exe` 免电源节流自动配置，以及独立的 10 项只读体检与零残留卸载工具。直接运行 [`解决《求生之路2》Windows SRCDS开服锁SV问题.bat`](../解决《求生之路2》Windows%20SRCDS开服锁SV问题.bat) 配置或恢复，或运行 [`环境检测与旧方案卸载工具.bat`](../环境检测与旧方案卸载工具.bat) 体检与彻底还原。

---

## 核心特性

- **一键配置 + 自动禁用 HPET**：自动备份并写入 3 项 BCD 定时器参数，安装 `DPCLat`（NSSM + DPC Latency Checker）与 `STR`（SetTimerResolutionService）常驻服务，并自动通过 `Disable-PnpDevice` / `pnputil` 禁用“高精度事件计时器 (HPET)”（若受硬件或策略限制则自动打开设备管理器供手动关闭）。
- **内置 Windows 11 专项自动配置**：在 Win11（Build ≥ 22000）上自动开启 `GlobalTimerResolutionRequests = 1`（Win10 自动跳过），并自动扫描 Steam 库及运行中进程为 `srcds.exe` 配置 `powercfg` 免电源节流（防止控制台最小化/后台掉回 64 SV）；同时提供主菜单 **`[P]`** 单独拖入管理自定义开服路径。
- **彻底卸载与零残留还原**：主脚本恢复模式（`[A]`）与 [`环境检测与旧方案卸载工具.bat`](../环境检测与旧方案卸载工具.bat) 均支持精准停止 20Cat 进程（不误杀其他 NSSM 服务）、注销 `DPCLat`/`STR`/`dpclat_driver`、`MoveFileEx` 可靠登记被占用内核驱动重启前删除、按文件名安全清理 `%ProgramFiles%\NSSM`、清除 `EventLog`/`Thesycon` 注册表、还原 BCD / Win11 全局开关 / `srcds.exe` 电源节流，并自动重新启用 HPET。
- **10 项纯只读体检与原版缺陷修复**：启动 [`环境检测与旧方案卸载工具.bat`](../环境检测与旧方案卸载工具.bat) 只读核查全部 10 项系统状态；缺失安装包文件时仍可进入恢复模式且不误触回滚；彻底禁用 `SystemVaribleFix.reg`（绝不清空系统 `PATH`）；全部 `.bat` 采用 GBK + CRLF 并配 `.gitattributes` 保护。

---

## 环境要求

| 项目 | 说明 |
|---|---|
| 操作系统 | Windows 10（已在 21H2 LTSC / 22H2 测试）/ Windows 11（已在 24H2 测试） |
| 权限 | 管理员权限（脚本启动时通过 UAC 自动申请） |
| 系统组件 | Windows 内置 `bcdedit.exe`、`powercfg.exe`、Windows PowerShell 5.1+、.NET Framework 4.0+ |
| 重启要求 | 完成安装或卸载还原后，均需重启电脑一次使 BCD、内核驱动、Win11 开关与 HPET 生效 |

> [!WARNING]
> **Windows 11 运行前必看避坑点**：① 若设备开启了 **BitLocker 加密**，修改 BCD 前请先备份恢复密钥或暂停保护；② Win11 若默认开启 **内核隔离 → 内存完整性 (HVCI)**，可能拦截 2015 年老签名的 `dpclat_driver.sys`。详细处理方式与无驱动替代方案见 [使用教程](使用教程.md#11-windows-11-运行前必看避坑点)。

---

## 快速开始

1. **安装与解锁 SV**：双击运行 [`解决《求生之路2》Windows SRCDS开服锁SV问题.bat`](../解决《求生之路2》Windows%20SRCDS开服锁SV问题.bat) → 按 `Y` 确认执行（如需为非 Steam 默认目录的 `srcds.exe` 免节流，在末尾提示处直接拖入即可）→ 完成后**重启电脑**。
2. **验证时钟精度**：重启后**右键 → 以管理员身份运行** [`验证工具MeasureSleep.exe`](../验证工具MeasureSleep.exe)，看到 `Resolution: 0.5000ms` 与 `slept 1.xxxxms` 即表示生效。
3. **体检或彻底卸载**：运行 [`环境检测与旧方案卸载工具.bat`](../环境检测与旧方案卸载工具.bat) 查看 10 项状态，选 `2` 并输入 `YES` 重启即可零残留还原；也可直接运行主脚本按 `A` 进入恢复模式。

详细操作流程、Windows 11 避坑说明、卸载清理清单与常见问题见 [使用教程](使用教程.md)。

---

## 目录结构

```text
解决求生Windows开服锁SV问题/
├── 解决《求生之路2》Windows SRCDS开服锁SV问题.bat   # 修复版主脚本（安装 / 自动禁HPET / Win11免节流 / 恢复卸载）
├── 环境检测与旧方案卸载工具.bat                      # 10 项纯只读体检 + 8 步一键彻底卸载与原生还原
├── 验证工具MeasureSleep.exe                         # 时钟精度与 Sleep 耗时验证工具（需右键管理员运行）
├── 使用说明.txt                                      # 原作者 20Cat 原始说明
├── 所用软件/
│   ├── nssm.exe                                     # NSSM 服务管理器（x64）
│   ├── dpclat.exe                                   # DPC Latency Checker 1.4.0
│   ├── SetTimerResolutionService.exe                # SetTimerResolutionService V2
│   ├── 1SetTimerResolutionService.exe.ini           # 进程白名单示例（仅 srcds.exe 生效用）
│   ├── SystemVaribleFix.reg                         # 原版遗留文件（已禁用，脚本不会导入）
│   └── InstallUtil/
│       ├── InstallUtil.exe                          # .NET Framework 4.0 服务安装器
│       └── InstallUtilLib.dll
├── docs/                                             # 中英文项目文档
├── .gitattributes                                    # 锁定 .bat/.cmd 为 CRLF 防止 Git 破坏换行
└── .gitignore
```

---

## 快捷操作

```bat
:: 仅在 srcds.exe 运行时启用 0.5ms 精度（管理员权限执行后重启电脑）
ren "%ProgramFiles%\NSSM\1SetTimerResolutionService.exe.ini" SetTimerResolutionService.exe.ini

:: 恢复为全局常驻 0.5ms 精度（执行后重启电脑）
ren "%ProgramFiles%\NSSM\SetTimerResolutionService.exe.ini" 1SetTimerResolutionService.exe.ini

:: 管理员命令行采样 10 次并汇总 Max / Avg / Min / STDEV
验证工具MeasureSleep.exe --samples 10
```
