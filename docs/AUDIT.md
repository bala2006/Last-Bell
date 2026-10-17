# Last Bell — release audit (Phase 0)

Audited 2026-10-17 on branch `release-polish`, created from `codex/last-bell-graphics-complete` plus its uncommitted WIP (committed as `2afe9ec` after it passed every suite).

## Stack

| Area | Finding |
|---|---|
| Engine | Godot 4.7.2-stable, Forward+ (Vulkan) on desktop, Mobile renderer on Android, Jolt physics, physics interpolation on |
| Language | GDScript plus a C++ GDExtension (`native/`, godot-cpp pinned in `tools/build_native.ps1`) |
| Native pipeline | `native/spec/*.gd` is compiled to C++ (`native/src/generated/gameplay.cpp`, ~946 KB) by `tools/native_codegen.py`. Hot paths are hand-written (`simulation_fast.cpp`, `bot_fast.cpp`, `navigation_fast.cpp`, `art_fast.cpp`, `fx_pool.cpp`, `audio.cpp`, `textures.cpp`, `voxel_kernel.cpp`). Files in `src/` that say "Logic is compiled from native/spec/..." are thin facades. |
| Entry point | `main.tscn` root is a `LastBellSimulation` (native) with `src/game/game.gd`. Autoloads: `Settings`, `Profile`, `Sfx` (native `LastBellAudio`), `_mcp_game_helper` (editor tooling). |
| Build | `tools/build_native.ps1 -Target windows|android|both` (codegen, then CMake + Ninja; LLVM-MinGW on Windows, NDK 28.2 on Android). The extension is not hot-reloadable, so the editor must restart to load a new DLL. |
| Tests | 32 scripts in `tests/`. Runners: `tools/verify_graphics.ps1` (15 headless suites) and `tools/verify_experience.ps1 -Visual -Ui` (gameplay, controls, rendered UI on desktop and phone aspect). Verdicts are in `tools/verification_verdicts.ps1`. |
| Export | `tools/export_candidate.ps1` (Windows release, optional Android debug). Presets: Windows Desktop (embedded PCK) and Android (`com.lastbell.game`, 1.1.0 / code 2). |
| Asset pipeline | Third-party packs are staged in `assets/external/` (gitignored), curated by `tools/build_asset_library.py` into `assets/game/`, baked to vertex-coloured meshes by `tools/bake_graphics.gd`, and hash-locked in `assets/game/manifest.json` (`tools/verify_asset_manifest.py`). |
| Networking | LAN host/client over ENet (`src/net/match_network.gd`), versioned snapshots (`native/spec/snapshot.gd`), room codes |
| Audio | Fully procedural synth in `native/src/audio.cpp`: a menu track, a 4-stem match track with tension crossfade, ~40 cues. Only two sampled files (`tag-impact.ogg`, `landing.ogg`). |

### Code size
GDScript in `src/`: 7,785 lines. Compiled spec: 7,305 lines. Hand-written C++: 2,192 lines.

## Architecture map

- **Game loop**: `src/game/game.gd` handles boot, loading screen, arena build, menu, match start/finish, input and quality. The compiled spec `game.gd` provides `_physics_process`, `ring_bell`, `_hit`, `attack`. Phases are READY → PLAYING ⇄ PAUSED → FINISHED. A bell rings on a timer and adds one modifier (Red Light, Giant, Ice Floor, Darkness) on top of permanent IT Tag.
- **Arenas**: Schoolyard, Office Park, Iron Gate Prison, Last Bell Stadium (`src/data/arenas.gd`). Each is a 160×26×160 voxel map authored in `src/world/maps/*_map.gd` with helpers from `map_kit.gd`.
  - `asset_surfaces.gd` reskins each voxel with a 12-triangle cube cut from KayKit Block Bits and themes the colour.
  - `arena_dressing.gd`, `imported_interiors.gd` and `forest_art.gd` place imported furniture, vehicles, trees and skyline.
- **Spawns and objectives**: there are no authored spawn points. The compiled spec `_collect_match_spots` uses every navigable cell with y≤3 inside the ring. Checkpoints use cells with y≤7.
- **UI**: `menu_controller.gd` hosts 11 screens: home, play, lobby, shop, locker, ranks, missions, settings, pause, standings, results.
  - Other UI: loading screen, HUD (compiled `hud.gd`), touch controls, box reveal, eliminated overlay.
  - Tokens live in `UiKit`, duplicated between `src/ui/ui_kit.gd` and `native/spec/ui_kit.gd`.
- **State and persistence**: `Profile` writes `user://profile.json`. `ProfileModel.VERSION = 1`, but the version is never branched on, and only one ad-hoc migration exists. `Settings` writes `user://settings.cfg`, unversioned and non-atomic.
- **Input**: 9 actions in `project.godot`. `sprint` is injected at runtime. Keyboard/mouse rebinding exists; gamepad rebinding does not.

## Inventory

### Arenas and structures

| Arena | Major structures (all voxel geometry, reskinned) | Imported models used |
|---|---|---|
| Schoolyard | Brick school with bell tower and roof stair, playground (slide tower, pyramid, swings, sandbox), basketball court, fountain, giant LAST/BELL letters, bus loop, spruce ring, 4 outer districts | desks and chairs, tree_cone/tree_blocks, garden scatter |
| Office Park | 3-floor glass HQ with helipad, 2-deck parking garage, cafe, amphitheatre, R&D lab, gym, warehouse, solar farm, radio mast | cars (police, sedan), office desks, skyline buildings A/C/F |
| Prison | Perimeter wall walk, 4 guard towers with searchlights, 2 two-tier cell blocks, mess hall, laundry, infirmary, greenhouse, yard, control tower | beds, water tower, dumpster, cactus, rocks |
| Stadium | Pitch, 7-tier bowl, 4 tunnels, dugouts, scoreboard, floodlight masts, parking, kiosks | benches, streetlights, bins |

Primitive or placeholder geometry still present:
- `BoxMesh`/`TorusMesh`/`CylinderMesh` props: slide, swings, tunnel, hoops, banners.
- Box "trim" and box "fans" in `arena_dressing.gd`.
- All building shells are cubes, with no window, door, roof or facade modules.

### UI screens

| Screen | State |
|---|---|
| Loading | Progress bar, random tips, fade. No error state. |
| Home / Play / Lobby | Complete. Play carries the network error label. |
| Shop / Locker / Ranks / Missions | Complete visually. No initial focus for keyboard or gamepad. |
| HUD / Touch | Complete. FPS readout optional. |
| Pause / Standings / Results | Complete. Results and pause grab focus. |
| Settings | Graphics, Controls (key/mouse rebind), Audio, Game. Missing: colourblind mode, UI scale, subtitles/captions, reduce flashes, fullscreen/VSync, gamepad rebinding. The gamepad note is stale ("B pass"; PASS was removed). |
| Tutorial / Credits / Error | **Missing** |

## Baseline numbers

Machine: i7-13650HX, RTX 4050 Laptop, Windows 11. Settings: 1280×720, Forward+, quality Medium, render scale 0.85, 50 actors, seed 90210, 10 s sample after a 2 s settle, FPS cap 0. Raw JSON is in `docs/audit/baseline/bench-*.json`.

| Arena | FPS | Frame median / p95 / p99 (ms) | GPU median (ms) | Draw calls (median) | Static memory (MiB) | Boot to match (ms) |
|---|---:|---|---:|---:|---:|---:|
| Schoolyard | 143.6 | 6.93 / 10.79 / 12.22 | 2.29 | 803 | 269.6 | 4,040 |
| Office | 143.6 | 6.90 / 10.81 / 14.25 | 2.30 | 666 | 278.2 | 4,223 |
| Prison | 144.3 | 6.95 / 10.71 / 11.89 | 2.28 | 554 | 282.5 | 3,967 |
| Stadium | 144.0 | 6.94 / 10.86 / 13.35 | 2.34 | 570 | 267.2 | 4,077 |

- About 144 FPS on every arena: the display's VSync ceiling, with GPU at ~2.3 ms. The desktop is not GPU-bound. Frame-time p99 is ≤14.3 ms.
- Arena build stages (Schoolyard): baked resources 224 ms, world 240 ms, props 318 ms, navigation 237 ms, details 18 ms.
- Exported release `LastBell.exe` (Schoolyard, 8 s): 144.4 FPS, boot 3,666 ms, 790 draws.
- Build size: Windows `LastBell.exe` is 148.0 MB with the PCK embedded (~37 MB of game data over the release template). The native DLL is 5.2 MB. The last Android debug APK was 41.1 MB.
- Android device FPS: not measurable. No device was connected in earlier passes, and none was checked here.

### Console errors

- No `SCRIPT ERROR` or `SHADER ERROR` appeared in any of the 20 suite logs or in the exported release run.
- Every process exit prints leak diagnostics: `N ObjectDB instances were leaked`, `RID allocations ... leaked`, `resources still in use at exit`. Counts per suite range from 2 to 247 objects.
- Two editor-hosted suites print `Failed to open log file for writing: user://logs/godot.log`, a log-file contention artifact when suites run in parallel with the open editor.
- The release exe run printed no warnings.

### Verification at baseline

All passed after the harness fix below:
- 15/15 `verify_graphics.ps1` suites.
- 5/5 `verify_experience.ps1 -SkipNetwork -Visual -Ui` suites.

Harness bug fixed in Phase 0: Windows PowerShell 5.1's `Start-Process -PassThru` left `ExitCode` null, so every suite reported failure. The runners now read `$process.Handle` before waiting.

Screenshots: `docs/audit/baseline/arena-*.jpg`, `ui-*.jpg`.

## Top 10 weaknesses, ranked by player impact

1. **No onboarding.**
   - A new player lands in a 50-player match with a one-line announcement ("Pass IT before zero!").
   - Nothing teaches tag reach, the shared IT timer, powers, checkpoints, or what a bell does. The first 30 seconds rely on the player reading a side panel.
2. **Structures read as recoloured cubes.**
   - Every building shell is 1 m voxels with a single theme tint: no doors, window frames, rooflines, gutters, signage modules or ground decals.
   - Large flat surfaces (the office roof deck, the prison yard sand, stadium concourses) have little detail at gameplay distance.
   - Real models are used only for small props.
3. **Spawn and objective fairness are unauthored.**
   - Spawns are any low navigable cell, so a player can start next to an IT, in a cell-block corner, or under the stands.
   - Spawn distance from IT is not checked. Checkpoints can fall in dead-end interiors.
4. **Accessibility gaps.**
   - No colourblind mode, even though IT/red-light/checkpoint states are colour-coded red/green/cyan.
   - No UI scale, no captions for audio-only cues (the warning before a bell, the heartbeat for IT nearby), and no flash reduction. The box-reveal full-screen white flash ignores every setting.
5. **Gamepad and keyboard navigation are incomplete.**
   - Six screens open with nothing focused: shop, locker, ranks, missions, lobby, standings.
   - Pads cannot be rebound. `bell` (practice) has no pad binding. The in-game pad help references the removed PASS action.
6. **Thin, synthetic audio palette.**
   - Everything except two samples is synthesized.
   - `land`, `step` and `tick` cues exist but are never triggered, so `landing.ogg` is never heard and there are no footsteps. Impacts lack weight variation.
7. **Hit feel.**
   - There is no hitstop, no target flash on tag, and no directional hit indicator.
   - Shake is the only strong feedback, and it is the only effect the "Camera Shake" toggle covers.
8. **Save robustness.**
   - The profile save deletes the old file before renaming the temp, so a crash in between loses progress. A `.tmp` left behind is never recovered.
   - A corrupt profile silently resets to defaults and is then overwritten.
   - Settings are unversioned. There is no migration framework.
9. **Shutdown leaks and debug surface in release.**
   - Every run exits with ObjectDB/RID leak errors.
   - Release exports ship the `godot_ai` editor addon and its `_mcp_game_helper` autoload, `tools/*.gd` debug harnesses, and benchmark/bake command-line hooks.
   - The Windows DLL is built as `template_debug`.
10. **Release hygiene.**
    - No README, LICENSE or CREDITS.
    - Windows `file_version`/`product_version` are empty.
    - A stray 6.9 MB root `extension_api.json` is tracked.
    - 22 MB of stale `assets/baked/*.scn` are excluded from export but still in the tree.
    - Stale divergent duplicates of ~800 lines of `game.gd` logic remain in `native/spec/game.gd`. Codegen ignores them, but they mislead readers.
    - Partly dead legacy modules: `voxel_textures.gd` paint functions, `extra_tiles.gd` helpers, `arena_sky.gdshader`, the forced-off SSIL/SSR/volumetric configuration, the `dynamic_resolution` setting, and horizon trees that are built and then hidden.

## Not verified in Phase 0

- Android device performance, touch hardware and thermals: no device was attached.
- A mid-range GPU or integrated graphics: only the RTX 4050 laptop was measured.
- Sustained 10-minute match frame pacing: samples were 10 s. Earlier reports noted CPU spikes in 15 s runs.
