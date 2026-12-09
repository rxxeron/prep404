#!/usr/bin/env python3
"""
Prep404 Master JSON Audit and Sanitizer
Scans all parsed question batch files in Prep404_Datasets/datasets_for_ai/extracted_parsed_data,
validates structure, repairs ids, normalizes math delimiters to native $ ... $,
converts string options to structured option objects, synchronizes correct_answer,
and ensures zero broken schema items.

What it does per record (list-rooted batch files):
  1. Ids: missing / placeholder ids get a DETERMINISTIC uuid5 (see
     ``deterministic_question_id``) instead of a random uuid4, so re-running
     the pipeline yields the same ids.  Existing ids are kept unless
     ``--reassign-ids`` is passed.
  2. Sanitization (unchanged behaviour): string options -> option objects,
     option-less mcq_standalone -> written_analytical, correct_answer <->
     is_correct sync, math delimiter normalization (\\[ \\] \\( \\) $$ -> $).
  3. Validation of the sanitized record:
       * KaTeX delimiter balance per field (question stem, each option,
         explanation): odd number of unescaped ``$``, unmatched ``$$`` display
         math, unbalanced ``{}`` inside math spans.
       * Structure: required fields (id, question stem), MCQ option count 2-5,
         option text present, unique option keys, answer key refers to an
         existing option and agrees with ``is_correct`` flags.
  4. A JSON report with counts per error type is written (``--report``).
     The run exits non-zero if any record has an ERROR, unless ``--allow-errors``.

Usage:
  python tools/scripts/audit_and_sanitize_parsed_json.py --dry-run
  python tools/scripts/audit_and_sanitize_parsed_json.py path/to/batch_001.json --dry-run
  python tools/scripts/audit_and_sanitize_parsed_json.py --reassign-ids --allow-errors
"""

from __future__ import annotations

import argparse
import copy
import datetime as _dt
import hashlib
import json
import os
import re
import sys
import unicodedata
import uuid
from collections import Counter
from pathlib import Path
from typing import Any, Dict, Iterable, List, Optional, Tuple

REPO_ROOT = Path(__file__).resolve().parents[2]
EXTRACTED_DIR = REPO_ROOT / "Prep404_Datasets" / "datasets_for_ai" / "extracted_parsed_data"
DEFAULT_REPORT = REPO_ROOT / "tools" / "reports" / "parsed_json_audit_report.json"

# Fixed project namespace for deterministic question ids. NEVER change this value:
# every uuid5 question id in the dataset is derived from it.
PREP404_QUESTION_NAMESPACE = uuid.UUID("be599204-7f29-433f-9da6-cffb1536145a")

PLACEHOLDER_IDS = {"uuid-v4", "uuid", "todo", "tbd", "null", "none", ""}
UUID_RE = re.compile(r"^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$", re.I)

# Field names actually present in the parsed batch JSON (canonical schema first, legacy after).
STEM_FIELDS = ("stem_primary", "stem", "question", "question_text", "stem_en", "stem_bn")
EXTRA_TEXT_FIELDS = ("stem_secondary",)
EXPLANATION_FIELDS = ("solution_markdown", "explanation", "explanation_en", "explanation_bn")
ANSWER_FIELDS = ("correct_answer", "correct_option", "answer")
OPTION_TEXT_FIELDS = ("text", "text_en", "text_bn")
OPTION_KEY_FIELDS = ("key_original", "label")
MCQ_ITEM_TYPES = {"mcq_standalone", "mcq_passage_linked"}
KNOWN_ITEM_TYPES = MCQ_ITEM_TYPES | {
    "written_analytical", "written_essay", "cloze_blank", "drawing_prompt", "cover_intro_page",
}
MIN_MCQ_OPTIONS, MAX_MCQ_OPTIONS = 2, 5

# Severity of every code the validator can emit.
ERROR_CODES = {
    "corrupt_json": "File is not valid JSON",
    "record_not_object": "List entry is not a JSON object",
    "missing_id": "Record has no id",
    "duplicate_id": "Same id used by more than one record in this run",
    "missing_stem": "No non-empty question text in any of " + "/".join(STEM_FIELDS),
    "mcq_option_count_out_of_range": f"MCQ must have {MIN_MCQ_OPTIONS}-{MAX_MCQ_OPTIONS} options",
    "option_missing_text": "An option has no text",
    "duplicate_option_key": "Two options share the same key",
    "missing_answer_key": "MCQ has neither correct_answer nor an is_correct option",
    "answer_key_not_in_options": "Answer key does not match any option key",
    "answer_key_flag_mismatch": "correct_answer disagrees with options[].is_correct",
    "katex_odd_dollar_count": "Odd number of unescaped $ delimiters",
    "katex_unmatched_display_math": "Unclosed $$ display math or $ inside $$ ... $$",
    "katex_unbalanced_braces": "Unbalanced { } inside a math span",
}
WARNING_CODES = {
    "non_list_root_skipped": "File root is not a list of records (skipped)",
    "non_question_record": "Record is not a question (container / stimulus / vocabulary) - skipped",
    "missing_item_type": "Record has no item_type",
    "unknown_item_type": "item_type not in the known set",
    "id_not_uuid": "Existing id is kept but is not a UUID",
}

BANGLA_OPTION_LETTERS = {"ক": "a", "খ": "b", "গ": "c", "ঘ": "d", "ঙ": "e"}


# --------------------------------------------------------------------------- #
# Math normalization (original behaviour)
# --------------------------------------------------------------------------- #
def normalize_math(text: str) -> str:
    if not isinstance(text, str):
        return text
    # Convert \[ ... \] display math to $ ... $
    text = text.replace(r"\[", "$").replace(r"\]", "$")
    # Convert \( ... \) inline math to $ ... $
    text = text.replace(r"\(", "$").replace(r"\)", "$")
    # Convert $$ to $
    text = text.replace("$$", "$")
    return text


# --------------------------------------------------------------------------- #
# Deterministic ids
# --------------------------------------------------------------------------- #
def normalize_text_for_key(text: Any) -> str:
    """Normalization used for the id hash: NFKC, whitespace collapsed, lower-cased."""
    if not isinstance(text, str):
        return ""
    t = unicodedata.normalize("NFKC", text)
    t = re.sub(r"\s+", " ", t).strip().lower()
    return t


def text_hash(text: Any) -> str:
    return hashlib.sha256(normalize_text_for_key(text).encode("utf-8")).hexdigest()[:16]


def page_key_from_filename(stem: str) -> str:
    """'batch_005_p09_p10' -> 'p9-p10'; 'X_page_032' -> 'p32'; otherwise the stem itself."""
    nums = re.findall(r"(?:^|_)p(?:age_?)?(\d+)(?=_|$)", stem, flags=re.I)
    if nums:
        return "-".join(f"p{int(n)}" for n in nums)
    return stem


def book_key_for_file(path: Path, id_root: Path = EXTRACTED_DIR) -> str:
    """Book/source identifier: the file's directory relative to the dataset root (posix)."""
    try:
        rel = path.resolve().parent.relative_to(id_root.resolve())
        key = rel.as_posix()
        return key if key not in ("", ".") else "_root"
    except ValueError:
        return path.resolve().parent.name


def stable_question_key(book: str, page: str, qnum: Any, question_text: Any) -> str:
    return f"prep404:q:{book}|{page}|{qnum}|{text_hash(question_text)}"


def deterministic_question_id(book: str, page: str, qnum: Any, question_text: Any) -> str:
    """uuid5(PREP404_QUESTION_NAMESPACE, book|page|question-number|sha256(normalized stem)[:16])."""
    return str(uuid.uuid5(PREP404_QUESTION_NAMESPACE, stable_question_key(book, page, qnum, question_text)))


def deterministic_option_id(question_id: str, option_key: str) -> str:
    return str(uuid.uuid5(PREP404_QUESTION_NAMESPACE, f"prep404:opt:{question_id}|{option_key}"))


def question_text_of(q: Dict[str, Any]) -> str:
    for f in STEM_FIELDS:
        v = q.get(f)
        if isinstance(v, str) and v.strip():
            return v
    return ""


def is_placeholder_id(qid: Any) -> bool:
    return not qid or not isinstance(qid, str) or qid.strip().lower() in PLACEHOLDER_IDS or len(qid) < 10


# --------------------------------------------------------------------------- #
# KaTeX delimiter checks
# --------------------------------------------------------------------------- #
def _tokenize_dollars(text: str) -> Tuple[List[Tuple[str, int]], int]:
    """Return ([(token, index)], unescaped_dollar_count). Tokens are '$' or '$$'.

    A backslash escapes the next character, so ``\\$`` is a literal dollar.
    """
    tokens: List[Tuple[str, int]] = []
    count = 0
    i, n = 0, len(text)
    while i < n:
        ch = text[i]
        if ch == "\\":
            i += 2
            continue
        if ch == "$":
            if i + 1 < n and text[i + 1] == "$":
                tokens.append(("$$", i))
                count += 2
                i += 2
                continue
            tokens.append(("$", i))
            count += 1
        i += 1
    return tokens, count


def extract_math_spans(text: str) -> Tuple[List[str], List[str]]:
    """Return (math span contents, error codes) for the $ / $$ delimiters of ``text``."""
    errors: List[str] = []
    tokens, count = _tokenize_dollars(text)
    if count % 2 == 1:
        errors.append("katex_odd_dollar_count")
    spans: List[str] = []
    mode: Optional[str] = None  # None | '$' | '$$'
    start = 0
    for tok, idx in tokens:
        if mode is None:
            mode, start = tok, idx + len(tok)
        elif mode == "$":
            spans.append(text[start:idx])
            if tok == "$$":            # "$a$$b$": close inline, open the next inline span
                mode, start = "$", idx + 2
            else:
                mode = None
        else:  # inside $$ ... $$
            if tok == "$$":
                spans.append(text[start:idx])
                mode = None
            else:
                if "katex_unmatched_display_math" not in errors:
                    errors.append("katex_unmatched_display_math")
    if mode == "$$" and "katex_unmatched_display_math" not in errors:
        errors.append("katex_unmatched_display_math")
    return spans, errors


def braces_balanced(math: str) -> bool:
    depth = 0
    i, n = 0, len(math)
    while i < n:
        ch = math[i]
        if ch == "\\":
            i += 2           # \{ \} \\ are not grouping braces
            continue
        if ch == "{":
            depth += 1
        elif ch == "}":
            depth -= 1
            if depth < 0:
                return False
        i += 1
    return depth == 0


def check_katex(text: Any) -> List[str]:
    """Error codes for one field's text ([] = OK)."""
    if not isinstance(text, str) or "$" not in text:
        return []
    spans, errors = extract_math_spans(text)
    if any(not braces_balanced(s) for s in spans):
        errors.append("katex_unbalanced_braces")
    return errors


def katex_fields(q: Dict[str, Any]) -> Iterable[Tuple[str, str]]:
    """(field_path, text) for every field that may contain math."""
    for f in STEM_FIELDS + EXTRA_TEXT_FIELDS + EXPLANATION_FIELDS:
        v = q.get(f)
        if isinstance(v, str):
            yield f, v
    opts = q.get("options")
    if isinstance(opts, list):
        for i, opt in enumerate(opts):
            if isinstance(opt, str):
                yield f"options[{i}]", opt
            elif isinstance(opt, dict):
                for tf in OPTION_TEXT_FIELDS + ("explanation",):
                    if isinstance(opt.get(tf), str):
                        yield f"options[{i}].{tf}", opt[tf]


# --------------------------------------------------------------------------- #
# Structural validation
# --------------------------------------------------------------------------- #
def normalize_option_key(key: Any) -> str:
    if key is None:
        return ""
    k = str(key).strip().strip("()[].:) ").strip().lower()
    k = BANGLA_OPTION_LETTERS.get(k, k)
    if k.isdigit() and 1 <= int(k) <= 26:
        k = chr(ord("a") + int(k) - 1)
    return k


def _declared_answer_keys(q: Dict[str, Any], option_keys: Optional[List[str]] = None,
                          option_texts: Optional[List[str]] = None) -> List[str]:
    """Answer key(s) declared on the record, normalized to option keys ('a', 'b', ...).

    Accepts a key ("C", "(c)", "ক", "3"), several keys ("a, b"), or the full
    text of an option (some legacy batches store the option text itself).
    """
    option_keys = option_keys or []
    norm_texts = [normalize_text_for_key(t) for t in (option_texts or [])]
    for f in ANSWER_FIELDS:
        v = q.get(f)
        if v is None or (isinstance(v, str) and not v.strip()):
            continue
        sv = str(v)
        if f == "answer":
            m = re.match(r"^\s*\(?([A-Ea-eক-ঙ1-5])\)", sv)   # "(a) $\frac{1}{2}$"
            if not m:
                continue
            return [normalize_option_key(m.group(1))]
        whole = normalize_option_key(sv)
        if whole in option_keys:
            return [whole]
        nt = normalize_text_for_key(sv)
        if nt and nt in norm_texts:                         # answer stored as option text
            return [option_keys[norm_texts.index(nt)]]
        parts = [p for p in re.split(r"[,/;&]|\band\b", sv) if p.strip()]
        if len(parts) > 1 and all(normalize_option_key(p) in option_keys for p in parts):
            return [normalize_option_key(p) for p in parts]
        return [whole]
    return []


def _option_key(opt: Any, idx: int) -> str:
    if isinstance(opt, dict):
        for kf in OPTION_KEY_FIELDS:
            if opt.get(kf) not in (None, ""):
                return normalize_option_key(opt[kf])
    return chr(ord("a") + idx)


def _option_text(opt: Any) -> str:
    if isinstance(opt, str):
        return opt
    if isinstance(opt, dict):
        for tf in OPTION_TEXT_FIELDS:
            v = opt.get(tf)
            if isinstance(v, str) and v.strip():
                return v
    return ""


def is_question_record(q: Dict[str, Any]) -> bool:
    if q.get("item_type") in KNOWN_ITEM_TYPES and q.get("item_type") != "cover_intro_page":
        return True
    return bool(question_text_of(q)) or bool(q.get("options"))


def is_mcq(q: Dict[str, Any]) -> bool:
    it = q.get("item_type")
    if it in MCQ_ITEM_TYPES:
        return True
    return it is None and isinstance(q.get("options"), list) and len(q["options"]) > 0


def validate_record(q: Any) -> List[Dict[str, str]]:
    """Structural + KaTeX validation of one (sanitized) record. Returns issue dicts."""
    issues: List[Dict[str, str]] = []

    def add(code: str, field: str = "", detail: str = "") -> None:
        issues.append({"code": code, "severity": "error" if code in ERROR_CODES else "warning",
                       "field": field, "detail": detail})

    if not isinstance(q, dict):
        add("record_not_object", detail=type(q).__name__)
        return issues
    if not is_question_record(q):
        add("non_question_record", detail=",".join(sorted(q.keys()))[:120])
        return issues

    qid = q.get("id")
    if is_placeholder_id(qid):
        add("missing_id", "id", repr(qid))
    elif not UUID_RE.match(qid):
        add("id_not_uuid", "id", qid)

    if not question_text_of(q):
        add("missing_stem", "/".join(STEM_FIELDS))

    it = q.get("item_type")
    if it is None:
        add("missing_item_type", "item_type")
    elif it not in KNOWN_ITEM_TYPES:
        add("unknown_item_type", "item_type", str(it))

    if is_mcq(q):
        opts = q.get("options") if isinstance(q.get("options"), list) else []
        if not (MIN_MCQ_OPTIONS <= len(opts) <= MAX_MCQ_OPTIONS):
            add("mcq_option_count_out_of_range", "options", f"{len(opts)} options")
        keys = [_option_key(o, i) for i, o in enumerate(opts)]
        for i, o in enumerate(opts):
            if not _option_text(o).strip():
                add("option_missing_text", f"options[{i}]")
        dupes = sorted(k for k, c in Counter(keys).items() if c > 1)
        if dupes:
            add("duplicate_option_key", "options", ",".join(dupes))
        declared = _declared_answer_keys(q, keys, [_option_text(o) for o in opts])
        flagged = sorted({keys[i] for i, o in enumerate(opts) if isinstance(o, dict) and o.get("is_correct") is True})
        if not declared and not flagged:
            add("missing_answer_key", "correct_answer")
        missing = [k for k in declared if k not in keys]
        if missing:
            add("answer_key_not_in_options", "correct_answer",
                f"answer {missing} not in option keys {keys}")
        elif declared and flagged and sorted(set(declared)) != flagged:
            add("answer_key_flag_mismatch", "correct_answer", f"declared {declared} vs is_correct {flagged}")

    for field, text in katex_fields(q):
        for code in check_katex(text):
            add(code, field, text[:160])
    return issues


# --------------------------------------------------------------------------- #
# Sanitization (original steps + deterministic ids)
# --------------------------------------------------------------------------- #
def assign_ids(data: List[Any], book: str, page: str, reassign_ids: bool, stats: Dict[str, Any]) -> bool:
    modified = False
    seen_text: Counter = Counter()
    for q in data:
        if not isinstance(q, dict):
            continue
        qtext = question_text_of(q)
        qnum = q.get("question_number")
        h = text_hash(qtext)
        occurrence = seen_text[h]
        seen_text[h] += 1
        # Stable per-file disambiguator: explicit question_number if present, else the
        # occurrence index of this exact (normalized) text within the file.
        qkey = f"n{qnum}" if qnum not in (None, "") else f"t{occurrence}"
        new_id = deterministic_question_id(book, page, qkey, qtext)
        qid = q.get("id")
        if reassign_ids or is_placeholder_id(qid):
            if qid != new_id:
                q["id"] = new_id
                stats["fixed_uuids"] += 1
                modified = True
            if reassign_ids and isinstance(q.get("options"), list):
                for i, opt in enumerate(q["options"]):
                    if isinstance(opt, dict) and "id" in opt:
                        oid = deterministic_option_id(new_id, _option_key(opt, i))
                        if opt["id"] != oid:
                            opt["id"] = oid
                            modified = True
    return modified


def sanitize_records(data: List[Any], book: str, page: str, reassign_ids: bool = False) -> Dict[str, Any]:
    stats = {
        "fixed_uuids": 0,
        "fixed_math": 0,
        "reclassified_written": 0,
        "converted_str_options": 0,
        "fixed_answers": 0,
        "questions_count": 0,
        "modified": False,
    }
    modified = assign_ids(data, book, page, reassign_ids, stats)

    for q in data:
        stats["questions_count"] += 1
        if not isinstance(q, dict):
            continue

        correct_ans = q.get("correct_answer")
        options = q.get("options", [])

        # 2. Normalize string options to dict options
        if options and isinstance(options, list):
            new_options = []
            has_str_opts = False
            for idx, opt in enumerate(options):
                if isinstance(opt, str):
                    has_str_opts = True
                    key = chr(65 + idx)
                    is_corr = False
                    if correct_ans and str(correct_ans).strip().upper() == key:
                        is_corr = True
                    new_options.append({
                        "key_original": key,
                        "text": opt,
                        "is_correct": is_corr
                    })
                elif isinstance(opt, dict):
                    new_options.append(opt)
            if has_str_opts:
                options = new_options
                q["options"] = options
                stats["converted_str_options"] += 1
                modified = True

        # 3. Reclassify standalone MCQ without options
        if q.get("item_type") == "mcq_standalone" and (not options or len(options) < 2):
            q["item_type"] = "written_analytical"
            stats["reclassified_written"] += 1
            modified = True

        # 4. Synchronize correct_answer with options
        if options and isinstance(options, list):
            marked_opts = [
                opt.get("key_original") for opt in options
                if isinstance(opt, dict) and opt.get("is_correct") is True
            ]
            if marked_opts and not correct_ans:
                q["correct_answer"] = marked_opts[0]
                stats["fixed_answers"] += 1
                modified = True
            elif correct_ans and not marked_opts:
                for opt in options:
                    if isinstance(opt, dict) and str(opt.get("key_original") or "").upper() == str(correct_ans).upper():
                        opt["is_correct"] = True
                        stats["fixed_answers"] += 1
                        modified = True

        # 5. Normalize LaTeX math notation
        for field in ["stem_primary", "stem_secondary", "solution_markdown"]:
            if field in q and isinstance(q[field], str):
                orig = q[field]
                norm = normalize_math(orig)
                if norm != orig:
                    q[field] = norm
                    stats["fixed_math"] += 1
                    modified = True

        # Normalize options math notation
        if options and isinstance(options, list):
            for opt in options:
                if isinstance(opt, dict) and "text" in opt and isinstance(opt["text"], str):
                    orig = opt["text"]
                    norm = normalize_math(orig)
                    if norm != orig:
                        opt["text"] = norm
                        stats["fixed_math"] += 1
                        modified = True

    stats["modified"] = modified
    return stats


def sanitize_batch_file(filepath: Path, dry_run: bool = False, reassign_ids: bool = False,
                        id_root: Path = EXTRACTED_DIR) -> Dict[str, Any]:
    """Sanitize + validate one batch file. Writes it back only if modified and not dry_run."""
    result: Dict[str, Any] = {
        "file": str(filepath), "stats": None, "issues": [], "file_issues": [], "records": 0,
    }
    try:
        with open(filepath, "r", encoding="utf-8") as f:
            raw_text = f.read().strip()
        if not raw_text:
            result["file_issues"].append({"code": "non_list_root_skipped", "severity": "warning",
                                          "field": "", "detail": "empty file"})
            return result
        data = json.loads(raw_text)
    except Exception as e:
        result["file_issues"].append({"code": "corrupt_json", "severity": "error", "field": "", "detail": str(e)[:200]})
        return result

    if not isinstance(data, list):
        result["file_issues"].append({"code": "non_list_root_skipped", "severity": "warning", "field": "",
                                      "detail": f"root is {type(data).__name__}"})
        return result

    work = copy.deepcopy(data) if dry_run else data
    stats = sanitize_records(work, book_key_for_file(filepath, id_root), page_key_from_filename(filepath.stem),
                             reassign_ids=reassign_ids)
    result["stats"] = stats
    result["records"] = len(work)
    for idx, q in enumerate(work):
        rec_issues = validate_record(q)
        if rec_issues:
            result["issues"].append({"index": idx, "id": q.get("id") if isinstance(q, dict) else None,
                                     "issues": rec_issues})

    if stats["modified"] and not dry_run:
        temp_file = filepath.with_suffix(".tmp")
        with open(temp_file, "w", encoding="utf-8") as f:
            json.dump(work, f, indent=2, ensure_ascii=False)
        os.replace(temp_file, filepath)
    return result


# --------------------------------------------------------------------------- #
# Driver
# --------------------------------------------------------------------------- #
def collect_files(paths: List[str]) -> List[Path]:
    if not paths:
        return sorted(EXTRACTED_DIR.glob("**/*.json"))
    out: List[Path] = []
    for p in paths:
        pp = Path(p)
        if pp.is_dir():
            out.extend(sorted(pp.glob("**/*.json")))
        elif pp.exists():
            out.append(pp)
        else:
            print(f"[WARN] path not found: {p}")
    return out


def run_audit(files: List[Path], dry_run: bool, reassign_ids: bool, id_root: Path,
              max_record_details: int = 2000) -> Dict[str, Any]:
    total_stats = Counter()
    error_counts: Counter = Counter()
    warning_counts: Counter = Counter()
    per_file: List[Dict[str, Any]] = []
    failing: List[Dict[str, Any]] = []
    failing_total = 0
    id_locations: Dict[str, List[str]] = {}
    totals = Counter(files_checked=len(files))

    # (duplicate ids across the run are checked separately in add_duplicate_id_errors)
    results = [sanitize_batch_file(f, dry_run=dry_run, reassign_ids=reassign_ids, id_root=id_root)
               for f in files]

    for f, res in zip(files, results):
        file_err = file_warn = 0
        for iss in res["file_issues"]:
            (error_counts if iss["severity"] == "error" else warning_counts)[iss["code"]] += 1
            if iss["severity"] == "error":
                file_err += 1
            else:
                file_warn += 1
        st = res["stats"]
        if st is not None:
            totals["files_sanitized"] += 1
            totals["total_records"] += st["questions_count"]
            if st["modified"]:
                totals["files_modified" if not dry_run else "files_would_modify"] += 1
            for k in ("fixed_uuids", "fixed_math", "converted_str_options", "reclassified_written", "fixed_answers"):
                total_stats[k] += st[k]
        for rec in res["issues"]:
            rec_has_error = False
            for iss in rec["issues"]:
                if iss["severity"] == "error":
                    error_counts[iss["code"]] += 1
                    file_err += 1
                    rec_has_error = True
                else:
                    warning_counts[iss["code"]] += 1
                    file_warn += 1
            if rec_has_error:
                failing_total += 1
                if len(failing) < max_record_details:
                    failing.append({"file": str(f), "index": rec["index"], "id": rec["id"],
                                    "errors": [i for i in rec["issues"] if i["severity"] == "error"]})
        if file_err or file_warn or (st and st["modified"]):
            per_file.append({"file": str(f), "records": res["records"], "errors": file_err,
                             "warnings": file_warn, "modified": bool(st and st["modified"])})
        if file_err:
            totals["files_with_errors"] += 1

    totals["records_with_errors"] = failing_total
    totals["errors"] = sum(error_counts.values())
    totals["warnings"] = sum(warning_counts.values())
    return {
        "totals": dict(totals),
        "sanitization": dict(total_stats),
        "error_counts": dict(error_counts.most_common()),
        "warning_counts": dict(warning_counts.most_common()),
        "per_file": per_file,
        "failing_records": failing,
        "failing_records_truncated": failing_total > len(failing),
    }


def add_duplicate_id_errors(files: List[Path], report: Dict[str, Any], dry_run: bool, reassign_ids: bool,
                            id_root: Path) -> None:
    """Second pass: count ids used by more than one record across the run."""
    seen: Dict[str, Tuple[str, int]] = {}
    dupes: List[Dict[str, Any]] = []
    for f in files:
        try:
            data = json.loads(Path(f).read_text(encoding="utf-8").strip() or "null")
        except Exception:
            continue
        if not isinstance(data, list):
            continue
        if dry_run:  # recompute what the ids WOULD be
            data = copy.deepcopy(data)
            sanitize_records(data, book_key_for_file(Path(f), id_root), page_key_from_filename(Path(f).stem),
                             reassign_ids=reassign_ids)
        for idx, q in enumerate(data):
            if isinstance(q, dict) and isinstance(q.get("id"), str) and not is_placeholder_id(q["id"]):
                if q["id"] in seen:
                    dupes.append({"id": q["id"], "first": f"{seen[q['id']][0]}#{seen[q['id']][1]}",
                                  "duplicate": f"{f}#{idx}"})
                else:
                    seen[q["id"]] = (str(f), idx)
    if dupes:
        report["error_counts"]["duplicate_id"] = len(dupes)
        report["totals"]["errors"] = report["totals"].get("errors", 0) + len(dupes)
        report["duplicate_ids"] = dupes[:500]


def main(argv: Optional[List[str]] = None) -> int:
    ap = argparse.ArgumentParser(description="Audit + sanitize Prep404 parsed question batch JSON.")
    ap.add_argument("paths", nargs="*", help=f"Files or directories (default: {EXTRACTED_DIR})")
    ap.add_argument("--dry-run", action="store_true", help="Validate and report only; never write batch files")
    ap.add_argument("--reassign-ids", action="store_true",
                    help="Replace ALL question ids (and existing option ids) with deterministic uuid5 ids")
    ap.add_argument("--allow-errors", action="store_true", help="Exit 0 even if validation errors are found")
    ap.add_argument("--report", default=str(DEFAULT_REPORT), help="JSON report path")
    ap.add_argument("--id-root", default=str(EXTRACTED_DIR),
                    help="Root used to derive the book key for ids (keep the default for stable ids)")
    ap.add_argument("--max-record-details", type=int, default=2000,
                    help="Max failing records listed individually in the report")
    args = ap.parse_args(argv)

    if hasattr(sys.stdout, "reconfigure"):
        try:
            sys.stdout.reconfigure(encoding="utf-8")
        except Exception:
            pass

    id_root = Path(args.id_root)
    files = collect_files(args.paths)
    print("=" * 70)
    print("  Prep404 Master JSON Audit and Sanitizer" + ("  [DRY RUN]" if args.dry_run else ""))
    print(f"  Target: {', '.join(args.paths) if args.paths else EXTRACTED_DIR}")
    print("=" * 70)
    print(f"Discovered {len(files)} parsed batch JSON files.")

    report = run_audit(files, args.dry_run, args.reassign_ids, id_root, args.max_record_details)
    add_duplicate_id_errors(files, report, args.dry_run, args.reassign_ids, id_root)
    passed = report["totals"].get("errors", 0) == 0
    report = {
        "generated_at": _dt.datetime.now().isoformat(timespec="seconds"),
        "dry_run": args.dry_run,
        "reassign_ids": args.reassign_ids,
        "id_namespace": str(PREP404_QUESTION_NAMESPACE),
        "inputs": args.paths or [str(EXTRACTED_DIR)],
        "passed": passed,
        "error_code_descriptions": ERROR_CODES,
        "warning_code_descriptions": WARNING_CODES,
        **report,
    }
    report_path = Path(args.report)
    report_path.parent.mkdir(parents=True, exist_ok=True)
    report_path.write_text(json.dumps(report, indent=2, ensure_ascii=False), encoding="utf-8")

    t, s = report["totals"], report["sanitization"]
    print("\n" + "=" * 70)
    print("  Sanitization Complete - Summary Report" + ("  [DRY RUN: nothing written]" if args.dry_run else ""))
    print("=" * 70)
    print(f"  Files Checked:             {t.get('files_checked', 0)}")
    if args.dry_run:
        print(f"  Files Would Modify:        {t.get('files_would_modify', 0)}")
    else:
        print(f"  Files Modified:            {t.get('files_modified', 0)}")
    print(f"  Total Records Processed:   {t.get('total_records', 0)}")
    print(f"  Ids Assigned (uuid5):      {s.get('fixed_uuids', 0)}")
    print(f"  Math Delimiters Fixed:     {s.get('fixed_math', 0)}")
    print(f"  String Options Converted:  {s.get('converted_str_options', 0)}")
    print(f"  MCQ->Written Reclassified: {s.get('reclassified_written', 0)}")
    print(f"  Answer Keys Synchronized:  {s.get('fixed_answers', 0)}")
    print("-" * 70)
    print(f"  Records With Errors:       {t.get('records_with_errors', 0)}")
    print(f"  Errors / Warnings:         {t.get('errors', 0)} / {t.get('warnings', 0)}")
    for code, n in report["error_counts"].items():
        print(f"    ERROR   {code:<34} {n}")
    for code, n in report["warning_counts"].items():
        print(f"    warning {code:<34} {n}")
    print(f"  Report: {report_path}")
    print(f"  Result: {'PASS' if passed else 'FAIL'}" + (" (--allow-errors)" if not passed and args.allow_errors else ""))
    print("=" * 70)
    return 0 if passed or args.allow_errors else 1


if __name__ == "__main__":
    sys.exit(main())
