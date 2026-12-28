**中文** | [English](README_EN.md) · [使用教程](使用教程.md)

# L4D2 Windows 开服锁 SV 修复工具（20Cat 修复版） (`l4d2-srcds-sv-fix-20cat`)

![Platform](https://img.shields.io/badge/Platform-Windows%2010%2F11-0078D6?style=flat-square&logo=windows)
![Script](https://img.shields.io/badge/Script-Batch%20%2B%20PowerShell-4D4D4D?style=flat-square&logo=windowsterminal)
![Game](https://img.shields.io/badge/Game-Left%204%20Dead%202-B22222?style=flat-square)
![HPET](https://img.shields.io/badge/HPET-Auto%20Toggle-2E8B57?style=flat-square)

面向 **Windows 10 / 11《求生之路2》SRCDS 服主** 的开服锁 SV 修复与还原工具包（基于 20Cat 原版全面修复）。双击根目录的 `解决《求生之路2》Windows SRCDS开服锁SV问题.bat` 即可一键完成配置或恢复，也可运行 [环境检测与旧方案卸载工具.bat](../环境检测与旧方案卸载工具.bat) 执行 10 项只读体检与零残留卸载。

---

## 解决什么痛点

| 角色/场景 | 常见痛点 | 本工具如何解决 |
| :--- | :--- | :--- |
| **Win10 / Win11 服主** | 开服时服务器帧率（SV）被系统时钟精度锁死在 `64` 或 `512`，动态时钟与 HPET 导致帧时间剧烈抖动 | **一键配置 + 自动禁 HPET**：自动备份并写入 3 项 BCD 定时器参数、安装 `DPCLat` 与 `STR` 常驻服务以锁定 `0.5ms` 精度，并自动禁用 HPET |
| **Win11 服主** | Windows 11 下把 `srcds.exe` 控制台最小化或切到后台，SV 会瞬间被电源节流压回 `64` | **Win11 专项自动优化**：自动开启 `GlobalTimerResolutionRequests = 1`，并自动扫描 Steam 库与运行中进程为 `srcds.exe` 配置 `powercfg` 免电源节流（支持 `[P]` 菜单拖入自定义路径） |
| **原版 20Cat 用户** | 原版脚本易误导入 `SystemVaribleFix.reg` 清空系统 `PATH`、缺少自动关 HPET、删掉安装包就进不了恢复模式 | **原版缺陷彻底修复**：永久禁用 `SystemVaribleFix.reg`、不触碰系统 `PATH`；缺失 `所用软件/` 时仍可进入 `[A]` 恢复模式，全脚本采用 GBK + CRLF 防中文乱码 |
| **系统维护 / 切换方案** | 不清楚本机改过哪些系统项，或卸载旧方案后担心残留服务、内核驱动与注册表垃圾 | **10 项只读体检 + 零残留卸载**：启动即纯只读核查全部 10 项状态；一键卸载精准停止 20Cat 进程（不误杀其他 NSSM 服务）、可靠清理内核驱动并还原 BCD、HPET 与电源节流 |

---

## 核心功能

### 一键解锁：BCD、时钟服务与自动禁 HPET
- **BCD 备份与自动配置**：写入前自动备份当前 BCD 到 `%SystemDrive%\BCDBackup\`，设置并逐项校验 `useplatformclock no`、`useplatformtick yes`、`disabledynamictick yes`，任一步骤失败自动回滚。
- **双常驻时钟服务**：自动部署并校验 `DPCLat`（NSSM 托管 DPC Latency Checker）与 `STR`（SetTimerResolutionService）两项系统服务，将系统时钟精度解锁至 `0.5ms`，同时支持通过重命名 `.ini` 切换为仅在 `srcds.exe` 运行时生效。
- **自动禁用 / 启用 HPET**：安装时通过 `Disable-PnpDevice` 与 `pnputil` 自动禁用“高精度事件计时器 (HPET)”并复核状态（若受主板或策略限制则自动打开设备管理器供手动关闭），卸载时自动重新启用。

### Windows 11 专项优化：全局定时器与免电源节流
- **全局定时器开关**：在 Windows 11（Build ≥ 22000）上自动写入 `GlobalTimerResolutionRequests = 1`，在 Windows 10 上自动跳过。
- **自动扫描与自定义路径管理**：安装时自动扫描运行中 `srcds.exe` 与 Steam 库目录配置 `powercfg /powerthrottling disable`，并支持在安装末尾或主菜单 **`[P]`** 随时拖入自定义 SteamCMD 路径添加、查看或还原免节流规则。

### 环境体检与安全还原：10 项只读检测与零残留卸载
- **10 项纯只读体检**：运行 [环境检测与旧方案卸载工具.bat](../环境检测与旧方案卸载工具.bat) 即可在不改动系统的前提下，一次核查系统版本、Win11 开关、BCD、HPET、20Cat 进程、服务/驱动、`NSSM` 目录、驱动文件、注册表与 `srcds.exe` 免节流状态。
- **精准零残留卸载**：主脚本恢复模式（`[A]`）与独立卸载工具均只停止归属 20Cat 的进程与文件（保护其他 NSSM 服务与用户文件），通过系统 `MoveFileEx` 接口可靠登记被占用的 `dpclat_driver.sys` 于下次重启前删除，并彻底清理注册表与还原全部系统项。
- **原生避坑保障**：彻底移除 `SystemVaribleFix.reg` 导入调用，绝不修改系统 `PATH`；所有 `.bat` 均采用 GBK + CRLF 编码并由 `.gitattributes` 保护。

---

## 环境要求

| 项目 | 说明 |
| :--- | :--- |
| 操作系统 | Windows 10（已在 21H2 LTSC / 22H2 测试）/ Windows 11（已在 24H2 测试） |
| 系统权限 | 管理员权限（脚本启动时通过 UAC 自动申请） |
| 系统组件 | Windows 内置 `bcdedit.exe`、`powercfg.exe`、Windows PowerShell 5.1+、.NET Framework 4.0+ |
| 重启要求 | 完成安装或卸载还原后，均需重启电脑一次使 BCD、内核驱动、Win11 开关与 HPET 生效 |

> [!WARNING]
> **Windows 11 运行前必看**：① 若开启了 **BitLocker 加密**，修改 BCD 前请先备份 48 位恢复密钥或临时暂停保护；② 默认开启的 **内核隔离 → 内存完整性 (HVCI)** 可能拦截 `dpclat_driver.sys`。详见 [使用教程](使用教程.md)。

---

## 快速开始

1. **安装与解锁 SV**：双击根目录的 `解决《求生之路2》Windows SRCDS开服锁SV问题.bat` → 按 `Y` 确认执行（如有非 Steam 目录的 `srcds.exe`，在末尾提示处直接拖入即可）→ 完成后**重启电脑**。
2. **验证时钟精度**：重启后**右键 → 以管理员身份运行** [验证工具MeasureSleep.exe](../验证工具MeasureSleep.exe)，确认输出 `Resolution: 0.5000ms` 与 `slept 1.xxxxms`。
3. **体检或彻底卸载**：运行 [环境检测与旧方案卸载工具.bat](../环境检测与旧方案卸载工具.bat) 查看 10 项状态，输入 `2` 并确认 `YES` 后重启即可零残留还原（也可运行主脚本按 `A` 进入恢复模式）。

> 详细工作原理、Windows 11 避坑说明、完整系统变更清单与故障排查，请查看 **[使用教程](使用教程.md)**。

---

## 目录结构

```text
l4d2-srcds-sv-fix-20cat/
├── docs/                                            # 中英文双语文档（首页 + 使用教程）
│   ├── README.md                                    # 中文首页（GitHub 仓库主页自动渲染）
│   ├── README_EN.md                                 # English README
│   ├── 使用教程.md                                   # 详细操作流程、变更清单与故障排查（中文）
│   └── USER_GUIDE.md                                # Detailed User Guide & Troubleshooting (EN)
├── 解决《求生之路2》Windows SRCDS开服锁SV问题.bat      # 修复版主脚本（安装 / 自动禁HPET / Win11免节流 / 恢复卸载）
├── 环境检测与旧方案卸载工具.bat                       # 10 项纯只读体检 + 8 步一键彻底卸载与原生还原
├── 验证工具MeasureSleep.exe                          # 时钟精度与 Sleep 耗时验证工具（需右键管理员运行）
├── 使用说明.txt                                      # 原作者 20Cat 原始说明
├── 所用软件/
│   ├── nssm.exe                                     # NSSM 服务管理器（x64）
│   ├── dpclat.exe                                   # DPC Latency Checker 1.4.0
│   ├── SetTimerResolutionService.exe                # SetTimerResolutionService V2
│   ├── 1SetTimerResolutionService.exe.ini           # 进程白名单示例（仅 srcds.exe 生效用）
│   ├── SystemVaribleFix.reg                         # 原版遗留文件（已禁用，脚本绝不导入）
│   └── InstallUtil/
│       ├── InstallUtil.exe                          # .NET Framework 4.0 服务安装器
│       └── InstallUtilLib.dll
├── .gitattributes                                   # 锁定 .bat/.cmd 为 CRLF 防止 Git 破坏换行
└── .gitignore
```

---

## 命令行 / 快捷用法

```bat
:: 仅在 srcds.exe 运行时启用 0.5ms 精度（管理员命令行执行后重启电脑）
ren "%ProgramFiles%\NSSM\1SetTimerResolutionService.exe.ini" SetTimerResolutionService.exe.ini

:: 恢复为全局常驻 0.5ms 精度（执行后重启电脑）
ren "%ProgramFiles%\NSSM\SetTimerResolutionService.exe.ini" 1SetTimerResolutionService.exe.ini

:: 管理员命令行采样 10 次并汇总 Max / Avg / Min / STDEV
验证工具MeasureSleep.exe --samples 10
```
