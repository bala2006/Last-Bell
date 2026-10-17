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
import hashlib
import fnmatch
import filecmp
import json
import struct
import pathlib
import shutil
import sys

from polyhaven_catalog import (
    FAMILIES as POLYHAVEN_FAMILIES,
    DEFERRED,
    TRIANGLE_BUDGETS,
    TEXTURE_BUDGETS,
    budget_class,
)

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
}
# Characters are Rocketbox avatars and animation clips built by tools/humans/bake_humans.gd
# into assets/game/humans/. They are not curated from a pack here, so a family entry would
# write models that no licence rule in tools/verify_asset_manifest.py covers.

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


def polyhaven_source(model_id: str) -> pathlib.Path:
    return SOURCE / "polyhaven" / model_id


def polyhaven_destination(family: str, model_id: str) -> pathlib.Path:
    """Poly Haven props stage under ``props/``, outside the live families.

    ``AssetLibrary.FAMILIES`` drives the arena dressing, and a model in a live
    family must ship a baked ``cache/<family>/<name>.res`` mesh because
    ``AssetLibrary.geometry()`` refuses to read geometry back out of a scene at
    runtime (``tests/asset_geometry.gd`` holds that line). These props have no
    cache mesh yet, so they must not join a live family -- putting them in
    ``assets/game/nature/`` would both break that check and mix Kenney
    attribution with Poly Haven attribution in one directory. PLAN 11 step 3
    promotes them into their real families once the arenas use them and the
    cache bake runs.
    """
    return TARGET / "props" / family / model_id


def polyhaven_files(model_id: str) -> list[pathlib.Path]:
    directory = polyhaven_source(model_id)
    if not directory.is_dir():
        return []
    gltf = directory / f"{model_id}.gltf"
    provenance = directory / "provenance.json"
    if not gltf.is_file() or not provenance.is_file():
        return []
    metadata = json.loads(provenance.read_text(encoding="utf-8"))
    budget = budget_class(model_id)
    if (
        metadata.get("id") != model_id
        or metadata.get("license") != "CC0-1.0"
        or metadata.get("dimensions_unit") != "mm"
        or metadata.get("dimensions_coordinate_system") != "Poly Haven XYZ, Z-up"
        or metadata.get("source_url") != f"https://polyhaven.com/models/{model_id}"
        or metadata.get("license_page_url") != f"https://polyhaven.com/a/{model_id}"
        or metadata.get("budget_class") != budget
        or metadata.get("triangle_budget") != TRIANGLE_BUDGETS[budget]
        or metadata.get("texture_budget") != TEXTURE_BUDGETS[budget]
    ):
        raise ValueError(f"Invalid or stale Poly Haven provenance: {provenance}")
    return sorted(path for path in directory.rglob("*") if path.is_file() and path.suffix.lower() in (".gltf", ".bin", ".jpg", ".png")) + [provenance]


def image_import(path: pathlib.Path) -> str:
    normal = any(token in path.stem.lower() for token in ("nor", "normal"))
    return "\n".join([
        "[remap]", "", 'importer="texture"', 'type="CompressedTexture2D"', "",
        "[deps]", "", f'source_file="res://{path.as_posix()}"', "dest_files=[]", "",
        "[params]", "", "compress/mode=2", "compress/high_quality=true",
        "compress/normal_map=1" if normal else "compress/normal_map=0",
        "mipmaps/generate=true", "mipmaps/limit=-1", "process/fix_alpha_border=true",
        "process/premult_alpha=false", "process/size_limit=0", "detect_3d/compress_to=0", "",
    ])


def scene_import(path: pathlib.Path) -> str:
    source_hash = hashlib.md5(path.read_bytes()).hexdigest()
    imported = f"res://.godot/imported/{path.stem}.gltf-{source_hash}.scn"
    return "\n".join([
        "[remap]", "", 'importer="scene"', "importer_version=1", 'type="PackedScene"', f'path="{imported}"', "",
        "[deps]", "", f'source_file="res://{path.as_posix()}"', f'dest_files=["{imported}"]', "",
        "[params]", "", 'nodes/root_type=""', 'nodes/root_name=""', "nodes/root_script=null",
        "mesh_library/use_node_names_as_mesh_names=false", "array_mesh/deduplicate_surfaces=true",
        "nodes/apply_root_scale=true", "nodes/root_scale=1.0", "nodes/import_as_skeleton_bones=false",
        "nodes/use_name_suffixes=true", "nodes/use_node_type_suffixes=true", "meshes/ensure_tangents=true",
        "meshes/generate_lods=true", "meshes/create_shadow_meshes=true", "meshes/light_baking=1",
        "meshes/lightmap_texel_size=0.2", "meshes/force_disable_compression=false", "skins/use_named_skins=true",
        "animation/import=true", "animation/fps=30", "animation/trimming=false",
        "animation/remove_immutable_tracks=true", "animation/import_rest_as_RESET=false",
        'import_script/path=""', "materials/extract=0", "materials/extract_format=0", 'materials/extract_path=""',
        "gltf/naming_version=2", "gltf/embedded_image_handling=1", "",
    ])


def copy_polyhaven(family: str, model_id: str, files: list[pathlib.Path]) -> None:
    source = polyhaven_source(model_id)
    destination = polyhaven_destination(family, model_id)
    if destination.is_symlink() or (destination.exists() and not destination.resolve().is_relative_to(TARGET.resolve())):
        raise ValueError(f"Unsafe Poly Haven destination: {destination}")
    destination.mkdir(parents=True, exist_ok=True)
    expected = {destination / path.relative_to(source) for path in files}
    changed = False
    for path in files:
        target = destination / path.relative_to(source)
        target.parent.mkdir(parents=True, exist_ok=True)
        if not target.exists() or not filecmp.cmp(path, target, shallow=False):
            shutil.copy2(path, target)
            changed = True
        if target.suffix.lower() in (".jpg", ".png"):
            import_path = target.with_suffix(target.suffix + ".import")
            import_text = image_import(target.relative_to(ROOT))
            if not import_path.exists():
                import_path.write_text(import_text, encoding="utf-8", newline="\n")
        elif target.suffix.lower() == ".gltf":
            import_path = target.with_suffix(target.suffix + ".import")
            existing_import = import_path.read_text(encoding="utf-8") if import_path.exists() else ""
            if 'path="res://.godot/imported/' not in existing_import:
                import_path.write_text(scene_import(target.relative_to(ROOT)), encoding="utf-8", newline="\n")
    for existing in destination.rglob("*"):
        if not existing.is_file():
            continue
        if existing.suffix == ".import" and existing.with_suffix("") not in expected:
            existing.unlink()
            changed = True
        elif existing.suffix.lower() in (".gltf", ".bin", ".jpg", ".png", ".json") and existing not in expected:
            existing.unlink()
            changed = True
    if changed:
        (destination / f"{model_id}.scn").unlink(missing_ok=True)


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
        if not pack.is_dir():
            missing.append(str(spec["pack"]))
            print(f"  {family:<10} NOT STAGED {spec['pack']}")
            continue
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

    for family, models in POLYHAVEN_FAMILIES.items():
        staged = 0
        staged_files = 0
        staged_bytes = 0
        for model_id in models:
            files = polyhaven_files(model_id)
            if not files:
                continue
            staged += 1
            staged_files += len(files)
            staged_bytes += sum(path.stat().st_size for path in files)
            if args.apply:
                copy_polyhaven(family, model_id, files)
        total_files += staged_files
        total_bytes += staged_bytes
        expected = len(models)
        print(f"  {family + ' Poly Haven':<18} {staged:>4}/{expected:<4} models  {staged_files:>4} files  {staged_bytes / 1024 / 1024:>6.2f} MB")
        if staged != expected:
            missing.append(f"Poly Haven {family} ({expected - staged} not staged)")

    for model_id, measurement in DEFERRED.items():
        destination = polyhaven_destination("nature", model_id)
        if not destination.exists():
            continue
        root = (TARGET / "props" / "nature").resolve()
        if destination.is_symlink() or not destination.resolve().is_relative_to(root):
            raise ValueError(f"Unsafe deferred Poly Haven destination: {destination}")
        print(f"  nature Poly Haven DEFERRED {model_id}: {measurement}")
        if args.apply:
            shutil.rmtree(destination)

    print(f"\ntotal: {total_files} files, {total_bytes / 1024 / 1024:.2f} MB")
    if missing:
        print(f"WARNING missing optional sources: {', '.join(missing)}", file=sys.stderr)
    if not args.apply:
        print("dry run - pass --apply to write")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
