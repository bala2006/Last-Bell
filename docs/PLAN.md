# Last Bell — release plan (Phase 1)

Scope: ship the existing design (a 50-player IT-Tag party royale, bell-driven modifiers, four arenas, solo bots and LAN) at launch quality. The core mechanic, rule set, network protocol and voxel collision authority stay as they are. Everything below either builds on them or is verified against them.

## 1. Art direction

**Style: "toy diorama".** The world is low-poly and faceted like a painted tabletop model.
- Large forms keep their silhouette. Close-up surfaces carry real-world material detail (brick bond, paving, wood grain, concrete pores) through normal and roughness maps.
- Characters stay the Kenney blocky figures. Every environment asset therefore comes from Kenney or KayKit, which share the same flat-shaded, bevelled, chunky vocabulary.
- Photoreal assets are excluded because they would clash with the characters. "Realistic" here means realistic scale, plausible architecture and believable lighting, not photorealism.

**Scale reference.**
- 1 voxel = 1 m.
- Character height is 1.8 m. Eye/camera boom pivots at 1.6 m.
- Doors are 2 m wide and 3 m tall (two voxels by three), windows 1×1 m at sill height 1 m, storeys 4 m, stair rise 1 m per block with ramps where the gait needs it.
- Kenney kit pieces are normalised on import to this grid: pivot at the bottom-centre of the cell, unit footprint 1 m.

**Global palette.**
- Each arena keeps its own theme table in `src/data/arenas.gd`.
- Shared semantic colours are fixed across arenas and colour-blind-remappable: IT `#ff5a6e`, safe/green light `#3ddc84`, checkpoint `#4ee6ff`, bell/reward `#ffc93c`, danger/red light `#ff3d3d`, neutral ink `#241c2e`.
- Environment saturation stays below the semantic colours, so gameplay signals always pop.

**Lighting and post-processing.**
- Filmic tonemap.
- Glow for emissive signals only (HDR threshold ≥ 1.0).
- SSAO on High and above.
- A per-arena HDRI from Poly Haven used *only* for ambient and reflection radiance, sampled in the sky shader's cubemap pass. The on-screen sky stays the stylised `toy_sky` gradient with clouds.
- A colour-grading LUT-free adjustment (saturation, contrast).
- Shadows cast from the sun only, with no shadows from fill lights.

| Arena | Mood | Time | Radiance HDRI | Key light |
|---|---|---|---|---|
| Schoolyard | Bright, playful, first impression | Late morning | `kloofendal_48d_partly_cloudy_puresky` | Warm sun 34°, soft fill |
| Office Park | Clean, crisp, glassy | Noon | `qwantani_noon_puresky` | Neutral white sun 50°, strong sky fill |
| Iron Gate Prison | Dusty, warm, high contrast | Golden hour | `industrial_sunset_puresky` | Low orange sun 17°, searchlights |
| Last Bell Stadium | Electric, night-match | Dusk/night | `qwantani_dusk_2_puresky` | Floodlights dominant, dim violet sky |

**Readability rules.**
- Every arena has one landmark visible from anywhere (bell tower, HQ antenna, control tower, scoreboard), and the bell always lives on it.
- Characters carry an ink outline.
- Structures use darker ink and get no outline below 30 m, so the 50 players read in front of the architecture.

## 2. Asset shopping list

All entries are CC0 1.0, verified on the source page on 2026-10-17. Each license file is copied into `assets/licenses/`, and every shipped file is hashed in `assets/game/manifest.json`. Downloads are already staged (gitignored) in `assets/external/staging/`.

### Shared across all arenas

| Need | Asset | Source URL | License |
|---|---|---|---|
| Building facades: wall, window, door and arch modules, stairs, railings, columns, floor tiles | Kenney Building Kit 1.0 | https://kenney.nl/assets/building-kit | CC0 |
| Roofs, rooftop units, chimneys, awnings, parapets | Kenney Modular Buildings | https://kenney.nl/assets/modular-buildings | CC0 |
| Already shipped: block surfaces, furniture, vehicles, street props, nature, characters | KayKit Block/Furniture/City Builder Bits; Kenney Nature Kit, Blocky Characters | see `docs/asset-manifest.md` | CC0 |
| Surface detail (normal and roughness only, 1K): brick, concrete, paving, wood, metal, asphalt, ground, tiles | ambientCG `Bricks104`, `Concrete034`, `PavingStones138`, `WoodFloor043`, `Metal049A`, `CorrugatedSteel009`, `Road007`, `Ground110`, `Tiles139` | https://ambientcg.com/view?id=<id> | CC0 |
| Footsteps, heavier and varied impacts | Kenney Impact Sounds (adds to the 2 shipped) | https://kenney.nl/assets/impact-sounds | CC0 |
| Cloth, jump and whoosh foley | Kenney RPG Audio | https://kenney.nl/assets/rpg-audio | CC0 |
| UI navigate/confirm/back/error | Kenney Interface Sounds, UI Audio | https://kenney.nl/assets/interface-sounds, https://kenney.nl/assets/ui-audio | CC0 |
| Stingers: round start, eliminated, victory, defeat | Kenney Music Jingles | https://kenney.nl/assets/music-jingles | CC0 |
| Keyboard and gamepad glyphs (Xbox / PlayStation / generic) for HUD hints, rebinding and the tutorial | Kenney Input Prompts 1.5 | https://kenney.nl/assets/input-prompts | CC0 |
| Fonts (already shipped) | Fredoka (OFL 1.1) | https://fonts.google.com/specimen/Fredoka | OFL |
| Music | Keep the adaptive procedural 4-stem match track and the menu track in `native/src/audio.cpp`. They are original, license-free and already tension-reactive. Jingles add the stingers. | — | Original |

### Per-arena additions

| Arena | Models | Surfaces (ambientCG) | HDRI (Poly Haven, 1K .hdr) |
|---|---|---|---|
| Schoolyard | Building Kit windows, doors, arches and railings on the school; Modular Buildings roof and chimney; Mini Arena (Kenney, https://kenney.nl/assets/mini-arena) columns and steps for the fountain plaza; Nature Kit fences and flowers | Bricks104, PavingStones138, WoodFloor043, Ground110 | https://polyhaven.com/a/kloofendal_48d_partly_cloudy_puresky |
| Office Park | Building Kit glazed panels, door frames and railings; City Kit Commercial (https://kenney.nl/assets/city-kit-commercial) storefront awnings and rooftop details; KayKit cars | Concrete034, Tiles139, Metal049A, Road007 | https://polyhaven.com/a/qwantani_noon_puresky |
| Prison | City Kit Industrial (https://kenney.nl/assets/city-kit-industrial) chimneys, tanks, pipes and fences; Building Kit barred windows and doors; Survival Kit (https://kenney.nl/assets/survival-kit) crates and barrels for yard cover | Concrete034, CorrugatedSteel009, Ground110 | https://polyhaven.com/a/industrial_sunset_puresky |
| Stadium | Building Kit railings, stairs and columns for the bowl; City Builder streetlights; Modular Buildings kiosk roofs | Concrete034, Metal049A, Tiles139 | https://polyhaven.com/a/qwantani_dusk_2_puresky |

### Evaluated and rejected

| Asset | Reason |
|---|---|
| Kenney Sports Pack | 2D sprites only |
| Kenney Furniture Kit | Duplicates the KayKit furniture already in use; mixing them breaks consistency |
| Kenney City Kit Suburban | Houses do not fit any arena |
| Quaternius packs | Skeletal rigs and different shading (see `docs/asset-manifest.md`) |
| Sketchfab and Freesound | Not needed. Kenney audio covers every cue under CC0, which avoids per-item attribution risk. |

### Optimisation rules

- Import glTF/GLB only.
- Bake kit pieces to vertex-coloured static meshes with the existing `tools/bake_graphics.gd` path, so there is no runtime texture readback.
- Normalise pivots and scale to the 1 m grid.
- Instance repeated facade pieces through `MultiMeshInstance3D`, one per mesh per arena.
- Surface maps live in two `Texture2DArray`s (normal, roughness) at 1K with VRAM compression (BC/ETC2) and mipmaps.
- HDRIs stay at 1K and are used only for radiance at the `radiance_size` 128/256 quality profile.
- Facade MultiMeshes use visibility ranges at the quality profile's `prop_distance`.

## 3. Map layouts

The voxel grid stays the single authority for collision, navigation and network parity. Layout changes are made in the map scripts and checked by a new automated **arena reachability check**. Visual detail is generated from the grid, so collision cannot drift from visuals.

### Universal rules

1. **Spawn fairness.**
   - Spawns come from authored spawn pads (8–12 per arena, each a 3×3 open area with ≥ 3 exits and ≥ 3 m headroom), not from any low cell.
   - At match start no runner may be within 12 m of an IT.
   - A player is never IT in their first two matches (new-player protection) or two rounds in a row.
2. **Flow.**
   - A central hub ringed by 3–4 lanes.
   - Each lane offers a ground route plus one elevated route connected by ≥ 2 access points (stairs, ramp or jump chain), so elevation never becomes a dead end.
3. **Chokepoints.**
   - Doors and corridors of 2–3 m create tag opportunities.
   - Every interior has ≥ 2 exits on different sides, so nobody is trapped while IT.
4. **Sightlines.**
   - The landmark is visible from every pad.
   - Long lanes are broken every ~20 m by cover (benches, cars, crates) at 1–2 m height, so runners can break line of sight and IT can still read silhouettes.
5. **Risk and reward.**
   - High-value checkpoints sit in exposed or elevated spots with a single fast exit (risk).
   - Safe checkpoints in cover are worth less.
   - Pickups cluster near chokepoints.
6. **No dead zones.**
   - Every walkable top surface ≥ 4 cells is reachable from a spawn pad by standard movement (jump 1 block, step 1).
   - Every reachable surface lies on the bot navigation graph, so no camping spot is unreachable to bots.
   - No walkable cell is more than 25 m from a checkpoint, a lane or a pickup.

### Per arena

- **Schoolyard.**
  - Hub: the TAG ZONE court and fountain.
  - Lanes: north (school corridor, an indoor shortcut with front and back doors), east (playground, cover-rich), south (bus loop, open sprint lane), west (gardens and the bleacher terraces).
  - Elevated: school roof via the outside stair plus a new rear stair; slide tower.
  - Risk/reward: the bell-tower balcony checkpoint.
  - Pads: 10, in a ring at 18–40 m.
  - The outer districts get two connector paths each, so they stop being cul-de-sacs.
- **Office Park.**
  - Hub: the marble plaza.
  - Lanes: HQ atrium (through-building, 4 doors), parking garage (vertical: two decks and ramps), cafe/amphitheatre (cover), warehouse/solar farm (open).
  - Risk/reward: the helipad checkpoint, reachable by garage ramp and HQ stairs.
- **Prison.**
  - Hub: the yard court.
  - Lanes: cell block A and B atria (tight tag corridors with catwalks; each block gets 4 exits), mess hall/laundry, greenhouse/garden.
  - Elevated: the wall walk, reachable at all 4 guard towers.
  - Risk/reward: the control tower.
- **Stadium.**
  - Hub: the pitch centre circle.
  - Lanes: the 4 tunnels connect the pitch to the concourse.
  - Elevated: the stands, as tiered terraces with aisle stairs every 12 m.
  - Risk/reward: the scoreboard gantry and trophy plinth.
  - The outside parking connects back through 2 gates per side.

### Verification tooling

`tests/arena_reachability.gd`, a new suite run in `verify_graphics.ps1`, does the following per arena:
- Flood-fills walkable cells from the spawn pads.
- Reports unreachable walkable regions and unreachable checkpoints.
- Reports pads failing the exit and headroom rule.
- Reports reachable cells absent from bot navigation.
- Reports overlapping coplanar decorative surfaces (z-fighting) in dressing.

Existing parity suites (`asset_geometry`, `arena_surface_checks`, `arena_dressing_checks`, `arena_lifecycle`, network host/client) must stay green after every map edit.

## 4. UI screens and design system

**Tokens.**
- `UiKit` (native spec plus facade mirror) becomes the only source.
- Colour: surface, panel, raised, ink, text, muted, gold, red, green, cyan, focus, plus semantic gameplay colours with colour-blind variants.
- Type scale: 12 / 14 / 16 / 20 / 24 / 32 / 48 / 72 using Fredoka, weights 500, 600, 700.
- Spacing on a 4-pt scale: 4, 8, 12, 16, 24, 32, 48.
- Radius: 8 / 14 / 22.
- Motion: 120 ms fast, 200 ms standard, 320 ms emphasis, ease-out cubic, all scaled to 0 by Reduce Motion.
- Icons: the existing vector icon set for UI, plus Kenney Input Prompts for input glyphs.

**Screens.**
- Boot/loading, with a progress bar, tips and a recoverable error state.
- Main menu (home), play/friends, lobby, shop, locker, ranks, missions.
- Settings: Graphics, Display, Controls, Audio, Accessibility, Game.
- HUD and touch controls.
- Pause, standings, results/game over.
- Tutorial overlay, credits, error dialog (load failure, network failure, save failure).

**Settings additions.**
- Display mode (windowed/fullscreen), VSync, UI scale 80–140 %.
- Shake intensity 0–100 % (replaces on/off), Reduce Flashes, Reduce Motion.
- Colour-blind mode: off, protanopia, deuteranopia, tritanopia.
- Captions for audio cues (bell warning, IT nearby, red light).
- Gamepad rebinding, plus `bell`/practice pad binding.
- Settings file versioned with migration.

**Input.**
- Every screen sets initial focus.
- Explicit focus wrapping on tab bars and grids.
- `ui_cancel` and pad B for back everywhere.
- Glyphs switch between keyboard and pad by the last device used.
- Layouts verified at 1280×720, 1920×1080, 2560×1080 (21:9), 1600×740 (phone), 1024×768 (4:3).

## 5. Performance budget

Reference "mid-range" is a GTX 1060 / RX 580 class GPU at 1920×1080, Medium. Only an RTX 4050 Laptop is available. Desktop budgets are therefore enforced as frame-time numbers measured on it with VSync off, with ≥ 3× headroom required to stand in for a GPU roughly 3× slower. This proxy is stated as unverified on real mid-range hardware.

| Metric | Budget (desktop, Medium, 1080p) | Budget (Android Low) | Baseline |
|---|---|---|---|
| Frame rate | 60 FPS locked; frame p99 ≤ 16.6 ms | 30 FPS (60 on High-tier) | 144 (VSync-capped), p99 ≤ 14.3 ms at 720p |
| GPU frame time on RTX 4050 | ≤ 5.5 ms (≈ 16 ms on a 3× slower GPU) | — | 2.3 ms at 720p |
| CPU tick (50 actors) | p95 ≤ 8 ms | — | see the native profile in the bench JSON |
| Draw calls | ≤ 900 | ≤ 450 | 554–803 |
| Static memory | ≤ 330 MiB | ≤ 300 MiB | 267–283 MiB |
| New texture VRAM | ≤ 48 MiB added (surface arrays + HDRIs + glyphs) | ≤ 24 MiB | — |
| Boot to playable match | ≤ 5 s | ≤ 10 s | 4.0 s |
| Arena switch | ≤ 2 s | — | ~1.0 s of stages |
| Windows build | ≤ 170 MB | APK ≤ 60 MB | 148.0 MB |

Measured with `--benchmark` (per arena, 1280×720 and 1920×1080) and `tests/graphics_capture.gd`.

## 6. Dead-code removal approach

Removal is its own commit in Phase 6, after the new systems land.
1. **Inventory.**
   - `grep` for every `preload`/`load` path, `class_name` and constant.
   - A script listing every `res://` file not referenced by any scene, script, `project.godot`, export preset, test or tool.
   - Godot's orphan resource check via a headless script that loads every resource and collects dependencies (`ResourceLoader.get_dependencies`).
2. **Known candidates from the audit.**
   - Stray root `extension_api.json`.
   - `assets/baked/*.scn`.
   - Paint functions in `voxel_textures.gd`.
   - `extra_tiles.gd` helpers.
   - `arena_sky.gdshader`.
   - Unused `const` preloads in `game.gd` (`Tex`, `Materials`, `BotBrain`).
   - The forced-off SSIL/SSR/volumetric setup and built-then-hidden horizon trees in `sky_environment`.
   - The `dynamic_resolution` setting, which is forced false.
   - Non-compiled duplicates in `native/spec/game.gd`.
   - The unused audio cue `tick`, which gets wired or deleted.
   - Unused `assets/game` models.
   - One-shot migration tools (`tools/install_native_facades.py`, `.godot/upgrade_main.py`).
   - Benchmark harness hooks are kept but excluded from the release export.
3. **Rule.** Nothing is deleted without a zero-reference grep plus a green build of all suites afterwards. Codegen spec functions are removed only if `native_codegen.py`'s selected set does not include them.
4. Each deletion is listed in the commit message.

## 7. Phase order and gates

| Phase | Deliverable | Gate |
|---|---|---|
| 2 | Curated assets in `assets/game/`, licenses, manifest, `CREDITS.md` | `asset_library_check`, `verify_asset_manifest.py` |
| 3 | Facade and roof kit dressing generated from the grid, surface detail arrays, HDRI radiance, spawn pads, layout fixes, reachability suite | All suites, new reachability suite, screenshots of all 4 arenas, benchmark within budget |
| 4 | Juice (hitstop, target flash, hit direction, footsteps and landing, stingers), shake/flash/motion toggles, skippable tutorial, new-player protection, bot difficulty ramp | Gameplay suites, tutorial test, visual capture |
| 5 | Tokens, new settings, accessibility, focus on every screen, pad rebinding, captions, credits, error screens, versioned saves with migration, logging, leak-free exit, release export config, README, LICENSE | UI visual suites at 5 resolutions, save migration tests, release export run with zero console errors |
| 6 | Dead-code and asset removal | All suites plus export |
| Final | After-numbers, report | Everything above |
