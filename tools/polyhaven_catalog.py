"""Reviewed Poly Haven model selection for the runtime asset library.

`FAMILIES` is the allow-list that `tools/fetch_polyhaven.py` downloads and
`tools/build_asset_library.py` curates into ``assets/game/props/<family>/<id>/``.
The ``props/`` prefix keeps staged props out of ``AssetLibrary.FAMILIES`` until
PLAN 11 step 3 wires them into the arenas and bakes their cache meshes.
`DEFERRED` records selection decisions that were measured and rejected; nothing
in it is downloaded or curated.

Budget classes come from PLAN section 4.6 and are written into each model's
``provenance.json`` by the fetcher, so the bake reads one authoritative source
instead of keeping its own copy of the numbers.
"""

FAMILIES = {
    "nature": "shrub_01 shrub_02 shrub_03 shrub_04 grass_medium_01 grass_medium_02 boulder_01 rock_07 rock_09".split(),
    "street": "street_lamp_01 street_lamp_02 modular_electricity_poles fire_hydrant concrete_road_barrier concrete_road_barrier_02 utility_box_01 utility_box_02 power_box_01 metal_trash_can trashbag modular_street_seating modular_chainlink_fence covered_car old_tyre WetFloorSign_01".split(),
    "containers": "Barrel_01 Barrel_02 cardboard_box_01 wooden_crate_01 wooden_crate_02 plastic_crate_01 plastic_crate_02 plastic_crate_03".split(),
}

# Measured 2026-10-17 from the staged 1K glTF (index counts divided by three).
# Every Poly Haven tree is photogrammetry: LOD0 is one to three orders of
# magnitude over the 25k tree budget, and the seven payloads total 1.79 GB of
# glTF, which is 3.6x the whole 500 MB build budget. They cannot ship as-is.
# PLAN 11 step 3b owns the fix (a simplification pass plus the 2-sided impostor
# the tree budget already calls for) and re-adds them here when it lands.
DEFERRED = {
    "pine_tree_01": "17,182,252 tris, 905 MB glTF",
    "fir_tree_01": "6,982,937 tris, 456 MB glTF",
    "jacaranda_tree": "3,863,832 tris, 199 MB glTF",
    "island_tree_03": "2,085,320 tris, 76 MB glTF",
    "tree_small_02": "2,062,487 tris, 91 MB glTF",
    "island_tree_01": "1,599,403 tris, 58 MB glTF",
    "island_tree_02": "1,072,213 tris, 39 MB glTF",
}

# PLAN 4.6: hero props < 15k triangles and 2K textures, repeated props < 5k and
# 1K, trees < 25k with at least three generated LOD levels plus an impostor.
TRIANGLE_BUDGETS = {"hero": 15000, "repeated": 5000, "tree": 25000}
TEXTURE_BUDGETS = {"hero": 2048, "repeated": 1024, "tree": 1024}
# `covered_car` is the one prop read at close range as parked-car cover, and the
# only model PLAN 4.4 calls out by name as a fallback asset.
HERO_IDS = {"covered_car"}


def budget_class(model_id: str) -> str:
    if model_id in DEFERRED:
        return "tree"
    return "hero" if model_id in HERO_IDS else "repeated"


def known_ids() -> list[str]:
    return sorted(model_id for models in FAMILIES.values() for model_id in models)
