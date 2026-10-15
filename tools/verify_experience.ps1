param(
    [Parameter(Mandatory = $true)][string]$Godot,
    [switch]$SkipNetwork,
    [switch]$Visual
)
$ErrorActionPreference = 'Stop'
$taskRoot = Split-Path $PSScriptRoot -Parent
$outputDir = Join-Path $taskRoot '.audit/experience-package'
New-Item -ItemType Directory -Force -Path $outputDir | Out-Null
$suites = @('run_headless', 'native_controls')
if (-not $SkipNetwork) { $suites += 'network_host_run' }
if ($Visual) { $suites += 'experience_visual' }
foreach ($suite in $suites) {
    $stdout = Join-Path $outputDir "$suite.stdout.log"
    $stderr = Join-Path $outputDir "$suite.stderr.log"
    $runArgs = @('--audio-driver', 'Dummy', '--path', "`"$taskRoot`"", '--script', "res://tests/$suite.gd")
    if ($suite -eq 'experience_visual') { $runArgs += @('--position', '-32000,-32000', '--resolution', '1280x720') } else { $runArgs += '--headless' }
    $process = Start-Process -FilePath $Godot -ArgumentList $runArgs -WorkingDirectory $taskRoot -PassThru -WindowStyle Hidden -RedirectStandardOutput $stdout -RedirectStandardError $stderr
    if (-not $process.WaitForExit(120000)) {
        $process.Kill()
        throw "$suite timed out. See $outputDir."
    }
    $log = Get-Content -LiteralPath $stdout -Raw
    if ($process.ExitCode -ne 0 -or $log -match ': FAIL' -or $log -notmatch '(VERIFICATION_FAILURES=0|CONTROLS_FAILURES=0|VISUAL_FAILURES=0|NETWORK.*Disconnected human slot returns to bot control: PASS)') {
        Get-Content -LiteralPath $stdout -Tail 20
        Get-Content -LiteralPath $stderr -Tail 20
        throw "$suite failed. See $outputDir."
    }
    Write-Output "$suite PASS"
}
