#!/usr/bin/env python3
"""Pick stratified random scan pages + their parsed JSON as golden-set CANDIDATES.

For each candidate (one parsed batch file = the pages it was extracted from):
  golden_ocr/<stem>.json                   pre-filled from the pipeline output, "verified": false
                                           -> a human corrects it against the image(s) and sets
                                              "verified": true
  golden_ocr/<stem>.jpg  (or <stem>__p<N>.jpg for multi-page batches)   the scan image(s)
  golden_ocr/pipeline_output/<stem>.json   frozen copy of the pipeline output (default
                                           prediction set for tools/eval_ocr_golden.py)
  golden_ocr/manifest.json                 list of candidates

Sampling is stratified by book (parsed sub-folder): books are visited round-robin
in random order and one random unused batch is drawn per visit, so N=30 spreads
across as many books as possible.  Existing golden files are never overwritten
(unless --force), so re-running only tops up the set.

Usage:
  python tools/make_golden_candidates.py                 # 30 candidates, seed 404
  python tools/make_golden_candidates.py -n 50 --seed 7
"""

from __future__ import annotations

import argparse
import datetime as _dt
import json
import random
import re
import shutil
import sys
from collections import defaultdict
from pathlib import Path
from typing import Dict, List, Optional

TOOLS_DIR = Path(__file__).resolve().parent
REPO_ROOT = TOOLS_DIR.parent
DATASETS = REPO_ROOT / "Prep404_Datasets"
DEFAULT_SCANS = DATASETS / "BookScans"
DEFAULT_PARSED = DATASETS / "datasets_for_ai" / "extracted_parsed_data"
DEFAULT_GOLDEN = DATASETS / "golden_ocr"
IMAGE_EXTS = (".jpg", ".jpeg", ".png", ".webp")


def norm_name(s: str) -> str:
    """'Engineering qn Bank/Chemistry 1st Paper' and 'Engineering_qn_Bank/chemistry_1st_paper' -> same key."""
    return re.sub(r"[^a-z0-9]", "", s.lower())


def page_numbers(stem: str) -> List[int]:
    """'batch_005_p09_p10' -> [9, 10]; 'X_page_032' -> [32]."""
    return [int(n) for n in re.findall(r"(?:^|_)p(?:age_?)?(\d+)(?=_|$)", stem, flags=re.I)]


def index_scan_dirs(scans_root: Path) -> Dict[str, List[Path]]:
    """Map normalized keys (full relative path and last component) -> scan directories with images."""
    idx: Dict[str, List[Path]] = defaultdict(list)
    for d in [scans_root] + [p for p in scans_root.rglob("*") if p.is_dir()]:
        try:
            if not any(f.suffix.lower() in IMAGE_EXTS for f in d.iterdir() if f.is_file()):
                continue
        except OSError:
            continue
        rel = d.relative_to(scans_root).as_posix()
        idx["full:" + norm_name(rel)].append(d)
        idx["last:" + norm_name(d.name)].append(d)
    return idx


def resolve_scan_dir(parsed_rel_dir: str, idx: Dict[str, List[Path]]) -> Optional[Path]:
    full = idx.get("full:" + norm_name(parsed_rel_dir))
    if full:
        return full[0]
    parts = parsed_rel_dir.split("/")
    last = idx.get("last:" + norm_name(parts[-1]), [])
    if len(last) == 1:
        return last[0]
    # ambiguous last component: prefer the candidate whose path shares the top-level folder
    top = norm_name(parts[0])
    for d in last:
        if top and top[:4] in norm_name(d.as_posix()):
            return d
    return None


def find_page_image(scan_dir: Path, n: int) -> Optional[Path]:
    for name in (f"page_{n:03d}", f"page_{n}", f"page_{n:04d}", f"p{n}", f"p{n:03d}"):
        for ext in IMAGE_EXTS:
            p = scan_dir / f"{name}{ext}"
            if p.exists():
                return p
    return None


def load_records(path: Path) -> Optional[list]:
    try:
        data = json.loads(path.read_text(encoding="utf-8"))
    except Exception:
        return None
    if isinstance(data, list) and any(isinstance(q, dict) for q in data):
        return data
    return None


def build_pool(parsed_root: Path, scans_root: Path) -> Dict[str, List[dict]]:
    """book (parsed rel dir) -> list of {batch, images[], pages[]} with resolvable images."""
    idx = index_scan_dirs(scans_root)
    pool: Dict[str, List[dict]] = defaultdict(list)
    scan_dir_cache: Dict[str, Optional[Path]] = {}
    for batch in sorted(parsed_root.rglob("*.json")):
        pages = page_numbers(batch.stem)
        if not pages:
            continue
        rel_dir = batch.parent.relative_to(parsed_root).as_posix()
        if rel_dir not in scan_dir_cache:
            scan_dir_cache[rel_dir] = resolve_scan_dir(rel_dir, idx)
        sdir = scan_dir_cache[rel_dir]
        if sdir is None:
            continue
        images = [find_page_image(sdir, n) for n in pages]
        if not all(images):
            continue
        pool[rel_dir].append({"batch": batch, "pages": pages, "images": images})
    return pool


def stratified_pick(pool: Dict[str, List[dict]], n: int, rng: random.Random) -> List[dict]:
    books = list(pool)
    rng.shuffle(books)
    remaining = {b: rng.sample(pool[b], len(pool[b])) for b in books}
    picked: List[dict] = []
    while len(picked) < n and any(remaining.values()):
        for b in books:
            if len(picked) >= n:
                break
            while remaining[b]:
                cand = remaining[b].pop()
                if load_records(cand["batch"]) is not None:   # only batches with real records
                    picked.append({**cand, "book": b})
                    break
    return picked


def candidate_stem(book: str, batch: Path) -> str:
    return re.sub(r"[^A-Za-z0-9_-]+", "_", f"{book}__{batch.stem}").strip("_")


def main(argv: Optional[List[str]] = None) -> int:
    ap = argparse.ArgumentParser(description="Copy stratified random pages into the golden OCR folder as candidates.")
    ap.add_argument("-n", "--num", type=int, default=30)
    ap.add_argument("--seed", type=int, default=404)
    ap.add_argument("--scans-root", default=str(DEFAULT_SCANS))
    ap.add_argument("--parsed-root", default=str(DEFAULT_PARSED))
    ap.add_argument("--golden-dir", default=str(DEFAULT_GOLDEN))
    ap.add_argument("--force", action="store_true", help="Overwrite existing candidate files (never verified ones)")
    args = ap.parse_args(argv)

    scans_root, parsed_root, golden = Path(args.scans_root), Path(args.parsed_root), Path(args.golden_dir)
    pool = build_pool(parsed_root, scans_root)
    total = sum(len(v) for v in pool.values())
    print(f"Pool: {total} batches with scan images across {len(pool)} books")
    if not pool:
        print("Nothing to sample (check --scans-root / --parsed-root).")
        return 1

    rng = random.Random(args.seed)
    golden.mkdir(parents=True, exist_ok=True)
    (golden / "pipeline_output").mkdir(exist_ok=True)

    manifest_path = golden / "manifest.json"
    manifest = json.loads(manifest_path.read_text(encoding="utf-8")) if manifest_path.exists() else {"candidates": []}
    existing = {c["stem"] for c in manifest.get("candidates", [])}

    # skip batches that are already candidates; draw until N new ones or the pool is empty
    for b in list(pool):
        pool[b] = [c for c in pool[b] if candidate_stem(b, c["batch"]) not in existing]
    picked = stratified_pick(pool, args.num, rng)

    added = 0
    for c in picked:
        stem = candidate_stem(c["book"], c["batch"])
        gpath = golden / f"{stem}.json"
        if gpath.exists():
            try:
                verified = json.loads(gpath.read_text(encoding="utf-8")).get("verified") is True
            except Exception:
                verified = False
            if verified or not args.force:
                print(f"  skip {stem} (exists{', verified' if verified else ''})")
                continue
        records = load_records(c["batch"]) or []
        image_names = []
        for pg, img in zip(c["pages"], c["images"]):
            name = f"{stem}{img.suffix.lower()}" if len(c["pages"]) == 1 else f"{stem}__p{pg}{img.suffix.lower()}"
            shutil.copy2(img, golden / name)
            image_names.append(name)
        src = {
            "book": c["book"],
            "batch_file": c["batch"].relative_to(REPO_ROOT).as_posix() if c["batch"].is_relative_to(REPO_ROOT) else str(c["batch"]),
            "pages": c["pages"],
            "scan_images": [i.relative_to(REPO_ROOT).as_posix() if i.is_relative_to(REPO_ROOT) else str(i) for i in c["images"]],
            "golden_images": image_names,
        }
        gpath.write_text(json.dumps({
            "verified": False,
            "verified_by": None,
            "verified_at": None,
            "notes": "Pre-filled from pipeline output. Correct every field against the image(s), then set verified=true.",
            "source": src,
            "questions": records,
        }, indent=2, ensure_ascii=False), encoding="utf-8")
        (golden / "pipeline_output" / f"{stem}.json").write_text(
            json.dumps(records, indent=2, ensure_ascii=False), encoding="utf-8")
        manifest["candidates"] = [m for m in manifest.get("candidates", []) if m["stem"] != stem]
        manifest["candidates"].append({"stem": stem, **src, "questions": len(records)})
        added += 1
        print(f"  + {stem}  ({len(records)} records, {len(image_names)} image(s))")

    manifest["updated_at"] = _dt.datetime.now().isoformat(timespec="seconds")
    manifest["seed"] = args.seed
    manifest_path.write_text(json.dumps(manifest, indent=2, ensure_ascii=False), encoding="utf-8")
    books = sorted({c["book"] for c in picked})
    print(f"Added {added} candidate(s) from {len(books)} book(s) -> {golden}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
