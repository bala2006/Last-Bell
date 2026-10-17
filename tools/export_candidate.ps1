param(
    [string]$Godot = "$env:USERPROFILE/Desktop/Godot_v4.7.2-stable_win64.exe",
    [switch]$Android
)
$ErrorActionPreference = 'Stop'
$taskRoot = Split-Path $PSScriptRoot -Parent
# Editor processes lock Godot's ~library copy. Export from a separate snapshot.
$snapshot = Join-Path $taskRoot ('build/export-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Force $snapshot | Out-Null
foreach ($folder in @('assets', 'src', 'addons', 'tools')) {
    Copy-Item -LiteralPath (Join-Path $taskRoot $folder) -Destination $snapshot -Recurse
}
foreach ($file in @('project.godot', 'main.tscn', 'export_presets.cfg', 'icon.svg')) {
    Copy-Item -LiteralPath (Join-Path $taskRoot $file) -Destination $snapshot
}
New-Item -ItemType Directory -Force (Join-Path $snapshot 'native/bin'), (Join-Path $snapshot '.godot') | Out-Null
Copy-Item -LiteralPath (Join-Path $taskRoot 'native/lastbell.gdextension') -Destination (Join-Path $snapshot 'native')
foreach ($library in @('lastbell_native.windows.x86_64.dll', 'liblastbell_native.android.arm64.so')) {
    Copy-Item -LiteralPath (Join-Path $taskRoot ('native/bin/' + $library)) -Destination (Join-Path $snapshot 'native/bin')
}
foreach ($cache in @('imported', 'global_script_class_cache.cfg', 'uid_cache.bin', 'extension_list.cfg', 'export_credentials.cfg')) {
    $source = Join-Path $taskRoot ('.godot/' + $cache)
    if (Test-Path -LiteralPath $source) { Copy-Item -LiteralPath $source -Destination (Join-Path $snapshot '.godot') -Recurse }
}
$output = Join-Path $taskRoot '.audit/production'
New-Item -ItemType Directory -Force $output | Out-Null
$targets = @(@{ name = 'Windows Desktop'; command = '--export-release'; path = 'build/windows/LastBell.exe'; log = 'windows-candidate' })
if ($Android) { $targets += @{ name = 'Android'; command = '--export-debug'; path = 'build/android/LastBell-Debug.apk'; log = 'android-candidate' } }
foreach ($target in $targets) {
    $artifact = Join-Path $taskRoot $target.path
    New-Item -ItemType Directory -Force (Split-Path $artifact -Parent) | Out-Null
    $stdout = Join-Path $output ($target.log + '.log')
    $stderr = Join-Path $output ($target.log + '.err')
    $arguments = @('--headless', '--path', ('"' + $snapshot + '"'), $target.command, ('"' + $target.name + '"'), ('"' + $artifact + '"'))
    $process = Start-Process $Godot -ArgumentList $arguments -WindowStyle Hidden -PassThru -RedirectStandardOutput $stdout -RedirectStandardError $stderr
    $null = $process.Handle  # cache handle so ExitCode is populated on Windows PowerShell 5.1
    if (-not $process.WaitForExit(180000)) { $process.Kill(); $process.WaitForExit(); throw "$($target.name) export timed out." }
    $log = (Get-Content $stdout -Raw) + "`n" + (Get-Content $stderr -Raw)
    if ($process.ExitCode -ne 0 -or $log -match '(?m)^(ERROR:|SCRIPT ERROR:|SHADER ERROR:)') { throw "$($target.name) export failed. See $stdout and $stderr." }
    Write-Output "$($target.name) export passed: $artifact"
}
Write-Output "Export snapshot: $snapshot"
