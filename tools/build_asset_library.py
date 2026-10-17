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
import filecmp
import json
import struct
import pathlib
import shutil
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
SOURCE = ROOT / "assets" / "external"
TARGET = ROOT / "assets" / "game"

# Each family is a reviewed subset. Patterns are fnmatch globs matched against the
# model basename. Keep these small and batch imported models through AssetLibrary.
FAMILIES: dict[str, dict[str, object]] = {
    "blocks": {"pack": "kaykit/block-bits", "include": ["metal", "grass", "dirt", "stone", "wood", "sand_A", "gravel", "bricks_A", "glass", "colored_block_yellow", "colored_block_blue", "colored_block_red", "colored_block_green"], "note": "All arena surfaces, props and rooftop machinery."},
    "furniture": {"pack": "kaykit/furniture-bits", "include": ["book_set", "shelf_A_small", "pillow_A", "table_small", "table_medium_long", "chair_A", "bed_single_A"], "note": "Classroom, cubicle and cell details."},
    "city": {"pack": "kaykit/city-builder-bits", "include": ["bench", "car_sedan", "car_police", "box_A", "building_A", "building_C", "building_F", "streetlight", "trash_A", "watertower", "dumpster"], "note": "Skyline, seating, lights and utilities."},
    "nature": {"pack": "kenney/nature-kit", "include": ["tree_blocks", "tree_cone", "grass_large", "flower_yellowA", "plant_bushSmall", "cactus_short", "rock_largeA"], "note": "Trees at authoritative tree positions and exterior plants."},
    "characters": {"pack": "kenney/blocky-characters", "include": ["character-" + letter for letter in "befjkpq"], "note": "Human object rigs with distinct skin/hair masks and 27 source clips."},
}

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
        if model.suffix.lower() in (".gltf", ".glb"):
            if model.suffix.lower() == ".glb":
                data = model.read_bytes()
                size = struct.unpack_from("<I", data, 12)[0]
                document = json.loads(data[20:20 + size])
            else:
                document = json.loads(model.read_text())
            for resource in document.get("buffers", []) + document.get("images", []):
                uri = resource.get("uri", "")
                if uri and not uri.startswith("data:"):
                    sidecar = (model.parent / uri).resolve()
                    if not sidecar.is_relative_to(model.parent.resolve()) or not sidecar.is_file():
                        raise ValueError(f"Invalid sidecar in {model}: {uri}")
                    keep.add(sidecar)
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
            if out.is_symlink() or (out.exists() and not out.resolve().is_relative_to(TARGET.resolve())):
                raise ValueError(f"Unsafe runtime destination: {out}")
            out.mkdir(parents=True, exist_ok=True)
            model_base = next(iter(sorted(models))).parent
            destinations = {out / path.relative_to(model_base): path for path in files}
            for existing in sorted(out.rglob("*"), reverse=True):
                if family == "characters" and existing.name == "palette.json":
                    continue  # Generated by bake_graphics.gd; source curation preserves it.
                if existing.is_file() and existing not in destinations:
                    source_file = pathlib.Path(str(existing).removesuffix(".import"))
                    if not (existing.suffix == ".import" and source_file in destinations):
                        existing.unlink()
                elif existing.is_dir() and not any(existing.iterdir()):
                    existing.rmdir()
            for destination, path in destinations.items():
                destination.parent.mkdir(parents=True, exist_ok=True)
                if not destination.exists() or not filecmp.cmp(path, destination, shallow=False):
                    shutil.copy2(path, destination)

    print(f"\ntotal: {total_files} files, {total_bytes / 1024 / 1024:.2f} MB")
    if missing:
        print(f"WARNING no matches for: {', '.join(missing)}", file=sys.stderr)
    if not args.apply:
        print("dry run - pass --apply to write")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
