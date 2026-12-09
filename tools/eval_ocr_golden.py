#!/usr/bin/env python3
"""Golden OCR benchmark for the Prep404 question-ingestion pipeline.

Compares pipeline output JSON against hand-verified golden JSON files and
reports, per page and overall:

  * question-level precision / recall / F1 (questions matched by normalized
    stem-text similarity, greedy one-to-one, threshold ``--match-threshold``)
  * option exact-match rate   (matched MCQs: golden options whose normalized
                               text equals the predicted option at the same position)
  * answer-key accuracy       (matched MCQs whose golden answer key is known)
  * KaTeX validity rate       (predicted text fields with balanced $ / $$ / {} -
                               same checker as tools/scripts/audit_and_sanitize_parsed_json.py)
  * character error rate      (Levenshtein distance / golden length; pure Python),
                               both over matched stems and over the whole page text

Folder layout (see Prep404_Datasets/golden_ocr/README.md):

  golden_ocr/<stem>.json                  golden page(s), {"verified": true, "questions": [...]}
  golden_ocr/<stem>.jpg | <stem>__*.jpg   the scan image(s)
  golden_ocr/pipeline_output/<stem>.json  pipeline prediction for the same stem (default --pred-dir)

Only golden files with ``"verified": true`` are scored unless --include-unverified.

Usage:
  python tools/eval_ocr_golden.py
  python tools/eval_ocr_golden.py --pred-dir path/to/fresh_run --out-dir tools/reports
"""

from __future__ import annotations

import argparse
import datetime as _dt
import json
import re
import sys
import unicodedata
from pathlib import Path
from typing import Any, Dict, List, Optional, Sequence, Tuple

TOOLS_DIR = Path(__file__).resolve().parent
REPO_ROOT = TOOLS_DIR.parent
DEFAULT_GOLDEN_DIR = REPO_ROOT / "Prep404_Datasets" / "golden_ocr"
DEFAULT_OUT_DIR = TOOLS_DIR / "reports"

sys.path.insert(0, str(TOOLS_DIR / "scripts"))
from audit_and_sanitize_parsed_json import (  # noqa: E402
    EXPLANATION_FIELDS,
    _declared_answer_keys,
    _option_key,
    _option_text,
    check_katex,
    question_text_of,
)


# --------------------------------------------------------------------------- #
# Text metrics
# --------------------------------------------------------------------------- #
def levenshtein(a: Sequence[Any], b: Sequence[Any]) -> int:
    """Edit distance (insert / delete / substitute, unit costs). Pure Python, O(len(a)*len(b))."""
    if a == b:
        return 0
    if len(a) < len(b):
        a, b = b, a
    if not b:
        return len(a)
    prev = list(range(len(b) + 1))
    for i, ca in enumerate(a, 1):
        cur = [i]
        for j, cb in enumerate(b, 1):
            cur.append(min(prev[j] + 1,              # deletion
                           cur[j - 1] + 1,           # insertion
                           prev[j - 1] + (ca != cb)))  # substitution
        prev = cur
    return prev[-1]


def cer(hypothesis: str, reference: str) -> float:
    """Character error rate = levenshtein(hyp, ref) / len(ref). Empty ref -> 0 if hyp empty else 1."""
    if not reference:
        return 0.0 if not hypothesis else 1.0
    return levenshtein(hypothesis, reference) / len(reference)


def normalize_text(text: Any) -> str:
    """NFKC, collapse whitespace, strip markdown bold markers / question numbering, lower-case."""
    if not isinstance(text, str):
        return ""
    t = unicodedata.normalize("NFKC", text)
    t = t.replace("**", "")
    t = re.sub(r"^\s*(?:q(?:uestion)?\.?\s*)?\(?\d{1,3}[.)]\s*", "", t, flags=re.I)
    return re.sub(r"\s+", " ", t).strip().lower()


def similarity(a: str, b: str, cap: int = 400) -> float:
    """1 - normalized edit distance on the first ``cap`` chars (keeps matching fast)."""
    a, b = a[:cap], b[:cap]
    if not a and not b:
        return 1.0
    return 1.0 - levenshtein(a, b) / max(len(a), len(b))


# --------------------------------------------------------------------------- #
# Loading
# --------------------------------------------------------------------------- #
def flatten_records(items: Any) -> List[Dict[str, Any]]:
    """Question records from a list, expanding legacy container records that nest
    their questions under ``questions`` / ``sections``."""
    out: List[Dict[str, Any]] = []
    for q in items if isinstance(items, list) else []:
        if not isinstance(q, dict):
            continue
        nested = [q[k] for k in ("questions", "sections") if isinstance(q.get(k), list)]
        if nested and not question_text_of(q):
            for n in nested:
                out.extend(flatten_records(n))
        else:
            out.append(q)
    return out


def load_questions(path: Path) -> Tuple[List[Dict[str, Any]], Dict[str, Any]]:
    """Return (question records, metadata) from a golden or prediction JSON file.

    Accepts a bare list of records or an object with a ``questions`` list.
    """
    data = json.loads(path.read_text(encoding="utf-8"))
    if isinstance(data, list):
        return flatten_records(data), {}
    if isinstance(data, dict):
        meta = {k: v for k, v in data.items() if k != "questions"}
        return flatten_records(data.get("questions") or []), meta
    return [], {}


def answer_key(q: Dict[str, Any]) -> Optional[str]:
    opts = q.get("options") if isinstance(q.get("options"), list) else []
    keys = [_option_key(o, i) for i, o in enumerate(opts)]
    declared = _declared_answer_keys(q, keys, [_option_text(o) for o in opts])
    if declared:
        return ",".join(sorted(declared))
    flagged = sorted(keys[i] for i, o in enumerate(opts) if isinstance(o, dict) and o.get("is_correct") is True)
    return ",".join(flagged) if flagged else None


def page_text(qs: List[Dict[str, Any]]) -> str:
    parts: List[str] = []
    for q in qs:
        parts.append(normalize_text(question_text_of(q)))
        for o in q.get("options") or []:
            parts.append(normalize_text(_option_text(o)))
    return "\n".join(p for p in parts if p)


def katex_fields_of(q: Dict[str, Any]) -> List[str]:
    out = [question_text_of(q)]
    out += [_option_text(o) for o in (q.get("options") or [])]
    out += [q[f] for f in EXPLANATION_FIELDS if isinstance(q.get(f), str)]
    return [t for t in out if isinstance(t, str) and t]


# --------------------------------------------------------------------------- #
# Scoring
# --------------------------------------------------------------------------- #
def match_questions(gold: List[Dict[str, Any]], pred: List[Dict[str, Any]],
                    threshold: float) -> List[Tuple[int, int, float]]:
    """Greedy one-to-one matching on stem similarity (highest similarity first)."""
    g_txt = [normalize_text(question_text_of(q)) for q in gold]
    p_txt = [normalize_text(question_text_of(q)) for q in pred]
    cands = []
    for i, gt in enumerate(g_txt):
        for j, pt in enumerate(p_txt):
            if not gt or not pt:
                continue
            # cheap length filter before the O(n*m) distance
            if min(len(gt), len(pt)) / max(len(gt), len(pt)) < threshold:
                continue
            s = similarity(gt, pt)
            if s >= threshold:
                cands.append((s, i, j))
    cands.sort(reverse=True)
    used_g, used_p, pairs = set(), set(), []
    for s, i, j in cands:
        if i in used_g or j in used_p:
            continue
        used_g.add(i)
        used_p.add(j)
        pairs.append((i, j, s))
    return sorted(pairs)


def score_page(gold: List[Dict[str, Any]], pred: List[Dict[str, Any]], threshold: float = 0.6) -> Dict[str, Any]:
    pairs = match_questions(gold, pred, threshold)
    n_gold, n_pred, n_match = len(gold), len(pred), len(pairs)

    opt_total = opt_exact = 0
    ans_total = ans_correct = 0
    stem_dist = stem_len = 0
    for i, j, _ in pairs:
        g, p = gold[i], pred[j]
        gs, ps = normalize_text(question_text_of(g)), normalize_text(question_text_of(p))
        stem_dist += levenshtein(ps, gs)
        stem_len += len(gs)
        g_opts = g.get("options") or []
        p_opts = p.get("options") or []
        for k, go in enumerate(g_opts):
            opt_total += 1
            if k < len(p_opts) and normalize_text(_option_text(go)) == normalize_text(_option_text(p_opts[k])):
                opt_exact += 1
        ga = answer_key(g) if g_opts else None
        if ga is not None:
            ans_total += 1
            ans_correct += int(answer_key(p) == ga)

    k_total = k_ok = 0
    for q in pred:
        for t in katex_fields_of(q):
            k_total += 1
            k_ok += int(not check_katex(t))

    g_page, p_page = page_text(gold), page_text(pred)
    return {
        "gold_questions": n_gold,
        "pred_questions": n_pred,
        "matched": n_match,
        "precision": n_match / n_pred if n_pred else (1.0 if n_gold == 0 else 0.0),
        "recall": n_match / n_gold if n_gold else 1.0,
        "options_total": opt_total, "options_exact": opt_exact,
        "answers_total": ans_total, "answers_correct": ans_correct,
        "katex_fields": k_total, "katex_valid": k_ok,
        "stem_edit_distance": stem_dist, "stem_ref_chars": stem_len,
        "page_edit_distance": levenshtein(p_page, g_page), "page_ref_chars": len(g_page),
        "pairs": [{"gold_index": i, "pred_index": j, "similarity": round(s, 4)} for i, j, s in pairs],
    }


def _ratio(num: float, den: float) -> Optional[float]:
    return round(num / den, 4) if den else None


def aggregate(pages: List[Dict[str, Any]]) -> Dict[str, Any]:
    s = lambda k: sum(p[k] for p in pages)  # noqa: E731
    precision = _ratio(s("matched"), s("pred_questions"))
    recall = _ratio(s("matched"), s("gold_questions"))
    f1 = round(2 * precision * recall / (precision + recall), 4) if precision and recall else 0.0
    return {
        "pages": len(pages),
        "gold_questions": s("gold_questions"),
        "pred_questions": s("pred_questions"),
        "matched_questions": s("matched"),
        "question_precision": precision,
        "question_recall": recall,
        "question_f1": f1,
        "option_exact_match_rate": _ratio(s("options_exact"), s("options_total")),
        "answer_key_accuracy": _ratio(s("answers_correct"), s("answers_total")),
        "katex_validity_rate": _ratio(s("katex_valid"), s("katex_fields")),
        "stem_cer": _ratio(s("stem_edit_distance"), s("stem_ref_chars")),
        "page_cer": _ratio(s("page_edit_distance"), s("page_ref_chars")),
    }


# --------------------------------------------------------------------------- #
# Driver
# --------------------------------------------------------------------------- #
def find_golden_files(golden_dir: Path) -> List[Path]:
    return sorted(p for p in golden_dir.glob("*.json") if p.name not in ("manifest.json",))


def run(golden_dir: Path, pred_dir: Path, include_unverified: bool, threshold: float) -> Dict[str, Any]:
    pages: List[Dict[str, Any]] = []
    skipped: List[Dict[str, str]] = []
    for gpath in find_golden_files(golden_dir):
        try:
            gold, meta = load_questions(gpath)
        except Exception as e:
            skipped.append({"stem": gpath.stem, "reason": f"bad golden json: {e}"})
            continue
        if not include_unverified and meta.get("verified") is not True:
            skipped.append({"stem": gpath.stem, "reason": "not verified"})
            continue
        ppath = pred_dir / f"{gpath.stem}.json"
        if not ppath.exists():
            # a missing prediction counts as "pipeline produced nothing" for this page
            pred: List[Dict[str, Any]] = []
            missing = True
        else:
            pred, _ = load_questions(ppath)
            missing = False
        res = score_page(gold, pred, threshold)
        res.update({"stem": gpath.stem, "prediction_missing": missing, "verified": meta.get("verified") is True})
        pages.append(res)
    return {
        "generated_at": _dt.datetime.now().isoformat(timespec="seconds"),
        "golden_dir": str(golden_dir),
        "pred_dir": str(pred_dir),
        "match_threshold": threshold,
        "include_unverified": include_unverified,
        "summary": aggregate(pages),
        "pages": pages,
        "skipped": skipped,
    }


def _fmt(v: Any) -> str:
    if v is None:
        return "n/a"
    if isinstance(v, float):
        return f"{v:.4f}"
    return str(v)


def to_markdown(report: Dict[str, Any]) -> str:
    s = report["summary"]
    lines = [
        "# Prep404 Golden OCR Benchmark",
        "",
        f"- Generated: {report['generated_at']}",
        f"- Golden dir: `{report['golden_dir']}`",
        f"- Predictions: `{report['pred_dir']}`",
        f"- Pages scored: {s['pages']} (skipped: {len(report['skipped'])}; unverified included: {report['include_unverified']})",
        f"- Question match threshold (normalized stem similarity): {report['match_threshold']}",
        "",
        "| Metric | Value |",
        "|---|---|",
        f"| Gold / predicted / matched questions | {s['gold_questions']} / {s['pred_questions']} / {s['matched_questions']} |",
        f"| Question precision | {_fmt(s['question_precision'])} |",
        f"| Question recall | {_fmt(s['question_recall'])} |",
        f"| Question F1 | {_fmt(s['question_f1'])} |",
        f"| Option exact-match rate | {_fmt(s['option_exact_match_rate'])} |",
        f"| Answer-key accuracy | {_fmt(s['answer_key_accuracy'])} |",
        f"| KaTeX validity rate | {_fmt(s['katex_validity_rate'])} |",
        f"| Stem CER (matched questions) | {_fmt(s['stem_cer'])} |",
        f"| Page CER (all stems + options) | {_fmt(s['page_cer'])} |",
        "",
    ]
    if report["pages"]:
        lines += ["## Per page", "",
                  "| Page | Gold | Pred | Matched | P | R | Opt exact | Ans acc | KaTeX ok | Stem CER | Page CER |",
                  "|---|---|---|---|---|---|---|---|---|---|---|"]
        for p in report["pages"]:
            lines.append(
                f"| {p['stem']}{' (no prediction)' if p['prediction_missing'] else ''} | {p['gold_questions']} | "
                f"{p['pred_questions']} | {p['matched']} | {_fmt(p['precision'])} | {_fmt(p['recall'])} | "
                f"{_fmt(_ratio(p['options_exact'], p['options_total']))} | "
                f"{_fmt(_ratio(p['answers_correct'], p['answers_total']))} | "
                f"{_fmt(_ratio(p['katex_valid'], p['katex_fields']))} | "
                f"{_fmt(_ratio(p['stem_edit_distance'], p['stem_ref_chars']))} | "
                f"{_fmt(_ratio(p['page_edit_distance'], p['page_ref_chars']))} |")
        lines.append("")
    if report["skipped"]:
        lines += ["## Skipped", ""] + [f"- {x['stem']}: {x['reason']}" for x in report["skipped"]] + [""]
    return "\n".join(lines)


def main(argv: Optional[List[str]] = None) -> int:
    ap = argparse.ArgumentParser(description="Score pipeline OCR output against hand-verified golden pages.")
    ap.add_argument("--golden-dir", default=str(DEFAULT_GOLDEN_DIR))
    ap.add_argument("--pred-dir", default=None, help="Prediction JSON folder (default: <golden-dir>/pipeline_output)")
    ap.add_argument("--out-dir", default=str(DEFAULT_OUT_DIR))
    ap.add_argument("--name", default="ocr_golden_eval", help="Report file base name")
    ap.add_argument("--include-unverified", action="store_true", help="Also score golden files with verified != true")
    ap.add_argument("--match-threshold", type=float, default=0.6)
    args = ap.parse_args(argv)

    golden_dir = Path(args.golden_dir)
    pred_dir = Path(args.pred_dir) if args.pred_dir else golden_dir / "pipeline_output"
    report = run(golden_dir, pred_dir, args.include_unverified, args.match_threshold)

    out_dir = Path(args.out_dir)
    out_dir.mkdir(parents=True, exist_ok=True)
    jpath, mpath = out_dir / f"{args.name}.json", out_dir / f"{args.name}.md"
    jpath.write_text(json.dumps(report, indent=2, ensure_ascii=False), encoding="utf-8")
    mpath.write_text(to_markdown(report), encoding="utf-8")
    s = report["summary"]
    print(f"Scored {s['pages']} page(s), skipped {len(report['skipped'])}. "
          f"P={_fmt(s['question_precision'])} R={_fmt(s['question_recall'])} "
          f"opt={_fmt(s['option_exact_match_rate'])} ans={_fmt(s['answer_key_accuracy'])} "
          f"katex={_fmt(s['katex_validity_rate'])} stemCER={_fmt(s['stem_cer'])} pageCER={_fmt(s['page_cer'])}")
    print(f"Reports: {jpath}\n         {mpath}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
