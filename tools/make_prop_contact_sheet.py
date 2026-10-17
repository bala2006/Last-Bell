"""Compose the contact sheet of every baked Poly Haven prop from its own render.

The renders come from tools/render_baked_props.gd, which instantiates the baked
.scn files and frames them from the visual_bounds metadata the bake wrote. This
tool refuses to build a sheet unless every baked .scn has a render, so the sheet
is also a coverage check over the families in tools/polyhaven_catalog.py.
"""
from __future__ import annotations

import json
import pathlib

from PIL import Image, ImageDraw, ImageFont
from polyhaven_catalog import FAMILIES

ROOT = pathlib.Path(__file__).resolve().parents[1]
RENDER_DIR = ROOT / ".audit/baked-props"
RENDER_INDEX = RENDER_DIR / "index.json"
SHEET = ROOT / ".audit/polyhaven-contact-sheet.png"
COLUMNS = 6
RENDER_SIZE = (360, 270)
LABEL_HEIGHT = 42
BACKGROUND = "#181c22"
LABEL_COLOR = "#e6ebf2"
META_COLOR = "#9aa6b4"


def baked_models() -> list[tuple[str, str]]:
    found: list[tuple[str, str]] = []
    root = ROOT / "assets/game/props"
    for family in FAMILIES:
        family_dir = root / family
        if not family_dir.is_dir():
            raise RuntimeError(f"Missing staged family: {family_dir}")
        for directory in sorted(family_dir.iterdir()):
            if (directory / f"{directory.name}.scn").is_file():
                found.append((family, directory.name))
    return found


def main() -> int:
    entries = json.loads(RENDER_INDEX.read_text(encoding="utf-8"))
    rendered = {(entry["family"], entry["id"]): entry for entry in entries}
    baked = baked_models()
    missing = [model for model in baked if model not in rendered]
    extra = [model for model in rendered if model not in baked]
    if missing:
        raise RuntimeError(f"Baked models without a render: {missing}")
    if extra:
        raise RuntimeError(f"Renders without a baked model: {extra}")
    font = ImageFont.load_default()
    rows = (len(baked) + COLUMNS - 1) // COLUMNS
    sheet = Image.new("RGB", (COLUMNS * RENDER_SIZE[0], rows * (RENDER_SIZE[1] + LABEL_HEIGHT)), BACKGROUND)
    draw = ImageDraw.Draw(sheet)
    for index, model in enumerate(baked):
        family, asset_id = model
        entry = rendered[model]
        x = index % COLUMNS * RENDER_SIZE[0]
        y = index // COLUMNS * (RENDER_SIZE[1] + LABEL_HEIGHT)
        with Image.open(RENDER_DIR / entry["render"]) as render:
            sheet.paste(render.convert("RGB"), (x, y))
        metres = " x ".join(f"{value:.2f}" for value in entry["baked_m"])
        draw.text((x + 6, y + RENDER_SIZE[1] + 2), f"{family} / {asset_id}", fill=LABEL_COLOR, font=font)
        draw.text((x + 6, y + RENDER_SIZE[1] + 15), f"baked {metres} m", fill=META_COLOR, font=font)
        draw.text((x + 6, y + RENDER_SIZE[1] + 28), f"{entry['triangles_lod0']} tris at LOD0", fill=META_COLOR, font=font)
    SHEET.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(SHEET)
    print(f"POLYHAVEN_CONTACT_SHEET_PASS models={len(baked)} path={SHEET.relative_to(ROOT).as_posix()}")
    return 0 if baked else 1


if __name__ == "__main__":
    raise SystemExit(main())
