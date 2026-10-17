"""Generate the public asset credits table from the reviewed runtime manifest."""
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
MANIFEST = ROOT / "assets/game/manifest.json"
OUTPUT = ROOT / "CREDITS.md"


def cell(value: str) -> str:
    return value.replace("|", "\\|").replace("\r", " ").replace("\n", " ")


def main() -> None:
    files = json.loads(MANIFEST.read_text(encoding="utf-8"))["files"]
    lines = [
        "# Asset credits",
        "",
        "Generated from `assets/game/manifest.json` by `python tools/write_credits.py`. Each row corresponds to one hash-locked runtime asset.",
        "",
        "| Asset | Author | Source | License |",
        "|---|---|---|---|",
    ]
    for asset in files:
        lines.append("| `%s` | %s | [%s](%s) | %s |" % (
            cell(asset["path"]), cell(asset["author"]), cell(asset["source"]), cell(asset["source"]), cell(asset["license"])
        ))
    OUTPUT.write_text("\n".join(lines) + "\n", encoding="utf-8", newline="\n")
    print(f"CREDITS_PASS rows={len(files)} output={OUTPUT.relative_to(ROOT).as_posix()}")


if __name__ == "__main__":
    main()
