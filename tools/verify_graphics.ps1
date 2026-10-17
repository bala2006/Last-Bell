param(
    [Parameter(Mandatory = $true)][string]$Godot,
    [string[]]$Suites = @('asset_library_check', 'asset_geometry', 'graphics_integration', 'imported_characters', 'avatar_animation_parity', 'arena_lifecycle', 'fx_pool', 'run_headless', 'native_controls', 'cosmetics_parity', 'network_host_run', 'native_export')
)
$ErrorActionPreference = 'Stop'
$taskRoot = Split-Path $PSScriptRoot -Parent
$output = Join-Path $taskRoot '.audit/graphics/tests'
New-Item -ItemType Directory -Force $output | Out-Null
$rows = @()
foreach ($suite in $Suites) {
    $stdout = Join-Path $output "$suite.log"
    $stderr = Join-Path $output "$suite.err"
    $arguments = @('--headless', '--audio-driver', 'Dummy', '--path', ('"' + $taskRoot + '"'), '--log-file', ('"' + (Join-Path $output "$suite-engine.log") + '"'), '--script', "res://tests/$suite.gd")
    $process = Start-Process $Godot -ArgumentList $arguments -WindowStyle Hidden -PassThru -RedirectStandardOutput $stdout -RedirectStandardError $stderr
    $finished = $process.WaitForExit(120000)
    if (-not $finished) { $process.Kill() }
    $combined = (Get-Content $stdout -Raw) + "`n" + (Get-Content $stderr -Raw)
    $fault = $combined -match 'SCRIPT ERROR:|SHADER ERROR:|ERROR: (Native call failed|Unknown native constant|Invalid native|Failed to load|Cannot open|Shader compilation failed)'
    $verdict = $combined -match '(ASSET|GEOMETRY|GRAPHICS|CHARACTER|VERIFICATION|CONTROLS|COSMETICS)_FAILURES=0|NATIVE_PACKED_SCENE_STATE=true|NETWORK.*Disconnected human slot returns to bot control: PASS'
    $passed = $finished -and $process.ExitCode -eq 0 -and -not $fault -and $verdict -and $combined -notmatch ': FAIL'
    $rows += [pscustomobject]@{ suite = $suite; passed = $passed; exit = $process.ExitCode; runtime_fault = $fault; verdict = $verdict }
    Write-Output "$suite passed=$passed"
}
ConvertTo-Json -InputObject $rows | Set-Content (Join-Path $output 'results.json')
if ($rows.passed -contains $false) { throw 'Graphics verification failed. See .audit/graphics/tests/results.json and suite logs.' }
