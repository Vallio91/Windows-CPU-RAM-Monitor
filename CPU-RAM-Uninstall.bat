@echo off
setlocal DisableDelayedExpansion
set "MON_PS=%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe"
set "MON_LOG=%TEMP%\Goltash-CPU-RAM-Uninstall.log"
"%MON_PS%" -NoLogo -NoProfile -NonInteractive -Command "$ErrorActionPreference='Stop'; $dir=Join-Path $env:LOCALAPPDATA 'GoltashResourceTray'; $startup=[Environment]::GetFolderPath('Startup'); if(-not $startup -or -not (Test-Path -LiteralPath $startup -PathType Container)){throw 'Startup folder not found'}; $link=Join-Path $startup 'CPU-RAM-Monitor.lnk'; if(Test-Path -LiteralPath $link){Remove-Item -LiteralPath $link -Force}; $names=@('CPU-RAM-ClockPanel.ps1','CPU-RAM-Tray.ps1','CPU-RAM-Tray-V3.ps1','CPU-RAM-Tray-V4.ps1','CPU-RAM-Tray-V5.ps1'); $session=(Get-Process -Id $PID).SessionId; $sid=[Security.Principal.WindowsIdentity]::GetCurrent().User.Value; foreach($p in @(Get-CimInstance Win32_Process -Filter 'Name=''powershell.exe''')){if($p.ProcessId -eq $PID -or $p.SessionId -ne $session -or -not $p.CommandLine){continue}; $m=[regex]::Match($p.CommandLine,'(?i)(?:^|\s)-File\s+(?:\x22([^\x22]+)\x22|(\S+))'); if(-not $m.Success){continue}; $path=$m.Groups[1].Value; if(-not $path){$path=$m.Groups[2].Value}; if([IO.Path]::GetFileName($path) -notin $names){continue}; $owner=Invoke-CimMethod -InputObject $p -MethodName GetOwnerSid; if($owner.ReturnValue -eq 0 -and $owner.Sid -eq $sid){Stop-Process -Id $p.ProcessId -ErrorAction Stop; Wait-Process -Id $p.ProcessId -Timeout 5 -ErrorAction SilentlyContinue}}; if(Test-Path -LiteralPath $dir){Remove-Item -LiteralPath $dir -Recurse -Force}; if((Test-Path -LiteralPath $link) -or (Test-Path -LiteralPath $dir)){throw 'Removal verification failed'}; Write-Host 'Monitor stopped. Startup shortcut and installed files removed.'; " > "%MON_LOG%" 2>&1
if errorlevel 1 goto failed
del /q "%TEMP%\Goltash-CPU-RAM-Install.log" "%TEMP%\CPU-RAM-Install.log" "%TEMP%\CPU-RAM-Uninstall.log" >nul 2>&1
type "%MON_LOG%"
del /q "%MON_LOG%" >nul 2>&1
exit /b 0
:failed
type "%MON_LOG%"
echo ERROR: Removal failed. See log above.
pause
exit /b 1
