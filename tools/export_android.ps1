param(
    [ValidateSet('Debug', 'Release', 'BenchmarkRelease')][string]$Mode = 'Debug',
    [string]$ProjectRoot = (Split-Path $PSScriptRoot -Parent),
    [string]$Godot = "$env:USERPROFILE/Desktop/Godot_v4.7.2-stable_win64.exe",
    [string]$OutputPath = '',
    [switch]$CompatibleSigning
)
$ErrorActionPreference = 'Stop'
$ProjectRoot = [IO.Path]::GetFullPath($ProjectRoot)
if ($OutputPath -eq '') { $OutputPath = Join-Path $ProjectRoot "build/android/LastBell-$Mode.apk" }
$OutputPath = [IO.Path]::GetFullPath($OutputPath)
$presetPath = Join-Path $ProjectRoot 'export_presets.cfg'
$credentialPath = Join-Path $ProjectRoot '.godot/export_credentials.cfg'
$presets = [IO.File]::ReadAllText($presetPath)
$hadCredentials = Test-Path -LiteralPath $credentialPath
$credentials = if ($hadCredentials) { [IO.File]::ReadAllText($credentialPath) } else { "" }
$logPath = Join-Path $ProjectRoot ".godot/android-export-$Mode.log"
try {
    if ($Mode -eq 'BenchmarkRelease') {
        [IO.File]::WriteAllText($presetPath, $presets.Replace('custom_features="mobile"', 'custom_features="mobile,benchmark"'))
    }
    if ($CompatibleSigning) {
        $debugKey = ($env:USERPROFILE + '/.android/debug.keystore').Replace('\', '/')
        $lines = $credentials -split '\r?\n'
        $newLines = foreach ($line in $lines) {
            if ($line.StartsWith('keystore/release=')) { 'keystore/release="' + $debugKey + '"' }
            elseif ($line.StartsWith('keystore/release_user=')) { 'keystore/release_user="androiddebugkey"' }
            elseif ($line.StartsWith('keystore/release_password=')) { 'keystore/release_password="android"' }
            else { $line }
        }
        [IO.File]::WriteAllText($credentialPath, $newLines -join "`n")
    }
    $command = if ($Mode -eq 'Debug') { '--export-debug' } else { '--export-release' }
    $process = Start-Process -FilePath $Godot -ArgumentList @('--headless', '--path', ('"' + $ProjectRoot + '"'), $command, 'Android', ('"' + $OutputPath + '"'), '--log-file', ('"' + $logPath + '"')) -WindowStyle Hidden -Wait -PassThru
    if ($process.ExitCode -ne 0 -or (Select-String -LiteralPath $logPath -Pattern '^ERROR:|^SCRIPT ERROR:' -Quiet)) {
        throw "Android export failed. See $logPath"
    }
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $archive = [IO.Compression.ZipFile]::OpenRead($OutputPath)
    try {
        if ($null -eq $archive.GetEntry('assets/project.binary')) { throw 'APK lacks exported project data.' }
        if (Test-Path -LiteralPath (Join-Path $ProjectRoot 'native/lastbell.gdextension')) {
            if ($null -eq $archive.GetEntry('lib/arm64-v8a/liblastbell_native.android.arm64.so')) { throw 'APK lacks the arm64 native core.' }
        }
    } finally { $archive.Dispose() }
    Write-Output $OutputPath
} finally {
    [IO.File]::WriteAllText($presetPath, $presets)
    if ($hadCredentials) { [IO.File]::WriteAllText($credentialPath, $credentials) }
}
