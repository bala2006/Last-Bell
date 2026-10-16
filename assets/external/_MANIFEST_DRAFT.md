# External Asset Staging — Manifest Draft

**Status:** 12 / 12 packs downloaded. 0 BLOCKED. 1 PARTIAL (Quaternius Nature MegaKit free tier is a subset).
**Staged:** 16 Oct 2026 · Windows 10.0.26300 · PowerShell 7.6.6
**Root:** `assets/external/<publisher>/<pack>/` — each pack keeps the **original archive** plus an **`extracted/`** tree.
**Total staged:** 7,573 files · **455.12 MB** (archives 168.30 MB + extracted 286.82 MB)

**Tooling** (reproducible, kept in `assets/external/_work/`):
`dl.ps1` (binary download) · `peek.ps1` (page scrape for hrefs + licence text) · `itch6.ps1` (itch.io pay-what-you-want download flow) · `glbinfo.ps1` (glTF/GLB triangle / material / skin / animation inspector)

> Nothing was imported into Godot. No `.import` files were generated. No commit was made.

---

## How the itch.io packs were obtained (recorded for reproducibility)

KayKit and Quaternius do not host ZIPs on their own sites — both link out to itch.io "name your own price" pages. The download needs a multi-step free flow that no plain `Invoke-WebRequest` URL guess reaches:

1. `GET <itch page>` → scrape `meta[name=csrf_token]`.
2. `POST <game>/download_url` body `{csrf_token, price=0}` → returns a `/download/<key>` interstitial URL.
3. `GET` that interstitial → scrape its `csrf_token` + `data-upload_id` values.
4. **`POST <host>/<slug>/file/<upload_id>?source=view_game&as_props=1`** → JSON containing a pre-signed Cloudflare-R2 URL.
5. `GET` the pre-signed URL → the ZIP.

Step 4 is the non-obvious one. Steps 2–3 alone loop back to the interstitial forever — I burned four attempts (`_work/itch.ps1` … `itch5.ps1`, since deleted) before reading `static.itch.io/game.min.js`, which showed `download_btn → download_upload → POST /{slug}/file/{id}`. That endpoint is now `itch6.ps1`. It rate-limits at roughly **6 requests/minute** per IP (`429 Too Many Requests`, openresty) — the script sleeps 3–8 s between calls and needs a ~2.5 min cooldown after a 429.

Every itch.io ZIP was magic-byte verified: first two bytes `50 4B` (`PK`). Two earlier attempts silently saved **~20 KB HTML interstitials with a `.zip` extension**; both were caught by the header check and discarded.

---

## 1. Kenney — Blocky Characters

| | |
|---|---|
| **Status** | **STAGED** |
| Source URL | https://kenney.nl/assets/blocky-characters |
| Downloaded URL | `https://kenney.nl/media/pages/assets/blocky-characters/8369c0cf30-1749547469/kenney_blocky-characters_20.zip` |
| Archive | `kenney_blocky-characters_20.zip` — 2,148,510 B (2.05 MB) |
| Staged at | `assets/external/kenney/blocky-characters/` |

**Licence — CC0 1.0.** Author: Kenney / Kenney Vleugels. Verbatim from the extracted `License.txt`:

> `Blocky Characters (2.0)` / `Created/distributed by Kenney (www.kenney.nl)` / `Creation date: 10-06-2025 11:19`
> `License: (Creative Commons Zero, CC0)` / `http://creativecommons.org/publicdomain/zero/1.0/`
> `You can use this content for personal, educational, and commercial purposes.`
> `Support by crediting 'Kenney' or 'www.kenney.nl' (this is not a requirement)`

Corroborated by the kenney.nl page: `License  Creative Commons CC0`, `Updates 2.0 Completely remade`, `1.0 Released in 2016`.

- **Commercial redistribution:** permitted, no conditions.
- **Attribution:** none required, requested as a courtesy.

**Extracted (150 files, 12.26 MB):** `Models/` (FBX / GLB / OBJ formats), `Previews/`, `License.txt`, `Overview.html`, `Preview.png`, 3 `.url` shortcuts.

**GLB:** 18 files, `character-a.glb` … `character-r.glb`.
- Triangles: **48 per file**, min = median = max = 48. Total 864.
- Materials: **1 each**, named `texture-a` … `texture-r` (18 distinct). 1 embedded 1024x1024 PNG per GLB (13–20 KB).
- **Rigged: no skin** (`skins: 0`) but **27 animations each**. This is *rigless / object-level* animation — 8 nodes (`character-a`, `root`, `leg-left`, `leg-right`, `torso`, `arm-left`, `arm-right`, `head`) animated by transform.
- Animation set (identical across all 18): `static, idle, walk, sprint, sit, drive, die, pick-up, emote-yes, emote-no, holding-right, holding-left, holding-both, holding-right-shoot, holding-left-shoot, holding-both-shoot, attack-melee-right, attack-melee-left, attack-kick-right, attack-kick-left, interact-right, interact-left, wheelchair-sit, wheelchair-move-forward, wheelchair-move-back, wheelchair-move-left, wheelchair-move-right`.

---

## 2. KayKit — Block Bits

| | |
|---|---|
| **Status** | **STAGED** (FREE tier only — Extra $4.99 / Source $7.49 tiers not downloaded) |
| Source URL | https://kaylousberg.com/game-assets/block-bits |
| Real download host | https://kaylousberg.itch.io/block-bits → R2 mirror `itchio-mirror.cb031a832f44726753d6267436f3b414.r2.cloudflarestorage.com/upload2/game/3389754/13197456` (pre-signed, 60 s TTL) |
| Archive | `block-bits-13197456.zip` — 5,557,811 B (5.30 MB) |
| Staged at | `assets/external/kaykit/block-bits/` |

**Licence — CC0 1.0.** Author: Kay Lousberg. From the extracted `License.txt`:

> `KayKit : Block Bits (1.0)` / `Created/distributed by Kay Lousberg (www.kaylousberg.com)` / `Creation date: 27/03/2025 15:00`
> `License: (Creative Commons Zero, CC0)` / `http://creativecommons.org/publicdomain/zero/1.0/`
> `This content is free to use in personal, educational and commercial projects.`
> `Support me by crediting Kay Lousberg, www.kaylousberg.com (this is not mandatory, but would be appreciated)`

Corroborated by the itch.io info panel: `Asset license → Creative Commons Zero v1.0 Universal`; and the kaylousberg.com page: `Free for personal and commercial use, no attribution required. (CC0 Licensed)`.

- **Commercial redistribution:** permitted, no conditions.
- **Attribution:** not mandatory, appreciated.

**Extracted (251 files, 9.44 MB):** `KayKit_BlockBits_1.0_FREE/` → `Assets/fbx/`, `Assets/fbx(unity)/`, `Assets/gltf/`, `Assets/obj/`, `Textures/`, `License.txt`, `contents.png`, `sample.png`.

**glTF:** 40 `.gltf` + 40 `.bin` (Blender glTF I/O v3.4.50 exporter).
- Triangles: min **32**, median **373**, max **833**. Total 14,445.
- Materials: **1 per file**, 2 distinct pack-wide — `block`, `transparent`.
- Textures: **one shared 1024x1024 atlas** `block_bits_texture.png` (31,211 B) referenced by every file. Author states it can be downsampled to 128x128.
- Static. Heaviest: `decorative_block_{blue,green,red,yellow}` 833, `lava` 739, `sand_A` / `gravel` / `dirt` 592. Lightest: `snow`, `colored_block_*` 32.

---

## 3. KayKit — Furniture Bits

| | |
|---|---|
| **Status** | **STAGED** (FREE tier only) |
| Source URL | https://kaylousberg.com/game-assets/furniture-bits |
| Real download host | https://kaylousberg.itch.io/furniture-bits → `…/upload2/game/2212926/8655517` |
| Archive | `furniture-bits-8655517.zip` — 3,780,559 B (3.61 MB) |
| Staged at | `assets/external/kaykit/furniture-bits/` |

**Licence — CC0 1.0.** Author: Kay Lousberg. From the extracted `License.txt`:

> `KayKit : Furniture Bits (1.0)` / `Created/distributed by Kay Lousberg (www.kaylousberg.com)` / `Creation date: 08/09/2023 09:00`
> `License: (Creative Commons Zero, CC0)` / `http://creativecommons.org/publicdomain/zero/1.0/`
> `This content is free to use in personal, educational and commercial projects.`

- **Commercial redistribution:** permitted. **Attribution:** not mandatory.

**Extracted (328 files, 6.35 MB):** `KayKit_Furniture_Bits_1.0_FREE/` → `Assets/fbx/`, `Assets/fbx(unity)/`, `Assets/gltf/`, `Assets/obj/`, `texture/`, `License.txt`.

**glTF:** 53 `.gltf` + 53 `.bin`.
- Triangles: min **16**, median **99**, max **447**. Total 6,209.
- Materials: **1 per file**, 1 distinct pack-wide — `furniture_texture`.
- Textures: **one shared 1024x1024 atlas** `furniturebits_texture.png` (15,605 B).
- Static. Heaviest: `cabinet_medium_decorated` 447, `cabinet_small_decorated` 258, `bed_double_B` 253. Lightest: `rug_rectangle_A/B` 16, `pillow_A/B` 23.

---

## 4. Kenney — Nature Kit

| | |
|---|---|
| **Status** | **STAGED** |
| Source URL | https://kenney.nl/assets/nature-kit |
| Downloaded URL | `https://kenney.nl/media/pages/assets/nature-kit/37ac38a37b-1677698939/kenney_nature-kit.zip` |
| Archive | `kenney_nature-kit.zip` — 10,537,521 B (10.05 MB) |
| Staged at | `assets/external/kenney/nature-kit/` |

**Licence — CC0 1.0.** From the extracted `License.txt` (older 2020 template, note the different wording):

> `Nature Kit (2.1)` / `Created/distributed by Kenney (www.kenney.nl)` / `Creation date: 29-04-2020 01:02`
> `License: (Creative Commons Zero, CC0)` / `http://creativecommons.org/publicdomain/zero/1.0/`
> `This content is free to use in personal, educational and commercial projects.`
> `Support us by crediting Kenney or www.kenney.nl (this is not mandatory)`

- **Commercial redistribution:** permitted. **Attribution:** not mandatory.

**Extracted (3,618 files, 28.08 MB):** `Models/` in five formats — **DAE (329), FBX (329), GLTF format (329 `.glb`), OBJ (329), STL (329)** — plus `Isometric/`, `Side/`, `License.txt`, 2 `.url`. Five parallel formats of every model is the bulk of the 28 MB.

**GLB:** 329 files.
- Triangles: min **1**, median **88**, max **759**. Total 42,246.
- Materials: avg **2.09** per file, max 6; **62 distinct material names** pack-wide — `grass, dirt, dirtDark, stone, stoneDark, water, wood, woodBark, woodBarkDark, woodBirch, woodDark, woodInner, leafsGreen, leafsDark, leafsFall, corn, colorRed, colorRedDark, colorTan, colorYellow, colorPurple, colorWhite, _defaultMat`.
- Textures: **none**. No `images`/`textures` in any GLB — colour comes from flat `baseColorFactor` per material (e.g. `1, 0.949, 0.871, 1`). Attributes are `POSITION, NORMAL, TEXCOORD_0` only.
- Static. Heaviest: `tree_detailed{,_dark,_fall}` 759, `bridge_woodRound{,Narrow}` 600, `tree_thin_dark` 522. Lightest: `ground_grass` 1, `ground_pathOpen` 3, `ground_riverOpen` 3, cliffs 8.

---

## 5. KayKit — City Builder Bits

| | |
|---|---|
| **Status** | **STAGED** (FREE tier only) |
| Source URL | https://kaylousberg.com/game-assets/city-builder-bits |
| Real download host | https://kaylousberg.itch.io/city-builder-bits → `…/upload2/game/2189483/8567487` |
| Archive | `city-builder-bits-8567487.zip` — 4,881,740 B (4.66 MB) |
| Staged at | `assets/external/kaykit/city-builder-bits/` |

**Licence — CC0 1.0.** Author: Kay Lousberg. From the extracted `License.txt`:

> `KayKit : City Builder Bits (1.0)` / `Created/distributed by Kay Lousberg (www.kaylousberg.com)` / `Creation date: 25/08/2023 12:00`
> `License: (Creative Commons Zero, CC0)` / `http://creativecommons.org/publicdomain/zero/1.0/`
> `This content is free to use in personal, educational and commercial projects.`

- **Commercial redistribution:** permitted. **Attribution:** not mandatory.

**Extracted (296 files, 8.71 MB):** `KayKit_City_Builder_Bits_1.0_FREE/` → `Assets/fbx/`, `Assets/fbx(unity)/`, `Assets/gltf/`, `Assets/obj/`, `License.txt`.

**glTF:** 41 `.gltf` + 41 `.bin`.
- Triangles: min **5**, median **331**, max **1,112**. Total 14,625.
- Materials: **1 per file**, 1 distinct pack-wide — `citybits_texture`.
- Textures: **one shared 1024x1024 atlas** `citybits_texture.png` (19,885 B).
- Static. Heaviest: `building_H` 1,112, `building_G` 973, `building_H_withoutBase` 822, `car_police` 585. Lightest: `trash_A/B` 5, `box_B` 13, `box_A` 21.

---

## 6. Kenney — City Kit (Roads)

| | |
|---|---|
| **Status** | **STAGED** |
| Source URL | https://kenney.nl/assets/city-kit-roads |
| Downloaded URL | `https://kenney.nl/media/pages/assets/city-kit-roads/74288c9459-1791628607/kenney_city-kit-roads.zip` |
| Archive | `kenney_city-kit-roads.zip` — 2,852,289 B (2.72 MB) |
| Staged at | `assets/external/kenney/city-kit-roads/` |

**Licence — CC0 1.0.** From the extracted `License.txt`:

> `City Kit Roads (2.2)` / `Created/distributed by Kenney (www.kenney.nl)` / `Creation date: 10-10-2026 12:35`
> `License: (Creative Commons Zero, CC0)` / `http://creativecommons.org/publicdomain/zero/1.0/`
> `You can use this content for personal, educational, and commercial purposes.`
> `Support by crediting 'Kenney' or 'www.kenney.nl' (this is not a requirement)`

Page meta: `License Creative Commons CC0`, `Files 90x`, `Updates 2.2 Fixed small normals issue (dumpster)`, `1.0 Released in 2021`.

- **Commercial redistribution:** permitted. **Attribution:** not required.

**Extracted (487 files, 6.69 MB):** `Models/` (FBX 95, GLB 95, OBJ 95), `Models/Textures/variation-a.png` (512x512, 11.4 KB), `Previews/`, `License.txt`.

**GLB:** 95 files.
- Triangles: min **8**, median **65**, max **655**. Total 9,096.
- Materials: **1 per file**, 1 distinct pack-wide — `colormap`. One embedded 512x512 PNG per GLB (11,428 B).
- Static. Heaviest: `road-roundabout` 655, `road-roundabout-barrier` 385, `road-split` 370, `electricity-pole{,-wide}` 359/273. Lightest: `tile-{low,high,slantHigh,slant}` 8.

---

## 7. Kenney — City Kit (Industrial)

| | |
|---|---|
| **Status** | **STAGED** |
| Source URL | https://kenney.nl/assets/city-kit-industrial |
| Downloaded URL | `https://kenney.nl/media/pages/assets/city-kit-industrial/0ec35b139d-1788171848/kenney_city-kit-industrial_2.0.zip` |
| Archive | `kenney_city-kit-industrial_2.0.zip` — 5,045,077 B (4.81 MB) |
| Staged at | `assets/external/kenney/city-kit-industrial/` |

**Licence — CC0 1.0.** From the extracted `License.txt`:

> `City Kit Industrial (2.0)` / `Created/distributed by Kenney (www.kenney.nl)` / `Creation date: 31-08-2026 12:22`
> `License: (Creative Commons Zero, CC0)` / `http://creativecommons.org/publicdomain/zero/1.0/`
> `You can use this content for personal, educational, and commercial purposes.`
> `Support by crediting 'Kenney' or 'www.kenney.nl' (this is not a requirement)`

Page meta: `License Creative Commons CC0`, `Files 40x`, `Updates 2.0 Solar/wind energy, plus more`, `1.0 Released in 2025`.

- **Commercial redistribution:** permitted. **Attribution:** not required.

**Extracted (201 files, 10.54 MB):** `Models/` (FBX 37, GLB 37, OBJ 37), `Models/Textures/variation-{a,b,c}.png` (512x512, ~12 KB each), `Previews/`, `License.txt`.

**GLB:** 37 files.
- Triangles: min **48**, median **958**, max **2,710**. Total 37,116. **Heaviest Kenney 3D pack by a wide margin.**
- Materials: **1.7 per file** (avg), 2 distinct — `colormap`, `colormap-specular`.
- Textures: one embedded 512x512 PNG per GLB (11,986 B).
- Static. Heaviest: `building-b` 2,710, `building-q` 2,314, `building-a` 2,260, `building-c` 2,250, `building-r` 2,212. Lightest: `chimney-basic` 48, `chimney-small` 59, `chimney-medium` 85.

---

## 8. Kenney — Particle Pack

| | |
|---|---|
| **Status** | **STAGED** |
| Source URL | https://kenney.nl/assets/particle-pack |
| Downloaded URL | `https://kenney.nl/media/pages/assets/particle-pack/f8fe0f8cb8-1677578741/kenney_particle-pack.zip` |
| Archive | `kenney_particle-pack.zip` — 15,001,764 B (14.31 MB) |
| Staged at | `assets/external/kenney/particle-pack/` |

**Licence — CC0 1.0** (older template, carries extra credits). From the extracted `License.txt`:

> `Particle Pack (1.1)` / `by Kenney Vleugels (Kenney.nl)`
> `Additional credit for creating filter templates: Indigo Ray, Craig Nisbet, Zoltan Erdokovy, Heliagon, ThreeDee, Killst4r and Tim2501`
> `License (Creative Commons Zero, CC0)` / `http://creativecommons.org/publicdomain/zero/1.0/`
> `You may use these assets in personal and commercial projects.`
> `Credit (Kenney or www.kenney.nl) would be nice but is not mandatory.`

Page meta: `License Creative Commons CC0`, `Files 80x`, `Tile size 512 x 512`, `1.0 Released in 2018`.

- **Commercial redistribution:** permitted. **Attribution:** not mandatory. (The filter-template credits are a courtesy request, not a licence condition.)

**Extracted (195 files, 14.52 MB):**
- `PNG (Transparent)/` — **80** sprite PNGs, 512x512 tileable (`circle_01..`, `dirt_01..`, `flame_05`, `muzzle_01`, …)
- `PNG (Transparent)/Rotated/` — **16** rotated variants (`flame_05_rotated.png`, `muzzle_01_rotated.png`, …)
- `PNG (Black background)/` — same 80 + 16, for engines that composite on black
- `Unity samples/particlePack_samples.unitypackage` — **5.26 MB**, unusable in a Godot project
- `License.txt`, `Preview.png`

**No 3D content.** Atlas-unfriendly: 96 distinct individual textures, not packed. A GPUParticles2D/CPUParticles2D material per sprite, or manual atlas packing, is required.

---

## 9. Kenney — Mobile Controls

| | |
|---|---|
| **Status** | **STAGED** |
| Source URL | https://kenney.nl/assets/mobile-controls |
| Downloaded URL | `https://kenney.nl/media/pages/assets/mobile-controls/0d047b3be4-1754738457/mobile-controls-1.zip` |
| Archive | `mobile-controls-1.zip` — 3,146,863 B (3.00 MB) |
| Staged at | `assets/external/kenney/mobile-controls/` |

**Licence — CC0 1.0.** From the extracted `License.txt`:

> `Mobile Controls (1.0)` / `Created/distributed by Kenney (www.kenney.nl)` / `Creation date: 09-08-2025`
> `License: (Creative Commons Zero, CC0)` / `http://creativecommons.org/publicdomain/zero/1.0/`
> `You can use this content for personal, educational, and commercial purposes.`
> `Support by crediting 'Kenney' or 'www.kenney.nl' (this is not a requirement)`

Page meta: `License Creative Commons CC0`, `Files 900x`, `1.0 Released in 2025`.

- **Commercial redistribution:** permitted. **Attribution:** not required.

**Extracted (1,435 files, 3.25 MB):**
- `Sprites/` — 9 styles (`Style A` … `Style H`, `Highlights A`, `Highlights B`, `Icons`), each in `Default` + `Large (2x)`, 26–46 PNGs per folder
- `Spritesheets/` — **22 spritesheet PNGs + 22 `.xml`**. The `.xml` files are **TexturePacker** hashes, which Godot 4 cannot read — the sheets must be sliced manually or re-exported
- `Vector/` — **462 SVGs** (source quality)
- `License.txt`, `Preview.png`, `Sample.png`

---

## 10. Kenney — Impact Sounds

| | |
|---|---|
| **Status** | **STAGED** |
| Source URL | https://kenney.nl/assets/impact-sounds |
| Downloaded URL | `https://kenney.nl/media/pages/assets/impact-sounds/87b4ddecda-1677589768/kenney_impact-sounds.zip` |
| Archive | `kenney_impact-sounds.zip` — 800,850 B (0.76 MB) |
| Staged at | `assets/external/kenney/impact-sounds/` |

**Licence — CC0 1.0.** From the extracted `License.txt`:

> `Impact Sounds (1.0)` / `Created/distributed by Kenney (www.kenney.nl)` / `Creation date: 19-12-2019`
> `License: (Creative Commons Zero, CC0)` / `http://creativecommons.org/publicdomain/zero/1.0/`
> `This content is free to use in personal, educational and commercial projects.`
> `Support us by crediting Kenney or www.kenney.nl (this is not mandatory)`

Page meta: `License Creative Commons CC0`, `Files 130x`, `1.0 Released in 2019`.

- **Commercial redistribution:** permitted. **Attribution:** not mandatory.

**Extracted (133 files, 0.99 MB):** `Audio/` — **130 `.ogg`** files, ~5.8 KB each, already in Godot's native audio format (no conversion needed). Plus `License.txt`.

26 categories x 5 variations each (fully round-robinnable so repeats never sound identical):

`footstep_{carpet,concrete,grass,snow,wood}` · `impactBell_heavy` · `impactGeneric_light` · `impactGlass_{heavy,light,medium}` · `impactMetal_{heavy,light,medium}` · `impactMining` · `impactPlank_medium` · `impactPlate_{heavy,light,medium}` · `impactPunch_{heavy,medium}` · `impactSoft_{heavy,medium}` · `impactTin_medium` · `impactWood_{heavy,light,medium}`

---

## 11. Quaternius — Universal Animation Library 2

| | |
|---|---|
| **Status** | **STAGED** (STANDARD tier; the Source tier is Patreon-only and was **not** obtained) |
| Source URL | https://quaternius.com/packs/universalanimationlibrary2.html |
| Real download host | https://quaternius.itch.io/universal-animation-library-2 → `…/upload2/game/…/17958478` |
| Archive | `ual2-17958478.zip` — 18,735,003 B (17.87 MB) |
| Staged at | `assets/external/quaternius/universal-animation-library-2/` |

**Licence — CC0 1.0.** Quaternius's own page states `License CC0` and `Free to use in personal, educational and commercial projects. (CC0 License)`. Extracted `License.txt` / `README.txt`:

> `License:` / `CC0 1.0 Universal (CC0 1.0)` / `Public Domain Dedication` / `https://creativecommons.org/publicdomain/zero/1.0/` / `Models by @Quaternius`

itch.io info panel for the pack lists `Asset license → Creative Commons Zero v1.0 Universal`.

- **Commercial redistribution:** permitted, no conditions.
- **Attribution:** none required (`Consider supporting me on Patreon!` is a request, not a term).

**Version/date:** page says `Universal Animation Library 2 — January 2026`. Marketing copy claims 130+ animations; the **STANDARD** GLB ships **43 named animation clips** (listed below). `130+` is the full library including the Patreon-only Source tier.

**Extracted (13 files, 69.43 MB):**
```
Universal Animation Library 2[Standard]/
  License.txt, README.txt, Godot_Setup.png, Unity_Setup.png, Unreal_Setup.png
  Unreal-Godot/
    UAL2_Standard.glb       7,901.8 KB   <- 2,849 tris, 1 skin, 43 anims, 65 joints
    UAL2_Standard_RM.glb    7,906.2 KB   <- identical set, root motion baked in
  Unity/
    UAL2_Standard.fbx      24,197.6 KB
    UAL2_Standard_RM.fbx   24,224.4 KB
  Female Mannequin/
    Mannequin_F.blend       4,034.1 KB
    README.txt
    Unreal-Godot/Mannequin_F.glb  1,409.0 KB  <- 8,546 tris, 1 skin, 0 anims, 65 joints
    Unity/Mannequin_F.fbx         561.6 KB
```

> The folder name contains literal `[` and `]` characters — PowerShell needs `-LiteralPath` on any path beneath it.

- **Materials:** `M_Main`, `M_Joints` (2 per file). No textures.
- The `_RM` variant has root motion baked into every clip; the plain variant has it disabled. Both files carry identical animation *names*.
- Animation names (43): `A_TPose, Chest_Open, ClimbUp_1m, Consume, Farm_Harvest, Farm_PlantSeed, Farm_Watering, Hit_Knockback, Idle_FoldArms_Loop, Idle_Lantern_Loop, Idle_No_Loop, Idle_Rail_Call, Idle_Rail_Loop, Idle_Shield_Break, Idle_Shield_Loop, Idle_TalkingPhone_Loop, LayToIdle, Melee_Hook, Melee_Hook_Rec, NinjaJump_Idle_Loop, NinjaJump_Land, NinjaJump_Start, OverhandThrow, Shield_Dash, Shield_OneShot, Slide_Exit, Slide_Loop, Slide_Start, Sword_Block, Sword_Dash, Sword_Heavy_Combo, Sword_Regular_A, Sword_Regular_A_Rec, Sword_Regular_B, Sword_Regular_B_Rec, Sword_Regular_C, Sword_Regular_C_Rec, Sword_Regular_Combo, TreeChopping_Loop, Walk_Carry_Loop, Yes, Zombie_Idle_Loop, Zombie_Scratch, Zombie_Walk_Fwd_Loop`
- The female mannequin ships **no animations** by design (`duplicating them wouldn't make sense`); it exists as a retarget target.

---

## 12. Quaternius — Stylized Nature MegaKit

| | |
|---|---|
| **Status** | **PARTIAL** — download succeeded, but **the free STANDARD tier contains only 68 of the advertised 116 models.** The PRO (116 models) and SOURCE tiers are paid. Nothing was blocked; the pack is simply a reduced free edition. |
| Source URL | https://quaternius.com/packs/stylizednaturemegakit.html |
| Real download host | https://quaternius.itch.io/stylized-nature-megakit → `…/upload2/game/…/11055123` |
| Archive | `nature-megakit-11055123.zip` — 104,088,529 B (**99.27 MB**) |
| Staged at | `assets/external/quaternius/stylized-nature-megakit/` |

**Licence — CC0 1.0.** Extracted `License_Standard.txt`:

> `This is the standard FREE version of the Stylized Nature MegaKit, which only contains a portion of the models (68/116). You can buy the PRO version which has all the models, or the SOURCE version …`
> `License:` / `CC0 1.0 Universal (CC0 1.0)` / `Public Domain Dedication` / `https://creativecommons.org/publicdomain/zero/1.0/` / `Models by @Quaternius`

Page meta: `License CC0`, `Models 116`, `Animated Textured`, `Formats FBX OBJ Blend glTF`.

- **Commercial redistribution:** permitted, no conditions. **Attribution:** none required.
- **Cost:** the STANDARD tier is genuinely free — `price=0` succeeded. Not paywalled.

**Extracted (454 files, 116.46 MB):** `FBX/` (68), `FBX (Unity)/` (68), `glTF/` (68 `.gltf` + 68 `.bin`), `OBJ/` (68 + 68 `.mtl`), `Textures/` (**20 PNG**), `License_Standard.txt`, `Preview_1..4.jpg`, `CoryxKenshin.ini`.

**glTF:** 68 files.
- Triangles: min **5**, median **388**, max **5,216**. Total 72,194. **Heaviest pack overall.**
- Materials: avg **1.29** per file, max 2; **15 distinct** — `Bark_DeadTree, Bark_NormalTree, Bark_TwistedTree, Flowers, Grass, Leaves, Leaves_NormalTree, Leaves_Pine, Leaves_TwistedTree, Mushrooms, PathRocks, Rocks` (plus `_C` / index-1 duplicates).
- Textures: **20 PNG**, mostly 2048x2048 — `Bark_{DeadTree,NormalTree,TwistedTree}{,_Normal}.png` (6 files, 3.8–5.6 MB each), `Leaves.png` (2.5 MB), `Rocks_Diffuse.png` (2.5 MB), `Rocks_Desert_Diffuse.png` (2.0 MB), `Mushrooms.png` (1.2 MB), `PathRocks_Diffuse.png` (0.8 MB), `Flowers.png`, `Grass.png`, `Leaf_Pine{,_C}`, `Leaves_GiantPine_C`, `Leaves_NormalTree{,_C}`, `Leaves_TwistedTree{,_C}`.
- Static — **no skin, no animation**, despite the page's `Animated` badge.
- Heaviest: `TwistedTree_5` 5,216, `TwistedTree_3` 4,935, `TwistedTree_4` 4,859, `TwistedTree_1` 4,688, `TwistedTree_2` 4,469, `CommonTree_1` 3,153. Lightest: `Petal_1..5` 5–8, `Plant_7` 18, `Pebble_Square_3/4` 32/36.

---

# Summary

| # | Pack | Publisher | Status | Licence | Archive | Zip MB | Extracted MB | Content |
|---|---|---|---|---|---|---|---|---|
| 1 | Blocky Characters | Kenney | STAGED | CC0 1.0 | `kenney_blocky-characters_20.zip` | 2.05 | 12.26 | 18 GLB, animated |
| 2 | Block Bits | KayKit | STAGED (free) | CC0 1.0 | `block-bits-13197456.zip` | 5.30 | 9.44 | 40 glTF |
| 3 | Furniture Bits | KayKit | STAGED (free) | CC0 1.0 | `furniture-bits-8655517.zip` | 3.61 | 6.35 | 53 glTF |
| 4 | Nature Kit | Kenney | STAGED | CC0 1.0 | `kenney_nature-kit.zip` | 10.05 | 28.08 | 329 GLB |
| 5 | City Builder Bits | KayKit | STAGED (free) | CC0 1.0 | `city-builder-bits-8567487.zip` | 4.66 | 8.71 | 41 glTF |
| 6 | City Kit (Roads) | Kenney | STAGED | CC0 1.0 | `kenney_city-kit-roads.zip` | 2.72 | 6.69 | 95 GLB |
| 7 | City Kit (Industrial) | Kenney | STAGED | CC0 1.0 | `kenney_city-kit-industrial_2.0.zip` | 4.81 | 10.54 | 37 GLB |
| 8 | Particle Pack | Kenney | STAGED | CC0 1.0 | `kenney_particle-pack.zip` | 14.31 | 14.52 | 192 PNG |
| 9 | Mobile Controls | Kenney | STAGED | CC0 1.0 | `mobile-controls-1.zip` | 3.00 | 3.25 | 948 PNG / 462 SVG |
| 10 | Impact Sounds | Kenney | STAGED | CC0 1.0 | `kenney_impact-sounds.zip` | 0.76 | 0.99 | 130 OGG |
| 11 | Universal Animation Library 2 | Quaternius | STAGED (standard) | CC0 1.0 | `ual2-17958478.zip` | 17.87 | 69.43 | 3 GLB, rigged |
| 12 | Stylized Nature MegaKit | Quaternius | **PARTIAL** (68/116) | CC0 1.0 | `nature-megakit-11055123.zip` | 99.27 | 116.46 | 68 glTF |
| | **TOTAL** | | **12/12 downloaded** | **all CC0** | | **168.30** | **286.82** | **7,573 files** |

**Every pack is CC0 1.0 Universal.** No attribution is legally required for any of them. Commercial use and commercial redistribution are permitted across the board with no conditions. The "credit Kenney / Kay / Quaternius" lines in each `License.txt` are explicitly marked *not mandatory*.

## Rigged vs static

| Pack | Skin (`skins[]`) | Animation clips | Classification |
|---|---|---|---|
| **Quaternius UAL2** | Yes — 1 skin, **65 joints** (all 3 GLB) | **43 per GLB** x 2 GLB | **The only true skinned rig in the drop.** Universal humanoid, 67 nodes, Blender glTF I/O v4.5.48. Built for retargeting. |
| **Kenney Blocky Characters** | No — 0 skins | **27 per GLB** x 18 | **Rigless / object-level.** 8 nodes (`root, leg-left, leg-right, torso, arm-left, arm-right, head`) driven by node transforms. Plays as-is in Godot; **cannot be retargeted or blended onto a custom skeleton.** |
| Kenney Nature Kit | No | No | Static |
| KayKit Block / Furniture / City Builder | No | No | Static |
| Kenney City Kit Roads / Industrial | No | No | Static |
| Quaternius Nature MegaKit | No | No | Static (the page's "Animated" badge is marketing — the free tier ships no clips) |

**Practical consequence:** if the game needs characters retargeted onto an in-game rig, UAL2 is the only source in this drop. Kenney's blocky characters are a fixed 27-clip library baked to an 8-node hierarchy — usable as shipped, but a new character mesh cannot wear those clips.

## Triangle-count ranges (drives the mobile budget)

| Pack | min | median | max | sum | notes |
|---|---|---|---|---|---|
| Kenney Blocky Characters | 48 | 48 | 48 | 864 | dead flat |
| Kenney Nature Kit | 1 | 88 | 759 | 42,246 | median is tiny; only `tree_detailed*` approach 800 |
| Kenney City Kit Roads | 8 | 65 | 655 | 9,096 | one outlier (`road-roundabout`) |
| Kenney City Kit Industrial | 48 | **958** | **2,710** | 37,116 | **buildings dominate the budget** |
| KayKit Block Bits | 32 | 373 | 833 | 14,445 | cubes are 833 because they are chamfered and UV-mapped |
| KayKit Furniture Bits | 16 | 99 | 447 | 6,209 | cheapest pack |
| KayKit City Builder Bits | 5 | 331 | 1,112 | 14,625 | `building_*` run 577–1,112 |
| Quaternius UAL2 (anim GLB) | 2,849 | 2,849 | 2,849 | 5,698 | fixed cost per rig |
| Quaternius UAL2 (Mannequin_F) | 8,546 | 8,546 | 8,546 | 8,546 | **highest single-model tri count** |
| Quaternius Nature MegaKit | 5 | 388 | **5,216** | 72,194 | **worst case: `TwistedTree_*` 4,468–5,216** |

Grand total across all static props: **~212 k triangles**. The tail is entirely trees and buildings — **30 Kenney Industrial buildings alone is ~29 k tris before anything else lands.**

Three concrete budget levers:
1. **City Kit Industrial** is the outlier at a 958-tri *median*. `building-a` through `building-t` (1,350–2,710 tris) are the problem; everything else in that pack is under 250.
2. **Quaternius Nature MegaKit trees** run 2,500–5,216. `CommonTree_*` and `DeadTree_*` are cheaper substitutes for `TwistedTree_*`.
3. Kenney GLBs embed a 512x512 or 1024x1024 PNG **per file** (95 copies of `colormap.png` in City Kit Roads alone). Import once, instance 95 times — never import all of them.

## Materials and textures per pack

| Pack | Materials/file (avg / max) | Distinct material names | Distinct textures | Atlas verdict |
|---|---|---|---|---|
| **KayKit** Block Bits | 1.0 / 1 | 2 (`block`, `transparent`) | **1** 1024^2 | **Fully atlas'd** — one 31 KB PNG serves 40 models |
| **KayKit** Furniture Bits | 1.0 / 1 | 1 (`furniture_texture`) | **1** 1024^2 | **Fully atlas'd** — one 16 KB PNG serves 53 models |
| **KayKit** City Builder Bits | 1.0 / 1 | 1 (`citybits_texture`) | **1** 1024^2 | **Fully atlas'd** — one 20 KB PNG serves 41 models |
| **Kenney** City Kit Roads | 1.0 / 1 | 1 (`colormap`) | **1** 512^2, duplicated 95x | atlas'd, but **duplicated per file** — de-dupe on import |
| **Kenney** City Kit Industrial | 1.7 / 2 | 2 (`colormap`, `colormap-specular`) | **1** 512^2, duplicated 37x | atlas'd, duplicated per file |
| **Kenney** Blocky Characters | 1.0 / 1 | 18 (`texture-a`…`texture-r`) | 18 x 1024^2 | **18 separate 1024^2 textures** for 18 characters — re-atlas or accept 18 materials |
| **Kenney** Nature Kit | **2.09 / 6** | **62** | **0** | **Untextured** — 62 flat-colour materials, worst draw-call profile here; a 6-material file is 6 draw calls |
| **Quaternius** Nature MegaKit | 1.29 / 2 | 15 | **20 PNG, mostly 2048^2** | **20 large, non-atlas'd maps** (34 MB of textures); the `*_Normal` normal maps are a genuine mobile cost |
| **Quaternius** UAL2 | 2.0 / 2 | 2 (`M_Main`, `M_Joints`) | **0** | untextured — 2 flat materials |
| **Kenney** Particle Pack | n/a | n/a | **96** separate PNG (512^2) | **Not atlas'd** — 96 individual sprites |
| **Kenney** Mobile Controls | n/a | n/a | 948 PNG + 462 SVG + 22 sheets | **Pre-packed spritesheets**, but TexturePacker XML is unreadable by Godot |

**Best three packs for a mobile budget:** the KayKit trio. One 1024^2 atlas, one material, 16–20 KB of texture per pack, and explicit author support for downsampling to 128x128. Worst two: Kenney Nature Kit (62 materials, zero textures, up to 6 draw calls per prop) and Quaternius Nature MegaKit (34 MB of 2048^2 maps including normal maps).

## Art-style clashes with a chunky stylized voxel look

**KayKit and Kenney's Blocky Characters share the same blocky-construction language, and between them they carry most of the weight.**

| Pack | Fit | Why |
|---|---|---|
| **KayKit** Block Bits | **Native** | This *is* the chunky voxel look — chamfered cubes on a soft gradient atlas, built as the diorama/Minecraft-survival kit. Its 833-tri "cube" is chamfered and UV-mapped so it catches light instead of reading flat. |
| **Kenney** Blocky Characters | **Native** | Same blocky-construction lineage. 48 tris each, 27 clips, and wheelchair/sprint/pick-up variety already covers a schoolyard-and-streets cast. **The most valuable single download in this set.** |
| **KayKit** Furniture Bits | **Native** | Same author, same atlas treatment, same voxel proportions. Drop-in interiors for Block Bits. |
| **KayKit** City Builder Bits | **Native** | Same. Buildings are voxel-massed at 577–1,112 tris — heavier than Kenney's but stylistically identical, so mixing Block Bits with City Builder Bits needs no retexturing. |
| **Kenney** Nature Kit | Compatible with friction | Same era, same chunky language, but the **technical odd one out**: *untextured*, 62 flat-colour materials, and shipped as an **isometric/side-scroller kit** (`Isometric/` + `Side/` previews) while the rest of the drop is 3D-platformer. Its flat-shaded look reads slightly cleaner and colder than KayKit's gradient-atlas voxels. Expect a visible seam where KayKit foliage meets Kenney foliage. |
| **Kenney** City Kit (Roads) | Tonal clash | Geometrically compatible (tiles are 8 tris, single colormap atlas), but Kenney paints roads in a **muted desaturated palette** while Block Bits is **saturated gradient**. Roads beside KayKit blocks will read as washed out. Fixable with a saturation bump in the material, not a reskin. |
| **Kenney** City Kit (Industrial) | Tonal clash, same cause | Same Kenney colormap family as Roads. Compatible silhouettes, cooler palette than KayKit's buildings. |
| **Quaternius** Stylized Nature MegaKit | **Clashes badly** | **Do not mix unaltered.** Quaternius targets *"enchanting, Ghibli-inspired"* scenes: smooth curved trunks, soft organic foliage cards, a diffuse map plus a normal map per tree, at up to 5,216 tris. That is a high-fidelity rounded-natural style landing in a chunky voxel scene — the opposite of the block language — and the tri cost (72 k total, 2.5–5.2 k per tree) compounds it. Either commit to a Quaternius-nature look for outdoor areas and treat KayKit as the urban/interior look, or skip the pack. Kenney Nature Kit is the better fit if the block look must hold. |
| **Quaternius** UAL2 | Style-neutral | Animation only — the meshes are grey mannequin proxies. Zero visual clash risk; the only question is whether the 43 clips fit the gameplay. |
| **Kenney** Particle Pack / Mobile Controls / Impact Sounds | Style-neutral | 2D and audio. No style risk. |

## Notes for the import phase (not done here)

- **No `.import` files exist anywhere under `assets/external/`.** Godot will scan this tree the moment the editor opens. Ignore or relocate the `extracted/` trees first, or the project will import ~7,500 files including five parallel model formats and a 5.26 MB `.unitypackage`.
- **Discardable content:** Nature Kit's DAE + STL (658 files), all `fbx (unity)/` duplicates, the `.unitypackage`, and the 96 black-background particle PNGs. That alone removes roughly 120 MB and half the file count while keeping every glTF/GLB plus textures and licences.
- **Quaternius UAL2's folder name contains literal `[` and `]`.** Any PowerShell script touching it needs `-LiteralPath`.
- **Mobile Controls spritesheets** ship TexturePacker `.xml`, which Godot 4 ignores — slice them in Godot or re-export.
- **The itch.io pre-signed URLs expire in 60 seconds.** Re-running `_work/itch6.ps1` is the only way to re-fetch the three itch.io archives; the staged ZIPs are the durable copy.