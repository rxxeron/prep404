#!/usr/bin/env python3
"""
Prep404 High-Speed Multi-Instance Parallel Reparser for Defective Legacy ACS Batches
Leverages Dual-GPU Engine:
  - Local GPU: RTX 4060 Laptop (2 simultaneous slots via Ollama num_parallel=2)
  - Remote Lab PC: RTX A4000 16GB (4 simultaneous slots via labpc.benchly.live)
Total 6 concurrent workers.
Processes 42 defective batches (84 pages) and replaces them in extracted_parsed_data.
"""

import os
import sys
import glob
import json
import base64
import time
import uuid
import re
import queue
import threading
import socket
from pathlib import Path
from datetime import datetime
import urllib.request
import urllib.error

# Set default socket timeout for cloudflare tunnel recovery
socket.setdefaulttimeout(120)

# Paths
BASE_DIR = Path(__file__).resolve().parents[2]
DATASETS_DIR = BASE_DIR / "Prep404_Datasets"
BOOKSCANS_DIR = DATASETS_DIR / "datasets_for_ai" / "book_scans"
EXTRACTED_DIR = DATASETS_DIR / "datasets_for_ai" / "extracted_parsed_data"
BACKUP_DIR = DATASETS_DIR / "tools_extracted_data" / "legacy_backup_reparse"
LOG_FILE = DATASETS_DIR / "tools_extracted_data" / "legacy_reparse.log"

LOCAL_ENDPOINT = "http://localhost:11434"
LOCAL_MODEL = "qwen2.5vl:7b"

REMOTE_ENDPOINT = "https://labpc.benchly.live/v1"
REMOTE_MODEL = "qwen2.5vl:7B"
TOKEN_FILE = BASE_DIR / "remote_ai_service" / "token.txt"
USER_AGENT = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36"

def load_remote_token():
    if TOKEN_FILE.exists():
        with open(TOKEN_FILE, "r", encoding="utf-8") as f:
            return f.read().strip()
    return ""

API_KEY = load_remote_token()

SYSTEM_PROMPT = """You are an expert OCR & examination digitization specialist for competitive exams (HSC, BUET, Medical, Dhaka University).
Your task is to transcribe EVERY question on this scanned exam page into a clean, complete JSON array of questions.

Output strictly a JSON array without markdown formatting or preamble:
[
  {
    "id": "uuid-v4",
    "item_type": "mcq_standalone",
    "question_number": 1,
    "subject_slug": "higher_math",
    "stem_primary": "Full question text with LaTeX math in $ ... $ format",
    "options": [
      {"key_original": "A", "text": "$...$", "is_correct": false},
      {"key_original": "B", "text": "$...$", "is_correct": false},
      {"key_original": "C", "text": "$...$", "is_correct": true},
      {"key_original": "D", "text": "$...$", "is_correct": false}
    ],
    "solution_markdown": "**ব্যাখ্যা / Solution:** Step-by-step mathematical explanation in $...$ format.",
    "badge_label": "Official source / exam year if printed"
  }
]

CRITICAL RULES:
1. Bengali text in UTF-8 Unicode.
2. All mathematical formulas must use standard LaTeX inside $ ... $ (e.g. $\\int x dx$, $\\begin{pmatrix}...\\end{pmatrix}$, $\\frac{a}{b}$). Never truncate equations.
3. Every question must be fully transcribed - do not summarize or skip.
4. If options are not present on the page, set item_type to 'written_analytical' and options to [].
5. Do NOT include commentary like 'Here are the questions' or 'if you have clearer images'.
"""

def log(msg: str):
    timestamp = datetime.now().strftime("%Y-%m-%d %H:%M:%S")
    formatted = f"[{timestamp}] {msg}"
    print(formatted, flush=True)
    with open(LOG_FILE, "a", encoding="utf-8") as lf:
        lf.write(formatted + "\n")

def _clean_and_parse_json(raw: str) -> list:
    raw = re.sub(r"^```json\s*", "", raw, flags=re.MULTILINE)
    raw = re.sub(r"^```\s*", "", raw, flags=re.MULTILINE)
    raw = raw.strip()
    try:
        parsed = json.loads(raw)
        if isinstance(parsed, list):
            return parsed
        elif isinstance(parsed, dict):
            for k in ["questions", "items", "data", "result"]:
                if k in parsed and isinstance(parsed[k], list):
                    return parsed[k]
            return [parsed]
    except Exception:
        m = re.search(r"(\[.*\])", raw, re.DOTALL)
        if m:
            return json.loads(m.group(1))
        raise

def call_local_ollama(image_base64: str, page_hint: str) -> list:
    prompt = f"{SYSTEM_PROMPT}\n\nPage context: {page_hint}"
    payload = {
        "model": LOCAL_MODEL,
        "prompt": prompt,
        "images": [image_base64],
        "stream": False,
        "format": "json",
        "options": {
            "num_predict": 4096,
            "temperature": 0.2
        }
    }
    url = f"{LOCAL_ENDPOINT}/api/generate"
    req = urllib.request.Request(
        url,
        data=json.dumps(payload).encode("utf-8"),
        headers={"Content-Type": "application/json"}
    )
    with urllib.request.urlopen(req, timeout=120) as resp:
        data = json.loads(resp.read().decode("utf-8"))
        raw = data.get("response", "").strip()
        return _clean_and_parse_json(raw)

def call_remote_labpc(image_base64: str, page_hint: str) -> list:
    prompt = f"{SYSTEM_PROMPT}\n\nPage context: {page_hint}"
    payload = {
        "model": REMOTE_MODEL,
        "response_format": {"type": "json_object"},
        "max_tokens": 4096,
        "temperature": 0.2,
        "options": {
            "num_predict": 4096
        },
        "messages": [
            {
                "role": "user",
                "content": [
                    {"type": "text", "text": prompt},
                    {
                        "type": "image_url",
                        "image_url": {"url": f"data:image/jpeg;base64,{image_base64}"}
                    }
                ]
            }
        ]
    }
    url = f"{REMOTE_ENDPOINT}/chat/completions"
    req = urllib.request.Request(
        url,
        data=json.dumps(payload).encode("utf-8"),
        headers={
            "Content-Type": "application/json",
            "Authorization": f"Bearer {API_KEY}",
            "User-Agent": USER_AGENT,
        }
    )
    with urllib.request.urlopen(req, timeout=120) as resp:
        data = json.loads(resp.read().decode("utf-8"))
        raw = data["choices"][0]["message"]["content"].strip()
        return _clean_and_parse_json(raw)

class BatchReparseTask:
    def __init__(self, rel_folder: str, batch_file_name: str, pages: list):
        self.rel_folder = rel_folder
        self.batch_file_name = batch_file_name
        self.pages = pages
        self.output_file = EXTRACTED_DIR / rel_folder / batch_file_name

def worker_loop(worker_id: str, backend_type: str, task_queue: queue.Queue, stats: dict, lock: threading.Lock):
    while True:
        try:
            task: BatchReparseTask = task_queue.get(timeout=3)
        except queue.Empty:
            break

        log(f"[{worker_id} - {backend_type}] Reparsing {task.rel_folder} | {task.batch_file_name} (pages {task.pages}) ...")
        t0 = time.time()
        all_batch_questions = []
        batch_success = True

        for p_num in task.pages:
            img_path = BOOKSCANS_DIR / task.rel_folder / f"page_{p_num:03d}.jpg"
            if not img_path.exists():
                log(f"[{worker_id} - {backend_type}] ✗ Missing image {img_path}")
                continue

            page_success = False
            for attempt in range(1, 3):
                try:
                    with open(img_path, "rb") as f:
                        b64 = base64.b64encode(f.read()).decode("utf-8")

                    hint = f"Book category: {task.rel_folder}, Page number: {p_num}"
                    if backend_type == "LOCAL_GPU":
                        qs = call_local_ollama(b64, hint)
                    else:
                        qs = call_remote_labpc(b64, hint)

                    for q in qs:
                        q["id"] = str(uuid.uuid4())
                        q["page"] = p_num
                        q["source_rel"] = f"{task.rel_folder}/page_{p_num:03d}.jpg"

                    all_batch_questions.extend(qs)
                    page_success = True
                    break
                except Exception as e:
                    log(f"[{worker_id} - {backend_type}] ✗ Attempt {attempt} failed on page_{p_num:03d}: {e}")
                    time.sleep(2)

            if not page_success:
                batch_success = False
                break

        if batch_success and all_batch_questions:
            # Atomically write to output_file
            task.output_file.parent.mkdir(parents=True, exist_ok=True)
            tmp_out = task.output_file.with_suffix(".tmp")
            with open(tmp_out, "w", encoding="utf-8") as out:
                json.dump(all_batch_questions, out, indent=2, ensure_ascii=False)
            os.replace(tmp_out, task.output_file)

            # Remove from backup
            backup_file = BACKUP_DIR / task.rel_folder / task.batch_file_name
            if backup_file.exists():
                backup_file.unlink()

            elapsed = time.time() - t0
            log(f"[{worker_id} - {backend_type}] ✓ SAVED {task.batch_file_name} ({len(all_batch_questions)} Qs in {elapsed:.1f}s)")
            with lock:
                stats["completed"] += 1
                stats["questions"] += len(all_batch_questions)
        else:
            with lock:
                stats["failed"] += 1
            log(f"[{worker_id} - {backend_type}] [FAIL] Gave up on {task.batch_file_name}")

        task_queue.task_done()

def main():
    print("=" * 80)
    print("  Prep404 Defective Legacy ACS Batch Reparser")
    print(f"  Local GPU (RTX 4060): {LOCAL_ENDPOINT}")
    print(f"  Remote Lab PC (RTX A4000): {REMOTE_ENDPOINT}")
    print("=" * 80)

    backup_files = list(BACKUP_DIR.glob("**/*.json"))
    log(f"Discovered {len(backup_files)} defective batches in backup queue.")

    if not backup_files:
        log("No defective batches to reparse! Everything is already completed.")
        return

    work_q = queue.Queue()
    for bf in sorted(backup_files):
        rel = bf.relative_to(BACKUP_DIR)
        rel_folder = str(rel.parent)
        batch_name = rel.name
        nums = [int(n) for n in re.findall(r"p(\d+)", batch_name)]
        work_q.put(BatchReparseTask(rel_folder, batch_name, nums))

    total_tasks = work_q.qsize()
    log(f"Work Queue: {total_tasks} batch files queued for re-extraction.")

    stats = {"completed": 0, "failed": 0, "questions": 0}
    lock = threading.Lock()
    t_start = time.time()

    threads = []
    # 2 Local GPU workers
    for i in range(1, 3):
        t = threading.Thread(
            target=worker_loop,
            args=(f"LocalWorker-{i}", "LOCAL_GPU", work_q, stats, lock),
            daemon=True
        )
        t.start()
        threads.append(t)

    # 4 Remote Lab PC workers
    for i in range(1, 5):
        t = threading.Thread(
            target=worker_loop,
            args=(f"RemoteLab-{i}", "REMOTE_LABPC", work_q, stats, lock),
            daemon=True
        )
        t.start()
        threads.append(t)

    log("Spawned 6 parallel workers. Processing active queue...")

    while any(t.is_alive() for t in threads):
        time.sleep(5)
        with lock:
            done = stats["completed"] + stats["failed"]
            qs = stats["questions"]
        elapsed = time.time() - t_start
        rate = (done / (elapsed / 60.0)) if elapsed > 0 else 0
        rem = total_tasks - done
        log(f"[Progress] Completed: {done}/{total_tasks} ({done/total_tasks*100:.1f}%) | Extracted: {qs} Qs | Remaining: {rem} | Rate: {rate:.1f} b/min")
        if done >= total_tasks:
            break

    for t in threads:
        t.join(timeout=1)

    elapsed_total = time.time() - t_start
    log("=" * 80)
    log(f"All worker threads finished in {elapsed_total:.1f} seconds.")
    log(f"Total Batches Reparsed: {stats['completed']}")
    log(f"Total Questions Saved:   {stats['questions']}")
    log(f"Total Failures:          {stats['failed']}")
    log("=" * 80)

if __name__ == "__main__":
    main()
