# Last Bell — Graphics Overhaul

Art direction, asset integration rules, and the rendering budget that governs both.
Companion to `docs/asset-manifest.md` (provenance/licensing) and
`docs/graphics-performance-report.md` (measurements).

---

## 1. Visual direction

**Premium stylized toy-box 3D.** Chunky, confident silhouettes; a small, disciplined
palette per arena; one material contract applied everywhere; and a thin ink outline
that holds every object to the same visual weight.

Reference feel: the read-at-a-glance legibility of a party game, the surface confidence
of a commercial mobile title, and the chunky proportions of a voxel world — **not** a
mashup of whichever free packs happened to be convenient.

Three non-negotiables:

1. **Legible at gameplay distance.** The camera is third-person and the arena is 160×160
   voxels. Anything that cannot be identified in one glance at ~25 m does not ship.
2. **One light model.** Every surface in the game responds to light the same way, or it
   is not in the game. Third-party assets get retinted and re-surfaced to match — never
   dropped in raw.
3. **The ink outline is the identity.** `src/game/game.gd:_build_ink_pass()` owns the
   silhouette language. Every new mesh must read correctly *with* the outline on.

---

## 2. The palette system already exists — extend it, don't replace it

`src/data/arenas.gd` already defines a complete per-arena theme: sun rotation, sun
colour/energy, ambient, exposure, zenith/horizon/glow, fog, ground, hills, trees, skyline,
clouds, stars. All four arenas are fully art-directed today.

This is the single most valuable asset in the repository for this task. The brief asks
for "a central palette and material system so assets look like they belong in one
game" — **that system is `ARENAS[*]["theme"]`.** The work is to teach imported
assets to read from it.

### 2.1 Rule: every imported asset resolves its colour through the theme

An imported KayKit tree must not arrive with its own baked green. It resolves its tint
from the active arena theme at build time. Concretely, the theme gains a `props`
sub-dictionary consumed by the material factory (§3):

| Theme key added | Purpose |
|---|---|
| `props.foliage` | Tint for vegetation from third-party packs |
| `props.foliage_alt` | Second foliage tint, for variation without extra meshes |
| `props.stone`, `props.metal`, `props.wood` | The three structural families |
| `props.ink` | Outline colour sampled from the arena accent |

Existing keys (`hills`, `trees`, `skyline`) already serve the procedural skyline and
foliage; the new keys cover *imported* geometry so the two never drift apart.

### 2.2 The four arena identities must stay distinct

| Arena | Key | Light | Feel |
|---|---|---|---|
| Schoolyard | `#ffc93c` amber | Warm low sun, 1.85 | Inviting, midday, safe |
| Office Park | `#4ee6ff` cyan | Cool bright, 1.75 | Clinical, glassy, corporate |
| Iron Gate Prison | `#ff8a3d` orange | Low raking sun, 1.55, stars 0.25 | Oppressive, last light |
| Last Bell Stadium | `#3ddc84` green | Dim floodlit, 0.95, stars 0.9 | Night event, theatrical |

An imported asset that cannot be re-tinted convincingly into all four is the wrong
asset for this project.

---

## 3. The material contract

All third-party geometry is funnelled through one factory so it cannot arrive looking
foreign. The contract every surface must satisfy:

| Property | Value | Reason |
|---|---|---|
| `roughness` | 0.75–1.0 | No glossy PBR — it fights the flat stylized read |
| `metallic` | 0.0 except explicit accents | Same |
| `texture_filter` | Nearest w/ mipmaps for pixel-art, Linear w/ mipmaps otherwise | Matches existing terrain choice |
| `vertex_color_use_as_albedo` | `true` | Lets the baked AO/tint pipeline tint anything uniformly |
| Normal map | Only where the asset is hero-scale and near the camera | Costs a texture fetch per pixel |
| Outline compatibility | Must pass the ink pass | Silhouette identity |

**Retinting rule.** Third-party albedo textures are multiplied into the theme's `props.*`
colour via `vertex_color_use_as_albedo`, so one material family covers an entire pack.
This is what converts five different art styles into one game, and it costs zero extra
draw calls or textures.

**Atlas rule.** One material per structural family per arena (≈4 families), not one per
model. Target ≤ 16 unique materials per arena. The current build sits at **123** unique
materials, which is itself a performance bug — see `docs/graphics-performance-report.md`.

---

## 4. Environment constraint: hybrid, never a voxel replacement

The brief is explicit and so is the engineering reality: **authoritative collision and
navigation must not move.**

`native/src/voxel_kernel.cpp` owns both — `build_native_mesh` (greedy-meshed chunks with
baked per-vertex AO) and `build_native_collision` (greedy 3D box merge). These stay
exactly as they are.

Upgrades therefore land in three layers:

1. **Surface presentation** — the voxel terrain keeps its geometry and collision, but the
   material moves to the §3 contract (done: `terrain_lit` in `src/core/settings.gd`).
2. **Architectural accents** — facades, towers, gantries, stands. Decorative only:
   they never carry collision. They are spawned by the map scripts and batched.
3. **Decorative dressing** — benches, planters, signage, clutter. Batch-only, never
   individual `MeshInstance3D`.

**Node-count discipline.** The arena must not gain thousands of `MeshInstance3D` nodes.
Existing precedent: `native/src/art_fast.cpp` already scatters arena art into MultiMesh.
All imported dressing follows that pattern. Target: added nodes **< 200 per arena**,
added draw calls **< 40 per arena**.

---

## 5. Characters

`native/spec/blocky_avatar.gd` + `src/characters/cosmetics.gd` build the player rig
procedurally. They already render **unshaded** (`cosmetics.gd:39`) with
`vertex_color_use_as_albedo` — exactly the §3 contract.

Replacing the body mesh is acceptable. Replacing anything else is not:

- Collision, movement, ledge assist, ice friction → `native/src/simulation_fast.cpp`. **Untouched.**
- Network identity and cosmetics ownership/save format → **must stay compatible.**
- IT status bubble, protection bubble, hazard and power indicators → **must stay visible.**
- Distant representation → keep a cheap silhouette at distance (animation LOD).

Animation is **visual only**. Retargeting must never alter hitboxes, timing, movement
speed, cooldowns or network sync. The authoritative tick never reads an animation
value.

**Draw-call discipline for 50 players.** One shared body mesh, material variants via
`MeshInstance3D.set_instance_shader_parameter` (per-instance colour) rather than
duplicating `StandardMaterial3D`. Skin selection is per-instance data, not per-material
resource.

---

## 6. Rendering budget — quality is a budget, not a wish

The measured situation (see the performance report for current numbers): the frame was
**fill-rate bound at roughly 88 ms of GPU time against 2 ms of CPU**. Every character
was already native C++; the CPU was never the problem.

Therefore:

- **Every visual upgrade must be costed before it ships.** An effect that costs more
  than 1 ms of GPU time for a subtle improvement is cut, not justified.
- **Quality scales, gameplay never does.** Low profiles drop resolution, cascades,
  glow levels and lighting model — never collision, hitboxes, rules, or map extent.
- Prefer **one** well-designed effect over several overlapping ones. The existing
  full-screen ink pass already costs real fill rate; it is not free and must be earned.

### Android vs Windows

Separate profiles, via the existing `Settings.quality_profile()` table
(`src/core/settings.gd`). Two distinct concerns, deliberately separated:

- **Windows** — Forward+, shadows on, terrain lit, full glow, MSAA. Spend freely.
- **Android** — Mobile renderer, one shadow cascade, 1024² map, terrain unshaded from
  baked vertex AO, glow levels 1–2, `min_scale` wired to real resolution scaling.

### Renderer note

`project.godot` ships Vulkan (`forward_plus` / `mobile`). `gl_compatibility` is
available for A/B by setting both `renderer/rendering_method` keys to
`"gl_compatibility"`, but it is **not** the default because: it reports no GPU frame
time (disabling ablation attribution), it falls back to RGBA8 low dynamic range with
no debanding — which bands on this game's gradient skies — and it caps omni lights at
8 per mesh while the arenas place 69. Re-measure before adopting it.

---

## 7. Integration pipeline

```
assets/external/<publisher>/<pack>/     staged, licensed, source of truth
        │
        ▼  deterministic import, one script, no manual editor steps
.res/ imported with fixed LOD chain + mipmaps + mobile texture compression
        │
        ▼  material factory reads ARENAS[*]["theme"]["props"]
theme-resolved materials
        │
        ▼  art_fast.cpp batches into MultiMesh
runtime: < 200 nodes / < 40 draws added per arena
```

Rules:
- Imports must be **deterministic** — regenerate from script, never by hand in the editor.
- Authoritative gameplay data stays in `native/spec/`; `tools/native_codegen.py` regenerates
  C++. Generated artifacts are never hand-edited as the source of a change.
- Both Windows and Android binaries are rebuilt after any native change, and
  `tests/terrain_parity.gd` must stay green — it is the byte-level guarantee that
  visible geometry never silently changed.

---

## 8. Rejected approaches

| Approach | Why not |
|---|---|
| Replacing the voxel world with imported meshes | Destroys authoritative collision + navigation, and the baked vertex-AO pipeline. |
| One `StandardMaterial3D` per imported model | 123 unique materials is already a measured cost. See §3 atlas rule. |
| Raw third-party textures, untinted | Produces exactly the "unrelated free asset" look the brief forbids. |
| Adding SSAO/SSR/volumetrics for "premium" feel | Unsupported on the Mobile renderer, expensive, and contradicts the fill-rate finding. |
| Per-player material duplicates | 50 players × N materials is a draw-call explosion. Use per-instance parameters. |
| Dynamic resolution as a silent default | It changes the image *during play*. Must be opt-in and visible, not automatic. |