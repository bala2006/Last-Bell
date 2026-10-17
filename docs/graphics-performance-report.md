# Graphics performance and verification

Measured on 17 October 2026. The before build is `ccb65ee`, the old graphics foundation visible to the user; it is not a benchmark of remote `main`. The new build is the implementation submitted by this PR. All data below comes from current runs, not an earlier phone-performance anecdote.

## Configuration

Windows, 13th Gen Intel(R) Core(TM) i7-13650HX, NVIDIA GeForce RTX 4050 Laptop GPU, 23.7 GiB detected RAM; Microsoft Windows NT 10.0.26300.0. Godot 4.7.2 stable (`ed1daf0bf`), Forward+, 1280x720, Medium, render scale 0.85, FXAA, MSAA off. Survival mode uses 50 actors, seed 90210, a two-second settle, and five- or fifteen-second sampling. FPS cap is zero; VSync is unchanged. Every reported run finished with 50 actors alive. Native profiling is enabled in these benchmark runs.

The machine was not thermally isolated and its CPU/GPU clocks were not pinned. The first baseline on 16 October was 144.20 FPS; later unchanged-old-build runs varied substantially. The comparison below alternates the old and new source builds under the same current desktop conditions. Short samples and percentile differences should not be treated as statistical guarantees.

## Paired Schoolyard source runs

| Sample | Build | FPS | Frame median / p95 / p99 (ms) | GPU median / p95 (ms) | CPU tick mean / p95 (ms) | Median draws | Peak static memory (MiB) |
|---|---|---:|---|---|---|---:|---:|
| 5s | Before | 123.80 | 6.02 / 15.97 / 27.15 | 2.07 / 2.75 | 7.05 / 10.76 | 790 | 274.75 |
| 5s | After | 135.36 | 4.51 / 15.21 / 30.73 | 1.91 / 2.09 | 6.55 / 10.12 | 701 | 263.74 |
| 15s | Before | 83.66 | 9.77 / 37.78 / 69.58 | 2.16 / 4.02 | 9.21 / 27.77 | 818 | 276.03 |
| 15s | After | 85.74 | 9.52 / 38.58 / 71.88 | 1.91 / 3.81 | 9.19 / 27.70 | 721 | 264.75 |

In the short pair, average FPS increased 9.3%, median draws fell 11.3%, and static memory fell 11.0 MiB. Avatar pose updates averaged 5.649 us before and 2.237 us after the typed update. The longer pair remains CPU-limited and still has frame-time spikes; the change does not establish a locked 60 FPS frame budget.

## Actual exported Windows application

These runs launch `build/windows/LastBell.exe` with its packaged resources and copied native DLL, rather than running only the project source. The release template returns zero for the static-memory monitor, so release memory is recorded as unavailable rather than zero usage.

| Arena | Sample | FPS | Frame median / p95 / p99 (ms) | GPU median / p95 (ms) | Median draws |
|---|---:|---:|---|---|---:|
| schoolyard | 5s | 134.82 | 5.04 / 15.24 / 22.71 | 1.66 / 2.12 | 701 |
| office | 5s | 132.35 | 5.03 / 15.34 / 23.55 | 1.84 / 2.30 | 620 |
| prison | 5s | 115.98 | 7.06 / 19.62 / 30.32 | 2.02 / 2.45 | 595 |
| stadium | 5s | 137.93 | 4.63 / 15.18 / 19.15 | 1.83 / 2.60 | 567 |
| schoolyard | 15s | 98.30 | 7.80 / 32.64 / 56.58 | 1.83 / 3.49 | 726 |

## Identical-camera render census

The four cameras are defined in `tests/graphics_capture.gd`. Gameplay and camera updates are paused; the HUD is hidden. Draws, rendered objects, primitives and static memory are Godot frame monitors. Materials and visible mesh-node counts are a scene-wide census before frustum culling, excluding hidden LODs; these are not the same quantity as GPU rendered objects. MultiMesh instances are batched draws, so rendered objects may rise while draws fall.

| Arena | Draws before / after | Primitives before / after | Materials before / after | Visible mesh nodes before / after | Rendered objects before / after | Static MiB before / after |
|---|---:|---:|---:|---:|---:|---:|
| schoolyard | 340 / 218 | 544,424 / 184,546 | 111 / 72 | 361 / 324 | 340 / 348 | 272.7 / 261.7 |
| office | 178 / 170 | 477,252 / 206,316 | 71 / 56 | 300 / 344 | 178 / 207 | 277.1 / 269.3 |
| prison | 120 / 111 | 377,672 / 294,532 | 65 / 52 | 228 / 221 | 120 / 120 | 281.4 / 275.9 |
| stadium | 235 / 152 | 379,688 / 225,064 | 74 / 62 | 229 / 240 | 235 / 220 | 274.7 / 268.0 |

## Visual evidence

| Arena | Before | After |
|---|---|---|
| schoolyard | ![Before schoolyard](graphics/before/schoolyard.png) | ![After schoolyard](graphics/after/schoolyard.png) |
| office | ![Before office](graphics/before/office.png) | ![After office](graphics/after/office.png) |
| prison | ![Before prison](graphics/before/prison.png) | ![After prison](graphics/after/prison.png) |
| stadium | ![Before stadium](graphics/before/stadium.png) | ![After stadium](graphics/after/stadium.png) |

![Imported character poses and powers](graphics/after/characters.png)

![Desktop gameplay](graphics/after/gameplay-desktop.png)

![Touch layout simulated on Windows](graphics/after/gameplay-touch-simulated.png)

Early outline candidates, captured before the complete terrain/character replacement: [strong internal ink](graphics/style-crisp.png), [reduced internal ink](graphics/style-soft.png). The reduced internal edge treatment was selected; the final four-arena images above show the implemented art.

## Executed verification

All twelve suites passed with exit code zero: `asset_library_check`, `asset_geometry`, `graphics_integration`, `imported_characters`, `avatar_animation_parity`, `arena_lifecycle`, `fx_pool`, `run_headless`, `native_controls`, `cosmetics_parity`, `network_host_run`, `native_export`.

The checks cover all arena resources, source-node transforms/color retention, single-surface/shared geometry, no runtime texture readback, byte-identical authoritative arena cells, collision-shape counts, no new decorative colliders, seven character variants and all catalog skin/hair combinations, distant hat colors, native/spec animation parity, bounded particles, licensed audio cues, movement/tag/power behavior, cosmetics, LAN host/client/rematch behavior, packed-scene serialization, and repeated arena transitions.

Three complete arena cycles retained the same world/prop node counts (Schoolyard 342, Office 302, Prison 254, Stadium 258). Static memory grew only 0.017 MiB between the last two warmed cycles. This is evidence of bounded transitions in that scenario, not proof that every resource is released on process shutdown.

The existing experience verification also passed `experience_visual`, `ui_visual`, and `ui_visual_phone`, including desktop and 1600x740 phone-aspect layouts. These are Windows render/input checks. They do not establish touchscreen hardware behavior or mobile FPS.

Both native libraries compiled. Native generation was repeated without changing output bytes or modification times. Static mesh/palette baking was repeated with identical manifest hashes. The rendered gallery and each exported benchmark exited normally after fixing the native singleton-binding lifetime issue.

## Android package verification

The signed Debug APK is 42,215,668 bytes. Packaged manifest: `com.lastbell.game`, versionCode 2, versionName 1.1.0, minSdk 24, targetSdk 36. The packaged ARM64 library hash matches the rebuilt `.so`; all 38 baked meshes and the exact character palette are present. No old terrain textures, baked visual `.scn` files, or raw staging entries are present. APK SHA-256: `2b3fd71cf545b66c9a9006931aa8c39b85588a5b733c5abb7c694d261dc7b46e`.

`adb devices -l` returned no devices. No APK installation, phone launch, Android FPS, battery, thermal, or actual touch-device result is claimed. The 30/60 FPS Android targets remain unverified. `aapt2` emits a themed-icon template-reference warning; the normal adaptive `icon.xml` is present. Launcher behavior on hardware remains unverified.

## Remaining limits

- Both old and new processes emit exit-only texture/font/ObjectDB/resource warnings. The task fixed two reproduced shutdown crashes; it does not claim a zero-leak shutdown. No script, shader-compilation, native-call, missing game asset, or import failure remained in the passing checks.
- Longer active matches still show CPU/navigation frame-time spikes. The reduced geometry, material and draw counts improve rendering cost, but they do not prove consistently paced 60 FPS or any mobile-device target.
- Loading measurements are single-run wall-clock values in `graphics/measurements.json`; import warmth and desktop scheduling were not controlled enough to claim a loading-speed guarantee.
- Kenney source clips were inspected but native visual poses drive the object pivots. Quaternius skeletal animations were not retargeted or shipped.

Full machine-readable metrics, exact artifact hashes, configuration and validation verdicts: [measurements.json](graphics/measurements.json). Raw logs and exploratory runs remain local under `.audit/graphics/` and are not committed.

The primary Windows checkout was switched to this implementation after preserving local settings in a recovery stash. Its arena/character/animation checks and copied build hashes passed. The switch exposed Git line-ending conversion of source GLTF and palette JSON; runtime assets now retain exact bytes through `.gitattributes`, and every indexed asset blob was checked against its manifest hash. Old editor UID/filesystem caches were backed up and refreshed; a subsequent editor import completed without the initial stale-cache MD5 warnings.
