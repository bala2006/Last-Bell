# Graphics overhaul

> **Superseded:** This document describes the pre-Rocketbox, toy-style asset and rendering pipeline. It is historical context only. The current asset inventory is in [asset-manifest.md](asset-manifest.md), and the current art direction and pipeline are defined by [PLAN.md](PLAN.md) sections 3–4 and `tools/build_asset_library.py` / `tools/bake_props.gd`.

All four arenas now render through the imported asset pipeline. The former baked visual scenes, noisy terrain PBR atlas, folded leaf cards, cloud meshes and procedural avatar bodies are absent from the playable rendering path. Authoritative voxel cells, collision shapes, navigation, movement, combat, networking, progression and UI placement remain in place.

## Art direction

The palette uses warm cream and clay for Schoolyard, cool cyan and slate for Office Park, desaturated security metal for Iron Gate Prison, and green with team-color accents for Stadium. Faceted Kenney foliage, KayKit gradients, rough matte materials, received shadows and reduced internal ink edges provide a consistent toy-like presentation. The original bell landmarks remain recognizable.

Representative engine captures compared strong internal outlines against reduced normal-edge ink. The chosen settings keep silhouette outlines with `normal_strength=0.35` and `thickness=1.05`; stronger internal edges made the imported furniture and foliage noisy. The final four-arena comparisons are linked in the [performance report](graphics-performance-report.md).

## Arena changes

| Arena | Actual imported visuals |
|---|---|
| Schoolyard | KayKit structural surfaces, cream cornices and blue window frames, bell-tower crown, fitted classroom tables and chairs, shelves and books, faceted Kenney trees and planters |
| Office Park | Cyan glass and slate facades, modular window bands, imported cubicle desks and chairs, sedan/police vehicles in the garage, City Builder skyline, lobby plants and roof equipment |
| Iron Gate Prison | Metal/stone surfaces, open bar grilles, guard-tower caps and security bands, imported bunks, utility water tower and dumpster, rocks and cacti beyond the boundary |
| Last Bell Stadium | New field/stand palette, imported seating and lamps, team banners, trophy-podium trim and a merged distant crowd silhouette |

New decorative geometry has no collider. Imported furniture and cars replace the visible voxel furniture within its established footprint while the original collision remains authoritative. Objects that animate with gameplay, including the stoplight, retain their functional node and material references. Glass keeps its transparent surface; prison bars remain visibly open.

## Rendering ownership

- `src/world/asset_library.gd` loads shared baked meshes, creates palette materials, and groups repeated models into MultiMesh batches in 32-meter cells. Nested source transforms and every source surface are retained in the baker. No imported scene resource is modified in place.
- `src/world/asset_surfaces.gd` maps voxel block types to simplified KayKit templates. `native/src/arena_mesh.cpp` emits only exposed faces into at most 25 opaque chunk meshes plus glass. This is a visual replacement; `build_native_collision` and authoritative voxel data are unchanged.
- `src/world/imported_interiors.gd` records render-only hidden furniture/car cells and their imported replacements. It does not edit `world.cells`.
- `src/world/forest_art.gd` uses the original tree positions, with two imported canopy shapes fitted to the previous dimensions. Ground plants are deterministic and sparse. No gameplay RNG is consumed.
- `src/world/arena_dressing.gd` assembles arena-specific imported props and merged architectural trim. `prop_assets.gd` replaces remaining box prop geometry and strips legacy terrain texture maps while preserving animated references.
- `assets/shaders/toy_sky.gdshader` replaces the old textured sky/cloud presentation. The previous cloud and horizon mesh nodes are hidden. SSR, SSIL and volumetric fog are disabled; the existing ink pass remains bounded by the quality profile.

## Characters and animation

The old body/face boxes and four-box distant avatar were removed from the native avatar specification. Seven Kenney human models provide actual torso, head, arms and legs, with source facial features. `avatar_assets.gd` attaches these to the established pivots at the existing size/facing and supplies a single merged distant body per model. Meshes and materials are cached per model; shirt, pants, skin, hair and protection glow use instance shader parameters. Existing hats, emblems, backpacks, trails, ghost transparency, protection bubbles and saved look dictionaries remain supported.

Native visual poses retain their movement, attack, windup, recoil, freeze and airborne states, adding exponential pose smoothing, a small movement lean and landing squash. The typed update in `art_fast.cpp` avoids Variant property dispatch; `avatar_animation_parity.gd` drives both implementations and compares run, jump, landing, windup, tag, hurt, freeze, head tracking, wings, propeller and trail behavior. Animation never moves the CharacterBody or alters a gameplay timer. Imported source clips remain in the source models but are not played or retargeted; there is no claim that Quaternius animation was integrated.

## Effects and sound

Tag and impact bursts reuse a bounded CPU-particle pool with the selected Kenney star image. Low/Medium retain eight emitters, higher tiers twelve; each burst has at most 24 particles. The handwritten typed C++ path matches `native/spec/fx.gd` and avoids unsafe dynamically constructed particle resources. Two licensed OGG samples replace the hit and landing cues in the existing voice pool. Music and other cues keep their existing behavior.

The standalone character gallery also exposed a pre-existing native singleton lifetime issue: a dynamic `Engine.get_singleton` lookup created a Time binding without registering it for godot-cpp shutdown. Idle-only fixtures could call its free callback after the DLL unloaded. `runtime.cpp` now resolves the supported singleton types through their canonical typed accessors, so godot-cpp registers their shutdown lifecycle. Every previously failing isolated case subsequently exited normally.

## Quality profiles

`Settings.profile_for(level, mobile)` extends the current settings system. Gameplay budgets are unchanged.

| Setting | Low | Medium | High | Ultra |
|---|---:|---:|---:|---:|
| Render scale | 0.70 | 0.85 | 1.00 | 1.00 |
| Imported prop range (meters) | 55 | 75 | 100 | 130 |
| Detailed avatar range (meters) | 14 | 18 | 22 | 30 |
| Shadows | Off | On | On | On |
| Desktop MSAA | Off | Off | 2x | 4x |
| Mobile MSAA | Off | Off | Off | 2x |

Mobile SSAO is disabled and shadow distance is capped at 45 meters. Mobile Low/Medium use precolored unshaded terrain and imported props; desktop Medium and above receive lighting. Higher desktop profiles retain existing SSAO/glow choices. No extra SSR, SSIL or volumetric pass is enabled. Actual Android frame rate remains unverified without a connected phone.

## Build and verification

The declarations in `native/spec/` remain the source of generated behavior. `tools/native_codegen.py` writes changed output only and sorts static-field generation. Native mesh construction, audio and the typed particle pool remain handwritten hot paths. Both Windows and Android libraries were rebuilt.

From the project root:

```powershell
python tools/verify_asset_manifest.py
# Rebuild cached static meshes after changing curated source models:
& $Godot --headless --path . --script res://tools/bake_graphics.gd
# After reviewing new assets, refresh their exact hashes:
python tools/verify_asset_manifest.py --write
& tools/build_native.ps1 -Target both -Compiler $Clang -Sdk $AndroidSdk
& tools/verify_graphics.ps1 -Godot $Godot
& tools/verify_experience.ps1 -Godot $Godot -Visual -Ui
& $Godot --headless --path . --export-release 'Windows Desktop' build/windows/LastBell.exe
& tools/export_android.ps1 -Mode Debug -Godot $Godot
```

Runtime meshes and character palette keys are baked before platform texture compression; no Android texture readback is required. Export filters omit raw staging, legacy visual scenes/material textures, compiler output, tests and documentation. The `.bin` authoritative arena data and raw character palette JSON are explicitly included in both presets. Build directories contain `.gdignore` files so compiler `.obj` files cannot be mistaken for Wavefront models.

All tests and actual limitations are listed in the [performance report](graphics-performance-report.md). Simulated phone captures verify layout and touch behavior on Windows; they are not phone performance evidence.
