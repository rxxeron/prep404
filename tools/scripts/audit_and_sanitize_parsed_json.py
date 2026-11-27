#!/usr/bin/env python3
"""
Prep404 Master JSON Audit and Sanitizer
Scans all parsed question batch files in tools/extracted_data/extracted_parsed_data,
validates structure, repairs UUIDs, normalizes math delimiters to native $ ... $,
converts string options to structured option objects, synchronizes correct_answer,
and ensures zero broken schema items.
"""

import os
import glob
import json
import uuid
import re
from pathlib import Path

EXTRACTED_DIR = Path(r"E:\01_Development_Projects\Prep404\tools\extracted_data\extracted_parsed_data")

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

def sanitize_batch_file(filepath: Path) -> dict:
    stats = {
        "fixed_uuids": 0,
        "fixed_math": 0,
        "reclassified_written": 0,
        "converted_str_options": 0,
        "fixed_answers": 0,
        "questions_count": 0,
        "modified": False
    }

    try:
        with open(filepath, "r", encoding="utf-8") as f:
            raw_text = f.read().strip()
            if not raw_text:
                return stats
            data = json.loads(raw_text)
    except Exception as e:
        print(f"[ERROR] Corrupt JSON in {filepath.name}: {e}")
        return stats

    if not isinstance(data, list):
        return stats

    modified = False

    for q in data:
        stats["questions_count"] += 1

        # 1. Fix placeholder UUID
        qid = q.get("id")
        if not qid or qid == "uuid-v4" or not isinstance(qid, str) or len(qid) < 10:
            q["id"] = str(uuid.uuid4())
            stats["fixed_uuids"] += 1
            modified = True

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
                    if isinstance(opt, dict) and opt.get("key_original", "").upper() == str(correct_ans).upper():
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

    if modified:
        stats["modified"] = True
        temp_file = filepath.with_suffix(".tmp")
        with open(temp_file, "w", encoding="utf-8") as f:
            json.dump(data, f, indent=2, ensure_ascii=False)
        os.replace(temp_file, filepath)

    return stats


def main():
    print("=" * 70)
    print("  Prep404 Master JSON Audit and Sanitizer")
    print(f"  Target Directory: {EXTRACTED_DIR}")
    print("=" * 70)

    all_files = list(EXTRACTED_DIR.glob("**/*.json"))
    print(f"Discovered {len(all_files)} parsed batch JSON files.")

    total_stats = {
        "files_checked": len(all_files),
        "files_modified": 0,
        "total_questions": 0,
        "fixed_uuids": 0,
        "fixed_math": 0,
        "converted_str_options": 0,
        "reclassified_written": 0,
        "fixed_answers": 0,
    }

    for f in all_files:
        st = sanitize_batch_file(f)
        total_stats["total_questions"] += st["questions_count"]
        if st["modified"]:
            total_stats["files_modified"] += 1
            total_stats["fixed_uuids"] += st["fixed_uuids"]
            total_stats["fixed_math"] += st["fixed_math"]
            total_stats["converted_str_options"] += st["converted_str_options"]
            total_stats["reclassified_written"] += st["reclassified_written"]
            total_stats["fixed_answers"] += st["fixed_answers"]

    print("\n" + "=" * 70)
    print("  Sanitization Complete - Summary Report")
    print("=" * 70)
    print(f"  Files Checked:             {total_stats['files_checked']}")
    print(f"  Files Modified:            {total_stats['files_modified']}")
    print(f"  Total Questions Processed: {total_stats['total_questions']}")
    print(f"  Placeholder UUIDs Fixed:   {total_stats['fixed_uuids']}")
    print(f"  Math Delimiters Fixed:     {total_stats['fixed_math']}")
    print(f"  String Options Converted:  {total_stats['converted_str_options']}")
    print(f"  MCQ->Written Reclassified: {total_stats['reclassified_written']}")
    print(f"  Answer Keys Synchronized:  {total_stats['fixed_answers']}")
    print("=" * 70)

if __name__ == "__main__":
    main()
