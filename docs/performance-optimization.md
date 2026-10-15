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
