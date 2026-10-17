# Last Bell — release plan (revision 2)

Revised 2026-10-17 on branch `release-polish`. This replaces the Phase 1 plan (`48cf5a0`), which assumed a toy-diorama style, blocky characters and Android. Three decisions from the project owner since then supersede it:

1. **Photoreal art direction.** Real human models and scanned PBR environments, matching the Poly Haven reference, not a block game.
2. **Desktop only.** Windows (and Linux from the same code) is the only performance and quality target. Android is dropped.
3. **Native C++ first.** Runtime systems are written as GDExtension C++ classes for raw performance. Offline bake and import tools stay as scripts.

These stay fixed throughout: the IT-Tag mechanic and match rules, the voxel grid as the authority for collision, navigation and network, the snapshot format, and the LAN protocol. Everything visual is generated *from* the grid, so visuals can never drift from collision.

---

## 1. The game

**Last Bell** is a 50-player IT-Tag party royale.

- **Match.** 50 actors (the player plus bots, or LAN players plus bots) spawn in one of four arenas. Several players start as **IT**, and IT players share a countdown. Tagging a runner passes IT to them. When the timer hits zero, whoever is IT is eliminated. The last runners standing win.
- **Bells.** A bell rings on a timer from the arena landmark. Each ring adds one modifier on top of permanent IT Tag: **Red Light** (freeze or be caught), **Giant**, **Ice Floor**, **Darkness**. Bells escalate tension and the prize pool.
- **Map objectives.** Checkpoints (points, risk/reward placement), pickups and powers.
- **Meta.** Coins and a prize pool, a shop (featured items, boxes, characters, trails), a locker (characters, trails, powers, profile), ranks and missions.
- **Modes.** Solo against bots (difficulty ramp), and LAN host/join with room codes.
- **Arenas.** Schoolyard, Office Park, Iron Gate Prison, Last Bell Stadium. Each is a 160×26×160 m voxel map with its own lighting and landmark.

### Launch-quality bar (definition of done)

- Clean native and script build, every test suite green, **zero console errors** in the exported release build (including exit-time leak warnings).
- Desktop performance budget met (section 6), with before/after numbers recorded per arena.
- Every shipped asset license-verified, hash-locked in `assets/game/manifest.json`, credited in `CREDITS.md`, with its license text in `assets/licenses/`.
- **No placeholder or primitive geometry** anywhere a player can see it.
- Every UI screen fully usable by keyboard and gamepad, with accessibility options.
- No dead code or unused assets.
- `README.md` with run and build instructions, a `LICENSE`, and a reproducible release export.

---

## 2. Status

### Done

| Commit | Work |
|---|---|
| `2afe9ec`, `890c7ab`, `80a2520` | Phase 0: WIP preserved, test-harness fix (PowerShell 5.1 exit codes), `docs/AUDIT.md`, baseline captures and benchmarks |
| `48cf5a0` | Phase 1 plan (superseded by this file) |
| `1164360` | **Realistic humans.** 24 Microsoft Rocketbox avatars (MIT) with Quaternius Universal Animation Library clips (CC0) retargeted to the Bip01 skeleton. Native `LastBellHuman`: shared AnimationTree (locomotion blend space, jump/fall/land, upper-body tag and hurt, dance, death), head look, animation and shadow LOD by distance, trails, protection glow, ghost and camera fade. Catalog and profile v2 migration (retired v1 cosmetics refunded at full price), locker and shop rebuilt around avatars, portraits rendered from the real models. |
| `2e3d566` | **Photoreal lighting and surfaces.** Native `LastBellSky`: Poly Haven 2K HDRI sky per arena, sun direction and colour extracted from each HDRI (`tools/hdri_sun.gd`), AgX tonemapping, SSAO / SSIL / SSR / SDFGI / volumetric-fog quality tiers. Terrain uses a 21-layer ambientCG PBR array (albedo, normal, ORM) mapped in world space per block (`arena_pbr.gdshader`, `surface_materials.gd`). Toon pipeline removed (ink outlines, cel-shading, toy sky). Desktop-only quality profiles, FSR 2 temporal resolve. |

### Current numbers (RTX 4050 Laptop, 1280×720, default quality, 50 actors, frame cap off)

| Arena | FPS | Frame median (ms) | GPU median (ms) | Draw calls (median) | Boot to match |
|---|---:|---:|---:|---:|---:|
| Schoolyard | 85 | 11.5 | ~3.7 | 1,049 | 9.6 s |
| Stadium | 100 | 9.2 | 3.7 | 674 | 9.5 s |

Baseline was ~144 FPS (VSync cap), 2.3 ms GPU, 554–803 draw calls and 4.0 s boot. Boot time and draw calls have regressed and are tracked in section 6. Office and Prison have not been re-benchmarked yet.

### What still looks wrong

From the latest captures:
- Kenney low-poly trees and voxel-built tree canopies.
- Giant block letters (LAST / BELL).
- Primitive playground props (slide, swings, tunnel, hoops, banners).
- KayKit low-poly cars and furniture, box "trim" and box fans.
- Building shells that are bare textured cubes with no doors, frames, roof edges or façade detail.
- The stadium crowd, which is blocky.
- Floating "IT" text labels, which read as debug UI.

---

## 3. Art direction

**Photoreal, grounded and readable.** The world is a believable, slightly stylised real place: scanned materials, physically based lighting, real-scale architecture. Gameplay signals stay clean and saturated on top of a naturally coloured world.

### Rules

1. **Scale.** 1 voxel = 1 m.
   - Humans are 1.64–1.71 m. The capsule is 0.32 m radius, 1.85 m tall.
   - Doors are 2×3 m and storeys 4 m.
   - Every imported model is normalised to real metres on import, never scaled by eye.
2. **Materials.** PBR only (albedo, normal, roughness/ORM, metal).
   - No vertex-colour-only surfaces on anything larger than 0.5 m.
   - Texel density ≥ 256 px/m for anything within 10 m of the camera.
   - Every surface gets a roughness floor (glossy scans read as wet plastic at gameplay scale).
3. **Lighting.** The HDRI sky provides background, ambient and reflections. A single shadow-casting sun is aligned to the HDRI sun.
   - Practical lights (floodlights, searchlights, interior lamps) are omni/spot lights without shadows below Ultra.
   - Reflection probes are baked into interiors (school corridor, HQ atrium, cell blocks, stadium tunnels).
4. **Readability over realism.**
   - Each arena keeps one landmark visible from everywhere, and the bell lives on it.
   - Gameplay colours are reserved and never used for environment paint: IT `#ff5a6e`, safe `#3ddc84`, checkpoint `#4ee6ff`, bell/reward `#ffc93c`, danger `#ff3d3d`.
   - Characters get a subtle screen-space rim when occluded (silhouette through walls for IT and nearby runners), replacing the old ink outline.
5. **No primitives.** Every visible mesh comes from a scanned or modelled asset, or from the native mesher with PBR materials. Gameplay indicators (rings, beams, bubbles) are shader effects, not grey primitives.

### Per-arena look

| Arena | HDRI (Poly Haven, CC0) | Time and mood | Key materials |
|---|---|---|---|
| Schoolyard | `kloofendal_48d_partly_cloudy_puresky` | Late morning, warm and friendly | Red brick, cobble and paving, painted wood, school-court rubber, lawn |
| Office Park | `qwantani_puresky` | Noon, crisp and glassy | Concrete, glass curtain wall, marble plaza, asphalt and road paint, steel |
| Iron Gate Prison | `industrial_sunset_puresky` | Golden hour, dusty and high contrast | Weathered brick, concrete, corrugated steel, bars, gravel yard |
| Last Bell Stadium | `qwantani_dusk_2_puresky` | Dusk into a night match, floodlit | Turf, running-track rubber, plastic seats, steel truss, concrete concourse |

---

## 4. Asset plan

Sources are limited to CC0, CC-BY, OFL or MIT. NC, ND and unclear licenses are excluded. The preferred sources are **Poly Haven** (CC0 scanned models, HDRIs and textures) and **ambientCG** (CC0 materials). Kenney and KayKit low-poly assets are **removed** from the visible game as each replacement lands.

### 4.1 Pipeline

1. **Fetch.** A new `tools/fetch_polyhaven.py` uses `https://api.polyhaven.com/files/<id>` and downloads the glTF at 1K (2K for hero pieces) into `assets/external/polyhaven/<id>/` (gitignored). It records the asset id, author and URL.
2. **Curate.** `tools/build_asset_library.py` is extended to:
   - Copy the chosen models into `assets/game/<family>/<id>/`.
   - Convert textures to JPG (albedo, ORM) and PNG/JPG (normal).
   - Write `.import` files with VRAM compression and mipmaps.
3. **Bake.** A headless bake (`tools/bake_props.gd`) converts each glTF to:
   - a `.scn` with real-metre scale and a bottom-centre pivot;
   - generated LOD meshes;
   - a box or convex shape for visual bounds only. Gameplay collision stays voxel.
4. **Lock.** Add rules to `tools/verify_asset_manifest.py` (author, URL, SPDX, license file). The manifest fails on any unmatched file.
5. **Credit.** `CREDITS.md` is generated from the manifest: one row per asset with author, source URL and license.

### 4.2 Already shipped

| Family | Assets | License |
|---|---|---|
| Characters | 24 Microsoft Rocketbox avatars | MIT |
| Animation | Quaternius Universal Animation Library (13 clips retargeted) | CC0 |
| Surfaces | ambientCG: Grass004, Grass001, Ground037, Ground054, Rock051, PavingStones150, PavingStones138, WoodFloor043, Bark012, Gravel043, Bricks097, PaintedMetal004, PaintedPlaster017, Concrete034, Asphalt033, Carpet016, Marble012, Metal012, Tiles139, Plastic010, Rubber004 | CC0 |
| Skies | Poly Haven HDRIs (4, 2K) | CC0 |
| Fonts | Fredoka (Google Fonts) | OFL 1.1 |
| Audio | Kenney Impact Sounds (2 samples) and the procedural synth in `native/src/audio.cpp` | CC0 / original |

### 4.3 To acquire (Poly Haven models, CC0)

| Family | Models | Used in |
|---|---|---|
| Façade and building | `modular_urban_apartments_facade`, `modular_factory_facade`, `rollershutter_door`, `rollershutter_window_01`–`03`, `modular_metal_gutter`, `modular_fire_escape`, `modular_airduct_*`, `modular_industrial_pipes_01`, `exterior_aircon_unit`, `security_camera_01`/`02`, `security_light` | All building walls and roofs (section 5.1) |
| Street and urban | `street_lamp_01`/`02`, `modular_electricity_poles`, `fire_hydrant`, `concrete_road_barrier`, `concrete_road_barrier_02`, `utility_box_01`/`02`, `power_box_01`, `metal_trash_can`, `trashbag`, `modular_street_seating`, `modular_chainlink_fence`, `covered_car`, `old_tyre`, `WetFloorSign_01` | Office, Prison, Stadium parking, bus loop |
| Containers and cover | `Barrel_01`/`02`, `cardboard_box_01`, `wooden_crate_01`/`02`, `plastic_crate_01`–`03` | Cover every ~20 m on long lanes, prison yard, warehouse |
| School and office interiors | `SchoolChair_01`, `SchoolDesk_01`, `standing_chalkboard_01`, `metal_office_desk`, `wooden_picnic_table`, `painted_wooden_bench`, `potted_plant_01`/`02`/`04`, `planter_box_01`–`03` | School classrooms, HQ floors, cafe, gardens |
| Nature | `fir_tree_01`, `pine_tree_01`, `jacaranda_tree`, `island_tree_01`–`03`, `tree_small_02`, `shrub_01`–`04`, `grass_medium_01`/`02`, `boulder_01`, `rock_07`, `rock_09` | Replaces all Kenney trees and voxel canopies, plus ground cover |

Each id is checked against the Poly Haven API before download. A missing id is replaced with the closest CC0 alternative and noted in `CREDITS.md`.

### 4.4 Gaps Poly Haven does not cover

Each gap is searched for in this order: Poly Haven → ambientCG → Quaternius → Kenney (only if it can be re-textured to match) → OpenGameArt / itch.io / Sketchfab (CC0 or CC-BY only, with the license page saved).

| Need | Plan |
|---|---|
| Playground set (slide, swings, climbing frame) | CC0/CC-BY scanned or realistic models. Fallback: the native mesher builds them from metal-tube and plastic PBR profiles (swept tubes, not boxes). |
| Basketball hoop and backboard, football goals, corner flags | Same search. Fallback: tube sweeps with net cloth (alpha-scissor PBR). |
| Stadium seats, crowd | Seats: a single modelled seat instanced by MultiMesh along the voxel tiers. Crowd: Rocketbox avatars at the lowest LOD, animated with a 2–4 frame vertex-animation texture baked offline, impostors beyond 60 m. |
| Floodlight masts, scoreboard frame | Steel truss assembled from `modular_*` pieces and PBR metal. The scoreboard face is an emissive screen material showing live match data. |
| Prison bars, razor wire, guard tower details | Bars: instanced steel cylinders (PBR). Wire: an alpha-scissor strip with a CC0 texture. |
| Vehicles (school bus, sedans, police car) | CC0/CC-BY realistic vehicles. Fallback: `covered_car` (Poly Haven) for parked cars. |
| Signage (school name, LAST BELL INC., IRON GATE PRISON, RING IT!) | Kept as emissive or painted text decals on PBR sign boards (Fredoka). The giant block letters are removed (section 5). |

### 4.5 Audio (Phase 4)

| Need | Source | License |
|---|---|---|
| Footsteps per surface (grass, concrete, wood, metal, rubber), landing, jump, cloth | Kenney Impact Sounds, Kenney RPG Audio (staged). Freesound CC0 only, for surfaces Kenney lacks. | CC0 |
| Tag hit (layered: impact + whoosh + crowd reaction), hurt, elimination | Kenney Impact Sounds + synthesized layer | CC0 / original |
| UI navigate, confirm, back, error, purchase, box reveal | Kenney Interface Sounds, UI Audio | CC0 |
| Stingers: round start, bell, eliminated, victory, defeat | Kenney Music Jingles | CC0 |
| Ambience per arena (schoolyard birds and kids, city traffic, prison wind and fences, stadium crowd bed) | Freesound CC0 loops, mixed through the existing tension-reactive music system | CC0 |
| Music | Keep the procedural 4-stem match track and menu track | Original |

The footstep surface comes from the block id under the actor, so it is deterministic and network-safe.

### 4.6 Budgets for imported assets

- Hero props ≤ 15k triangles at LOD0. Repeated props ≤ 5k. Trees ≤ 25k at LOD0 with ≥ 3 LODs plus a 2-sided impostor beyond the tree distance.
- Textures: 1K by default, 2K for hero façade pieces and the landmark. BC7/BC5 VRAM compression with mipmaps.
- Every repeated mesh is drawn through one `MultiMeshInstance3D` per mesh per arena chunk, with visibility ranges set by the quality profile.

---

## 5. Arenas, structures and layout (Phase 3)

### 5.1 Native world rendering

New native classes, each replacing a GDScript or toy-era path:

| Class | Responsibility | Replaces |
|---|---|---|
| `LastBellArenaMesher` | Greedy-merged faces per block material, world-space UVs, proper tangents, bevelled exposed edges (2–4 cm chamfer strip with a curvature-darkening vertex term), and contact occlusion. Output is chunked to 16×16 m columns for frustum culling. | `build_asset_mesh` (12-tri cubes from KayKit models) |
| `LastBellFacades` | Scans the grid for building walls and roofs, then places façade modules: window and door frames at openings, gutters and downpipes on roof edges, roller shutters on garage openings, AC units, fire escapes and pipes on long blank walls, and parapet caps. Placement is deterministic per arena seed and emitted as MultiMesh batches. | Box trim and box fans in `arena_dressing.gd` |
| `LastBellScatter` | Poisson-disc placement of trees, shrubs, grass clumps, rocks and street props on valid support blocks. Respects lanes, spawn pads and checkpoint clearances. GPU-instanced with distance fade and wind sway in the foliage shader. | `forest_art.gd`, the Kenney nature scatter |
| `LastBellDecals` | Projected PBR decals: road and court markings, stains, puddles (Ice Floor bell), cracks, leaf litter, graffiti on prison walls. | Painted voxel lines, `TAG ZONE` floor text |
| `LastBellProbes` | Places and bakes `ReflectionProbe`s for interiors and a coarse `VoxelGI` or SDFGI configuration per arena. | Nothing (new) |

Collision boxes, navigation and cell data are untouched. `graphics_integration` continues to assert "authoritative cells/collision unchanged".

### 5.2 Removals (no primitives)

- Giant LAST / BELL block letters (Schoolyard). The arena name moves to a real sign on the school façade, plus a painted mural on the court.
- Primitive slide, swings, tunnel, hoops, banners, box trim, box fans, sphere clouds.
- Voxel tree canopies (the `trees` cells keep their collision trunks; canopies become scanned trees from the scatter).
- KayKit furniture and cars, and Kenney nature.
- Floating "IT" text above IT players. Replaced by a red ground ring plus a red rim light on the character, and an off-screen arrow on the HUD.

### 5.3 Universal layout rules

1. **Spawn fairness.**
   - 8–12 authored spawn pads per arena.
   - Each pad is 3×3 m open, with ≥ 3 exits and ≥ 3 m headroom.
   - No runner spawns within 12 m of an IT.
   - New-player protection: never IT in your first two matches, and never IT two rounds in a row.
2. **Flow.**
   - A central hub with 3–4 lanes.
   - Each lane has a ground route plus an elevated route with ≥ 2 access points (stairs, ramps, jump chains), so elevation never dead-ends.
3. **Chokepoints.** Doors and corridors are 2–3 m wide. Every interior has ≥ 2 exits on different sides.
4. **Sightlines.** The landmark is visible from every pad. Long lanes are broken every ~20 m by 1–2 m cover (benches, cars, crates).
5. **Risk and reward.** High-value checkpoints are exposed or elevated with one fast exit. Safe checkpoints are worth less. Pickups cluster near chokepoints.
6. **No dead zones.**
   - Every walkable top surface of ≥ 4 cells is reachable from a pad with standard movement (step 1, jump 1).
   - Every reachable cell is on the bot navigation graph.
   - No walkable cell is more than 25 m from a lane, checkpoint or pickup.
7. **Realistic movement.** Stairs use 1 m voxel steps, visually dressed as real stair flights (0.25 m risers via the mesher) over the 1 m collision steps, with ramps where the gait needs it. Railings go on every drop over 2 m.

### 5.4 Per-arena layout and dressing

**Schoolyard (landmark: bell tower)**
- Hub: the basketball court and fountain plaza (painted court decals, a real hoop pair).
- Lanes:
  - North: school corridor, an indoor shortcut with front and back doors, real classrooms (desks, chairs, chalkboards), lockers.
  - East: playground (slide tower, swings, climbing frame, sandbox) with cover.
  - South: bus loop, an open sprint lane, a parked school bus as cover.
  - West: gardens and bleacher terraces (planters, picnic tables, benches, jacaranda trees).
- Elevated: the school roof via the outside stair plus a new rear stair, and the slide tower.
- Risk/reward: the bell-tower balcony checkpoint.
- Pads: 10, in a ring at 18–40 m from the hub. Each outer district gets two connector paths.
- Façades: brick with window frames, a roof parapet and gutters, entrance canopy, school sign, security cameras.

**Office Park (landmark: HQ antenna and helipad)**
- Hub: the marble plaza with planters and seating.
- Lanes:
  - HQ atrium: through-building with 4 doors and a glass curtain wall. Floors with office desks.
  - Parking garage: two decks and ramps, parked and covered cars, barriers.
  - Cafe and amphitheatre: tables and umbrellas, cover-rich.
  - Warehouse and solar farm: roller-shutter doors, crates and pallets, an open lane.
- Elevated: helipad via the garage ramp and HQ stairs.
- Risk/reward: the helipad checkpoint.
- Façades: glass and steel mullions, rooftop AC units and ducts, street lamps, hydrants, utility boxes. The skyline uses Poly Haven apartment façades on distant blocks (visual only, outside the ring).

**Iron Gate Prison (landmark: control tower)**
- Hub: the yard court (gravel, basketball half-court, weights bench).
- Lanes:
  - Cell blocks A and B: two-tier atria with catwalks and 4 exits each, steel bars, bunks.
  - Mess hall and laundry: tables, crates, barrels.
  - Greenhouse and garden.
- Elevated: the wall walk, reachable at all 4 guard towers.
- Risk/reward: the control tower checkpoint.
- Dressing: razor wire, searchlights (practical spot lights), chain-link fences, factory façade modules, pipes and ducts, security lights, drains.

**Last Bell Stadium (landmark: scoreboard)**
- Hub: the pitch centre circle (turf with mowing stripes and decal lines).
- Lanes: 4 tunnels connecting the pitch to the concourse. Concourse kiosks and bins.
- Elevated: the stands, as tiered terraces with aisle stairs every 12 m and instanced seats.
- Risk/reward: the scoreboard gantry and trophy plinth.
- Outside parking connects back through 2 gates per side.
- Lighting: 4 floodlight masts as the dominant light at dusk, the HDRI sky dimmed, emissive scoreboard showing live ALIVE / BELLS counts, animated crowd (section 4.4).

### 5.5 Verification

New suite `tests/arena_reachability.gd`, added to `verify_graphics.ps1`. For each arena it:
- Flood-fills walkable cells from the spawn pads.
- Reports unreachable walkable regions, unreachable checkpoints, and pads that fail the exit/headroom rule.
- Reports reachable cells missing from bot navigation.
- Checks that spawns keep ≥ 12 m from IT over 100 seeded starts.
- Detects coplanar overlapping decorative surfaces (z-fighting) and props intersecting walkable volumes (a visual prop must never block a walkable cell).

Also:
- `asset_geometry`, `arena_surface_checks`, `arena_dressing_checks`, `arena_lifecycle` and the network host/client suites stay green after every map edit.
- After each arena lands: 4-angle captures at 1600×900 on Ultra and Low, saved to `.audit/graphics/after/`, and visually reviewed for floating props, stretched UVs, seams and lighting leaks.

---

## 6. Performance budget (desktop)

The reference machine is the only available GPU: an RTX 4050 Laptop with an i7-13650HX. It stands in for a GTX 1660 / RX 5600 class desktop. Budgets are frame-time numbers measured with VSync off. Mid-range hardware itself is unverified and will be stated as such in the final report.

| Metric | Low | Medium (default) | High | Ultra |
|---|---|---|---|---|
| Target, 1920×1080 | 60 FPS on integrated-class GPU | 60 FPS locked | 60 FPS locked | 60 FPS on the reference GPU |
| GPU median on reference GPU, 1080p | ≤ 3 ms | ≤ 6 ms | ≤ 9 ms | ≤ 14 ms |
| Frame p99, 1080p | ≤ 16.6 ms | ≤ 16.6 ms | ≤ 16.6 ms | ≤ 20 ms |

| Metric | Budget | Current |
|---|---|---|
| CPU tick (50 actors), p95 | ≤ 7 ms | 6.2–6.6 ms |
| Draw calls, median | ≤ 1,000 (MultiMesh and chunk merging) | 674–1,049 |
| VRAM at High, 1080p | ≤ 2 GiB | to measure |
| Static memory | ≤ 900 MiB | to measure |
| Boot to playable match | ≤ 5 s (after the first-run shader cache) | 9.5 s |
| Arena switch | ≤ 2 s | to measure |
| Windows build size | ≤ 500 MB | to measure (148 MB before realistic assets) |

### Planned work to meet it

1. **Boot regression (9.5 s).**
   - Profile the stages (`arena_timings` in the bench JSON).
   - Load HDRIs and surface arrays on a worker thread during the menu.
   - Precompile pipelines with the shader baker / pipeline cache at first run, behind the loading screen.
   - Load avatar scenes lazily (only the 50 used looks).
2. **Draw calls.** Chunked terrain (one surface per chunk, all blocks in one material through the array), MultiMesh for every repeated prop, and merged façade batches per chunk.
3. **Characters.** The existing animation divisor and shadow LOD, plus mesh LODs for distant avatars, impostors beyond 80 m, and a hard cap of 50 animated skeletons.
4. **GPU.**
   - SDFGI and volumetric fog on Ultra only.
   - SSIL and SSR from High.
   - FSR 2 render scale per tier: 0.8 / 0.9 / 1.0 / 1.0.
   - Shadow atlas: 2K / 4K / 4K / 8K.
5. **Measurement.** `--benchmark` on all four arenas at 1280×720 and 1920×1080 for every tier. Results go to `docs/audit/after/`, compared against `docs/audit/baseline/`.

---

## 7. Native C++ migration

The rule: anything that runs per frame, per actor or per cell is C++. Content tooling, menus and one-shot setup stay in GDScript where they are not hot.

| Area | Current | Target |
|---|---|---|
| Characters | `LastBellHuman` (native) | Done. Add mesh LOD and impostor switch, footstep events with surface id. |
| Sky, lighting, post | `LastBellSky` (native) | Done. Add practical-light manager (floodlights, searchlights) and the Darkness bell grade. |
| Terrain meshing | `build_asset_mesh` (native, cube templates) | `LastBellArenaMesher` (5.1) |
| Façades, scatter, decals, probes | GDScript (`arena_dressing.gd`, `forest_art.gd`, `prop_assets.gd`, `imported_interiors.gd`) | `LastBellFacades`, `LastBellScatter`, `LastBellDecals`, `LastBellProbes` |
| Gameplay props (bell, checkpoints, pickups, rings) | `arena_props.gd` with inline shaders | `LastBellArenaProps` (native) with shared shader resources |
| Simulation, bots, navigation, FX pool, audio | Native (`simulation_fast`, `bot_fast`, `navigation_fast`, `fx_pool`, `audio`) | Keep. Add hit-feel hooks (hitstop, flash) in `simulation_fast`. |
| Camera | Compiled spec `camera_rig.gd` | Hand-written `LastBellCameraRig`: collision-aware boom, shake intensity curve, reduce-motion path. |
| HUD | Compiled spec `hud.gd` | Keep compiled. Add captions, hit-direction indicator, off-screen IT arrows. |
| Game loop glue, menus, settings, profile | GDScript | Keep (not hot). |

Codegen (`tools/native_codegen.py`) stays for the gameplay spec. Every hand-written class registers in `native/src/register.cpp`, is listed in `native/CMakeLists.txt`, and adds its engine classes to `native/build_profile.json`.

---

## 8. Gameplay feel (Phase 4)

The core mechanic is unchanged. These are presentation and onboarding only.

1. **Hit feel.**
   - Hitstop: 60 ms on a tag, 90 ms on an elimination. Local player only; never alters simulation time on the network.
   - Target flash and rim pulse, plus the existing `hurt()` upper-body reaction.
   - Directional hit indicator on the HUD.
   - Camera shake scaled by the Shake Intensity setting.
2. **Movement feel.**
   - Footsteps by surface, and landing using the existing unused `step` / `land` cues plus samples.
   - Dust puffs on landing and sprint start.
   - Jump-start and roll animations on the native character.
   - Keep the existing coyote time (actor spec); add jump buffering if absent, without changing the jump arc.
3. **Bell moments.**
   - A 3-second warning (audio + caption + HUD pulse).
   - A camera nudge toward the landmark for 0.4 s (reduce-motion: none).
   - A modifier title card with an icon.
   - Darkness bell: sun dimming via `LastBellSky.set_mood`, with flashlights on actors.
4. **Clarity of IT.** Ground ring, rim light and off-screen arrows replace the floating text. The IT timer is shown on the HUD with a heartbeat when IT is within 10 m.
5. **Results.** The winner plays the `celebrate()` dance on a podium shot. Eliminated players use the death clip, then ghost mode.
6. **Onboarding.**
   - A skippable 90-second tutorial in the Schoolyard against 5 scripted bots: move and sprint, tag and pass IT, checkpoints, a bell ring, a power.
   - First-match hints, contextual and dismissible, shown once each.
   - New-player IT protection (5.3).
7. **Balance pass.**
   - Bot difficulty ramp by player rank.
   - IT timer and bell interval tuned from 20 seeded bot matches per arena, logged to `.audit/balance/`.
   - Checkpoint values rebalanced per the risk/reward placement.
8. **Accessibility in gameplay.** Box-reveal white flash gated by Reduce Flashes (`box_reveal.gd:119`). All full-screen flashes and vignettes are capped and respect the setting.

**Gate:** gameplay suites, a new `tests/tutorial_flow.gd`, hit-feel visual captures, and the 20-match bot balance log.

---

## 9. UI and production (Phase 5)

### 9.1 Design system

- `UiKit` is the single source of tokens (native spec plus facade mirror).
- Colours: surface, panel, raised, ink, text, muted, focus, plus the gameplay colours with colour-blind variants.
- Type scale 12 / 14 / 16 / 20 / 24 / 32 / 48 / 72 (Fredoka 500/600/700).
- Spacing 4 / 8 / 12 / 16 / 24 / 32 / 48. Radius 8 / 14 / 22.
- Motion 120 / 200 / 320 ms ease-out, scaled to 0 by Reduce Motion.
- Menus get a realistic backdrop: the current arena rendered live behind a blurred panel, with the player's avatar idling in the locker and shop.

### 9.2 Screens

| Screen | Work |
|---|---|
| Boot and loading | Progress by stage, tips, and a recoverable error state (retry, back to menu) |
| Home, Play, Lobby | Initial focus, glyphs for the last-used device |
| Shop, Locker, Ranks, Missions, Standings | Initial focus, focus wrapping on tabs and grids, `ui_cancel` and pad B for back |
| Settings | Tabs: Graphics, Display, Controls, Audio, Accessibility, Game. Remove the stale "B pass" note. |
| HUD | Captions, hit direction, IT arrows, bell warning, colour-blind safe icons |
| Pause, Results | Already focus-correct. Add the podium shot. |
| Tutorial | New (section 8) |
| Credits | New. Generated from `CREDITS.md`, scrollable by pad. |
| Error dialog | New. Load failure, network failure, save failure, each with a clear action. |

### 9.3 Settings additions

- **Graphics:** quality preset (Low / Medium / High / Ultra) with per-feature overrides (shadows, SSAO, SSIL, SSR, GI, volumetric fog), render scale, FSR 2 sharpness, FPS limit.
- **Display:** window mode (windowed / borderless / fullscreen), monitor, VSync, UI scale 80–140 %, field of view 60–100.
- **Controls:** keyboard, mouse and **gamepad** rebinding, a pad binding for `bell` (practice), mouse sensitivity and invert, stick deadzone.
- **Audio:** master, music, SFX, UI, ambience volumes. Captions on/off.
- **Accessibility:**
  - Colour-blind mode (protanopia, deuteranopia, tritanopia), remapping the gameplay palette and adding shape cues.
  - Shake intensity 0–100 %, Reduce Flashes, Reduce Motion.
  - Captions for audio-only cues.
  - High-contrast HUD, hold-to-toggle sprint.
- The settings file is versioned, with migration.

### 9.4 Persistence and robustness

- Profile and settings saves are atomic: write `.tmp`, flush, rename. On load, recover from `.tmp` or a `.bak` if the main file is corrupt.
- Version migration tests for profile (v1→v2 done) and settings (v0→v1).
- Leak-free exit: free pooled resources, clear static caches (`LastBellHuman.clear_cache`, `Surfaces.clear_cache`), so no ObjectDB / RID warnings remain.
- Logging: a rotating `user://logs/last_bell.log` with the session and adapter in the header.

### 9.5 Release configuration

- Exclude `addons/godot_ai`, the `_mcp_game_helper` autoload, `tests/` and `tools/*.gd` from the export preset.
- Build the native DLL as `template_release`. Set `file_version`, `product_version`, company and description in the Windows preset. Add an application icon.
- Remove the Android preset and Android build target, per the desktop-only decision.
- Add a Linux x86_64 preset if the native build succeeds with the same toolchain; otherwise document it as a manual step.
- Docs:
  - `README.md`: what the game is, requirements, run from the editor, build native, run tests, export.
  - `LICENSE`: code license, chosen by the owner, defaulting to all-rights-reserved until confirmed.
  - `CREDITS.md`: every asset, author, URL and license.

**Gate:** UI visual suites at 1280×720, 1920×1080, 2560×1440, 2560×1080 (21:9) and 1024×768 (4:3); keyboard-only and pad-only walkthrough tests of every screen; save-corruption recovery tests; a release export run with zero console output at warning level or above.

---

## 10. Dead-code and asset removal (Phase 6)

1. **Inventory.**
   - Grep every `preload` / `load` path, `class_name` and constant.
   - A headless script loads every resource and collects `ResourceLoader.get_dependencies`, listing every `res://` file not referenced by a scene, script, `project.godot`, export preset, test or tool.
2. **Known candidates:**
   - Root `extension_api.json` and `assets/baked/*.scn`.
   - `voxel_textures.gd` paint functions and `extra_tiles.gd` helpers.
   - Unused `game.gd` constants (`Tex`, `Materials`, `BotBrain`) and the `cloth_tex` parameter path.
   - Non-compiled duplicates in `native/spec/game.gd`.
   - The `dynamic_resolution` setting.
   - Mobile code: `Settings.is_mobile()`, touch-only branches that no desktop feature uses, the phone UI suite, the Android export and build target.
   - `LastBellTextures.stylize` and the toon material path in `native/src/textures.cpp`.
   - KayKit and Kenney models, caches and license files once every use is replaced, plus their `verify_asset_manifest.py` rules.
   - `asset_surfaces.gd` cube templates once `LastBellArenaMesher` lands.
   - One-shot tools: `tools/install_native_facades.py`, `.godot/upgrade_main.py`.
   - The unused audio cue `tick` (wired or deleted).
3. **Rule.** Nothing is deleted without a zero-reference grep plus a green build and all suites afterwards. Each removal is listed in the commit message.

---

## 11. Phase order and gates

| Step | Deliverable | Gate | Commit |
|---|---|---|---|
| 2a | Plan revision (this file) | Review | `docs: realistic desktop release plan` |
| 2b | Poly Haven fetch and bake pipeline, first model families (nature, street, containers), manifest rules, `CREDITS.md` generator | `asset_library_check`, `verify_asset_manifest.py`, contact sheet of all baked models | one |
| 3a | `LastBellArenaMesher` (merged faces, bevels, chunking) | Collision/nav unchanged, surface suites, draw calls ≤ 1,000 | one |
| 3b | `LastBellScatter` + scanned trees and foliage; removal of Kenney nature and voxel canopies | Dressing suites, captures, benchmark | one |
| 3c | `LastBellFacades` + façade modules; removal of box trim and fans | Captures of all building walls | one |
| 3d | Playground, sports, stadium seats, crowd, vehicles; removal of primitives, block letters, KayKit | No-primitive check (a test that fails on any visible `BoxMesh` / `CylinderMesh` / `TorusMesh` outside gameplay FX) | one |
| 3e | Spawn pads, layout fixes, `arena_reachability.gd`, decals, reflection probes | Reachability suite, all suites, per-arena captures and benchmark | one per arena if large |
| 4 | Gameplay feel, audio pass, tutorial, new-player protection, balance | Gameplay suites, tutorial test, balance log | one |
| 5 | UI tokens, settings, accessibility, rebinding, persistence, release config, README / LICENSE / CREDITS | UI suites at 5 resolutions, save tests, release export with zero console errors | one |
| 6 | Dead-code and asset removal | All suites plus export | one |
| Final | After-numbers for all arenas and tiers, export size, final report | Everything above | — |

The final report covers what changed per phase, assets and licenses, before/after performance, known issues and manual steps.

---

## 12. Risks and open decisions

| Risk / decision | Mitigation |
|---|---|
| Poly Haven lacks playground, sports and vehicle models | Search order in 4.4. The fallback is native procedural tube/profile geometry with PBR materials (never boxes). |
| Realistic assets grow the build (Rocketbox textures alone are ~99 MB) | VRAM-compressed imports, 1K default, texture sharing across avatars, budget ≤ 500 MB |
| Boot time regression | Threaded preload during the menu, pipeline precompile, lazy avatar loading (section 6) |
| Scanned props visually blocking walkable cells, or props that look solid but are not | Reachability suite checks prop volumes against walkable cells; solid-looking cover is placed only on solid voxels |
| Only one GPU available for measurement | Budgets set with headroom; mid-range claims stated as unverified |
| Game code license | Owner decision. Defaults to all-rights-reserved in `LICENSE` until confirmed. |
| Linux export | Attempted with the existing toolchain. Documented as a manual step if it fails. |
