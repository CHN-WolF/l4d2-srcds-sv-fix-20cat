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
echo 	- useplatformclock no
echo 	- useplatformtick yes
echo 	- disabledynamictick yes
echo;
echo 	② 安装以下常驻系统服务：
echo 	- DPC Latency Checker
echo 	- SetTimerResolutionService
echo;
echo 	③ 自动禁用设备管理器中的“高精度事件计时器 (HPET)”
echo 	   （若受系统或硬件限制无法自动禁用，将打开设备管理器供手动关闭）
echo;&echo;
echo 				【注意事项】
echo 	- 工具执行前，会对 BCD 进行备份，备份路径在 %pathBCDBackup%
echo 	- 如修改后系统出现变慢等问题，请再次运行工具并进入“恢复模式”。
echo 	- 如修改后无法进入系统，请自行进入 PE 并设法还原 BCD。
echo;&echo;
echo 	请选择：
echo;
echo 	【Y】开始执行步骤
if defined lastRunTime (echo 	【A】进入恢复模式（已检测到上次备份）) else (echo 	【A】进入恢复模式)
echo 	【N】退出
echo;&echo;
echo 请按下对应选项的【字母】：
choice /n /c YAN
if "%errorlevel%" == "1" goto Screen_UserSelect_1
if "%errorlevel%" == "2" goto Screen_UserSelect_Recovery_0
if "%errorlevel%" == "3" exit /b 0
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
echo 	并自动重新启用“高精度事件计时器 (HPET)”：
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
echo;&echo;&echo;&echo;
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
goto Screen_Success

:Process_Recovery
title %batTitle% - 正在还原并卸载……
cls&echo;&echo;&echo 	正在还原并彻底卸载，请耐心等待……
set "driverPendingReboot=0"
set "driverDeleteFailed=0"
set "bcdRestoredFromBackup=0"
set "fullpathBCDBackup_OLD=%pathBCDBackup%\BCDBackup_%lastRunTime%.bcd"
call :Func_RestoreBCD
call :Func_UnInstallService
call :Func_EnableHPET
goto Screen_Success_Recovery

:Process_BCDBackup_Clear
rd /s /q "%pathBCDBackup%">nul 2>nul
goto Screen_Success_ClearBackup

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
echo;&echo;
echo 	已成功配置 BCD 引导并安装常驻系统服务。
echo;
if "%hpetDisableStatus%" == "DISABLED" goto Screen_Success_HPET_Disabled
if "%hpetDisableStatus%" == "DISABLED_REBOOT" goto Screen_Success_HPET_Reboot
if "%hpetDisableStatus%" == "ALREADY_DISABLED" goto Screen_Success_HPET_Already
if "%hpetDisableStatus%" == "NOT_FOUND" goto Screen_Success_HPET_NotFound
goto Screen_Success_HPET_Manual

:Screen_Success_HPET_Disabled
echo 	已自动禁用设备管理器中的“高精度事件计时器 (HPET)”。
echo 	请重启电脑使所有设置生效。
goto Screen_Success_Exit

:Screen_Success_HPET_Reboot
echo 	已标记禁用“高精度事件计时器 (HPET)”（重启后生效）。
echo 	请重启电脑使所有设置生效。
goto Screen_Success_Exit

:Screen_Success_HPET_Already
echo 	设备管理器中的“高精度事件计时器 (HPET)”此前已处于禁用状态。
echo 	请重启电脑使所有设置生效。
goto Screen_Success_Exit

:Screen_Success_HPET_NotFound
echo 	未检测到 HPET 设备（可能已在 BIOS 中关闭），无需手动禁用。
echo 	请重启电脑使所有设置生效。

:Screen_Success_Exit
echo;
timeout /t 1 /nobreak>nul
echo 	按任意键关闭窗口……
pause>nul
exit /b 0

:Screen_Success_HPET_Manual
color 0E
echo 	[提示] 自动禁用 HPET 未能生效（可能受系统或硬件策略限制）。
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
