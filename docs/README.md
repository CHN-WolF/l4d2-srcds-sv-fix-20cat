**中文** | [English](README_EN.md) · [使用教程](使用教程.md)

# L4D2 Windows 开服锁 SV 修复工具（20Cat 修复版） (`l4d2-srcds-sv-fix-20cat`)

![Platform](https://img.shields.io/badge/Platform-Windows%2010%2F11-0078D6?style=flat-square&logo=windows)
![Script](https://img.shields.io/badge/Script-Batch%20%2B%20PowerShell-4D4D4D?style=flat-square&logo=windowsterminal)
![Game](https://img.shields.io/badge/Game-Left%204%20Dead%202-B22222?style=flat-square)
![HPET](https://img.shields.io/badge/HPET-Auto%20Toggle-2E8B57?style=flat-square)

用于解决 Windows 10 / Windows 11 下《求生之路2》SRCDS 开服时服务器帧率（SV）被锁在 64 或 512 的问题。本包基于 20Cat 原版工具制作，已全面修复目录路径、卸载残留、驱动占用与 `PATH` 覆盖等缺陷，并新增自动禁用/启用 HPET 与独立的 9 项体检卸载工具。直接运行根目录的 [`解决《求生之路2》Windows SRCDS开服锁SV问题.bat`](../解决《求生之路2》Windows%20SRCDS开服锁SV问题.bat) 开始配置，或运行 [`环境检测与旧方案卸载工具.bat`](../环境检测与旧方案卸载工具.bat) 进行只读体检与彻底还原。

---

## 核心特性

- **一键配置 + 自动禁用 HPET**：自动备份并写入 3 项 BCD 定时器参数，安装 `DPCLat`（NSSM + DPC Latency Checker）与 `STR`（SetTimerResolutionService）常驻服务，并自动通过 `Disable-PnpDevice` / `pnputil` 禁用“高精度事件计时器 (HPET)”（若受硬件或系统策略限制则自动打开设备管理器供手动关闭）。
- **彻底卸载与零残留还原**：主脚本恢复模式（`[A]`）与 [`环境检测与旧方案卸载工具.bat`](../环境检测与旧方案卸载工具.bat) 均支持精准停止 20Cat 进程（不误杀其他 NSSM 服务）、注销 `DPCLat`/`STR`/`dpclat_driver`、`MoveFileEx` 可靠登记被占用内核驱动重启前删除、按文件名安全清理 `%ProgramFiles%\NSSM`、清除 `EventLog`/`Thesycon` 注册表、还原 BCD 并自动重新启用 HPET。
- **9 项纯只读环境体检**：启动 [`环境检测与旧方案卸载工具.bat`](../环境检测与旧方案卸载工具.bat) 即可只读检查系统版本、Win11 全局定时器开关、BCD 条目、HPET 状态（含 `ConfigFlags`）、运行进程、服务/驱动、`NSSM` 目录、驱动与重启删除队列及注册表/备份残留。
- **全面修复 20Cat 原版缺陷**：对齐当前 `所用软件/` 目录结构，缺失安装包文件时仍可正常进入恢复模式且不误触回滚；禁用 `SystemVaribleFix.reg`（绝不清空系统 `PATH`）；全部 `.bat` 采用 GBK + CRLF 并配 `.gitattributes` 保护，杜绝中文乱码。

---

## 环境要求

| 项目 | 说明 |
|---|---|
| 操作系统 | Windows 10（已在 21H2 LTSC / 22H2 测试）/ Windows 11（已在 24H2 测试） |
| 权限 | 管理员权限（脚本启动时通过 UAC 自动申请） |
| 系统组件 | Windows 内置 `bcdedit.exe`、Windows PowerShell 5.1+、.NET Framework 4.0+ |
| 重启要求 | 完成安装或卸载还原后，均需重启电脑一次使 BCD、内核驱动与 HPET 生效 |

---

## 快速开始

1. **安装与解锁 SV**：双击运行 [`解决《求生之路2》Windows SRCDS开服锁SV问题.bat`](../解决《求生之路2》Windows%20SRCDS开服锁SV问题.bat) → 按 `Y` 确认执行 → 完成后**重启电脑**。
2. **验证时钟精度**：重启后右键以管理员身份运行 [`验证工具MeasureSleep.exe`](../验证工具MeasureSleep.exe)，看到 `Resolution: 0.5000ms` 与 `slept 1.xxxxms` 即表示生效。
3. **体检或彻底卸载**：运行 [`环境检测与旧方案卸载工具.bat`](../环境检测与旧方案卸载工具.bat) 查看 9 项状态，选 `2` 并输入 `YES` 重启即可零残留还原；也可直接运行主脚本按 `A` 进入恢复模式。

详细操作流程、按需生效设置、卸载清理清单与常见问题见 [使用教程](使用教程.md)。

---

## 目录结构

```text
解决求生Windows开服锁SV问题/
├── 解决《求生之路2》Windows SRCDS开服锁SV问题.bat   # 修复版主脚本（安装 / 自动禁HPET / 恢复模式卸载）
├── 环境检测与旧方案卸载工具.bat                      # 9 项纯只读体检 + 一键彻底卸载与原生还原
├── 验证工具MeasureSleep.exe                         # 时钟精度与 Sleep 耗时验证工具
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
```
