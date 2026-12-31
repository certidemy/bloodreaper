# Puts the newest release of BloodReaper into %LOCALAPPDATA%\Programs\BloodReaper, and into the start menu. The same line again updates it.
#
#     irm https://raw.githubusercontent.com/certidemy/bloodreaper/main/install.ps1 | iex

# In a block, so that nothing of it stays in the PowerShell that runs it.
& {
    $ErrorActionPreference = 'Stop'
    # Windows PowerShell takes minutes for a download that says how far it is.
    $ProgressPreference = 'SilentlyContinue'
    $to = "$env:LOCALAPPDATA\Programs\BloodReaper"
    $new = "$to\new"
    # What Windows itself runs on, also for a PowerShell that it translates.
    $cpu = if ((Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Environment').PROCESSOR_ARCHITECTURE -eq 'ARM64') { 'aarch64' } else { 'x86_64' }
    $file = "hemoglobin-windows-$cpu.zip"
    if (Test-Path $new) { Remove-Item $new -Recurse -Force }
    New-Item $new -ItemType Directory -Force | Out-Null
    try {
        Invoke-WebRequest "https://github.com/certidemy/bloodreaper/releases/latest/download/$file" -OutFile "$new\file.zip" -UseBasicParsing
        Invoke-WebRequest https://github.com/certidemy/bloodreaper/releases/latest/download/SHA256SUMS -OutFile "$new\SHA256SUMS" -UseBasicParsing
        $line = Get-Content "$new\SHA256SUMS" | Where-Object { $_.Trim() -ne '' -and ($_ -split '\s+')[1] -eq $file } | Select-Object -First 1
        $want = if ($line) { ($line -split '\s+')[0] } else { '' }
        if ($want.Length -ne 64) { throw 'The list of sums has no sum for this file.' }
        if ((Get-FileHash "$new\file.zip" -Algorithm SHA256).Hash -ne $want) { throw 'The file is not the one that its sum says.' }
        & "$env:SystemRoot\System32\tar.exe" -xf "$new\file.zip" -C $new
        Remove-Item "$new\file.zip", "$new\SHA256SUMS"
        # The same for the start menu and for links, where nobody wants a terminal. One byte tells Windows which of the two a program is.
        $program = [IO.File]::ReadAllBytes("$new\hemo.exe")
        $program[[BitConverter]::ToInt32($program, 60) + 92] = 2
        [IO.File]::WriteAllBytes("$new\BloodReaper.exe", $program)
        # A page needs more of the system than the program itself. And Windows takes these for two programs, and can refuse one of them alone.
        $refused = $null
        $said = try { & "$new\hemo.exe" --once open 'data:text/html,hello'; Start-Process "$new\BloodReaper.exe" '--version' -Wait } catch { $refused = $_.Exception.GetBaseException() }
        # 193 and 216 say that it is for other computers.
        if ($refused -and $refused.NativeErrorCode -notin 193, 216) { throw "Windows does not let BloodReaper start: $($refused.Message.Trim().TrimEnd('.')). Nothing is wrong with the file. Smart App Control, which is on in some new computers, refuses every program without a bought signature, and this one has none yet. It is in Windows Security, App & browser control." }
        if (-not ($said | Select-String hello -Quiet)) { throw 'BloodReaper does not run here. It needs Windows 10 or 11, and a processor of Intel or AMD with AVX2, or one of ARM.' }
        # Nothing can take the place of a program that runs, but it can get another name, and goes on by that until it ends. The next time it goes.
        Get-Item "$to\*.exe" | ForEach-Object { Move-Item $_ "$to\$(New-Guid).old" }
        Move-Item "$new\*" $to -Force
        Remove-Item "$to\*.old" -Force -ErrorAction SilentlyContinue
    } finally { Remove-Item $new -Recurse -Force -ErrorAction SilentlyContinue }
    "$(& "$to\hemo.exe" --version) is in $to, and BloodReaper in the start menu."
    $app = "$to\BloodReaper.exe"
    # Our reaper icon ships in the zip; fall back to the program only if it is missing.
    $icon = if (Test-Path "$to\app.ico") { "$to\app.ico" } else { $app }
    $link = (New-Object -ComObject WScript.Shell).CreateShortcut("$([Environment]::GetFolderPath('Programs'))\BloodReaper.lnk")
    $link.TargetPath = $app
    $link.IconLocation = "$icon,0"
    $link.Save()
    # Windows asks people itself which browser opens links, and lists those that say here what they open. The last entry is for "Installed apps".
    $browser = 'Software\Clients\StartMenuInternet\BloodReaper'
    $files = @{}
    '.htm', '.html', '.xhtml', '.pdf', '.svg', '.webp', '.avif' | ForEach-Object { $files[$_] = 'BloodReaperPage' }
    $entries = @{
        'Software\Classes\BloodReaperPage' = @{ '' = 'Web page' }
        'Software\Classes\BloodReaperPage\DefaultIcon' = @{ '' = "$icon,0" }
        'Software\Classes\BloodReaperPage\shell\open\command' = @{ '' = "`"$app`" --link `"%1`"" }
        "$browser" = @{ '' = 'BloodReaper' }
        "$browser\DefaultIcon" = @{ '' = "$icon,0" }
        "$browser\shell\open\command" = @{ '' = "`"$app`"" }
        "$browser\Capabilities" = @{ ApplicationName = 'BloodReaper'; ApplicationDescription = 'A web browser in Blood, built on the Hemoglobin engine'; ApplicationIcon = "$icon,0" }
        "$browser\Capabilities\URLAssociations" = @{ http = 'BloodReaperPage'; https = 'BloodReaperPage' }
        "$browser\Capabilities\FileAssociations" = $files
        'Software\RegisteredApplications' = @{ BloodReaper = "$browser\Capabilities" }
        'Software\Microsoft\Windows\CurrentVersion\Uninstall\BloodReaper' = @{
            DisplayName = 'BloodReaper'; DisplayIcon = $icon; InstallLocation = $to; URLInfoAbout = 'https://github.com/certidemy/bloodreaper'; NoModify = 1; NoRepair = 1
            EstimatedSize = [int]((Get-ChildItem "$to\*" -Exclude *.old | Measure-Object Length -Sum).Sum / 1KB)
            UninstallString = "powershell -NoProfile -ExecutionPolicy Bypass -File `"$to\remove.ps1`""
        }
    }
    foreach ($place in $entries.Keys) {
        $key = [Microsoft.Win32.Registry]::CurrentUser.CreateSubKey($place)
        foreach ($name in $entries[$place].Keys) { $key.SetValue($name, $entries[$place][$name]) }
        $key.Close()
    }
    # As it is written there: .NET would put the folders of today in the place of names such as %USERPROFILE%.
    $path = (Get-Item HKCU:\Environment).GetValue('Path', '', 'DoNotExpandEnvironmentNames')
    if (($path -split ';') -notcontains $to) {
        Set-ItemProperty HKCU:\Environment Path (@($path.TrimEnd(';'), $to) -ne '' -join ';') -Type ExpandString
        # Nothing goes with this one, but it tells everybody that there is something new.
        [Environment]::SetEnvironmentVariable('HEMO_NEWS', [NullString]::Value, 'User')
        $env:Path += ";$to"
        'That folder is in your PATH now. Terminals that are open already may have to start again.'
    }
    'To open links with it: Settings, Apps, Default apps, BloodReaper. Run "hemo help" for what agents and scripts can do.'
}
