param(
    [Parameter(Mandatory = $true)][string]$Godot,
    [string]$Python = 'python'
)
# Phase 2b asset-pipeline gate (PLAN section 11).
#
# `assets/external/` is ignored by git, so gate 2 is the one gate that needs
# local staging. On a fresh clone, run the fetcher first or gate 2 reports
# NOT STAGED for every family:
#
#     python tools/fetch_polyhaven.py --family nature
#     python tools/fetch_polyhaven.py --family street
#     python tools/fetch_polyhaven.py --family containers
#     python tools/build_asset_library.py --apply   # then re-run tools/bake_props.gd
#
# Gates 1, 3, 4 and 5 run against the committed tree alone.
$ErrorActionPreference = 'Stop'
$taskRoot = Split-Path $PSScriptRoot -Parent
$output = Join-Path $taskRoot '.audit/pipeline'
New-Item -ItemType Directory -Force $output | Out-Null
$quotedRoot = '"' + $taskRoot + '"'
$rows = @()

function Invoke-Capture {
    param([string]$Name, [string]$File, [string[]]$Arguments)
    $stdout = Join-Path $output "$Name.log"
    $stderr = Join-Path $output "$Name.err"
    $process = Start-Process $File -ArgumentList $Arguments -WindowStyle Hidden -PassThru -RedirectStandardOutput $stdout -RedirectStandardError $stderr
    $null = $process.Handle  # cache handle so ExitCode is populated on Windows PowerShell 5.1
    if (-not $process.WaitForExit(600000)) {
        $process.Kill()
        $process.WaitForExit()
    }
    return [pscustomobject]@{ exit = $process.ExitCode; text = ((Get-Content $stdout -Raw) + "`n" + (Get-Content $stderr -Raw)) }
}

function Record {
    param([string]$Gate, [bool]$Passed, [int]$Exit, [string]$Expectation)
    $script:rows += [pscustomobject]@{ gate = $Gate; passed = $Passed; exit = $Exit; expectation = $Expectation }
    Write-Output "$Gate passed=$Passed exit=$Exit"
}

# Gate 1: the manifest locks every runtime asset, and the family rules still reject an unmatched one.
$null = Invoke-Capture -Name 'gate1-manifest-write' -File $Python -Arguments @('tools/verify_asset_manifest.py', '--write')
$manifest = Invoke-Capture -Name 'gate1-manifest-verify' -File $Python -Arguments @('tools/verify_asset_manifest.py')
Record -Gate 'gate1-manifest' -Passed ($manifest.exit -eq 0 -and $manifest.text -match 'ASSET_MANIFEST_PASS') -Exit $manifest.exit -Expectation 'ASSET_MANIFEST_PASS'

$probe = Join-Path $taskRoot 'assets/game/zz-verify-probe.gltf'
$nested_probe = Join-Path $taskRoot 'assets/game/props/nature/zz-verify-probe/zz-verify-probe.gltf'
try {
    Set-Content -Path $probe -Value '{}'
    $unmatched = Invoke-Capture -Name 'gate1-unmatched-asset' -File $Python -Arguments @('tools/verify_asset_manifest.py')
    Record -Gate 'gate1-unmatched-fails' -Passed ($unmatched.exit -ne 0 -and $unmatched.text -match 'zz-verify-probe') -Exit $unmatched.exit -Expectation 'unmatched asset is rejected'

    # A staged prop is matched by the Poly Haven rule, so the only thing that can
    # reject it is provenance.json: the rule asserts the id, the licence and the
    # source URL, and a stray file in a prop directory has none of them.
    New-Item -ItemType Directory -Force (Split-Path $nested_probe) | Out-Null
    Set-Content -Path $nested_probe -Value '{}'
    $provenance = Invoke-Capture -Name 'gate1-missing-provenance' -File $Python -Arguments @('tools/verify_asset_manifest.py')
    Record -Gate 'gate1-provenance-required' -Passed ($provenance.exit -ne 0 -and $provenance.text -match 'zz-verify-probe') -Exit $provenance.exit -Expectation 'a staged prop without provenance is rejected'
} finally {
    Remove-Item -Recurse -Force (Split-Path $nested_probe) -ErrorAction SilentlyContinue
    Remove-Item -Force $probe -ErrorAction SilentlyContinue
}

# Gate 2: curation sees every requested model, with no family left unmatched.
$curation = Invoke-Capture -Name 'gate2-curation-dry-run' -File $Python -Arguments @('tools/build_asset_library.py')
$families = @($curation.text -split "`n" | Where-Object { $_ -match 'Poly Haven\s+\d+/\d+\s+models' })
$complete = $families.Count -eq 3 -and @($families | Where-Object { $_ -notmatch '(\d+)/\1\s+models' }).Count -eq 0
Record -Gate 'gate2-curation' -Passed ($curation.exit -eq 0 -and $curation.text -notmatch 'NO MATCHES' -and $complete) -Exit $curation.exit -Expectation 'three complete Poly Haven families, no NO MATCHES'

# Gate 3: every family in AssetLibrary.FAMILIES resolves and reports geometry.
$library = Invoke-Capture -Name 'gate3-asset-library' -File $Godot -Arguments @('--headless', '--audio-driver', 'Dummy', '--path', $quotedRoot, '--script', 'res://tests/asset_library_check.gd')
Record -Gate 'gate3-asset-library' -Passed ($library.exit -eq 0 -and $library.text -match 'ASSET_FAILURES=0') -Exit $library.exit -Expectation 'ASSET_FAILURES=0'

# Gate 4: every baked scene renders, and the sheet refuses to build unless coverage is exact.
$render = Invoke-Capture -Name 'gate4-render-baked-props' -File $Godot -Arguments @('--audio-driver', 'Dummy', '--path', $quotedRoot, '--script', 'res://tools/render_baked_props.gd', '--resolution', '420x320', '--position', '-4000,-4000')
$sheet = Invoke-Capture -Name 'gate4-contact-sheet' -File $Python -Arguments @('tools/make_prop_contact_sheet.py')
Record -Gate 'gate4-contact-sheet' -Passed ($render.exit -eq 0 -and $render.text -match 'PROP_RENDER_FAILURES=0' -and $sheet.exit -eq 0 -and $sheet.text -match 'POLYHAVEN_CONTACT_SHEET_PASS') -Exit $sheet.exit -Expectation 'PROP_RENDER_FAILURES=0 and POLYHAVEN_CONTACT_SHEET_PASS'

# Gate 5: credits are regenerated from the verified manifest.
$credits = Invoke-Capture -Name 'gate5-credits' -File $Python -Arguments @('tools/write_credits.py')
Record -Gate 'gate5-credits' -Passed ($credits.exit -eq 0 -and $credits.text -match 'CREDITS_PASS') -Exit $credits.exit -Expectation 'CREDITS_PASS'

ConvertTo-Json -InputObject $rows | Set-Content (Join-Path $output 'results.json')
$failed = @($rows | Where-Object { -not $_.passed })
if ($failed.Count -gt 0) {
    throw "Asset pipeline verification failed: $($failed.gate -join ', '). See .audit/pipeline/results.json."
}
Write-Output "ASSET_PIPELINE_PASS gates=$($rows.Count)"
