# Performance investigation: the generated native dispatch runtime

## Architecture recap

Gameplay state and rules live in `native/spec/*.gd`. `tools/native_codegen.py` compiles those
specs into `native/src/generated/gameplay.cpp`, a `godot-cpp` extension whose classes
(`LastBellSimulation`, `LastBellActor`, …) back the thin `.gd` facades in `src/`. Hot methods are
additionally overridden by hand-written C++ in `native/src/simulation_fast.cpp`,
`bot_fast.cpp`, `navigation_fast.cpp`, `voxel_kernel.cpp`, `arena_art`/`minimap`/`camera` fast
paths, and any method named in the `fast` table in `tools/native_codegen.py`.

Generated code reads fields through `lastbell::get`/`set`, calls methods through
`lastbell::invoke`, applies operators through `lastbell::binary`, and calls builtins through
`lastbell::builtin`. Those helpers are therefore on the hot path of every frame.

## Root cause found: per-call `String` construction in the dispatch helpers

`native/src/runtime.cpp` decided what a generated call meant by *building a Godot `String`* and
comparing it:

```cpp
if(String(name)=="sin"){ ... }
if(type=="Vector3")builtin_type=Variant::VECTOR3;
```

`String(const char*)` allocates and copies, so every check allocated. A single `builtin("sqrt",…)`
call could allocate and compare **~45 `String`s** before matching, and `binary("+",…)` built a
`std::string` on every arithmetic operation (`operations.at(name)`), plus `String(name)=="is"`.

`sn(name)` had the same shape: a `std::unordered_map<std::string,StringName>` lookup, which
constructs and hashes a `std::string` on every field access.

Because the specs use `Vector3(...)`, `maxf`, `clampf`, `lerpf`, `sqrt`, `sin`, `atan2`, `absf`,
`Color(...)` and arithmetic constantly, this ran millions of times per second.

### Fixes

| Change | File |
| --- | --- |
| Name checks compare the literal with `strcmp` (`name_is`) instead of building a `String` | `runtime.cpp`, `tools/native_codegen.py` → `utilities.inc`, `builtin_types.inc`, `constants.inc` |
| `sn()` is keyed on the literal's pointer, so no `std::string` is built or hashed per lookup | `runtime.cpp` |
| `get()`/`set()` resolve the `StringName` once instead of 2–7 times per access | `runtime.cpp` |
| Operator lookup in `binary()` is cached by literal pointer | `runtime.cpp` |
| Call arguments use a stack buffer instead of two `std::vector` allocations per non-native call | `runtime.cpp` |
| `navigation.set_lava` is a native override instead of generated Variant dispatch | `navigation_fast.cpp`, `tools/native_codegen.py` |
| `AStar3D::reserve_space` before restoring the baked navigation graph | `navigation_bake.cpp` |

All of these are dispatch/representation changes. They compute the same values, so gameplay,
physics, AI, UI and visuals are unaffected. The generated `.inc` files were regenerated from
`tools/native_codegen.py`, so the optimizations survive regeneration.

## Measured results

Measured with `tests/perf_probe.gd` (new), which drives `scene._physics_process(1/60)` directly on
a fixed timestep and reports wall-clock cost per tick plus the native subsystem profile. Arena
`schoolyard`, mode `survival`, 50 players, 500 ticks after 120 warm-up ticks, headless, Linux
x86_64, single core. Three alternating runs of the pre-change and post-change library:

| Metric | Before (median) | After (median) | Change |
| --- | --- | --- | --- |
| Tick time, median | 3.81 ms | 2.45 ms | −35.6% |
| Tick time, mean | 4.56 ms | 3.15 ms | −31.0% |
| Tick time, p95 | 6.13 ms | 4.93 ms | −19.6% |
| Tick time, p99 | 16.89 ms | 15.61 ms | −7.6% |
| Simulation throughput | 262 ticks/s | 407 ticks/s | +55% |
| `FLOOR IS LAVA` toggle | 41.2 ms | 3.8 ms | −91% |
| `game._update_actor` | 41.9 µs / actor | 38.7 µs / actor | −8% |
| Arena navigation restore | ~520–565 ms | ~505–545 ms | (within noise) |

The rule toggle is a single-frame stall, so removing it matters more than its average cost: at
mobile frame rates a 41 ms freeze is a visible hitch every time the rule changes.

Ablation of the individual fixes showed the `String`-comparison change alone accounted for most of
the win (`hud.update` 393 → 178 µs/tick, `pickups.update` 266 → 161 µs/tick,
`game._update_props` 553 → 219 µs/tick on the same machine).

## Verification

* `tests/run_headless.gd`: **144 checks pass, `VERIFICATION_FAILURES=0`** (unit suites plus
  in-engine gameplay checks, all four arenas, snapshots, standings, minimap terrain).
* `tests/native_controls.gd`: **`CONTROLS_FAILURES=0`**.

## Limitations of this investigation

* **Mobile frame rate was not measured.** The target device is not available to this
  environment. The numbers above are desktop CPU measurements of the simulation only.
* **GPU work was not measured.** The suspected remaining bottleneck on mobile is rendering
  (full-screen ink-outline depth pass, glow chain, sky/background, shadow pass, 50 avatars and
  labels), not simulation. `tools/benchmark_ablate.gd` is the existing harness for attributing
  that on a device and should be run before claiming an FPS number.
* **Visual regression capture did not run.** This host has no display, no GPU and no Vulkan driver,
  so `tests/experience_visual.gd` / `tests/ui_visual.gd` could not execute. Nothing in this change
  touches scene content, materials, shaders or `.gd` presentation code, and the gameplay suite
  covers arena builds and HUD/minimap rebuilds.
* **`native/bin/*` are stale.** The tracked extension binaries are produced by
  `tools/build_native.ps1` (Windows host: MSVC/LLVM-MinGW for windows, NDK for `android.arm64`).
  They could not be rebuilt here, so run that script before exporting an APK.

## Part 2 — rendering pass (draw calls, materials, mesh building)

The simulation no longer pays the dispatch cost above, so the next budget on a phone is the
renderer: every `MeshInstance3D`/`MultiMeshInstance3D` surface is a draw call, and a mobile GPU
cares about draw-call count, material count and fill rate far more than a desktop one.

`tests/render_probe.gd` (headless) reports the scene census and the wall-clock cost of the
render-side updates, so every claim below is measured rather than estimated. Schoolyard,
50 players, quality 1, desktop CPU:

| Metric | Before | After | Change |
| --- | --- | --- | --- |
| Geometry instances (= draw calls; sum of surfaces) | 1250 | 827 | **−34%** |
| `ArenaDetails` (foliage) draw calls | 491 | 68 | **−86%** |
| `MultiMeshInstance3D` nodes in the scene | 496 | 73 | **−85%** |
| Unique materials in the scene | 365 | 130 | **−64%** |
| Scene nodes | 2391 | 1967 | −18% |
| Shadow casters | 629 | 597 | −5% |
| Foliage/scatter instances (visual content) | 68533 | 68533 | unchanged |
| Per-classmate avatar build | 3.16 ms | 0.99 ms | **−69%** |
| Avatar build for a 50-player match | ~158 ms | ~49 ms | −109 ms |
| Arena build: `details` stage | 98 ms | 67 ms | −31 ms |

### Issues found and fixed

1. **Foliage was bucketed into a MultiMesh per kind per 16 m cell.** `fast_arena_art__flush`
   (`native/src/art_fast.cpp`) emitted one `MultiMeshInstance3D` for every `(kind, x/16, z/16)`
   key, so 332 flowers drew as 94 nodes (≈3 instances each) and 6145 grass tufts as 99 nodes.
   Kinds are now grouped by kind, and only dense kinds are split, into 32 m buckets, so the whole
   arena's 68 533 scatter instances cost 68 draw calls. Instances, transforms, colours, meshes,
   materials and visibility ranges are untouched — only the container changes. The GDScript
   reference implementation in `native/spec/arena_art.gd` was updated to match.
2. **Every classmate allocated its own materials.** The avatar body built a
   `StandardMaterial3D` per rig (2) and the cosmetic mesher one per accessory mesh (up to 4),
   i.e. ~350 identical materials for a 50-player match. Both now share a per-variant cache
   (`native/spec/blocky_avatar.gd`, `src/characters/cosmetics.gd`). `set_protected` swaps this
   rig's material overrides to the protected variant instead of mutating shared materials.
3. **Box meshing ran in GDScript.** `cosmetics.gd` generated every accessory vertex with
   `BoxMesh.get_faces()` plus three Variant dispatches per vertex (`set_color`, `set_normal`,
   `add_vertex`), and the generated `_batch_parts` did the same for the 12 avatar body boxes —
   ~1300 dispatches per classmate. The vertex work moved to `native/src/mesh_kit.cpp`
   (`LastBellMeshKit`), which outputs the same triangles, flat face normals and per-triangle
   colours through packed arrays. `tests/cosmetics_parity.gd` compares the C++ output against the
   GDScript reference formula (vertex sets for a plain and a rotated box) and checks that every
   accessory box faces outward.
4. **Glow ran five blur passes on every device.** `Environment` glow levels 4 and 5 (the widest
   blur levels) are now skipped when the quality profile is at or below MEDIUM, which is what
   phones auto-select. Levels 1-3, the halo the eye actually reads, are unchanged; desktop HIGH
   and ULTRA keep all five.
5. **Anti-aliasing default.** `project.godot` shipped `msaa_3d=2`; the real value is chosen per
   quality in `Settings.quality_profile()` and applied to the viewport in `apply_quality()`, so
   the project default is now off instead of forcing 2× MSAA on load screens and any viewport
   created before the profile is applied. `renderer/rendering_method` was also pinned explicitly
   (`forward_plus` on desktop, `mobile` on phones); Godot's `rendering_method.mobile` default is
   already `mobile`, matching the `_forward_plus` gates the game already has for SMAA/FSR/SSAO/
   SSIL/SSR/volumetric fog, so this documents the intended device split instead of changing it.

### What is still untested

* **GPU milliseconds and on-device FPS are not measured.** This host has no GPU or display, so
  the census above is scene-graph data from the dummy renderer, not render timings. Run
  `tools/phone_check.py benchmark --harness ablate` (or `tools/benchmark_ablate.gd`) on the
  phone to attribute the frame and confirm the draw-call reduction.
* **The ink outline and sky are unchanged and remain the largest per-pixel costs** (full-screen
  depth/normal edge pass, background sky with two 5-octave fbm clouds). The ablation harness
  lists them as `no_ink_pass` and `no_sky_background`.

## Not yet done (candidate follow-ups)

1. **Shadow-pass culling.** `VoxelKernel::build_native_mesh` emits 26 frustum-cullable chunk
   meshes with `cast_shadows` off, plus one uncullable `TerrainShadow` mesh holding the whole
   terrain. Emitting the shadow geometry per chunk instead would let the shadow pass cull it. This
   trades draw calls for culled vertices, so it needs on-device measurement before being adopted.
2. **`PhysicsBody3D::test_move`** is reached through `Object::call("test_move", …)` in the ledge and
   curb handling because the trimmed `godot-cpp` build profile does not bind it. Adding it to
   `native/build_profile.json` and calling it directly would remove several Variant calls per
   grounded actor per tick.
3. **Environment writes every frame.** `SkyEnvironment.set_mood` re-applies fog colour, ambient
   energy and adjustment each frame; guarding no-op writes would trim RenderingServer churn.
4. **Per-tick dictionary data.** `pickups` and `arena_props` store entities as
   `Array[Dictionary]` read by string key. Moving those to native structs would cut the remaining
   per-tick cost most, but it changes the data model shared with the specs.
5. **Avatars are still ~10 draw calls each** (492 of the 827 in the schoolyard: seven articulated
   body parts, a distant-LOD mesh, two cosmetic meshes and a `Label3D` nameplate). Cutting that
   needs instancing the rig across players instead of one node tree per classmate — a renderer
   rewrite, not a tuning change.
6. **`ArenaProps` renders 200 static draw calls.** The set dressing built by each map script is a
   separate `MeshInstance3D` per prop. Merging the static ones into one mesh per material would
   remove most of them, but it has to leave the animated props (bell, swings, flags, hazard
   planes, item markers) alone.
7. **Minimap redraw.** `_draw_map` plus `_draw_overlay` cost ~2.8 ms per repaint at 20 Hz
   (~5% of a 60 Hz budget) in GDScript-visible draw commands even though the loops are already
   native. Only repainting when the player moves more than a pixel would remove most of it.
8. **The ink pass and the sky shader are the largest per-pixel costs.** A lower-octave cloud
   variant or a half-resolution ink pass are the obvious levers, but both change the look and
   need on-device measurement first.
