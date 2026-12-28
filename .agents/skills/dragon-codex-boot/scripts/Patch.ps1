[CmdletBinding()]
param(
    [ValidateSet('Install','Restore')][string]$Action = 'Install',
    [string]$AppDirectory,
    [string]$StartupDirectory = [Environment]::GetFolderPath('Startup')
)

$ErrorActionPreference = 'Stop'
$patchExe = Join-Path $PSScriptRoot 'DragonCodexBoot.exe'
$patchHash = 'CB3C893B53AB673D7C7E5D3C9FA400E4572E2A9F342C29E3B87D630813E8CD95'
if (!$AppDirectory) {
    $candidates = @((Split-Path -Parent $PSScriptRoot), (Join-Path $env:LOCALAPPDATA 'Programs/DragonCodexBoot'))
    $AppDirectory = $candidates | Where-Object { Test-Path -LiteralPath (Join-Path $_ 'launcher.json') -PathType Leaf } | Select-Object -First 1
    if ($AppDirectory) {
        $override = Read-Host "Install folder [$AppDirectory]. Press Enter to use it, or paste another folder"
        if ($override) { $AppDirectory = $override }
    } else {
        $AppDirectory = Read-Host 'Paste the folder containing the original DragonCodexBoot.exe and launcher.json'
    }
}
if ([string]::IsNullOrWhiteSpace($AppDirectory)) { throw 'No Dragon Codex Boot folder supplied.' }
$app = (Resolve-Path -LiteralPath $AppDirectory.Trim('"')).Path
$exe = Join-Path $app 'DragonCodexBoot.exe'
$configPath = Join-Path $app 'launcher.json'
$versionPath = Join-Path $app 'VERSION'
$state = Join-Path $app '.dragon-cold-start-patch'
$marker = Join-Path $state 'installed.json'
$startup = (Resolve-Path -LiteralPath $StartupDirectory).Path
$shortcut = Join-Path $startup 'Dragon Codex Boot Watcher.lnk'
$shell = New-Object -ComObject WScript.Shell

function Get-LauncherProcesses {
    Get-CimInstance Win32_Process -Filter "Name='DragonCodexBoot.exe'" |
        Where-Object { $_.SessionId -eq (Get-Process -Id $PID).SessionId }
}

function Stop-LocalWatcher {
    $watchers = @(Get-LauncherProcesses | Where-Object { $_.CommandLine -match '\s--watch(?:\s|$)' })
    if ($watchers | Where-Object { $_.ExecutablePath -ne $exe }) {
        throw 'A Dragon Codex Boot watcher is running from another folder. Restore that installation first.'
    }
    foreach ($watcher in $watchers) {
        Start-Process -FilePath $exe -ArgumentList '--stop-watcher' -WindowStyle Hidden -Wait
        Wait-Process -Id $watcher.ProcessId -Timeout 5 -ErrorAction SilentlyContinue
        if (Get-Process -Id $watcher.ProcessId -ErrorAction SilentlyContinue) { throw 'Could not stop the current watcher.' }
    }
}

function Start-LocalWatcher {
    $running = Start-Process -FilePath $exe -ArgumentList '--watch' -WorkingDirectory $app -WindowStyle Hidden -PassThru
    if ($running.WaitForExit(900)) { throw 'The watcher did not stay running.' }
}

function Confirm-LauncherIdle {
    if (Get-LauncherProcesses | Where-Object { $_.ExecutablePath -eq $exe -and $_.CommandLine -notmatch '\s--watch(?:\s|$)' }) {
        throw 'Wait for the current startup animation to finish, then retry.'
    }
}

function Restore-Backups {
    Copy-Item -LiteralPath (Join-Path $state 'DragonCodexBoot.exe') -Destination $exe -Force
    Copy-Item -LiteralPath (Join-Path $state 'launcher.json') -Destination $configPath -Force
    $originalShortcut = Join-Path $state 'startup.lnk'
    if (Test-Path -LiteralPath $originalShortcut -PathType Leaf) {
        Copy-Item -LiteralPath $originalShortcut -Destination $shortcut -Force
    } elseif (Test-Path -LiteralPath $shortcut -PathType Leaf) {
        Remove-Item -LiteralPath $shortcut
    }
}

if (!(Test-Path -LiteralPath $exe -PathType Leaf) -or !(Test-Path -LiteralPath $configPath -PathType Leaf) -or
    !(Test-Path -LiteralPath $versionPath -PathType Leaf) -or (Get-Content -LiteralPath $versionPath -Raw).Trim() -ne '0.2.0') {
    throw 'This patch requires an unpacked Windows Dragon Codex Boot 0.2.0 installation.'
}
if (Test-Path -LiteralPath $shortcut -PathType Leaf) {
    $existing = $shell.CreateShortcut($shortcut)
    if ($existing.TargetPath -ne $exe -or $existing.Arguments -ne '--watch') {
        throw 'The startup shortcut belongs to a different installation or was edited. It was left untouched.'
    }
}
Confirm-LauncherIdle

if ($Action -eq 'Restore') {
    if (!(Test-Path -LiteralPath $marker -PathType Leaf)) { throw 'No completed installation of this patch was found.' }
    $manifest = Get-Content -LiteralPath $marker -Raw | ConvertFrom-Json
    if ($manifest.StartupDirectory -ne $startup -or $manifest.ExecutableHash -ne (Get-FileHash -LiteralPath $exe).Hash) {
        throw 'The startup location or executable changed after patching. The backup in .dragon-cold-start-patch was preserved.'
    }
    Stop-LocalWatcher
    Confirm-LauncherIdle
    Copy-Item -LiteralPath $configPath -Destination (Join-Path $state 'launcher.before-restore.json') -Force
    Restore-Backups
    $archive = Join-Path $app ('.dragon-cold-start-restored-' + [guid]::NewGuid().ToString('N').Substring(0,8))
    Move-Item -LiteralPath $state -Destination $archive
    if ($manifest.WatcherWasRunning) { Start-LocalWatcher }
    Write-Output "Previous launcher and settings restored. Backup: $archive"
    return
}

if ((Get-FileHash -LiteralPath $patchExe).Hash -ne $patchHash) { throw 'Patch executable checksum mismatch.' }
if (Test-Path -LiteralPath $state) { throw 'Patch state already exists. Restore the last installation before updating again.' }
$cfg = Get-Content -LiteralPath $configPath -Raw | ConvertFrom-Json
$registered = Get-AppxPackage -Name OpenAI.Codex | Select-Object -First 1
if (!$registered -or $cfg.AppLaunch -ne "shell:AppsFolder\$($registered.PackageFamilyName)!App") {
    throw 'This patch expects the registered OpenAI Codex MSIX app configured as AppLaunch.'
}
$video = if ([IO.Path]::IsPathRooted($cfg.Video)) { $cfg.Video } else { Join-Path $app $cfg.Video }
if (!(Test-Path -LiteralPath $video -PathType Leaf)) { throw 'The video configured in launcher.json does not exist.' }
$wasRunning = [bool](Get-LauncherProcesses | Where-Object { $_.ExecutablePath -eq $exe -and $_.CommandLine -match '\s--watch(?:\s|$)' })
Stop-LocalWatcher
Confirm-LauncherIdle
New-Item -ItemType Directory -Path $state | Out-Null
Copy-Item -LiteralPath $exe,$configPath -Destination $state
if (Test-Path -LiteralPath $shortcut -PathType Leaf) {
    Copy-Item -LiteralPath $shortcut -Destination (Join-Path $state 'startup.lnk')
}
try {
    foreach ($setting in @{
        AutoReplaceEntrypoints = $false
        ScanAllLocalDrives = $false
        MaximizePlayer = $true
        MaximizeCodex = $true
        MatchClientToPlayer = $false
        WaitForCodexRoutes = $true
        MaxWaitSeconds = 60
        ColdStartOnly = $true
    }.GetEnumerator()) {
        $cfg | Add-Member -NotePropertyName $setting.Key -NotePropertyValue $setting.Value -Force
    }
    $utf8 = New-Object System.Text.UTF8Encoding($false)
    [IO.File]::WriteAllText($configPath, ($cfg | ConvertTo-Json -Depth 25), $utf8)
    Copy-Item -LiteralPath $patchExe -Destination $exe -Force
    $test = Start-Process -FilePath $exe -ArgumentList '--self-test' -WorkingDirectory $app -WindowStyle Hidden -Wait -PassThru
    if ($test.ExitCode -ne 0) { throw 'The upgraded launcher failed its configuration self-test.' }
    $link = $shell.CreateShortcut($shortcut)
    $link.TargetPath = $exe
    $link.Arguments = '--watch'
    $link.WorkingDirectory = $app
    $link.Description = 'Play Dragon Codex Boot when the Codex desktop process is newly started.'
    $link.Save()
    Start-LocalWatcher
    @{ StartupDirectory = $startup; ExecutableHash = $patchHash; WatcherWasRunning = $wasRunning } |
        ConvertTo-Json | Set-Content -LiteralPath $marker -Encoding UTF8
} catch {
    Stop-LocalWatcher
    Restore-Backups
    if ($wasRunning) { Start-LocalWatcher }
    $failed = Join-Path $app ('.dragon-cold-start-failed-' + [guid]::NewGuid().ToString('N').Substring(0,8))
    Move-Item -LiteralPath $state -Destination $failed
    throw
}
Write-Output 'Installed. Open Codex using its usual shortcut.'
