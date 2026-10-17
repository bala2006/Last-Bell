$ErrorActionPreference = 'Stop'
. (Join-Path (Split-Path $PSScriptRoot -Parent) 'tools/verification_verdicts.ps1')
$checks = @(
    @{ label = 'Exact suite result passes'; passed = (Test-VerificationVerdict -Suite run_headless -Log "VERIFICATION_FAILURES=0`r`n") }
    @{ label = 'Unrelated suite result fails'; passed = -not (Test-VerificationVerdict -Suite run_headless -Log 'CONTROLS_FAILURES=0') }
    @{ label = 'A nonzero failure count cannot match zero'; passed = -not (Test-VerificationVerdict -Suite run_headless -Log 'VERIFICATION_FAILURES=01') }
    @{ label = 'A later failure overrides a passing marker'; passed = -not (Test-VerificationVerdict -Suite run_headless -Log "VERIFICATION_FAILURES=0`nVERIFICATION_FAILURES=2") }
    @{ label = 'UI result uses its own complete marker'; passed = (Test-VerificationVerdict -Suite ui_visual_phone -Log 'UI_VISUAL_FAILURES=0') }
    @{ label = 'Arena surfaces require their own result'; passed = (Test-VerificationVerdict -Suite arena_surface_checks -Log 'SURFACE_FAILURES=0') -and -not (Test-VerificationVerdict -Suite arena_surface_checks -Log 'GRAPHICS_FAILURES=0') }
    @{ label = 'Network timeout requires its own result'; passed = (Test-VerificationVerdict -Suite network_timeout -Log 'NETWORK_TIMEOUT_FAILURES=0') -and -not (Test-VerificationVerdict -Suite network_timeout -Log 'VERIFICATION_FAILURES=0') }
    @{ label = 'A missing asset fails verification'; passed = (Test-VerificationRuntimeFault -Log "ERROR: Cannot open resource res://assets/missing.res`nVERIFICATION_FAILURES=0") }
    @{ label = 'An image failure fails verification'; passed = (Test-VerificationRuntimeFault -Log 'ERROR: Invalid image: null') }
    @{ label = 'A native binding error fails verification'; passed = (Test-VerificationRuntimeFault -Log 'ERROR: Unknown native constant: NOT_VALID') }
    @{ label = 'The existing exit-only resource warning remains explicit'; passed = -not (Test-VerificationRuntimeFault -Log 'ERROR: 6 resources still in use at exit (run with --verbose for details).') }
    @{ label = 'The existing exit-only font warning remains explicit'; passed = -not (Test-VerificationRuntimeFault -Log "ERROR: 5 RID allocations of type 'PN18TextServerAdvanced12FontAdvancedE' were leaked at exit.") }
    @{ label = 'An unrelated renderer allocation error still fails'; passed = (Test-VerificationRuntimeFault -Log "ERROR: 1 RID allocations of type 'UnexpectedRendererResource' were leaked at exit.") }
)
foreach ($check in $checks) {
    if (-not $check.passed) { throw $check.label }
}
Write-Output "VERDICT_CHECKS=$($checks.Count) VERDICT_FAILURES=0"
