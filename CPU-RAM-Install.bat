@echo off
setlocal DisableDelayedExpansion
set "MON_PS=%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe"
set "MON_SRC=%~dp0CPU-RAM-Tray-V5.ps1"
set "MON_LOG=%TEMP%\Goltash-CPU-RAM-Install.log"
if not exist "%MON_PS%" goto missing
if not exist "%MON_SRC%" goto missing
 echo CPU / RAM Monitor - per-user installation
 echo Review the companion PS1 and continue only if authorized by your organization.
 echo This will launch the monitor and add it to your Windows Startup folder.
choice /C YN /N /M "Allow installation and trust this reviewed script? [Y/N]: "
if errorlevel 2 exit /b 0
if not errorlevel 1 exit /b 1
 echo Installing and checking monitor startup...
"%MON_PS%" -NoLogo -NoProfile -NonInteractive -Command "$ErrorActionPreference='Stop'; $dir=Join-Path $env:LOCALAPPDATA 'GoltashResourceTray'; $startup=[Environment]::GetFolderPath('Startup'); if(-not $startup -or -not (Test-Path -LiteralPath $startup -PathType Container)){throw 'Startup folder not found'}; $link=Join-Path $startup 'CPU-RAM-Monitor.lnk'; $gp=@(Get-ExecutionPolicy -List | Where-Object {$_.Scope -in 'MachinePolicy','UserPolicy' -and $_.ExecutionPolicy -ne 'Undefined'} | Select-Object -First 1); if($gp.Count -and $gp[0].ExecutionPolicy -in 'Restricted','AllSigned'){throw ('Organization policy: '+$gp[0].ExecutionPolicy+'. Contact IT for approval or signing.')}; if((Get-ExecutionPolicy) -eq 'AllSigned'){throw 'AllSigned policy requires an approved signed script.'}; if(-not (Test-Path -LiteralPath $env:MON_SRC -PathType Leaf)){throw 'Monitor script not found'}; $names=@('CPU-RAM-ClockPanel.ps1','CPU-RAM-Tray.ps1','CPU-RAM-Tray-V3.ps1','CPU-RAM-Tray-V4.ps1','CPU-RAM-Tray-V5.ps1'); $session=(Get-Process -Id $PID).SessionId; $sid=[Security.Principal.WindowsIdentity]::GetCurrent().User.Value; foreach($p in @(Get-CimInstance Win32_Process -Filter 'Name=''powershell.exe''')){if($p.ProcessId -eq $PID -or $p.SessionId -ne $session -or -not $p.CommandLine){continue}; $m=[regex]::Match($p.CommandLine,'(?i)(?:^|\s)-File\s+(?:\x22([^\x22]+)\x22|(\S+))'); if(-not $m.Success){continue}; $path=$m.Groups[1].Value; if(-not $path){$path=$m.Groups[2].Value}; if([IO.Path]::GetFileName($path) -notin $names){continue}; $owner=Invoke-CimMethod -InputObject $p -MethodName GetOwnerSid; if($owner.ReturnValue -eq 0 -and $owner.Sid -eq $sid){Stop-Process -Id $p.ProcessId -ErrorAction Stop; Wait-Process -Id $p.ProcessId -Timeout 5 -ErrorAction SilentlyContinue}}; New-Item -ItemType Directory -Path $dir -Force | Out-Null; $file=Join-Path $dir 'CPU-RAM-Tray-V5.ps1'; if($env:MON_SRC -ne $file){Copy-Item -LiteralPath $env:MON_SRC -Destination $file -Force}; Unblock-File -LiteralPath $file; $ready=Join-Path $dir 'ready.pid'; if(Test-Path -LiteralPath $ready){Remove-Item -LiteralPath $ready -Force}; $stdout=Join-Path $dir 'monitor-output.log'; $stderr=Join-Path $dir 'monitor-error.log'; $q=[char]34; $arg='-NoLogo -NoProfile -STA -WindowStyle Hidden -ExecutionPolicy RemoteSigned -File '+$q+$file+$q+' -ReadyFile '+$q+$ready+$q; $proc=$null; try{$proc=Start-Process -FilePath $env:MON_PS -ArgumentList $arg -WorkingDirectory $dir -WindowStyle Hidden -RedirectStandardOutput $stdout -RedirectStandardError $stderr -PassThru; $ok=$false; for($n=0;$n -lt 100;$n++){if($proc.HasExited){break}; if(Test-Path -LiteralPath $ready){if((Get-Content -LiteralPath $ready -Raw -ErrorAction SilentlyContinue) -eq [string]$proc.Id){$ok=$true;break}}; Start-Sleep -Milliseconds 200}; if(-not $ok -or $proc.HasExited){if(Test-Path -LiteralPath $stderr){Get-Content -LiteralPath $stderr}; throw ('Monitor did not initialize. See '+$stderr)}; $w=New-Object -ComObject WScript.Shell; $s=$w.CreateShortcut($link); $s.TargetPath=$env:MON_PS; $s.Arguments=$arg; $s.WorkingDirectory=$dir; $s.WindowStyle=7; $s.Description='CPU and RAM monitor'; $s.Save(); $check=$w.CreateShortcut($link); if(-not (Test-Path -LiteralPath $link) -or $check.TargetPath -ne $env:MON_PS -or $check.Arguments -ne $arg){throw 'Startup shortcut verification failed'}; Write-Host ('Monitor initialized: PID '+$proc.Id); Write-Host ('Startup verified: '+$link)}catch{if($proc -and -not $proc.HasExited){Stop-Process -Id $proc.Id -ErrorAction SilentlyContinue}; throw}; " > "%MON_LOG%" 2>&1
if errorlevel 1 goto failed
type "%MON_LOG%"
exit /b 0
:missing
echo ERROR: Extract the ZIP and keep the PS1 beside this BAT file.
pause
exit /b 1
:failed
type "%MON_LOG%"
echo ERROR: Installation failed. No organization policy was changed.
echo Log: %MON_LOG%
pause
exit /b 1
