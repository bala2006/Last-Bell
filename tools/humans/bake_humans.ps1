param([string]$Godot = "$env:USERPROFILE/Desktop/Godot_v4.7.2-stable_win64.exe")
# Bakes roster avatars in a scratch import project (.audit/human_bake) so that the 2K
# source FBX/TGA files are never imported by the game project.
$ErrorActionPreference = 'Stop'
$root = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
$work = Join-Path $root '.audit/human_bake'
New-Item -ItemType Directory -Force $work | Out-Null
"config_version=5`n[application]`nconfig/name=`"human_bake`"`n[rendering]`nrenderer/rendering_method=`"forward_plus`"`n" | Set-Content (Join-Path $work 'project.godot')
foreach ($file in @('bake_humans.gd', 'retarget.gd', 'roster.json')) { Copy-Item -LiteralPath (Join-Path $PSScriptRoot $file) -Destination $work -Force }
Copy-Item -LiteralPath (Join-Path $root 'assets/external/quaternius/ual/standard/Unreal-Godot/UAL1_Standard.glb') -Destination (Join-Path $work 'ual.glb') -Force
$roster = Get-Content (Join-Path $PSScriptRoot 'roster.json') -Raw | ConvertFrom-Json
foreach ($entry in $roster) {
    $dst = Join-Path $work "rb/$($entry.name)"
    New-Item -ItemType Directory -Force $dst | Out-Null
    Copy-Item -LiteralPath (Join-Path $root "assets/external/rocketbox/$($entry.name)/$($entry.name).fbx") -Destination $dst -Force
}
$log = Join-Path $work 'import.log'
$p = Start-Process $Godot -ArgumentList @('--headless', '--path', "`"$work`"", '--import') -PassThru -WindowStyle Hidden -RedirectStandardOutput $log -RedirectStandardError "$log.err"
$null = $p.Handle; $null = $p.WaitForExit(900000)
$out = (Join-Path $root 'assets/game/humans').Replace('\', '/')
$bake = Join-Path $work 'bake.log'
$p = Start-Process $Godot -ArgumentList @('--headless', '--path', "`"$work`"", '--script', 'res://bake_humans.gd', '--', "`"--out=$out`"") -PassThru -WindowStyle Hidden -RedirectStandardOutput $bake -RedirectStandardError "$bake.err"
$null = $p.Handle; $null = $p.WaitForExit(900000)
Get-Content $bake | Where-Object { $_ -match '^HUMAN' }
if ($p.ExitCode -ne 0) { Get-Content "$bake.err" -Tail 20; throw 'Human bake failed.' }
