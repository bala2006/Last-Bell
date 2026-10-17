function Test-VerificationVerdict {
    param([string]$Suite, [string]$Log)
    $verdicts = @{
        asset_library_check = 'ASSET_FAILURES=0'
        asset_geometry = 'GEOMETRY_FAILURES=0'
        graphics_integration = 'GRAPHICS_FAILURES=0'
        imported_characters = 'CHARACTER_FAILURES=0'
        avatar_animation_parity = 'CHARACTER_FAILURES=0'
        arena_lifecycle = 'GRAPHICS_FAILURES=0'
        fx_pool = 'GRAPHICS_FAILURES=0'
        run_headless = 'VERIFICATION_FAILURES=0'
        native_controls = 'CONTROLS_FAILURES=0'
        cosmetics_parity = 'COSMETICS_CHECKS=\d+ COSMETICS_FAILURES=0'
        network_host_run = 'NETWORK Disconnected human slot returns to bot control: PASS'
        native_export = 'NATIVE_PACKED_SCENE_STATE=true'
        terrain_parity = 'TERRAIN_FAILURES=0'
        arena_surface_checks = 'SURFACE_FAILURES=0'
        arena_dressing_checks = 'GRAPHICS_FAILURES=0'
        network_timeout = 'NETWORK_TIMEOUT_FAILURES=0'
        experience_visual = 'VISUAL_FAILURES=0'
        ui_visual = 'UI_VISUAL_FAILURES=0'
        ui_visual_phone = 'UI_VISUAL_FAILURES=0'
    }
    if (-not $verdicts.ContainsKey($Suite)) { throw "No verification verdict registered for $Suite." }
    $expected = '(?m)^' + $verdicts[$Suite] + '\r?$'
    return $Log -match $expected -and $Log -notmatch ': FAIL|\b[A-Z_]+_FAILURES=[1-9]\d*\b|NATIVE_PACKED_SCENE_STATE=false'
}

function Test-VerificationRuntimeFault {
    param([string]$Log)
    $errors = @($Log -split '\r?\n' | Where-Object {
        $_ -match '^(SCRIPT ERROR:|SHADER ERROR:|ERROR:)' -and
        $_ -notmatch '^ERROR: \d+ resources still in use at exit \(run with --verbose for details\)\.$' -and
        $_ -notmatch "^ERROR: \d+ RID allocations of type '(PN18TextServerAdvanced12FontAdvancedE|PN18TextServerAdvanced22ShapedTextDataAdvancedE|PN13RendererDummy14TextureStorage12DummyTextureE)' were leaked at exit\.$"
    })
    return $errors.Count -gt 0
}
