param(
    [Parameter(Mandatory = $true)][string]$Godot,
    [switch]$SkipNetwork,
    [switch]$Visual,
    [switch]$Ui
)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'verification_verdicts.ps1')
$taskRoot = Split-Path $PSScriptRoot -Parent
$outputDir = Join-Path $taskRoot '.audit/experience-package'
New-Item -ItemType Directory -Force -Path $outputDir | Out-Null
$suites = @('run_headless', 'native_controls')
if (-not $SkipNetwork) { $suites += 'network_host_run' }
if ($Visual) { $suites += 'experience_visual' }
if ($Ui) { $suites += @('ui_visual', 'ui_visual_phone') }
foreach ($suite in $suites) {
    $stdout = Join-Path $outputDir "$suite.stdout.log"
    $stderr = Join-Path $outputDir "$suite.stderr.log"
    $scriptSuite = if ($suite -eq 'ui_visual_phone') { 'ui_visual' } else { $suite }
    $runArgs = @('--audio-driver', 'Dummy', '--path', "`"$taskRoot`"", '--script', "res://tests/$scriptSuite.gd")
    if ($suite -in @('experience_visual', 'ui_visual', 'ui_visual_phone')) {
        $resolution = if ($suite -eq 'ui_visual_phone') { '1600x740' } else { '1280x720' }
        $runArgs += @('--position', '-32000,-32000', '--resolution', $resolution)
        if ($suite -eq 'ui_visual_phone') { $runArgs += @('--', '--phone') }
    } else { $runArgs += '--headless' }
    $process = Start-Process -FilePath $Godot -ArgumentList $runArgs -WorkingDirectory $taskRoot -PassThru -WindowStyle Hidden -RedirectStandardOutput $stdout -RedirectStandardError $stderr
    $null = $process.Handle  # cache handle so ExitCode is populated on Windows PowerShell 5.1
    if (-not $process.WaitForExit(120000)) {
        $process.Kill()
        throw "$suite timed out. See $outputDir."
    }
    $log = Get-Content -LiteralPath $stdout -Raw
    $errors = Get-Content -LiteralPath $stderr -Raw
    $runtimeFailure = Test-VerificationRuntimeFault -Log "$log`n$errors"
    $verdict = Test-VerificationVerdict -Suite $suite -Log $log
    if ($process.ExitCode -ne 0 -or $runtimeFailure -or -not $verdict) {
        Get-Content -LiteralPath $stdout -Tail 20
        Get-Content -LiteralPath $stderr -Tail 20
        throw "$suite failed. See $outputDir."
    }
    Write-Output "$suite PASS"
}
