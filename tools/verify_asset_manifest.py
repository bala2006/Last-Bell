"""Check runtime asset hashes and retained license files. --write records a reviewed set.

Every runtime asset under assets/game/ must match exactly one source rule below; an
unmatched file fails the check, so nothing ships without a recorded licence.
"""
import argparse
import fnmatch
import hashlib
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
MANIFEST = ROOT / "assets/game/manifest.json"
TRACKED = {".gltf", ".glb", ".bin", ".png", ".jpg", ".ogg", ".res", ".scn", ".json", ".hdr", ".exr"}
IGNORED = {"assets/game/manifest.json"}
# (glob, author, source URL, SPDX licence, licence file in assets/licenses/, text that must appear in it)
RULES = [
    ("assets/game/humans/roster.json", "Last Bell", "tools/humans/roster.json", "LicenseRef-LastBell", "", ""),
    ("assets/game/humans/*/anims.res", "Quaternius (clips) / Microsoft (skeleton)", "https://quaternius.itch.io/universal-animation-library", "CC0-1.0 AND MIT", "quaternius-universal-animation-library.txt", "CC0"),
    ("assets/game/humans/*", "Microsoft (Rocketbox Avatar Library)", "https://github.com/microsoft/Microsoft-Rocketbox", "MIT", "microsoft-rocketbox.txt", "MIT License"),
    ("assets/game/surfaces/layers.json", "Last Bell", "tools/build_surface_textures.py", "LicenseRef-LastBell", "", ""),
    ("assets/game/surfaces/*", "ambientCG (Lennart Demes)", "https://ambientcg.com", "CC0-1.0", "ambientcg.txt", "CC0"),
    ("assets/game/sky/suns.json", "Last Bell", "tools/hdri_sun.gd", "LicenseRef-LastBell", "", ""),
    ("assets/game/sky/*", "Poly Haven (Greg Zaal, Jarod Guest)", "https://polyhaven.com/hdris", "CC0-1.0", "polyhaven.txt", "CC0"),
    ("assets/game/props/*/*", "@provenance", "@provenance", "CC0-1.0", "polyhaven.txt", "CC0"),
    ("assets/game/blocks/*", "Kay Lousberg", "https://kaylousberg.com/game-assets/block-bits", "CC0-1.0", "kaykit-block-bits.txt", "CC0"),
    ("assets/game/cache/blocks/*", "Kay Lousberg", "https://kaylousberg.com/game-assets/block-bits", "CC0-1.0", "kaykit-block-bits.txt", "CC0"),
    ("assets/game/furniture/*", "Kay Lousberg", "https://kaylousberg.com/game-assets/furniture-bits", "CC0-1.0", "kaykit-furniture-bits.txt", "CC0"),
    ("assets/game/cache/furniture/*", "Kay Lousberg", "https://kaylousberg.com/game-assets/furniture-bits", "CC0-1.0", "kaykit-furniture-bits.txt", "CC0"),
    ("assets/game/city/*", "Kay Lousberg", "https://kaylousberg.com/game-assets/city-builder-bits", "CC0-1.0", "kaykit-city-builder-bits.txt", "CC0"),
    ("assets/game/cache/city/*", "Kay Lousberg", "https://kaylousberg.com/game-assets/city-builder-bits", "CC0-1.0", "kaykit-city-builder-bits.txt", "CC0"),
    ("assets/game/nature/*", "Kenney", "https://kenney.nl/assets/nature-kit", "CC0-1.0", "kenney-nature-kit.txt", "CC0"),
    ("assets/game/cache/nature/*", "Kenney", "https://kenney.nl/assets/nature-kit", "CC0-1.0", "kenney-nature-kit.txt", "CC0"),
    ("assets/game/effects/*", "Kenney", "https://kenney.nl/assets/particle-pack", "CC0-1.0", "kenney-particle-pack.txt", "CC0"),
    ("assets/game/audio/*", "Kenney", "https://kenney.nl/assets/impact-sounds", "CC0-1.0", "kenney-impact-sounds.txt", "CC0"),
]


def rule_for(relative: str):
    for rule in RULES:
        if fnmatch.fnmatch(relative, rule[0]):
            return rule
    return None


def inventory():
    rows, unmatched = [], []
    for path in sorted((ROOT / "assets/game").rglob("*")):
        relative = path.relative_to(ROOT).as_posix()
        if not path.is_file() or path.suffix not in TRACKED or relative in IGNORED:
            continue
        rule = rule_for(relative)
        if rule is None:
            unmatched.append(relative)
            continue
        _, author, url, spdx, license_file, marker = rule
        if author == "@provenance":
            provenance_path = next((parent / "provenance.json" for parent in path.parents if (parent / "provenance.json").is_file()), None)
            assert provenance_path is not None, relative
            provenance = json.loads(provenance_path.read_text(encoding="utf-8"))
            assert provenance["id"] == provenance_path.parent.name, provenance_path
            assert provenance["license"] == "CC0-1.0", provenance_path
            authors = provenance.get("authors", {})
            assert isinstance(authors, dict) and authors, provenance_path
            author = ", ".join(authors)
            url = provenance["source_url"]
            assert url == f"https://polyhaven.com/models/{provenance['id']}", provenance_path
            assert provenance.get("license_page_url") == f"https://polyhaven.com/a/{provenance['id']}", provenance_path
        if license_file:
            license_path = ROOT / "assets/licenses" / license_file
            assert marker in license_path.read_text(encoding="utf-8-sig"), license_path
        rows.append({"path": relative, "sha256": hashlib.sha256(path.read_bytes()).hexdigest(), "bytes": path.stat().st_size,
                     "author": author, "source": url, "license": spdx,
                     "license_file": ("assets/licenses/" + license_file) if license_file else ""})
    assert not unmatched, "Assets without a licence rule: " + ", ".join(unmatched)
    return rows


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--write", action="store_true")
    args = parser.parse_args()
    rows = inventory()
    if args.write:
        MANIFEST.write_text(json.dumps({"version": 2, "files": rows}, indent=2) + "\n", encoding="utf-8", newline="\n")
    assert json.loads(MANIFEST.read_text())["files"] == rows, "Runtime files differ from the reviewed manifest"
    print(f"ASSET_MANIFEST_PASS files={len(rows)} bytes={sum(row['bytes'] for row in rows)}")


if __name__ == "__main__":
    main()
