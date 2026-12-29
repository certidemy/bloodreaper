# Removes BloodReaper from Windows, for "Installed apps" in the settings. What it kept for the user stays: %LOCALAPPDATA%\BloodReaper.
$ours = { Get-Process | Where-Object Path -like "$PSScriptRoot\*" }
# A window that is open closes as if the user had done that.
& $ours | ForEach-Object { $null = $_.CloseMainWindow() }
foreach ($i in 1..50) { if (-not (& $ours)) { break }; Start-Sleep -Milliseconds 100 }
& $ours | Stop-Process -Force
Start-Sleep -Milliseconds 300
Remove-Item "$([Environment]::GetFolderPath('Programs'))\BloodReaper.lnk"
'Classes\BloodReaperPage', 'Classes\AppUserModelId\BloodReaper', 'Clients\StartMenuInternet\BloodReaper', 'Microsoft\Windows\CurrentVersion\Uninstall\BloodReaper' | ForEach-Object { Remove-Item "HKCU:\Software\$_" -Recurse -ErrorAction SilentlyContinue }
Remove-ItemProperty HKCU:\Software\RegisteredApplications BloodReaper
$path = (Get-Item HKCU:\Environment).GetValue('Path', '', 'DoNotExpandEnvironmentNames') -split ';' -ne $PSScriptRoot -join ';'
Set-ItemProperty HKCU:\Environment Path $path -Type ExpandString
[Environment]::SetEnvironmentVariable('HEMO_NEWS', [NullString]::Value, 'User')
Remove-Item $PSScriptRoot -Recurse -Force
"BloodReaper is gone. Bookmarks, passwords and the like are still in $env:LOCALAPPDATA\BloodReaper."
Start-Sleep 3
