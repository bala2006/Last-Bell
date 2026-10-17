# Asset Manifest

Provenance, licensing, and usage for every third-party asset in Last Bell.

**Every asset below is CC0 1.0 Universal.** No attribution is legally required, and
commercial use and redistribution are permitted without conditions. The "credit
Kenney / Kay Lousberg / Quaternius" lines in each pack's `License.txt` are explicitly
marked as *not* mandatory. This project credits them anyway, in this file.

Staged sources live in `assets/external/<publisher>/<pack>/`. That tree is hidden from
Godot via `assets/external/.gdignore` — it is raw pack data, not runtime content.
Curated runtime assets go to `assets/game/<family>/` and **are** tracked.

Full per-file detail, download URLs and the reproducible download scripts are in
`assets/external/_MANIFEST_DRAFT.md`.

---

## Retained packs

| # | Pack | Publisher | Staged at | Content | Licence evidence |
|---|---|---|---|---|---|
| 1 | Blocky Characters | Kenney | `kenney/blocky-characters/` | 18 GLB, 27 clips each | `License.txt`: *"Creative Commons Zero, CC0"* |
| 2 | Block Bits | KayKit | `kaykit/block-bits/` | 40 glTF + 1×1024² atlas | `License.txt` + page: *"Free for personal and commercial use, no attribution required. (CC0 Licensed)"* |
| 3 | Furniture Bits | KayKit | `kaykit/furniture-bits/` | 53 glTF + atlas | `License.txt`, same |
| 4 | Nature Kit | Kenney | `kenney/nature-kit/` | 329 GLB | `License.txt` |
| 5 | City Builder Bits | KayKit | `kaykit/city-builder-bits/` | 41 glTF + atlas | `License.txt`, same |
| 6 | City Kit (Roads) | Kenney | `kenney/city-kit-roads/` | 95 GLB | `License.txt` |
| 7 | City Kit (Industrial) | Kenney | `kenney/city-kit-industrial/` | 37 GLB | `License.txt` |
| 8 | Particle Pack | Kenney | `kenney/particle-pack/` | 192 PNG | `License.txt` |
| 9 | Mobile Controls | Kenney | `kenney/mobile-controls/` | 948 PNG + 462 SVG | `License.txt` |
| 10 | Impact Sounds | Kenney | `kenney/impact-sounds/` | 130 OGG | `License.txt` |
| 11 | Universal Animation Library 2 | Quaternius | `quaternius/universal-animation-library-2/` | 3 GLB, rigged, 43 clips | `License.txt` |

## Dropped

| Pack | Reason |
|---|---|
| Quaternius — Stylized Nature MegaKit | Downloaded successfully but **not used**. Three independent reasons: the free tier ships only **68 of 116** models (PRO and SOURCE tiers are paid); the 43 source textures alone were **77.5 MB**, over half the staged budget; and its smooth, normal-mapped trunks (up to 5,216 tris/tree) are a visible style break against this game's chunky voxel look. **Substituted by Kenney Nature Kit**, which covers vegetation at a median 88 tris and is style-compatible. |

---

## Rig compatibility — the binding constraint on characters

This is the single most important technical fact about this asset drop.

| Pack | Skins | Clips | Classification |
|---|---|---|---|
| **Quaternius UAL2** | 1 skin, **65 joints** | 43 per GLB | **The only true skinned rig here.** Universal humanoid, built for retargeting. |
| **Kenney Blocky Characters** | **0 skins** | 27 per GLB | **Rigless, object-level.** 8 nodes (`root`, `leg-left`, `leg-right`, `torso`, `arm-left`, `arm-right`, `head`) animated by node transform. |
| All environment packs | 0 | 0 | Static |

**Consequence:** Kenney's Blocky Characters and Quaternius's animation library are
**incompatible**. Kenney's clips are baked to an 8-node hierarchy, not to a skeleton, so
they cannot be retargeted onto a different mesh — and UAL2's 65-joint rig is not Kenney's
shape. Pairing "Kenney bodies + Quaternius animation" as originally scoped is not
possible without re-rigging.

**Decision taken:** keep the existing procedural avatar rig and upgrade its *materials*
and animation polish only. This preserves the cosmetics/save system exactly and avoids a
rig-conversion project that would not pay for itself. UAL2 remains staged should a future
character rebuild be warranted.

---

## Triangle budget

Everything here is low-poly, which is what makes the mobile target reachable.

| Pack | min | median | max | total |
|---|---|---|---|---|
| Kenney Blocky Characters | 48 | 48 | 48 | 864 |
| KayKit Furniture Bits | 16 | 99 | 447 | 6,209 |
| Kenney Nature Kit | 1 | 88 | 759 | 42,246 |
| KayKit Block Bits | 32 | 373 | 833 | 14,445 |
| KayKit City Builder Bits | 5 | 331 | 1,112 | 14,625 |
| Kenney City Kit Roads | 8 | 65 | 655 | 9,096 |
| Kenney City Kit Industrial | 48 | **958** | **2,710** | 37,116 |
| Quaternius UAL2 (per rig) | 2,849 | 2,849 | 2,849 | 5,698 |

City Kit Industrial's buildings are the heaviest thing in the drop and need LODs.

---

## Materials and draw calls

| Pack | Materials | Textures | Verdict |
|---|---|---|---|
| KayKit Block / Furniture / City Builder | **1 each** | one shared 1024² atlas | **Best.** ~18 KB per pack, one draw call per family. |
| Quaternius UAL2 | few | small | Fine — a handful of rigs, not batched geometry. |
| Kenney Nature Kit | **62** | none (flat `baseColorFactor`) | **Worst in the drop.** Up to 6 draw calls per prop, flat colours. Must be batched or used sparingly. |
| Kenney City Kit Roads / Industrial | many | small | Needs batching; buildings dominate. |

The current build already ships **123 unique materials**, which is a measured cost in a
fill-rate-bound frame. KayKit's one-material-per-family model is the target;
Kenney Nature Kit used as-is would make the problem worse.

---

## Staging hygiene

- 7,578 files / 455 MB as downloaded → **4,408 files / 59.5 MB** staged.
- Removed redundant parallel formats (886 FBX, 701 OBJ, 329 DAE, 329 STL, 701 MTL)
  that shadowed the glTF/GLB.
- Dropped the Quaternius Nature MegaKit (see above), removing 77.5 MB.
- itch.io serves 20 KB HTML interstitials under a `.zip` name. Every archive is
  checked for the `50 4B` magic bytes, so a "successful" download cannot silently
  be a web page. Reproducible scripts are in `assets/external/_work/`.

## Where these are used

Not yet integrated. Intended targets, per `docs/graphics-overhaul.md`:

| Pack | Intended use |
|---|---|
| KayKit Block Bits | Architectural accents and structural detail on all four arenas |
| KayKit Furniture Bits | School desks, office workstations, prison and stadium interiors |
| KayKit City Builder Bits | Office skyline, urban dressing, stadium exterior |
| Kenney Nature Kit | Foliage replacement, batched into MultiMesh |
| Kenney City Kit Roads | Schoolyard bus loop, office parking, prison access roads |
| Kenney City Kit Industrial | Prison utility and industrial structures |
| Kenney Particle Pack | Tagging, knockback, power and checkpoint feedback |
| Kenney Mobile Controls | Touch control glyphs (hitboxes unchanged) |
| Kenney Impact Sounds | Hit, collision and interaction feedback |
| Kenney Blocky Characters | **Not used** — rig incompatibility, see above |
| Quaternius UAL2 | **Not used** — retained for a future character rebuild |