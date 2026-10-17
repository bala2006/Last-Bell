"""Check runtime asset hashes and retained license files. --write records a reviewed set."""
import argparse
import hashlib
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
MANIFEST = ROOT / "assets/game/manifest.json"
SOURCES = {
    "characters": ("Kenney", "https://kenney.nl/assets/blocky-characters", "kenney-blocky-characters"),
    "blocks": ("Kay Lousberg", "https://kaylousberg.com/game-assets/block-bits", "kaykit-block-bits"),
    "furniture": ("Kay Lousberg", "https://kaylousberg.com/game-assets/furniture-bits", "kaykit-furniture-bits"),
    "city": ("Kay Lousberg", "https://kaylousberg.com/game-assets/city-builder-bits", "kaykit-city-builder-bits"),
    "nature": ("Kenney", "https://kenney.nl/assets/nature-kit", "kenney-nature-kit"),
    "effects": ("Kenney", "https://kenney.nl/assets/particle-pack", "kenney-particle-pack"),
    "audio": ("Kenney", "https://kenney.nl/assets/impact-sounds", "kenney-impact-sounds"),
}


def inventory():
    rows = []
    for family, (author, url, license_name) in SOURCES.items():
        license_path = ROOT / "assets/licenses" / (license_name + ".txt")
        assert "CC0" in license_path.read_text(encoding="utf-8-sig"), license_path
        paths = list((ROOT / "assets/game" / family).rglob("*"))
        paths += list((ROOT / "assets/game/cache" / family).rglob("*.res"))
        for path in sorted(paths):
            if path.suffix not in {".gltf", ".glb", ".bin", ".png", ".ogg", ".res", ".json"}:
                continue
            rows.append({"path": path.relative_to(ROOT).as_posix(), "sha256": hashlib.sha256(path.read_bytes()).hexdigest(), "bytes": path.stat().st_size, "author": author, "source": url, "license": "CC0-1.0", "license_file": license_path.relative_to(ROOT).as_posix()})
    return rows


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--write", action="store_true")
    args = parser.parse_args()
    rows = inventory()
    if args.write:
        MANIFEST.write_text(json.dumps({"version": 1, "files": rows}, indent=2) + "\n", encoding="utf-8", newline="\n")
    assert json.loads(MANIFEST.read_text())["files"] == rows, "Runtime files differ from the reviewed manifest"
    print(f"ASSET_MANIFEST_PASS files={len(rows)} bytes={sum(row['bytes'] for row in rows)}")


if __name__ == "__main__":
    main()
