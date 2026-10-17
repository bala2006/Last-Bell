# Runtime asset manifest

The shipped replacement art uses the seven CC0 sources below. Commercial redistribution is permitted; attribution is optional. The original license notices are retained in `assets/licenses/`. `assets/game/manifest.json` records the source, author, license file, exact SHA-256, and byte size for every curated source and generated runtime mesh. Verify it with `python tools/verify_asset_manifest.py`.

The final library contains 45 selected models, 38 baked static meshes, seven character atlases, one particle image, two sound samples, and a character palette file: 128 source/cache files, 2,321,127 bytes (import metadata excluded). Unused raw packs and archives are excluded from version control and exports.

`.gitattributes` disables line-ending conversion for runtime assets. This preserves upstream GLTF bytes and generated palette data exactly on Windows and Linux; the manifest generator itself writes canonical LF JSON. Hashes were checked against the Git index after switching the primary Windows checkout, as well as against the working files.

| Source | Author | Selected content and use | Retained license |
|---|---|---|---|
| [Block Bits](https://kaylousberg.com/game-assets/block-bits) | Kay Lousberg | 13 GLTF models; every arena surface, fitted prop geometry, rooftop equipment | `kaykit-block-bits.txt` |
| [Furniture Bits](https://kaylousberg.com/game-assets/furniture-bits) | Kay Lousberg | Seven GLTF models; desks, chairs, beds, shelves, books, cushions | `kaykit-furniture-bits.txt` |
| [City Builder Bits](https://kaylousberg.com/game-assets/city-builder-bits) | Kay Lousberg | 11 GLTF models; vehicles, office skyline, benches, lights, bins, water tower | `kaykit-city-builder-bits.txt` |
| [Nature Kit](https://kenney.nl/assets/nature-kit) | Kenney | Seven GLB models; all trees, sparse ground plants, flowers, rocks and cacti | `kenney-nature-kit.txt` |
| [Blocky Characters](https://kenney.nl/assets/blocky-characters) | Kenney | Seven human variants: b, e, f, j, k, p, q; actual six-part bodies and source facial textures | `kenney-blocky-characters.txt` |
| [Particle Pack](https://kenney.nl/assets/particle-pack) | Kenney | `star_04.png`, renamed `effects/impact-star.png`; pooled gameplay impacts | `kenney-particle-pack.txt` |
| [Impact Sounds](https://kenney.nl/assets/impact-sounds) | Kenney | Two OGG samples renamed `audio/tag-impact.ogg` and `audio/landing.ogg`; existing hit and landing cues | `kenney-impact-sounds.txt` |

## Acquisition and modifications

These files were selected from the official-pack downloads already staged on the graphics foundation branch. No upstream release number is embedded in those snapshots; the per-file hashes identify the exact content used. Official source/license pages were checked during implementation. This repository does not claim a reproducible network downloader or redistribute the complete downloaded packs.

`tools/build_asset_library.py --apply` curates an explicit allowlist from local `assets/external/<publisher>/<pack>/` staging. Source GLTF sidecars and GLB external textures retain their relative paths. Repeated curation preserves import metadata and generated character palette data. A fresh clone already contains all required curated source files; raw staging is optional.

`tools/bake_graphics.gd` flattens all source mesh nodes and surfaces into one vertex-colored static mesh per selected model, preserving transforms and sampling the source atlas. The baked resources avoid CPU readback of platform-compressed textures at runtime. Source atlases and GLTF/GLB files remain available for rebuilding. Repeating the bake produced byte-identical manifest hashes.

Structural Block Bits templates are simplified to 12 triangles per cube while retaining sampled source gradients, then recolored by the arena palette and culled at voxel boundaries. Original decorative cubes cost hundreds of triangles (grass 520, bricks_A 844, stone 1,248, metal 672, wood 1,168). Furniture, vehicles, trees and other hero props retain their imported geometry. Nature surfaces are consolidated and foliage colors follow each arena theme. No source resource is mutated in place.

Characters retain all six imported parts (72 source triangles per model, no skin/skeleton), fitted to the established animation pivots. Their atlases use a 256-pixel import limit with mipmaps. Shared shaders recolor shirt, pants, skin and hair using per-instance parameters; model selection is deterministic from the existing look dictionary. Seven human variants with distinct skin/hair regions were retained. Robot, masked, alien and bald variants were excluded to keep cosmetic recoloring consistent. Source models contain 27 object-animation clips; runtime poses use the game's native animation system, not those clips.

## Evaluated alternatives

| Candidate | Decision |
|---|---|
| [Kenney City Kit Roads](https://kenney.nl/assets/city-kit-roads) | Not shipped. Existing roads define collision/navigation; fitted Block Bits surfaces preserve their exact widths and junctions. City Builder supplies vehicles and urban details. |
| [Kenney City Kit Industrial](https://kenney.nl/assets/city-kit-industrial) | Not shipped. Existing prison structures retain their collision footprint, with Block Bits surfaces, guard-tower trim and City Builder utility props. |
| [Kenney Mobile Controls](https://kenney.nl/assets/mobile-controls) | Not shipped. Existing game-specific glyphs, hitboxes and control positions remain readable and compatible; no UI icon replacement was needed. |
| [Quaternius Universal Animation Library 2](https://quaternius.com/packs/universalanimationlibrary2.html) | The staged free Standard GLB has a 65-joint skinned rig, 43 clips and 13,744 mesh triangles. Kenney uses object transforms and zero skins; it cannot consume this skeleton without re-rigging. Not shipped. No paid tier accessed. |
| [Quaternius Universal Animation Library](https://quaternius.com/packs/universalanimationlibrary.html) | Not selected: another skeletal retargeting path would add a second animation authority without improving compatibility with the chosen object rigs. |
| [Quaternius Stylized Nature MegaKit](https://quaternius.com/packs/stylizednaturemegakit.html) | Not shipped. The detailed textured trees differ from the chosen faceted toy silhouettes; Kenney supplies the required foliage at lower complexity. |

The older foundation draft incorrectly described Kenney bodies as unused and listed 48 triangles per body and 2,849 per UAL2 rig. Actual GLB accessor/index counts were checked; the counts above replace those estimates.
