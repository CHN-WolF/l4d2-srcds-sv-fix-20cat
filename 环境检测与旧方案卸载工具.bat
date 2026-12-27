@echo off
chcp 936 >nul
setlocal
title 系统定时器环境体检与 20Cat 旧方案彻底卸载工具

:: 检查管理员权限
set "SELF_PATH=%~f0"
fltmc >nul 2>&1
if errorlevel 1 (
    echo 正在请求管理员权限以读取 BCD、服务、驱动与设备状态 ...
    powershell -NoProfile -Command "Start-Process -FilePath $env:SELF_PATH -Verb RunAs"
    exit /b
)

:SHOW_STATUS
cls
echo ====================================================================
echo   系统定时器环境体检 与 20Cat 旧方案彻底卸载工具
echo   （启动仅做纯只读检测，绝不擅自修改系统，绝不触碰 PATH 环境变量）
echo ====================================================================
echo.

powershell -NoProfile -Command ^
  "$os = Get-CimInstance Win32_OperatingSystem;" ^
  "Write-Host ('[1]  系统版本       : ' + $os.Caption + ' (Build ' + $os.BuildNumber + ')');" ^
  "$k = 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\kernel';" ^
  "$g = (Get-ItemProperty -Path $k -Name 'GlobalTimerResolutionRequests' -ErrorAction SilentlyContinue).GlobalTimerResolutionRequests;" ^
  "$gStr = if ($null -eq $g) { '未设置 (默认)' } else { [string]$g };" ^
  "Write-Host ('[2]  Win11全局开关  : GlobalTimerResolutionRequests = ' + $gStr);" ^
  "$bcd = bcdedit.exe /enum '{current}' 2>&1 | Out-String;" ^
  "$bcdCode = $LASTEXITCODE;" ^
  "$flags = @('useplatformclock','useplatformtick','disabledynamictick');" ^
  "$foundFlags = @();" ^
  "foreach ($f in $flags) { if ($bcd -match ('(?im)^\s*' + $f + '\s+(\S+)')) { $foundFlags += ($f + '=' + $matches[1]) } };" ^
  "$bcdStr = if ($bcdCode -ne 0) { '读取失败 (需管理员权限)' } elseif ($foundFlags.Count -eq 0) { '原生默认 (无定时器调试条目)' } else { $foundFlags -join ', ' };" ^
  "Write-Host ('[3]  BCD 定时器项   : ' + $bcdStr);" ^
  "$hpet = Get-PnpDevice | Where-Object { $_.InstanceId -like 'ACPI\PNP0103\*' -or $_.FriendlyName -match '高精度事件计时器|High precision event timer' } | Select-Object -First 1;" ^
  "if ($null -eq $hpet) { $hpetStr = '未检测到设备' } else {" ^
  "  $cfg = (Get-PnpDeviceProperty -InstanceId $hpet.InstanceId -KeyName 'DEVPKEY_Device_ConfigFlags' -ErrorAction SilentlyContinue).Data;" ^
  "  if ($null -eq $cfg) { $cfg = 0 };" ^
  "  if ($hpet.Status -eq 'OK' -and (($cfg -band 1) -eq 0)) { $hpetStr = '正常启用 (OK)' }" ^
  "  elseif (($cfg -band 1) -ne 0 -and $hpet.Status -eq 'OK') { $hpetStr = '已标记禁用 (需重启生效)' }" ^
  "  elseif (($cfg -band 1) -ne 0) { $hpetStr = '已禁用 (' + $hpet.Status + ')' }" ^
  "  else { $hpetStr = '已禁用或异常 (' + $hpet.Status + ')' }" ^
  "};" ^
  "Write-Host ('[4]  设备管理器HPET : ' + $hpetStr);" ^
  "$nssmPath = Join-Path $env:ProgramFiles 'NSSM';" ^
  "$dpclatSvc = Get-CimInstance Win32_Service -Filter 'Name=''DPCLat''' -ErrorAction SilentlyContinue;" ^
  "$dpclatPid = if ($dpclatSvc -and $dpclatSvc.ProcessId -gt 0) { [int]$dpclatSvc.ProcessId } else { -1 };" ^
  "$procNames = @(Get-CimInstance Win32_Process -ErrorAction SilentlyContinue | Where-Object { $_.Name -in @('dpclat.exe','SetTimerResolutionService.exe') -or ($_.Name -eq 'nssm.exe' -and ($_.ProcessId -eq $dpclatPid -or $_.CommandLine -match 'DPCLat|dpclat' -or ($_.ExecutablePath -and $_.ExecutablePath.StartsWith($nssmPath, [System.StringComparison]::OrdinalIgnoreCase)))) } | Select-Object -ExpandProperty Name -Unique);" ^
  "Write-Host ('[5]  20Cat运行进程  : ' + $(if ($procNames.Count -gt 0) { $procNames -join ', ' } else { '无 (干净)' }));" ^
  "foreach ($svc in @('DPCLat','STR','dpclat_driver')) {" ^
  "  $s = Get-CimInstance Win32_Service -Filter ('Name=''' + $svc + '''') -ErrorAction SilentlyContinue;" ^
  "  if (-not $s) { $s = Get-CimInstance Win32_SystemDriver -Filter ('Name=''' + $svc + '''') -ErrorAction SilentlyContinue };" ^
  "  $st = if ($s) { $s.State + ' (已安装)' } else { '未安装 (干净)' };" ^
  "  Write-Host ('[6]  服务/驱动 ' + $svc.PadRight(13) + ': ' + $st);" ^
  "};" ^
  "$known20 = @('dpclat.exe','SetTimerResolutionService.exe','1SetTimerResolutionService.exe.ini','SetTimerResolutionService.exe.ini','SetTimerResolutionService.InstallLog','SetTimerResolutionService.InstallState','powerthrottling_paths.txt','nssm.exe');" ^
  "$otherNssmInDir = @(Get-CimInstance Win32_Service -ErrorAction SilentlyContinue | Where-Object { $_.Name -ne 'DPCLat' -and $_.PathName -and $_.PathName.IndexOf($nssmPath, [System.StringComparison]::OrdinalIgnoreCase) -ge 0 });" ^
  "if (-not (Test-Path -LiteralPath $nssmPath)) { $nssmStr = '不存在 (干净)' } else {" ^
  "  $items = @(Get-ChildItem -LiteralPath $nssmPath -Force -ErrorAction SilentlyContinue);" ^
  "  $has20 = $false; $hasOther = $false;" ^
  "  foreach ($it in $items) {" ^
  "    if ($it.PSIsContainer) { $hasOther = $true }" ^
  "    elseif ($it.Name -ieq 'nssm.exe') { if ($otherNssmInDir.Count -gt 0) { $hasOther = $true } else { $has20 = $true } }" ^
  "    elseif ($known20 -contains $it.Name) { $has20 = $true }" ^
  "    else { $hasOther = $true }" ^
  "  };" ^
  "  if ($items.Count -eq 0) { $nssmStr = '存在空目录 (' + $nssmPath + ')' }" ^
  "  elseif ($has20 -and $hasOther) { $nssmStr = '存在，含20Cat文件与其他文件 (' + $nssmPath + ')' }" ^
  "  elseif ($has20) { $nssmStr = '存在 (' + $nssmPath + ')' }" ^
  "  else { $nssmStr = '存在，仅含其他文件 (' + $nssmPath + '，卸载时将保留)' }" ^
  "};" ^
  "Write-Host ('[7]  NSSM安装目录   : ' + $nssmStr);" ^
  "$sys1 = Join-Path $env:WINDIR 'system32\drivers\dpclat_driver.sys';" ^
  "$sys2 = Join-Path $env:WINDIR 'system32\dpclat_driver.sys';" ^
  "$pfr = (Get-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager' -Name 'PendingFileRenameOperations' -ErrorAction SilentlyContinue).PendingFileRenameOperations;" ^
  "$pendingSys = $false;" ^
  "if ($pfr) { for ($i = 0; $i -lt $pfr.Length - 1; $i += 2) { if ($pfr[$i] -match 'dpclat_driver\.sys$' -and [string]::IsNullOrEmpty($pfr[$i + 1])) { $pendingSys = $true } } };" ^
  "$sysFound = @(); if (Test-Path -LiteralPath $sys1) { $sysFound += 'system32\drivers\dpclat_driver.sys' }; if (Test-Path -LiteralPath $sys2) { $sysFound += 'system32\dpclat_driver.sys' };" ^
  "$sysStr = if ($sysFound.Count -eq 0) { '不存在 (干净)' } elseif ($pendingSys) { '存在，已登记重启前自动删除 (' + ($sysFound -join ', ') + ')' } else { '存在 (' + ($sysFound -join ', ') + ')' };" ^
  "Write-Host ('[8]  内核驱动文件   : ' + $sysStr);" ^
  "$otherAnyNssm = @(Get-CimInstance Win32_Service -ErrorAction SilentlyContinue | Where-Object { $_.PathName -match 'nssm' -and $_.Name -ne 'DPCLat' });" ^
  "$evList = @();" ^
  "if (Test-Path 'HKLM:\SYSTEM\CurrentControlSet\Services\EventLog\Application\STR') { $evList += 'EventLog\STR' };" ^
  "if ((Test-Path 'HKLM:\SYSTEM\CurrentControlSet\Services\EventLog\Application\NSSM') -and $otherAnyNssm.Count -eq 0) { $evList += 'EventLog\NSSM' };" ^
  "if ((Test-Path 'HKCU:\Software\Thesycon') -or (Test-Path 'HKLM:\SOFTWARE\Thesycon') -or (Test-Path 'HKLM:\SOFTWARE\WOW6432Node\Thesycon')) { $evList += 'Thesycon注册表' };" ^
  "$bcdBakDir = Join-Path ($env:SystemDrive + '\') 'BCDBackup';" ^
  "if (Test-Path -LiteralPath $bcdBakDir) { $evList += $bcdBakDir };" ^
  "Write-Host ('[9]  其他残留项     : ' + $(if ($evList.Count -gt 0) { $evList -join ', ' } else { '无 (干净)' }));" ^
  "$ptOut = powercfg.exe /powerthrottling list 2>&1 | Out-String;" ^
  "$ptCode = $LASTEXITCODE;" ^
  "$ptPaths = @();" ^
  "if ($ptCode -eq 0) { foreach ($m in [regex]::Matches($ptOut, '(?i)([A-Z]:\\[^\r\n]*?\\srcds\.exe)')) { $v = $m.Groups[1].Value.Trim(); if ($ptPaths -notcontains $v) { $ptPaths += $v } } };" ^
  "$ptStr = if ($ptCode -ne 0) { '读取失败 (需管理员权限)' } elseif ($ptPaths.Count -eq 0) { '未设置 (默认)' } else { '已配置 (' + ($ptPaths -join '; ') + ')' };" ^
  "Write-Host ('[10] srcds免电源节流: ' + $ptStr);"

echo.
echo ====================================================================
echo   请选择操作：
echo   [1] 刷新查看当前状态（纯只读）
echo   [2] 一键彻底卸载 20Cat 方案（零残留 + 还原BCD/Win11开关/免节流 + 启用HPET）
echo   [0] 退出
echo ====================================================================
echo.
set "CHOICE="
set /p "CHOICE=请输入选项编号并回车: "
if defined CHOICE set "CHOICE=%CHOICE: =%"
if defined CHOICE set "CHOICE=%CHOICE:"=%"

if "%CHOICE%"=="1" goto SHOW_STATUS
if "%CHOICE%"=="2" goto DO_CLEANUP
if "%CHOICE%"=="0" exit /b 0
goto SHOW_STATUS

:DO_CLEANUP
echo.
echo 即将执行以下【彻底卸载与原生还原】步骤：
echo   1. 停止 DPCLat / STR / dpclat_driver 服务与驱动，并仅结束 20Cat 驻留进程；
echo   2. 彻底注销上述 3 个服务与内核驱动；
echo   3. 删除 system32\drivers\dpclat_driver.sys（若正被内核占用则可靠登记重启前删除）；
echo   4. 还原 srcds.exe 电源节流设置，安全清理 %ProgramFiles%\NSSM 中的 20Cat 文件及 %SystemDrive%\BCDBackup；
echo   5. 清理 EventLog\Application\STR、Thesycon 注册表及（无其他 NSSM 服务时的）EventLog\Application\NSSM；
echo   6. 删除 BCD 中的 useplatformclock / useplatformtick / disabledynamictick（恢复 Windows 原生默认）；
echo   7. 删除 Win11 全局定时器开关 GlobalTimerResolutionRequests（恢复系统默认）；
echo   8. 自动重新启用设备管理器中的“高精度事件计时器 (HPET)”并核验状态；
echo   * 本脚本绝不触碰你的系统 PATH 环境变量，也不影响其他 NSSM 服务！
echo.
set "CONFIRM="
set /p "CONFIRM=如确认继续，请输入 YES 后回车（其他任意输入取消）: "
if defined CONFIRM set "CONFIRM=%CONFIRM: =%"
if defined CONFIRM set "CONFIRM=%CONFIRM:"=%"
if /i not "%CONFIRM%"=="YES" goto SHOW_STATUS

echo.
echo [步骤 1/8] 停止服务、内核驱动并结束 20Cat 驻留进程 ...
sc stop DPCLat >nul 2>&1
sc stop STR >nul 2>&1
sc stop dpclat_driver >nul 2>&1
timeout /t 1 /nobreak >nul
powershell -NoProfile -Command ^
  "$nssmPath = Join-Path $env:ProgramFiles 'NSSM';" ^
  "$dpclatSvc = Get-CimInstance Win32_Service -Filter 'Name=''DPCLat''' -ErrorAction SilentlyContinue;" ^
  "$dpclatPid = if ($dpclatSvc -and $dpclatSvc.ProcessId -gt 0) { [int]$dpclatSvc.ProcessId } else { -1 };" ^
  "Get-CimInstance Win32_Process -ErrorAction SilentlyContinue | Where-Object { $_.Name -in @('dpclat.exe','SetTimerResolutionService.exe') -or ($_.Name -eq 'nssm.exe' -and ($_.ProcessId -eq $dpclatPid -or $_.CommandLine -match 'DPCLat|dpclat' -or ($_.ExecutablePath -and $_.ExecutablePath.StartsWith($nssmPath, [System.StringComparison]::OrdinalIgnoreCase)))) } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }" >nul 2>&1
timeout /t 1 /nobreak >nul
sc stop dpclat_driver >nul 2>&1

echo [步骤 2/8] 注销 DPCLat / STR / dpclat_driver 服务与内核驱动 ...
if exist "%ProgramFiles%\NSSM\nssm.exe" (
    "%ProgramFiles%\NSSM\nssm.exe" remove DPCLat confirm >nul 2>&1
)
sc delete DPCLat >nul 2>&1
sc delete STR >nul 2>&1
sc delete dpclat_driver >nul 2>&1
timeout /t 1 /nobreak >nul

echo [步骤 3/8] 删除内核驱动文件 dpclat_driver.sys ...
call :DeleteFileOrSchedule "%windir%\system32\drivers\dpclat_driver.sys"
call :DeleteFileOrSchedule "%windir%\system32\dpclat_driver.sys"

echo [步骤 4/8] 还原 srcds.exe 电源节流并安全清理 20Cat 目录与旧 BCD 备份 ...
call :ResetSrcdsPowerThrottling
call :CleanupNssmDir
if exist "InstallUtil.InstallLog" del /f /q "InstallUtil.InstallLog" >nul 2>&1
if exist "%SystemDrive%\BCDBackup" rd /s /q "%SystemDrive%\BCDBackup" >nul 2>&1

echo [步骤 5/8] 清理 EventLog 与 Thesycon 注册表残留 ...
reg delete "HKLM\SYSTEM\CurrentControlSet\Services\EventLog\Application\STR" /f >nul 2>&1
reg delete "HKCU\Software\Thesycon" /f >nul 2>&1
reg delete "HKLM\SOFTWARE\Thesycon" /f >nul 2>&1
reg delete "HKLM\SOFTWARE\WOW6432Node\Thesycon" /f >nul 2>&1
powershell -NoProfile -Command ^
  "$other = Get-CimInstance Win32_Service -ErrorAction SilentlyContinue | Where-Object { $_.PathName -match 'nssm' -and $_.Name -ne 'DPCLat' };" ^
  "if (-not $other) { Remove-Item 'HKLM:\SYSTEM\CurrentControlSet\Services\EventLog\Application\NSSM' -Force -ErrorAction SilentlyContinue }" >nul 2>&1

echo [步骤 6/8] 清除三项 BCD 定时器调试参数（恢复原生默认）...
bcdedit.exe /deletevalue useplatformclock >nul 2>&1
bcdedit.exe /deletevalue useplatformtick >nul 2>&1
bcdedit.exe /deletevalue disabledynamictick >nul 2>&1

echo [步骤 7/8] 还原 Win11 全局定时器注册表开关 ...
reg delete "HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\kernel" /v GlobalTimerResolutionRequests /f >nul 2>&1

echo [步骤 8/8] 重新启用设备管理器中的“高精度事件计时器 (HPET)” ...
powershell -NoProfile -Command ^
  "$hpet = Get-PnpDevice | Where-Object { $_.InstanceId -like 'ACPI\PNP0103\*' -or $_.FriendlyName -match '高精度事件计时器|High precision event timer' } | Select-Object -First 1;" ^
  "if (-not $hpet) { Write-Host '  未找到 HPET 设备，跳过。'; exit 0 };" ^
  "$cfg = (Get-PnpDeviceProperty -InstanceId $hpet.InstanceId -KeyName 'DEVPKEY_Device_ConfigFlags' -ErrorAction SilentlyContinue).Data;" ^
  "if ($null -eq $cfg) { $cfg = 0 };" ^
  "if ($hpet.Status -eq 'OK' -and (($cfg -band 1) -eq 0)) { Write-Host '  HPET 已处于正常启用状态。'; exit 0 };" ^
  "$pnpRc = -1;" ^
  "try { Enable-PnpDevice -InstanceId $hpet.InstanceId -Confirm:$false -ErrorAction Stop } catch { $null = pnputil.exe /enable-device $hpet.InstanceId 2>&1; $pnpRc = $LASTEXITCODE };" ^
  "$after = Get-PnpDevice -InstanceId $hpet.InstanceId -ErrorAction SilentlyContinue;" ^
  "$cfg2 = (Get-PnpDeviceProperty -InstanceId $hpet.InstanceId -KeyName 'DEVPKEY_Device_ConfigFlags' -ErrorAction SilentlyContinue).Data;" ^
  "if ($null -eq $cfg2) { $cfg2 = 0 };" ^
  "if ($after -and $after.Status -eq 'OK' -and (($cfg2 -band 1) -eq 0)) { Write-Host '  已成功重新启用 HPET 设备。' }" ^
  "elseif ((($cfg2 -band 1) -eq 0) -or $pnpRc -eq 3010) { Write-Host '  已重新启用 HPET 设备（需重启后生效）。' }" ^
  "else { Write-Host '  [警告] 自动启用 HPET 失败，请手动打开设备管理器启用“高精度事件计时器”。' }"

echo.
echo ====================================================================
echo   彻底卸载完成！请【重启电脑】使 BCD、内核驱动与 HPET 彻底恢复原生状态。
echo   重启后可再次打开本工具选 [1] 确认所有 10 项均已恢复“干净/默认/OK”。
echo   详细说明与故障排查请参阅 docs\README.md 与 docs\使用教程.md。
echo ====================================================================
echo.
pause
goto SHOW_STATUS

:ResetSrcdsPowerThrottling
powershell -NoProfile -Command ^
  "$paths = New-Object System.Collections.Generic.HashSet[string]([System.StringComparer]::OrdinalIgnoreCase);" ^
  "$rec = Join-Path $env:ProgramFiles 'NSSM\powerthrottling_paths.txt';" ^
  "if (Test-Path -LiteralPath $rec) { foreach ($ln in (Get-Content -LiteralPath $rec -ErrorAction SilentlyContinue)) { $t = $ln.Trim(); if ($t) { [void]$paths.Add($t) } } };" ^
  "$out = powercfg.exe /powerthrottling list 2>&1 | Out-String;" ^
  "if ($LASTEXITCODE -eq 0) { foreach ($m in [regex]::Matches($out, '(?i)([A-Z]:\\[^\r\n]*?\\srcds\.exe)')) { [void]$paths.Add($m.Groups[1].Value.Trim()) } };" ^
  "foreach ($p in $paths) { $null = powercfg.exe /powerthrottling reset /path $p 2>&1; if ($LASTEXITCODE -eq 0) { Write-Host ('  已还原电源节流: ' + $p) } }"
goto :EOF

:CleanupNssmDir
if not exist "%ProgramFiles%\NSSM" goto :EOF
call :DeleteFileOrSchedule "%ProgramFiles%\NSSM\dpclat.exe"
call :DeleteFileOrSchedule "%ProgramFiles%\NSSM\SetTimerResolutionService.exe"
call :DeleteFileOrSchedule "%ProgramFiles%\NSSM\1SetTimerResolutionService.exe.ini"
call :DeleteFileOrSchedule "%ProgramFiles%\NSSM\SetTimerResolutionService.exe.ini"
call :DeleteFileOrSchedule "%ProgramFiles%\NSSM\SetTimerResolutionService.InstallLog"
call :DeleteFileOrSchedule "%ProgramFiles%\NSSM\SetTimerResolutionService.InstallState"
call :DeleteFileOrSchedule "%ProgramFiles%\NSSM\powerthrottling_paths.txt"
set "OTHER_NSSM_IN_DIR=0"
for /f "usebackq delims=" %%C in (`powershell -NoProfile -Command "$p = Join-Path $env:ProgramFiles 'NSSM'; $o = @(Get-CimInstance Win32_Service -ErrorAction SilentlyContinue | Where-Object { $_.Name -ne 'DPCLat' -and $_.PathName -and $_.PathName.IndexOf($p, [System.StringComparison]::OrdinalIgnoreCase) -ge 0 }); Write-Output $o.Count" 2^>nul`) do set "OTHER_NSSM_IN_DIR=%%C"
if "%OTHER_NSSM_IN_DIR%"=="0" goto DeleteNssmExe
echo   [提示] 检测到其他服务正在使用 %ProgramFiles%\NSSM\nssm.exe，已安全保留。
goto TryRemoveNssmDir

:DeleteNssmExe
call :DeleteFileOrSchedule "%ProgramFiles%\NSSM\nssm.exe"

:TryRemoveNssmDir
rd "%ProgramFiles%\NSSM" >nul 2>&1
if exist "%ProgramFiles%\NSSM" echo   [提示] %ProgramFiles%\NSSM 仍含其他文件或待重启删除文件，已安全保留目录。
goto :EOF

:DeleteFileOrSchedule
set "TARGET_FILE=%~1"
if not exist "%TARGET_FILE%" goto :EOF
del /f /q "%TARGET_FILE%" >nul 2>&1
if not exist "%TARGET_FILE%" goto :EOF
echo   [提示] %~nx1 当前正被占用，正在登记重启前自动删除 ...
powershell -NoProfile -Command ^
  "Add-Type -Namespace Win32 -Name Native -MemberDefinition '[DllImport(\"kernel32.dll\", SetLastError=true, CharSet=CharSet.Unicode)] public static extern bool MoveFileEx(string lpExistingFileName, IntPtr lpNewFileName, int dwFlags);';" ^
  "$ok = [Win32.Native]::MoveFileEx($env:TARGET_FILE, [IntPtr]::Zero, 4);" ^
  "if ($ok) { Write-Host '  [成功] 已登记重启前自动删除。' } else { $e = [System.Runtime.InteropServices.Marshal]::GetLastWin32Error(); Write-Host ('  [警告] 登记重启前删除失败 (Win32错误码: ' + $e + ')。') }"
goto :EOF
