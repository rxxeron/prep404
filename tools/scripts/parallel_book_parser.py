"""
Multi-Instance High-Performance BookScans Parsing Engine
Leverages local laptop GPU (NVIDIA RTX 4060) and Remote Lab PC (NVIDIA RTX A4000 16GB)
Runs 6 parallel extraction instances simultaneously with full token budget & socket-level timeout.
"""

import os
import sys
import re
import json
import time
import uuid
import base64
import socket
import urllib.request
import urllib.error
import threading
import queue
from datetime import datetime
from pathlib import Path

# Enforce OS-level socket timeout so TCP half-open connections never hang
socket.setdefaulttimeout(120)

# ---------------------------------------------------------------------------
# Directories & Configurations
# ---------------------------------------------------------------------------
BASE_E = Path(__file__).resolve().parents[2]
DATASETS_DIR = BASE_E / "Prep404_Datasets"
BOOKSCANS_DIR = DATASETS_DIR / "datasets_for_ai" / "book_scans"
EXTRACTED_DIR = DATASETS_DIR / "datasets_for_ai" / "extracted_parsed_data"
LOG_FILE = DATASETS_DIR / "tools_extracted_data" / "parsing_pipeline.log"

LOCAL_ENDPOINT = "http://localhost:11434"
REMOTE_ENDPOINT = "https://labpc.benchly.live/v1"
API_KEY = "ollama"
USER_AGENT = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) Prep404Parser/2.0"

SYSTEM_PROMPT = """You are an expert OCR & LaTeX Exam Question Parser for admission tests and competitive exams.
Analyze the provided scanned book page and transcribe every single question into clean JSON format.

RULES:
1. Extract ALL questions present on the page.
2. If text is Bengali, preserve exact Bengali Unicode.
3. If text is English, preserve exact English.
4. Wrap all mathematical symbols, formulas, and units in clean LaTeX notation (e.g., $E = mc^2$, $v = 20\\text{ m/s}$, $\\text{sp}^2$, $\\alpha, \\beta$).
5. Format options into A, B, C, D (and E if present). Identify the correct answer if marked or evident.
6. Provide or extract a complete, high-quality solution/explanation with step-by-step reasoning.
7. Return a VALID JSON list of question objects matching this schema:
[
  {
    "id": "uuid-v4",
    "item_type": "mcq_standalone",
    "question_number": int,
    "subject_slug": "physics|chemistry|higher_math|biology|english|toefl|sat",
    "stem_primary": "Question text with $LaTeX$",
    "options": [
      {"key_original": "A", "text": "Option text with $LaTeX$", "is_correct": bool},
      {"key_original": "B", "text": "Option text with $LaTeX$", "is_correct": bool},
      {"key_original": "C", "text": "Option text with $LaTeX$", "is_correct": bool},
      {"key_original": "D", "text": "Option text with $LaTeX$", "is_correct": bool}
    ],
    "solution_markdown": "**ব্যাখ্যা / Solution:** Step-by-step reasoning...",
    "badge_label": "Official source / exam year"
  }
]
Return ONLY the raw JSON array. Do not include markdown code block backticks."""


def log(msg: str):
    timestamp = datetime.now().strftime("%Y-%m-%d %H:%M:%S")
    formatted = f"[{timestamp}] {msg}"
    print(formatted)
    sys.stdout.flush()
    try:
        with open(LOG_FILE, "a", encoding="utf-8") as lf:
            lf.write(formatted + "\n")
    except Exception:
        pass


def call_local_ollama(image_base64: str, page_hint: str) -> list:
    """Send image to Local Laptop GPU (RTX 4060) via Ollama API."""
    prompt = f"{SYSTEM_PROMPT}\n\nPage context: {page_hint}"
    payload = {
        "model": "qwen2.5vl:7b",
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
    """Send image to Remote Lab PC (RTX A4000) via Cloudflare Tunnel."""
    prompt = f"{SYSTEM_PROMPT}\n\nPage context: {page_hint}"
    payload = {
        "model": "qwen2.5vl:7B",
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


def _clean_and_parse_json(raw: str) -> list:
    """Clean markdown fence or extra keys and return list of questions."""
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


# ---------------------------------------------------------------------------
# Task Queue & Worker Thread
# ---------------------------------------------------------------------------
class ParseTask:
    def __init__(self, rel_folder: str, page_num: int, image_path: Path, output_file: Path):
        self.rel_folder = rel_folder
        self.page_num = page_num
        self.image_path = image_path
        self.output_file = output_file


def worker_loop(worker_id: str, backend_type: str, task_queue: queue.Queue, stats: dict, lock: threading.Lock):
    while True:
        try:
            task: ParseTask = task_queue.get(timeout=3)
        except queue.Empty:
            break

        log(f"[{worker_id} - {backend_type}] Starting {task.rel_folder} | page_{task.page_num:03d} ...")
        t0 = time.time()
        success = False

        for attempt in range(1, 3):
            try:
                with open(task.image_path, "rb") as f:
                    b64 = base64.b64encode(f.read()).decode("utf-8")

                hint = f"Book category: {task.rel_folder}, Page number: {task.page_num}"
                if backend_type == "LOCAL_GPU":
                    questions = call_local_ollama(b64, hint)
                else:
                    questions = call_remote_labpc(b64, hint)

                # Ensure uniform fields & IDs
                for q in questions:
                    if not q.get("id"):
                        q["id"] = str(uuid.uuid4())
                    q["page"] = task.page_num
                    q["source_rel"] = f"{task.rel_folder}/page_{task.page_num:03d}.jpg"

                # Save output atomically
                task.output_file.parent.mkdir(parents=True, exist_ok=True)
                temp_file = task.output_file.with_suffix(".tmp")
                with open(temp_file, "w", encoding="utf-8") as out:
                    json.dump(questions, out, indent=2, ensure_ascii=False)
                os.replace(temp_file, task.output_file)

                elapsed = time.time() - t0
                log(f"[{worker_id} - {backend_type}] ✓ SAVED {task.output_file.name} ({len(questions)} Qs in {elapsed:.1f}s)")
                
                with lock:
                    stats["completed"] += 1
                    stats["questions"] += len(questions)
                success = True
                break

            except Exception as e:
                log(f"[{worker_id} - {backend_type}] ✗ Attempt {attempt} failed for page_{task.page_num:03d}: {e}")
                time.sleep(2)

        if not success:
            with lock:
                stats["failed"] += 1
            log(f"[{worker_id} - {backend_type}] [FAIL] Gave up on page_{task.page_num:03d}")

        task_queue.task_done()


def build_work_queue() -> queue.Queue:
    """Build list of unparsed pages by checking existing files in extracted_parsed_data."""
    q = queue.Queue()

    targets = [
        ("Engineering qn Bank\\Physics 2nd paper", "Engineering_qn_Bank\\physics_2nd_paper", [67]),
        ("Toefl\\Gramnar Review", "Toefl\\Gramnar_Review", list(range(118, 139))),
        ("Physics Text Book\\Part 1", "Physics_Text_Book\\Part_1", list(range(1, 13))),
        ("Physics 1st Paper\\Chapter 3", "Physics_1st_Paper\\Chapter_3", list(range(1, 11))),
        ("Physics 1st Paper\\Chapter 4", "Physics_1st_Paper\\Chapter_4", list(range(1, 10))),
        ("Physics 1st Paper\\Chapter 5", "Physics_1st_Paper\\Chapter_5", list(range(1, 8))),
        ("Physics 1st Paper\\Chapter 6", "Physics_1st_Paper\\Chapter_6", list(range(1, 9))),
        ("Physics 1st Paper\\Chapter 7", "Physics_1st_Paper\\Chapter_7", list(range(1, 9))),
        ("Physics 1st Paper\\Chapter 8", "Physics_1st_Paper\\Chapter_8", list(range(1, 9))),
        ("Physics 1st Paper\\Chapter 9", "Physics_1st_Paper\\Chapter_9", list(range(1, 10))),
        ("Physics 1st Paper\\Chapter 10", "Physics_1st_Paper\\Chapter_10", list(range(1, 10))),
        ("Physics 1st(ishaq)\Exercise mcq", "Physics_1st_ishaq\\Exercise_mcq", list(range(1, 104))),
        ("SAT Math\\The College Panda", "SAT_Math\\The_College_Panda", list(range(1, 166)))
    ]

    for scan_sub, ext_sub, page_list in targets:
        scan_folder = BOOKSCANS_DIR / scan_sub
        ext_folder = EXTRACTED_DIR / ext_sub

        for p_num in page_list:
            img_file = scan_folder / f"page_{p_num:03d}.jpg"
            if not img_file.exists():
                continue

            already_done = False
            if ext_folder.exists():
                for f in ext_folder.glob("*.json"):
                    nums = [int(n) for n in re.findall(r"p(\d+)", f.name)]
                    if p_num in nums:
                        already_done = True
                        break
                    if f"batch_{p_num:03d}" in f.name:
                        already_done = True
                        break

            if not already_done:
                batch_filename = f"batch_{p_num:03d}_p{p_num:02d}.json"
                out_path = ext_folder / batch_filename
                q.put(ParseTask(scan_sub, p_num, img_file, out_path))

    return q


def main():
    print("=" * 80)
    print("  Prep404 High-Speed Multi-Instance Parallel Parsing Engine")
    print(f"  Local GPU (RTX 4060 - 2 simultaneous slots): {LOCAL_ENDPOINT}")
    print(f"  Remote Lab PC (RTX A4000 - 4 simultaneous slots): {REMOTE_ENDPOINT}")
    print("=" * 80)

    work_q = build_work_queue()
    total_tasks = work_q.qsize()
    log(f"Initialized Work Queue: {total_tasks} remaining unparsed pages to process.")

    if total_tasks == 0:
        log("No unparsed pages left in queue. All targets up to date!")
        return

    num_local = 2
    num_remote = 4

    threads = []
    stats = {"completed": 0, "failed": 0, "questions": 0}
    lock = threading.Lock()

    t_start = time.time()

    # Launch Local GPU workers
    for i in range(1, num_local + 1):
        t = threading.Thread(
            target=worker_loop,
            args=(f"LocalWorker-{i}", "LOCAL_GPU", work_q, stats, lock),
            daemon=True
        )
        t.start()
        threads.append(t)

    # Launch Remote Lab PC workers
    for i in range(1, num_remote + 1):
        t = threading.Thread(
            target=worker_loop,
            args=(f"RemoteLab-{i}", "REMOTE_LABPC", work_q, stats, lock),
            daemon=True
        )
        t.start()
        threads.append(t)

    log(f"Spawned {len(threads)} parallel extraction workers (2 Local RTX 4060 + 4 Remote RTX A4000).")

    # Monitor progress
    while any(t.is_alive() for t in threads):
        time.sleep(5)
        with lock:
            done = stats["completed"]
            qs = stats["questions"]
            fail = stats["failed"]
        remaining = total_tasks - done - fail
        rate = done / (max(time.time() - t_start, 1) / 60)
        log(f"[Progress] Completed: {done}/{total_tasks} ({done*100/total_tasks:.1f}%) | Extracted: {qs} Qs | Remaining: {remaining} | Rate: {rate:.1f} p/min")

    for t in threads:
        t.join()

    total_time = time.time() - t_start
    log("=" * 80)
    log(f"All worker threads finished in {total_time:.1f} seconds.")
    log(f"Total Pages Processed: {stats['completed']}")
    log(f"Total Questions Saved: {stats['questions']}")
    log(f"Total Failures: {stats['failed']}")
    log("=" * 80)


if __name__ == "__main__":
    main()
