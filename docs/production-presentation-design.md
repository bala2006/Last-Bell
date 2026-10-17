# Production presentation design

The previous asset pass preserved movement and reduced rendering cost, but removed surface detail, corner shading and sky variation. This pass keeps the imported art and authoritative arena data, then restores detail through materials, shading and authored dressing.

## Work checklist

- [x] Ground: trace arena loading, native ownership, menu flow and existing checks.
- [x] Sketch: compare asset-built diorama with legacy textured terrain; compare a compact club menu with a full-width match briefing.
- [x] Agree: select the diorama and compact menu without an approval checkpoint.
- [ ] Implement: terrain detail, contextual props, sky, safe menus and match controls.
- [ ] Verify: collision/data parity, gameplay, menus, rendered desktop/touch layouts and export.
- [ ] Scrap or revise any part that fails runtime or visual checks.

## Caller and ownership

`game.gd` continues to call `asset_surfaces.build(world, arena)`, map dressing, and `forest_art.build(world)`. Terrain remains one shared material over bounded native chunks. The native mesher owns exposed-face culling and corner occlusion; the material owns small-scale visual patterns. Imported models remain cached and grouped by model and region.

Screens keep their existing `build`, `on_show`, navigation and game actions. `screen.gd` owns common safe margins; the shared kit owns button/focus styling. Home explains solo bot play and local Wi-Fi and keeps one dominant Play action. Rules and alerts stay beside the play area.

## Synthesis decision

Three parallel readers traced arena, UI and release behavior. The asset-built diorama won on consistent art, bounded geometry, readable collision and fewer competing systems. Restore surface detail and cloud/star appearance from the textured alternative without restoring the legacy terrain authority. The compact club menu won because it leaves the improved arena visible; adopt explicit mode information and a visible settings return action from the briefing alternative. The parent reviewed both design pairs against gameplay invariants, clarity, rendering budget, interface depth and verifiability. The design comparison used the current model.

The design adds no public loading stages or compatibility wrappers. World cells, navigation, collision, save IDs, cosmetic ownership and gameplay randomness retain their existing authorities.

## Accepted tradeoffs

- Small material patterns and vertex occlusion preserve detailed surfaces with simple cube geometry.
- Low mobile quality keeps unshaded materials, reduced visibility ranges and no terrain shadows.
- Decorative details occupy existing solid structures or remain low enough to read as vegetation.
- Simulated touch screenshots establish layout only; real device performance needs a connected phone.

## Verification record

Results and release limitations are recorded after testing in `production-presentation-report.md`.
