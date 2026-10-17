"""Pack ambientCG PBR sets into the arena surface texture arrays.

Writes assets/game/surfaces/{albedo,normal,orm}.jpg as 7x3 grids of 1024px layers that
Godot imports as Texture2DArray (VRAM compressed, mipmapped):

    albedo  sRGB colour. Tintable layers are converted to luminance so per-block paint
            colours in assets/shaders/arena_pbr.gdshader read correctly.
    normal  tangent-space normal, OpenGL convention (+Y up).
    orm     R ambient occlusion, G roughness, B metalness.

Layer order is a contract with src/world/surface_materials.gd (LAYERS).

    python tools/build_surface_textures.py
"""
from __future__ import annotations

import json
import pathlib

import numpy as np
from PIL import Image

ROOT = pathlib.Path(__file__).resolve().parent.parent
SOURCE = ROOT / "assets" / "external" / "ambientcg"
TARGET = ROOT / "assets" / "game" / "surfaces"
SIZE = 1024
COLUMNS, ROWS = 7, 3
# (ambientCG id, convert albedo to luminance for tinting)
LAYERS = [
    ("Grass004", False), ("Ground037", False), ("Rock051", False), ("PavingStones150", False),
    ("PavingStones138", False), ("WoodFloor043", False), ("Bark012", False), ("Ground054", False),
    ("Gravel043", False), ("Bricks097", False), ("PaintedMetal004", True), ("PaintedPlaster017", True),
    ("Concrete034", False), ("Asphalt033", True), ("Carpet016", True), ("Marble012", False),
    ("Metal012", False), ("Tiles139", False), ("Plastic010", True), ("Rubber004", True), ("Grass001", False),
]


def channel(material: str, name: str, mode: str, default: int | None = None) -> Image.Image:
    path = SOURCE / material / f"{material}_1K-JPG_{name}.jpg"
    if not path.is_file():
        if default is None:
            raise FileNotFoundError(f"{path} missing; download https://ambientcg.com/get?file={material}_1K-JPG.zip")
        return Image.new(mode, (SIZE, SIZE), default)
    return Image.open(path).convert(mode).resize((SIZE, SIZE), Image.Resampling.LANCZOS)


def albedo(material: str, tintable: bool) -> Image.Image:
    color = channel(material, "Color", "RGB")
    if not tintable:
        return color
    rgb = np.asarray(color, dtype=np.float32) / 255.0
    luminance = rgb @ np.array([0.2126, 0.7152, 0.0722], dtype=np.float32)
    # Normalise to a light neutral base so the block tint sets the final paint colour.
    luminance = np.clip(luminance / max(float(np.percentile(luminance, 90)), 1e-4) * 0.86, 0.0, 1.0)
    grey = (luminance * 255.0).astype(np.uint8)
    return Image.fromarray(np.dstack([grey, grey, grey]), "RGB")


def orm(material: str) -> Image.Image:
    ao = channel(material, "AmbientOcclusion", "L", 255)
    rough = channel(material, "Roughness", "L")
    metal = channel(material, "Metalness", "L", 0)
    return Image.merge("RGB", (ao, rough, metal))


IMPORT = """[remap]

importer="2d_array_texture"
type="CompressedTexture2DArray"

[params]

compress/mode=2
compress/high_quality={high}
compress/lossy_quality=0.7
compress/hdr_compression=1
compress/channel_pack=0
mipmaps/generate=true
mipmaps/limit=-1
slices/horizontal={columns}
slices/vertical={rows}
"""


def main() -> int:
    assert len(LAYERS) == COLUMNS * ROWS
    TARGET.mkdir(parents=True, exist_ok=True)
    sheets = {name: Image.new("RGB", (COLUMNS * SIZE, ROWS * SIZE)) for name in ("albedo", "normal", "orm")}
    for index, (material, tintable) in enumerate(LAYERS):
        x, y = (index % COLUMNS) * SIZE, (index // COLUMNS) * SIZE
        sheets["albedo"].paste(albedo(material, tintable), (x, y))
        sheets["normal"].paste(channel(material, "NormalGL", "RGB"), (x, y))
        sheets["orm"].paste(orm(material), (x, y))
    for name, image in sheets.items():
        path = TARGET / f"{name}.jpg"
        image.save(path, quality=96 if name == "normal" else 93, subsampling=0)
        import_file = path.with_name(path.name + ".import")
        if not import_file.exists():
            import_file.write_text(IMPORT.format(columns=COLUMNS, rows=ROWS, high="true" if name == "normal" else "false"), encoding="utf-8", newline="\n")
    (TARGET / "layers.json").write_text(json.dumps([material for material, _ in LAYERS], indent=1) + "\n", encoding="utf-8", newline="\n")
    print(f"SURFACES layers={len(LAYERS)} size={SIZE} -> {TARGET.relative_to(ROOT).as_posix()}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
