# Runtime asset manifest

`assets/game/manifest.json` is the authoritative hash and license inventory. Run `python tools/verify_asset_manifest.py` to verify every tracked runtime asset against its source rule and retained license. `python tools/write_credits.py` generates `CREDITS.md` from those same rows.

## Shipped content

| Content | Current selection | License |
|---|---|---|
| Humans | 24 Microsoft Rocketbox avatars with retargeted Quaternius animation clips | MIT / CC0 |
| Skies | Four Poly Haven HDRIs, plus the generated sun-direction metadata | CC0 |
| Surfaces | 21 ambientCG PBR materials in the shared albedo, normal and ORM texture arrays | CC0 |
| Poly Haven props | 33 nature, street and container models, curated per model with source glTF and 1K textures (2K for the hero car); baked to `.scn` by the offline pipeline | CC0 |
| Legacy environment subset | 38 models: 13 KayKit block, seven KayKit furniture, 11 KayKit city and seven Kenney nature models still referenced by current arenas | CC0 |
| Effects and audio | One Kenney impact image and two Kenney impact/landing samples | CC0 |

The current manifest contains **614 files totaling 272,609,082 bytes** (Godot `.import` sidecars excluded). The 33 selected Poly Haven models contribute 259 of those rows: 193 curated source files (33 glTF, 33 `.bin`, 7 `.glb`, 120 textures and 33 provenance records) at 109,954,714 bytes, plus 33 baked `.scn` scenes at 19,741 bytes. The subset is intentionally smaller than the downloaded packs; `tools/build_asset_library.py` uses explicit model allow-lists and never copies an entire source pack. Poly Haven models are listed in `tools/polyhaven_catalog.py` and downloaded into the gitignored `assets/external/polyhaven/` staging tree before curation.

**Snapshot:** all 33 curated Poly Haven models are staged, curated, imported and baked. Street and containers are not yet loaded by any arena; nine nature models extend the file list of the existing `nature` family.

Seven Poly Haven trees are explicitly deferred in `tools/polyhaven_catalog.py`: measured LOD0 counts run from 1,072,213 to 17,182,252 triangles, 43x to 688x over the 25k tree budget in [`PLAN.md`](PLAN.md) section 4.6, and their combined glTF payload is 1.79 GB, 3.6x the entire 500 MB build target. They cannot ship as-is. Phase 3b owns the simplification pass, the three LOD levels and the two-sided impostor, and only then do they re-enter the runtime allow-list.

The Poly Haven prop families are `nature`, `street` and `containers`. Street and containers are curated and baked but intentionally **not** added to `AssetLibrary.FAMILIES` until phase 3 wires them into arena loading, so `tests/asset_library_check.gd` does not yet cover them. Phase 2b does not place these props into arenas and does not change gameplay, simulation or rendering behaviour; arena integration, and the retirement of the remaining KayKit and Kenney visual subset, belong to phase 3 of [`PLAN.md`](PLAN.md).

## Measured LOD0 triangles and textures

Every number below is measured by the bake (`tools/bake_props.gd`) on the imported scene and printed as `PROP_BAKED` lines; budgets come from `tools/polyhaven_catalog.py` (hero ≤ 15k, repeated ≤ 5k, 1K textures with 2K for the hero).

| Model | Family | Class | LOD0 triangles | Budget | Texture | Budget | Baked size (m) |
|---|---|---|---|---|---|---|---|
| `modular_electricity_poles` | street | repeated | 200,610 **over** | 5,000 | 1024 | 1024 | 13.12 x 7.00 x 1.96 |
| `shrub_01` | nature | repeated | 156,012 **over** | 5,000 | 1024 | 1024 | 2.59 x 0.40 x 0.22 |
| `modular_chainlink_fence` | street | repeated | 89,232 **over** | 5,000 | 1024 | 1024 | 8.12 x 2.52 x 2.15 |
| `fire_hydrant` | street | repeated | 86,316 **over** | 5,000 | 1024 | 1024 | 0.87 x 0.80 x 0.32 |
| `boulder_01` | nature | repeated | 66,122 **over** | 5,000 | 1024 | 1024 | 1.27 x 1.00 x 1.83 |
| `concrete_road_barrier` | street | repeated | 60,928 **over** | 5,000 | 1024 | 1024 | 1.55 x 0.83 x 0.64 |
| `street_lamp_01` | street | repeated | 30,610 **over** | 5,000 | 1024 | 1024 | 0.70 x 3.87 x 0.39 |
| `shrub_04` | nature | repeated | 27,327 **over** | 5,000 | 1024 | 1024 | 0.75 x 0.28 x 0.19 |
| `shrub_02` | nature | repeated | 27,254 **over** | 5,000 | 1024 | 1024 | 5.34 x 2.07 x 2.06 |
| `modular_street_seating` | street | repeated | 25,156 **over** | 5,000 | 1024 | 1024 | 4.34 x 0.95 x 0.77 |
| `grass_medium_01` | nature | repeated | 24,730 **over** | 5,000 | 1024 | 1024 | 5.60 x 0.34 x 0.33 |
| `concrete_road_barrier_02` | street | repeated | 23,822 **over** | 5,000 | 1024 | 1024 | 1.57 x 1.11 x 0.44 |
| `plastic_crate_03` | containers | repeated | 21,740 **over** | 5,000 | 1024 | 1024 | 0.48 x 0.27 x 0.26 |
| `power_box_01` | street | repeated | 21,272 **over** | 5,000 | 1024 | 1024 | 0.46 x 0.50 x 0.40 |
| `street_lamp_02` | street | repeated | 20,338 **over** | 5,000 | 1024 | 1024 | 0.39 x 1.68 x 0.81 |
| `plastic_crate_01` | containers | repeated | 18,320 **over** | 5,000 | 1024 | 1024 | 0.30 x 0.26 x 0.41 |
| `cardboard_box_01` | containers | repeated | 16,952 **over** | 5,000 | 1024 | 1024 | 0.39 x 0.34 x 0.52 |
| `rock_07` | nature | repeated | 14,844 **over** | 5,000 | 1024 | 1024 | 0.17 x 0.14 x 0.32 |
| `metal_trash_can` | street | repeated | 13,960 **over** | 5,000 | 1024 | 1024 | 1.85 x 0.91 x 0.56 |
| `covered_car` | street | hero | 12,592 | 15,000 | 2048 | 2048 | 1.79 x 1.41 x 4.38 |
| `rock_09` | nature | repeated | 12,416 **over** | 5,000 | 1024 | 1024 | 0.07 x 0.03 x 0.14 |
| `shrub_03` | nature | repeated | 8,287 **over** | 5,000 | 1024 | 1024 | 1.37 x 0.40 x 0.15 |
| `grass_medium_02` | nature | repeated | 7,842 **over** | 5,000 | 1024 | 1024 | 1.31 x 0.41 x 0.43 |
| `wooden_crate_01` | containers | repeated | 6,576 **over** | 5,000 | 1024 | 1024 | 0.83 x 0.35 x 0.41 |
| `utility_box_02` | street | repeated | 6,268 **over** | 5,000 | 1024 | 1024 | 0.92 x 1.12 x 0.43 |
| `plastic_crate_02` | containers | repeated | 5,840 **over** | 5,000 | 1024 | 1024 | 0.51 x 0.25 x 0.41 |
| `wooden_crate_02` | containers | repeated | 5,176 **over** | 5,000 | 1024 | 1024 | 0.53 x 0.46 x 1.17 |
| `trashbag` | street | repeated | 4,482 | 5,000 | 1024 | 1024 | 0.53 x 0.57 x 0.46 |
| `utility_box_01` | street | repeated | 4,404 | 5,000 | 1024 | 1024 | 0.52 x 1.12 x 0.43 |
| `old_tyre` | street | repeated | 2,880 | 5,000 | 1024 | 1024 | 0.60 x 0.60 x 0.17 |
| `Barrel_02` | containers | repeated | 2,688 | 5,000 | 1024 | 1024 | 0.49 x 0.88 x 0.48 |
| `Barrel_01` | containers | repeated | 2,682 | 5,000 | 1024 | 1024 | 0.56 x 0.88 x 0.56 |
| `WetFloorSign_01` | street | repeated | 228 | 5,000 | 1024 | 1024 | 0.30 x 0.63 x 0.36 |

**26 of the 33 models exceed the 5,000-triangle repeated budget** at LOD0 (worst: `modular_electricity_poles` at 40x, then `shrub_01` at 31x). The seven within budget are `WetFloorSign_01`, `Barrel_01`, `Barrel_02`, `old_tyre`, `utility_box_01`, `trashbag` and the hero `covered_car`. No model exceeds its texture budget: all 120 textures are 1024×1024 except the hero's three at 2048×2048. Twenty-eight models carry one material set (albedo, normal, ORM), `fire_hydrant`, `metal_trash_can`, `modular_chainlink_fence` and `modular_electricity_poles` carry two, and `modular_street_seating` carries four. These are the source assets at full detail, so the decimation pass in [`PLAN.md`](PLAN.md) section 11 step 3b — the pass that also owns the deferred trees — must run before the props ship into arenas. Generated LODs (`meshes/generate_lods=true`) reduce distant cost only; they do not change LOD0.

## Rebuilding

```powershell
python tools/fetch_polyhaven.py --family nature
python tools/fetch_polyhaven.py --family street
python tools/fetch_polyhaven.py --family containers
python tools/build_asset_library.py --apply
& $Godot --headless --editor --import --path .
& $Godot --headless --audio-driver Dummy --path . --script res://tools/bake_props.gd
& $Godot --audio-driver Dummy --path . --script res://tools/render_baked_props.gd
python tools/make_prop_contact_sheet.py
python tools/verify_asset_manifest.py --write
python tools/write_credits.py
```

The contact sheet is built from renders of the baked scenes, not from vendor previews, so it shows the geometry that actually ships: `tools/render_baked_props.gd` frames each `.scn` from its own `visual_bounds` metadata and writes `.audit/baked-props/index.json`, and `tools/make_prop_contact_sheet.py` refuses to build the sheet unless every baked `.scn` has a render and no render is orphaned. The render step needs a real rendering device, so it runs without `--headless`; run it with the window hidden (`Start-Process -WindowStyle Hidden`).

`tools/verify_asset_pipeline.ps1` runs all five gates in one command and writes one log per gate plus `results.json` under `.audit/pipeline/`:

```powershell
pwsh -File tools/verify_asset_pipeline.ps1 -Godot $Godot -Python python
```

The gates are the manifest lock (`ASSET_MANIFEST_PASS`), the curation dry run (three complete Poly Haven families, no `NO MATCHES`), `tests/asset_library_check.gd` (`ASSET_FAILURES=0`), the contact sheet (`PROP_RENDER_FAILURES=0` and `POLYHAVEN_CONTACT_SHEET_PASS`), and the credits regeneration (`CREDITS_PASS`). The script also plants an asset with no provenance under the new nature rule and requires the manifest to reject it.

`assets/external/` is ignored. Only reviewed curated runtime files, their committed import settings, the manifest and generated credits belong in source control. Poly Haven source files are checked against the live API's sizes and MD5 hashes; the ignored 522-id cache is only an early sanity check, not a substitute for API validation.

The prop bake converts Poly Haven's millimetre, Z-up dimensions to Godot metres and recentres each model at its bottom-centre pivot. It records a visual bounds box sized from the baked geometry as metadata only; the baked scenes contain no collision nodes. Godot generates the LOD chain during import from the committed `meshes/generate_lods=true` request in each `.import` file, and exposes no runtime API to read the chain back, so that request is the pipeline's LOD contract.

The bake compares the glTF's measured bounding box against the published dimensions as a **scale-free shape** (both triples sorted and divided by their largest axis), because axes and uniform scale vary between Poly Haven's metadata and its exports. A shape match sets the real-metre scale from the published size; a shape mismatch keeps the glTF's own metres — glTF units are metres by specification — and is reported as `dimension_deviations` instead of resizing a model to a size its geometry does not have. Thirty of the 33 models match, including `wooden_crate_02`, whose published triple is the same three numbers in a different axis order (0.53 x 0.46 x 1.17 m measured against 1.17 x 0.46 x 0.53 m published). The three that do not are `grass_medium_01`, `grass_medium_02` and `power_box_01`: Poly Haven measures the two grass models over a wider object set than the game-ready glTF — their published `polycount` is 1,606,633 and 1,043,926 triangles against 24,730 and 7,842 shipped (65x and 133x) — so the published dimensions describe geometry the download does not contain. `power_box_01`'s polycount matches exactly (21,272) but its door node is rotated 109 degrees, so the assembled box (0.46 x 0.50 x 0.40 m) differs from the published 0.38 x 0.50 x 0.42 m. The bake keeps all three at their authored metres and records the deviation in `.audit/prop-bake.err`.
