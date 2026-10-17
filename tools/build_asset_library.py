"""Curate staged third-party packs into the runtime asset library.

Copies a reviewed subset of each pack into ``assets/game/<family>/`` so that Godot
imports a small, predictable tree instead of several thousand raw pack files.

Selection is an explicit allow-list, never "copy everything", so the runtime set stays
reviewable and the draw-call budget stays bounded. Run:

    python tools/build_asset_library.py            # report what would change
    python tools/build_asset_library.py --apply    # copy for real

Source packs live in ``assets/external/`` and are hidden from Godot by
``assets/external/.gdignore``. Everything written here is tracked by git.
"""
from __future__ import annotations

import argparse
import fnmatch
import pathlib
import shutil
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
SOURCE = ROOT / "assets" / "external"
TARGET = ROOT / "assets" / "game"

# Each family is a reviewed subset. Patterns are fnmatch globs matched against the
# model basename. Keep these small: every added family is material and draw-call cost
# inside a frame that already ships 123 unique materials.
FAMILIES: dict[str, dict[str, object]] = {
    # KayKit Block Bits - voxel building blocks. One shared 1024 atlas, one material.
    "blocks": {
        "pack": "kaykit/block-bits",
        "include": [
            "bricks_A", "bricks_B", "dirt", "dirt_with_grass", "glass", "grass",
            "gravel", "gravel_with_grass", "metal", "sand_A", "sand_B", "stone",
            "stone_dark", "stone_with_copper", "stone_with_gold", "wood",
            "colored_block_*", "decorative_block_*", "striped_block_*", "tree",
            "water", "lava", "prototype",
        ],
        "note": "Structural blocks and colour accents for every arena.",
    },
    # KayKit Furniture Bits - interiors. Shared atlas with blocks.
    "furniture": {
        "pack": "kaykit/furniture-bits",
        "include": [
            "chair_A", "chair_B", "chair_C", "chair_stool", "chair_stool_wood",
            "chair_A_wood", "chair_B_wood", "table_low", "table_medium",
            "table_medium_long", "table_small", "shelf_A_small", "shelf_A_big",
            "shelf_B_small", "shelf_B_large", "shelf_B_large_decorated",
            "cabinet_small", "cabinet_small_decorated", "cabinet_medium",
            "cabinet_medium_decorated", "book_set", "book_single",
            "couch", "couch_pillows", "armchair", "bed_single_A", "bed_single_B",
            "lamp_table", "lamp_standing", "pictureframe_*", "rug_*",
            "pillow_A", "pillow_B", "plant_*",
        ],
        "note": "School classrooms, office cubicles, prison cells, stadium rooms.",
    },
    # KayKit City Builder Bits - urban dressing. Shared atlas with blocks.
    "city": {
        "pack": "kaykit/city-builder-bits",
        "include": [
            "building_A", "building_B", "building_C", "building_D", "building_E",
            "building_F", "building_G", "building_H",
            "base", "bench", "bush", "car_hatchback", "car_police", "car_sedan",
            "car_stationwagon", "car_taxi", "dumpster", "firehydrant",
            "streetlight", "trafficlight_A", "trafficlight_B", "trafficlight_C",
            "trash_A", "trash_B", "watertower", "box_A", "box_B",
            "road_corner", "road_corner_curved", "road_junction", "road_straight",
            "road_straight_crossing", "road_tsplit",
        ],
        "note": "Office skyline and parking, schoolyard bus loop, prison access road.",
    },
    # Kenney Nature Kit - voxel foliage and rock. Flat colours, 62 materials in the
    # raw pack, so only the highest-value shapes are taken and they must be batched
    # into MultiMesh by the arena builders.
    "nature": {
        "pack": "kenney/nature-kit",
        "include": [
            "tree_*", "log_*", "stump_*", "bush_*", "rock_*", "rockFlat_*",
            "plant_*", "flower_*", "grass_*", "mushroom_*", "cliff_*",
            "sign_*", "fence_*", "bench_*", "campfire_*", "cactus_*",
            "water_*", "bridge_wood*", "bridge_stone*",
        ],
        "note": "Foliage and terrain dressing. Batch into MultiMesh; never individual nodes.",
    },
}

# Files that belong with a model: its textures and any sidecar glTF buffers.
SIDECAR_SUFFIXES = (".png", ".jpg", ".bin")


def matches(name: str, patterns: list[str]) -> bool:
    return any(fnmatch.fnmatch(name, pattern) for pattern in patterns)


def collect(pack_dir: pathlib.Path, patterns: list[str]) -> list[pathlib.Path]:
    """Every model whose basename matches, plus the sidecar files it needs."""
    if not pack_dir.is_dir():
        return []
    models = sorted(
        path
        for path in pack_dir.rglob("*")
        if path.is_file() and path.suffix.lower() in (".gltf", ".glb")
        and matches(path.stem, patterns)
    )
    keep: set[pathlib.Path] = set(models)
    for model in models:
        if model.suffix.lower() == ".gltf":
            # .gltf references its buffers and images by relative name.
            for sibling in model.parent.iterdir():
                if sibling.is_file() and sibling.suffix.lower() in SIDECAR_SUFFIXES:
                    keep.add(sibling)
    return sorted(keep)


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--apply", action="store_true", help="write the files")
    args = parser.parse_args()

    if not SOURCE.is_dir():
        print(f"no staged packs at {SOURCE}", file=sys.stderr)
        return 1

    total_files = 0
    total_bytes = 0
    missing: list[str] = []

    for family, spec in FAMILIES.items():
        pack = SOURCE / str(spec["pack"])
        files = collect(pack, list(spec["include"]))
        if not files:
            missing.append(str(spec["pack"]))
            print(f"  {family:<10} NO MATCHES in {spec['pack']}")
            continue
        models = {f for f in files if f.suffix.lower() in (".gltf", ".glb")}
        size = sum(f.stat().st_size for f in files)
        total_files += len(files)
        total_bytes += size
        print(
            f"  {family:<10} {len(models):>4} models  {len(files):>4} files  "
            f"{size / 1024 / 1024:>6.2f} MB   <- {spec['note']}"
        )

        if args.apply:
            out = TARGET / family
            if out.exists():
                shutil.rmtree(out)
            out.mkdir(parents=True, exist_ok=True)
            for path in files:
                shutil.copy2(path, out / path.name)

    print(f"\ntotal: {total_files} files, {total_bytes / 1024 / 1024:.2f} MB")
    if missing:
        print(f"WARNING no matches for: {', '.join(missing)}", file=sys.stderr)
    if not args.apply:
        print("dry run - pass --apply to write")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())