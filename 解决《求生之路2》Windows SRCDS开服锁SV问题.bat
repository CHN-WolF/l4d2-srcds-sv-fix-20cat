@echo off
chcp 936 >nul
setlocal

:CheckAdmin
cls
set "SELF_PATH=%~f0"
fltmc >nul 2>&1
if errorlevel 1 (
	echo.
	echo.
	echo.
	echo 	程序需要管理员权限才能正常使用。请在弹出的『用户账户控制』窗口点击『是』。
	powershell -NoProfile -Command "Start-Process -FilePath $env:SELF_PATH -Verb RunAs"
	exit /b
)

pushd "%~dp0"
CD /D "%~dp0"

:Program_Start
set "pathBat=%~dp0"
set "lastRunTime="
set "hpetDisableStatus="
set "hpetEnableStatus="
set "win11GlobalTimerStatus="
set "ptAutoCount=0"
set "ptCustomCount=0"
set "ptResetCount=0"
set "driverPendingReboot=0"
set "driverDeleteFailed=0"
set "bcdRestoredFromBackup=0"
set "stepFailed=0"
set "batTitle=解决《求生之路2》Windows SRCDS开服锁SV问题 by 20Cat【修复版】"
call :Func_Init
call :Func_CheckSystemVariables

:Screen_UserSelect_0
color 0F&cls&title %batTitle% - 主界面
echo;&echo;
echo 	本工具即将进行以下步骤：
echo;
echo 	① 在 BCD 引导添加以下条目：
echo 	   - useplatformclock no / useplatformtick yes / disabledynamictick yes
echo;
echo 	② 安装常驻系统服务：
echo 	   - DPC Latency Checker (DPCLat) / SetTimerResolutionService (STR)
echo;
echo 	③ 自动禁用设备管理器中的“高精度事件计时器 (HPET)”
echo 	   （若受系统或硬件限制无法自动禁用，将打开设备管理器供手动关闭）
echo;
echo 	④ Windows 11 专项自动优化：
echo 	   - 仅 Win11 自动开启 GlobalTimerResolutionRequests = 1（Win10 自动跳过）
echo 	   - 自动扫描并为 srcds.exe 配置免电源节流（防最小化掉回 64 SV），支持拖入自定义路径
echo;&echo;
echo 				【注意事项】
echo 	- 工具执行前会备份 BCD 至 %pathBCDBackup%；若开启 BitLocker 请先备份恢复密钥或暂停保护。
echo 	- 如修改后系统异常，请再次运行工具按 [A] 进入恢复模式彻底还原。
echo;&echo;
echo 	请选择：
echo;
echo 	【Y】开始执行全部配置
echo 	【P】单独管理 srcds.exe 免电源节流（查看 / 拖入添加 / 还原）
if defined lastRunTime (echo 	【A】进入恢复模式（已检测到上次备份）) else (echo 	【A】进入恢复模式)
echo 	【N】退出
echo;&echo;
echo 请按下对应选项的【字母】：
choice /n /c YPAN
if "%errorlevel%" == "1" goto Screen_UserSelect_1
if "%errorlevel%" == "2" goto Screen_PowerThrottling_Menu
if "%errorlevel%" == "3" goto Screen_UserSelect_Recovery_0
if "%errorlevel%" == "4" exit /b 0
exit /b 0

:Screen_UserSelect_Recovery_0
color 0B&cls&title %batTitle% - 恢复模式
echo;&echo;
if defined lastRunTime goto ShowRecoveryHasBackup
echo 	没有检测到备份。若继续还原则会尝试删除以下 BCD 条目：
echo 	- useplatformclock
echo 	- useplatformtick
echo 	- disabledynamictick
goto ShowRecoveryCommon

:ShowRecoveryHasBackup
echo 	检测到上次备份：%lastRunTime%

:ShowRecoveryCommon
echo;&echo;
echo 	同时，将彻底卸载本工具安装的常驻系统服务、内核驱动与注册表残留，
echo 	还原 Win11 全局定时器开关与 srcds.exe 电源节流，并自动重新启用 HPET：
echo 	- DPC Latency Checker (DPCLat + dpclat_driver)
echo 	- SetTimerResolutionService (STR)
timeout /t 1 /nobreak>nul
echo;&echo;
echo 	请选择：
echo;
echo 	【Y】开始还原并彻底卸载
if defined lastRunTime echo 	【C】清除所有备份
echo 	【N】返回上一步
echo;&echo;
echo 请按下对应选项的【字母】：
if defined lastRunTime goto RecoveryChoiceWithClear
choice /n /c YN
if "%errorlevel%" == "1" goto Process_Recovery
if "%errorlevel%" == "2" goto Screen_UserSelect_0
exit /b 0

:RecoveryChoiceWithClear
choice /n /c YNC
if "%errorlevel%" == "1" goto Process_Recovery
if "%errorlevel%" == "2" goto Screen_UserSelect_0
if "%errorlevel%" == "3" goto Process_BCDBackup_Clear
exit /b 0

:Screen_UserSelect_1
color 0F&cls&title %batTitle% - 再次确认？
echo;&echo;
echo 	请再次确认开始操作（按 N 可返回主界面）。
echo 	提醒：如果您的 Win11 笔记本开启了 BitLocker，请先暂停保护或备份恢复密钥。
echo;&echo;&echo;
timeout /t 1 /nobreak>nul
echo 请按下【Y】确认，或按【N】返回：
choice /n /c YN
if "%errorlevel%" == "1" goto Process_Starting
if "%errorlevel%" == "2" goto Screen_UserSelect_0
exit /b 0

:Process_Starting
title %batTitle% - 正在处理中……
cls&echo;&echo;&echo 	正在处理中，请耐心等待……
set "stepFailed=0"
set "ptAutoCount=0"
set "ptCustomCount=0"
call :Func_CheckInstallerFiles
if "%stepFailed%" == "1" goto Screen_Failed_MissingFiles
call :Func_CheckSystemComponents
if "%stepFailed%" == "1" goto Screen_Failed_MissingFiles
call :Func_InstallService
if "%stepFailed%" == "1" goto Screen_Failed_1
call :Func_BCDBackup
call :Func_BCDTweak
call :Func_CheckBCD useplatformclock no
if "%stepFailed%" == "1" goto Screen_Failed_1
call :Func_CheckBCD useplatformtick yes
if "%stepFailed%" == "1" goto Screen_Failed_1
call :Func_CheckBCD disabledynamictick yes
if "%stepFailed%" == "1" goto Screen_Failed_1
call :Func_DisableHPET
call :Func_EnableWin11GlobalTimer
call :Func_AutoSrcdsPowerThrottling
call :Screen_OptionalCustomPowerThrottling
goto Screen_Success

:Process_Recovery
title %batTitle% - 正在还原并卸载……
cls&echo;&echo;&echo 	正在还原并彻底卸载，请耐心等待……
set "driverPendingReboot=0"
set "driverDeleteFailed=0"
set "bcdRestoredFromBackup=0"
set "ptResetCount=0"
set "fullpathBCDBackup_OLD=%pathBCDBackup%\BCDBackup_%lastRunTime%.bcd"
call :Func_RestoreBCD
call :Func_ResetSrcdsPowerThrottling
call :Func_UnInstallService
call :Func_DisableWin11GlobalTimer
call :Func_EnableHPET
goto Screen_Success_Recovery

:Process_BCDBackup_Clear
rd /s /q "%pathBCDBackup%">nul 2>nul
goto Screen_Success_ClearBackup

:Screen_OptionalCustomPowerThrottling
cls&title %batTitle% - srcds.exe 免电源节流配置
echo;
echo ====================================================================
echo   srcds.exe 免电源节流配置（防 Win11 最小化或后台掉回 64 SV）
echo ====================================================================
echo;
if "%ptAutoCount%" == "0" goto OptPtNoneAuto
echo 	已自动扫描并为 %ptAutoCount% 个 srcds.exe 配置了免电源节流。
goto OptPtPrompt

:OptPtNoneAuto
echo 	未在运行进程或 Steam 库中自动检测到 srcds.exe（例如使用自定义 SteamCMD 目录）。

:OptPtPrompt
echo 	如需额外为自定义路径配置免电源节流，请直接把 srcds.exe 或开服根目录
echo 	拖入此窗口并回车；不需要则直接按回车跳过（后续也可在主界面按 [P] 配置）。
echo;
:OptPtLoop
set "USER_SRCDS_INPUT="
set /p "USER_SRCDS_INPUT=路径（直接回车继续）: "
if not defined USER_SRCDS_INPUT goto :EOF
call :Func_ApplyPowerThrottlingInput DISABLE
goto OptPtLoop

:Screen_PowerThrottling_Menu
color 0F&cls&title %batTitle% - srcds.exe 免电源节流管理
echo;
echo ====================================================================
echo   srcds.exe 免电源节流管理 (powercfg /powerthrottling)
echo ====================================================================
echo;
echo   作用：防止 Windows 10/11 在 srcds 控制台最小化或切到后台时，
echo         触发电源节流并撤回高精度定时器，导致 SV 掉回 64。
echo;
echo   [1] 自动扫描 Steam 库与运行中进程，一键配置免电源节流
echo   [2] 拖入或粘贴 srcds.exe / 开服目录，关闭电源节流
echo   [3] 拖入或粘贴 srcds.exe / 开服目录，还原默认电源节流
echo   [4] 一键还原全部 srcds.exe 的默认电源节流设置
echo   [5] 查看当前 powercfg /powerthrottling list 列表
echo   [0] 返回主界面
echo;
set "PT_CHOICE="
set /p "PT_CHOICE=请输入选项编号并回车: "
if defined PT_CHOICE set "PT_CHOICE=%PT_CHOICE: =%"
if defined PT_CHOICE set "PT_CHOICE=%PT_CHOICE:"=%"
if "%PT_CHOICE%" == "1" goto PtMenu_Auto
if "%PT_CHOICE%" == "2" goto PtMenu_DisableOne
if "%PT_CHOICE%" == "3" goto PtMenu_ResetOne
if "%PT_CHOICE%" == "4" goto PtMenu_ResetAll
if "%PT_CHOICE%" == "5" goto PtMenu_List
if "%PT_CHOICE%" == "0" goto Screen_UserSelect_0
goto Screen_PowerThrottling_Menu

:PtMenu_Auto
echo;
set "ptAutoCount=0"
call :Func_AutoSrcdsPowerThrottling
if "%ptAutoCount%" == "0" echo   未在运行进程或 Steam 库中检测到 srcds.exe，请使用选项 [2] 拖入自定义路径。
echo;
pause
goto Screen_PowerThrottling_Menu

:PtMenu_DisableOne
echo;
echo 请把 srcds.exe 或开服根目录（如 D:\L4D2Server）拖入窗口并回车（留空返回）：
set "USER_SRCDS_INPUT="
set /p "USER_SRCDS_INPUT=路径: "
if not defined USER_SRCDS_INPUT goto Screen_PowerThrottling_Menu
call :Func_ApplyPowerThrottlingInput DISABLE
echo;
pause
goto Screen_PowerThrottling_Menu

:PtMenu_ResetOne
echo;
echo 请把要还原默认设置的 srcds.exe 或开服根目录拖入窗口并回车（留空返回）：
set "USER_SRCDS_INPUT="
set /p "USER_SRCDS_INPUT=路径: "
if not defined USER_SRCDS_INPUT goto Screen_PowerThrottling_Menu
call :Func_ApplyPowerThrottlingInput RESET
echo;
pause
goto Screen_PowerThrottling_Menu

:PtMenu_ResetAll
echo;
set "ptResetCount=0"
call :Func_ResetSrcdsPowerThrottling
if "%ptResetCount%" == "0" echo   当前列表中未检测到已配置的 srcds.exe 电源节流项。
echo;
pause
goto Screen_PowerThrottling_Menu

:PtMenu_List
echo;
echo === 当前 powercfg /powerthrottling list ===
powercfg.exe /powerthrottling list
echo ===========================================
echo;
pause
goto Screen_PowerThrottling_Menu

:Func_RestoreBCD
if not defined lastRunTime goto DoRevertBCD
if not exist "%fullpathBCDBackup_OLD%" goto DoRevertBCD
bcdedit.exe /import "%fullpathBCDBackup_OLD%">nul 2>nul
if errorlevel 1 goto DoRevertBCD
set "bcdRestoredFromBackup=1"
goto :EOF

:DoRevertBCD
call :Func_BCDTweak_Revert
goto :EOF

:Func_Init
set "pathBCDBackup=%systemdrive%\BCDBackup"
set "pathApp=%pathBat%所用软件"
set "exeNSSM=%pathApp%\nssm.exe"
set "exeDPCLat=%pathApp%\dpclat.exe"
set "exeInstUtil=%pathApp%\InstallUtil\InstallUtil.exe"
set "exeInstUtil_DLL=%pathApp%\InstallUtil\InstallUtilLib.dll"
set "exeTRS=%pathApp%\SetTimerResolutionService.exe"
set "iniTRS=%pathApp%\1SetTimerResolutionService.exe.ini"
set "pathApp_Inst=%programfiles%\NSSM"
set "exeNSSM_Inst=%pathApp_Inst%\nssm.exe"
set "exeDPCLat_Inst=%pathApp_Inst%\dpclat.exe"
set "exeTRS_Inst=%pathApp_Inst%\SetTimerResolutionService.exe"
set "nameService0=DPCLat"
set "nameService0Driver=dpclat_driver"
set "nameService1=STR"

set "lastRunTime="
if exist "%pathBCDBackup%\*.lastrun" (
	for /f "tokens=*" %%a in ('dir /a /b "%pathBCDBackup%\*.lastrun" 2^>nul') do set "lastRunTime=%%~na"
)
set "curDate="
for /f "usebackq delims=" %%i in (`powershell -NoProfile -Command "Get-Date -Format yyyyMMddHHmmss" 2^>nul`) do set "curDate=%%i"
if not defined curDate set "curDate=manual_backup"
set "fullpathBCDBackup_NEW=%pathBCDBackup%\BCDBackup_%curDate%.bcd"
goto :EOF

:Func_CheckInstallerFiles
if not exist "%exeNSSM%" set "stepFailed=1"
if not exist "%exeDPCLat%" set "stepFailed=1"
if not exist "%exeInstUtil%" set "stepFailed=1"
if not exist "%exeInstUtil_DLL%" set "stepFailed=1"
if not exist "%exeTRS%" set "stepFailed=1"
if not exist "%iniTRS%" set "stepFailed=1"
goto :EOF

:Func_InstallService
call :Func_UninstallService_Commands
mkdir "%pathApp_Inst%">nul 2>nul
copy /y "%exeNSSM%" "%pathApp_Inst%\">nul 2>nul
copy /y "%exeDPCLat%" "%pathApp_Inst%\">nul 2>nul
copy /y "%exeTRS%" "%pathApp_Inst%\">nul 2>nul
copy /y "%iniTRS%" "%pathApp_Inst%\">nul 2>nul
"%exeNSSM_Inst%" remove %nameService0% confirm>nul 2>nul
timeout /t 1 /nobreak>nul
"%exeNSSM_Inst%" install %nameService0% "%exeDPCLat_Inst%" confirm>nul 2>nul
"%exeInstUtil%" /i "%exeTRS_Inst%">nul 2>nul
del /f /q "%pathApp_Inst%\SetTimerResolutionService.InstallLog">nul 2>nul
del /f /q "%pathApp_Inst%\SetTimerResolutionService.InstallState">nul 2>nul
del /f /q "InstallUtil.InstallLog">nul 2>nul
timeout /t 1 /nobreak>nul
sc query %nameService0%>nul 2>nul || set "stepFailed=1"
sc query %nameService1%>nul 2>nul || set "stepFailed=1"
goto :EOF

:Func_UnInstallService
call :Func_UninstallService_Commands
if exist "%exeNSSM_Inst%" "%exeNSSM_Inst%" remove %nameService0% confirm>nul 2>nul
if exist "%exeInstUtil%" (
	if exist "%exeTRS_Inst%" "%exeInstUtil%" /u "%exeTRS_Inst%">nul 2>nul
)
sc delete %nameService0%>nul 2>nul
sc delete %nameService1%>nul 2>nul
sc delete %nameService0Driver%>nul 2>nul
timeout /t 1 /nobreak>nul

call :Func_DeleteFileOrSchedule "%windir%\system32\drivers\%nameService0Driver%.sys" DRIVER
call :Func_DeleteFileOrSchedule "%windir%\system32\%nameService0Driver%.sys" DRIVER
call :Func_CleanupNssmDir

reg delete "HKLM\SYSTEM\CurrentControlSet\Services\EventLog\Application\%nameService1%" /f>nul 2>nul
reg delete "HKCU\Software\Thesycon" /f>nul 2>nul
reg delete "HKLM\SOFTWARE\Thesycon" /f>nul 2>nul
reg delete "HKLM\SOFTWARE\WOW6432Node\Thesycon" /f>nul 2>nul
powershell -NoProfile -Command "$other = Get-CimInstance Win32_Service -ErrorAction SilentlyContinue | Where-Object { $_.PathName -match 'nssm' -and $_.Name -ne 'DPCLat' }; if (-not $other) { Remove-Item 'HKLM:\SYSTEM\CurrentControlSet\Services\EventLog\Application\NSSM' -Force -ErrorAction SilentlyContinue }" >nul 2>nul
del /f /q "InstallUtil.InstallLog">nul 2>nul
goto :EOF

:Func_CleanupNssmDir
if not exist "%pathApp_Inst%" goto :EOF
call :Func_DeleteFileOrSchedule "%pathApp_Inst%\dpclat.exe" APP
call :Func_DeleteFileOrSchedule "%pathApp_Inst%\SetTimerResolutionService.exe" APP
call :Func_DeleteFileOrSchedule "%pathApp_Inst%\1SetTimerResolutionService.exe.ini" APP
call :Func_DeleteFileOrSchedule "%pathApp_Inst%\SetTimerResolutionService.exe.ini" APP
call :Func_DeleteFileOrSchedule "%pathApp_Inst%\SetTimerResolutionService.InstallLog" APP
call :Func_DeleteFileOrSchedule "%pathApp_Inst%\SetTimerResolutionService.InstallState" APP
call :Func_DeleteFileOrSchedule "%pathApp_Inst%\powerthrottling_paths.txt" APP
set "otherNssmInDir=0"
for /f "usebackq delims=" %%C in (`powershell -NoProfile -Command "$p = Join-Path $env:ProgramFiles 'NSSM'; $o = @(Get-CimInstance Win32_Service -ErrorAction SilentlyContinue | Where-Object { $_.Name -ne 'DPCLat' -and $_.PathName -and $_.PathName.IndexOf($p, [System.StringComparison]::OrdinalIgnoreCase) -ge 0 }); Write-Output $o.Count" 2^>nul`) do set "otherNssmInDir=%%C"
if "%otherNssmInDir%" == "0" call :Func_DeleteFileOrSchedule "%pathApp_Inst%\nssm.exe" APP
rd "%pathApp_Inst%">nul 2>nul
goto :EOF

:Func_DeleteFileOrSchedule
set "TARGET_FILE=%~1"
set "TARGET_KIND=%~2"
if not exist "%TARGET_FILE%" goto :EOF
del /f /q "%TARGET_FILE%">nul 2>nul
if not exist "%TARGET_FILE%" goto :EOF
set "MOVE_OK=0"
for /f "usebackq delims=" %%R in (`powershell -NoProfile -Command "Add-Type -Namespace Win32 -Name Native -MemberDefinition '[DllImport(\"kernel32.dll\", SetLastError=true, CharSet=CharSet.Unicode)] public static extern bool MoveFileEx(string lpExistingFileName, IntPtr lpNewFileName, int dwFlags);'; if ([Win32.Native]::MoveFileEx($env:TARGET_FILE, [IntPtr]::Zero, 4)) { Write-Output 1 } else { Write-Output 0 }" 2^>nul`) do set "MOVE_OK=%%R"
if not "%TARGET_KIND%" == "DRIVER" goto :EOF
if "%MOVE_OK%" == "1" set "driverPendingReboot=1"
if not "%MOVE_OK%" == "1" set "driverDeleteFailed=1"
goto :EOF

:Func_UninstallService_Commands
sc stop %nameService0%>nul 2>nul
sc stop %nameService1%>nul 2>nul
sc stop %nameService0Driver%>nul 2>nul
timeout /t 1 /nobreak>nul
powershell -NoProfile -Command ^
  "$nssmPath = Join-Path $env:ProgramFiles 'NSSM';" ^
  "$dpclatSvc = Get-CimInstance Win32_Service -Filter 'Name=''DPCLat''' -ErrorAction SilentlyContinue;" ^
  "$dpclatPid = if ($dpclatSvc -and $dpclatSvc.ProcessId -gt 0) { [int]$dpclatSvc.ProcessId } else { -1 };" ^
  "Get-CimInstance Win32_Process -ErrorAction SilentlyContinue | Where-Object { $_.Name -in @('dpclat.exe','SetTimerResolutionService.exe') -or ($_.Name -eq 'nssm.exe' -and ($_.ProcessId -eq $dpclatPid -or $_.CommandLine -match 'DPCLat|dpclat' -or ($_.ExecutablePath -and $_.ExecutablePath.StartsWith($nssmPath, [System.StringComparison]::OrdinalIgnoreCase)))) } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }" >nul 2>nul
timeout /t 1 /nobreak>nul
sc stop %nameService0Driver%>nul 2>nul
goto :EOF

:Func_EnableWin11GlobalTimer
set "win11GlobalTimerStatus=FAILED"
for /f "usebackq delims=" %%W in (`powershell -NoProfile -Command "$b = [int](Get-CimInstance Win32_OperatingSystem).BuildNumber; if ($b -lt 22000) { Write-Output 'SKIPPED_WIN10'; exit 0 }; $k = 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\kernel'; try { New-ItemProperty -Path $k -Name 'GlobalTimerResolutionRequests' -PropertyType DWord -Value 1 -Force -ErrorAction Stop | Out-Null; $v = (Get-ItemProperty -Path $k -Name 'GlobalTimerResolutionRequests' -ErrorAction Stop).GlobalTimerResolutionRequests; if ($v -eq 1) { Write-Output 'ENABLED' } else { Write-Output 'FAILED' } } catch { Write-Output 'FAILED' }" 2^>nul`) do set "win11GlobalTimerStatus=%%W"
goto :EOF

:Func_DisableWin11GlobalTimer
reg delete "HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\kernel" /v GlobalTimerResolutionRequests /f >nul 2>nul
goto :EOF

:Func_AutoSrcdsPowerThrottling
set "ptAutoCount=0"
for /f "usebackq tokens=1,2 delims=|" %%A in (`powershell -NoProfile -Command "$found = New-Object System.Collections.Generic.HashSet[string]([System.StringComparer]::OrdinalIgnoreCase); foreach ($pr in (Get-CimInstance Win32_Process -Filter 'Name=''srcds.exe''' -ErrorAction SilentlyContinue)) { if ($pr.ExecutablePath -and (Test-Path -LiteralPath $pr.ExecutablePath -PathType Leaf)) { [void]$found.Add($pr.ExecutablePath) } }; $steamRoots = New-Object System.Collections.Generic.HashSet[string]([System.StringComparer]::OrdinalIgnoreCase); foreach ($rp in @('HKCU:\Software\Valve\Steam','HKLM:\SOFTWARE\WOW6432Node\Valve\Steam','HKLM:\SOFTWARE\Valve\Steam')) { $it = Get-ItemProperty -Path $rp -ErrorAction SilentlyContinue; if ($it) { foreach ($pn in @('SteamPath','InstallPath')) { $val = $it.$pn; if ($val) { [void]$steamRoots.Add($val.Replace('/','\').TrimEnd('\')) } } } }; $libs = New-Object System.Collections.Generic.HashSet[string]([System.StringComparer]::OrdinalIgnoreCase); foreach ($sr in $steamRoots) { if (Test-Path -LiteralPath $sr) { [void]$libs.Add($sr); $vdf = Join-Path $sr 'steamapps\libraryfolders.vdf'; if (Test-Path -LiteralPath $vdf) { $txt = Get-Content -LiteralPath $vdf -Raw -ErrorAction SilentlyContinue; foreach ($m in [regex]::Matches($txt, '\x22path\x22\s+\x22([^\x22]+)\x22')) { $lp = $m.Groups[1].Value.Replace('\\','\').TrimEnd('\'); if (Test-Path -LiteralPath $lp) { [void]$libs.Add($lp) } } } } }; foreach ($lib in $libs) { $common = Join-Path $lib 'steamapps\common'; if (Test-Path -LiteralPath $common) { foreach ($dir in (Get-ChildItem -LiteralPath $common -Directory -ErrorAction SilentlyContinue)) { $exe = Join-Path $dir.FullName 'srcds.exe'; if (Test-Path -LiteralPath $exe -PathType Leaf) { [void]$found.Add($exe) } } } }; $okCount = 0; $recDir = Join-Path $env:ProgramFiles 'NSSM'; $recFile = Join-Path $recDir 'powerthrottling_paths.txt'; $recSet = New-Object System.Collections.Generic.HashSet[string]([System.StringComparer]::OrdinalIgnoreCase); if (Test-Path -LiteralPath $recFile) { foreach ($ln in (Get-Content -LiteralPath $recFile -ErrorAction SilentlyContinue)) { $t = $ln.Trim(); if ($t) { [void]$recSet.Add($t) } } }; foreach ($exe in $found) { $null = powercfg.exe /powerthrottling disable /path $exe 2>&1; if ($LASTEXITCODE -eq 0) { $okCount++; [void]$recSet.Add($exe); Write-Output ('OK|' + $exe) } }; if ($okCount -gt 0 -and (Test-Path -LiteralPath $recDir)) { $recSet | Sort-Object | Set-Content -LiteralPath $recFile -Encoding UTF8 -ErrorAction SilentlyContinue }; Write-Output ('COUNT|' + $okCount)" 2^>nul`) do call :OnAutoPtLine "%%A" "%%B"
goto :EOF

:OnAutoPtLine
if "%~1" == "OK" echo   [已自动关闭电源节流] %~2
if "%~1" == "COUNT" set "ptAutoCount=%~2"
goto :EOF

:Func_ApplyPowerThrottlingInput
set "PT_ACTION=%~1"
set "PT_RES="
for /f "usebackq delims=" %%R in (`powershell -NoProfile -Command "$raw = $env:USER_SRCDS_INPUT; if (-not $raw) { Write-Output 'EMPTY'; exit 0 }; $p = $raw.Trim().Trim([char]34).Trim(); if (-not $p) { Write-Output 'EMPTY'; exit 0 }; $p = $p.TrimEnd('\'); if ($p -match '^[A-Za-z]:$') { $p = $p + '\' }; $exe = $null; if (Test-Path -LiteralPath $p -PathType Container) { $c1 = Join-Path $p 'srcds.exe'; $parent = Split-Path $p -Parent; $c2 = if ($parent) { Join-Path $parent 'srcds.exe' } else { '' }; if (Test-Path -LiteralPath $c1 -PathType Leaf) { $exe = (Get-Item -LiteralPath $c1).FullName } elseif ($c2 -and (Test-Path -LiteralPath $c2 -PathType Leaf)) { $exe = (Get-Item -LiteralPath $c2).FullName } else { Write-Output 'NOT_FOUND_IN_DIR'; exit 0 } } elseif (Test-Path -LiteralPath $p -PathType Leaf) { $exe = (Get-Item -LiteralPath $p).FullName } else { Write-Output 'NOT_FOUND'; exit 0 }; $act = if ($env:PT_ACTION -eq 'RESET') { 'reset' } else { 'disable' }; $null = powercfg.exe /powerthrottling $act /path $exe 2>&1; if ($LASTEXITCODE -ne 0) { Write-Output ('FAIL|' + $exe); exit 0 }; $recDir = Join-Path $env:ProgramFiles 'NSSM'; $recFile = Join-Path $recDir 'powerthrottling_paths.txt'; if (Test-Path -LiteralPath $recDir) { $recSet = New-Object System.Collections.Generic.HashSet[string]([System.StringComparer]::OrdinalIgnoreCase); if (Test-Path -LiteralPath $recFile) { foreach ($ln in (Get-Content -LiteralPath $recFile -ErrorAction SilentlyContinue)) { $t = $ln.Trim(); if ($t) { [void]$recSet.Add($t) } } }; if ($act -eq 'disable') { [void]$recSet.Add($exe) } else { [void]$recSet.Remove($exe) }; if ($recSet.Count -gt 0) { $recSet | Sort-Object | Set-Content -LiteralPath $recFile -Encoding UTF8 -ErrorAction SilentlyContinue } elseif (Test-Path -LiteralPath $recFile) { Remove-Item -LiteralPath $recFile -Force -ErrorAction SilentlyContinue } }; Write-Output ('OK|' + $exe)" 2^>nul`) do set "PT_RES=%%R"
if not defined PT_RES goto :EOF
if "%PT_RES%" == "EMPTY" goto :EOF
if "%PT_RES%" == "NOT_FOUND_IN_DIR" goto PtNotFoundInDir
if "%PT_RES%" == "NOT_FOUND" goto PtNotFound
set "PT_TAG="
set "PT_PATH="
for /f "tokens=1,2 delims=|" %%A in ("%PT_RES%") do (
	set "PT_TAG=%%A"
	set "PT_PATH=%%B"
)
if "%PT_TAG%" == "OK" goto PtOneOk
echo   [失败] powercfg 执行失败：%PT_PATH%
goto :EOF

:PtNotFoundInDir
echo   [提示] 该目录及上级目录下未找到 srcds.exe，请检查路径。
goto :EOF

:PtNotFound
echo   [提示] 找不到指定文件或目录，请重新确认路径。
goto :EOF

:PtOneOk
if "%PT_ACTION%" == "RESET" goto PtOneOkReset
set /a ptCustomCount+=1
echo   [成功] 已关闭电源节流：%PT_PATH%
goto :EOF

:PtOneOkReset
echo   [成功] 已还原默认电源节流：%PT_PATH%
goto :EOF

:Func_ResetSrcdsPowerThrottling
set "ptResetCount=0"
for /f "usebackq delims=" %%C in (`powershell -NoProfile -Command "$paths = New-Object System.Collections.Generic.HashSet[string]([System.StringComparer]::OrdinalIgnoreCase); $rec = Join-Path $env:ProgramFiles 'NSSM\powerthrottling_paths.txt'; if (Test-Path -LiteralPath $rec) { foreach ($ln in (Get-Content -LiteralPath $rec -ErrorAction SilentlyContinue)) { $t = $ln.Trim(); if ($t) { [void]$paths.Add($t) } } }; $out = powercfg.exe /powerthrottling list 2>&1 | Out-String; if ($LASTEXITCODE -eq 0) { foreach ($m in [regex]::Matches($out, '(?i)([A-Z]:\\[^\r\n]*?\\srcds\.exe)')) { [void]$paths.Add($m.Groups[1].Value.Trim()) } }; $cnt = 0; foreach ($p in $paths) { $null = powercfg.exe /powerthrottling reset /path $p 2>&1; if ($LASTEXITCODE -eq 0) { $cnt++ } }; Write-Output $cnt" 2^>nul`) do set "ptResetCount=%%C"
goto :EOF

:Func_DisableHPET
set "hpetDisableStatus=FAILED"
for /f "usebackq delims=" %%S in (`powershell -NoProfile -Command "$h = Get-PnpDevice | Where-Object { $_.InstanceId -like 'ACPI\PNP0103\*' -or $_.FriendlyName -match '高精度事件计时器|High precision event timer' } | Select-Object -First 1; if (-not $h) { Write-Output 'NOT_FOUND'; exit 0 }; $cfg = (Get-PnpDeviceProperty -InstanceId $h.InstanceId -KeyName 'DEVPKEY_Device_ConfigFlags' -ErrorAction SilentlyContinue).Data; if ($null -eq $cfg) { $cfg = 0 }; if ($h.Status -ne 'OK' -or (($cfg -band 1) -ne 0)) { Write-Output 'ALREADY_DISABLED'; exit 0 }; $pnpRc = -1; try { Disable-PnpDevice -InstanceId $h.InstanceId -Confirm:$false -ErrorAction Stop } catch { $null = pnputil.exe /disable-device $h.InstanceId 2>&1; $pnpRc = $LASTEXITCODE }; $after = Get-PnpDevice -InstanceId $h.InstanceId -ErrorAction SilentlyContinue; $cfg2 = (Get-PnpDeviceProperty -InstanceId $h.InstanceId -KeyName 'DEVPKEY_Device_ConfigFlags' -ErrorAction SilentlyContinue).Data; if ($null -eq $cfg2) { $cfg2 = 0 }; if ($after -and $after.Status -ne 'OK') { Write-Output 'DISABLED' } elseif ((($cfg2 -band 1) -ne 0) -or $pnpRc -eq 3010) { Write-Output 'DISABLED_REBOOT' } else { Write-Output 'FAILED' }" 2^>nul`) do set "hpetDisableStatus=%%S"
goto :EOF

:Func_EnableHPET
set "hpetEnableStatus=FAILED"
for /f "usebackq delims=" %%S in (`powershell -NoProfile -Command "$h = Get-PnpDevice | Where-Object { $_.InstanceId -like 'ACPI\PNP0103\*' -or $_.FriendlyName -match '高精度事件计时器|High precision event timer' } | Select-Object -First 1; if (-not $h) { Write-Output 'NOT_FOUND'; exit 0 }; $cfg = (Get-PnpDeviceProperty -InstanceId $h.InstanceId -KeyName 'DEVPKEY_Device_ConfigFlags' -ErrorAction SilentlyContinue).Data; if ($null -eq $cfg) { $cfg = 0 }; if ($h.Status -eq 'OK' -and (($cfg -band 1) -eq 0)) { Write-Output 'ALREADY_OK'; exit 0 }; $pnpRc = -1; try { Enable-PnpDevice -InstanceId $h.InstanceId -Confirm:$false -ErrorAction Stop } catch { $null = pnputil.exe /enable-device $h.InstanceId 2>&1; $pnpRc = $LASTEXITCODE }; $after = Get-PnpDevice -InstanceId $h.InstanceId -ErrorAction SilentlyContinue; $cfg2 = (Get-PnpDeviceProperty -InstanceId $h.InstanceId -KeyName 'DEVPKEY_Device_ConfigFlags' -ErrorAction SilentlyContinue).Data; if ($null -eq $cfg2) { $cfg2 = 0 }; if ($after -and $after.Status -eq 'OK' -and (($cfg2 -band 1) -eq 0)) { Write-Output 'ENABLED' } elseif ((($cfg2 -band 1) -eq 0) -or $pnpRc -eq 3010) { Write-Output 'ENABLED_REBOOT' } else { Write-Output 'FAILED' }" 2^>nul`) do set "hpetEnableStatus=%%S"
goto :EOF

:Func_FailedRevert
call :Func_UnInstallService
call :Func_BCDTweak_Revert
goto :EOF

:Func_BCDBackup
if not exist "%pathBCDBackup%" mkdir "%pathBCDBackup%"
del /q "%pathBCDBackup%\*.lastrun">nul 2>nul
type nul>>"%pathBCDBackup%\%curDate%.lastrun"
call :Func_BCDTweak_Revert
bcdedit.exe /export "%fullpathBCDBackup_NEW%">nul 2>nul
goto :EOF

:Func_BCDTweak
bcdedit.exe /set useplatformclock no>nul 2>nul
bcdedit.exe /set useplatformtick yes>nul 2>nul
bcdedit.exe /set disabledynamictick yes>nul 2>nul
goto :EOF

:Func_BCDTweak_Revert
bcdedit.exe /deletevalue useplatformclock>nul 2>nul
bcdedit.exe /deletevalue useplatformtick>nul 2>nul
bcdedit.exe /deletevalue disabledynamictick>nul 2>nul
goto :EOF

:Func_CheckBCD
set "strResult="
for /f "tokens=1,2" %%a in ('bcdedit.exe /enum {current} ^| findstr /i /b /c:"%1 "') do (
	if /I "%%a" == "%1" (if /I "%%b" == "%2" set "strResult=OK")
)
if not "%strResult%" == "OK" set "stepFailed=1"
goto :EOF

:Screen_Success
color 0A&cls&title %batTitle% - 执行完成
set /a ptTotalCount=%ptAutoCount%+%ptCustomCount%
echo;&echo;
echo 	- BCD 与系统服务：已成功配置 BCD 引导并安装 DPCLat / STR 服务。
if "%win11GlobalTimerStatus%" == "ENABLED" echo 	- Win11 全局定时器：已自动开启 GlobalTimerResolutionRequests = 1。
if "%win11GlobalTimerStatus%" == "SKIPPED_WIN10" echo 	- Win11 全局定时器：当前为 Windows 10，无需设置（已跳过）。
if "%win11GlobalTimerStatus%" == "FAILED" echo 	- Win11 全局定时器：[警告] 自动写入注册表失败。
if "%ptTotalCount%" == "0" (
	echo 	- srcds 免电源节流：未配置（后续可随时在主界面按 [P] 拖入 srcds.exe 配置）。
) else (
	echo 	- srcds 免电源节流：已成功为 %ptTotalCount% 个路径关闭电源节流。
)
if "%hpetDisableStatus%" == "DISABLED" goto Screen_Success_HPET_Disabled
if "%hpetDisableStatus%" == "DISABLED_REBOOT" goto Screen_Success_HPET_Reboot
if "%hpetDisableStatus%" == "ALREADY_DISABLED" goto Screen_Success_HPET_Already
if "%hpetDisableStatus%" == "NOT_FOUND" goto Screen_Success_HPET_NotFound
goto Screen_Success_HPET_Manual

:Screen_Success_HPET_Disabled
echo 	- HPET 设备：已自动禁用设备管理器中的“高精度事件计时器 (HPET)”。
echo;
echo 	请【重启电脑】使所有设置生效。
goto Screen_Success_Exit

:Screen_Success_HPET_Reboot
echo 	- HPET 设备：已标记禁用“高精度事件计时器 (HPET)”（重启后生效）。
echo;
echo 	请【重启电脑】使所有设置生效。
goto Screen_Success_Exit

:Screen_Success_HPET_Already
echo 	- HPET 设备：设备管理器中的“高精度事件计时器 (HPET)”此前已处于禁用状态。
echo;
echo 	请【重启电脑】使所有设置生效。
goto Screen_Success_Exit

:Screen_Success_HPET_NotFound
echo 	- HPET 设备：未检测到 HPET 设备（可能已在 BIOS 中关闭），无需手动禁用。
echo;
echo 	请【重启电脑】使所有设置生效。

:Screen_Success_Exit
echo;
timeout /t 1 /nobreak>nul
echo 	按任意键关闭窗口……
pause>nul
exit /b 0

:Screen_Success_HPET_Manual
color 0E
echo 	- HPET 设备：[提示] 自动禁用未能生效（可能受系统或硬件策略限制）。
echo;
echo 	接下来将打开“设备管理器”，请手动展开“系统设备”，
echo 	右键禁用“高精度事件计时器”，完成后重启电脑。
echo;&echo;
timeout /t 1 /nobreak>nul
echo 	我已了解，按任意键打开设备管理器……
pause>nul
start "" "devmgmt.msc"
exit /b 0

:Screen_Success_ClearBackup
color 0A&cls&title %batTitle% - 清除成功
echo;&echo;
echo 	已成功清除 BCD 备份，正在返回主界面中……
echo;&echo;
timeout /t 2 /nobreak>nul
goto Program_Start

:Screen_Success_Recovery
color 0A&cls&title %batTitle% - 还原完成
echo;&echo;
if "%bcdRestoredFromBackup%" == "1" goto ShowRecBCDImported
echo 	- BCD 引导：已清除相关定时器条目（恢复原生默认）。
goto ShowRecCommon

:ShowRecBCDImported
echo 	- BCD 引导：已从备份还原。

:ShowRecCommon
echo 	- 系统服务与残留：已停止并注销 DPCLat / STR / dpclat_driver 并清理 20Cat 文件与注册表。
echo 	- Win11 专项设置：已还原 GlobalTimerResolutionRequests（已重置 %ptResetCount% 个 srcds.exe 电源节流项）。
if "%driverPendingReboot%" == "1" goto ShowRecDrvPending
if "%driverDeleteFailed%" == "1" goto ShowRecDrvFailed
echo 	- 内核驱动文件：已清理。
goto ShowRecHPET

:ShowRecDrvPending
echo 	- 内核驱动文件：当前被内核占用，已可靠登记重启前自动删除。
goto ShowRecHPET

:ShowRecDrvFailed
echo 	- 内核驱动文件：[警告] 删除或登记重启前删除失败，请在重启后再次运行卸载工具。

:ShowRecHPET
if "%hpetEnableStatus%" == "ENABLED" echo 	- HPET 设备：已自动重新启用。
if "%hpetEnableStatus%" == "ENABLED_REBOOT" echo 	- HPET 设备：已重新启用（重启后生效）。
if "%hpetEnableStatus%" == "ALREADY_OK" echo 	- HPET 设备：已处于正常启用状态。
if "%hpetEnableStatus%" == "NOT_FOUND" echo 	- HPET 设备：未检测到设备，已跳过。
if "%hpetEnableStatus%" == "FAILED" echo 	- HPET 设备：[警告] 自动启用失败，请在设备管理器手动启用“高精度事件计时器”。
if exist "%pathBCDBackup%" echo 	- 备份目录：%pathBCDBackup% 仍保留以防回退需要，重启正常后可按 [A] -^> [C] 清除。
echo;
echo 	请【重启电脑】使全部还原生效。
echo;
timeout /t 1 /nobreak>nul
echo 	按任意键关闭窗口……
pause>nul
exit /b 0

:Screen_Failed_MissingFiles
color 0C&cls&title %batTitle% - 缺少必要文件
echo;&echo;
echo 	无法开始安装：缺少必要组件！
echo 	请检查当前目录下的“所用软件”文件夹及系统 bcdedit.exe 是否完整。
echo 	（本操作未对系统做任何修改；如需卸载旧安装，可返回主界面按 [A] 进入恢复模式。）
echo;&echo;
echo 	按任意键返回主界面……
pause>nul
goto Screen_UserSelect_0

:Screen_Failed_1
call :Func_FailedRevert
color 0C&cls&title %batTitle% - 执行失败
echo;&echo;
echo 	安装步骤执行失败！请检查是否被杀毒软件等阻止。
echo 	工具已撤回本次对系统的修改。
echo;&echo;&echo;&echo;
echo 	按任意键退出……
pause>nul
exit /b 1

:Func_CheckSystemVariables
where certutil.exe >nul 2>nul
if not errorlevel 1 goto :EOF
if exist "%SystemRoot%\System32\certutil.exe" (
	set "PATH=%SystemRoot%\System32;%SystemRoot%;%SystemRoot%\System32\Wbem;%SystemRoot%\System32\WindowsPowerShell\v1.0;%PATH%"
	color 07&cls&title 正在检查系统变量...
	echo,&echo,
	echo, 	工具检测到系统 PATH 缺少 System32 目录，已临时补全本次运行环境。
	echo, 	（为避免覆盖您已安装软件的环境变量，已禁用旧版清空式注册表导入。）
	echo,
	timeout /t 2 /nobreak>nul
)
goto :EOF

:Func_CheckSystemComponents
if not exist "%systemroot%\system32\bcdedit.exe" set "stepFailed=1"
goto :EOF
