"""Download verified Poly Haven glTF models into the ignored external staging tree."""
from __future__ import annotations

import argparse
import hashlib
import html
import json
import pathlib
import re
import sys
import urllib.error
import urllib.request

from polyhaven_catalog import (
    FAMILIES,
    TEXTURE_BUDGETS,
    TRIANGLE_BUDGETS,
    budget_class,
)

ROOT = pathlib.Path(__file__).resolve().parents[1]
DESTINATION = ROOT / "assets/external/polyhaven"
CACHE = ROOT / ".audit/polyhaven-models.txt"
API = "https://api.polyhaven.com"
USER_AGENT = "LastBellAssetPipeline/1.0 (github.com/bala2006/Last-Bell)"


def get_json(url: str) -> dict:
    request = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
    with urllib.request.urlopen(request, timeout=60) as response:
        if response.status != 200:
            raise RuntimeError(f"HTTP {response.status} for {url}")
        return json.load(response)


def verify_license_page(asset_id: str) -> str:
    page_url = f"https://polyhaven.com/a/{asset_id}"
    request = urllib.request.Request(page_url, headers={"User-Agent": USER_AGENT})
    with urllib.request.urlopen(request, timeout=60) as response:
        page = html.unescape(response.read().decode("utf-8", errors="replace"))
    notice = re.search(r'"copyrightNotice"\s*:\s*"([^"]+)"', page)
    license_url = re.search(r'"license"\s*:\s*"([^"]+)"', page)
    expected_license = "https://creativecommons.org/publicdomain/zero/1.0/"
    if notice is None or "CC0" not in notice.group(1) or license_url is None or license_url.group(1) != expected_license:
        raise RuntimeError(f"Poly Haven license page does not affirm CC0 for {asset_id}: {page_url}")
    return page_url


def safe_relative_path(value: str) -> pathlib.PurePosixPath:
    relative = pathlib.PurePosixPath(value)
    if relative.is_absolute() or not relative.parts or any(part in ("", ".", "..") for part in relative.parts):
        raise ValueError(f"Unsafe Poly Haven include path: {value!r}")
    return relative


def file_md5(path: pathlib.Path) -> str:
    digest = hashlib.md5()
    with path.open("rb") as source:
        for chunk in iter(lambda: source.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def download_verified(destination: pathlib.Path, url: str, expected_size: int, expected_md5: str) -> None:
    request = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
    temporary = destination.with_name(destination.name + ".download")
    actual_size = 0
    digest = hashlib.md5()
    destination.parent.mkdir(parents=True, exist_ok=True)
    try:
        with urllib.request.urlopen(request, timeout=180) as response, temporary.open("wb") as output:
            if response.status != 200:
                raise RuntimeError(f"HTTP {response.status} for {url}")
            for chunk in iter(lambda: response.read(1024 * 1024), b""):
                actual_size += len(chunk)
                digest.update(chunk)
                output.write(chunk)
        actual_md5 = digest.hexdigest()
        if actual_size != expected_size or actual_md5.lower() != expected_md5.lower():
            raise RuntimeError(
                f"Integrity failure for {url}: bytes {actual_size}/{expected_size}, "
                f"md5 {actual_md5}/{expected_md5}"
            )
        temporary.replace(destination)
    except Exception:
        temporary.unlink(missing_ok=True)
        raise


def write_verified(destination: pathlib.Path, record: dict, dry_run: bool) -> bool:
    if destination.is_file():
        if destination.stat().st_size == record["size"] and file_md5(destination).lower() == record["md5"].lower():
            return False
    if dry_run:
        return True
    download_verified(destination, record["url"], record["size"], record["md5"])
    return True


def fetch_asset(asset_id: str, resolution: str, dry_run: bool) -> tuple[int, int]:
    license_page_url = verify_license_page(asset_id)
    info = get_json(f"{API}/info/{asset_id}")
    files = get_json(f"{API}/files/{asset_id}")
    try:
        model = files["gltf"][resolution]["gltf"]
    except (KeyError, TypeError) as error:
        raise RuntimeError(f"Poly Haven has no glTF {resolution} download for {asset_id}") from error

    directory = DESTINATION / asset_id
    if directory.is_symlink():
        raise ValueError(f"Asset staging path must not be a symlink: {directory}")
    entries = [(pathlib.PurePosixPath(asset_id + ".gltf"), {key: value for key, value in model.items() if key != "include"})]
    entries.extend((safe_relative_path(path), record) for path, record in model.get("include", {}).items())
    written = byte_count = 0
    for relative, record in entries:
        destination = directory.joinpath(*relative.parts)
        if not destination.resolve().is_relative_to(directory.resolve()):
            raise ValueError(f"Poly Haven path escapes asset directory: {relative}")
        changed = write_verified(destination, record, dry_run)
        written += int(changed)
        byte_count += int(record["size"])

    budget = budget_class(asset_id)
    provenance = {
        "id": asset_id,
        "name": info["name"],
        "authors": info.get("authors", {}),
        "categories": info.get("categories", []),
        "polycount": info.get("polycount"),
        "dimensions": info.get("dimensions"),
        "dimensions_unit": "mm",
        "dimensions_coordinate_system": "Poly Haven XYZ, Z-up",
        "files_hash": info.get("files_hash"),
        "resolution": resolution,
        "budget_class": budget,
        "triangle_budget": TRIANGLE_BUDGETS[budget],
        "texture_budget": TEXTURE_BUDGETS[budget],
        "source_url": f"https://polyhaven.com/models/{asset_id}",
        "license_page_url": license_page_url,
        "license": "CC0-1.0",
        "thumbnail_url": info.get("thumbnail_url", ""),
    }
    if not dry_run:
        directory.mkdir(parents=True, exist_ok=True)
        provenance_file = directory / "provenance.json"
        temporary_provenance = directory / "provenance.json.tmp"
        temporary_provenance.write_text(json.dumps(provenance, indent=2, ensure_ascii=False) + "\n", encoding="utf-8", newline="\n")
        temporary_provenance.replace(provenance_file)
        expected = {directory.joinpath(*relative.parts).resolve() for relative, _ in entries}
        expected.add((directory / "provenance.json").resolve())
        for path in sorted(directory.rglob("*"), reverse=True):
            if path.is_symlink() or (path.is_file() and path.resolve() not in expected):
                path.unlink()
            elif path.is_dir() and not any(path.iterdir()):
                path.rmdir()
    return written, byte_count


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    selection = parser.add_mutually_exclusive_group(required=True)
    selection.add_argument("--ids", help="comma-separated Poly Haven model ids")
    selection.add_argument("--family", choices=sorted(FAMILIES))
    parser.add_argument("--resolution", choices=("1k", "2k"), help="override per-model default (1k, or 2k for hero models)")
    parser.add_argument("--dry-run", action="store_true")
    args = parser.parse_args()
    ids = [item.strip() for item in args.ids.split(",") if item.strip()] if args.ids else FAMILIES[args.family]
    if not ids or any(not re.fullmatch(r"[A-Za-z0-9_-]+", asset_id) for asset_id in ids):
        parser.error("asset ids must be nonempty alphanumeric names with underscores or hyphens")

    known = set(CACHE.read_text(encoding="utf-8").split()) if CACHE.is_file() else None
    total_files = total_bytes = 0
    try:
        for asset_id in ids:
            if known is not None and asset_id not in known:
                print(f"CACHE_MISS {asset_id}; checking live Poly Haven API", file=sys.stderr)
            resolution = args.resolution or ("2k" if budget_class(asset_id) == "hero" else "1k")
            count, size = fetch_asset(asset_id, resolution, args.dry_run)
            total_files += count
            total_bytes += size
            status = "would_download" if args.dry_run and count else "downloaded" if count else "cached"
            print(f"{asset_id} {resolution}: verified {size} bytes status={status} changed_files={count}")
    except (urllib.error.URLError, urllib.error.HTTPError, OSError, ValueError, RuntimeError, KeyError) as error:
        print(f"ERROR: {error}", file=sys.stderr)
        return 1
    print(f"POLYHAVEN_FETCH_PASS assets={len(ids)} changed_files={total_files} listed_bytes={total_bytes} dry_run={args.dry_run}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
