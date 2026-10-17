"""Fetch Microsoft Rocketbox avatars (MIT) and produce runtime textures.

Downloads the source FBX and 2K TGA maps into assets/external/rocketbox/<name>/ and
writes 1K runtime textures to assets/game/humans/<name>/:

    body_color.jpg  head_color.jpg   albedo (sRGB)
    body_normal.png head_normal.png  tangent-space normal
    body_spec.jpg   head_spec.jpg    specular intensity (shader derives roughness)
    opacity.png                      hair / eyelash card RGBA

The FBX is staged for tools/humans/bake_humans.gd, which writes the bundled skinned
scene and retargeted animation library next to the textures.

    python tools/humans/fetch_humans.py
"""
from __future__ import annotations

import concurrent.futures
import json
import pathlib
import shutil
import urllib.request

from PIL import Image

ROOT = pathlib.Path(__file__).resolve().parents[2]
SOURCE = ROOT / "assets" / "external" / "rocketbox"
TARGET = ROOT / "assets" / "game" / "humans"
RAW = "https://raw.githubusercontent.com/microsoft/Microsoft-Rocketbox/master/Assets/Avatars/"
API = "https://api.github.com/repos/microsoft/Microsoft-Rocketbox/contents/Assets/Avatars/"
SIZE = 1024
ROSTER = json.loads((pathlib.Path(__file__).with_name("roster.json")).read_text(encoding="utf-8"))


def fetch(url: str, destination: pathlib.Path) -> None:
    if destination.is_file() and destination.stat().st_size > 0:
        return
    destination.parent.mkdir(parents=True, exist_ok=True)
    with urllib.request.urlopen(url, timeout=300) as response, open(destination, "wb") as out:
        shutil.copyfileobj(response, out)


def textures(group: str, name: str) -> list[str]:
    with urllib.request.urlopen(API + f"{group}/{name}/Textures", timeout=60) as response:
        return [entry["name"] for entry in json.load(response) if entry["name"].lower().endswith(".tga")]


def stage(entry: dict) -> str:
    group, name = entry["group"], entry["name"]
    folder = SOURCE / name
    fetch(RAW + f"{group}/{name}/Export/{name}.fbx", folder / f"{name}.fbx")
    staged = folder / "textures"
    names = [path.name for path in staged.glob("*.tga")] if staged.is_dir() else []
    for texture in names or textures(group, name):
        # The FBX references lower-case "textures/"; match it to avoid case lookups.
        fetch(RAW + f"{group}/{name}/Textures/{texture}", folder / "textures" / texture)
    out = TARGET / name
    out.mkdir(parents=True, exist_ok=True)
    for texture in sorted((folder / "textures").glob("*.tga")):
        stem = texture.stem.lower()
        # Some avatars ship variant suffixes ("head_color_a"); the first variant is used.
        for suffix in ("_a", "_b", "_c"):
            stem = stem.removesuffix(suffix)
        tokens = stem.split("_")
        channel = tokens[-1]
        part = "_".join(token for token in tokens[1:-1] if token != "a") or "body"
        if part == "pistol":
            continue  # The police sidearm surface is removed from the runtime avatar.
        image = Image.open(texture)
        if part == "opacity":
            if channel == "color":
                image.convert("RGBA").resize((SIZE, SIZE), Image.Resampling.LANCZOS).save(out / "opacity.png", optimize=True)
        elif channel == "color":
            image.convert("RGB").resize((SIZE, SIZE), Image.Resampling.LANCZOS).save(out / f"{part}_color.jpg", quality=92)
        elif channel == "normal":
            image.convert("RGB").resize((SIZE, SIZE), Image.Resampling.LANCZOS).save(out / f"{part}_normal.png", optimize=True)
        elif channel == "specular":
            image.convert("L").resize((SIZE, SIZE), Image.Resampling.LANCZOS).save(out / f"{part}_spec.jpg", quality=90)
    return name


IMPORT = """[remap]

importer="texture"
type="CompressedTexture2D"

[params]

compress/mode=2
compress/high_quality={high}
compress/normal_map={normal}
compress/channel_pack=0
mipmaps/generate=true
mipmaps/limit=-1
roughness/mode=0
process/fix_alpha_border=true
process/size_limit=0
detect_3d/compress_to=0
"""


def write_imports(name: str) -> None:
    for texture in (TARGET / name).glob("*.*"):
        if texture.suffix not in (".jpg", ".png"):
            continue
        target = texture.with_name(texture.name + ".import")
        if not target.exists():
            normal = "_normal" in texture.stem
            target.write_text(IMPORT.format(normal=1 if normal else 2, high="true" if normal else "false"), encoding="utf-8", newline="\n")


def main() -> int:
    with concurrent.futures.ThreadPoolExecutor(max_workers=6) as pool:
        for name in pool.map(stage, ROSTER):
            write_imports(name)
            print("HUMAN", name, sorted(path.name for path in (TARGET / name).iterdir() if path.suffix != ".import"))
    print(f"HUMANS_FETCHED={len(ROSTER)}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
