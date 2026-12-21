# Prep404 — Complete End-to-End AI, Distributed Book Parsing, Dataset Engineering, QLoRA Fine-Tuning & Hybrid RAG Technical Dossier (Faculty Submission)

**Generated:** `2026-12-11 15:44:45`  
**Project:** **Prep404** (Bangladesh HSC & University Admission AI Learning Platform — FourZeroFour Technologies)  
**Scope:** Complete, uncompacted technical record containing full system architecture, every model specification, live SQLite database & dataset metrics, complete terminal logs (parsing, OCR benchmarking, reparsing, and QLoRA training), verbatim sample outputs/responses across every pipeline stage, and complete source code for all core parsing, training, evaluation, and production AI service modules.  
**Security Note:** All raw API keys, JWTs, and database credentials have been automatically redacted (`[REDACTED_*]`) for safe academic/faculty review.

---

## Table of Contents

1. [System Architecture & Infrastructure](#1-system-architecture--infrastructure)
2. [Complete Model Registry & Hardware Specifications](#2-complete-model-registry--hardware-specifications)
3. [Complete Dataset Inventory, SQLite State DB & Quantitative Metrics](#3-complete-dataset-inventory-sqlite-state-db--quantitative-metrics)
4. [Complete Terminal Logs (Parsing, OCR Benchmarks, Reparsing & QLoRA Training)](#4-complete-terminal-logs-parsing-ocr-benchmarks-reparsing--qlora-training)
5. [Verbatim Sample Responses & Pipeline Data Artifacts](#5-verbatim-sample-responses--pipeline-data-artifacts)
6. [Complete Uncompacted Source Code](#6-complete-uncompacted-source-code)
   - [6A. Distributed Book & PDF Parsing Pipeline (`aapathshala_parser/`)](#6a-distributed-book--pdf-parsing-pipeline-aapathshala_parser)
   - [6B. AI Dataset, QLoRA Training, Hybrid RAG & 6-Model Benchmark Pipeline (`ai_training_pipeline/`)](#6b-ai-dataset-qlora-training-hybrid-rag--6-model-benchmark-pipeline-ai_training_pipeline)
   - [6C. Book Scan Preprocessing, Parallel Parser & Quality Audit Tools (`tools/`)](#6c-book-scan-preprocessing-parallel-parser--quality-audit-tools-tools)
   - [6D. Production AI Microservice Core (`microservices/prep404-ai-service/src/services/`)](#6d-production-ai-microservice-core-microservicesprep404-ai-servicesrcservices)

---
## 1. System Architecture & Infrastructure

### 1.1 End-to-End Pipeline Architecture (Ingestion -> Distributed OCR -> Dataset Curation -> QLoRA -> Hybrid RAG -> Production Serving)

```mermaid
flowchart TD
    subgraph S1["Stage 1: Raw Educational Sources"]
        A1["AApathshala Google Drive Library (46k Catalog / 26,655 Tracked PDFs)"]
        A2["Physical Book Scans (ACS, Udvash, Joykoly, HSC NCTB, SAT, TOEFL)"]
        A3["Legacy Extracted Exam & Question Banks"]
    end

    subgraph S2["Stage 2: Multi-Tier Distributed Parsing Engine"]
        B0["Google Sheets CloudTracker + SQLite WAL State DB (ultra_local_state.db)"]
        B1["Tier 1 CPU Fast-Path: PyMuPDF (fitz) + Custom Bijoy-to-Unicode ANSI Decoder"]
        B2["Tier 2 Local RTX 4060 GPU: PaddleOCR-VL-1.6-GGUF (Ollama)"]
        B3["Tier 3 Auto-Slice Recovery: Top/Bottom Page Split on Repetition/Truncation"]
        B4["Tier 4 Escalation VLM: Qwen2.5-VL-3B / 7B"]
        B5["Remote 18-Node RTX A4000 Cluster (*.benchly.live via Cloudflare Tunnels)"]
        B6["Multi-Key Rate-Limited Gemini API Pool (7 Keys, 56 RPM, 429 Auto-Cooldown)"]
        B7["Content-Hash Zstd Page Cache (90,665 Unique Cached Pages)"]
    end

    subgraph S3["Stage 3: Quality Control, Categorization & Zero-Leakage Dataset Splitting"]
        C1["Quality Gates: Control-Char Removal, Bijoy Garble Detector, Balanced KaTeX LaTeX Validator, Min-Length Filter"]
        C2["Categorized Master Catalog: 1,841 Books -> 112,163 Unique Questions (v2) & 277,502 RAG Chunks"]
        C3["Deterministic Book-Level Split (88% Train / 6% Val / 6% Test — 0% Book Leakage)"]
        C4["Balanced SFT Corpus: 51,019 ChatML Pairs (41,454 Direct STEM + 9,565 Socratic L1/L2 Hints)"]
        C5["Stratified Unseen-Book Benchmark: eval_200_benchmark.jsonl (40x5 Subjects)"]
    end

    subgraph S4["Stage 4: QLoRA Fine-Tuning & Hybrid RAG"]
        D1["Unsloth QLoRA (NF4 4-bit, BF16, r=16, alpha=32) on RTX 4060 8GB"]
        D2["Prep404-Qwen3.5-4B-Socratic (21.23M Trainable / 4.56B Total Params = 0.47%)"]
        D3["GGUF Q4_K_M Export (~2.5 GB) -> Local Ollama Serving"]
        D4["Hybrid RAG Index: 277,502 Chunks (Subject-Filtered BM25/FTS5 + Multilingual-E5 / BGE-M3 + RRF)"]
    end

    subgraph S5["Stage 5: Production AI Microservice & 6-Model Benchmark"]
        E1["prep404-ai-service (Node.js / TypeScript)"]
        E2["AI Fleet Balancer (Multi-Node Ollama Pool) + Cloud LLM Fallback"]
        E3["Socratic Answer-Leak Guard + PII Redaction + Telemetry"]
        E4["6-Model Head-to-Head Benchmark (Gemini, GPT, Claude, Grok, Qwen, Gemma, Prep404)"]
    end

    A1 --> B0
    A2 --> B0
    A3 --> C1
    B0 --> B1
    B1 -->|"Scanned / Complex Math"| B2
    B1 -->|"Distributed Queue"| B5
    B1 -->|"API Overflow"| B6
    B2 -->|"Repetition / Truncated"| B3
    B3 -->|"Still Failing"| B4
    B2 --> B7
    B4 --> B7
    B5 --> B7
    B6 --> B7
    B7 --> C1
    C1 --> C2
    C2 --> C3
    C3 --> C4
    C3 --> C5
    C4 --> D1
    D1 --> D2
    D2 --> D3
    C2 --> D4
    D3 --> E1
    D4 --> E1
    E1 --> E2
    E1 --> E3
    C5 --> E4
    D3 --> E4
```

### 1.2 Compute & Hardware Infrastructure

| Environment | Hardware Specifications | Software Stack | Role in Prep404 |
| :--- | :--- | :--- | :--- |
| **Local Workstation (`Laptop-1-Nika`)** | **NVIDIA GeForce RTX 4060 Laptop GPU (8 GB VRAM, Compute Capability 8.9, BF16)**, Intel Core i9-13900H (14C/20T), 16 GB System RAM | Windows 11 + WSL2 Ubuntu, Python 3.12 (`unsloth_venv`), PyTorch `2.14.1+cu130`, CUDA Toolkit `13.0`, Triton `3.8.0`, Unsloth `2026.12.4`, Transformers `5.17.0`, PEFT `0.22.0`, Ollama | Local 4-Tier Ultra PDF Parser, QLoRA Socratic Fine-Tuning (`Prep404-Qwen3.5-4B-Socratic`), Hybrid RAG Embedding, Local GGUF Inference |
| **Remote Lab GPU Cluster (`*.benchly.live`)** | **18+ Remote LabPC Nodes** (`labpc`, `labpc2`, `labpc4`–`labpc11`, `labpc21`–`labpc24`, `labpc26`–`labpc28`, `labpc30`, `lab22`) equipped with **NVIDIA RTX A4000 (16 GB VRAM)** | Windows + Ollama + Cloudflare Named Tunnels (`cloudflared.exe`) | Distributed parallel vision OCR parsing (3 concurrent GPU slots per node) & multi-node Ollama AI inference fleet |
| **Cloud API & Coordination Layer** | Google Gemini API (7-key rotating pool, 56 RPM safe limit), Google Apps Script + Google Sheets (`CloudTracker`), Supabase / Neon PostgreSQL, Redis | REST / HTTPS, SQLite WAL (`ultra_local_state.db`), Zstandard (`zstd`) compression | Distributed job locking across machines, overflow OCR parsing, 6-model evaluation benchmarks, production backend |

---
## 2. Complete Model Registry & Hardware Specifications

### 2.1 Vision & OCR Parsing Models (Stage 2)

| Model Identifier | Deployment Target | Role / Tier | Cached Pages (`page_cache`) | Key Characteristics |
| :--- | :--- | :--- | ---: | :--- |
| **`hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest`** | Local RTX 4060 & Remote RTX A4000 (Ollama) | **Primary Tier-2 & Tier-3 Vision OCR** | **75,757** | Ultra-fast specialized document VLM (~10–22s/page on RTX 4060); strong Bangla + English + LaTeX math OCR; handles Top/Bottom slicing on dense pages. |
| **`qwen2.5vl:3b`** | Local RTX 4060 (Ollama) | **Tier-4 Escalation VLM** | **7,850** | Triggered automatically when PaddleOCR-VL hits repetition loops, truncation, or quality-control failure on dense two-column or complex mathematical layouts. |
| **`qwen2.5vl:7b` / `qwen2.5vl:7B`** | Remote RTX A4000 16GB Cluster (Ollama) | **High-Accuracy Remote Cluster VLM** | **7,058** (`6,497` + `561`) | Runs on 16 GB VRAM A4000 lab nodes for complex multi-column physics/math/chemistry pages and diagrams. |
| **`gemini-3.1-flash-lite`** (and `gemini-2.5-flash` / `gemini-2.0-flash`) | Google Gemini API (7-Key Rotating Pool) | **Cloud Overflow Vision OCR** | Cloud JSONs | Sliding-window rate-limited at 8 RPM/key (56 RPM aggregate) with automatic 429 cooldown & recovery. |
| **PyMuPDF (`fitz`) + `bijoy_decoder.py`** | Local CPU (Multi-core) | **Tier-1 Zero-GPU Fast-Path** | Native/Bijoy | Instant extraction for embedded Unicode Bangla PDFs + custom ANSI SutonnyMJ/Bijoy-to-Unicode converter. |
| **Surya OCR & PaddleOCR (CPU/GPU Benchmark)** | Local `.venv_surya` | **Benchmarked Alternative OCR** | Benchmark only | Evaluated in `benchmark_surya.py` & `benchmark_local_ocr.py` (`surya_llama.log`, `paddle_bn_llama.log`); superseded by PaddleOCR-VL-1.6-GGUF for superior Bangla + LaTeX fidelity. |

### 2.2 Fine-Tuned Tutor Models (Stage 4)

| Model / Experiment | Base Checkpoint | Parameter Count | QLoRA Config | Training Hardware & Dataset | Status & Verified Metrics |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **`Prep404-Qwen3.5-4B-Socratic`** *(Primary Production Model)* | `unsloth/Qwen3.5-4B` (`Qwen3_5ForConditionalGeneration`) | **4,560,499,200** total (**21,233,664** trainable LoRA = **0.47%**) | `r=16`, `lora_alpha=32`, `lora_dropout=0.0`, `bias="none"`, 4-bit NF4 + BF16, packing enabled (`51,019` raw -> `18,122` packed sequences), effective batch size = `16` (`2 x 8` grad accum) | RTX 4060 8GB (BF16), `sft_train_balanced.jsonl` (51,019 pairs: 41,454 Direct STEM + 9,565 Socratic L1/L2 Hints), `sft_val_balanced.jsonl` (2,484 unseen-book pairs) | **Epoch 1 Completed & Saved (`checkpoint-1133`)** — Train loss dropped **80.74%** (`2.6700 -> 0.5142`, perplexity `14.44 -> 1.672`); **Epoch 1.0 Val Loss = `0.4958` (Perplexity `1.642`)**. Epoch 2 actively training! |
| **`Gemma-4-E4B` Experiment** | `unsloth/gemma-4-E4B-it` | ~4B Effective | Unsloth 4-bit QLoRA | RTX 4060 8GB | Documented in `gemma4_e4b_train.log` (HF download/network timeout & VRAM constraints led to selecting `Qwen3.5-4B` as primary; `Gemma-4-E2B` planned as secondary model). |
| **`Prep404-Qwen2.5-7B / Llama-3.1-8B`** *(Cluster Trainer)* | `unsloth/Qwen2.5-7B-Instruct-bnb-4bit` | 7.6B | `r=16`, `lora_alpha=32`, 3 epochs | RTX A4000 16GB / Cloud A100 (`02_train_qlora_unsloth.py`) | Ready for 16GB+ GPU cluster runs. |

### 2.3 Hybrid RAG Embedding & Retrieval Stack

| Component | Model / Engine | Dimensions / Mechanics | Corpus Size |
| :--- | :--- | :--- | :--- |
| **Dense Semantic Retriever (Fast)** | `intfloat/multilingual-e5-small` | 384-dim multilingual (Bangla + English) dense vectors | 277,502 subject-tagged chunks |
| **Dense Semantic Retriever (SOTA)** | `BAAI/bge-m3` | 1024-dim dense + sparse multilingual embeddings | 277,502 subject-tagged chunks |
| **Lexical Retriever** | SQLite FTS5 / BM25 | Exact Bangla/English keyword & formula term matching | 277,502 chunks |
| **Fusion & Filtering** | Reciprocal Rank Fusion (RRF) + Subject Metadata Filter | Combines BM25 + Dense scores within target subject (`Physics`, `Chemistry`, `Higher_Math`, `Biology`, `English`, `ICT`, `Bangla`, `GK`, `Mixed_STEM`) | `< 50 ms` retrieval target |

### 2.4 6-Model Head-to-Head Benchmark Suite (`05_eval_6models_benchmark.py`)

Evaluates **200 strictly unseen-book questions** (`eval_200_benchmark.jsonl`: 40 Physics, 40 Chemistry, 40 Higher Math, 40 Biology, 40 English) across:
1. **Gemini** (`gemini-2.5-flash` / `gemini-3.8-flash`)
2. **OpenAI ChatGPT** (`gpt-4o-mini` / `gpt-4o`)
3. **Anthropic Claude** (`claude-3.5-haiku` / `claude-sonnet`)
4. **xAI Grok** (`grok-3-mini`)
5. **Alibaba Qwen** (`Qwen4` / `Qwen3.5-4B` Base local Ollama)
6. **Google Gemma** (`gemma4:e4b` / `gemma-4-E2B` local Ollama)
7. **Prep404-Qwen3.5-4B-Socratic** (QLoRA Only vs. QLoRA + 277k Hybrid RAG + Answer-Leak Guard)

---
## 3. Complete Dataset Inventory, SQLite State DB & Quantitative Metrics

### 3.1 Live SQLite State Database (`ultra_local_state.db`)

- **Database Path:** `D:\Prep404\Prep404_Datasets\Books\aapathshala_parsed\ultra_local_state.db`
- **Total Tracked Books:** `26,655`
- **Total Unique Cached Vision OCR Pages (`page_cache`):** `90,665`

#### Table Schemas

```sql
-- Table: books
CREATE TABLE books (
                    drive_file_id TEXT PRIMARY KEY,
                    filename TEXT NOT NULL,
                    collection TEXT NOT NULL,
                    book_slug TEXT NOT NULL,
                    size_bytes INTEGER DEFAULT 0,
                    dedup_key TEXT,
                    sha256 TEXT,
                    priority INTEGER DEFAULT 50,
                    local_source_path TEXT,
                    status TEXT DEFAULT 'pending',
                    total_pages INTEGER DEFAULT 0,
                    cpu_pages INTEGER DEFAULT 0,
                    bijoy_pages INTEGER DEFAULT 0,
                    vision_pages INTEGER DEFAULT 0,
                    blank_pages INTEGER DEFAULT 0,
                    output_path TEXT,
                    elapsed_sec REAL DEFAULT 0,
                    error TEXT,
                    updated_at TEXT
                );

-- Table: page_cache
CREATE TABLE page_cache (
                    page_hash TEXT PRIMARY KEY,
                    raw_text_zstd BLOB NOT NULL,
                    mode TEXT NOT NULL,
                    model TEXT NOT NULL,
                    char_count INTEGER NOT NULL,
                    created_at TEXT NOT NULL
                );

```

#### Books Breakdown by Processing Status

| Status | Book Count | Total Pages | CPU Unicode Pages | Bijoy Decoded Pages | Vision GPU Pages | Blank Pages | Total PDF Size (GB) |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `pending` | 16,703 | 1,678 | 0 | 0 | 0 | 0 | 117.81 GB |
| `duplicate` | 6,077 | 0 | 0 | 0 | 0 | 0 | 46.33 GB |
| `completed` | 2,894 | 171,320 | 5,946 | 5,210 | 85,612 | 96 | 26.99 GB |
| `deferred` | 981 | 0 | 0 | 0 | 0 | 0 | 1.31 GB |

#### Vision OCR Page Cache Breakdown by Model & Mode (`page_cache`)

| Model | Mode | Cached Pages | Total Characters | Avg Chars/Page | Zstd Compressed Size (MB) |
| :--- | :--- | ---: | ---: | ---: | ---: |
| `hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest` | `vision_tier3` | 68,056 | 120,454,665 | 1769.9 | 78.72 MB |
| `qwen2.5vl:3b` | `vision_tier4_sliced` | 7,850 | 17,204,775 | 2191.7 | 7.29 MB |
| `hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest` | `vision_tier3_sliced` | 6,783 | 16,453,152 | 2425.6 | 9.56 MB |
| `qwen2.5vl:7b` | `vision_tier4_sliced` | 6,497 | 21,979,851 | 3383.1 | 9.75 MB |
| `hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest` | `vision_tier3_banner_crop` | 918 | 2,026,953 | 2208.0 | 1.23 MB |
| `qwen2.5vl:7B` | `vision_tier4_sliced` | 561 | 1,978,624 | 3527.0 | 0.96 MB |

#### Books Breakdown by Collection

| Collection | Total Books | Completed Books | Total Pages Parsed |
| :--- | ---: | ---: | ---: |
| `আর্কাইভ_সেকশন_-_আগের_সবকিছু` | 11,419 | 126 | 3,947 |
| `কোর্স_ম্যাটারিয়ালস_-_অধ্যায়ভিত্তিক_` | 4,044 | 48 | 3,186 |
| `এডভান্সড_ম্যাটারিয়ালস_-_India_NCERT` | 2,411 | 4 | 48 |
| `ক্লাস_নোট_-_লেকচার_শীট` | 1,559 | 1 | 15 |
| `সাহিত্যসমগ্র_-_Everyting` | 1,469 | 133 | 30,793 |
| `এডমিশন_সার্কুলারস_বিজ্ঞপ্তি_ও_নোটিশ` | 1,128 | 133 | 2,092 |
| `admission_question_bank` | 974 | 964 | 22,850 |
| `দাগানো_মূল_বই_-_Dagano_Boi` | 896 | 431 | 21,656 |
| `একাডেমিক_পড়াশোনা_-_বোর্ড_পরীক্ষার_প` | 600 | 2 | 4 |
| `সকল_লেখকের_মুল_বই_-_নতুন_বই` | 473 | 325 | 47,702 |
| `ডেইলি_এবং_সাপ্তাহিক_পরীক্ষা_প্রশ্ন_` | 396 | 0 | 0 |
| `মেডিকেল_প্রস্তুতির_বই_-_ম্যাটারিয়াল` | 349 | 2 | 2 |
| `main_book_11_12` | 325 | 325 | 28,480 |
| `main_book_solution` | 197 | 197 | 5,582 |
| `ভার্সিটি_প্রস্তুতির_বই_-_ম্যাটারিয়া` | 153 | 0 | 0 |
| `সাম্প্রতিক_প্রশ্ন_সমাধান` | 118 | 95 | 1,103 |
| `OMR_Sheet_-_মূল_পরীক্ষার_উত্তরপত্র` | 68 | 68 | 3,507 |
| `কুইক_রিভিশন_-_লাস্ট_নাইট_ফাইট` | 28 | 7 | 182 |
| `মেডিকেল_মডেল_টেস্ট_-_প্র্যাক্টিস` | 24 | 18 | 580 |
| `Architecture_-_চলো_হই_আর্কিটেক্ট` | 9 | 2 | 31 |
| `বাংলা_ইংরেজি_জিকে_বই_-_ম্যাটারিয়ালস` | 8 | 6 | 1,027 |
| `ফর্মুলা_ও_শর্টকাট_ট্রিক্স` | 5 | 5 | 161 |
| `local_test` | 2 | 2 | 50 |

#### Top 25 Largest Completed Books in `ultra_local_state.db`

| Filename | Collection | Total Pages | CPU | Bijoy | Vision | Blank | Elapsed (s) | Updated At |
| :--- | :--- | ---: | ---: | ---: | ---: | ---: | ---: | :--- |
| `Phy 2nd(Tapan Sir-20).pdf` | `main_book_11_12` | 882 | 0 | 0 | 881 | 0 | 2677.1 | `2026-12-01T14:36:55.094936` |
| `Discoverers, The - Daniel J. Boorstin.pdf` | `সাহিত্যসমগ্র_-_Everyting` | 880 | 0 | 0 | 0 | 0 | 0.0 | `2026-11-30T13:05:13.604143` |
| `Phy 2nd(Ishaq Sir-20).pdf` | `main_book_11_12` | 864 | 0 | 0 | 863 | 0 | 3013.2 | `2026-12-01T15:28:02.062104` |
| `Phy 1st(Tapan Sir-20).pdf` | `main_book_11_12` | 862 | 0 | 0 | 862 | 0 | 3036.2 | `2026-12-01T15:27:06.112907` |
| `Chem 2nd(Hazari Sir-20).pdf` | `main_book_11_12` | 800 | 0 | 0 | 92 | 1 | 1200.5 | `2026-12-01T14:02:32.864508` |
| `Phy 1st(Ishaq Sir-20).pdf` | `main_book_11_12` | 799 | 0 | 0 | 796 | 1 | 2777.6 | `2026-12-01T16:13:42.225237` |
| `Chem-01(Hazari Old).pdf` | `main_book_11_12` | 717 | 0 | 0 | 717 | 0 | 7661.2 | `2026-12-02T04:45:20.230483` |
| `Chem 2nd(Guho Sir-20).pdf` | `main_book_11_12` | 714 | 0 | 0 | 711 | 0 | 9552.4 | `2026-12-01T13:17:46.750632` |
| `Chem-02(Hazari old).pdf` | `main_book_11_12` | 712 | 0 | 0 | 712 | 0 | 9959.3 | `2026-12-02T02:37:14.294400` |
| `Emperor of All Maladies, The - Siddhartha Mukherjee.pdf` | `সাহিত্যসমগ্র_-_Everyting` | 686 | 0 | 0 | 0 | 0 | 0.0 | `2026-12-01T13:35:15.088029` |
| `UDVASH EAP QB(Full).pdf` | `admission_question_bank` | 675 | 0 | 0 | 0 | 0 | 0.0 | `2026-11-27T16:24:48.656671` |
| `UDVASH Engineering Qustion Bank(SpeicalGift).pdf` | `আর্কাইভ_সেকশন_-_আগের_সবকিছু` | 675 | 0 | 0 | 0 | 0 | 0.0 | `2026-12-01T02:04:10.740282` |
| `Chem 1st(Guho Sir-20).pdf` | `main_book_11_12` | 664 | 0 | 0 | 660 | 0 | 7513.5 | `2026-12-01T12:41:20.391395` |
| `Genius_ The Life and Science of Richard Feynman - James Gleick.pdf` | `সাহিত্যসমগ্র_-_Everyting` | 622 | 617 | 0 | 2 | 1 | 8.6 | `2026-12-01T08:36:20.552317` |
| `Chem 1st(Hazari Sir-20).pdf` | `main_book_11_12` | 620 | 0 | 0 | 618 | 0 | 1872.9 | `2026-12-01T16:00:17.735316` |
| `Chemistry Second Paper(Dagano Boi)||Hazari Sir.pdf` | `দাগানো_মূল_বই_-_Dagano_Boi` | 606 | 0 | 0 | 606 | 0 | 7712.1 | `2026-12-09T12:47:53.139757` |
| `Enjoy_Your_Life_Bangla.pdf` | `সাহিত্যসমগ্র_-_Everyting` | 594 | 0 | 0 | 594 | 0 | 818.6 | `2026-12-01T13:51:54.211361` |
| `ICT(Mahbub Sir-20).pdf` | `main_book_11_12` | 592 | 0 | 0 | 0 | 0 | 0.0 | `2026-11-27T16:24:48.656671` |
| `Coming of Age in the Milky Way - Timothy Ferris.pdf` | `সাহিত্যসমগ্র_-_Everyting` | 578 | 0 | 0 | 0 | 0 | 0.0 | `2026-11-30T13:05:13.604143` |
| `Bio 2nd(Majeda Maa'm-20).pdf` | `main_book_11_12` | 574 | 0 | 0 | 564 | 0 | 1993.8 | `2026-12-01T14:36:09.145383` |
| `লা তাহযান-হতাশ হবেন না by ড. আয়িদ আল ক্বরনী.pdf` | `সাহিত্যসমগ্র_-_Everyting` | 573 | 0 | 0 | 0 | 0 | 0.0 | `2026-12-07T15:13:51.485000` |
| `Engineers of Dreams - Henry Petroski.pdf` | `সাহিত্যসমগ্র_-_Everyting` | 558 | 0 | 0 | 0 | 0 | 0.0 | `2026-11-30T13:05:13.604143` |
| `Publishable_Eligible_List.pdf` | `এডমিশন_সার্কুলারস_বিজ্ঞপ্তি_ও_নোটিশ` | 557 | 0 | 0 | 0 | 0 | 0.0 | `2026-12-09T22:55:52.272186` |
| `Folly of Fools_ The Logic of Deceit and Self-Deception in Human Life, The - Robert Trivers.pdf` | `সাহিত্যসমগ্র_-_Everyting` | 520 | 0 | 0 | 0 | 0 | 0.0 | `2026-11-30T13:05:13.604143` |
| `SABHH-2019-banglabook.org.pdf` | `সাহিত্যসমগ্র_-_Everyting` | 506 | 0 | 0 | 165 | 0 | 272.6 | `2026-12-02T17:30:42.834647` |

### 3.2 Corpus Build Statistics (`build_stats.json`)

**Source:** `D:\Prep404\Prep404_Datasets\Books\ai_training_data\build_stats.json`

```json
{
  "books_scanned": 1826,
  "pages_total": 105916,
  "pages_kept": 83661,
  "pages_dedup_skipped": 9100,
  "pages_rejected": {
    "control_chars": 5144,
    "too_short": 7984,
    "bijoy_garbled": 26,
    "bijoy_artifacts": 1
  },
  "rag_chunks": 275274,
  "sft_pairs": {
    "train": 30142,
    "val": 1239,
    "test": 1002
  }
}
```

### 3.3 Categorized Question Catalog v2 Summary (`catalog_v2_summary.json`)

**Source:** `D:\Prep404\Prep404_Datasets\Books\ai_training_data\categorized\catalog_v2_summary.json`

```json
{
  "v1_base_questions": 54480,
  "v2_total_unique_questions": 112163,
  "net_new_questions_unlocked": 57683,
  "questions_with_solution": 66835,
  "questions_with_exact_mcq_answer": 14663,
  "ext_json_stats": {
    "dedup_skipped": 17302,
    "added": 2
  },
  "aapathshala_v2_stats": {
    "dedup_skipped": 37816,
    "added_qa_with_solution": 11642,
    "added_en_mcq_bank": 40901,
    "added_bn_mcq_bank": 4223,
    "added_medical_circle_mcq": 915
  },
  "by_source": {
    "aapathshala_v2_en_mcq_bank": 40901,
    "aapathshala_parsed": 34355,
    "extracted_parsed_data": 20125,
    "aapathshala_v2_qa_with_solution": 11642,
    "aapathshala_v2_bn_mcq_bank": 4223,
    "aapathshala_v2_medical_circle_mcq": 915,
    "tools_extracted_data": 2
  },
  "by_exam_track": {
    "Public_University": 85644,
    "Engineering": 11773,
    "Medical": 7307,
    "HSC_Academic": 5285,
    "Private_University": 1786,
    "International": 368
  },
  "by_university": {
    "General": 25676,
    "JU": 15885,
    "DU": 13879,
    "RU": 13255,
    "GST": 11715,
    "CU": 8425,
    "HSC_Board": 5285,
    "CKRUET": 4166,
    "Engineering_General": 3346,
    "Agri": 2907,
    "BUET": 2491,
    "IBA_DU": 1388,
    "Medical": 1209,
    "BUTEX": 947,
    "IUT": 807,
    "TOEFL": 196,
    "SAT": 172,
    "NSU": 117,
    "EWU": 99,
    "AUST": 57,
    "BRACU": 51,
    "IUB": 32,
    "AIUB": 31,
    "MIST": 16,
    "UIU": 11
  },
  "by_subject": {
    "Mixed_STEM": 63480,
    "Chemistry": 11139,
    "Physics": 10985,
    "Higher_Math": 10046,
    "English": 9710,
    "Biology": 6644,
    "GK": 134,
    "Bangla": 25
  }
}
```

### 3.4 Training-Ready Dataset Manifest (`dataset_manifest.json`)

**Source:** `D:\Prep404\Prep404_Datasets\Books\ai_training_data\organized\training_ready\dataset_manifest.json`

```json
{
  "schema_version": "prep404.organized.v1",
  "split_policy": "88% train / 6% val / 6% test deterministic by book_id (0% book leakage)",
  "max_train_questions_per_book": 350,
  "capped_dropped_from_oversized_books": 5990,
  "quality_skipped": {
    "unbalanced_latex": 122,
    "short_or_no_solution": 465
  },
  "training_ready_counts": {
    "sft_train_balanced_total": 51019,
    "sft_train_direct": 41454,
    "sft_train_socratic": 9565,
    "sft_val_balanced_total": 2484,
    "sft_test_full_unseen_books": 2758,
    "eval_200_benchmark": 200
  },
  "eval_200_breakdown": {
    "by_subject": {
      "Physics": 40,
      "Chemistry": 40,
      "Higher_Math": 40,
      "Biology": 40,
      "English": 40
    },
    "by_exam_track": {
      "Public_University": 178,
      "Engineering": 22
    },
    "by_university": {
      "General": 102,
      "DU": 48,
      "CU": 11,
      "CKRUET": 7,
      "JU": 7,
      "RU": 7,
      "Engineering_General": 6,
      "IUT": 4,
      "BUTEX": 4,
      "GST": 3,
      "BUET": 1
    }
  },
  "sft_train_breakdown": {
    "by_subject": {
      "Mixed_STEM": 29604,
      "English": 7893,
      "Higher_Math": 5245,
      "Chemistry": 3821,
      "Physics": 3530,
      "Biology": 916,
      "Bangla": 10
    },
    "by_exam_track": {
      "Public_University": 39083,
      "Engineering": 10419,
      "HSC_Academic": 723,
      "International": 471,
      "Private_University": 254,
      "Medical": 69
    },
    "by_university": {
      "General": 9543,
      "JU": 8126,
      "RU": 7866,
      "CU": 5742,
      "DU": 4433,
      "CKRUET": 3718,
      "Engineering_General": 3467,
      "GST": 2434,
      "BUET": 1979,
      "Agri": 939,
      "HSC_Board": 723,
      "BUTEX": 663,
      "IUT": 584,
      "IBA_DU": 253,
      "TOEFL": 251
    }
  },
  "rag_chunks_separated": {
    "total": 277502,
    "by_subject": {
      "Mixed_STEM": 121608,
      "Physics": 44392,
      "Chemistry": 40072,
      "Biology": 28989,
      "Higher_Math": 27150,
      "ICT": 4930,
      "Bangla": 4791,
      "English": 4690,
      "GK": 880
    },
    "by_exam_track": {
      "HSC_Academic": 189126,
      "Public_University": 74288,
      "Engineering": 8996,
      "Private_University": 3290,
      "Medical": 1802
    }
  }
}
```

### 3.5 Qwen3.5-4B Epoch Achievements (`epoch_achievements.json`)

**Source:** `D:\Prep404\Prep404_Datasets\Books\ai_models\reports\epoch_achievements.json`

```json
{
  "meta": {
    "model_name": "unsloth/Qwen3.5-4B",
    "trainable_params": 21233664,
    "total_params": 4560499200,
    "trainable_pct": 0.47,
    "train_examples_raw": 51019,
    "train_examples_packed": 18122,
    "val_examples": 2484,
    "total_planned_steps": 5665,
    "epochs_planned": 5,
    "status": "in_progress"
  },
  "best_eval": {
    "step": 1125,
    "epoch": 1.0,
    "eval_loss": 0.4958,
    "eval_perplexity": 1.642,
    "eval_runtime_sec": 417.0
  },
  "total_logged_points": 59,
  "total_eval_epochs": 1,
  "achievements": [
    {
      "milestone": "Initial Baseline (Step 25)",
      "epoch": 0.0221,
      "train_loss": 2.67,
      "perplexity": 14.44
    },
    {
      "milestone": "Latest Logged Step (1475/5665)",
      "epoch": 1.302,
      "train_loss": 0.5142,
      "perplexity": 1.672,
      "loss_reduction_pct": 80.74
    },
    {
      "milestone": "Lowest Train Loss (Step 1475)",
      "epoch": 1.302,
      "train_loss": 0.5142,
      "perplexity": 1.672
    },
    {
      "milestone": "Epoch 1.0 Validation Completed",
      "epoch": 1.0,
      "eval_loss": 0.4958,
      "eval_perplexity": 1.642,
      "is_best_checkpoint": true
    }
  ],
  "eval_epochs": [
    {
      "step": 1125,
      "epoch": 1.0,
      "eval_loss": 0.4958,
      "eval_perplexity": 1.642,
      "eval_runtime_sec": 417.0
    }
  ]
}
```

### 3.6 Qwen3.5-4B LoRA Adapter Config (`checkpoint-1133/adapter_config.json`)

**Source:** `D:\Prep404\Prep404_Datasets\Books\ai_models\prep404_qwen35_4b_socratic_lora\checkpoint-1133\adapter_config.json`

```json
{
  "alora_invocation_tokens": null,
  "alpha_pattern": {},
  "arrow_config": null,
  "astra_config": null,
  "auto_mapping": {
    "base_model_class": "Qwen3_5ForConditionalGeneration",
    "parent_library": "transformers.models.qwen3_5.modeling_qwen3_5",
    "unsloth_fixed": true
  },
  "base_model_name_or_path": "unsloth/Qwen3.5-4B",
  "bias": "none",
  "corda_config": null,
  "ensure_weight_tying": false,
  "eva_config": null,
  "exclude_modules": null,
  "fan_in_fan_out": false,
  "inference_mode": true,
  "init_lora_weights": true,
  "kasa_config": null,
  "layer_replication": null,
  "layers_pattern": null,
  "layers_to_transform": null,
  "loftq_config": {},
  "lora_alpha": 32,
  "lora_bias": false,
  "lora_dropout": 0.0,
  "lora_ga_config": null,
  "megatron_config": null,
  "megatron_core": "megatron.core",
  "modules_to_save": null,
  "monteclora_config": null,
  "peft_type": "LORA",
  "peft_version": "0.22.0",
  "qalora_group_size": 16,
  "r": 16,
  "rank_pattern": {},
  "revision": null,
  "target_modules": "(?:.*?(?:language|text).*?(?:self_attn|attention|attn|mixer|mlp|feed_forward|ffn|dense|mixer).*?\\.(?:q_proj|k_proj|v_proj|o_proj|gate_proj|up_proj|down_proj))|(?:\\bmodel\\.layers\\.[\\d]{1,}(?!.*\\.experts\\.\\d)\\..*?(?:self_attn|attention|attn|mixer|mlp|feed_forward|ffn|dense|mixer).*?\\.(?:(?:q_proj|k_proj|v_proj|o_proj|gate_proj|up_proj|down_proj)))",
  "target_parameters": null,
  "task_type": "CAUSAL_LM",
  "trainable_token_indices": null,
  "use_bdlora": null,
  "use_dora": false,
  "use_qalora": false,
  "use_rslora": false,
  "velora_config": null
}
```

### 3.7 Qwen3.5-4B Complete Training Loss History (`training_loss_history.csv`)

**Source:** `D:\Prep404\Prep404_Datasets\Books\ai_models\reports\training_loss_history.csv`

```csv
step,epoch,train_loss,perplexity,learning_rate,grad_norm
25,0.0221,2.67,14.44,1.268e-05,1.381
50,0.0442,1.883,6.573,2.588e-05,1.076
75,0.0662,1.06,2.886,3.908e-05,0.5454
100,0.0883,0.9103,2.485,5.229e-05,0.5132
125,0.1104,0.8495,2.338,6.549e-05,0.4907
150,0.1324,0.7851,2.193,7.87e-05,0.5555
175,0.1545,0.7838,2.19,9.19e-05,0.6155
200,0.1766,0.738,2.092,0.0001051,0.5532
225,0.1987,0.7517,2.121,0.0001183,0.5496
250,0.2207,0.7428,2.102,0.0001315,0.4643
275,0.2428,0.731,2.077,0.0001447,0.5192
300,0.2649,0.7097,2.033,0.00015,0.4587
325,0.2869,0.6848,1.983,0.00015,0.4744
350,0.309,0.6787,1.971,0.0001499,0.4473
375,0.3311,0.6897,1.993,0.0001499,0.4416
400,0.3532,0.6792,1.972,0.0001498,0.4351
425,0.3752,0.6797,1.973,0.0001497,0.4375
450,0.3973,0.679,1.972,0.0001497,0.4111
475,0.4194,0.6581,1.931,0.0001495,0.4342
500,0.4415,0.6612,1.937,0.0001494,0.4496
525,0.4635,0.6613,1.937,0.0001493,0.4164
550,0.4856,0.6705,1.955,0.0001491,0.4121
575,0.5077,0.6405,1.897,0.0001489,0.3933
600,0.5297,0.6547,1.925,0.0001487,0.3801
625,0.5518,0.655,1.925,0.0001485,0.4067
650,0.5739,0.6484,1.912,0.0001483,0.3464
675,0.596,0.6548,1.925,0.0001481,0.3228
700,0.618,0.6339,1.885,0.0001478,0.3545
725,0.6401,0.6404,1.897,0.0001475,0.3553
750,0.6622,0.6363,1.889,0.0001473,0.3501
775,0.6843,0.6139,1.848,0.000147,0.3748
800,0.7063,0.6322,1.882,0.0001466,0.3403
825,0.7284,0.594,1.811,0.0001463,0.363
850,0.7505,0.6147,1.849,0.000146,0.3828
875,0.7725,0.6151,1.85,0.0001456,0.358
900,0.7946,0.6103,1.841,0.0001452,0.3673
925,0.8167,0.6332,1.884,0.0001448,0.3472
950,0.8388,0.5827,1.791,0.0001444,0.3294
975,0.8608,0.6012,1.824,0.000144,0.3843
1000,0.8829,0.602,1.826,0.0001436,0.3964
1025,0.905,0.5892,1.803,0.0001431,0.4096
1050,0.927,0.6199,1.859,0.0001426,0.3617
1075,0.9491,0.5924,1.808,0.0001422,0.362
1100,0.9712,0.6084,1.837,0.0001417,0.3775
1125,0.9933,0.5934,1.81,0.0001412,0.348
1150,1.015,0.5513,1.736,7.949e-05,0.3351
1175,1.037,0.5553,1.742,7.675e-05,0.3821
1200,1.059,0.5389,1.714,7.401e-05,0.3136
1225,1.081,0.558,1.747,7.128e-05,0.3283
1250,1.103,0.5455,1.725,6.855e-05,0.3561
1275,1.125,0.5504,1.734,6.583e-05,0.39
1300,1.147,0.546,1.726,6.312e-05,0.3565
1325,1.17,0.525,1.69,6.042e-05,0.3718
1350,1.192,0.5473,1.729,5.775e-05,0.3912
1375,1.214,0.5598,1.75,5.51e-05,0.4188
1400,1.236,0.533,1.704,5.247e-05,0.362
1425,1.258,0.5205,1.683,4.988e-05,0.3399
1450,1.28,0.5383,1.713,4.731e-05,0.3437
1475,1.302,0.5142,1.672,4.479e-05,0.3844
```

### 3.8 Qwen3.5-4B Trainer State (`checkpoint-1133/trainer_state.json`)

**Source:** `D:\Prep404\Prep404_Datasets\Books\ai_models\prep404_qwen35_4b_socratic_lora\checkpoint-1133\trainer_state.json`

```json
{
  "best_global_step": 1133,
  "best_metric": 0.4957755208015442,
  "best_model_checkpoint": "/mnt/d/Prep404/Prep404_Datasets/Books/ai_models/prep404_qwen35_4b_socratic_lora/checkpoint-1133",
  "epoch": 1.0,
  "eval_steps": 500,
  "global_step": 1133,
  "is_hyper_param_search": false,
  "is_local_process_zero": true,
  "is_world_process_zero": true,
  "log_history": [
    {
      "epoch": 0.02207261891623441,
      "grad_norm": 1.3810845613479614,
      "learning_rate": 1.2676056338028168e-05,
      "loss": 2.6703228759765625,
      "step": 25
    },
    {
      "epoch": 0.04414523783246882,
      "grad_norm": 1.0756118297576904,
      "learning_rate": 2.588028169014084e-05,
      "loss": 1.8834750366210937,
      "step": 50
    },
    {
      "epoch": 0.06621785674870323,
      "grad_norm": 0.5453922152519226,
      "learning_rate": 3.9084507042253514e-05,
      "loss": 1.0595159149169922,
      "step": 75
    },
    {
      "epoch": 0.08829047566493764,
      "grad_norm": 0.5131914615631104,
      "learning_rate": 5.228873239436619e-05,
      "loss": 0.9103469848632812,
      "step": 100
    },
    {
      "epoch": 0.11036309458117205,
      "grad_norm": 0.49069225788116455,
      "learning_rate": 6.549295774647886e-05,
      "loss": 0.8494879150390625,
      "step": 125
    },
    {
      "epoch": 0.13243571349740646,
      "grad_norm": 0.5554656982421875,
      "learning_rate": 7.869718309859154e-05,
      "loss": 0.785136947631836,
      "step": 150
    },
    {
      "epoch": 0.15450833241364087,
      "grad_norm": 0.6154709458351135,
      "learning_rate": 9.190140845070421e-05,
      "loss": 0.783785629272461,
      "step": 175
    },
    {
      "epoch": 0.17658095132987528,
      "grad_norm": 0.5532270073890686,
      "learning_rate": 0.00010510563380281689,
      "loss": 0.7379806518554688,
      "step": 200
    },
    {
      "epoch": 0.1986535702461097,
      "grad_norm": 0.5495743751525879,
      "learning_rate": 0.00011830985915492955,
      "loss": 0.7517240142822266,
      "step": 225
    },
    {
      "epoch": 0.2207261891623441,
      "grad_norm": 0.46425002813339233,
      "learning_rate": 0.00013151408450704226,
      "loss": 0.7428302764892578,
      "step": 250
    },
    {
      "epoch": 0.2427988080785785,
      "grad_norm": 0.5192054510116577,
      "learning_rate": 0.00014471830985915491,
      "loss": 0.730977783203125,
      "step": 275
    },
    {
      "epoch": 0.2648714269948129,
      "grad_norm": 0.45870786905288696,
      "learning_rate": 0.00014999712402721853,
      "loss": 0.7097478485107422,
      "step": 300
    },
    {
      "epoch": 0.28694404591104733,
      "grad_norm": 0.4744441509246826,
      "learning_rate": 0.00014997954943674914,
      "loss": 0.6847650909423828,
      "step": 325
    },
    {
      "epoch": 0.30901666482728174,
      "grad_norm": 0.4472644627094269,
      "learning_rate": 0.000149946001757889,
      "loss": 0.6787252044677734,
      "step": 350
    },
    {
      "epoch": 0.33108928374351615,
      "grad_norm": 0.4415571987628937,
      "learning_rate": 0.0001498964881373874,
      "loss": 0.6897274780273438,
      "step": 375
    },
    {
      "epoch": 0.35316190265975056,
      "grad_norm": 0.43513643741607666,
      "learning_rate": 0.00014983101912325963,
      "loss": 0.6791644287109375,
      "step": 400
    },
    {
      "epoch": 0.37523452157598497,
      "grad_norm": 0.4374981224536896,
      "learning_rate": 0.00014974960866254,
      "loss": 0.679655532836914,
      "step": 425
    },
    {
      "epoch": 0.3973071404922194,
      "grad_norm": 0.4111248552799225,
      "learning_rate": 0.0001496522740983107,
      "loss": 0.6789735412597656,
      "step": 450
    },
    {
      "epoch": 0.4193797594084538,
      "grad_norm": 0.4341806173324585,
      "learning_rate": 0.00014953903616600708,
      "loss": 0.6581016540527344,
      "step": 475
    },
    {
      "epoch": 0.4414523783246882,
      "grad_norm": 0.44960182905197144,
      "learning_rate": 0.00014940991898900025,
      "loss": 0.6612353515625,
      "step": 500
    },
    {
      "epoch": 0.4635249972409226,
      "grad_norm": 0.41637715697288513,
      "learning_rate": 0.0001492649500734582,
      "loss": 0.6612834930419922,
      "step": 525
    },
    {
      "epoch": 0.485597616157157,
      "grad_norm": 0.4120710492134094,
      "learning_rate": 0.00014910416030248597,
      "loss": 0.6704862976074218,
      "step": 550
    },
    {
      "epoch": 0.5076702350733915,
      "grad_norm": 0.3933006525039673,
      "learning_rate": 0.0001489275839295466,
      "loss": 0.6405147552490235,
      "step": 575
    },
    {
      "epoch": 0.5297428539896258,
      "grad_norm": 0.38006290793418884,
      "learning_rate": 0.000148735258571164,
      "loss": 0.654691390991211,
      "step": 600
    },
    {
      "epoch": 0.5518154729058603,
      "grad_norm": 0.4067329168319702,
      "learning_rate": 0.00014852722519890935,
      "loss": 0.6549771881103515,
      "step": 625
    },
    {
      "epoch": 0.5738880918220947,
      "grad_norm": 0.34635066986083984,
      "learning_rate": 0.00014830352813067292,
      "loss": 0.6484392547607422,
      "step": 650
    },
    {
      "epoch": 0.5959607107383291,
      "grad_norm": 0.32280969619750977,
      "learning_rate": 0.00014806421502122283,
      "loss": 0.6547889709472656,
      "step": 675
    },
    {
      "epoch": 0.6180333296545635,
      "grad_norm": 0.3544597923755646,
      "learning_rate": 0.0001478093368520531,
      "loss": 0.6339457702636718,
      "step": 700
    },
    {
      "epoch": 0.640105948570798,
      "grad_norm": 0.3552716076374054,
      "learning_rate": 0.0001475389479205229,
      "loss": 0.6403941345214844,
      "step": 725
    },
    {
      "epoch": 0.6621785674870323,
      "grad_norm": 0.35013023018836975,
      "learning_rate": 0.0001472531058282894,
      "loss": 0.6363004302978515,
      "step": 750
    },
    {
      "epoch": 0.6842511864032668,
      "grad_norm": 0.37479618191719055,
      "learning_rate": 0.00014695187146903684,
      "loss": 0.6138839721679688,
      "step": 775
    },
    {
      "epoch": 0.7063238053195011,
      "grad_norm": 0.3403349816799164,
      "learning_rate": 0.00014663530901550404,
      "loss": 0.6322320175170898,
      "step": 800
    },
    {
      "epoch": 0.7283964242357356,
      "grad_norm": 0.36297574639320374,
      "learning_rate": 0.0001463034859058137,
      "loss": 0.5940453720092773,
      "step": 825
    },
    {
      "epoch": 0.7504690431519699,
      "grad_norm": 0.3827759623527527,
      "learning_rate": 0.00014595647282910569,
      "loss": 0.6147005081176757,
      "step": 850
    },
    {
      "epoch": 0.7725416620682044,
      "grad_norm": 0.3580271005630493,
      "learning_rate": 0.00014559434371047816,
      "loss": 0.615068473815918,
      "step": 875
    },
    {
      "epoch": 0.7946142809844388,
      "grad_norm": 0.36726418137550354,
      "learning_rate": 0.00014521717569523885,
      "loss": 0.6102983856201172,
      "step": 900
    },
    {
      "epoch": 0.8166868999006732,
      "grad_norm": 0.3472259044647217,
      "learning_rate": 0.0001448250491324709,
      "loss": 0.6332268524169922,
      "step": 925
    },
    {
      "epoch": 0.8387595188169076,
      "grad_norm": 0.3293890655040741,
      "learning_rate": 0.00014441804755791558,
      "loss": 0.5827368545532227,
      "step": 950
    },
    {
      "epoch": 0.860832137733142,
      "grad_norm": 0.38427767157554626,
      "learning_rate": 0.00014399625767617672,
      "loss": 0.6012160110473633,
      "step": 975
    },
    {
      "epoch": 0.8829047566493764,
      "grad_norm": 0.3964422345161438,
      "learning_rate": 0.0001435597693422496,
      "loss": 0.6019919967651367,
      "step": 1000
    },
    {
      "epoch": 0.9049773755656109,
      "grad_norm": 0.40955036878585815,
      "learning_rate": 0.00014310867554237903,
      "loss": 0.5892020797729492,
      "step": 1025
    },
    {
      "epoch": 0.9270499944818452,
      "grad_norm": 0.36168384552001953,
      "learning_rate": 0.00014264307237425023,
      "loss": 0.6199163818359374,
      "step": 1050
    },
    {
      "epoch": 0.9491226133980797,
      "grad_norm": 0.3619846701622009,
      "learning_rate": 0.00014216305902651683,
      "loss": 0.5924118423461914,
      "step": 1075
    },
    {
      "epoch": 0.971195232314314,
      "grad_norm": 0.3774948716163635,
      "learning_rate": 0.0001416687377576705,
      "loss": 0.6083548736572265,
      "step": 1100
    },
    {
      "epoch": 0.9932678512305485,
      "grad_norm": 0.347981333732605,
      "learning_rate": 0.00014116021387425656,
      "loss": 0.593447036743164,
      "step": 1125
    },
    {
      "epoch": 1.0,
      "eval_loss": 0.4957755208015442,
      "eval_runtime": 416.9928,
      "eval_samples_per_second": 1.424,
      "eval_steps_per_second": 0.712,
      "step": 1133
    }
  ],
  "logging_steps": 25,
  "max_steps": 5665,
  "num_input_tokens_seen": 0,
  "num_train_epochs": 5,
  "save_steps": 500,
  "stateful_callbacks": {
    "TrainerControl": {
      "args": {
        "should_epoch_stop": false,
        "should_evaluate": false,
        "should_log": false,
        "should_save": true,
        "should_training_stop": false
      },
      "attributes": {}
    }
  },
  "total_flos": 4.239696729753139e+17,
  "train_batch_size": 2,
  "trial_name": null,
  "trial_params": null
}
```

### 3.9 Cluster Status Snapshot (`cluster_status.json`)

**Source:** `D:\Prep404\Prep404_Datasets\Books\aapathshala_parser\cluster_status.json`

```json
{
  "updated_at": "2026-12-10T20:24:10.080867",
  "online_count": 0,
  "active_slots": 0,
  "online_nodes": [],
  "setting_up_nodes": [],
  "offline_nodes": [
    "lab22",
    "labpc",
    "labpc10",
    "labpc11",
    "labpc2",
    "labpc21",
    "labpc22",
    "labpc23",
    "labpc24",
    "labpc26",
    "labpc27",
    "labpc28",
    "labpc30",
    "labpc4",
    "labpc5",
    "labpc6",
    "labpc7",
    "labpc8"
  ]
}
```

### 3.10 20-Minute Throughput Checkpoint Report (`checkpoint_report.json`)

**Source:** `D:\Prep404\Prep404_Datasets\Books\aapathshala_parser\checkpoint_report.json`

```json
{
  "timestamp": 1795937460.5261781,
  "formatted_time": "2026-11-29 13:31:00",
  "total_books": 1224,
  "assembled_pages": 35872,
  "in_flight_pages": 3676,
  "grand_total_pages": 39548,
  "books_in_20m": 4,
  "pages_in_20m": 268,
  "elapsed_minutes": 20.2
}
```

### 3.11 Remote Cluster Endpoints Config (`endpoints.json`)

**Source:** `D:\Prep404\Prep404_Datasets\Books\aapathshala_parser\endpoints.json`

```json
[
  {
    "name": "benchly_labpc10",
    "base_url": "https://labpc10.benchly.live",
    "model": "qwen2.5vl:7b",
    "workers": 3,
    "enabled": true,
    "kind": "ollama",
    "user_agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36",
    "timeout_sec": 180
  },
  {
    "name": "benchly_labpc21",
    "base_url": "https://labpc21.benchly.live",
    "model": "qwen2.5vl:7b",
    "workers": 3,
    "enabled": true,
    "kind": "ollama",
    "user_agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36",
    "timeout_sec": 180
  },
  {
    "name": "benchly_lab23",
    "base_url": "https://lab23.benchly.live",
    "model": "qwen2.5vl:7b",
    "workers": 3,
    "enabled": true,
    "kind": "ollama",
    "user_agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36",
    "timeout_sec": 180
  },
  {
    "name": "benchly_labpc24",
    "base_url": "https://labpc24.benchly.live",
    "model": "qwen2.5vl:7b",
    "workers": 3,
    "enabled": true,
    "kind": "ollama",
    "user_agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36",
    "timeout_sec": 180
  },
  {
    "name": "benchly_labpc25",
    "base_url": "https://labpc25.benchly.live",
    "model": "qwen2.5vl:7b",
    "workers": 3,
    "enabled": true,
    "kind": "ollama",
    "user_agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36",
    "timeout_sec": 180
  },
  {
    "name": "benchly_labpc26",
    "base_url": "https://labpc26.benchly.live",
    "model": "qwen2.5vl:7b",
    "workers": 3,
    "enabled": true,
    "kind": "ollama",
    "user_agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36",
    "timeout_sec": 180
  },
  {
    "name": "benchly_labpc27",
    "base_url": "https://labpc27.benchly.live",
    "model": "qwen2.5vl:7b",
    "workers": 3,
    "enabled": true,
    "kind": "ollama",
    "user_agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36",
    "timeout_sec": 180
  },
  {
    "name": "benchly_labpc22",
    "base_url": "https://labpc22.benchly.live",
    "model": "qwen2.5vl:7b",
    "workers": 3,
    "enabled": false,
    "kind": "ollama",
    "user_agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36",
    "timeout_sec": 180
  },
  {
    "name": "benchly_lab22",
    "base_url": "https://lab22.benchly.live",
    "model": "qwen2.5vl:7b",
    "workers": 3,
    "enabled": false,
    "kind": "ollama",
    "user_agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36",
    "timeout_sec": 180
  },
  {
    "name": "benchly_labpc4",
    "base_url": "https://labpc4.benchly.live",
    "model": "qwen2.5vl:7b",
    "workers": 3,
    "enabled": false,
    "kind": "ollama",
    "user_agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36",
    "timeout_sec": 180
  },
  {
    "name": "benchly_labpc7",
    "base_url": "https://labpc7.benchly.live",
    "model": "qwen2.5vl:7b",
    "workers": 3,
    "enabled": false,
    "kind": "ollama",
    "user_agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36",
    "timeout_sec": 180
  },
  {
    "name": "benchly_labpc",
    "base_url": "https://labpc.benchly.live",
    "model": "qwen2.5vl:7b",
    "workers": 3,
    "enabled": false,
    "kind": "ollama",
    "user_agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36",
    "timeout_sec": 180
  },
  {
    "name": "benchly_labpc1",
    "base_url": "https://labpc1.benchly.live",
    "model": "qwen2.5vl:7b",
    "workers": 3,
    "enabled": false,
    "kind": "ollama",
    "user_agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36",
    "timeout_sec": 180
  },
  {
    "name": "benchly_labpc2",
    "base_url": "https://labpc2.benchly.live",
    "model": "qwen2.5vl:7b",
    "workers": 3,
    "enabled": false,
    "kind": "ollama",
    "user_agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36",
    "timeout_sec": 180
  },
  {
    "name": "benchly_labpc5",
    "base_url": "https://labpc5.benchly.live",
    "model": "qwen2.5vl:7b",
    "workers": 3,
    "enabled": false,
    "kind": "ollama",
    "user_agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36",
    "timeout_sec": 180
  },
  {
    "name": "benchly_labpc6",
    "base_url": "https://labpc6.benchly.live",
    "model": "qwen2.5vl:7b",
    "workers": 3,
    "enabled": false,
    "kind": "ollama",
    "user_agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36",
    "timeout_sec": 180
  },
  {
    "name": "benchly_labpc8",
    "base_url": "https://labpc8.benchly.live",
    "model": "qwen2.5vl:7b",
    "workers": 3,
    "enabled": false,
    "kind": "ollama",
    "user_agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36",
    "timeout_sec": 180
  },
  {
    "name": "benchly_labpc11",
    "base_url": "https://labpc11.benchly.live",
    "model": "qwen2.5vl:7b",
    "workers": 3,
    "enabled": false,
    "kind": "ollama",
    "user_agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36",
    "timeout_sec": 180
  },
  {
    "name": "benchly_labpc28",
    "base_url": "https://labpc28.benchly.live",
    "model": "qwen2.5vl:7b",
    "workers": 3,
    "enabled": false,
    "kind": "ollama",
    "user_agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36",
    "timeout_sec": 180
  },
  {
    "name": "benchly_labpc30",
    "base_url": "https://labpc30.benchly.live",
    "model": "qwen2.5vl:7b",
    "workers": 3,
    "enabled": false,
    "kind": "ollama",
    "user_agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36",
    "timeout_sec": 180
  },
  {
    "name": "benchly_labpc31",
    "base_url": "https://labpc31.benchly.live",
    "model": "qwen2.5vl:7b",
    "workers": 3,
    "enabled": false,
    "kind": "ollama",
    "user_agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36",
    "timeout_sec": 180
  }
]
```

---

## 4. Complete Terminal Logs (Parsing, OCR Benchmarks, Reparsing & QLoRA Training)

### 4.1 CPU Fast-Path Sweep Log (`cpu_fast_sweep.log` — 100% Complete)

**Source:** `D:\Prep404\Prep404_Datasets\Books\aapathshala_parser\cpu_fast_sweep.log` | **Included Lines:** `14`

```text
⚡ [CPU FAST SWEEP] Found 2064 pending books with priority >= 88 | workers=4
⏭️ [SWEEP GPU_NEEDED] Chapter-02.pdf (24p: cpu=0, scan=24) in 5.0s
⏭️ [SWEEP GPU_NEEDED] P-2.7 ভৌত আলোকবিজ্ঞান.pdf (26p: cpu=0, scan=26) in 12.63s
⏭️ [SWEEP GPU_NEEDED] B-2.5 শ্বসন ও শ্বাসক্রিয়া.pdf (23p: cpu=0, scan=23) in 21.41s
⏭️ [SWEEP GPU_NEEDED] B-08.pdf (35p: cpu=0, scan=35) in 23.42s
⏭️ [SWEEP GPU_NEEDED] zoo ch5.pdf (26p: cpu=0, scan=26) in 22.22s
⏭️ [SWEEP GPU_NEEDED] B-1.10 উদ্ভিদ প্রজনন.pdf (22p: cpu=0, scan=22) in 16.8s
⏭️ [SWEEP GPU_NEEDED] P-1.6 মহাকর্ষ ও অভিকর্ষ.pdf (29p: cpu=0, scan=29) in 17.04s
⏭️ [SWEEP GPU_NEEDED] B-2.9 মানব জীবনের ধারাবাহিকতা.pdf (40p: cpu=0, scan=40) in 18.44s
⏭️ [SWEEP GPU_NEEDED] B-2.6 বর্জ্য ও নিষ্কাশন.pdf (21p: cpu=0, scan=21) in 27.55s
⏭️ [SWEEP GPU_NEEDED] P-1.5 কাজ, শক্তি ও ক্ষমতা.pdf (27p: cpu=0, scan=27) in 16.55s
⏭️ [SWEEP GPU_NEEDED] P-1.1 ভৌত জগৎ ও পরিমাপ.pdf (64p: cpu=0, scan=64) in 47.2s
⏭️ [SWEEP GPU_NEEDED] zoo ch6.pdf (23p: cpu=0, scan=23) in 26.04s
⏭️ [SWEEP GPU_NEEDED] botany ch2.pdf (26p: cpu=0, scan=26) in 40.57s
```

### 4.2 PaddleOCR Bangla + LLaMA Benchmark Log (`_tmp/paddle_bn_llama.log` — 100% Complete)

**Source:** `D:\Prep404\Prep404_Datasets\Books\aapathshala_parser\_tmp\paddle_bn_llama.log` | **Included Lines:** `80`

```text
0.00.175.849 I srv  llama_server: initializing ...
0.00.175.872 I cmn  common_param: common_params_print_info: verbosity = 3 (adjust with the `-lv N` CLI arg)
0.00.176.746 W srv  server_setup: security: no API key is set and CORS allows all origins (see https://github.com/ggml-org/llama.cpp/pull/25655)
0.00.190.046 I srv    load_model: loading model 'd:\Books\aapathshala_parser\_models\paddleocr_vl_bangla\gguf\PaddleOCR-VL-1.6-Bangla.gguf'
0.00.522.843 W load: empty token at index 96148
0.01.225.148 I cmn          init: llama threadpool init, n_threads = 14
0.05.954.223 I srv    load_model: loaded multimodal model, 'd:\Books\aapathshala_parser\_models\paddleocr_vl_bangla\gguf\mmproj-spotting.gguf'
0.05.966.016 I srv    load_model: initializing, n_slots = 4, n_ctx_slot = 4096, kv_unified = 'false'
0.05.970.255 I srv  server_run_i: model loaded
0.05.970.363 I srv  server_on_li: listening on http://127.0.0.1:8120
0.06.181.596 I slot       select: id  0 | task -1 | selected slot by LRU, n_tokens = 0, t_last = -1
0.06.181.644 I slot launch_slot_: id  0 | task 0 | processing task, is_child = 0
0.10.066.520 I slot print_timing: id  0 | task 0 | n_gen =    455, tg = 151.06 t/s, tg_3s = 151.39 t/s
0.13.073.201 I slot print_timing: id  0 | task 0 | n_gen =    895, tg = 148.70 t/s, tg_3s = 146.34 t/s
0.14.814.439 I slot print_timing: id  0 | task 0 | prompt eval time =     879.42 ms /  1189 tokens (    0.74 ms per token,  1352.03 tokens per second)
0.14.814.452 I slot print_timing: id  0 | task 0 |        eval time =    7753.35 ms /  1154 tokens (    6.72 ms per token,   148.71 tokens per second)
0.14.814.453 I slot print_timing: id  0 | task 0 |       total time =    8632.77 ms /  2343 tokens
0.14.814.454 I slot print_timing: id  0 | task 0 |    graphs reused =       1148
0.14.814.455 I slot print_timing: id  0 | task 0 |   graph reallocs =          0    /     0        (same size) / (changed size)
0.14.814.490 I slot      release: id  0 | task 0 | stop processing: n_tokens = 2342, truncated = 0
0.14.906.609 I slot       select: id  1 | task -1 | selected slot by LRU, n_tokens = 0, t_last = -1
0.14.906.637 I slot launch_slot_: id  1 | task 1156 | processing task, is_child = 0
0.14.924.511 I slot       select: id  2 | task -1 | selected slot by LRU, n_tokens = 0, t_last = -1
0.14.924.543 I slot launch_slot_: id  2 | task 1157 | processing task, is_child = 0
0.14.947.533 I slot       select: id  3 | task -1 | selected slot by LRU, n_tokens = 0, t_last = -1
0.14.947.558 I slot launch_slot_: id  3 | task 1159 | processing task, is_child = 0
0.16.885.867 I slot       select: id  0 | task -1 | selected slot by LRU, n_tokens = 2342, t_last = 14640992
0.16.886.158 I slot launch_slot_: id  0 | task 1161 | processing task, is_child = 0
0.20.285.585 I slot print_timing: id  1 | task 1156 | n_gen =    100, tg =  29.12 t/s, tg_3s =  29.41 t/s
0.20.285.747 I slot print_timing: id  2 | task 1157 | n_gen =    100, tg =  29.12 t/s, tg_3s =  29.41 t/s
0.22.442.620 I slot print_timing: id  0 | task 1161 | n_gen =    319, tg = 105.65 t/s, tg_3s = 105.99 t/s
0.22.444.073 I slot print_timing: id  3 | task 1159 | n_gen =    319, tg = 105.64 t/s, tg_3s = 105.97 t/s
0.23.290.731 I slot print_timing: id  1 | task 1156 | n_gen =    410, tg =  63.85 t/s, tg_3s = 103.16 t/s
0.23.290.928 I slot print_timing: id  2 | task 1157 | n_gen =    410, tg =  63.86 t/s, tg_3s = 103.16 t/s
0.25.446.299 I slot print_timing: id  0 | task 1161 | n_gen =    629, tg = 104.43 t/s, tg_3s = 103.21 t/s
0.25.446.791 I slot print_timing: id  3 | task 1159 | n_gen =    629, tg = 104.44 t/s, tg_3s = 103.24 t/s
0.26.299.053 I slot print_timing: id  1 | task 1156 | n_gen =    717, tg =  76.06 t/s, tg_3s = 102.05 t/s
0.26.299.541 I slot print_timing: id  2 | task 1157 | n_gen =    717, tg =  76.06 t/s, tg_3s = 102.04 t/s
0.28.450.418 I slot print_timing: id  0 | task 1161 | n_gen =    938, tg = 103.91 t/s, tg_3s = 102.86 t/s
0.28.451.001 I slot print_timing: id  3 | task 1159 | n_gen =    938, tg = 103.91 t/s, tg_3s = 102.86 t/s
0.29.303.918 I slot print_timing: id  1 | task 1156 | n_gen =   1031, tg =  82.94 t/s, tg_3s = 104.50 t/s
0.29.304.086 I slot print_timing: id  2 | task 1157 | n_gen =   1031, tg =  82.94 t/s, tg_3s = 104.51 t/s
0.31.457.538 I slot print_timing: id  0 | task 1161 | n_gen =   1256, tg = 104.37 t/s, tg_3s = 105.75 t/s
0.31.457.997 I slot print_timing: id  3 | task 1159 | n_gen =   1256, tg = 104.37 t/s, tg_3s = 105.75 t/s
0.32.309.706 I slot print_timing: id  1 | task 1156 | n_gen =   1346, tg =  87.20 t/s, tg_3s = 104.80 t/s
0.32.309.909 I slot print_timing: id  2 | task 1157 | n_gen =   1346, tg =  87.20 t/s, tg_3s = 104.80 t/s
0.34.460.430 I slot print_timing: id  0 | task 1161 | n_gen =   1555, tg = 103.41 t/s, tg_3s =  99.57 t/s
0.34.460.972 I slot print_timing: id  3 | task 1159 | n_gen =   1555, tg = 103.41 t/s, tg_3s =  99.57 t/s
0.35.312.923 I slot print_timing: id  1 | task 1156 | n_gen =   1639, tg =  88.89 t/s, tg_3s =  97.56 t/s
0.35.313.105 I slot print_timing: id  2 | task 1157 | n_gen =   1639, tg =  88.89 t/s, tg_3s =  97.56 t/s
0.37.467.793 I slot print_timing: id  0 | task 1161 | n_gen =   1852, tg = 102.63 t/s, tg_3s =  98.76 t/s
0.37.468.487 I slot print_timing: id  3 | task 1159 | n_gen =   1852, tg = 102.64 t/s, tg_3s =  98.75 t/s
0.38.322.975 I slot print_timing: id  1 | task 1156 | n_gen =   1934, tg =  90.17 t/s, tg_3s =  98.00 t/s
0.38.323.149 I slot print_timing: id  2 | task 1157 | n_gen =   1934, tg =  90.17 t/s, tg_3s =  98.01 t/s
0.38.417.293 I slot print_timing: id  3 | task 1159 | prompt eval time =    2698.91 ms /  1485 tokens (    1.82 ms per token,   550.22 tokens per second)
0.38.417.304 I slot print_timing: id  3 | task 1159 |        eval time =   18983.57 ms /  1942 tokens (    9.78 ms per token,   102.25 tokens per second)
0.38.417.305 I slot print_timing: id  3 | task 1159 |       total time =   21682.48 ms /  3427 tokens
0.38.417.306 I slot print_timing: id  3 | task 1159 |    graphs reused =       3080
0.38.417.307 I slot print_timing: id  3 | task 1159 |   graph reallocs =          0    /     0        (same size) / (changed size)
0.38.417.338 I slot      release: id  3 | task 1159 | stop processing: n_tokens = 3426, truncated = 0
0.40.174.629 I slot print_timing: id  0 | task 1161 | prompt eval time =    2546.59 ms /  1480 tokens (    1.72 ms per token,   581.17 tokens per second)
0.40.174.643 I slot print_timing: id  0 | task 1161 |        eval time =   20741.86 ms /  2127 tokens (    9.76 ms per token,   102.50 tokens per second)
0.40.174.644 I slot print_timing: id  0 | task 1161 |       total time =   23288.44 ms /  3607 tokens
0.40.174.645 I slot print_timing: id  0 | task 1161 |    graphs reused =       3263
0.40.174.646 I slot print_timing: id  0 | task 1161 |   graph reallocs =          0    /     0        (same size) / (changed size)
0.40.174.678 I slot      release: id  0 | task 1161 | stop processing: n_tokens = 3611, truncated = 0
0.41.324.644 I slot print_timing: id  1 | task 1156 | n_gen =   2267, tg =  92.72 t/s, tg_3s = 110.94 t/s
0.41.324.869 I slot print_timing: id  2 | task 1157 | n_gen =   2267, tg =  92.72 t/s, tg_3s = 110.94 t/s
0.43.287.500 I slot print_timing: id  1 | task 1156 | prompt eval time =    1960.59 ms /  1209 tokens (    1.62 ms per token,   616.65 tokens per second)
0.43.287.513 I slot print_timing: id  1 | task 1156 |        eval time =   26402.20 ms /  2500 tokens (   10.57 ms per token,    94.65 tokens per second)
0.43.287.514 I slot print_timing: id  1 | task 1156 |       total time =   28362.80 ms /  3709 tokens
0.43.287.515 I slot print_timing: id  1 | task 1156 |    graphs reused =       3633
0.43.287.516 I slot print_timing: id  1 | task 1156 |   graph reallocs =          0    /     0        (same size) / (changed size)
0.43.287.543 I slot      release: id  1 | task 1156 | stop processing: n_tokens = 3708, truncated = 0
0.43.288.316 I slot print_timing: id  2 | task 1157 | prompt eval time =    1961.15 ms /  1273 tokens (    1.54 ms per token,   649.11 tokens per second)
0.43.288.323 I slot print_timing: id  2 | task 1157 |        eval time =   26402.47 ms /  2500 tokens (   10.57 ms per token,    94.65 tokens per second)
0.43.288.324 I slot print_timing: id  2 | task 1157 |       total time =   28363.62 ms /  3773 tokens
0.43.288.325 I slot print_timing: id  2 | task 1157 |    graphs reused =       3633
0.43.288.325 I slot print_timing: id  2 | task 1157 |   graph reallocs =          0    /     0        (same size) / (changed size)
0.43.288.339 I slot      release: id  2 | task 1157 | stop processing: n_tokens = 3772, truncated = 0
```

### 4.3 Surya OCR + LLaMA Benchmark Log (`_tmp/surya_llama.log` — 100% Complete)

**Source:** `D:\Prep404\Prep404_Datasets\Books\aapathshala_parser\_tmp\surya_llama.log` | **Included Lines:** `92`

```text
0.00.123.357 I srv  llama_server: initializing ...
0.00.123.370 I cmn  common_param: common_params_print_info: verbosity = 3 (adjust with the `-lv N` CLI arg)
0.00.123.892 W srv  server_setup: security: no API key is set and CORS allows all origins (see https://github.com/ggml-org/llama.cpp/pull/25655)
0.00.130.960 I srv    load_model: loading model 'd:\Books\aapathshala_parser\_models\surya_2_5\surya-2.5-Q8_0.gguf'
0.00.276.680 W load: control-looking token:   1132 '</s>' was not control-type; this is probably a bug in the model. its type will be overridden
0.00.284.403 W load: special_eos_id is not in special_eog_ids - the tokenizer config may be incorrect
0.00.547.704 I cmn          init: llama threadpool init, n_threads = 14
0.00.593.737 W load_hparams: Qwen-VL models require at minimum 1024 image tokens to function correctly on grounding tasks
0.00.593.744 W load_hparams: if you encounter problems with accuracy, try adding --image-min-tokens 1024
0.00.593.744 W load_hparams: more info: https://github.com/ggml-org/llama.cpp/issues/16842

0.00.770.839 I srv    load_model: loaded multimodal model, 'd:\Books\aapathshala_parser\_models\surya_2_5\surya-2.5-mmproj.gguf'
0.00.781.809 I srv    load_model: initializing, n_slots = 2, n_ctx_slot = 4096, kv_unified = 'false'
0.00.803.713 I srv  server_run_i: model loaded
0.00.803.796 I srv  server_on_li: listening on http://127.0.0.1:8119
0.09.050.993 I slot       select: id  0 | task -1 | selected slot by LRU, n_tokens = 0, t_last = -1
0.09.051.548 I slot launch_slot_: id  0 | task 0 | processing task, is_child = 0
0.12.696.076 I slot print_timing: id  0 | task 0 | n_gen =    627, tg = 208.49 t/s, tg_3s = 208.78 t/s
0.15.626.338 I slot print_timing: id  0 | task 0 | prompt eval time =     641.29 ms /   948 tokens (    0.68 ms per token,  1478.26 tokens per second)
0.15.626.343 I slot print_timing: id  0 | task 0 |        eval time =    5932.98 ms /  1244 tokens (    4.77 ms per token,   209.51 tokens per second)
0.15.626.344 I slot print_timing: id  0 | task 0 |       total time =    6574.27 ms /  2192 tokens
0.15.626.344 I slot print_timing: id  0 | task 0 |    graphs reused =       1238
0.15.626.345 I slot print_timing: id  0 | task 0 |   graph reallocs =          0    /     0        (same size) / (changed size)
0.15.626.829 I slot      release: id  0 | task 0 | stop processing: n_tokens = 2191, truncated = 0
0.16.321.400 I slot       select: id  1 | task -1 | selected slot by LRU, n_tokens = 0, t_last = -1
0.16.321.748 I slot launch_slot_: id  1 | task 1247 | processing task, is_child = 0
0.16.527.257 I slot       select: id  0 | task -1 | selected slot by LRU, n_tokens = 2191, t_last = 15504457
0.16.527.836 I slot launch_slot_: id  0 | task 1250 | processing task, is_child = 0
0.19.556.616 I slot print_timing: id  1 | task 1247 | n_gen =    447, tg = 148.58 t/s, tg_3s = 148.89 t/s
0.19.798.771 I slot print_timing: id  0 | task 1250 | n_gen =    485, tg = 161.36 t/s, tg_3s = 161.67 t/s
0.22.558.137 I slot print_timing: id  1 | task 1247 | n_gen =    941, tg = 156.58 t/s, tg_3s = 164.58 t/s
0.22.803.732 I slot print_timing: id  0 | task 1250 | n_gen =    980, tg = 163.05 t/s, tg_3s = 164.73 t/s
0.25.561.581 I slot print_timing: id  1 | task 1247 | n_gen =   1396, tg = 154.89 t/s, tg_3s = 151.49 t/s
0.25.826.526 I slot print_timing: id  0 | task 1250 | n_gen =   1412, tg = 156.41 t/s, tg_3s = 142.92 t/s
0.28.571.724 I slot print_timing: id  1 | task 1247 | n_gen =   1461, tg = 121.50 t/s, tg_3s =  21.59 t/s
0.28.833.378 I slot print_timing: id  0 | task 1250 | n_gen =   1476, tg = 122.57 t/s, tg_3s =  21.28 t/s
0.31.578.430 I slot print_timing: id  1 | task 1247 | n_gen =   1724, tg = 114.69 t/s, tg_3s =  87.47 t/s
0.31.842.192 I slot print_timing: id  0 | task 1250 | n_gen =   1750, tg = 116.27 t/s, tg_3s =  91.07 t/s
0.34.580.448 I slot print_timing: id  1 | task 1247 | n_gen =   2040, tg = 113.12 t/s, tg_3s = 105.26 t/s
0.34.849.075 I slot print_timing: id  0 | task 1250 | n_gen =   2066, tg = 114.41 t/s, tg_3s = 105.09 t/s
0.37.587.123 I slot print_timing: id  1 | task 1247 | n_gen =   2354, tg = 111.88 t/s, tg_3s = 104.43 t/s
0.37.852.818 I slot print_timing: id  0 | task 1250 | n_gen =   2381, tg = 113.05 t/s, tg_3s = 104.87 t/s
0.40.351.155 I slot print_timing: id  1 | task 1247 | prompt eval time =     211.69 ms /  1022 tokens (    0.21 ms per token,  4827.70 tokens per second)
0.40.351.173 I slot print_timing: id  1 | task 1247 |        eval time =   23795.67 ms /  2655 tokens (    8.97 ms per token,   111.53 tokens per second)
0.40.351.174 I slot print_timing: id  1 | task 1247 |       total time =   24007.37 ms /  3677 tokens
0.40.351.176 I slot print_timing: id  1 | task 1247 |    graphs reused =       3879
0.40.351.177 I slot print_timing: id  1 | task 1247 |   graph reallocs =          0    /     0        (same size) / (changed size)
0.40.351.920 I slot      release: id  1 | task 1247 | stop processing: n_tokens = 3676, truncated = 0
0.40.853.965 I slot print_timing: id  0 | task 1250 | n_gen =   2722, tg = 113.12 t/s, tg_3s = 113.62 t/s
0.41.030.234 I slot print_timing: id  0 | task 1250 | prompt eval time =     270.91 ms /  1180 tokens (    0.23 ms per token,  4355.66 tokens per second)
0.41.030.244 I slot print_timing: id  0 | task 1250 |        eval time =   24230.58 ms /  2747 tokens (    8.82 ms per token,   113.33 tokens per second)
0.41.030.245 I slot print_timing: id  0 | task 1250 |       total time =   24501.49 ms /  3927 tokens
0.41.030.246 I slot print_timing: id  0 | task 1250 |    graphs reused =       3971
0.41.030.247 I slot print_timing: id  0 | task 1250 |   graph reallocs =          0    /     0        (same size) / (changed size)
0.41.031.094 I slot      release: id  0 | task 1250 | stop processing: n_tokens = 3926, truncated = 0
0.41.339.478 I slot       select: id  1 | task -1 | selected slot by LRU, n_tokens = 3676, t_last = 40229551
0.41.382.885 I slot launch_slot_: id  1 | task 4000 | processing task, is_child = 0
0.42.071.686 I slot       select: id  0 | task -1 | selected slot by LRU, n_tokens = 3926, t_last = 40908724
0.42.072.472 I slot launch_slot_: id  0 | task 4043 | processing task, is_child = 0
0.44.767.745 I slot print_timing: id  1 | task 4000 | n_gen =    263, tg =  87.18 t/s, tg_3s =  87.48 t/s
0.45.562.050 I slot print_timing: id  0 | task 4043 | n_gen =    314, tg = 104.12 t/s, tg_3s = 104.43 t/s
0.47.775.521 I slot print_timing: id  1 | task 4000 | n_gen =    613, tg = 101.77 t/s, tg_3s = 116.37 t/s
0.48.563.365 I slot print_timing: id  0 | task 4043 | n_gen =    661, tg = 109.86 t/s, tg_3s = 115.62 t/s
0.50.776.654 I slot print_timing: id  1 | task 4000 | n_gen =    950, tg = 105.27 t/s, tg_3s = 112.29 t/s
0.51.568.619 I slot print_timing: id  0 | task 4043 | n_gen =    998, tg = 110.62 t/s, tg_3s = 112.14 t/s
0.53.778.012 I slot print_timing: id  1 | task 4000 | n_gen =   1289, tg = 107.19 t/s, tg_3s = 112.95 t/s
0.54.573.230 I slot print_timing: id  0 | task 4043 | n_gen =   1337, tg = 111.17 t/s, tg_3s = 112.83 t/s
0.55.222.526 I slot print_timing: id  0 | task 4043 | prompt eval time =     482.62 ms /   980 tokens (    0.49 ms per token,  2030.59 tokens per second)
0.55.222.540 I slot print_timing: id  0 | task 4043 |        eval time =   12666.43 ms /  1406 tokens (    9.02 ms per token,   110.92 tokens per second)
0.55.222.541 I slot print_timing: id  0 | task 4043 |       total time =   13149.05 ms /  2386 tokens
0.55.222.542 I slot print_timing: id  0 | task 4043 |    graphs reused =       5408
0.55.222.544 I slot print_timing: id  0 | task 4043 |   graph reallocs =          0    /     0        (same size) / (changed size)
0.55.222.913 I slot      release: id  0 | task 4043 | stop processing: n_tokens = 2385, truncated = 0
0.56.780.807 I slot print_timing: id  1 | task 4000 | n_gen =   1659, tg = 110.40 t/s, tg_3s = 123.22 t/s
0.59.783.287 I slot print_timing: id  1 | task 4000 | n_gen =   2086, tg = 115.70 t/s, tg_3s = 142.22 t/s
1.02.788.637 I slot print_timing: id  1 | task 4000 | n_gen =   2504, tg = 119.04 t/s, tg_3s = 139.09 t/s
1.05.714.788 I slot print_timing: id  1 | task 4000 | prompt eval time =     332.21 ms /  1180 tokens (    0.28 ms per token,  3551.93 tokens per second)
1.05.714.798 I slot print_timing: id  1 | task 4000 |        eval time =   23952.65 ms /  2916 tokens (    8.22 ms per token,   121.70 tokens per second)
1.05.714.799 I slot print_timing: id  1 | task 4000 |       total time =   24284.86 ms /  4096 tokens
1.05.714.800 I slot print_timing: id  1 | task 4000 |    graphs reused =       6870
1.05.714.801 I slot print_timing: id  1 | task 4000 |   graph reallocs =          0    /     0        (same size) / (changed size)
1.05.715.605 I slot      release: id  1 | task 4000 | stop processing: n_tokens = 4095, truncated = 1
1.06.695.736 I slot       select: id  1 | task -1 | selected slot by LCP similarity, f_sim_best = 0.945 (> 0.100 thold), f_keep = 0.275
1.06.738.290 I slot launch_slot_: id  1 | task 6920 | processing task, is_child = 0
1.10.076.085 I slot print_timing: id  1 | task 6920 | n_gen =    409, tg = 135.85 t/s, tg_3s = 136.15 t/s
1.13.077.242 I slot print_timing: id  1 | task 6920 | n_gen =    840, tg = 139.73 t/s, tg_3s = 143.61 t/s
1.16.040.160 I slot print_timing: id  1 | task 6920 | prompt eval time =     305.33 ms /  1192 tokens (    0.26 ms per token,  3903.97 tokens per second)
1.16.040.168 I slot print_timing: id  1 | task 6920 |        eval time =    8967.17 ms /  1267 tokens (    7.08 ms per token,   141.18 tokens per second)
1.16.040.170 I slot print_timing: id  1 | task 6920 |       total time =    9272.50 ms /  2459 tokens
1.16.040.171 I slot print_timing: id  1 | task 6920 |    graphs reused =       8130
1.16.040.172 I slot print_timing: id  1 | task 6920 |   graph reallocs =          0    /     0        (same size) / (changed size)
1.16.040.543 I slot      release: id  1 | task 6920 | stop processing: n_tokens = 2458, truncated = 0
```

### 4.4 Gemma-4-E4B QLoRA Training Log (`gemma4_e4b_train.log` — 100% Complete)

**Source:** `D:\Prep404\Prep404_Datasets\Books\ai_models\gemma4_e4b_train.log` | **Included Lines:** `235`

```text
/home/rxxeron/unsloth_venv/lib/python3.12/site-packages/huggingface_hub/constants.py:302: FutureWarning: The `HF_HUB_ENABLE_HF_TRANSFER` environment variable is deprecated as 'hf_transfer' is not used anymore. Please use `HF_XET_HIGH_PERFORMANCE` instead to enable high performance transfer with Xet. Visit https://huggingface.co/docs/huggingface_hub/package_reference/environment_variables#hfxethighperformance for more details.
  warnings.warn(
W1207 19:46:26.134000 467 torch/utils/_pytree.py:630] <enum 'KernelPreference'> is an Enum subclass and is now natively supported by torch.compile as an opaque value type. Calling register_constant() on Enum subclasses is deprecated and will be an error in a future release.
W1207 19:46:26.189000 467 torch/utils/_pytree.py:630] <enum 'ScaleCalculationMode'> is an Enum subclass and is now natively supported by torch.compile as an opaque value type. Calling register_constant() on Enum subclasses is deprecated and will be an error in a future release.
/home/rxxeron/unsloth_venv/lib/python3.12/site-packages/unsloth/__init__.py:2382: UserWarning: WARNING: Unsloth should be imported before [trl, transformers, peft] to ensure all optimizations are applied. Your code may run slower or encounter memory issues without these optimizations.

Please restructure your imports with 'import unsloth' at the top of your file.
  from ._gpu_init import *
🦥 Unsloth: Will patch your computer to enable 2x faster free finetuning.
/home/rxxeron/unsloth_venv/lib/python3.12/site-packages/unsloth_zoo/_vendored/fla/utils/_device.py:100: UserWarning: Triton is not supported on current platform, roll back to CPU.
  _cpu_device_warning()
/home/rxxeron/unsloth_venv/lib/python3.12/site-packages/unsloth_zoo/_vendored/fla/utils/_device.py:167: UserWarning: Triton is not supported on current platform, roll back to CPU.
  _cpu_device_warning()
Unsloth: xformers does not load with torch 2.14.1+cu130, using PyTorch attention (UNSLOTH_ENABLE_LOGGING=1 for the fix).
🦥 Unsloth Zoo will now patch everything to make training faster!
[GPU] VRAM=8.0 GB | model=unsloth/gemma-4-E4B-it-unsloth-bnb-4bit | epochs=3
==((====))==  Unsloth 2026.12.4: Fast Gemma4 patching. Transformers: 5.17.0.
   \\   /|    NVIDIA GeForce RTX 4060 Laptop GPU. Num GPUs = 1. Max memory: 7.996 GB. Platform: Linux.
O^O/ \_/ \    Torch: 2.14.1+cu130. CUDA: 8.9. CUDA Toolkit: 13.0. Triton: 3.8.0
\        /    Bfloat16 = TRUE. FA [Xformers = None. FA2 = False]
 "-____-"     Free license: http://github.com/unslothai/unsloth
Unsloth: Fast downloading is enabled - ignore downloading bars which are red colored!
/home/rxxeron/unsloth_venv/lib/python3.12/site-packages/huggingface_hub/constants.py:302: FutureWarning: The `HF_HUB_ENABLE_HF_TRANSFER` environment variable is deprecated as 'hf_transfer' is not used anymore. Please use `HF_XET_HIGH_PERFORMANCE` instead to enable high performance transfer with Xet. Visit https://huggingface.co/docs/huggingface_hub/package_reference/environment_variables#hfxethighperformance for more details.
  warnings.warn(
Warning: You are sending unauthenticated requests to the HF Hub. Please set a HF_TOKEN to enable higher rate limits and faster downloads.
W1207 20:11:17.022000 466 torch/utils/_pytree.py:630] <enum 'KernelPreference'> is an Enum subclass and is now natively supported by torch.compile as an opaque value type. Calling register_constant() on Enum subclasses is deprecated and will be an error in a future release.
W1207 20:11:17.080000 466 torch/utils/_pytree.py:630] <enum 'ScaleCalculationMode'> is an Enum subclass and is now natively supported by torch.compile as an opaque value type. Calling register_constant() on Enum subclasses is deprecated and will be an error in a future release.
/home/rxxeron/unsloth_venv/lib/python3.12/site-packages/unsloth/__init__.py:2382: UserWarning: WARNING: Unsloth should be imported before [trl, transformers, peft] to ensure all optimizations are applied. Your code may run slower or encounter memory issues without these optimizations.

Please restructure your imports with 'import unsloth' at the top of your file.
  from ._gpu_init import *
🦥 Unsloth: Will patch your computer to enable 2x faster free finetuning.
/home/rxxeron/unsloth_venv/lib/python3.12/site-packages/unsloth_zoo/_vendored/fla/utils/_device.py:100: UserWarning: Triton is not supported on current platform, roll back to CPU.
  _cpu_device_warning()
/home/rxxeron/unsloth_venv/lib/python3.12/site-packages/unsloth_zoo/_vendored/fla/utils/_device.py:167: UserWarning: Triton is not supported on current platform, roll back to CPU.
  _cpu_device_warning()
Unsloth: xformers does not load with torch 2.14.1+cu130, using PyTorch attention (UNSLOTH_ENABLE_LOGGING=1 for the fix).
🦥 Unsloth Zoo will now patch everything to make training faster!
[GPU] VRAM=8.0 GB | model=unsloth/gemma-4-E4B-it-unsloth-bnb-4bit | epochs=3
==((====))==  Unsloth 2026.12.4: Fast Gemma4 patching. Transformers: 5.17.0.
   \\   /|    NVIDIA GeForce RTX 4060 Laptop GPU. Num GPUs = 1. Max memory: 7.996 GB. Platform: Linux.
O^O/ \_/ \    Torch: 2.14.1+cu130. CUDA: 8.9. CUDA Toolkit: 13.0. Triton: 3.8.0
\        /    Bfloat16 = TRUE. FA [Xformers = None. FA2 = False]
 "-____-"     Free license: http://github.com/unslothai/unsloth
Unsloth: Fast downloading is enabled - ignore downloading bars which are red colored!
Warning: You are sending unauthenticated requests to the HF Hub. Please set a HF_TOKEN to enable higher rate limits and faster downloads.
Traceback (most recent call last):
  File "/home/rxxeron/unsloth_venv/lib/python3.12/site-packages/unsloth/models/vision.py", line 5693, in from_pretrained
    model = auto_model.from_pretrained(
            ^^^^^^^^^^^^^^^^^^^^^^^^^^^
  File "/home/rxxeron/unsloth_venv/lib/python3.12/site-packages/transformers/models/auto/auto_factory.py", line 402, in from_pretrained
    return model_class.from_pretrained(
           ^^^^^^^^^^^^^^^^^^^^^^^^^^^^
  File "/home/rxxeron/unsloth_venv/lib/python3.12/site-packages/unsloth/models/loader.py", line 1268, in wrapped
    output = original(cls, *args, **kwargs)
             ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
  File "/home/rxxeron/unsloth_venv/lib/python3.12/site-packages/transformers/modeling_utils.py", line 4293, in from_pretrained
    device_map = _get_device_map(model, device_map, max_memory, hf_quantizer)
                 ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
  File "/home/rxxeron/unsloth_venv/lib/python3.12/site-packages/unsloth_zoo/temporary_patches/mxfp4.py", line 48, in _get_device_map
    device_map = original(*args, **kwargs)
                 ^^^^^^^^^^^^^^^^^^^^^^^^^
  File "/home/rxxeron/unsloth_venv/lib/python3.12/site-packages/transformers/integrations/accelerate.py", line 374, in _get_device_map
    hf_quantizer.validate_environment(device_map=device_map)
  File "/home/rxxeron/unsloth_venv/lib/python3.12/site-packages/transformers/quantizers/quantizer_bnb_4bit.py", line 74, in validate_environment
    raise ValueError(
ValueError: Some modules are dispatched on the CPU or the disk. Make sure you have enough GPU RAM to fit the quantized model. If you want to dispatch the model on the CPU or the disk while keeping these modules in 32-bit, you need to set `llm_int8_enable_fp32_cpu_offload=True` and pass a custom `device_map` to `from_pretrained`. Check https://huggingface.co/docs/transformers/main/en/main_classes/quantization#offload-between-cpu-and-gpu for more details. 

The above exception was the direct cause of the following exception:

Traceback (most recent call last):
  File "/mnt/d/Prep404/Prep404_Datasets/Books/ai_training_pipeline/02_train_qlora_unsloth.py", line 133, in <module>
    main()
  File "/mnt/d/Prep404/Prep404_Datasets/Books/ai_training_pipeline/02_train_qlora_unsloth.py", line 43, in main
    model, tokenizer = FastModel.from_pretrained(
                       ^^^^^^^^^^^^^^^^^^^^^^^^^^
  File "/home/rxxeron/unsloth_venv/lib/python3.12/site-packages/unsloth/models/_gc_load_scope.py", line 162, in wrapper
    return function(*args, **kwargs)
           ^^^^^^^^^^^^^^^^^^^^^^^^^
  File "/home/rxxeron/unsloth_venv/lib/python3.12/site-packages/unsloth/models/onthefly_quant.py", line 605, in wrapper
    return _load(args, kwargs, bound, arguments, keep_bnb)
           ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
  File "/home/rxxeron/unsloth_venv/lib/python3.12/site-packages/unsloth/models/onthefly_quant.py", line 622, in _load
    return fn(*args, **kwargs)
           ^^^^^^^^^^^^^^^^^^^
  File "/home/rxxeron/unsloth_venv/lib/python3.12/site-packages/unsloth/models/tp_env.py", line 385, in wrapper
    out = from_pretrained(*args, **kwargs)
          ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
  File "/home/rxxeron/unsloth_venv/lib/python3.12/site-packages/unsloth/models/tp_env.py", line 224, in from_pretrained
    return fn(*args, **kwargs)
           ^^^^^^^^^^^^^^^^^^^
  File "/home/rxxeron/unsloth_venv/lib/python3.12/site-packages/unsloth/models/fsdp2_load.py", line 843, in wrapper
    return loader(*args, **kwargs)
           ^^^^^^^^^^^^^^^^^^^^^^^
  File "/home/rxxeron/unsloth_venv/lib/python3.12/site-packages/unsloth/tokenizers_v1.py", line 654, in _wrapper
    result = fn(*args, **kwargs)
             ^^^^^^^^^^^^^^^^^^^
  File "/home/rxxeron/unsloth_venv/lib/python3.12/site-packages/unsloth/models/loader_utils.py", line 6081, in _wrapper
    return fn(*args, **kwargs)
           ^^^^^^^^^^^^^^^^^^^
  File "/home/rxxeron/unsloth_venv/lib/python3.12/site-packages/unsloth/models/loader_utils.py", line 6111, in _wrapper
    return finish(fn(*args, **kwargs))
                  ^^^^^^^^^^^^^^^^^^^
  File "/home/rxxeron/unsloth_venv/lib/python3.12/site-packages/unsloth/models/mistral_format.py", line 692, in _wrapper
    return fn(*args, **kwargs)
           ^^^^^^^^^^^^^^^^^^^
  File "/home/rxxeron/unsloth_venv/lib/python3.12/site-packages/unsloth/models/fp8_to_nf4.py", line 100, in _wrapper
    return fn(*args, **kwargs)
           ^^^^^^^^^^^^^^^^^^^
  File "/home/rxxeron/unsloth_venv/lib/python3.12/site-packages/unsloth/models/inkling2_default_load.py", line 59, in _wrapper
    return fn(*args, **kwargs)
           ^^^^^^^^^^^^^^^^^^^
  File "/home/rxxeron/unsloth_venv/lib/python3.12/site-packages/unsloth/models/loader_utils.py", line 1939, in _wrapper
    return fn(*args, **kwargs)
           ^^^^^^^^^^^^^^^^^^^
  File "/home/rxxeron/unsloth_venv/lib/python3.12/site-packages/unsloth/models/gguf_packed.py", line 2433, in wrapper
    return fn(*args, **kwargs)
           ^^^^^^^^^^^^^^^^^^^
  File "/home/rxxeron/unsloth_venv/lib/python3.12/site-packages/unsloth/models/loader.py", line 3998, in from_pretrained
    model, tokenizer = FastBaseModel.from_pretrained(
                       ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
  File "/home/rxxeron/unsloth_venv/lib/python3.12/site-packages/unsloth_zoo/temporary_patches/moe_grouped_modulelist.py", line 1217, in wrapper
    result = func(*args, **kwargs)
             ^^^^^^^^^^^^^^^^^^^^^
  File "/home/rxxeron/unsloth_venv/lib/python3.12/site-packages/unsloth/models/loader_utils.py", line 6111, in _wrapper
    return finish(fn(*args, **kwargs))
                  ^^^^^^^^^^^^^^^^^^^
  File "/home/rxxeron/unsloth_venv/lib/python3.12/site-packages/unsloth/models/vision.py", line 5991, in from_pretrained
    raise_if_bnb_cpu_spill(
  File "/home/rxxeron/unsloth_venv/lib/python3.12/site-packages/unsloth/models/loader_utils.py", line 563, in raise_if_bnb_cpu_spill
    raise ValueError(
ValueError: Unsloth: unsloth/gemma-4-E4B-it-unsloth-bnb-4bit does not fit in GPU memory (cuda:0 has 6.87 GB free), so transformers placed part of it on the CPU, which bitsandbytes cannot quantize. Pass `offload_layers = "auto"` to from_pretrained to keep the decoder layers the GPU cannot hold in host RAM and stream them in during training (slower, and it needs that much free system RAM), load a smaller model, or free GPU memory held by other programs.
W1207 20:23:30.901000 1031 torch/utils/_pytree.py:630] <enum 'KernelPreference'> is an Enum subclass and is now natively supported by torch.compile as an opaque value type. Calling register_constant() on Enum subclasses is deprecated and will be an error in a future release.
W1207 20:23:31.090000 1031 torch/utils/_pytree.py:630] <enum 'ScaleCalculationMode'> is an Enum subclass and is now natively supported by torch.compile as an opaque value type. Calling register_constant() on Enum subclasses is deprecated and will be an error in a future release.
/home/rxxeron/unsloth_venv/lib/python3.12/site-packages/unsloth/__init__.py:2382: UserWarning: WARNING: Unsloth should be imported before [trl, transformers, peft] to ensure all optimizations are applied. Your code may run slower or encounter memory issues without these optimizations.

Please restructure your imports with 'import unsloth' at the top of your file.
  from ._gpu_init import *
🦥 Unsloth: Will patch your computer to enable 2x faster free finetuning.
/home/rxxeron/unsloth_venv/lib/python3.12/site-packages/unsloth_zoo/_vendored/fla/utils/_device.py:100: UserWarning: Triton is not supported on current platform, roll back to CPU.
  _cpu_device_warning()
/home/rxxeron/unsloth_venv/lib/python3.12/site-packages/unsloth_zoo/_vendored/fla/utils/_device.py:167: UserWarning: Triton is not supported on current platform, roll back to CPU.
  _cpu_device_warning()
Unsloth: xformers does not load with torch 2.14.1+cu130, using PyTorch attention (UNSLOTH_ENABLE_LOGGING=1 for the fix).
🦥 Unsloth Zoo will now patch everything to make training faster!
[GPU] VRAM=8.0 GB (free=6.93 GB) | model=unsloth/gemma-4-E4B-it-unsloth-bnb-4bit | epochs=3
==((====))==  Unsloth 2026.12.4: Fast Gemma4 patching. Transformers: 5.17.0.
   \\   /|    NVIDIA GeForce RTX 4060 Laptop GPU. Num GPUs = 1. Max memory: 7.996 GB. Platform: Linux.
O^O/ \_/ \    Torch: 2.14.1+cu130. CUDA: 8.9. CUDA Toolkit: 13.0. Triton: 3.8.0
\        /    Bfloat16 = TRUE. FA [Xformers = None. FA2 = False]
 "-____-"     Free license: http://github.com/unslothai/unsloth
Unsloth: Fast downloading is enabled - ignore downloading bars which are red colored!
Traceback (most recent call last):
  File "/mnt/d/Prep404/Prep404_Datasets/Books/ai_training_pipeline/02_train_qlora_unsloth.py", line 138, in <module>
    main()
  File "/mnt/d/Prep404/Prep404_Datasets/Books/ai_training_pipeline/02_train_qlora_unsloth.py", line 53, in main
    model, tokenizer = FastModel.from_pretrained(**load_kwargs)
                       ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
  File "/home/rxxeron/unsloth_venv/lib/python3.12/site-packages/unsloth/models/_gc_load_scope.py", line 162, in wrapper
    return function(*args, **kwargs)
           ^^^^^^^^^^^^^^^^^^^^^^^^^
  File "/home/rxxeron/unsloth_venv/lib/python3.12/site-packages/unsloth/models/onthefly_quant.py", line 605, in wrapper
    return _load(args, kwargs, bound, arguments, keep_bnb)
           ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
  File "/home/rxxeron/unsloth_venv/lib/python3.12/site-packages/unsloth/models/onthefly_quant.py", line 622, in _load
    return fn(*args, **kwargs)
           ^^^^^^^^^^^^^^^^^^^
  File "/home/rxxeron/unsloth_venv/lib/python3.12/site-packages/unsloth/models/tp_env.py", line 385, in wrapper
    out = from_pretrained(*args, **kwargs)
          ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
  File "/home/rxxeron/unsloth_venv/lib/python3.12/site-packages/unsloth/models/tp_env.py", line 224, in from_pretrained
    return fn(*args, **kwargs)
           ^^^^^^^^^^^^^^^^^^^
  File "/home/rxxeron/unsloth_venv/lib/python3.12/site-packages/unsloth/models/fsdp2_load.py", line 843, in wrapper
    return loader(*args, **kwargs)
           ^^^^^^^^^^^^^^^^^^^^^^^
  File "/home/rxxeron/unsloth_venv/lib/python3.12/site-packages/unsloth/tokenizers_v1.py", line 654, in _wrapper
    result = fn(*args, **kwargs)
             ^^^^^^^^^^^^^^^^^^^
  File "/home/rxxeron/unsloth_venv/lib/python3.12/site-packages/unsloth/models/loader_utils.py", line 6081, in _wrapper
    return fn(*args, **kwargs)
           ^^^^^^^^^^^^^^^^^^^
  File "/home/rxxeron/unsloth_venv/lib/python3.12/site-packages/unsloth/models/loader_utils.py", line 6111, in _wrapper
    return finish(fn(*args, **kwargs))
                  ^^^^^^^^^^^^^^^^^^^
  File "/home/rxxeron/unsloth_venv/lib/python3.12/site-packages/unsloth/models/mistral_format.py", line 692, in _wrapper
    return fn(*args, **kwargs)
           ^^^^^^^^^^^^^^^^^^^
  File "/home/rxxeron/unsloth_venv/lib/python3.12/site-packages/unsloth/models/fp8_to_nf4.py", line 100, in _wrapper
    return fn(*args, **kwargs)
           ^^^^^^^^^^^^^^^^^^^
  File "/home/rxxeron/unsloth_venv/lib/python3.12/site-packages/unsloth/models/inkling2_default_load.py", line 59, in _wrapper
    return fn(*args, **kwargs)
           ^^^^^^^^^^^^^^^^^^^
  File "/home/rxxeron/unsloth_venv/lib/python3.12/site-packages/unsloth/models/loader_utils.py", line 1939, in _wrapper
    return fn(*args, **kwargs)
           ^^^^^^^^^^^^^^^^^^^
  File "/home/rxxeron/unsloth_venv/lib/python3.12/site-packages/unsloth/models/gguf_packed.py", line 2433, in wrapper
    return fn(*args, **kwargs)
           ^^^^^^^^^^^^^^^^^^^
  File "/home/rxxeron/unsloth_venv/lib/python3.12/site-packages/unsloth/models/loader.py", line 3998, in from_pretrained
    model, tokenizer = FastBaseModel.from_pretrained(
                       ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
  File "/home/rxxeron/unsloth_venv/lib/python3.12/site-packages/unsloth_zoo/temporary_patches/moe_grouped_modulelist.py", line 1217, in wrapper
    result = func(*args, **kwargs)
             ^^^^^^^^^^^^^^^^^^^^^
  File "/home/rxxeron/unsloth_venv/lib/python3.12/site-packages/unsloth/models/loader_utils.py", line 6111, in _wrapper
    return finish(fn(*args, **kwargs))
                  ^^^^^^^^^^^^^^^^^^^
  File "/home/rxxeron/unsloth_venv/lib/python3.12/site-packages/unsloth/models/vision.py", line 5357, in from_pretrained
    _offload_layers, device_map, _embedding_needed = resolve_auto_block_swap(
                                                     ^^^^^^^^^^^^^^^^^^^^^^^^
  File "/home/rxxeron/unsloth_venv/lib/python3.12/site-packages/unsloth/models/loader_utils.py", line 1257, in resolve_auto_block_swap
    plan = plan_block_swap(
           ^^^^^^^^^^^^^^^^
  File "/home/rxxeron/unsloth_venv/lib/python3.12/site-packages/unsloth_zoo/device_map_planner.py", line 3175, in plan_block_swap
    raise full_error
  File "/home/rxxeron/unsloth_venv/lib/python3.12/site-packages/unsloth_zoo/device_map_planner.py", line 3154, in plan_block_swap
    n, plan = capped_search()
              ^^^^^^^^^^^^^^^
  File "/home/rxxeron/unsloth_venv/lib/python3.12/site-packages/unsloth_zoo/device_map_planner.py", line 3142, in capped_search
    n, plan = search()
              ^^^^^^^^
  File "/home/rxxeron/unsloth_venv/lib/python3.12/site-packages/unsloth_zoo/device_map_planner.py", line 3101, in search
    raise DeviceMapInfeasible(
unsloth_zoo.device_map_planner.DeviceMapInfeasible: Even with 41 of 42 decoder layers in host RAM the model does not fit while keeping 1.82 GiB free for training (LoRA rank 16 with adamw_8bit) on cuda:0 (6.19 GiB free). Lower max_seq_length or the batch size, or add a GPU.
[unsloth_zoo.log|WARNING]Unsloth: HuggingFace seems to be down after trying for 120 seconds :(
Check https://status.huggingface.co/ for more details.
As a temporary measure, use modelscope with the same model name ie:
```
pip install modelscope
import os; os.environ['UNSLOTH_USE_MODELSCOPE'] = '1'
from unsloth import FastLanguageModel
model = FastLanguageModel.from_pretrained('unsloth/gpt-oss-20b')
```
```

### 4.5 Qwen3.5-4B Socratic QLoRA Training Log (`qwen35_4b_train.log` — Complete Normalized Step-by-Step)

**Source:** `D:\Prep404\Prep404_Datasets\Books\ai_models\qwen35_4b_train.log` | **Included Lines:** `1,417`

```text
🦥 Unsloth: Will patch your computer to enable 2x faster free finetuning.
In file included from /home/rxxeron/.local/share/uv/python/cpython-3.12.16-linux-x86_64-gnu/include/python3.12/Python.h:12,
                 from /home/rxxeron/unsloth_venv/lib/python3.12/site-packages/triton/backends/nvidia/driver.c:9:
/home/rxxeron/.local/share/uv/python/cpython-3.12.16-linux-x86_64-gnu/include/python3.12/pyconfig.h:1877:9: warning: ‘_POSIX_C_SOURCE’ redefined
 1877 | #define _POSIX_C_SOURCE 200809L
      |         ^~~~~~~~~~~~~~~
In file included from /usr/include/x86_64-linux-gnu/bits/libc-header-start.h:33,
                 from /usr/include/stdlib.h:26,
                 from /home/rxxeron/unsloth_venv/lib/python3.12/site-packages/triton/backends/nvidia/include/cuda.h:56,
                 from /home/rxxeron/unsloth_venv/lib/python3.12/site-packages/triton/backends/nvidia/driver.c:1:
/usr/include/features.h:319:10: note: this is the location of the previous definition
  319 | # define _POSIX_C_SOURCE        202405L
      |          ^~~~~~~~~~~~~~~
W1211 01:53:49.858000 1762 torch/utils/_pytree.py:630] <enum 'KernelPreference'> is an Enum subclass and is now natively supported by torch.compile as an opaque value type. Calling register_constant() on Enum subclasses is deprecated and will be an error in a future release.
W1211 01:53:49.904000 1762 torch/utils/_pytree.py:630] <enum 'ScaleCalculationMode'> is an Enum subclass and is now natively supported by torch.compile as an opaque value type. Calling register_constant() on Enum subclasses is deprecated and will be an error in a future release.
Unsloth: xformers does not load with torch 2.14.1+cu130, using PyTorch attention (UNSLOTH_ENABLE_LOGGING=1 for the fix).
🦥 Unsloth Zoo will now patch everything to make training faster!
[4060-QLoRA] GPU=NVIDIA GeForce RTX 4060 Laptop GPU | VRAM=8.0 GB (free=6.93 GB) | preset=qwen35 | model=unsloth/Qwen3.5-4B | epochs=5
==((====))==  Unsloth 2026.12.4: Fast Qwen3_5 patching. Transformers: 5.17.0.
   \\   /|    NVIDIA GeForce RTX 4060 Laptop GPU. Num GPUs = 1. Max memory: 7.996 GB. Platform: Linux.
O^O/ \_/ \    Torch: 2.14.1+cu130. CUDA: 8.9. CUDA Toolkit: 13.0. Triton: 3.8.0
\        /    Bfloat16 = TRUE. FA [Xformers = None. FA2 = False]
 "-____-"     Free license: http://github.com/unslothai/unsloth
Unsloth: Fast downloading is enabled - ignore downloading bars which are red colored!

Loading weights:   0%|          | 0/723 [00:00<?, ?it/s]
Loading weights:   0%|          | 1/723 [00:01<16:42,  1.39s/it]
Loading weights:   1%|          | 8/723 [00:01<01:48,  6.59it/s]
Loading weights:   2%|▏         | 12/723 [00:01<01:14,  9.54it/s]
Loading weights:   2%|▏         | 15/723 [00:01<01:06, 10.65it/s]
Loading weights:   3%|▎         | 22/723 [00:02<00:39, 17.96it/s]
Loading weights:   4%|▎         | 26/723 [00:02<00:38, 18.04it/s]
Loading weights:   4%|▍         | 29/723 [00:02<00:40, 17.22it/s]
Loading weights:   5%|▍         | 36/723 [00:02<00:30, 22.25it/s]
Loading weights:   6%|▌         | 40/723 [00:02<00:32, 20.79it/s]
Loading weights:   6%|▌         | 43/723 [00:03<00:35, 19.13it/s]
Loading weights:   6%|▋         | 46/723 [00:03<00:43, 15.52it/s]
Loading weights:   7%|▋         | 52/723 [00:03<00:30, 22.23it/s]
Loading weights:   8%|▊         | 61/723 [00:03<00:20, 32.82it/s]
Loading weights:   9%|▉         | 66/723 [00:03<00:23, 27.82it/s]
Loading weights:  10%|█         | 75/723 [00:04<00:17, 37.80it/s]
Loading weights:  11%|█         | 80/723 [00:04<00:19, 33.17it/s]
Loading weights:  12%|█▏        | 89/723 [00:04<00:15, 40.43it/s]
Loading weights:  13%|█▎        | 94/723 [00:04<00:25, 24.44it/s]
Loading weights:  14%|█▎        | 98/723 [00:05<00:55, 11.32it/s]
Loading weights:  14%|█▍        | 101/723 [00:06<01:11,  8.76it/s]
Loading weights:  14%|█▍        | 103/723 [00:06<01:06,  9.31it/s]
Loading weights:  15%|█▍        | 105/723 [00:06<01:02,  9.97it/s]
Loading weights:  15%|█▍        | 107/723 [00:07<01:11,  8.65it/s]
Loading weights:  16%|█▌        | 114/723 [00:07<00:43, 13.88it/s]
Loading weights:  16%|█▌        | 117/723 [00:07<00:45, 13.27it/s]
Loading weights:  16%|█▋        | 119/723 [00:08<01:08,  8.75it/s]
Loading weights:  17%|█▋        | 121/723 [00:08<01:16,  7.89it/s]
Loading weights:  18%|█▊        | 128/723 [00:08<00:47, 12.47it/s]
Loading weights:  18%|█▊        | 131/723 [00:09<00:45, 12.94it/s]
Loading weights:  18%|█▊        | 133/723 [00:09<01:07,  8.80it/s]
Loading weights:  19%|█▊        | 135/723 [00:09<01:09,  8.52it/s]
Loading weights:  20%|█▉        | 142/723 [00:10<00:46, 12.37it/s]
Loading weights:  20%|█▉        | 144/723 [00:10<00:44, 12.87it/s]
Loading weights:  20%|██        | 146/723 [00:10<01:06,  8.66it/s]
Loading weights:  20%|██        | 148/723 [00:11<01:31,  6.30it/s]
Loading weights:  21%|██        | 151/723 [00:11<01:13,  7.75it/s]
Loading weights:  21%|██        | 153/723 [00:12<01:37,  5.82it/s]
Loading weights:  22%|██▏       | 157/723 [00:12<01:05,  8.68it/s]
Loading weights:  22%|██▏       | 159/723 [00:12<01:08,  8.23it/s]
Loading weights:  23%|██▎       | 167/723 [00:12<00:38, 14.57it/s]
Loading weights:  24%|██▎       | 170/723 [00:13<00:40, 13.54it/s]
Loading weights:  24%|██▍       | 172/723 [00:13<01:04,  8.56it/s]
Loading weights:  24%|██▍       | 174/723 [00:14<01:09,  7.93it/s]
Loading weights:  25%|██▌       | 181/723 [00:14<00:40, 13.24it/s]
Loading weights:  25%|██▌       | 183/723 [00:14<00:45, 11.86it/s]
Loading weights:  26%|██▌       | 185/723 [00:14<00:51, 10.36it/s]
Loading weights:  26%|██▌       | 187/723 [00:15<01:11,  7.47it/s]
Loading weights:  27%|██▋       | 195/723 [00:15<00:38, 13.71it/s]
Loading weights:  27%|██▋       | 197/723 [00:15<00:38, 13.70it/s]
Loading weights:  28%|██▊       | 199/723 [00:16<00:56,  9.34it/s]
Loading weights:  28%|██▊       | 201/723 [00:16<01:19,  6.59it/s]
Loading weights:  28%|██▊       | 204/723 [00:17<01:11,  7.21it/s]
Loading weights:  28%|██▊       | 206/723 [00:17<01:18,  6.58it/s]
Loading weights:  29%|██▉       | 210/723 [00:17<00:55,  9.31it/s]
Loading weights:  29%|██▉       | 212/723 [00:18<00:59,  8.52it/s]
Loading weights:  30%|███       | 220/723 [00:18<00:34, 14.76it/s]
Loading weights:  31%|███       | 222/723 [00:18<00:32, 15.28it/s]
Loading weights:  31%|███       | 224/723 [00:19<01:00,  8.19it/s]
Loading weights:  31%|███▏      | 226/723 [00:19<01:24,  5.86it/s]
Loading weights:  32%|███▏      | 234/723 [00:20<00:53,  9.17it/s]
Loading weights:  33%|███▎      | 236/723 [00:20<00:49,  9.79it/s]
Loading weights:  33%|███▎      | 238/723 [00:20<00:56,  8.52it/s]
Loading weights:  33%|███▎      | 240/723 [00:21<01:06,  7.22it/s]
Loading weights:  34%|███▍      | 248/723 [00:21<00:36, 12.90it/s]
Loading weights:  35%|███▍      | 251/723 [00:21<00:34, 13.78it/s]
Loading weights:  35%|███▍      | 253/723 [00:22<00:44, 10.54it/s]
Loading weights:  35%|███▌      | 255/723 [00:22<00:45, 10.33it/s]
Loading weights:  36%|███▌      | 257/723 [00:22<00:45, 10.16it/s]
Loading weights:  36%|███▌      | 259/723 [00:22<00:54,  8.45it/s]
Loading weights:  36%|███▋      | 263/723 [00:22<00:38, 12.10it/s]
Loading weights:  37%|███▋      | 265/723 [00:23<00:36, 12.72it/s]
Loading weights:  38%|███▊      | 273/723 [00:23<00:22, 20.21it/s]
Loading weights:  38%|███▊      | 276/723 [00:23<00:22, 19.50it/s]
Loading weights:  39%|███▊      | 279/723 [00:24<00:38, 11.44it/s]
Loading weights:  40%|███▉      | 287/723 [00:24<00:24, 17.61it/s]
Loading weights:  40%|████      | 290/723 [00:24<00:24, 17.85it/s]
Loading weights:  41%|████      | 293/723 [00:25<00:39, 10.97it/s]
Loading weights:  42%|████▏     | 301/723 [00:25<00:25, 16.34it/s]
Loading weights:  42%|████▏     | 304/723 [00:25<00:25, 16.75it/s]
Loading weights:  42%|████▏     | 307/723 [00:25<00:36, 11.34it/s]
Loading weights:  43%|████▎     | 310/723 [00:26<00:33, 12.37it/s]
Loading weights:  43%|████▎     | 312/723 [00:26<00:38, 10.63it/s]
Loading weights:  44%|████▎     | 316/723 [00:26<00:28, 14.24it/s]
Loading weights:  44%|████▍     | 319/723 [00:26<00:26, 15.09it/s]
Loading weights:  45%|████▌     | 326/723 [00:26<00:17, 22.52it/s]
Loading weights:  46%|████▌     | 329/723 [00:27<00:19, 20.46it/s]
Loading weights:  46%|████▌     | 332/723 [00:27<00:29, 13.42it/s]
Loading weights:  47%|████▋     | 341/723 [00:27<00:18, 21.13it/s]
Loading weights:  48%|████▊     | 344/723 [00:27<00:20, 18.94it/s]
Loading weights:  48%|████▊     | 347/723 [00:28<00:23, 16.20it/s]
Loading weights:  49%|████▉     | 354/723 [00:28<00:15, 23.81it/s]
Loading weights:  50%|████▉     | 358/723 [00:28<00:17, 21.13it/s]
Loading weights:  50%|████▉     | 361/723 [00:28<00:20, 17.89it/s]
Loading weights:  50%|█████     | 364/723 [00:29<00:22, 15.94it/s]
Loading weights:  51%|█████     | 368/723 [00:29<00:18, 19.48it/s]
Loading weights:  51%|█████▏    | 371/723 [00:29<00:19, 18.27it/s]
Loading weights:  52%|█████▏    | 379/723 [00:29<00:11, 28.88it/s]
Loading weights:  53%|█████▎    | 383/723 [00:29<00:12, 27.59it/s]
Loading weights:  54%|█████▎    | 387/723 [00:29<00:14, 23.49it/s]
Loading weights:  54%|█████▍    | 394/723 [00:30<00:10, 30.27it/s]
Loading weights:  55%|█████▌    | 398/723 [00:30<00:12, 27.04it/s]
Loading weights:  56%|█████▌    | 404/723 [00:30<00:09, 33.37it/s]
Loading weights:  56%|█████▋    | 408/723 [00:30<00:09, 31.83it/s]
Loading weights:  57%|█████▋    | 412/723 [00:30<00:12, 25.44it/s]
Loading weights:  58%|█████▊    | 416/723 [00:30<00:11, 26.81it/s]
Loading weights:  58%|█████▊    | 420/723 [00:30<00:10, 27.89it/s]
Loading weights:  59%|█████▉    | 425/723 [00:31<00:09, 31.67it/s]
Loading weights:  62%|██████▏   | 447/723 [00:31<00:03, 74.62it/s]
Loading weights:  64%|██████▍   | 466/723 [00:31<00:02, 101.67it/s]
Loading weights:  69%|██████▉   | 501/723 [00:31<00:01, 165.76it/s]
Loading weights:  73%|███████▎  | 530/723 [00:31<00:00, 196.44it/s]
Loading weights:  77%|███████▋  | 554/723 [00:31<00:00, 206.88it/s]
Loading weights:  81%|████████▏ | 588/723 [00:31<00:00, 237.30it/s]
Loading weights:  86%|████████▋ | 624/723 [00:31<00:00, 268.05it/s]
Loading weights:  95%|█████████▍| 684/723 [00:31<00:00, 359.83it/s]
Loading weights: 100%|██████████| 723/723 [00:31<00:00, 22.59it/s] 
Unsloth: compiling each transformer block as one region (Qwen3_5DecoderLayer).
Unsloth: Explicit target_modules are constrained by the finetune_(vision|language|attention|mlp) filters; adapters attach only where both select.
Unsloth: reducing dataset_num_proc 8 -> 2 to fit free memory (~1GB per worker). Set UNSLOTH_DATASET_NUM_PROC to override.
Unsloth: transformers renamed `warmup_ratio` to `warmup_steps`. Forwarding your value to `warmup_steps` - update your code when convenient. If you also passed `warmup_steps` as 0.1, that is its default here and cannot be distinguished from leaving it unset, so `warmup_ratio` was used; drop `warmup_ratio` to keep it.
`causal_conv1d_fn` is falling back to its reference PyTorch implementation because `causal_conv1d` is not installed. This is correct but much slower; install `causal_conv1d` for the optimized kernel.

Unsloth: Packing train dataset (num_proc=2):   0%|          | 0/51019 [00:00<?, ? examples/s]
Unsloth: Packing train dataset (num_proc=2):   2%|▏         | 1000/51019 [00:00<00:08, 5882.62 examples/s]
Unsloth: Packing train dataset (num_proc=2):  37%|███▋      | 19000/51019 [00:00<00:00, 79229.56 examples/s]
Unsloth: Packing train dataset (num_proc=2):  76%|███████▋  | 39000/51019 [00:00<00:00, 117243.89 examples/s]
Unsloth: Packing train dataset (num_proc=2): 100%|██████████| 51019/51019 [00:00<00:00, 91286.28 examples/s] 

Unsloth: Packing eval dataset (num_proc=2):   0%|          | 0/2484 [00:00<?, ? examples/s]
Unsloth: Packing eval dataset (num_proc=2):  50%|█████     | 1242/2484 [00:00<00:00, 9528.22 examples/s]
Unsloth: Packing eval dataset (num_proc=2): 100%|██████████| 2484/2484 [00:00<00:00, 9453.59 examples/s]
🦥 Unsloth: Packing enabled - training is >2x faster and uses less VRAM!
The tokenizer has new PAD/BOS/EOS tokens that differ from the model config and generation config. The model config and generation config were aligned accordingly, being updated with the tokenizer's values. Updated tokens: {'eos_token_id': 248046}.
==((====))==  Unsloth - 2x faster free finetuning | Num GPUs used = 1
   \\   /|    Num examples = 18,122 | Num Epochs = 5 | Total steps = 5,665
O^O/ \_/ \    Batch size per device = 2 | Gradient accumulation steps = 8
\        /    Data Parallel GPUs = 1 | Total batch size (2 x 8 x 1) = 16
 "-____-"     Trainable parameters = 21,233,664 of 4,560,499,200 (0.47% trained)

  0%|          | 0/5665 [00:00<?, ?it/s]Unsloth: Will smartly offload gradients to save VRAM!
Unsloth: gradient checkpointing keeps 0 of 32 decoder layers' activations instead of recomputing them, using 0.00 GB of a 0.46 GB budget taken from free VRAM; shorter batches keep more. Cap it with UNSLOTH_GC_KEEP_MAX_GB = N (GB, or N% of the card), or recompute every layer with UNSLOTH_GC_KEEP_LAYERS = 0.
Unsloth: Double buffering enabled (parallel H2D + compute) for backward pass.

  0%|          | 1/5665 [01:43<162:29:42, 103.28s/it]
  0%|          | 25/5665 [09:59<32:23:13, 20.67s/it]
                                                    
{'loss': '2.67', 'grad_norm': '1.381', 'learning_rate': '1.268e-05', 'epoch': '0.02207'}

  0%|          | 25/5665 [09:59<32:23:13, 20.67s/it]
  1%|          | 49/5665 [18:08<31:36:28, 20.26s/it]
  1%|          | 50/5665 [18:29<31:42:28, 20.33s/it]
                                                    
{'loss': '1.883', 'grad_norm': '1.076', 'learning_rate': '2.588e-05', 'epoch': '0.04415'}

  1%|          | 50/5665 [18:29<31:42:28, 20.33s/it]
  1%|▏         | 74/5665 [26:36<31:50:56, 20.51s/it]
  1%|▏         | 75/5665 [26:57<31:52:58, 20.53s/it]
                                                    
{'loss': '1.06', 'grad_norm': '0.5454', 'learning_rate': '3.908e-05', 'epoch': '0.06622'}

  1%|▏         | 75/5665 [26:57<31:52:58, 20.53s/it]
  2%|▏         | 99/5665 [35:07<31:36:39, 20.45s/it]
  2%|▏         | 100/5665 [35:28<31:40:22, 20.49s/it]
                                                     
{'loss': '0.9103', 'grad_norm': '0.5132', 'learning_rate': '5.229e-05', 'epoch': '0.08829'}

  2%|▏         | 100/5665 [35:28<31:40:22, 20.49s/it]
  2%|▏         | 124/5665 [43:53<31:56:25, 20.75s/it]
  2%|▏         | 125/5665 [44:14<31:57:31, 20.77s/it]
                                                     
{'loss': '0.8495', 'grad_norm': '0.4907', 'learning_rate': '6.549e-05', 'epoch': '0.1104'}

  2%|▏         | 125/5665 [44:15<31:57:31, 20.77s/it]
  3%|▎         | 149/5665 [52:26<31:30:31, 20.56s/it]
  3%|▎         | 150/5665 [52:46<31:23:38, 20.49s/it]
                                                     
{'loss': '0.7851', 'grad_norm': '0.5555', 'learning_rate': '7.87e-05', 'epoch': '0.1324'}

  3%|▎         | 150/5665 [52:46<31:23:38, 20.49s/it]
  3%|▎         | 174/5665 [1:00:55<30:53:07, 20.25s/it]
  3%|▎         | 175/5665 [1:01:15<30:56:28, 20.29s/it]
                                                       
{'loss': '0.7838', 'grad_norm': '0.6155', 'learning_rate': '9.19e-05', 'epoch': '0.1545'}

  3%|▎         | 175/5665 [1:01:15<30:56:28, 20.29s/it]
  4%|▎         | 199/5665 [1:09:26<30:49:39, 20.30s/it]
  4%|▎         | 200/5665 [1:09:46<30:48:49, 20.30s/it]
                                                       
{'loss': '0.738', 'grad_norm': '0.5532', 'learning_rate': '0.0001051', 'epoch': '0.1766'}

  4%|▎         | 200/5665 [1:09:47<30:48:49, 20.30s/it]
  4%|▍         | 224/5665 [1:17:53<30:39:08, 20.28s/it]
  4%|▍         | 225/5665 [1:18:13<30:41:04, 20.31s/it]
                                                       
{'loss': '0.7517', 'grad_norm': '0.5496', 'learning_rate': '0.0001183', 'epoch': '0.1987'}

  4%|▍         | 225/5665 [1:18:13<30:41:04, 20.31s/it]
  4%|▍         | 249/5665 [1:26:22<30:49:02, 20.48s/it]
  4%|▍         | 250/5665 [1:26:42<30:45:19, 20.45s/it]
                                                       
{'loss': '0.7428', 'grad_norm': '0.4643', 'learning_rate': '0.0001315', 'epoch': '0.2207'}

  4%|▍         | 250/5665 [1:26:43<30:45:19, 20.45s/it]
  5%|▍         | 274/5665 [1:34:49<30:11:30, 20.16s/it]
  5%|▍         | 275/5665 [1:35:09<30:17:47, 20.24s/it]
                                                       
{'loss': '0.731', 'grad_norm': '0.5192', 'learning_rate': '0.0001447', 'epoch': '0.2428'}

  5%|▍         | 275/5665 [1:35:09<30:17:47, 20.24s/it]
  5%|▌         | 299/5665 [1:43:16<30:03:18, 20.16s/it]
  5%|▌         | 300/5665 [1:43:36<30:04:07, 20.18s/it]
                                                       
{'loss': '0.7097', 'grad_norm': '0.4587', 'learning_rate': '0.00015', 'epoch': '0.2649'}

  5%|▌         | 300/5665 [1:43:37<30:04:07, 20.18s/it]
  6%|▌         | 324/5665 [1:51:55<30:17:47, 20.42s/it]
  6%|▌         | 325/5665 [1:52:16<30:15:26, 20.40s/it]
                                                       
{'loss': '0.6848', 'grad_norm': '0.4744', 'learning_rate': '0.00015', 'epoch': '0.2869'}

  6%|▌         | 325/5665 [1:52:16<30:15:26, 20.40s/it]
  6%|▌         | 349/5665 [2:00:22<29:36:22, 20.05s/it]
  6%|▌         | 350/5665 [2:00:42<29:45:08, 20.15s/it]
                                                       
{'loss': '0.6787', 'grad_norm': '0.4473', 'learning_rate': '0.0001499', 'epoch': '0.309'}

  6%|▌         | 350/5665 [2:00:43<29:45:08, 20.15s/it]
  7%|▋         | 374/5665 [2:08:52<30:06:06, 20.48s/it]
  7%|▋         | 375/5665 [2:09:13<30:19:43, 20.64s/it]
                                                       
{'loss': '0.6897', 'grad_norm': '0.4416', 'learning_rate': '0.0001499', 'epoch': '0.3311'}

  7%|▋         | 375/5665 [2:09:13<30:19:43, 20.64s/it]
  7%|▋         | 399/5665 [2:37:20<94:35:29, 64.67s/it] 
  7%|▋         | 400/5665 [2:37:55<81:27:28, 55.70s/it]
                                                       
{'loss': '0.6792', 'grad_norm': '0.4351', 'learning_rate': '0.0001498', 'epoch': '0.3532'}

  7%|▋         | 400/5665 [2:37:55<81:27:28, 55.70s/it]
  7%|▋         | 424/5665 [3:10:04<102:02:26, 70.09s/it]
  8%|▊         | 425/5665 [3:10:24<80:26:44, 55.27s/it] 
                                                       
{'loss': '0.6797', 'grad_norm': '0.4375', 'learning_rate': '0.0001497', 'epoch': '0.3752'}

  8%|▊         | 425/5665 [3:10:25<80:26:44, 55.27s/it]
  8%|▊         | 449/5665 [3:18:43<30:18:09, 20.91s/it]
  8%|▊         | 450/5665 [3:19:04<30:09:15, 20.82s/it]
                                                       
{'loss': '0.679', 'grad_norm': '0.4111', 'learning_rate': '0.0001497', 'epoch': '0.3973'}

  8%|▊         | 450/5665 [3:19:04<30:09:15, 20.82s/it]
  8%|▊         | 474/5665 [3:32:06<78:44:12, 54.60s/it]
  8%|▊         | 475/5665 [3:34:08<107:51:12, 74.81s/it]
                                                        
{'loss': '0.6581', 'grad_norm': '0.4342', 'learning_rate': '0.0001495', 'epoch': '0.4194'}

  8%|▊         | 475/5665 [3:34:18<107:51:12, 74.81s/it]
  9%|▉         | 499/5665 [4:04:44<34:09:30, 23.80s/it]
  9%|▉         | 500/5665 [4:05:07<33:48:26, 23.56s/it]
                                                       
{'loss': '0.6612', 'grad_norm': '0.4496', 'learning_rate': '0.0001494', 'epoch': '0.4415'}

  9%|▉         | 500/5665 [4:05:07<33:48:26, 23.56s/it]
  9%|▉         | 524/5665 [4:14:19<32:42:16, 22.90s/it]
  9%|▉         | 525/5665 [4:14:42<32:44:21, 22.93s/it]
                                                       
{'loss': '0.6613', 'grad_norm': '0.4164', 'learning_rate': '0.0001493', 'epoch': '0.4635'}

  9%|▉         | 525/5665 [4:14:42<32:44:21, 22.93s/it]
 10%|▉         | 549/5665 [4:23:49<32:35:54, 22.94s/it]
 10%|▉         | 550/5665 [4:24:12<32:23:45, 22.80s/it]
                                                       
{'loss': '0.6705', 'grad_norm': '0.4121', 'learning_rate': '0.0001491', 'epoch': '0.4856'}

 10%|▉         | 550/5665 [4:24:12<32:23:45, 22.80s/it]
 10%|█         | 574/5665 [4:33:19<31:58:47, 22.61s/it]
 10%|█         | 575/5665 [4:33:42<31:56:29, 22.59s/it]
                                                       
{'loss': '0.6405', 'grad_norm': '0.3933', 'learning_rate': '0.0001489', 'epoch': '0.5077'}

 10%|█         | 575/5665 [4:33:42<31:56:29, 22.59s/it]
 11%|█         | 599/5665 [4:42:30<29:48:14, 21.18s/it]
 11%|█         | 600/5665 [4:42:51<29:45:59, 21.16s/it]
                                                       
{'loss': '0.6547', 'grad_norm': '0.3801', 'learning_rate': '0.0001487', 'epoch': '0.5297'}

 11%|█         | 600/5665 [4:42:52<29:45:59, 21.16s/it]
 11%|█         | 624/5665 [4:51:13<29:26:11, 21.02s/it]
 11%|█         | 625/5665 [4:51:34<29:25:07, 21.01s/it]
                                                       
{'loss': '0.655', 'grad_norm': '0.4067', 'learning_rate': '0.0001485', 'epoch': '0.5518'}

 11%|█         | 625/5665 [4:51:35<29:25:07, 21.01s/it]
 11%|█▏        | 649/5665 [4:59:55<28:53:22, 20.73s/it]
 11%|█▏        | 650/5665 [5:00:17<29:00:15, 20.82s/it]
                                                       
{'loss': '0.6484', 'grad_norm': '0.3464', 'learning_rate': '0.0001483', 'epoch': '0.5739'}

 11%|█▏        | 650/5665 [5:00:17<29:00:15, 20.82s/it]
 12%|█▏        | 674/5665 [5:08:38<28:57:41, 20.89s/it]
 12%|█▏        | 675/5665 [5:08:59<28:51:39, 20.82s/it]
                                                       
{'loss': '0.6548', 'grad_norm': '0.3228', 'learning_rate': '0.0001481', 'epoch': '0.596'}

 12%|█▏        | 675/5665 [5:08:59<28:51:39, 20.82s/it]
 12%|█▏        | 699/5665 [5:17:19<29:03:34, 21.07s/it]
 12%|█▏        | 700/5665 [5:17:41<29:17:08, 21.23s/it]
                                                       
{'loss': '0.6339', 'grad_norm': '0.3545', 'learning_rate': '0.0001478', 'epoch': '0.618'}

 12%|█▏        | 700/5665 [5:17:41<29:17:08, 21.23s/it]
 13%|█▎        | 724/5665 [5:56:04<201:59:02, 147.16s/it]
 13%|█▎        | 725/5665 [5:57:39<180:25:57, 131.49s/it]
                                                         
{'loss': '0.6404', 'grad_norm': '0.3553', 'learning_rate': '0.0001475', 'epoch': '0.6401'}

 13%|█▎        | 725/5665 [5:57:42<180:25:57, 131.49s/it]
 13%|█▎        | 749/5665 [6:44:14<149:05:35, 109.18s/it]
 13%|█▎        | 750/5665 [6:46:35<162:06:01, 118.73s/it]
                                                         
{'loss': '0.6363', 'grad_norm': '0.3501', 'learning_rate': '0.0001473', 'epoch': '0.6622'}

 13%|█▎        | 750/5665 [6:46:35<162:06:01, 118.73s/it]
 14%|█▎        | 774/5665 [7:01:58<31:22:29, 23.09s/it]
 14%|█▎        | 775/5665 [7:02:21<31:16:42, 23.03s/it]
                                                       
{'loss': '0.6139', 'grad_norm': '0.3748', 'learning_rate': '0.000147', 'epoch': '0.6843'}

 14%|█▎        | 775/5665 [7:02:21<31:16:42, 23.03s/it]
 14%|█▍        | 799/5665 [7:11:41<31:24:49, 23.24s/it]
 14%|█▍        | 800/5665 [7:12:03<31:05:32, 23.01s/it]
                                                       
{'loss': '0.6322', 'grad_norm': '0.3403', 'learning_rate': '0.0001466', 'epoch': '0.7063'}

 14%|█▍        | 800/5665 [7:12:04<31:05:32, 23.01s/it]
 15%|█▍        | 824/5665 [7:21:21<31:13:39, 23.22s/it]
 15%|█▍        | 825/5665 [7:21:44<31:20:43, 23.31s/it]
                                                       
{'loss': '0.594', 'grad_norm': '0.363', 'learning_rate': '0.0001463', 'epoch': '0.7284'}

 15%|█▍        | 825/5665 [7:21:45<31:20:43, 23.31s/it]
 15%|█▍        | 849/5665 [7:30:34<28:14:36, 21.11s/it]
 15%|█▌        | 850/5665 [7:30:55<28:08:31, 21.04s/it]
                                                       
{'loss': '0.6147', 'grad_norm': '0.3828', 'learning_rate': '0.000146', 'epoch': '0.7505'}

 15%|█▌        | 850/5665 [7:30:55<28:08:31, 21.04s/it]
 15%|█▌        | 874/5665 [7:39:13<27:36:46, 20.75s/it]
 15%|█▌        | 875/5665 [7:39:33<27:35:42, 20.74s/it]
                                                       
{'loss': '0.6151', 'grad_norm': '0.358', 'learning_rate': '0.0001456', 'epoch': '0.7725'}

 15%|█▌        | 875/5665 [7:39:34<27:35:42, 20.74s/it]
 16%|█▌        | 899/5665 [7:47:53<27:38:53, 20.88s/it]
 16%|█▌        | 900/5665 [7:48:14<27:31:12, 20.79s/it]
                                                       
{'loss': '0.6103', 'grad_norm': '0.3673', 'learning_rate': '0.0001452', 'epoch': '0.7946'}

 16%|█▌        | 900/5665 [7:48:14<27:31:12, 20.79s/it]
 16%|█▋        | 924/5665 [8:12:22<154:00:31, 116.94s/it]
 16%|█▋        | 925/5665 [8:14:26<156:39:17, 118.98s/it]
                                                         
{'loss': '0.6332', 'grad_norm': '0.3472', 'learning_rate': '0.0001448', 'epoch': '0.8167'}

 16%|█▋        | 925/5665 [8:14:26<156:39:17, 118.98s/it]
 17%|█▋        | 949/5665 [9:07:12<70:59:28, 54.19s/it]
 17%|█▋        | 950/5665 [9:07:34<58:06:22, 44.37s/it]
                                                       
{'loss': '0.5827', 'grad_norm': '0.3294', 'learning_rate': '0.0001444', 'epoch': '0.8388'}

 17%|█▋        | 950/5665 [9:07:34<58:06:22, 44.37s/it]
 17%|█▋        | 974/5665 [9:16:16<28:40:36, 22.01s/it]
 17%|█▋        | 975/5665 [9:16:38<28:36:28, 21.96s/it]
                                                       
{'loss': '0.6012', 'grad_norm': '0.3843', 'learning_rate': '0.000144', 'epoch': '0.8608'}

 17%|█▋        | 975/5665 [9:16:38<28:36:28, 21.96s/it]
 18%|█▊        | 999/5665 [9:25:48<30:03:51, 23.20s/it]
 18%|█▊        | 1000/5665 [9:26:10<29:55:00, 23.09s/it]
                                                        
{'loss': '0.602', 'grad_norm': '0.3964', 'learning_rate': '0.0001436', 'epoch': '0.8829'}

 18%|█▊        | 1000/5665 [9:26:11<29:55:00, 23.09s/it]
 18%|█▊        | 1024/5665 [9:35:15<29:09:54, 22.62s/it]
 18%|█▊        | 1025/5665 [9:35:38<29:11:52, 22.65s/it]
                                                        
{'loss': '0.5892', 'grad_norm': '0.4096', 'learning_rate': '0.0001431', 'epoch': '0.905'}

 18%|█▊        | 1025/5665 [9:35:39<29:11:52, 22.65s/it]
 19%|█▊        | 1049/5665 [9:44:45<28:26:38, 22.18s/it]
 19%|█▊        | 1050/5665 [9:45:06<28:16:19, 22.05s/it]
                                                        
{'loss': '0.6199', 'grad_norm': '0.3617', 'learning_rate': '0.0001426', 'epoch': '0.927'}

 19%|█▊        | 1050/5665 [9:45:07<28:16:19, 22.05s/it]
 19%|█▉        | 1074/5665 [9:53:48<27:39:32, 21.69s/it]
 19%|█▉        | 1075/5665 [9:54:10<27:41:12, 21.72s/it]
                                                        
{'loss': '0.5924', 'grad_norm': '0.362', 'learning_rate': '0.0001422', 'epoch': '0.9491'}

 19%|█▉        | 1075/5665 [9:54:10<27:41:12, 21.72s/it]
 19%|█▉        | 1099/5665 [10:02:48<27:08:38, 21.40s/it]
 19%|█▉        | 1100/5665 [10:03:09<27:08:47, 21.41s/it]
                                                         
{'loss': '0.6084', 'grad_norm': '0.3775', 'learning_rate': '0.0001417', 'epoch': '0.9712'}

 19%|█▉        | 1100/5665 [10:03:10<27:08:47, 21.41s/it]
 20%|█▉        | 1124/5665 [10:12:03<28:39:44, 22.72s/it]
 20%|█▉        | 1125/5665 [10:12:26<28:31:55, 22.62s/it]
                                                         
{'loss': '0.5934', 'grad_norm': '0.348', 'learning_rate': '0.0001412', 'epoch': '0.9933'}

 20%|█▉        | 1125/5665 [10:12:26<28:31:55, 22.62s/it]
 20%|██        | 1133/5665 [10:15:18<25:07:22, 19.96s/it]

  0%|          | 0/297 [00:00<?, ?it/s][A

  1%|          | 2/297 [00:00<02:05,  2.35it/s][A

  1%|          | 3/297 [00:01<03:00,  1.63it/s][A

  1%|▏         | 4/297 [00:02<03:28,  1.40it/s][A

  2%|▏         | 5/297 [00:03<03:44,  1.30it/s][A

  2%|▏         | 6/297 [00:04<03:53,  1.25it/s][A

  2%|▏         | 7/297 [00:05<03:58,  1.22it/s][A

  3%|▎         | 8/297 [00:06<04:01,  1.20it/s][A

  3%|▎         | 9/297 [00:06<04:03,  1.18it/s][A

  3%|▎         | 10/297 [00:07<04:04,  1.17it/s][A

  4%|▎         | 11/297 [00:08<04:05,  1.16it/s][A

  4%|▍         | 12/297 [00:09<04:06,  1.16it/s][A

  4%|▍         | 13/297 [00:10<04:06,  1.15it/s][A

  5%|▍         | 14/297 [00:11<04:06,  1.15it/s][A

  5%|▌         | 15/297 [00:12<04:06,  1.14it/s][A

  5%|▌         | 16/297 [00:13<04:06,  1.14it/s][A

  6%|▌         | 17/297 [00:13<04:06,  1.14it/s][A

  6%|▌         | 18/297 [00:14<04:06,  1.13it/s][A

  6%|▋         | 19/297 [00:15<04:07,  1.12it/s][A

  7%|▋         | 20/297 [00:16<04:07,  1.12it/s][A

  7%|▋         | 21/297 [00:17<04:07,  1.12it/s][A

  7%|▋         | 22/297 [00:18<04:06,  1.12it/s][A

  8%|▊         | 23/297 [00:20<04:59,  1.09s/it][A

  8%|▊         | 24/297 [00:22<06:49,  1.50s/it][A

  8%|▊         | 25/297 [00:24<06:59,  1.54s/it][A

  9%|▉         | 26/297 [00:25<07:05,  1.57s/it][A

  9%|▉         | 27/297 [00:27<07:10,  1.59s/it][A

  9%|▉         | 28/297 [00:29<07:14,  1.62s/it][A

 10%|▉         | 29/297 [00:30<07:17,  1.63s/it][A

 10%|█         | 30/297 [00:32<07:20,  1.65s/it][A

 10%|█         | 31/297 [00:34<07:21,  1.66s/it][A

 11%|█         | 32/297 [00:36<07:49,  1.77s/it][A

 11%|█         | 33/297 [00:37<07:40,  1.74s/it][A

 11%|█▏        | 34/297 [00:39<08:04,  1.84s/it][A

 12%|█▏        | 35/297 [00:42<08:24,  1.93s/it][A

 12%|█▏        | 36/297 [00:43<08:00,  1.84s/it][A

 12%|█▏        | 37/297 [00:45<07:39,  1.77s/it][A

 13%|█▎        | 38/297 [00:46<07:24,  1.72s/it][A

 13%|█▎        | 39/297 [00:48<07:12,  1.67s/it][A

 13%|█▎        | 40/297 [00:50<07:03,  1.65s/it][A

 14%|█▍        | 41/297 [00:51<06:51,  1.61s/it][A

 14%|█▍        | 42/297 [00:53<06:49,  1.61s/it][A

 14%|█▍        | 43/297 [00:54<06:56,  1.64s/it][A

 15%|█▍        | 44/297 [00:56<07:01,  1.67s/it][A

 15%|█▌        | 45/297 [00:59<08:06,  1.93s/it][A

 15%|█▌        | 46/297 [01:01<08:17,  1.98s/it][A

 16%|█▌        | 47/297 [01:02<07:53,  1.89s/it][A

 16%|█▌        | 48/297 [01:04<07:34,  1.82s/it][A

 16%|█▋        | 49/297 [01:06<07:22,  1.78s/it][A

 17%|█▋        | 50/297 [01:07<07:14,  1.76s/it][A

 17%|█▋        | 51/297 [01:09<07:08,  1.74s/it][A

 18%|█▊        | 52/297 [01:11<07:03,  1.73s/it][A

 18%|█▊        | 53/297 [01:13<07:03,  1.73s/it][A

 18%|█▊        | 54/297 [01:15<07:32,  1.86s/it][A

 19%|█▊        | 55/297 [01:17<07:56,  1.97s/it][A

 19%|█▉        | 56/297 [01:19<07:34,  1.89s/it][A

 19%|█▉        | 57/297 [01:21<07:37,  1.91s/it][A

 20%|█▉        | 58/297 [01:23<07:38,  1.92s/it][A

 20%|█▉        | 59/297 [01:24<07:23,  1.86s/it][A

 20%|██        | 60/297 [01:26<07:11,  1.82s/it][A

 21%|██        | 61/297 [01:28<07:04,  1.80s/it][A

 21%|██        | 62/297 [01:30<07:28,  1.91s/it][A

 21%|██        | 63/297 [01:32<07:08,  1.83s/it][A

 22%|██▏       | 64/297 [01:34<07:25,  1.91s/it][A

 22%|██▏       | 65/297 [01:35<07:08,  1.85s/it][A

 22%|██▏       | 66/297 [01:37<06:53,  1.79s/it][A

 23%|██▎       | 67/297 [01:39<07:11,  1.88s/it][A

 23%|██▎       | 68/297 [01:41<06:55,  1.82s/it][A

 23%|██▎       | 69/297 [01:42<06:40,  1.76s/it][A

 24%|██▎       | 70/297 [01:44<06:30,  1.72s/it][A

 24%|██▍       | 71/297 [01:46<06:22,  1.69s/it][A

 24%|██▍       | 72/297 [01:47<06:18,  1.68s/it][A

 25%|██▍       | 73/297 [01:49<06:09,  1.65s/it][A

 25%|██▍       | 74/297 [01:51<06:33,  1.77s/it][A

 25%|██▌       | 75/297 [01:53<06:25,  1.74s/it][A

 26%|██▌       | 76/297 [01:55<06:46,  1.84s/it][A

 26%|██▌       | 77/297 [01:57<06:59,  1.91s/it][A

 26%|██▋       | 78/297 [01:59<06:47,  1.86s/it][A

 27%|██▋       | 79/297 [02:00<06:32,  1.80s/it][A

 27%|██▋       | 80/297 [02:02<06:17,  1.74s/it][A

 27%|██▋       | 81/297 [02:04<06:17,  1.75s/it][A

 28%|██▊       | 82/297 [02:06<06:29,  1.81s/it][A

 28%|██▊       | 83/297 [02:08<06:40,  1.87s/it][A

 28%|██▊       | 84/297 [02:10<06:46,  1.91s/it][A

 29%|██▊       | 85/297 [02:12<06:50,  1.93s/it][A

 29%|██▉       | 86/297 [02:14<07:19,  2.08s/it][A

 29%|██▉       | 87/297 [02:16<07:09,  2.04s/it][A

 30%|██▉       | 88/297 [02:18<06:59,  2.01s/it][A

 30%|██▉       | 89/297 [02:20<06:59,  2.02s/it][A

 30%|███       | 90/297 [02:22<07:02,  2.04s/it][A

 31%|███       | 91/297 [02:24<06:55,  2.02s/it][A

 31%|███       | 92/297 [02:26<06:55,  2.02s/it][A

 31%|███▏      | 93/297 [02:28<06:51,  2.02s/it][A

 32%|███▏      | 94/297 [02:30<06:57,  2.06s/it][A

 32%|███▏      | 95/297 [02:33<07:22,  2.19s/it][A

 32%|███▏      | 96/297 [02:35<07:10,  2.14s/it][A

 33%|███▎      | 97/297 [02:37<07:23,  2.22s/it][A

 33%|███▎      | 98/297 [02:39<07:08,  2.15s/it][A

 33%|███▎      | 99/297 [02:41<07:14,  2.19s/it][A

 34%|███▎      | 100/297 [02:43<06:59,  2.13s/it][A

 34%|███▍      | 101/297 [02:46<07:18,  2.24s/it][A

 34%|███▍      | 102/297 [02:48<07:18,  2.25s/it][A

 35%|███▍      | 103/297 [02:50<07:20,  2.27s/it][A

 35%|███▌      | 104/297 [02:53<07:20,  2.28s/it][A

 35%|███▌      | 105/297 [02:55<06:51,  2.14s/it][A

 36%|███▌      | 106/297 [02:56<06:34,  2.06s/it][A

 36%|███▌      | 107/297 [02:58<06:20,  2.00s/it][A

 36%|███▋      | 108/297 [03:01<06:32,  2.08s/it][A

 37%|███▋      | 109/297 [03:02<06:18,  2.01s/it][A

 37%|███▋      | 110/297 [03:04<06:08,  1.97s/it][A

 37%|███▋      | 111/297 [03:07<06:23,  2.06s/it][A

 38%|███▊      | 112/297 [03:08<06:05,  1.97s/it][A

 38%|███▊      | 113/297 [03:10<05:51,  1.91s/it][A

 38%|███▊      | 114/297 [03:12<06:04,  1.99s/it][A

 39%|███▊      | 115/297 [03:14<05:50,  1.92s/it][A

 39%|███▉      | 116/297 [03:16<05:59,  1.98s/it][A

 39%|███▉      | 117/297 [03:18<05:49,  1.94s/it][A

 40%|███▉      | 118/297 [03:20<05:53,  1.97s/it][A

 40%|████      | 119/297 [03:22<06:16,  2.11s/it][A

 40%|████      | 120/297 [03:24<06:04,  2.06s/it][A

 41%|████      | 121/297 [03:26<05:58,  2.04s/it][A

 41%|████      | 122/297 [03:28<05:55,  2.03s/it][A

 41%|████▏     | 123/297 [03:31<06:10,  2.13s/it][A

 42%|████▏     | 124/297 [03:33<06:04,  2.11s/it][A

 42%|████▏     | 125/297 [03:35<05:50,  2.04s/it][A

 42%|████▏     | 126/297 [03:37<05:44,  2.01s/it][A

 43%|████▎     | 127/297 [03:39<05:40,  2.00s/it][A

 43%|████▎     | 128/297 [03:41<05:37,  2.00s/it][A

 43%|████▎     | 129/297 [03:43<05:47,  2.07s/it][A

 44%|████▍     | 130/297 [03:45<05:40,  2.04s/it][A

 44%|████▍     | 131/297 [03:47<06:00,  2.17s/it][A

 44%|████▍     | 132/297 [03:50<06:10,  2.25s/it][A

 45%|████▍     | 133/297 [03:52<05:54,  2.16s/it][A

 45%|████▌     | 134/297 [03:54<05:36,  2.07s/it][A

 45%|████▌     | 135/297 [03:55<05:21,  1.99s/it][A

 46%|████▌     | 136/297 [03:57<05:12,  1.94s/it][A

 46%|████▌     | 137/297 [03:59<05:07,  1.92s/it][A

 46%|████▋     | 138/297 [04:01<05:08,  1.94s/it][A

 47%|████▋     | 139/297 [04:03<05:21,  2.03s/it][A

 47%|████▋     | 140/297 [04:06<05:42,  2.18s/it][A

 47%|████▋     | 141/297 [04:08<05:25,  2.09s/it][A

 48%|████▊     | 142/297 [04:10<05:25,  2.10s/it][A

 48%|████▊     | 143/297 [04:12<05:26,  2.12s/it][A

 48%|████▊     | 144/297 [04:14<05:29,  2.15s/it][A

 49%|████▉     | 145/297 [04:17<05:38,  2.23s/it][A

 49%|████▉     | 146/297 [04:18<04:43,  1.88s/it][A

 49%|████▉     | 147/297 [04:19<04:00,  1.60s/it][A

 50%|████▉     | 148/297 [04:20<03:28,  1.40s/it][A

 50%|█████     | 149/297 [04:20<03:03,  1.24s/it][A

 51%|█████     | 150/297 [04:21<02:51,  1.16s/it][A

 51%|█████     | 151/297 [04:22<02:42,  1.11s/it][A

 51%|█████     | 152/297 [04:23<02:32,  1.05s/it][A

 52%|█████▏    | 153/297 [04:24<02:24,  1.00s/it][A

 52%|█████▏    | 154/297 [04:25<02:22,  1.01it/s][A

 52%|█████▏    | 155/297 [04:26<02:20,  1.01it/s][A

 53%|█████▎    | 156/297 [04:27<02:18,  1.02it/s][A

 53%|█████▎    | 157/297 [04:28<02:06,  1.11it/s][A

 53%|█████▎    | 158/297 [04:29<02:06,  1.10it/s][A

 54%|█████▎    | 159/297 [04:30<02:08,  1.07it/s][A

 54%|█████▍    | 160/297 [04:31<02:09,  1.06it/s][A

 54%|█████▍    | 161/297 [04:32<02:09,  1.05it/s][A

 55%|█████▍    | 162/297 [04:33<02:08,  1.05it/s][A

 55%|█████▍    | 163/297 [04:34<02:07,  1.05it/s][A

 55%|█████▌    | 164/297 [04:35<02:07,  1.05it/s][A

 56%|█████▌    | 165/297 [04:35<02:06,  1.05it/s][A

 56%|█████▌    | 166/297 [04:36<02:03,  1.06it/s][A

 56%|█████▌    | 167/297 [04:37<02:00,  1.08it/s][A

 57%|█████▋    | 168/297 [04:38<01:58,  1.09it/s][A

 57%|█████▋    | 169/297 [04:39<01:56,  1.10it/s][A

 57%|█████▋    | 170/297 [04:40<01:54,  1.10it/s][A

 58%|█████▊    | 171/297 [04:41<01:53,  1.11it/s][A

 58%|█████▊    | 172/297 [04:42<01:51,  1.12it/s][A

 58%|█████▊    | 173/297 [04:43<01:49,  1.13it/s][A

 59%|█████▊    | 174/297 [04:44<01:51,  1.11it/s][A

 59%|█████▉    | 175/297 [04:45<01:52,  1.09it/s][A

 59%|█████▉    | 176/297 [04:45<01:53,  1.07it/s][A

 60%|█████▉    | 177/297 [04:46<01:54,  1.05it/s][A

 60%|█████▉    | 178/297 [04:47<01:53,  1.05it/s][A

 60%|██████    | 179/297 [04:48<01:53,  1.04it/s][A

 61%|██████    | 180/297 [04:49<01:52,  1.04it/s][A

 61%|██████    | 181/297 [04:50<01:50,  1.05it/s][A

 61%|██████▏   | 182/297 [04:51<01:49,  1.05it/s][A

 62%|██████▏   | 183/297 [04:52<01:48,  1.05it/s][A

 62%|██████▏   | 184/297 [04:53<01:47,  1.05it/s][A

 62%|██████▏   | 185/297 [04:54<01:47,  1.04it/s][A

 63%|██████▎   | 186/297 [04:55<01:46,  1.04it/s][A

 63%|██████▎   | 187/297 [04:56<01:45,  1.04it/s][A

 63%|██████▎   | 188/297 [04:57<01:44,  1.04it/s][A

 64%|██████▎   | 189/297 [04:58<01:43,  1.05it/s][A

 64%|██████▍   | 190/297 [04:59<01:42,  1.04it/s][A

 64%|██████▍   | 191/297 [05:00<01:42,  1.04it/s][A

 65%|██████▍   | 192/297 [05:01<01:41,  1.04it/s][A

 65%|██████▍   | 193/297 [05:02<01:40,  1.04it/s][A

 65%|██████▌   | 194/297 [05:03<01:39,  1.03it/s][A

 66%|██████▌   | 195/297 [05:04<01:38,  1.03it/s][A

 66%|██████▌   | 196/297 [05:05<01:37,  1.03it/s][A

 66%|██████▋   | 197/297 [05:06<01:35,  1.04it/s][A

 67%|██████▋   | 198/297 [05:07<01:35,  1.04it/s][A

 67%|██████▋   | 199/297 [05:08<01:34,  1.04it/s][A

 67%|██████▋   | 200/297 [05:09<01:32,  1.05it/s][A

 68%|██████▊   | 201/297 [05:09<01:30,  1.06it/s][A

 68%|██████▊   | 202/297 [05:10<01:29,  1.06it/s][A

 68%|██████▊   | 203/297 [05:11<01:29,  1.05it/s][A

 69%|██████▊   | 204/297 [05:12<01:26,  1.08it/s][A

 69%|██████▉   | 205/297 [05:13<01:24,  1.08it/s][A

 69%|██████▉   | 206/297 [05:14<01:22,  1.10it/s][A

 70%|██████▉   | 207/297 [05:15<01:21,  1.11it/s][A

 70%|███████   | 208/297 [05:16<01:20,  1.11it/s][A

 70%|███████   | 209/297 [05:17<01:19,  1.10it/s][A

 71%|███████   | 210/297 [05:18<01:18,  1.11it/s][A

 71%|███████   | 211/297 [05:19<01:16,  1.12it/s][A

 71%|███████▏  | 212/297 [05:19<01:16,  1.12it/s][A

 72%|███████▏  | 213/297 [05:20<01:15,  1.12it/s][A

 72%|███████▏  | 214/297 [05:21<01:14,  1.12it/s][A

 72%|███████▏  | 215/297 [05:22<01:13,  1.12it/s][A

 73%|███████▎  | 216/297 [05:23<01:11,  1.13it/s][A

 73%|███████▎  | 217/297 [05:24<01:10,  1.14it/s][A

 73%|███████▎  | 218/297 [05:25<01:08,  1.15it/s][A

 74%|███████▎  | 219/297 [05:26<01:09,  1.12it/s][A

 74%|███████▍  | 220/297 [05:27<01:10,  1.10it/s][A

 74%|███████▍  | 221/297 [05:28<01:10,  1.08it/s][A

 75%|███████▍  | 222/297 [05:29<01:10,  1.06it/s][A

 75%|███████▌  | 223/297 [05:29<01:09,  1.06it/s][A

 75%|███████▌  | 224/297 [05:30<01:09,  1.05it/s][A

 76%|███████▌  | 225/297 [05:31<01:08,  1.06it/s][A

 76%|███████▌  | 226/297 [05:32<01:07,  1.05it/s][A

 76%|███████▋  | 227/297 [05:33<01:06,  1.05it/s][A

 77%|███████▋  | 228/297 [05:34<01:04,  1.06it/s][A

 77%|███████▋  | 229/297 [05:35<01:03,  1.07it/s][A

 77%|███████▋  | 230/297 [05:36<01:02,  1.08it/s][A

 78%|███████▊  | 231/297 [05:37<01:00,  1.10it/s][A

 78%|███████▊  | 232/297 [05:38<00:58,  1.11it/s][A

 78%|███████▊  | 233/297 [05:39<00:57,  1.12it/s][A

 79%|███████▉  | 234/297 [05:40<00:56,  1.12it/s][A

 79%|███████▉  | 235/297 [05:40<00:54,  1.13it/s][A

 79%|███████▉  | 236/297 [05:41<00:54,  1.12it/s][A

 80%|███████▉  | 237/297 [05:42<00:53,  1.12it/s][A

 80%|████████  | 238/297 [05:43<00:52,  1.13it/s][A

 80%|████████  | 239/297 [05:44<00:51,  1.13it/s][A

 81%|████████  | 240/297 [05:45<00:50,  1.13it/s][A

 81%|████████  | 241/297 [05:46<00:49,  1.13it/s][A

 81%|████████▏ | 242/297 [05:47<00:48,  1.14it/s][A

 82%|████████▏ | 243/297 [05:47<00:46,  1.15it/s][A

 82%|████████▏ | 244/297 [05:48<00:45,  1.16it/s][A

 82%|████████▏ | 245/297 [05:49<00:44,  1.17it/s][A

 83%|████████▎ | 246/297 [05:50<00:43,  1.17it/s][A

 83%|████████▎ | 247/297 [05:51<00:43,  1.15it/s][A

 84%|████████▎ | 248/297 [05:52<00:43,  1.14it/s][A

 84%|████████▍ | 249/297 [05:53<00:43,  1.11it/s][A

 84%|████████▍ | 250/297 [05:54<00:42,  1.10it/s][A

 85%|████████▍ | 251/297 [05:55<00:42,  1.09it/s][A

 85%|████████▍ | 252/297 [05:56<00:41,  1.08it/s][A

 85%|████████▌ | 253/297 [05:56<00:40,  1.08it/s][A

 86%|████████▌ | 254/297 [05:57<00:40,  1.07it/s][A

 86%|████████▌ | 255/297 [05:58<00:39,  1.07it/s][A

 86%|████████▌ | 256/297 [05:59<00:38,  1.07it/s][A

 87%|████████▋ | 257/297 [06:00<00:37,  1.07it/s][A

 87%|████████▋ | 258/297 [06:01<00:36,  1.07it/s][A

 87%|████████▋ | 259/297 [06:02<00:35,  1.07it/s][A

 88%|████████▊ | 260/297 [06:03<00:34,  1.07it/s][A

 88%|████████▊ | 261/297 [06:04<00:34,  1.06it/s][A

 88%|████████▊ | 262/297 [06:05<00:32,  1.07it/s][A

 89%|████████▊ | 263/297 [06:06<00:31,  1.06it/s][A

 89%|████████▉ | 264/297 [06:07<00:30,  1.07it/s][A

 89%|████████▉ | 265/297 [06:08<00:29,  1.07it/s][A

 90%|████████▉ | 266/297 [06:09<00:28,  1.08it/s][A

 90%|████████▉ | 267/297 [06:10<00:27,  1.10it/s][A

 90%|█████████ | 268/297 [06:10<00:26,  1.11it/s][A

 91%|█████████ | 269/297 [06:11<00:23,  1.20it/s][A

 91%|█████████ | 270/297 [06:12<00:23,  1.16it/s][A

 91%|█████████ | 271/297 [06:13<00:23,  1.12it/s][A

 92%|█████████▏| 272/297 [06:14<00:22,  1.09it/s][A

 92%|█████████▏| 273/297 [06:15<00:21,  1.10it/s][A

 92%|█████████▏| 274/297 [06:16<00:20,  1.10it/s][A

 93%|█████████▎| 275/297 [06:17<00:19,  1.12it/s][A

 93%|█████████▎| 276/297 [06:18<00:18,  1.11it/s][A

 93%|█████████▎| 277/297 [06:18<00:18,  1.10it/s][A

 94%|█████████▎| 278/297 [06:19<00:17,  1.09it/s][A

 94%|█████████▍| 279/297 [06:20<00:16,  1.07it/s][A

 94%|█████████▍| 280/297 [06:21<00:16,  1.06it/s][A

 95%|█████████▍| 281/297 [06:22<00:15,  1.06it/s][A

 95%|█████████▍| 282/297 [06:23<00:14,  1.05it/s][A

 95%|█████████▌| 283/297 [06:24<00:13,  1.05it/s][A

 96%|█████████▌| 284/297 [06:25<00:12,  1.08it/s][A

 96%|█████████▌| 285/297 [06:26<00:11,  1.09it/s][A

 96%|█████████▋| 286/297 [06:27<00:09,  1.12it/s][A

 97%|█████████▋| 287/297 [06:28<00:09,  1.09it/s][A

 97%|█████████▋| 288/297 [06:29<00:08,  1.07it/s][A

 97%|█████████▋| 289/297 [06:30<00:07,  1.07it/s][A

 98%|█████████▊| 290/297 [06:31<00:06,  1.08it/s][A

 98%|█████████▊| 291/297 [06:31<00:05,  1.09it/s][A

 98%|█████████▊| 292/297 [06:32<00:04,  1.11it/s][A

 99%|█████████▊| 293/297 [06:33<00:03,  1.09it/s][A

 99%|█████████▉| 294/297 [06:34<00:02,  1.07it/s][A

 99%|█████████▉| 295/297 [06:35<00:01,  1.07it/s][A

100%|█████████▉| 296/297 [06:36<00:00,  1.07it/s][A

100%|██████████| 297/297 [06:37<00:00,  1.17it/s][A
                                                         

                                                 
[A{'eval_loss': '0.4958', 'eval_runtime': '417', 'eval_samples_per_second': '1.424', 'eval_steps_per_second': '0.712', 'epoch': '1'}

 20%|██        | 1133/5665 [10:22:15<25:07:22, 19.96s/it]

100%|██████████| 297/297 [06:37<00:00,  1.17it/s][A

                                                 [AUnsloth: Restored added_tokens_decoder metadata in /mnt/d/Prep404/Prep404_Datasets/Books/ai_models/prep404_qwen35_4b_socratic_lora/checkpoint-1133/tokenizer_config.json.

 20%|██        | 1134/5665 [10:23:10<195:48:52, 155.58s/it]
 20%|██        | 1148/5665 [10:51:25<164:41:23, 131.26s/it]🦥 Unsloth: Will patch your computer to enable 2x faster free finetuning.
W1211 12:49:56.311000 450 torch/utils/_pytree.py:630] <enum 'KernelPreference'> is an Enum subclass and is now natively supported by torch.compile as an opaque value type. Calling register_constant() on Enum subclasses is deprecated and will be an error in a future release.
W1211 12:49:56.397000 450 torch/utils/_pytree.py:630] <enum 'ScaleCalculationMode'> is an Enum subclass and is now natively supported by torch.compile as an opaque value type. Calling register_constant() on Enum subclasses is deprecated and will be an error in a future release.
Unsloth: xformers does not load with torch 2.14.1+cu130, using PyTorch attention (UNSLOTH_ENABLE_LOGGING=1 for the fix).
🦥 Unsloth Zoo will now patch everything to make training faster!
[4060-QLoRA] GPU=NVIDIA GeForce RTX 4060 Laptop GPU | VRAM=8.0 GB (free=6.93 GB) | preset=qwen35 | model=unsloth/Qwen3.5-4B | epochs=2
==((====))==  Unsloth 2026.12.4: Fast Qwen3_5 patching. Transformers: 5.17.0.
   \\   /|    NVIDIA GeForce RTX 4060 Laptop GPU. Num GPUs = 1. Max memory: 7.996 GB. Platform: Linux.
O^O/ \_/ \    Torch: 2.14.1+cu130. CUDA: 8.9. CUDA Toolkit: 13.0. Triton: 3.8.0
\        /    Bfloat16 = TRUE. FA [Xformers = None. FA2 = False]
 "-____-"     Free license: http://github.com/unslothai/unsloth
Unsloth: Fast downloading is enabled - ignore downloading bars which are red colored!

Loading weights:   0%|          | 0/723 [00:00<?, ?it/s]
Loading weights:   0%|          | 1/723 [00:01<14:37,  1.22s/it]
Loading weights:   1%|          | 8/723 [00:01<01:38,  7.28it/s]
Loading weights:   2%|▏         | 12/723 [00:01<01:07, 10.60it/s]
Loading weights:   2%|▏         | 15/723 [00:01<00:59, 11.91it/s]
Loading weights:   3%|▎         | 22/723 [00:01<00:34, 20.34it/s]
Loading weights:   4%|▎         | 26/723 [00:02<00:32, 21.24it/s]
Loading weights:   4%|▍         | 30/723 [00:02<00:33, 20.65it/s]
Loading weights:   5%|▍         | 36/723 [00:02<00:26, 25.60it/s]
Loading weights:   6%|▌         | 40/723 [00:02<00:31, 21.79it/s]
Loading weights:   6%|▌         | 43/723 [00:02<00:34, 19.59it/s]
Loading weights:   6%|▋         | 46/723 [00:03<00:43, 15.61it/s]
Loading weights:   7%|▋         | 49/723 [00:03<00:37, 17.81it/s]
Loading weights:   7%|▋         | 52/723 [00:03<00:34, 19.39it/s]
Loading weights:   8%|▊         | 55/723 [00:03<00:32, 20.28it/s]
Loading weights:   8%|▊         | 61/723 [00:03<00:25, 26.17it/s]
Loading weights:   9%|▉         | 65/723 [00:03<00:26, 24.99it/s]
Loading weights:   9%|▉         | 68/723 [00:05<01:48,  6.01it/s]
Loading weights:  10%|█         | 75/723 [00:05<01:08,  9.51it/s]
Loading weights:  11%|█         | 79/723 [00:06<01:01, 10.40it/s]
Loading weights:  11%|█▏        | 82/723 [00:06<00:55, 11.55it/s]
Loading weights:  12%|█▏        | 90/723 [00:06<00:33, 18.68it/s]
Loading weights:  13%|█▎        | 94/723 [00:06<00:31, 19.94it/s]
Loading weights:  14%|█▎        | 98/723 [00:06<00:28, 21.82it/s]
Loading weights:  14%|█▍        | 102/723 [00:06<00:26, 23.88it/s]
Loading weights:  15%|█▍        | 107/723 [00:06<00:21, 28.02it/s]
Loading weights:  16%|█▌        | 117/723 [00:06<00:16, 37.42it/s]
Loading weights:  17%|█▋        | 122/723 [00:07<00:22, 26.36it/s]
Loading weights:  18%|█▊        | 128/723 [00:07<00:20, 29.05it/s]
Loading weights:  18%|█▊        | 132/723 [00:07<00:22, 25.94it/s]
Loading weights:  19%|█▉        | 136/723 [00:08<00:32, 18.08it/s]
Loading weights:  19%|█▉        | 140/723 [00:08<00:34, 16.98it/s]
Loading weights:  20%|█▉        | 143/723 [00:09<00:53, 10.78it/s]
Loading weights:  20%|██        | 145/723 [00:09<00:59,  9.72it/s]
Loading weights:  20%|██        | 147/723 [00:10<01:45,  5.45it/s]
Loading weights:  20%|██        | 148/723 [00:11<02:43,  3.52it/s]
Loading weights:  21%|██        | 151/723 [00:12<02:27,  3.87it/s]
Loading weights:  21%|██        | 152/723 [00:12<03:13,  2.96it/s]
Loading weights:  21%|██        | 153/723 [00:13<03:24,  2.79it/s]
Loading weights:  22%|██▏       | 157/723 [00:13<01:52,  5.01it/s]
Loading weights:  22%|██▏       | 159/723 [00:13<01:53,  4.95it/s]
Loading weights:  23%|██▎       | 167/723 [00:14<01:00,  9.21it/s]
Loading weights:  23%|██▎       | 169/723 [00:14<01:00,  9.20it/s]
Loading weights:  24%|██▎       | 171/723 [00:14<01:10,  7.78it/s]
Loading weights:  24%|██▍       | 172/723 [00:15<01:22,  6.65it/s]
Loading weights:  24%|██▍       | 173/723 [00:15<01:38,  5.59it/s]
Loading weights:  25%|██▌       | 181/723 [00:15<00:49, 10.97it/s]
Loading weights:  25%|██▌       | 183/723 [00:16<01:11,  7.52it/s]
Loading weights:  25%|██▌       | 184/723 [00:16<01:10,  7.66it/s]
Loading weights:  26%|██▌       | 185/723 [00:16<01:18,  6.87it/s]
Loading weights:  26%|██▌       | 186/723 [00:17<01:42,  5.25it/s]
Loading weights:  26%|██▌       | 187/723 [00:17<02:13,  4.01it/s]
Loading weights:  27%|██▋       | 195/723 [00:18<00:57,  9.12it/s]
Loading weights:  27%|██▋       | 196/723 [00:18<01:12,  7.30it/s]
Loading weights:  27%|██▋       | 198/723 [00:18<01:03,  8.20it/s]
Loading weights:  28%|██▊       | 199/723 [00:19<01:30,  5.80it/s]
Loading weights:  28%|██▊       | 200/723 [00:19<02:04,  4.20it/s]
Loading weights:  28%|██▊       | 201/723 [00:19<02:08,  4.05it/s]
Loading weights:  28%|██▊       | 204/723 [00:20<01:27,  5.92it/s]
Loading weights:  28%|██▊       | 205/723 [00:20<01:45,  4.92it/s]
Loading weights:  28%|██▊       | 206/723 [00:20<02:00,  4.30it/s]
Loading weights:  29%|██▉       | 210/723 [00:21<01:10,  7.31it/s]
Loading weights:  29%|██▉       | 212/723 [00:21<01:08,  7.41it/s]
Loading weights:  30%|███       | 220/723 [00:21<00:41, 12.07it/s]
Loading weights:  31%|███       | 222/723 [00:21<00:38, 12.87it/s]
Loading weights:  31%|███       | 224/723 [00:22<00:50,  9.82it/s]
Loading weights:  31%|███▏      | 226/723 [00:22<01:12,  6.90it/s]
Loading weights:  32%|███▏      | 234/723 [00:23<00:41, 11.89it/s]
Loading weights:  33%|███▎      | 236/723 [00:23<00:39, 12.43it/s]
Loading weights:  33%|███▎      | 238/723 [00:23<00:49,  9.80it/s]
Loading weights:  33%|███▎      | 240/723 [00:24<01:06,  7.24it/s]
Loading weights:  34%|███▍      | 248/723 [00:24<00:39, 12.02it/s]
Loading weights:  35%|███▍      | 250/723 [00:24<00:38, 12.35it/s]
Loading weights:  35%|███▍      | 252/723 [00:25<00:58,  8.11it/s]
Loading weights:  35%|███▌      | 254/723 [00:25<01:22,  5.66it/s]
Loading weights:  36%|███▌      | 257/723 [00:26<01:11,  6.50it/s]
Loading weights:  36%|███▌      | 258/723 [00:26<01:17,  5.98it/s]
Loading weights:  36%|███▌      | 259/723 [00:26<01:13,  6.31it/s]
Loading weights:  36%|███▋      | 263/723 [00:26<00:46,  9.90it/s]
Loading weights:  37%|███▋      | 265/723 [00:26<00:41, 11.10it/s]
Loading weights:  38%|███▊      | 273/723 [00:27<00:23, 18.92it/s]
Loading weights:  38%|███▊      | 276/723 [00:27<00:23, 18.89it/s]
Loading weights:  39%|███▊      | 279/723 [00:27<00:35, 12.55it/s]
Loading weights:  40%|███▉      | 287/723 [00:27<00:22, 19.21it/s]
Loading weights:  40%|████      | 290/723 [00:28<00:21, 19.88it/s]
Loading weights:  41%|████      | 293/723 [00:28<00:34, 12.37it/s]
Loading weights:  42%|████▏     | 301/723 [00:28<00:22, 18.51it/s]
Loading weights:  42%|████▏     | 304/723 [00:28<00:21, 19.42it/s]
Loading weights:  42%|████▏     | 307/723 [00:29<00:34, 12.20it/s]
Loading weights:  43%|████▎     | 310/723 [00:29<00:31, 12.94it/s]
Loading weights:  43%|████▎     | 312/723 [00:30<00:42,  9.58it/s]
Loading weights:  44%|████▎     | 316/723 [00:30<00:31, 12.91it/s]
Loading weights:  44%|████▍     | 319/723 [00:30<00:30, 13.35it/s]
Loading weights:  45%|████▌     | 326/723 [00:30<00:19, 20.13it/s]
Loading weights:  46%|████▌     | 329/723 [00:30<00:20, 18.97it/s]
Loading weights:  46%|████▌     | 332/723 [00:31<00:31, 12.57it/s]
Loading weights:  47%|████▋     | 340/723 [00:31<00:19, 20.15it/s]
Loading weights:  48%|████▊     | 344/723 [00:31<00:22, 16.74it/s]
Loading weights:  48%|████▊     | 347/723 [00:32<00:30, 12.32it/s]
Loading weights:  49%|████▉     | 354/723 [00:32<00:21, 17.14it/s]
Loading weights:  49%|████▉     | 357/723 [00:32<00:23, 15.82it/s]
Loading weights:  50%|████▉     | 360/723 [00:33<00:37,  9.61it/s]
Loading weights:  50%|█████     | 363/723 [00:33<00:35, 10.16it/s]
Loading weights:  50%|█████     | 365/723 [00:34<01:02,  5.76it/s]
Loading weights:  51%|█████▏    | 371/723 [00:34<00:41,  8.51it/s]
Loading weights:  52%|█████▏    | 379/723 [00:35<00:27, 12.67it/s]
Loading weights:  53%|█████▎    | 382/723 [00:35<00:24, 13.74it/s]
Loading weights:  53%|█████▎    | 384/723 [00:35<00:30, 10.95it/s]
Loading weights:  53%|█████▎    | 386/723 [00:35<00:32, 10.40it/s]
Loading weights:  54%|█████▍    | 393/723 [00:36<00:19, 16.64it/s]
Loading weights:  55%|█████▍    | 396/723 [00:36<00:20, 16.05it/s]
Loading weights:  55%|█████▌    | 399/723 [00:36<00:28, 11.57it/s]
Loading weights:  56%|█████▋    | 407/723 [00:36<00:16, 19.16it/s]
Loading weights:  57%|█████▋    | 411/723 [00:37<00:17, 17.80it/s]
Loading weights:  57%|█████▋    | 414/723 [00:37<00:20, 15.11it/s]
Loading weights:  58%|█████▊    | 417/723 [00:37<00:22, 13.81it/s]
Loading weights:  58%|█████▊    | 419/723 [00:37<00:23, 13.20it/s]
Loading weights:  58%|█████▊    | 422/723 [00:38<00:19, 15.08it/s]
Loading weights:  59%|█████▊    | 424/723 [00:38<00:19, 15.24it/s]
Loading weights:  59%|█████▉    | 430/723 [00:38<00:13, 21.31it/s]
Loading weights:  61%|██████    | 440/723 [00:38<00:08, 35.08it/s]
Loading weights:  62%|██████▏   | 451/723 [00:38<00:05, 46.00it/s]
Loading weights:  63%|██████▎   | 457/723 [00:38<00:05, 45.98it/s]
Loading weights:  64%|██████▍   | 463/723 [00:38<00:05, 45.90it/s]
Loading weights:  65%|██████▍   | 468/723 [00:39<00:05, 44.31it/s]
Loading weights:  66%|██████▋   | 480/723 [00:39<00:04, 60.01it/s]
Loading weights:  68%|██████▊   | 494/723 [00:39<00:02, 77.77it/s]
Loading weights:  71%|███████   | 514/723 [00:39<00:02, 103.88it/s]
Loading weights:  73%|███████▎  | 528/723 [00:39<00:01, 108.82it/s]
Loading weights:  75%|███████▍  | 542/723 [00:39<00:01, 112.39it/s]
Loading weights:  77%|███████▋  | 560/723 [00:39<00:01, 127.81it/s]
Loading weights:  79%|███████▉  | 574/723 [00:39<00:01, 125.08it/s]
Loading weights:  81%|████████▏ | 588/723 [00:39<00:01, 127.49it/s]
Loading weights:  83%|████████▎ | 602/723 [00:40<00:01, 119.08it/s]
Loading weights:  87%|████████▋ | 626/723 [00:40<00:00, 143.78it/s]
Loading weights:  89%|████████▉ | 646/723 [00:40<00:00, 151.81it/s]
Loading weights:  94%|█████████▍| 682/723 [00:40<00:00, 187.46it/s]
Loading weights: 100%|█████████▉| 721/723 [00:40<00:00, 238.66it/s]
Loading weights: 100%|██████████| 723/723 [00:40<00:00, 17.83it/s] 
Unsloth: compiling each transformer block as one region (Qwen3_5DecoderLayer).
Unsloth: Explicit target_modules are constrained by the finetune_(vision|language|attention|mlp) filters; adapters attach only where both select.
Unsloth: reducing dataset_num_proc 8 -> 2 to fit free memory (~1GB per worker). Set UNSLOTH_DATASET_NUM_PROC to override.
Unsloth: transformers renamed `warmup_ratio` to `warmup_steps`. Forwarding your value to `warmup_steps` - update your code when convenient. If you also passed `warmup_steps` as 0.1, that is its default here and cannot be distinguished from leaving it unset, so `warmup_ratio` was used; drop `warmup_ratio` to keep it.
`causal_conv1d_fn` is falling back to its reference PyTorch implementation because `causal_conv1d` is not installed. This is correct but much slower; install `causal_conv1d` for the optimized kernel.
🦥 Unsloth: Packing enabled - training is >2x faster and uses less VRAM!
The tokenizer has new PAD/BOS/EOS tokens that differ from the model config and generation config. The model config and generation config were aligned accordingly, being updated with the tokenizer's values. Updated tokens: {'eos_token_id': 248046}.
==((====))==  Unsloth - 2x faster free finetuning | Num GPUs used = 1
   \\   /|    Num examples = 18,122 | Num Epochs = 2 | Total steps = 2,266
O^O/ \_/ \    Batch size per device = 2 | Gradient accumulation steps = 8
\        /    Data Parallel GPUs = 1 | Total batch size (2 x 8 x 1) = 16
 "-____-"     Trainable parameters = 21,233,664 of 4,560,499,200 (0.47% trained)

  0%|          | 0/2266 [00:00<?, ?it/s]Unsloth: Will smartly offload gradients to save VRAM!
Unsloth: gradient checkpointing keeps 0 of 32 decoder layers' activations instead of recomputing them, using 0.00 GB of a 0.48 GB budget taken from free VRAM; shorter batches keep more. Cap it with UNSLOTH_GC_KEEP_MAX_GB = N (GB, or N% of the card), or recompute every layer with UNSLOTH_GC_KEEP_LAYERS = 0.
Unsloth: Double buffering enabled (parallel H2D + compute) for backward pass.

 50%|█████     | 1134/2266 [01:52<01:52, 10.05it/s]
 51%|█████     | 1150/2266 [07:56<3:28:19, 11.20s/it]
                                                     
{'loss': '0.5513', 'grad_norm': '0.3351', 'learning_rate': '7.949e-05', 'epoch': '1.015'}

 51%|█████     | 1150/2266 [07:56<3:28:19, 11.20s/it]
 52%|█████▏    | 1174/2266 [17:09<6:59:04, 23.03s/it]
 52%|█████▏    | 1175/2266 [17:33<7:00:50, 23.14s/it]
                                                     
{'loss': '0.5553', 'grad_norm': '0.3821', 'learning_rate': '7.675e-05', 'epoch': '1.037'}

 52%|█████▏    | 1175/2266 [17:33<7:00:50, 23.14s/it]
 53%|█████▎    | 1199/2266 [26:04<6:10:12, 20.82s/it]
 53%|█████▎    | 1200/2266 [26:24<6:09:53, 20.82s/it]
                                                     
{'loss': '0.5389', 'grad_norm': '0.3136', 'learning_rate': '7.401e-05', 'epoch': '1.059'}

 53%|█████▎    | 1200/2266 [26:25<6:09:53, 20.82s/it]
 54%|█████▍    | 1224/2266 [34:43<6:02:02, 20.85s/it]
 54%|█████▍    | 1225/2266 [35:04<6:02:44, 20.91s/it]
                                                     
{'loss': '0.558', 'grad_norm': '0.3283', 'learning_rate': '7.128e-05', 'epoch': '1.081'}

 54%|█████▍    | 1225/2266 [35:05<6:02:44, 20.91s/it]
 55%|█████▌    | 1249/2266 [43:22<5:52:51, 20.82s/it]
 55%|█████▌    | 1250/2266 [43:43<5:54:11, 20.92s/it]
                                                     
{'loss': '0.5455', 'grad_norm': '0.3561', 'learning_rate': '6.855e-05', 'epoch': '1.103'}

 55%|█████▌    | 1250/2266 [43:43<5:54:11, 20.92s/it]
 56%|█████▌    | 1274/2266 [51:47<5:33:52, 20.19s/it]
 56%|█████▋    | 1275/2266 [52:07<5:32:33, 20.13s/it]
                                                     
{'loss': '0.5504', 'grad_norm': '0.39', 'learning_rate': '6.583e-05', 'epoch': '1.125'}

 56%|█████▋    | 1275/2266 [52:07<5:32:33, 20.13s/it]
 57%|█████▋    | 1299/2266 [1:00:13<5:24:36, 20.14s/it]
 57%|█████▋    | 1300/2266 [1:00:33<5:25:02, 20.19s/it]
                                                       
{'loss': '0.546', 'grad_norm': '0.3565', 'learning_rate': '6.312e-05', 'epoch': '1.147'}

 57%|█████▋    | 1300/2266 [1:00:33<5:25:02, 20.19s/it]
 58%|█████▊    | 1324/2266 [1:08:37<5:15:29, 20.10s/it]
 58%|█████▊    | 1325/2266 [1:08:57<5:13:14, 19.97s/it]
                                                       
{'loss': '0.525', 'grad_norm': '0.3718', 'learning_rate': '6.042e-05', 'epoch': '1.17'}

 58%|█████▊    | 1325/2266 [1:08:57<5:13:14, 19.97s/it]
 60%|█████▉    | 1349/2266 [1:17:02<5:09:18, 20.24s/it]
 60%|█████▉    | 1350/2266 [1:17:22<5:08:03, 20.18s/it]
                                                       
{'loss': '0.5473', 'grad_norm': '0.3912', 'learning_rate': '5.775e-05', 'epoch': '1.192'}

 60%|█████▉    | 1350/2266 [1:17:22<5:08:03, 20.18s/it]
 61%|██████    | 1374/2266 [1:25:27<5:00:43, 20.23s/it]
 61%|██████    | 1375/2266 [1:25:48<5:02:06, 20.34s/it]
                                                       
{'loss': '0.5598', 'grad_norm': '0.4188', 'learning_rate': '5.51e-05', 'epoch': '1.214'}

 61%|██████    | 1375/2266 [1:25:48<5:02:06, 20.34s/it]
 62%|██████▏   | 1399/2266 [1:33:57<4:53:06, 20.28s/it]
 62%|██████▏   | 1400/2266 [1:34:18<4:53:32, 20.34s/it]
                                                       
{'loss': '0.533', 'grad_norm': '0.362', 'learning_rate': '5.247e-05', 'epoch': '1.236'}

 62%|██████▏   | 1400/2266 [1:34:18<4:53:32, 20.34s/it]
 63%|██████▎   | 1424/2266 [1:42:29<4:44:20, 20.26s/it]
 63%|██████▎   | 1425/2266 [1:42:49<4:44:33, 20.30s/it]
                                                       
{'loss': '0.5205', 'grad_norm': '0.3399', 'learning_rate': '4.988e-05', 'epoch': '1.258'}

 63%|██████▎   | 1425/2266 [1:42:50<4:44:33, 20.30s/it]
 64%|██████▍   | 1449/2266 [1:50:58<4:36:40, 20.32s/it]
 64%|██████▍   | 1450/2266 [1:51:19<4:36:33, 20.33s/it]
                                                       
{'loss': '0.5383', 'grad_norm': '0.3437', 'learning_rate': '4.731e-05', 'epoch': '1.28'}

 64%|██████▍   | 1450/2266 [1:51:19<4:36:33, 20.33s/it]
 65%|██████▌   | 1474/2266 [1:59:32<4:34:30, 20.80s/it]
 65%|██████▌   | 1475/2266 [1:59:53<4:34:37, 20.83s/it]
                                                       
{'loss': '0.5142', 'grad_norm': '0.3844', 'learning_rate': '4.479e-05', 'epoch': '1.302'}

 65%|██████▌   | 1475/2266 [1:59:53<4:34:37, 20.83s/it]
 66%|██████▌   | 1499/2266 [2:08:06<4:20:12, 20.36s/it]
 66%|██████▌   | 1500/2266 [2:08:26<4:21:39, 20.50s/it]
                                                       
{'loss': '0.5424', 'grad_norm': '0.3499', 'learning_rate': '4.23e-05', 'epoch': '1.324'}

 66%|██████▌   | 1500/2266 [2:08:27<4:21:39, 20.50s/it]
 66%|██████▋   | 1502/2266 [2:09:08<4:21:19, 20.52s/it]🦥 Unsloth: Will patch your computer to enable 2x faster free finetuning.
W1211 15:37:41.262000 465 torch/utils/_pytree.py:630] <enum 'KernelPreference'> is an Enum subclass and is now natively supported by torch.compile as an opaque value type. Calling register_constant() on Enum subclasses is deprecated and will be an error in a future release.
W1211 15:37:41.398000 465 torch/utils/_pytree.py:630] <enum 'ScaleCalculationMode'> is an Enum subclass and is now natively supported by torch.compile as an opaque value type. Calling register_constant() on Enum subclasses is deprecated and will be an error in a future release.
Unsloth: xformers does not load with torch 2.14.1+cu130, using PyTorch attention (UNSLOTH_ENABLE_LOGGING=1 for the fix).
🦥 Unsloth Zoo will now patch everything to make training faster!
[4060-QLoRA] GPU=NVIDIA GeForce RTX 4060 Laptop GPU | VRAM=8.0 GB (free=6.93 GB) | preset=qwen35 | model=unsloth/Qwen3.5-4B | epochs=2
==((====))==  Unsloth 2026.12.4: Fast Qwen3_5 patching. Transformers: 5.17.0.
   \\   /|    NVIDIA GeForce RTX 4060 Laptop GPU. Num GPUs = 1. Max memory: 7.996 GB. Platform: Linux.
O^O/ \_/ \    Torch: 2.14.1+cu130. CUDA: 8.9. CUDA Toolkit: 13.0. Triton: 3.8.0
\        /    Bfloat16 = TRUE. FA [Xformers = None. FA2 = False]
 "-____-"     Free license: http://github.com/unslothai/unsloth
Unsloth: Fast downloading is enabled - ignore downloading bars which are red colored!

Loading weights:   0%|          | 0/723 [00:00<?, ?it/s]
Loading weights:   0%|          | 1/723 [00:01<18:56,  1.57s/it]
Loading weights:   1%|          | 8/723 [00:01<01:54,  6.24it/s]
Loading weights:   2%|▏         | 12/723 [00:01<01:14,  9.57it/s]
Loading weights:   2%|▏         | 16/723 [00:01<00:53, 13.12it/s]
Loading weights:   3%|▎         | 25/723 [00:02<00:28, 24.47it/s]
Loading weights:   4%|▍         | 31/723 [00:02<00:26, 26.43it/s]
Loading weights:   5%|▌         | 39/723 [00:02<00:19, 35.60it/s]
Loading weights:   6%|▌         | 45/723 [00:02<00:25, 26.41it/s]
Loading weights:   7%|▋         | 50/723 [00:02<00:23, 28.31it/s]
Loading weights:   8%|▊         | 59/723 [00:02<00:17, 38.99it/s]
Loading weights:   9%|▉         | 65/723 [00:03<00:18, 36.15it/s]
Loading weights:  10%|▉         | 70/723 [00:03<00:18, 35.33it/s]
Loading weights:  11%|█         | 78/723 [00:03<00:15, 42.76it/s]
Loading weights:  12%|█▏        | 84/723 [00:03<00:16, 38.15it/s]
Loading weights:  12%|█▏        | 89/723 [00:03<00:15, 40.27it/s]
Loading weights:  13%|█▎        | 94/723 [00:03<00:18, 34.02it/s]
Loading weights:  14%|█▎        | 98/723 [00:04<00:18, 32.98it/s]
Loading weights:  14%|█▍        | 102/723 [00:04<00:20, 30.12it/s]
Loading weights:  15%|█▍        | 106/723 [00:04<00:19, 30.89it/s]
Loading weights:  16%|█▌        | 115/723 [00:04<00:14, 41.64it/s]
Loading weights:  17%|█▋        | 120/723 [00:04<00:18, 33.29it/s]
Loading weights:  18%|█▊        | 131/723 [00:04<00:13, 44.34it/s]
Loading weights:  19%|█▉        | 136/723 [00:05<00:16, 35.77it/s]
Loading weights:  20%|█▉        | 143/723 [00:05<00:13, 41.64it/s]
Loading weights:  20%|██        | 148/723 [00:05<00:19, 30.03it/s]
Loading weights:  21%|██        | 152/723 [00:05<00:22, 25.24it/s]
Loading weights:  22%|██▏       | 156/723 [00:05<00:22, 24.84it/s]
Loading weights:  22%|██▏       | 159/723 [00:06<00:27, 20.72it/s]
Loading weights:  23%|██▎       | 167/723 [00:06<00:19, 28.94it/s]
Loading weights:  24%|██▎       | 171/723 [00:06<00:26, 20.49it/s]
Loading weights:  24%|██▍       | 174/723 [00:07<00:38, 14.08it/s]
Loading weights:  25%|██▌       | 181/723 [00:07<00:26, 20.19it/s]
Loading weights:  26%|██▌       | 185/723 [00:07<00:31, 17.32it/s]
Loading weights:  26%|██▌       | 188/723 [00:07<00:36, 14.52it/s]
Loading weights:  27%|██▋       | 196/723 [00:08<00:24, 21.64it/s]
Loading weights:  28%|██▊       | 200/723 [00:08<00:25, 20.20it/s]
Loading weights:  28%|██▊       | 204/723 [00:08<00:24, 21.41it/s]
Loading weights:  29%|██▊       | 207/723 [00:08<00:24, 20.78it/s]
Loading weights:  29%|██▉       | 210/723 [00:08<00:23, 21.61it/s]
Loading weights:  29%|██▉       | 213/723 [00:08<00:23, 21.40it/s]
Loading weights:  30%|███       | 220/723 [00:09<00:19, 25.72it/s]
Loading weights:  31%|███       | 223/723 [00:09<00:20, 24.86it/s]
Loading weights:  31%|███▏      | 226/723 [00:09<00:23, 20.95it/s]
Loading weights:  33%|███▎      | 235/723 [00:09<00:14, 33.63it/s]
Loading weights:  33%|███▎      | 240/723 [00:09<00:17, 28.25it/s]
Loading weights:  34%|███▍      | 249/723 [00:09<00:12, 39.41it/s]
Loading weights:  35%|███▌      | 254/723 [00:10<00:12, 36.73it/s]
Loading weights:  36%|███▌      | 259/723 [00:10<00:12, 36.36it/s]
Loading weights:  38%|███▊      | 272/723 [00:10<00:08, 56.35it/s]
Loading weights:  39%|███▊      | 279/723 [00:10<00:14, 31.56it/s]
Loading weights:  40%|████      | 291/723 [00:10<00:10, 42.86it/s]
Loading weights:  41%|████      | 298/723 [00:11<00:09, 46.04it/s]
Loading weights:  42%|████▏     | 305/723 [00:11<00:09, 45.62it/s]
Loading weights:  43%|████▎     | 311/723 [00:11<00:09, 41.48it/s]
Loading weights:  44%|████▎     | 316/723 [00:11<00:09, 41.29it/s]
Loading weights:  45%|████▌     | 327/723 [00:11<00:07, 53.30it/s]
Loading weights:  46%|████▌     | 333/723 [00:11<00:07, 50.52it/s]
Loading weights:  48%|████▊     | 344/723 [00:11<00:06, 58.40it/s]
Loading weights:  49%|████▊     | 351/723 [00:12<00:06, 59.02it/s]
Loading weights:  50%|████▉     | 358/723 [00:12<00:06, 55.01it/s]
Loading weights:  50%|█████     | 364/723 [00:12<00:07, 45.42it/s]
Loading weights:  51%|█████▏    | 371/723 [00:12<00:07, 47.81it/s]
Loading weights:  53%|█████▎    | 383/723 [00:12<00:05, 57.43it/s]
Loading weights:  54%|█████▍    | 389/723 [00:12<00:06, 55.59it/s]
Loading weights:  55%|█████▍    | 397/723 [00:12<00:05, 58.93it/s]
Loading weights:  56%|█████▌    | 404/723 [00:13<00:05, 61.00it/s]
Loading weights:  57%|█████▋    | 411/723 [00:13<00:05, 54.88it/s]
Loading weights:  58%|█████▊    | 417/723 [00:13<00:05, 53.44it/s]
Loading weights:  59%|█████▉    | 428/723 [00:13<00:04, 66.75it/s]
Loading weights:  63%|██████▎   | 455/723 [00:13<00:02, 119.19it/s]
Loading weights:  68%|██████▊   | 493/723 [00:13<00:01, 189.42it/s]
Loading weights:  76%|███████▌  | 550/723 [00:13<00:00, 293.83it/s]
Loading weights:  84%|████████▍ | 610/723 [00:13<00:00, 379.40it/s]
Loading weights:  92%|█████████▏| 662/723 [00:13<00:00, 418.61it/s]
Loading weights:  98%|█████████▊| 706/723 [00:14<00:00, 407.21it/s]
Loading weights: 100%|██████████| 723/723 [00:14<00:00, 51.28it/s] 
Unsloth: compiling each transformer block as one region (Qwen3_5DecoderLayer).
Unsloth: Explicit target_modules are constrained by the finetune_(vision|language|attention|mlp) filters; adapters attach only where both select.
Unsloth: reducing dataset_num_proc 8 -> 2 to fit free memory (~1GB per worker). Set UNSLOTH_DATASET_NUM_PROC to override.
Unsloth: transformers renamed `warmup_ratio` to `warmup_steps`. Forwarding your value to `warmup_steps` - update your code when convenient. If you also passed `warmup_steps` as 0.1, that is its default here and cannot be distinguished from leaving it unset, so `warmup_ratio` was used; drop `warmup_ratio` to keep it.
`causal_conv1d_fn` is falling back to its reference PyTorch implementation because `causal_conv1d` is not installed. This is correct but much slower; install `causal_conv1d` for the optimized kernel.
🦥 Unsloth: Packing enabled - training is >2x faster and uses less VRAM!
The tokenizer has new PAD/BOS/EOS tokens that differ from the model config and generation config. The model config and generation config were aligned accordingly, being updated with the tokenizer's values. Updated tokens: {'eos_token_id': 248046}.
Warning: The following arguments do not match the ones in the `trainer_state.json` within the checkpoint directory: 
	eval_steps: 250 (from args) != 500 (from trainer_state.json)
	save_steps: 250 (from args) != 500 (from trainer_state.json)
==((====))==  Unsloth - 2x faster free finetuning | Num GPUs used = 1
   \\   /|    Num examples = 18,122 | Num Epochs = 2 | Total steps = 2,266
O^O/ \_/ \    Batch size per device = 2 | Gradient accumulation steps = 8
\        /    Data Parallel GPUs = 1 | Total batch size (2 x 8 x 1) = 16
 "-____-"     Trainable parameters = 21,233,664 of 4,560,499,200 (0.47% trained)

  0%|          | 0/2266 [00:00<?, ?it/s]Unsloth: Will smartly offload gradients to save VRAM!
Unsloth: gradient checkpointing keeps 0 of 32 decoder layers' activations instead of recomputing them, using 0.00 GB of a 0.48 GB budget taken from free VRAM; shorter batches keep more. Cap it with UNSLOTH_GC_KEEP_MAX_GB = N (GB, or N% of the card), or recompute every layer with UNSLOTH_GC_KEEP_LAYERS = 0.
Unsloth: Double buffering enabled (parallel H2D + compute) for backward pass.

 50%|█████     | 1134/2266 [01:57<01:57,  9.64it/s]
 50%|█████     | 1144/2266 [05:10<34:47,  1.86s/it]
```

### 4.6 Legacy ACS Reparse Pipeline Log (`legacy_reparse.log` — 100% Complete)

**Source:** `D:\Prep404\Prep404_Datasets\tools_extracted_data\legacy_reparse.log` | **Included Lines:** `266`

```text
[2026-11-11 16:24:19] Discovered 42 defective batches in backup queue.
[2026-11-11 16:24:19] Work Queue: 42 batch files queued for re-extraction.
[2026-11-11 16:24:19] [LocalWorker-1 - LOCAL_GPU] Reparsing ACS\Highermath1stpaper | batch_011_p21_p22.json (pages [21, 22]) ...
[2026-11-11 16:24:19] [LocalWorker-2 - LOCAL_GPU] Reparsing ACS\Highermath1stpaper | batch_024_p47_p48.json (pages [47, 48]) ...

[2026-11-11 16:24:19] Spawned 6 parallel workers. Processing active queue...
[2026-11-11 16:24:19] [RemoteLab-2 - REMOTE_LABPC] Reparsing ACS\Highermath1stpaper | batch_026_p51_p52.json (pages [51, 52]) ...
[2026-11-11 16:24:19] [RemoteLab-4 - REMOTE_LABPC] Reparsing ACS\Highermath1stpaper | batch_030_p59_p60.json (pages [59, 60]) ...
[2026-11-11 16:24:24] [RemoteLab-1 - REMOTE_LABPC] ✗ Attempt 1 failed on page_049: HTTP Error 403: Forbidden
[2026-11-11 16:24:24] [RemoteLab-3 - REMOTE_LABPC] ✗ Attempt 1 failed on page_057: HTTP Error 403: Forbidden
[2026-11-11 16:24:24] [RemoteLab-4 - REMOTE_LABPC] ✗ Attempt 1 failed on page_059: HTTP Error 403: Forbidden
[2026-11-11 16:24:24] [Progress] Completed: 0/42 (0.0%) | Extracted: 0 Qs | Remaining: 42 | Rate: 0.0 b/min
[2026-11-11 16:24:28] [RemoteLab-1 - REMOTE_LABPC] ✗ Attempt 2 failed on page_049: HTTP Error 403: Forbidden
[2026-11-11 16:24:28] [RemoteLab-2 - REMOTE_LABPC] ✗ Attempt 2 failed on page_051: HTTP Error 403: Forbidden
[2026-11-11 16:24:28] [RemoteLab-3 - REMOTE_LABPC] ✗ Attempt 2 failed on page_057: HTTP Error 403: Forbidden
[2026-11-11 16:24:28] [RemoteLab-4 - REMOTE_LABPC] ✗ Attempt 2 failed on page_059: HTTP Error 403: Forbidden
[2026-11-11 16:24:29] [Progress] Completed: 0/42 (0.0%) | Extracted: 0 Qs | Remaining: 42 | Rate: 0.0 b/min
[2026-11-11 16:24:30] [RemoteLab-3 - REMOTE_LABPC] [FAIL] Gave up on batch_029_p57_p58.json
[2026-11-11 16:24:30] [RemoteLab-1 - REMOTE_LABPC] [FAIL] Gave up on batch_025_p49_p50.json
[2026-11-11 16:24:30] [RemoteLab-4 - REMOTE_LABPC] [FAIL] Gave up on batch_030_p59_p60.json
[2026-11-11 16:24:30] [RemoteLab-2 - REMOTE_LABPC] [FAIL] Gave up on batch_026_p51_p52.json
[2026-11-11 16:24:30] [RemoteLab-3 - REMOTE_LABPC] Reparsing ACS\Highermath1stpaper | batch_033_p65_p66.json (pages [65, 66]) ...
[2026-11-11 16:24:30] [RemoteLab-1 - REMOTE_LABPC] Reparsing ACS\Highermath1stpaper | batch_032_p63_p64.json (pages [63, 64]) ...
[2026-11-11 16:24:30] [RemoteLab-2 - REMOTE_LABPC] Reparsing ACS\Highermath1stpaper | batch_035_p69_p70.json (pages [69, 70]) ...
[2026-11-11 16:24:31] [RemoteLab-1 - REMOTE_LABPC] ✗ Attempt 1 failed on page_063: HTTP Error 403: Forbidden
[2026-11-11 16:24:31] [RemoteLab-3 - REMOTE_LABPC] ✗ Attempt 1 failed on page_065: HTTP Error 403: Forbidden
[2026-11-11 16:24:31] [RemoteLab-4 - REMOTE_LABPC] ✗ Attempt 1 failed on page_067: HTTP Error 403: Forbidden
[2026-11-11 16:24:33] [RemoteLab-1 - REMOTE_LABPC] ✗ Attempt 2 failed on page_063: HTTP Error 403: Forbidden
[2026-11-11 16:24:33] [RemoteLab-3 - REMOTE_LABPC] ✗ Attempt 2 failed on page_065: HTTP Error 403: Forbidden
[2026-11-11 16:24:33] [RemoteLab-4 - REMOTE_LABPC] ✗ Attempt 2 failed on page_067: HTTP Error 403: Forbidden
[2026-11-11 16:24:33] [RemoteLab-2 - REMOTE_LABPC] ✗ Attempt 2 failed on page_069: HTTP Error 403: Forbidden
[2026-11-11 16:24:34] [Progress] Completed: 4/42 (9.5%) | Extracted: 0 Qs | Remaining: 38 | Rate: 16.0 b/min
[2026-11-11 16:24:35] [RemoteLab-1 - REMOTE_LABPC] [FAIL] Gave up on batch_032_p63_p64.json
[2026-11-11 16:24:35] [RemoteLab-1 - REMOTE_LABPC] Reparsing ACS\Highermath1stpaper | batch_040_p79_p80.json (pages [79, 80]) ...
[2026-11-11 16:24:35] [RemoteLab-3 - REMOTE_LABPC] [FAIL] Gave up on batch_033_p65_p66.json
[2026-11-11 16:24:35] [RemoteLab-3 - REMOTE_LABPC] Reparsing ACS\Highermath1stpaper | batch_045_p89_p90.json (pages [89, 90]) ...
[2026-11-11 16:24:35] [RemoteLab-4 - REMOTE_LABPC] [FAIL] Gave up on batch_034_p67_p68.json
[2026-11-11 16:24:35] [RemoteLab-4 - REMOTE_LABPC] Reparsing ACS\Highermath1stpaper | batch_046_p91_p92.json (pages [91, 92]) ...
[2026-11-11 16:24:35] [RemoteLab-2 - REMOTE_LABPC] [FAIL] Gave up on batch_035_p69_p70.json
[2026-11-11 16:24:35] [RemoteLab-2 - REMOTE_LABPC] Reparsing ACS\Highermath1stpaper | batch_048_p95_p96.json (pages [95, 96]) ...
[2026-11-11 16:24:37] [RemoteLab-1 - REMOTE_LABPC] ✗ Attempt 1 failed on page_079: HTTP Error 403: Forbidden
[2026-11-11 16:24:37] [RemoteLab-3 - REMOTE_LABPC] ✗ Attempt 1 failed on page_089: HTTP Error 403: Forbidden
[2026-11-11 16:24:37] [RemoteLab-4 - REMOTE_LABPC] ✗ Attempt 1 failed on page_091: HTTP Error 403: Forbidden
[2026-11-11 16:24:37] [RemoteLab-2 - REMOTE_LABPC] ✗ Attempt 1 failed on page_095: HTTP Error 403: Forbidden
[2026-11-11 16:24:39] [Progress] Completed: 8/42 (19.0%) | Extracted: 0 Qs | Remaining: 34 | Rate: 24.0 b/min
[2026-11-11 16:24:40] [RemoteLab-1 - REMOTE_LABPC] ✗ Attempt 2 failed on page_079: HTTP Error 403: Forbidden
[2026-11-11 16:24:40] [RemoteLab-4 - REMOTE_LABPC] ✗ Attempt 2 failed on page_091: HTTP Error 403: Forbidden
[2026-11-11 16:24:40] [RemoteLab-2 - REMOTE_LABPC] ✗ Attempt 2 failed on page_095: HTTP Error 403: Forbidden
[2026-11-11 16:24:40] [RemoteLab-3 - REMOTE_LABPC] ✗ Attempt 2 failed on page_089: HTTP Error 403: Forbidden
[2026-11-11 16:24:41] [LocalWorker-1 - LOCAL_GPU] ✗ Attempt 1 failed on page_021: Could not parse valid JSON array from response (len: 2748 chars)
[2026-11-11 16:24:42] [RemoteLab-1 - REMOTE_LABPC] [FAIL] Gave up on batch_040_p79_p80.json
[2026-11-11 16:24:42] [RemoteLab-1 - REMOTE_LABPC] Reparsing ACS\Highermath1stpaper | batch_051_p101_p102.json (pages [101, 102]) ...
[2026-11-11 16:24:42] [RemoteLab-4 - REMOTE_LABPC] [FAIL] Gave up on batch_046_p91_p92.json
[2026-11-11 16:24:42] [RemoteLab-4 - REMOTE_LABPC] Reparsing ACS\Highermath1stpaper | batch_053_p105_p106.json (pages [105, 106]) ...
[2026-11-11 16:24:42] [RemoteLab-2 - REMOTE_LABPC] [FAIL] Gave up on batch_048_p95_p96.json
[2026-11-11 16:24:42] [RemoteLab-3 - REMOTE_LABPC] Reparsing ACS\Highermath1stpaper | batch_055_p109_p110.json (pages [109, 110]) ...
[2026-11-11 16:24:42] [RemoteLab-2 - REMOTE_LABPC] Reparsing ACS\Highermath1stpaper | batch_056_p111_p112.json (pages [111, 112]) ...
[2026-11-11 16:24:43] [RemoteLab-1 - REMOTE_LABPC] ✗ Attempt 1 failed on page_101: HTTP Error 403: Forbidden
[2026-11-11 16:24:43] [RemoteLab-4 - REMOTE_LABPC] ✗ Attempt 1 failed on page_105: HTTP Error 403: Forbidden
[2026-11-11 16:24:43] [RemoteLab-3 - REMOTE_LABPC] ✗ Attempt 1 failed on page_109: HTTP Error 403: Forbidden
[2026-11-11 16:24:43] [RemoteLab-2 - REMOTE_LABPC] ✗ Attempt 1 failed on page_111: HTTP Error 403: Forbidden
[2026-11-11 16:24:44] [Progress] Completed: 12/42 (28.6%) | Extracted: 0 Qs | Remaining: 30 | Rate: 28.8 b/min
[2026-11-11 16:25:56] Discovered 42 defective batches in backup queue.
[2026-11-11 16:25:56] Work Queue: 42 batch files queued for re-extraction.
[2026-11-11 16:25:56] [LocalWorker-1 - LOCAL_GPU] Reparsing ACS\Highermath1stpaper | batch_011_p21_p22.json (pages [21, 22]) ...
[2026-11-11 16:25:56] [RemoteLab-4 - REMOTE_LABPC] Reparsing ACS\Highermath1stpaper | batch_030_p59_p60.json (pages [59, 60]) ...
[2026-11-11 16:25:56] [RemoteLab-1 - REMOTE_LABPC] Reparsing ACS\Highermath1stpaper | batch_025_p49_p50.json (pages [49, 50]) ...
[2026-11-11 16:25:56] Spawned 6 parallel workers. Processing active queue...
[2026-11-11 16:25:56] [RemoteLab-3 - REMOTE_LABPC] Reparsing ACS\Highermath1stpaper | batch_029_p57_p58.json (pages [57, 58]) ...
[2026-11-11 16:26:01] [Progress] Completed: 0/42 (0.0%) | Extracted: 0 Qs | Remaining: 42 | Rate: 0.0 b/min
[2026-11-11 16:26:06] [Progress] Completed: 0/42 (0.0%) | Extracted: 0 Qs | Remaining: 42 | Rate: 0.0 b/min
[2026-11-11 16:26:11] [Progress] Completed: 0/42 (0.0%) | Extracted: 0 Qs | Remaining: 42 | Rate: 0.0 b/min
[2026-11-11 16:26:16] [Progress] Completed: 0/42 (0.0%) | Extracted: 0 Qs | Remaining: 42 | Rate: 0.0 b/min
[2026-11-11 16:26:16] [LocalWorker-1 - LOCAL_GPU] ✓ SAVED batch_011_p21_p22.json (2 Qs in 20.2s)
[2026-11-11 16:26:16] [LocalWorker-1 - LOCAL_GPU] Reparsing ACS\Highermath1stpaper | batch_032_p63_p64.json (pages [63, 64]) ...
[2026-11-11 16:26:21] [Progress] Completed: 1/42 (2.4%) | Extracted: 2 Qs | Remaining: 41 | Rate: 2.4 b/min
[2026-11-11 16:26:25] [LocalWorker-2 - LOCAL_GPU] ✓ SAVED batch_024_p47_p48.json (2 Qs in 29.0s)
[2026-11-11 16:26:25] [LocalWorker-2 - LOCAL_GPU] Reparsing ACS\Highermath1stpaper | batch_033_p65_p66.json (pages [65, 66]) ...
[2026-11-11 16:26:26] [Progress] Completed: 2/42 (4.8%) | Extracted: 4 Qs | Remaining: 40 | Rate: 4.0 b/min
[2026-11-11 16:26:31] [Progress] Completed: 2/42 (4.8%) | Extracted: 4 Qs | Remaining: 40 | Rate: 3.4 b/min
[2026-11-11 16:26:36] [Progress] Completed: 2/42 (4.8%) | Extracted: 4 Qs | Remaining: 40 | Rate: 3.0 b/min
[2026-11-11 16:26:39] [RemoteLab-1 - REMOTE_LABPC] ✓ SAVED batch_025_p49_p50.json (2 Qs in 43.4s)
[2026-11-11 16:26:39] [RemoteLab-1 - REMOTE_LABPC] Reparsing ACS\Highermath1stpaper | batch_034_p67_p68.json (pages [67, 68]) ...
[2026-11-11 16:26:41] [Progress] Completed: 3/42 (7.1%) | Extracted: 6 Qs | Remaining: 39 | Rate: 4.0 b/min
[2026-11-11 16:26:46] [Progress] Completed: 3/42 (7.1%) | Extracted: 6 Qs | Remaining: 39 | Rate: 3.6 b/min
[2026-11-11 16:26:46] [RemoteLab-3 - REMOTE_LABPC] ✓ SAVED batch_029_p57_p58.json (2 Qs in 50.2s)
[2026-11-11 16:26:46] [RemoteLab-3 - REMOTE_LABPC] Reparsing ACS\Highermath1stpaper | batch_035_p69_p70.json (pages [69, 70]) ...
[2026-11-11 16:26:51] [Progress] Completed: 4/42 (9.5%) | Extracted: 8 Qs | Remaining: 38 | Rate: 4.4 b/min
[2026-11-11 16:26:53] [RemoteLab-2 - REMOTE_LABPC] ✓ SAVED batch_026_p51_p52.json (2 Qs in 57.2s)
[2026-11-11 16:26:53] [RemoteLab-2 - REMOTE_LABPC] Reparsing ACS\Highermath1stpaper | batch_040_p79_p80.json (pages [79, 80]) ...
[2026-11-11 16:26:56] [Progress] Completed: 5/42 (11.9%) | Extracted: 10 Qs | Remaining: 37 | Rate: 5.0 b/min
[2026-11-11 16:27:00] [LocalWorker-1 - LOCAL_GPU] ✓ SAVED batch_032_p63_p64.json (2 Qs in 43.4s)
[2026-11-11 16:27:00] [LocalWorker-1 - LOCAL_GPU] Reparsing ACS\Highermath1stpaper | batch_045_p89_p90.json (pages [89, 90]) ...
[2026-11-11 16:27:01] [RemoteLab-4 - REMOTE_LABPC] ✓ SAVED batch_030_p59_p60.json (2 Qs in 64.9s)
[2026-11-11 16:27:01] [RemoteLab-4 - REMOTE_LABPC] Reparsing ACS\Highermath1stpaper | batch_046_p91_p92.json (pages [91, 92]) ...
[2026-11-11 16:27:01] [Progress] Completed: 7/42 (16.7%) | Extracted: 14 Qs | Remaining: 35 | Rate: 6.4 b/min
[2026-11-11 16:27:06] [Progress] Completed: 7/42 (16.7%) | Extracted: 14 Qs | Remaining: 35 | Rate: 6.0 b/min
[2026-11-11 16:27:11] [Progress] Completed: 7/42 (16.7%) | Extracted: 14 Qs | Remaining: 35 | Rate: 5.6 b/min
[2026-11-11 16:27:11] [LocalWorker-2 - LOCAL_GPU] ✓ SAVED batch_033_p65_p66.json (2 Qs in 46.3s)
[2026-11-11 16:27:11] [LocalWorker-2 - LOCAL_GPU] Reparsing ACS\Highermath1stpaper | batch_048_p95_p96.json (pages [95, 96]) ...
[2026-11-11 16:27:16] [Progress] Completed: 8/42 (19.0%) | Extracted: 16 Qs | Remaining: 34 | Rate: 6.0 b/min
[2026-11-11 16:27:21] [Progress] Completed: 8/42 (19.0%) | Extracted: 16 Qs | Remaining: 34 | Rate: 5.6 b/min
[2026-11-11 16:27:26] [Progress] Completed: 8/42 (19.0%) | Extracted: 16 Qs | Remaining: 34 | Rate: 5.3 b/min
[2026-11-11 16:27:31] [Progress] Completed: 8/42 (19.0%) | Extracted: 16 Qs | Remaining: 34 | Rate: 5.0 b/min
[2026-11-11 16:27:32] [RemoteLab-1 - REMOTE_LABPC] ✓ SAVED batch_034_p67_p68.json (2 Qs in 52.9s)
[2026-11-11 16:27:32] [RemoteLab-1 - REMOTE_LABPC] Reparsing ACS\Highermath1stpaper | batch_051_p101_p102.json (pages [101, 102]) ...
[2026-11-11 16:27:36] [Progress] Completed: 9/42 (21.4%) | Extracted: 18 Qs | Remaining: 33 | Rate: 5.4 b/min
[2026-11-11 16:27:40] [LocalWorker-1 - LOCAL_GPU] ✓ SAVED batch_045_p89_p90.json (2 Qs in 40.5s)
[2026-11-11 16:27:40] [LocalWorker-1 - LOCAL_GPU] Reparsing ACS\Highermath1stpaper | batch_053_p105_p106.json (pages [105, 106]) ...
[2026-11-11 16:27:41] [Progress] Completed: 10/42 (23.8%) | Extracted: 20 Qs | Remaining: 32 | Rate: 5.7 b/min
[2026-11-11 16:27:42] [RemoteLab-3 - REMOTE_LABPC] ✓ SAVED batch_035_p69_p70.json (2 Qs in 56.2s)
[2026-11-11 16:27:42] [RemoteLab-3 - REMOTE_LABPC] Reparsing ACS\Highermath1stpaper | batch_055_p109_p110.json (pages [109, 110]) ...
[2026-11-11 16:27:46] [Progress] Completed: 11/42 (26.2%) | Extracted: 22 Qs | Remaining: 31 | Rate: 6.0 b/min
[2026-11-11 16:27:47] [RemoteLab-2 - REMOTE_LABPC] ✓ SAVED batch_040_p79_p80.json (2 Qs in 54.3s)
[2026-11-11 16:27:47] [RemoteLab-2 - REMOTE_LABPC] Reparsing ACS\Highermath1stpaper | batch_056_p111_p112.json (pages [111, 112]) ...
[2026-11-11 16:27:51] [LocalWorker-2 - LOCAL_GPU] ✓ SAVED batch_048_p95_p96.json (2 Qs in 39.4s)
[2026-11-11 16:27:51] [LocalWorker-2 - LOCAL_GPU] Reparsing ACS\Highermath1stpaper | batch_059_p117_p118.json (pages [117, 118]) ...
[2026-11-11 16:27:51] [Progress] Completed: 13/42 (31.0%) | Extracted: 26 Qs | Remaining: 29 | Rate: 6.8 b/min
[2026-11-11 16:27:54] [RemoteLab-4 - REMOTE_LABPC] ✓ SAVED batch_046_p91_p92.json (2 Qs in 52.7s)
[2026-11-11 16:27:54] [RemoteLab-4 - REMOTE_LABPC] Reparsing ACS\Highermath1stpaper | batch_060_p119_p120.json (pages [119, 120]) ...
[2026-11-11 16:27:56] [Progress] Completed: 14/42 (33.3%) | Extracted: 28 Qs | Remaining: 28 | Rate: 7.0 b/min
[2026-11-11 16:28:01] [Progress] Completed: 14/42 (33.3%) | Extracted: 28 Qs | Remaining: 28 | Rate: 6.7 b/min
[2026-11-11 16:28:06] [Progress] Completed: 14/42 (33.3%) | Extracted: 28 Qs | Remaining: 28 | Rate: 6.4 b/min
[2026-11-11 16:28:11] [Progress] Completed: 14/42 (33.3%) | Extracted: 28 Qs | Remaining: 28 | Rate: 6.2 b/min
[2026-11-11 16:28:16] [Progress] Completed: 14/42 (33.3%) | Extracted: 28 Qs | Remaining: 28 | Rate: 6.0 b/min
[2026-11-11 16:28:21] [Progress] Completed: 14/42 (33.3%) | Extracted: 28 Qs | Remaining: 28 | Rate: 5.8 b/min
[2026-11-11 16:28:22] [LocalWorker-1 - LOCAL_GPU] ✓ SAVED batch_053_p105_p106.json (2 Qs in 42.0s)
[2026-11-11 16:28:22] [LocalWorker-1 - LOCAL_GPU] Reparsing ACS\Highermath1stpaper | batch_061_p121_p122.json (pages [121, 122]) ...
[2026-11-11 16:28:26] [Progress] Completed: 15/42 (35.7%) | Extracted: 30 Qs | Remaining: 27 | Rate: 6.0 b/min
[2026-11-11 16:28:31] [Progress] Completed: 15/42 (35.7%) | Extracted: 30 Qs | Remaining: 27 | Rate: 5.8 b/min
[2026-11-11 16:28:32] [RemoteLab-1 - REMOTE_LABPC] ✓ SAVED batch_051_p101_p102.json (2 Qs in 60.0s)
[2026-11-11 16:28:32] [RemoteLab-1 - REMOTE_LABPC] Reparsing ACS\Highermath1stpaper | batch_063_p125_p126.json (pages [125, 126]) ...
[2026-11-11 16:28:32] [LocalWorker-2 - LOCAL_GPU] ✓ SAVED batch_059_p117_p118.json (2 Qs in 41.7s)
[2026-11-11 16:28:32] [LocalWorker-2 - LOCAL_GPU] Reparsing ACS\Highermath1stpaper | batch_065_p129_p130.json (pages [129, 130]) ...
[2026-11-11 16:28:36] [Progress] Completed: 17/42 (40.5%) | Extracted: 34 Qs | Remaining: 25 | Rate: 6.4 b/min
[2026-11-11 16:28:38] [RemoteLab-3 - REMOTE_LABPC] ✓ SAVED batch_055_p109_p110.json (2 Qs in 56.1s)
[2026-11-11 16:28:38] [RemoteLab-3 - REMOTE_LABPC] Reparsing ACS\Highermath1stpaper | batch_067_p133_p134.json (pages [133, 134]) ...
[2026-11-11 16:28:41] [Progress] Completed: 18/42 (42.9%) | Extracted: 36 Qs | Remaining: 24 | Rate: 6.5 b/min
[2026-11-11 16:28:44] [RemoteLab-2 - REMOTE_LABPC] ✓ SAVED batch_056_p111_p112.json (2 Qs in 56.4s)
[2026-11-11 16:28:44] [RemoteLab-2 - REMOTE_LABPC] Reparsing ACS\Highermath1stpaper | batch_069_p137_p138.json (pages [137, 138]) ...
[2026-11-11 16:28:46] [Progress] Completed: 19/42 (45.2%) | Extracted: 38 Qs | Remaining: 23 | Rate: 6.7 b/min
[2026-11-11 16:28:51] [RemoteLab-4 - REMOTE_LABPC] ✓ SAVED batch_060_p119_p120.json (2 Qs in 57.2s)
[2026-11-11 16:28:51] [RemoteLab-4 - REMOTE_LABPC] Reparsing ACS\Highermath1stpaper | batch_070_p139_p140.json (pages [139, 140]) ...
[2026-11-11 16:28:51] [Progress] Completed: 20/42 (47.6%) | Extracted: 40 Qs | Remaining: 22 | Rate: 6.8 b/min
[2026-11-11 16:28:56] [Progress] Completed: 20/42 (47.6%) | Extracted: 40 Qs | Remaining: 22 | Rate: 6.6 b/min
[2026-11-11 16:29:01] [Progress] Completed: 20/42 (47.6%) | Extracted: 40 Qs | Remaining: 22 | Rate: 6.5 b/min
[2026-11-11 16:29:04] [LocalWorker-1 - LOCAL_GPU] ✓ SAVED batch_061_p121_p122.json (2 Qs in 41.9s)
[2026-11-11 16:29:04] [LocalWorker-1 - LOCAL_GPU] Reparsing ACS\Highermath2ndPaper | batch_004_p07_p08.json (pages [7, 8]) ...
[2026-11-11 16:29:06] [Progress] Completed: 21/42 (50.0%) | Extracted: 42 Qs | Remaining: 21 | Rate: 6.6 b/min
[2026-11-11 16:29:11] [Progress] Completed: 21/42 (50.0%) | Extracted: 42 Qs | Remaining: 21 | Rate: 6.4 b/min
[2026-11-11 16:29:14] [LocalWorker-2 - LOCAL_GPU] ✓ SAVED batch_065_p129_p130.json (2 Qs in 41.2s)
[2026-11-11 16:29:14] [LocalWorker-2 - LOCAL_GPU] Reparsing ACS\Highermath2ndPaper | batch_017_p33_p34.json (pages [33, 34]) ...
[2026-11-11 16:29:16] [Progress] Completed: 22/42 (52.4%) | Extracted: 44 Qs | Remaining: 20 | Rate: 6.6 b/min
[2026-11-11 16:29:21] [Progress] Completed: 22/42 (52.4%) | Extracted: 44 Qs | Remaining: 20 | Rate: 6.4 b/min
[2026-11-11 16:29:23] [RemoteLab-1 - REMOTE_LABPC] ✓ SAVED batch_063_p125_p126.json (2 Qs in 50.8s)
[2026-11-11 16:29:23] [RemoteLab-1 - REMOTE_LABPC] Reparsing ACS\Highermath2ndPaper | batch_018_p35_p36.json (pages [35, 36]) ...
[2026-11-11 16:29:26] [Progress] Completed: 23/42 (54.8%) | Extracted: 46 Qs | Remaining: 19 | Rate: 6.6 b/min
[2026-11-11 16:29:31] [Progress] Completed: 23/42 (54.8%) | Extracted: 46 Qs | Remaining: 19 | Rate: 6.4 b/min
[2026-11-11 16:29:31] [RemoteLab-3 - REMOTE_LABPC] ✓ SAVED batch_067_p133_p134.json (2 Qs in 53.0s)
[2026-11-11 16:29:31] [RemoteLab-3 - REMOTE_LABPC] Reparsing ACS\Highermath2ndPaper | batch_020_p39_p40.json (pages [39, 40]) ...
[2026-11-11 16:29:36] [Progress] Completed: 24/42 (57.1%) | Extracted: 48 Qs | Remaining: 18 | Rate: 6.5 b/min
[2026-11-11 16:29:38] [RemoteLab-2 - REMOTE_LABPC] ✓ SAVED batch_069_p137_p138.json (2 Qs in 54.0s)
[2026-11-11 16:29:38] [RemoteLab-2 - REMOTE_LABPC] Reparsing ACS\Highermath2ndPaper | batch_021_p41_p42.json (pages [41, 42]) ...
[2026-11-11 16:29:39] [LocalWorker-1 - LOCAL_GPU] ✗ Attempt 1 failed on page_007: Unterminated string starting at: line 6 column 19 (char 129)
[2026-11-11 16:29:41] [Progress] Completed: 25/42 (59.5%) | Extracted: 50 Qs | Remaining: 17 | Rate: 6.6 b/min
[2026-11-11 16:29:45] [RemoteLab-4 - REMOTE_LABPC] ✓ SAVED batch_070_p139_p140.json (2 Qs in 53.8s)
[2026-11-11 16:29:45] [RemoteLab-4 - REMOTE_LABPC] Reparsing ACS\Highermath2ndPaper | batch_025_p49_p50.json (pages [49, 50]) ...
[2026-11-11 16:29:46] [Progress] Completed: 26/42 (61.9%) | Extracted: 52 Qs | Remaining: 16 | Rate: 6.8 b/min
[2026-11-11 16:29:51] [Progress] Completed: 26/42 (61.9%) | Extracted: 52 Qs | Remaining: 16 | Rate: 6.6 b/min
[2026-11-11 16:29:57] [Progress] Completed: 26/42 (61.9%) | Extracted: 52 Qs | Remaining: 16 | Rate: 6.5 b/min
[2026-11-11 16:30:02] [Progress] Completed: 26/42 (61.9%) | Extracted: 52 Qs | Remaining: 16 | Rate: 6.4 b/min
[2026-11-11 16:30:04] [LocalWorker-2 - LOCAL_GPU] ✓ SAVED batch_017_p33_p34.json (2 Qs in 49.9s)
[2026-11-11 16:30:04] [LocalWorker-2 - LOCAL_GPU] Reparsing ACS\Highermath2ndPaper | batch_032_p63_p64.json (pages [63, 64]) ...
[2026-11-11 16:30:07] [Progress] Completed: 27/42 (64.3%) | Extracted: 54 Qs | Remaining: 15 | Rate: 6.5 b/min
[2026-11-11 16:30:12] [Progress] Completed: 27/42 (64.3%) | Extracted: 54 Qs | Remaining: 15 | Rate: 6.3 b/min
[2026-11-11 16:30:14] [LocalWorker-1 - LOCAL_GPU] ✓ SAVED batch_004_p07_p08.json (2 Qs in 70.4s)
[2026-11-11 16:30:14] [LocalWorker-1 - LOCAL_GPU] Reparsing ACS\Highermath2ndPaper | batch_034_p67_p68.json (pages [67, 68]) ...
[2026-11-11 16:30:17] [Progress] Completed: 28/42 (66.7%) | Extracted: 56 Qs | Remaining: 14 | Rate: 6.4 b/min
[2026-11-11 16:30:22] [Progress] Completed: 28/42 (66.7%) | Extracted: 56 Qs | Remaining: 14 | Rate: 6.3 b/min
[2026-11-11 16:30:22] [RemoteLab-3 - REMOTE_LABPC] ✓ SAVED batch_020_p39_p40.json (2 Qs in 50.5s)
[2026-11-11 16:30:22] [RemoteLab-3 - REMOTE_LABPC] Reparsing ACS\Highermath2ndPaper | batch_036_p71_p72.json (pages [71, 72]) ...
[2026-11-11 16:30:27] [Progress] Completed: 29/42 (69.0%) | Extracted: 58 Qs | Remaining: 13 | Rate: 6.4 b/min
[2026-11-11 16:30:30] [RemoteLab-2 - REMOTE_LABPC] ✓ SAVED batch_021_p41_p42.json (2 Qs in 52.0s)
[2026-11-11 16:30:30] [RemoteLab-2 - REMOTE_LABPC] Reparsing ACS\Highermath2ndPaper | batch_037_p73_p74.json (pages [73, 74]) ...
[2026-11-11 16:30:32] [Progress] Completed: 30/42 (71.4%) | Extracted: 60 Qs | Remaining: 12 | Rate: 6.5 b/min
[2026-11-11 16:30:37] [Progress] Completed: 30/42 (71.4%) | Extracted: 60 Qs | Remaining: 12 | Rate: 6.4 b/min
[2026-11-11 16:30:37] [RemoteLab-1 - REMOTE_LABPC] ✓ SAVED batch_018_p35_p36.json (2 Qs in 74.3s)
[2026-11-11 16:30:37] [RemoteLab-1 - REMOTE_LABPC] Reparsing ACS\Highermath2ndPaper | batch_043_p85_p86.json (pages [85, 86]) ...
[2026-11-11 16:30:42] [Progress] Completed: 31/42 (73.8%) | Extracted: 62 Qs | Remaining: 11 | Rate: 6.5 b/min
[2026-11-11 16:30:47] [Progress] Completed: 31/42 (73.8%) | Extracted: 62 Qs | Remaining: 11 | Rate: 6.4 b/min
[2026-11-11 16:30:47] [RemoteLab-4 - REMOTE_LABPC] ✓ SAVED batch_025_p49_p50.json (2 Qs in 62.3s)
[2026-11-11 16:30:47] [RemoteLab-4 - REMOTE_LABPC] Reparsing ACS\Highermath2ndPaper | batch_044_p87_p88.json (pages [87, 88]) ...
[2026-11-11 16:30:52] [Progress] Completed: 32/42 (76.2%) | Extracted: 64 Qs | Remaining: 10 | Rate: 6.5 b/min
[2026-11-11 16:30:57] [Progress] Completed: 32/42 (76.2%) | Extracted: 64 Qs | Remaining: 10 | Rate: 6.4 b/min
[2026-11-11 16:31:02] [Progress] Completed: 32/42 (76.2%) | Extracted: 64 Qs | Remaining: 10 | Rate: 6.3 b/min
[2026-11-11 16:31:07] [Progress] Completed: 32/42 (76.2%) | Extracted: 64 Qs | Remaining: 10 | Rate: 6.2 b/min
[2026-11-11 16:31:12] [Progress] Completed: 32/42 (76.2%) | Extracted: 64 Qs | Remaining: 10 | Rate: 6.1 b/min
[2026-11-11 16:31:17] [Progress] Completed: 32/42 (76.2%) | Extracted: 64 Qs | Remaining: 10 | Rate: 6.0 b/min
[2026-11-11 16:31:19] [LocalWorker-2 - LOCAL_GPU] ✓ SAVED batch_032_p63_p64.json (2 Qs in 75.5s)
[2026-11-11 16:31:19] [LocalWorker-2 - LOCAL_GPU] Reparsing ACS\Highermath2ndPaper | batch_046_p91_p92.json (pages [91, 92]) ...
[2026-11-11 16:31:22] [Progress] Completed: 33/42 (78.6%) | Extracted: 66 Qs | Remaining: 9 | Rate: 6.1 b/min
[2026-11-11 16:31:27] [Progress] Completed: 33/42 (78.6%) | Extracted: 66 Qs | Remaining: 9 | Rate: 6.0 b/min
[2026-11-11 16:31:32] [Progress] Completed: 33/42 (78.6%) | Extracted: 66 Qs | Remaining: 9 | Rate: 5.9 b/min
[2026-11-11 16:31:35] [LocalWorker-1 - LOCAL_GPU] ✓ SAVED batch_034_p67_p68.json (2 Qs in 81.0s)
[2026-11-11 16:31:35] [LocalWorker-1 - LOCAL_GPU] Reparsing ACS\Highermath2ndPaper | batch_047_p93_p94.json (pages [93, 94]) ...
[2026-11-11 16:31:37] [Progress] Completed: 34/42 (81.0%) | Extracted: 68 Qs | Remaining: 8 | Rate: 6.0 b/min
[2026-11-11 16:31:37] [RemoteLab-3 - REMOTE_LABPC] ✓ SAVED batch_036_p71_p72.json (2 Qs in 75.4s)
[2026-11-11 16:31:37] [RemoteLab-3 - REMOTE_LABPC] Reparsing ACS\Highermath2ndPaper | batch_049_p97_p98.json (pages [97, 98]) ...
[2026-11-11 16:31:42] [Progress] Completed: 35/42 (83.3%) | Extracted: 70 Qs | Remaining: 7 | Rate: 6.1 b/min
[2026-11-11 16:31:46] [RemoteLab-2 - REMOTE_LABPC] ✓ SAVED batch_037_p73_p74.json (2 Qs in 76.7s)
[2026-11-11 16:31:46] [RemoteLab-2 - REMOTE_LABPC] Reparsing ACS\Highermath2ndPaper | batch_053_p105_p106.json (pages [105, 106]) ...
[2026-11-11 16:31:47] [Progress] Completed: 36/42 (85.7%) | Extracted: 72 Qs | Remaining: 6 | Rate: 6.2 b/min
[2026-11-11 16:31:52] [Progress] Completed: 36/42 (85.7%) | Extracted: 72 Qs | Remaining: 6 | Rate: 6.1 b/min
[2026-11-11 16:31:56] [RemoteLab-1 - REMOTE_LABPC] ✓ SAVED batch_043_p85_p86.json (2 Qs in 78.2s)
[2026-11-11 16:31:57] [Progress] Completed: 37/42 (88.1%) | Extracted: 74 Qs | Remaining: 5 | Rate: 6.1 b/min
[2026-11-11 16:32:02] [Progress] Completed: 37/42 (88.1%) | Extracted: 74 Qs | Remaining: 5 | Rate: 6.1 b/min
[2026-11-11 16:32:02] [RemoteLab-4 - REMOTE_LABPC] ✓ SAVED batch_044_p87_p88.json (2 Qs in 75.5s)
[2026-11-11 16:32:07] [Progress] Completed: 38/42 (90.5%) | Extracted: 76 Qs | Remaining: 4 | Rate: 6.1 b/min
[2026-11-11 16:32:12] [Progress] Completed: 38/42 (90.5%) | Extracted: 76 Qs | Remaining: 4 | Rate: 6.1 b/min
[2026-11-11 16:32:17] [Progress] Completed: 38/42 (90.5%) | Extracted: 76 Qs | Remaining: 4 | Rate: 6.0 b/min
[2026-11-11 16:32:22] [Progress] Completed: 38/42 (90.5%) | Extracted: 76 Qs | Remaining: 4 | Rate: 5.9 b/min
[2026-11-11 16:32:23] [LocalWorker-2 - LOCAL_GPU] ✗ Attempt 1 failed on page_091: Unterminated string starting at: line 6 column 19 (char 133)
[2026-11-11 16:32:27] [Progress] Completed: 38/42 (90.5%) | Extracted: 76 Qs | Remaining: 4 | Rate: 5.8 b/min
[2026-11-11 16:32:29] [RemoteLab-3 - REMOTE_LABPC] ✓ SAVED batch_049_p97_p98.json (2 Qs in 51.8s)
[2026-11-11 16:32:32] [Progress] Completed: 39/42 (92.9%) | Extracted: 78 Qs | Remaining: 3 | Rate: 5.9 b/min
[2026-11-11 16:32:36] [RemoteLab-2 - REMOTE_LABPC] ✓ SAVED batch_053_p105_p106.json (2 Qs in 49.5s)
[2026-11-11 16:32:37] [Progress] Completed: 40/42 (95.2%) | Extracted: 80 Qs | Remaining: 2 | Rate: 6.0 b/min
[2026-11-11 16:32:42] [Progress] Completed: 40/42 (95.2%) | Extracted: 80 Qs | Remaining: 2 | Rate: 5.9 b/min
[2026-11-11 16:32:47] [Progress] Completed: 40/42 (95.2%) | Extracted: 80 Qs | Remaining: 2 | Rate: 5.8 b/min
[2026-11-11 16:32:52] [Progress] Completed: 40/42 (95.2%) | Extracted: 80 Qs | Remaining: 2 | Rate: 5.8 b/min
[2026-11-11 16:32:57] [Progress] Completed: 40/42 (95.2%) | Extracted: 80 Qs | Remaining: 2 | Rate: 5.7 b/min
[2026-11-11 16:33:02] [Progress] Completed: 40/42 (95.2%) | Extracted: 80 Qs | Remaining: 2 | Rate: 5.6 b/min
[2026-11-11 16:33:07] [Progress] Completed: 40/42 (95.2%) | Extracted: 80 Qs | Remaining: 2 | Rate: 5.6 b/min
[2026-11-11 16:33:12] [Progress] Completed: 40/42 (95.2%) | Extracted: 80 Qs | Remaining: 2 | Rate: 5.5 b/min
[2026-11-11 16:33:17] [Progress] Completed: 40/42 (95.2%) | Extracted: 80 Qs | Remaining: 2 | Rate: 5.4 b/min
[2026-11-11 16:33:22] [Progress] Completed: 40/42 (95.2%) | Extracted: 80 Qs | Remaining: 2 | Rate: 5.4 b/min
[2026-11-11 16:33:27] [Progress] Completed: 40/42 (95.2%) | Extracted: 80 Qs | Remaining: 2 | Rate: 5.3 b/min
[2026-11-11 16:33:32] [Progress] Completed: 40/42 (95.2%) | Extracted: 80 Qs | Remaining: 2 | Rate: 5.3 b/min
[2026-11-11 16:33:37] [Progress] Completed: 40/42 (95.2%) | Extracted: 80 Qs | Remaining: 2 | Rate: 5.2 b/min
[2026-11-11 16:33:42] [Progress] Completed: 40/42 (95.2%) | Extracted: 80 Qs | Remaining: 2 | Rate: 5.1 b/min
[2026-11-11 16:33:43] [LocalWorker-1 - LOCAL_GPU] ✗ Attempt 1 failed on page_094: Unterminated string starting at: line 6 column 19 (char 129)
[2026-11-11 16:33:47] [Progress] Completed: 40/42 (95.2%) | Extracted: 80 Qs | Remaining: 2 | Rate: 5.1 b/min
[2026-11-11 16:33:52] [Progress] Completed: 40/42 (95.2%) | Extracted: 80 Qs | Remaining: 2 | Rate: 5.0 b/min
[2026-11-11 16:33:57] [Progress] Completed: 40/42 (95.2%) | Extracted: 80 Qs | Remaining: 2 | Rate: 5.0 b/min
[2026-11-11 16:34:02] [Progress] Completed: 40/42 (95.2%) | Extracted: 80 Qs | Remaining: 2 | Rate: 4.9 b/min
[2026-11-11 16:34:07] [Progress] Completed: 40/42 (95.2%) | Extracted: 80 Qs | Remaining: 2 | Rate: 4.9 b/min
[2026-11-11 16:34:12] [Progress] Completed: 40/42 (95.2%) | Extracted: 80 Qs | Remaining: 2 | Rate: 4.8 b/min
[2026-11-11 16:34:15] [LocalWorker-2 - LOCAL_GPU] ✓ SAVED batch_046_p91_p92.json (2 Qs in 176.1s)
[2026-11-11 16:34:17] [Progress] Completed: 41/42 (97.6%) | Extracted: 82 Qs | Remaining: 1 | Rate: 4.9 b/min
[2026-11-11 16:34:22] [Progress] Completed: 41/42 (97.6%) | Extracted: 82 Qs | Remaining: 1 | Rate: 4.9 b/min
[2026-11-11 16:34:27] [Progress] Completed: 41/42 (97.6%) | Extracted: 82 Qs | Remaining: 1 | Rate: 4.8 b/min
[2026-11-11 16:34:32] [Progress] Completed: 41/42 (97.6%) | Extracted: 82 Qs | Remaining: 1 | Rate: 4.8 b/min
[2026-11-11 16:34:37] [Progress] Completed: 41/42 (97.6%) | Extracted: 82 Qs | Remaining: 1 | Rate: 4.7 b/min
[2026-11-11 16:34:42] [Progress] Completed: 41/42 (97.6%) | Extracted: 82 Qs | Remaining: 1 | Rate: 4.7 b/min
[2026-11-11 16:34:47] [Progress] Completed: 41/42 (97.6%) | Extracted: 82 Qs | Remaining: 1 | Rate: 4.6 b/min
[2026-11-11 16:34:52] [Progress] Completed: 41/42 (97.6%) | Extracted: 82 Qs | Remaining: 1 | Rate: 4.6 b/min
[2026-11-11 16:34:57] [Progress] Completed: 41/42 (97.6%) | Extracted: 82 Qs | Remaining: 1 | Rate: 4.5 b/min
[2026-11-11 16:34:58] [LocalWorker-1 - LOCAL_GPU] ✗ Attempt 2 failed on page_094: Unterminated string starting at: line 6 column 19 (char 129)
[2026-11-11 16:35:00] [LocalWorker-1 - LOCAL_GPU] [FAIL] Gave up on batch_047_p93_p94.json
[2026-11-11 16:35:02] [Progress] Completed: 42/42 (100.0%) | Extracted: 82 Qs | Remaining: 0 | Rate: 4.6 b/min
[2026-11-11 16:35:03] ================================================================================
[2026-11-11 16:35:03] All worker threads finished in 547.1 seconds.
[2026-11-11 16:35:03] Total Batches Reparsed: 41
[2026-11-11 16:35:03] Total Questions Saved:   82
[2026-11-11 16:35:03] Total Failures:          1
[2026-11-11 16:35:03] ================================================================================
```

### 4.7 Book Scan Parsing Pipeline Log (`parsing_pipeline.log` — 100% Complete)

**Source:** `D:\Prep404\Prep404_Datasets\tools_extracted_data\parsing_pipeline.log` | **Included Lines:** `1,273`

```text
[2026-11-11 15:23:00] Initialized Work Queue: 369 remaining unparsed pages to process.
[2026-11-11 15:23:00] [LocalWorker-1 - LOCAL_GPU] Starting Engineering qn Bank\Physics 2nd paper | page_067 ...
[2026-11-11 15:23:00] [RemoteLab-1 - REMOTE_LABPC] Starting Toefl\Gramnar Review | page_119 ...
[2026-11-11 15:23:00] [RemoteLab-2 - REMOTE_LABPC] Starting Toefl\Gramnar Review | page_120 ...
[2026-11-11 15:23:00] [LocalWorker-2 - LOCAL_GPU] Starting Toefl\Gramnar Review | page_118 ...

[2026-11-11 15:23:00] [RemoteLab-3 - REMOTE_LABPC] Starting Toefl\Gramnar Review | page_121 ...
0).
[2026-11-11 15:23:05] [Progress] Completed: 0/369 (0.0%) | Extracted: 0 Qs | Remaining: 369 | Rate: 0.0 p/min
[2026-11-11 15:23:10] [Progress] Completed: 0/369 (0.0%) | Extracted: 0 Qs | Remaining: 369 | Rate: 0.0 p/min
[2026-11-11 15:23:15] [Progress] Completed: 0/369 (0.0%) | Extracted: 0 Qs | Remaining: 369 | Rate: 0.0 p/min
[2026-11-11 15:23:18] [RemoteLab-3 - REMOTE_LABPC] ✓ SAVED batch_121_p121.json (1 Qs in 18.6s)
[2026-11-11 15:23:18] [RemoteLab-3 - REMOTE_LABPC] Starting Toefl\Gramnar Review | page_123 ...
[2026-11-11 15:23:20] [Progress] Completed: 1/369 (0.3%) | Extracted: 1 Qs | Remaining: 368 | Rate: 3.0 p/min
[2026-11-11 15:23:25] [Progress] Completed: 1/369 (0.3%) | Extracted: 1 Qs | Remaining: 368 | Rate: 2.4 p/min
[2026-11-11 15:23:27] [RemoteLab-1 - REMOTE_LABPC] ✓ SAVED batch_119_p119.json (1 Qs in 26.9s)
[2026-11-11 15:23:27] [RemoteLab-1 - REMOTE_LABPC] Starting Toefl\Gramnar Review | page_124 ...
[2026-11-11 15:23:30] [Progress] Completed: 2/369 (0.5%) | Extracted: 2 Qs | Remaining: 367 | Rate: 4.0 p/min
[2026-11-11 15:23:33] [LocalWorker-2 - LOCAL_GPU] ✓ SAVED batch_118_p118.json (1 Qs in 33.2s)
[2026-11-11 15:23:33] [LocalWorker-2 - LOCAL_GPU] Starting Toefl\Gramnar Review | page_125 ...
[2026-11-11 15:23:33] [RemoteLab-2 - REMOTE_LABPC] ✓ SAVED batch_120_p120.json (1 Qs in 33.4s)
[2026-11-11 15:23:33] [RemoteLab-2 - REMOTE_LABPC] Starting Toefl\Gramnar Review | page_126 ...
[2026-11-11 15:23:35] [Progress] Completed: 4/369 (1.1%) | Extracted: 4 Qs | Remaining: 365 | Rate: 6.9 p/min
[2026-11-11 15:23:39] [RemoteLab-4 - REMOTE_LABPC] ✓ SAVED batch_122_p122.json (1 Qs in 39.7s)
[2026-11-11 15:23:39] [RemoteLab-4 - REMOTE_LABPC] Starting Toefl\Gramnar Review | page_127 ...
[2026-11-11 15:23:40] [Progress] Completed: 5/369 (1.4%) | Extracted: 5 Qs | Remaining: 364 | Rate: 7.5 p/min
[2026-11-11 15:23:45] [Progress] Completed: 5/369 (1.4%) | Extracted: 5 Qs | Remaining: 364 | Rate: 6.7 p/min
[2026-11-11 15:23:45] [RemoteLab-3 - REMOTE_LABPC] ✓ SAVED batch_123_p123.json (1 Qs in 27.1s)
[2026-11-11 15:23:45] [RemoteLab-3 - REMOTE_LABPC] Starting Toefl\Gramnar Review | page_128 ...
[2026-11-11 15:23:50] [Progress] Completed: 6/369 (1.6%) | Extracted: 6 Qs | Remaining: 363 | Rate: 7.2 p/min
[2026-11-11 15:23:52] [RemoteLab-1 - REMOTE_LABPC] ✓ SAVED batch_124_p124.json (1 Qs in 25.6s)
[2026-11-11 15:23:52] [RemoteLab-1 - REMOTE_LABPC] Starting Toefl\Gramnar Review | page_129 ...
[2026-11-11 15:23:55] [Progress] Completed: 7/369 (1.9%) | Extracted: 7 Qs | Remaining: 362 | Rate: 7.6 p/min
[2026-11-11 15:24:00] [Progress] Completed: 7/369 (1.9%) | Extracted: 7 Qs | Remaining: 362 | Rate: 7.0 p/min
[2026-11-11 15:24:02] [RemoteLab-2 - REMOTE_LABPC] ✓ SAVED batch_126_p126.json (1 Qs in 28.9s)
[2026-11-11 15:24:02] [RemoteLab-2 - REMOTE_LABPC] Starting Toefl\Gramnar Review | page_130 ...
[2026-11-11 15:24:05] [Progress] Completed: 8/369 (2.2%) | Extracted: 8 Qs | Remaining: 361 | Rate: 7.4 p/min
[2026-11-11 15:24:08] [RemoteLab-4 - REMOTE_LABPC] ✓ SAVED batch_127_p127.json (1 Qs in 28.9s)
[2026-11-11 15:24:08] [RemoteLab-4 - REMOTE_LABPC] Starting Toefl\Gramnar Review | page_131 ...
[2026-11-11 15:24:09] [LocalWorker-1 - LOCAL_GPU] ✓ SAVED batch_067_p67.json (1 Qs in 69.4s)
[2026-11-11 15:24:09] [LocalWorker-1 - LOCAL_GPU] Starting Toefl\Gramnar Review | page_132 ...
[2026-11-11 15:24:10] [Progress] Completed: 10/369 (2.7%) | Extracted: 10 Qs | Remaining: 359 | Rate: 8.6 p/min
[2026-11-11 15:24:15] [Progress] Completed: 10/369 (2.7%) | Extracted: 10 Qs | Remaining: 359 | Rate: 8.0 p/min
[2026-11-11 15:24:16] [RemoteLab-3 - REMOTE_LABPC] ✓ SAVED batch_128_p128.json (1 Qs in 30.2s)
[2026-11-11 15:24:16] [RemoteLab-3 - REMOTE_LABPC] Starting Toefl\Gramnar Review | page_133 ...
[2026-11-11 15:24:20] [Progress] Completed: 11/369 (3.0%) | Extracted: 11 Qs | Remaining: 358 | Rate: 8.2 p/min
[2026-11-11 15:24:21] [RemoteLab-2 - REMOTE_LABPC] ✓ SAVED batch_130_p130.json (1 Qs in 19.0s)
[2026-11-11 15:24:21] [RemoteLab-2 - REMOTE_LABPC] Starting Toefl\Gramnar Review | page_134 ...
[2026-11-11 15:24:25] [Progress] Completed: 12/369 (3.3%) | Extracted: 12 Qs | Remaining: 357 | Rate: 8.5 p/min
[2026-11-11 15:24:30] [RemoteLab-4 - REMOTE_LABPC] ✓ SAVED batch_131_p131.json (1 Qs in 21.3s)
[2026-11-11 15:24:30] [RemoteLab-4 - REMOTE_LABPC] Starting Toefl\Gramnar Review | page_135 ...
[2026-11-11 15:24:30] [Progress] Completed: 13/369 (3.5%) | Extracted: 13 Qs | Remaining: 356 | Rate: 8.7 p/min
[2026-11-11 15:24:35] [Progress] Completed: 13/369 (3.5%) | Extracted: 13 Qs | Remaining: 356 | Rate: 8.2 p/min
[2026-11-11 15:24:35] [LocalWorker-2 - LOCAL_GPU] ✓ SAVED batch_125_p125.json (1 Qs in 62.0s)
[2026-11-11 15:24:35] [LocalWorker-2 - LOCAL_GPU] Starting Toefl\Gramnar Review | page_136 ...
[2026-11-11 15:24:37] [RemoteLab-3 - REMOTE_LABPC] ✓ SAVED batch_133_p133.json (1 Qs in 21.2s)
[2026-11-11 15:24:37] [RemoteLab-3 - REMOTE_LABPC] Starting Toefl\Gramnar Review | page_137 ...
[2026-11-11 15:24:40] [Progress] Completed: 15/369 (4.1%) | Extracted: 15 Qs | Remaining: 354 | Rate: 9.0 p/min
[2026-11-11 15:24:43] [RemoteLab-1 - REMOTE_LABPC] ✓ SAVED batch_129_p129.json (1 Qs in 50.6s)
[2026-11-11 15:24:43] [RemoteLab-1 - REMOTE_LABPC] Starting Toefl\Gramnar Review | page_138 ...
[2026-11-11 15:24:45] [Progress] Completed: 16/369 (4.3%) | Extracted: 16 Qs | Remaining: 353 | Rate: 9.1 p/min
[2026-11-11 15:24:48] [RemoteLab-2 - REMOTE_LABPC] ✓ SAVED batch_134_p134.json (1 Qs in 26.8s)
[2026-11-11 15:24:48] [RemoteLab-2 - REMOTE_LABPC] Starting Physics Text Book\Part 1 | page_001 ...
[2026-11-11 15:24:50] [Progress] Completed: 17/369 (4.6%) | Extracted: 17 Qs | Remaining: 352 | Rate: 9.3 p/min
[2026-11-11 15:24:55] [Progress] Completed: 17/369 (4.6%) | Extracted: 17 Qs | Remaining: 352 | Rate: 8.9 p/min
[2026-11-11 15:24:56] [RemoteLab-4 - REMOTE_LABPC] ✓ SAVED batch_135_p135.json (1 Qs in 25.9s)
[2026-11-11 15:24:56] [RemoteLab-4 - REMOTE_LABPC] Starting Physics Text Book\Part 1 | page_002 ...
[2026-11-11 15:25:00] [Progress] Completed: 18/369 (4.9%) | Extracted: 18 Qs | Remaining: 351 | Rate: 9.0 p/min
[2026-11-11 15:25:02] [RemoteLab-3 - REMOTE_LABPC] ✓ SAVED batch_137_p137.json (1 Qs in 25.1s)
[2026-11-11 15:25:02] [RemoteLab-3 - REMOTE_LABPC] Starting Physics Text Book\Part 1 | page_003 ...
[2026-11-11 15:25:05] [Progress] Completed: 19/369 (5.1%) | Extracted: 19 Qs | Remaining: 350 | Rate: 9.1 p/min
[2026-11-11 15:25:08] [RemoteLab-1 - REMOTE_LABPC] ✓ SAVED batch_138_p138.json (1 Qs in 25.0s)
[2026-11-11 15:25:08] [RemoteLab-1 - REMOTE_LABPC] Starting Physics Text Book\Part 1 | page_004 ...
[2026-11-11 15:25:10] [Progress] Completed: 20/369 (5.4%) | Extracted: 20 Qs | Remaining: 349 | Rate: 9.2 p/min
[2026-11-11 15:25:10] [LocalWorker-1 - LOCAL_GPU] ✓ SAVED batch_132_p132.json (1 Qs in 60.8s)
[2026-11-11 15:25:10] [LocalWorker-1 - LOCAL_GPU] Starting Physics Text Book\Part 1 | page_005 ...
[2026-11-11 15:25:15] [Progress] Completed: 21/369 (5.7%) | Extracted: 21 Qs | Remaining: 348 | Rate: 9.3 p/min
[2026-11-11 15:25:16] [RemoteLab-2 - REMOTE_LABPC] ✓ SAVED batch_001_p01.json (1 Qs in 27.9s)
[2026-11-11 15:25:16] [RemoteLab-2 - REMOTE_LABPC] Starting Physics Text Book\Part 1 | page_006 ...
[2026-11-11 15:25:20] [Progress] Completed: 22/369 (6.0%) | Extracted: 22 Qs | Remaining: 347 | Rate: 9.4 p/min
[2026-11-11 15:25:24] [RemoteLab-4 - REMOTE_LABPC] ✓ SAVED batch_002_p02.json (1 Qs in 28.6s)
[2026-11-11 15:25:24] [RemoteLab-4 - REMOTE_LABPC] Starting Physics Text Book\Part 1 | page_007 ...
[2026-11-11 15:25:25] [Progress] Completed: 23/369 (6.2%) | Extracted: 23 Qs | Remaining: 346 | Rate: 9.5 p/min
[2026-11-11 15:25:30] [Progress] Completed: 23/369 (6.2%) | Extracted: 23 Qs | Remaining: 346 | Rate: 9.2 p/min
[2026-11-11 15:25:31] [RemoteLab-3 - REMOTE_LABPC] ✓ SAVED batch_003_p03.json (1 Qs in 29.5s)
[2026-11-11 15:25:31] [RemoteLab-3 - REMOTE_LABPC] Starting Physics Text Book\Part 1 | page_008 ...
[2026-11-11 15:25:35] [Progress] Completed: 24/369 (6.5%) | Extracted: 24 Qs | Remaining: 345 | Rate: 9.3 p/min
[2026-11-11 15:25:39] [RemoteLab-1 - REMOTE_LABPC] ✓ SAVED batch_004_p04.json (1 Qs in 30.9s)
[2026-11-11 15:25:39] [RemoteLab-1 - REMOTE_LABPC] Starting Physics Text Book\Part 1 | page_009 ...
[2026-11-11 15:25:40] [Progress] Completed: 25/369 (6.8%) | Extracted: 25 Qs | Remaining: 344 | Rate: 9.4 p/min
[2026-11-11 15:25:45] [Progress] Completed: 25/369 (6.8%) | Extracted: 25 Qs | Remaining: 344 | Rate: 9.1 p/min
[2026-11-11 15:25:45] [LocalWorker-2 - LOCAL_GPU] ✓ SAVED batch_136_p136.json (1 Qs in 69.9s)
[2026-11-11 15:25:45] [LocalWorker-2 - LOCAL_GPU] Starting Physics Text Book\Part 1 | page_010 ...
[2026-11-11 15:25:46] [RemoteLab-2 - REMOTE_LABPC] ✓ SAVED batch_006_p06.json (1 Qs in 30.3s)
[2026-11-11 15:25:46] [RemoteLab-2 - REMOTE_LABPC] Starting Physics Text Book\Part 1 | page_011 ...
[2026-11-11 15:25:50] [Progress] Completed: 27/369 (7.3%) | Extracted: 27 Qs | Remaining: 342 | Rate: 9.5 p/min
[2026-11-11 15:25:55] [Progress] Completed: 27/369 (7.3%) | Extracted: 27 Qs | Remaining: 342 | Rate: 9.3 p/min
[2026-11-11 15:25:55] [RemoteLab-4 - REMOTE_LABPC] ✓ SAVED batch_007_p07.json (1 Qs in 31.0s)
[2026-11-11 15:25:55] [RemoteLab-4 - REMOTE_LABPC] Starting Physics Text Book\Part 1 | page_012 ...
[2026-11-11 15:26:00] [Progress] Completed: 28/369 (7.6%) | Extracted: 28 Qs | Remaining: 341 | Rate: 9.3 p/min
[2026-11-11 15:26:05] [Progress] Completed: 28/369 (7.6%) | Extracted: 28 Qs | Remaining: 341 | Rate: 9.1 p/min
[2026-11-11 15:26:08] [RemoteLab-3 - REMOTE_LABPC] ✓ SAVED batch_008_p08.json (1 Qs in 37.2s)
[2026-11-11 15:26:08] [RemoteLab-3 - REMOTE_LABPC] Starting Physics 1st Paper\Chapter 3 | page_001 ...
[2026-11-11 15:26:10] [Progress] Completed: 29/369 (7.9%) | Extracted: 29 Qs | Remaining: 340 | Rate: 9.2 p/min
[2026-11-11 15:26:15] [Progress] Completed: 29/369 (7.9%) | Extracted: 29 Qs | Remaining: 340 | Rate: 8.9 p/min
[2026-11-11 15:26:17] [RemoteLab-1 - REMOTE_LABPC] ✓ SAVED batch_009_p09.json (1 Qs in 37.9s)
[2026-11-11 15:26:17] [RemoteLab-1 - REMOTE_LABPC] Starting Physics 1st Paper\Chapter 3 | page_002 ...
[2026-11-11 15:26:20] [Progress] Completed: 30/369 (8.1%) | Extracted: 30 Qs | Remaining: 339 | Rate: 9.0 p/min
[2026-11-11 15:26:25] [Progress] Completed: 30/369 (8.1%) | Extracted: 30 Qs | Remaining: 339 | Rate: 8.8 p/min
[2026-11-11 15:26:26] [RemoteLab-2 - REMOTE_LABPC] ✓ SAVED batch_011_p11.json (1 Qs in 40.0s)
[2026-11-11 15:26:26] [RemoteLab-2 - REMOTE_LABPC] Starting Physics 1st Paper\Chapter 3 | page_003 ...
[2026-11-11 15:26:30] [Progress] Completed: 31/369 (8.4%) | Extracted: 31 Qs | Remaining: 338 | Rate: 8.8 p/min
[2026-11-11 15:26:35] [Progress] Completed: 31/369 (8.4%) | Extracted: 31 Qs | Remaining: 338 | Rate: 8.6 p/min
[2026-11-11 15:26:35] [RemoteLab-4 - REMOTE_LABPC] ✓ SAVED batch_012_p12.json (1 Qs in 39.8s)
[2026-11-11 15:26:35] [RemoteLab-4 - REMOTE_LABPC] Starting Physics 1st Paper\Chapter 3 | page_004 ...
[2026-11-11 15:26:40] [Progress] Completed: 32/369 (8.7%) | Extracted: 32 Qs | Remaining: 337 | Rate: 8.7 p/min
[2026-11-11 15:26:45] [LocalWorker-1 - LOCAL_GPU] ✓ SAVED batch_005_p05.json (1 Qs in 95.0s)
[2026-11-11 15:26:45] [LocalWorker-1 - LOCAL_GPU] Starting Physics 1st Paper\Chapter 3 | page_005 ...
[2026-11-11 15:26:45] [Progress] Completed: 33/369 (8.9%) | Extracted: 33 Qs | Remaining: 336 | Rate: 8.8 p/min
[2026-11-11 15:26:50] [Progress] Completed: 33/369 (8.9%) | Extracted: 33 Qs | Remaining: 336 | Rate: 8.6 p/min
[2026-11-11 15:26:51] [RemoteLab-3 - REMOTE_LABPC] ✓ SAVED batch_001_p01.json (1 Qs in 42.2s)
[2026-11-11 15:26:51] [RemoteLab-3 - REMOTE_LABPC] Starting Physics 1st Paper\Chapter 3 | page_006 ...
[2026-11-11 15:26:55] [Progress] Completed: 34/369 (9.2%) | Extracted: 34 Qs | Remaining: 335 | Rate: 8.7 p/min
[2026-11-11 15:26:56] [RemoteLab-1 - REMOTE_LABPC] ✓ SAVED batch_002_p02.json (1 Qs in 39.5s)
[2026-11-11 15:26:56] [RemoteLab-1 - REMOTE_LABPC] Starting Physics 1st Paper\Chapter 3 | page_007 ...
[2026-11-11 15:27:00] [Progress] Completed: 35/369 (9.5%) | Extracted: 35 Qs | Remaining: 334 | Rate: 8.7 p/min
[2026-11-11 15:27:05] [Progress] Completed: 35/369 (9.5%) | Extracted: 35 Qs | Remaining: 334 | Rate: 8.6 p/min
[2026-11-11 15:27:07] [RemoteLab-2 - REMOTE_LABPC] ✓ SAVED batch_003_p03.json (1 Qs in 40.6s)
[2026-11-11 15:27:07] [RemoteLab-2 - REMOTE_LABPC] Starting Physics 1st Paper\Chapter 3 | page_008 ...
[2026-11-11 15:27:10] [Progress] Completed: 36/369 (9.8%) | Extracted: 36 Qs | Remaining: 333 | Rate: 8.6 p/min
[2026-11-11 15:27:15] [Progress] Completed: 36/369 (9.8%) | Extracted: 36 Qs | Remaining: 333 | Rate: 8.5 p/min
[2026-11-11 15:27:15] [RemoteLab-4 - REMOTE_LABPC] ✓ SAVED batch_004_p04.json (1 Qs in 40.2s)
[2026-11-11 15:27:15] [RemoteLab-4 - REMOTE_LABPC] Starting Physics 1st Paper\Chapter 3 | page_009 ...
[2026-11-11 15:27:20] [Progress] Completed: 37/369 (10.0%) | Extracted: 37 Qs | Remaining: 332 | Rate: 8.5 p/min
[2026-11-11 15:27:25] [Progress] Completed: 37/369 (10.0%) | Extracted: 37 Qs | Remaining: 332 | Rate: 8.4 p/min
[2026-11-11 15:27:26] [RemoteLab-3 - REMOTE_LABPC] ✓ SAVED batch_006_p06.json (1 Qs in 35.3s)
[2026-11-11 15:27:26] [RemoteLab-3 - REMOTE_LABPC] Starting Physics 1st Paper\Chapter 3 | page_010 ...
[2026-11-11 15:27:30] [Progress] Completed: 38/369 (10.3%) | Extracted: 38 Qs | Remaining: 331 | Rate: 8.4 p/min
[2026-11-11 15:27:32] [LocalWorker-2 - LOCAL_GPU] ✓ SAVED batch_010_p10.json (1 Qs in 106.8s)
[2026-11-11 15:27:32] [LocalWorker-2 - LOCAL_GPU] Starting Physics 1st Paper\Chapter 4 | page_001 ...
[2026-11-11 15:27:34] [RemoteLab-1 - REMOTE_LABPC] ✓ SAVED batch_007_p07.json (1 Qs in 38.3s)
[2026-11-11 15:27:34] [RemoteLab-1 - REMOTE_LABPC] Starting Physics 1st Paper\Chapter 4 | page_002 ...
[2026-11-11 15:27:35] [Progress] Completed: 40/369 (10.8%) | Extracted: 40 Qs | Remaining: 329 | Rate: 8.7 p/min
[2026-11-11 15:27:40] [Progress] Completed: 40/369 (10.8%) | Extracted: 40 Qs | Remaining: 329 | Rate: 8.6 p/min
[2026-11-11 15:27:44] [RemoteLab-2 - REMOTE_LABPC] ✓ SAVED batch_008_p08.json (1 Qs in 37.9s)
[2026-11-11 15:27:44] [RemoteLab-2 - REMOTE_LABPC] Starting Physics 1st Paper\Chapter 4 | page_003 ...
[2026-11-11 15:27:45] [Progress] Completed: 41/369 (11.1%) | Extracted: 41 Qs | Remaining: 328 | Rate: 8.6 p/min
[2026-11-11 15:27:50] [Progress] Completed: 41/369 (11.1%) | Extracted: 41 Qs | Remaining: 328 | Rate: 8.5 p/min
[2026-11-11 15:27:55] [Progress] Completed: 41/369 (11.1%) | Extracted: 41 Qs | Remaining: 328 | Rate: 8.3 p/min
[2026-11-11 15:27:57] [RemoteLab-4 - REMOTE_LABPC] ✓ SAVED batch_009_p09.json (1 Qs in 42.0s)
[2026-11-11 15:27:57] [RemoteLab-4 - REMOTE_LABPC] Starting Physics 1st Paper\Chapter 4 | page_004 ...
[2026-11-11 15:28:00] [Progress] Completed: 42/369 (11.4%) | Extracted: 42 Qs | Remaining: 327 | Rate: 8.4 p/min
[2026-11-11 15:28:04] [RemoteLab-3 - REMOTE_LABPC] ✓ SAVED batch_010_p10.json (1 Qs in 37.5s)
[2026-11-11 15:28:04] [RemoteLab-3 - REMOTE_LABPC] Starting Physics 1st Paper\Chapter 4 | page_005 ...
[2026-11-11 15:28:05] [Progress] Completed: 43/369 (11.7%) | Extracted: 43 Qs | Remaining: 326 | Rate: 8.4 p/min
[2026-11-11 15:28:06] [LocalWorker-1 - LOCAL_GPU] ✓ SAVED batch_005_p05.json (1 Qs in 81.0s)
[2026-11-11 15:28:06] [LocalWorker-1 - LOCAL_GPU] Starting Physics 1st Paper\Chapter 4 | page_006 ...
[2026-11-11 15:28:10] [Progress] Completed: 44/369 (11.9%) | Extracted: 44 Qs | Remaining: 325 | Rate: 8.5 p/min
[2026-11-11 15:28:15] [Progress] Completed: 44/369 (11.9%) | Extracted: 44 Qs | Remaining: 325 | Rate: 8.4 p/min
[2026-11-11 15:28:20] [RemoteLab-1 - REMOTE_LABPC] ✓ SAVED batch_002_p02.json (1 Qs in 45.1s)
[2026-11-11 15:28:20] [RemoteLab-1 - REMOTE_LABPC] Starting Physics 1st Paper\Chapter 4 | page_007 ...
[2026-11-11 15:28:20] [Progress] Completed: 45/369 (12.2%) | Extracted: 45 Qs | Remaining: 324 | Rate: 8.4 p/min
[2026-11-11 15:28:25] [Progress] Completed: 45/369 (12.2%) | Extracted: 45 Qs | Remaining: 324 | Rate: 8.3 p/min
[2026-11-11 15:28:29] [RemoteLab-2 - REMOTE_LABPC] ✓ SAVED batch_003_p03.json (1 Qs in 44.2s)
[2026-11-11 15:28:29] [RemoteLab-2 - REMOTE_LABPC] Starting Physics 1st Paper\Chapter 4 | page_008 ...
[2026-11-11 15:28:30] [Progress] Completed: 46/369 (12.5%) | Extracted: 46 Qs | Remaining: 323 | Rate: 8.4 p/min
[2026-11-11 15:28:35] [Progress] Completed: 46/369 (12.5%) | Extracted: 46 Qs | Remaining: 323 | Rate: 8.2 p/min
[2026-11-11 15:28:36] [RemoteLab-4 - REMOTE_LABPC] ✓ SAVED batch_004_p04.json (1 Qs in 39.4s)
[2026-11-11 15:28:36] [RemoteLab-4 - REMOTE_LABPC] Starting Physics 1st Paper\Chapter 4 | page_009 ...
[2026-11-11 15:28:40] [Progress] Completed: 47/369 (12.7%) | Extracted: 47 Qs | Remaining: 322 | Rate: 8.3 p/min
[2026-11-11 15:28:45] [Progress] Completed: 47/369 (12.7%) | Extracted: 47 Qs | Remaining: 322 | Rate: 8.2 p/min
[2026-11-11 15:28:50] [Progress] Completed: 47/369 (12.7%) | Extracted: 47 Qs | Remaining: 322 | Rate: 8.0 p/min
[2026-11-11 15:28:53] [RemoteLab-3 - REMOTE_LABPC] ✗ Attempt 1 failed for page_005: Unterminated string starting at: line 12 column 35 (char 1108)
[2026-11-11 15:28:55] [Progress] Completed: 47/369 (12.7%) | Extracted: 47 Qs | Remaining: 322 | Rate: 7.9 p/min
[2026-11-11 15:29:00] [Progress] Completed: 47/369 (12.7%) | Extracted: 47 Qs | Remaining: 322 | Rate: 7.8 p/min
[2026-11-11 15:29:05] [Progress] Completed: 47/369 (12.7%) | Extracted: 47 Qs | Remaining: 322 | Rate: 7.7 p/min
[2026-11-11 15:29:08] [LocalWorker-2 - LOCAL_GPU] ✓ SAVED batch_001_p01.json (1 Qs in 96.2s)
[2026-11-11 15:29:08] [LocalWorker-2 - LOCAL_GPU] Starting Physics 1st Paper\Chapter 5 | page_001 ...
[2026-11-11 15:29:10] [RemoteLab-1 - REMOTE_LABPC] ✓ SAVED batch_007_p07.json (4 Qs in 50.4s)
[2026-11-11 15:29:10] [RemoteLab-1 - REMOTE_LABPC] Starting Physics 1st Paper\Chapter 5 | page_002 ...
[2026-11-11 15:29:10] [Progress] Completed: 49/369 (13.3%) | Extracted: 52 Qs | Remaining: 320 | Rate: 7.9 p/min
[2026-11-11 15:29:15] [Progress] Completed: 49/369 (13.3%) | Extracted: 52 Qs | Remaining: 320 | Rate: 7.8 p/min
[2026-11-11 15:29:20] [RemoteLab-2 - REMOTE_LABPC] ✓ SAVED batch_008_p08.json (1 Qs in 51.1s)
[2026-11-11 15:29:20] [RemoteLab-2 - REMOTE_LABPC] Starting Physics 1st Paper\Chapter 5 | page_003 ...
[2026-11-11 15:29:20] [Progress] Completed: 50/369 (13.6%) | Extracted: 53 Qs | Remaining: 319 | Rate: 7.9 p/min
[2026-11-11 15:29:25] [Progress] Completed: 50/369 (13.6%) | Extracted: 53 Qs | Remaining: 319 | Rate: 7.8 p/min
[2026-11-11 15:29:28] [RemoteLab-4 - REMOTE_LABPC] ✓ SAVED batch_009_p09.json (1 Qs in 51.6s)
[2026-11-11 15:29:28] [RemoteLab-4 - REMOTE_LABPC] Starting Physics 1st Paper\Chapter 5 | page_004 ...
[2026-11-11 15:29:30] [Progress] Completed: 51/369 (13.8%) | Extracted: 54 Qs | Remaining: 318 | Rate: 7.8 p/min
[2026-11-11 15:29:34] [RemoteLab-3 - REMOTE_LABPC] ✓ SAVED batch_005_p05.json (1 Qs in 91.0s)
[2026-11-11 15:29:34] [RemoteLab-3 - REMOTE_LABPC] Starting Physics 1st Paper\Chapter 5 | page_005 ...
[2026-11-11 15:29:35] [Progress] Completed: 52/369 (14.1%) | Extracted: 55 Qs | Remaining: 317 | Rate: 7.9 p/min
[2026-11-11 15:29:40] [Progress] Completed: 52/369 (14.1%) | Extracted: 55 Qs | Remaining: 317 | Rate: 7.8 p/min
[2026-11-11 15:29:43] [RemoteLab-1 - REMOTE_LABPC] ✓ SAVED batch_002_p02.json (1 Qs in 33.1s)
[2026-11-11 15:29:43] [RemoteLab-1 - REMOTE_LABPC] Starting Physics 1st Paper\Chapter 5 | page_006 ...
[2026-11-11 15:29:45] [Progress] Completed: 53/369 (14.4%) | Extracted: 56 Qs | Remaining: 316 | Rate: 7.8 p/min
[2026-11-11 15:29:50] [Progress] Completed: 53/369 (14.4%) | Extracted: 56 Qs | Remaining: 316 | Rate: 7.7 p/min
[2026-11-11 15:29:54] [RemoteLab-2 - REMOTE_LABPC] ✓ SAVED batch_003_p03.json (1 Qs in 34.2s)
[2026-11-11 15:29:54] [RemoteLab-2 - REMOTE_LABPC] Starting Physics 1st Paper\Chapter 5 | page_007 ...
[2026-11-11 15:29:55] [Progress] Completed: 54/369 (14.6%) | Extracted: 57 Qs | Remaining: 315 | Rate: 7.8 p/min
[2026-11-11 15:30:00] [Progress] Completed: 54/369 (14.6%) | Extracted: 57 Qs | Remaining: 315 | Rate: 7.7 p/min
[2026-11-11 15:30:05] [RemoteLab-3 - REMOTE_LABPC] ✓ SAVED batch_005_p05.json (1 Qs in 30.6s)
[2026-11-11 15:30:05] [RemoteLab-3 - REMOTE_LABPC] Starting Physics 1st Paper\Chapter 6 | page_001 ...
[2026-11-11 15:30:05] [Progress] Completed: 55/369 (14.9%) | Extracted: 58 Qs | Remaining: 314 | Rate: 7.8 p/min
[2026-11-11 15:30:10] [Progress] Completed: 55/369 (14.9%) | Extracted: 58 Qs | Remaining: 314 | Rate: 7.7 p/min
[2026-11-11 15:30:15] [Progress] Completed: 55/369 (14.9%) | Extracted: 58 Qs | Remaining: 314 | Rate: 7.6 p/min
[2026-11-11 15:30:15] [RemoteLab-4 - REMOTE_LABPC] ✓ SAVED batch_004_p04.json (1 Qs in 47.1s)
[2026-11-11 15:30:15] [RemoteLab-4 - REMOTE_LABPC] Starting Physics 1st Paper\Chapter 6 | page_002 ...
[2026-11-11 15:30:20] [Progress] Completed: 56/369 (15.2%) | Extracted: 59 Qs | Remaining: 313 | Rate: 7.6 p/min
[2026-11-11 15:30:25] [Progress] Completed: 56/369 (15.2%) | Extracted: 59 Qs | Remaining: 313 | Rate: 7.5 p/min
[2026-11-11 15:30:30] [Progress] Completed: 56/369 (15.2%) | Extracted: 59 Qs | Remaining: 313 | Rate: 7.5 p/min
[2026-11-11 15:30:31] [RemoteLab-1 - REMOTE_LABPC] ✗ Attempt 1 failed for page_006: Unterminated string starting at: line 6 column 19 (char 125)
[2026-11-11 15:30:35] [Progress] Completed: 56/369 (15.2%) | Extracted: 59 Qs | Remaining: 313 | Rate: 7.4 p/min
[2026-11-11 15:30:40] [Progress] Completed: 56/369 (15.2%) | Extracted: 59 Qs | Remaining: 313 | Rate: 7.3 p/min
[2026-11-11 15:30:42] [RemoteLab-2 - REMOTE_LABPC] ✓ SAVED batch_007_p07.json (1 Qs in 47.7s)
[2026-11-11 15:30:42] [RemoteLab-2 - REMOTE_LABPC] Starting Physics 1st Paper\Chapter 6 | page_003 ...
[2026-11-11 15:30:45] [Progress] Completed: 57/369 (15.4%) | Extracted: 60 Qs | Remaining: 312 | Rate: 7.3 p/min
[2026-11-11 15:30:50] [Progress] Completed: 57/369 (15.4%) | Extracted: 60 Qs | Remaining: 312 | Rate: 7.3 p/min
[2026-11-11 15:30:55] [RemoteLab-3 - REMOTE_LABPC] ✓ SAVED batch_001_p01.json (1 Qs in 49.9s)
[2026-11-11 15:30:55] [RemoteLab-3 - REMOTE_LABPC] Starting Physics 1st Paper\Chapter 6 | page_004 ...
[2026-11-11 15:30:55] [Progress] Completed: 58/369 (15.7%) | Extracted: 61 Qs | Remaining: 311 | Rate: 7.3 p/min
[2026-11-11 15:31:00] [Progress] Completed: 58/369 (15.7%) | Extracted: 61 Qs | Remaining: 311 | Rate: 7.2 p/min
[2026-11-11 15:31:05] [Progress] Completed: 58/369 (15.7%) | Extracted: 61 Qs | Remaining: 311 | Rate: 7.2 p/min
[2026-11-11 15:31:06] [RemoteLab-4 - REMOTE_LABPC] ✓ SAVED batch_002_p02.json (1 Qs in 50.5s)
[2026-11-11 15:31:06] [RemoteLab-4 - REMOTE_LABPC] Starting Physics 1st Paper\Chapter 6 | page_005 ...
[2026-11-11 15:31:06] [LocalWorker-1 - LOCAL_GPU] ✗ Attempt 1 failed for page_006: timed out
[2026-11-11 15:31:10] [Progress] Completed: 59/369 (16.0%) | Extracted: 62 Qs | Remaining: 310 | Rate: 7.2 p/min
[2026-11-11 15:31:13] [RemoteLab-1 - REMOTE_LABPC] ✓ SAVED batch_006_p06.json (1 Qs in 89.5s)
[2026-11-11 15:31:13] [RemoteLab-1 - REMOTE_LABPC] Starting Physics 1st Paper\Chapter 6 | page_006 ...
[2026-11-11 15:31:15] [Progress] Completed: 60/369 (16.3%) | Extracted: 63 Qs | Remaining: 309 | Rate: 7.3 p/min
[2026-11-11 15:31:20] [Progress] Completed: 60/369 (16.3%) | Extracted: 63 Qs | Remaining: 309 | Rate: 7.2 p/min
[2026-11-11 15:31:24] [RemoteLab-2 - REMOTE_LABPC] ✓ SAVED batch_003_p03.json (1 Qs in 42.1s)
[2026-11-11 15:31:24] [RemoteLab-2 - REMOTE_LABPC] Starting Physics 1st Paper\Chapter 6 | page_007 ...
[2026-11-11 15:31:25] [Progress] Completed: 61/369 (16.5%) | Extracted: 64 Qs | Remaining: 308 | Rate: 7.2 p/min
[2026-11-11 15:31:30] [Progress] Completed: 61/369 (16.5%) | Extracted: 64 Qs | Remaining: 308 | Rate: 7.2 p/min
[2026-11-11 15:31:31] [RemoteLab-3 - REMOTE_LABPC] ✓ SAVED batch_004_p04.json (1 Qs in 36.3s)
[2026-11-11 15:31:31] [RemoteLab-3 - REMOTE_LABPC] Starting Physics 1st Paper\Chapter 6 | page_008 ...
[2026-11-11 15:31:35] [Progress] Completed: 62/369 (16.8%) | Extracted: 65 Qs | Remaining: 307 | Rate: 7.2 p/min
[2026-11-11 15:31:40] [Progress] Completed: 62/369 (16.8%) | Extracted: 65 Qs | Remaining: 307 | Rate: 7.1 p/min
[2026-11-11 15:31:41] [RemoteLab-4 - REMOTE_LABPC] ✓ SAVED batch_005_p05.json (1 Qs in 35.2s)
[2026-11-11 15:31:41] [RemoteLab-4 - REMOTE_LABPC] Starting Physics 1st Paper\Chapter 7 | page_001 ...
[2026-11-11 15:31:45] [Progress] Completed: 63/369 (17.1%) | Extracted: 66 Qs | Remaining: 306 | Rate: 7.2 p/min
[2026-11-11 15:31:49] [RemoteLab-1 - REMOTE_LABPC] ✓ SAVED batch_006_p06.json (1 Qs in 36.4s)
[2026-11-11 15:31:49] [RemoteLab-1 - REMOTE_LABPC] Starting Physics 1st Paper\Chapter 7 | page_002 ...
[2026-11-11 15:31:50] [Progress] Completed: 64/369 (17.3%) | Extracted: 67 Qs | Remaining: 305 | Rate: 7.2 p/min
[2026-11-11 15:31:55] [Progress] Completed: 64/369 (17.3%) | Extracted: 67 Qs | Remaining: 305 | Rate: 7.2 p/min
[2026-11-11 15:31:59] [RemoteLab-2 - REMOTE_LABPC] ✓ SAVED batch_007_p07.json (1 Qs in 34.7s)
[2026-11-11 15:31:59] [RemoteLab-2 - REMOTE_LABPC] Starting Physics 1st Paper\Chapter 7 | page_003 ...
[2026-11-11 15:32:00] [LocalWorker-2 - LOCAL_GPU] ✓ SAVED batch_001_p01.json (1 Qs in 171.9s)
[2026-11-11 15:32:00] [LocalWorker-2 - LOCAL_GPU] Starting Physics 1st Paper\Chapter 7 | page_004 ...
[2026-11-11 15:32:00] [Progress] Completed: 66/369 (17.9%) | Extracted: 69 Qs | Remaining: 303 | Rate: 7.3 p/min
[2026-11-11 15:32:05] [Progress] Completed: 66/369 (17.9%) | Extracted: 69 Qs | Remaining: 303 | Rate: 7.3 p/min
[2026-11-11 15:32:10] [RemoteLab-3 - REMOTE_LABPC] ✓ SAVED batch_008_p08.json (1 Qs in 38.6s)
[2026-11-11 15:32:10] [RemoteLab-3 - REMOTE_LABPC] Starting Physics 1st Paper\Chapter 7 | page_005 ...
[2026-11-11 15:32:10] [Progress] Completed: 67/369 (18.2%) | Extracted: 70 Qs | Remaining: 302 | Rate: 7.3 p/min
[2026-11-11 15:32:15] [Progress] Completed: 67/369 (18.2%) | Extracted: 70 Qs | Remaining: 302 | Rate: 7.2 p/min
[2026-11-11 15:32:20] [Progress] Completed: 67/369 (18.2%) | Extracted: 70 Qs | Remaining: 302 | Rate: 7.2 p/min
[2026-11-11 15:32:25] [Progress] Completed: 67/369 (18.2%) | Extracted: 70 Qs | Remaining: 302 | Rate: 7.1 p/min
[2026-11-11 15:32:26] [RemoteLab-4 - REMOTE_LABPC] ✓ SAVED batch_001_p01.json (4 Qs in 45.2s)
[2026-11-11 15:32:26] [RemoteLab-4 - REMOTE_LABPC] Starting Physics 1st Paper\Chapter 7 | page_006 ...
[2026-11-11 15:32:30] [Progress] Completed: 68/369 (18.4%) | Extracted: 74 Qs | Remaining: 301 | Rate: 7.2 p/min
[2026-11-11 15:32:35] [Progress] Completed: 68/369 (18.4%) | Extracted: 74 Qs | Remaining: 301 | Rate: 7.1 p/min
[2026-11-11 15:32:40] [Progress] Completed: 68/369 (18.4%) | Extracted: 74 Qs | Remaining: 301 | Rate: 7.0 p/min
[2026-11-11 15:32:43] [RemoteLab-1 - REMOTE_LABPC] ✗ Attempt 1 failed for page_002: Unterminated string starting at: line 6 column 19 (char 125)
[2026-11-11 15:32:45] [Progress] Completed: 68/369 (18.4%) | Extracted: 74 Qs | Remaining: 301 | Rate: 7.0 p/min
[2026-11-11 15:32:50] [Progress] Completed: 68/369 (18.4%) | Extracted: 74 Qs | Remaining: 301 | Rate: 6.9 p/min
[2026-11-11 15:32:55] [Progress] Completed: 68/369 (18.4%) | Extracted: 74 Qs | Remaining: 301 | Rate: 6.9 p/min
[2026-11-11 15:32:59] [RemoteLab-2 - REMOTE_LABPC] ✗ Attempt 1 failed for page_003: Unterminated string starting at: line 6 column 19 (char 125)
[2026-11-11 15:33:00] [Progress] Completed: 68/369 (18.4%) | Extracted: 74 Qs | Remaining: 301 | Rate: 6.8 p/min
[2026-11-11 15:33:05] [Progress] Completed: 68/369 (18.4%) | Extracted: 74 Qs | Remaining: 301 | Rate: 6.7 p/min
[2026-11-11 15:33:09] [RemoteLab-3 - REMOTE_LABPC] ✓ SAVED batch_005_p05.json (1 Qs in 59.2s)
[2026-11-11 15:33:09] [RemoteLab-3 - REMOTE_LABPC] Starting Physics 1st Paper\Chapter 7 | page_007 ...
[2026-11-11 15:33:10] [Progress] Completed: 69/369 (18.7%) | Extracted: 75 Qs | Remaining: 300 | Rate: 6.8 p/min
[2026-11-11 15:33:15] [Progress] Completed: 69/369 (18.7%) | Extracted: 75 Qs | Remaining: 300 | Rate: 6.7 p/min
[2026-11-11 15:33:18] [RemoteLab-4 - REMOTE_LABPC] ✓ SAVED batch_006_p06.json (1 Qs in 51.9s)
[2026-11-11 15:33:18] [RemoteLab-4 - REMOTE_LABPC] Starting Physics 1st Paper\Chapter 7 | page_008 ...
[2026-11-11 15:33:20] [Progress] Completed: 70/369 (19.0%) | Extracted: 76 Qs | Remaining: 299 | Rate: 6.8 p/min
[2026-11-11 15:33:25] [Progress] Completed: 70/369 (19.0%) | Extracted: 76 Qs | Remaining: 299 | Rate: 6.7 p/min
[2026-11-11 15:33:30] [Progress] Completed: 70/369 (19.0%) | Extracted: 76 Qs | Remaining: 299 | Rate: 6.7 p/min
[2026-11-11 15:33:32] [RemoteLab-1 - REMOTE_LABPC] ✗ Attempt 2 failed for page_002: Unterminated string starting at: line 6 column 19 (char 125)
[2026-11-11 15:33:34] [RemoteLab-1 - REMOTE_LABPC] [FAIL] Gave up on page_002
[2026-11-11 15:33:34] [RemoteLab-1 - REMOTE_LABPC] Starting Physics 1st Paper\Chapter 8 | page_001 ...
[2026-11-11 15:33:35] [Progress] Completed: 70/369 (19.0%) | Extracted: 76 Qs | Remaining: 298 | Rate: 6.6 p/min
[2026-11-11 15:33:39] [RemoteLab-2 - REMOTE_LABPC] ✓ SAVED batch_003_p03.json (1 Qs in 100.0s)
[2026-11-11 15:33:39] [RemoteLab-2 - REMOTE_LABPC] Starting Physics 1st Paper\Chapter 8 | page_002 ...
[2026-11-11 15:33:40] [Progress] Completed: 71/369 (19.2%) | Extracted: 77 Qs | Remaining: 297 | Rate: 6.7 p/min
[2026-11-11 15:33:45] [Progress] Completed: 71/369 (19.2%) | Extracted: 77 Qs | Remaining: 297 | Rate: 6.6 p/min
[2026-11-11 15:33:49] [RemoteLab-3 - REMOTE_LABPC] ✓ SAVED batch_007_p07.json (1 Qs in 39.8s)
[2026-11-11 15:33:49] [RemoteLab-3 - REMOTE_LABPC] Starting Physics 1st Paper\Chapter 8 | page_003 ...
[2026-11-11 15:33:50] [Progress] Completed: 72/369 (19.5%) | Extracted: 78 Qs | Remaining: 296 | Rate: 6.6 p/min
[2026-11-11 15:33:55] [Progress] Completed: 72/369 (19.5%) | Extracted: 78 Qs | Remaining: 296 | Rate: 6.6 p/min
[2026-11-11 15:33:59] [RemoteLab-4 - REMOTE_LABPC] ✓ SAVED batch_008_p08.json (1 Qs in 40.4s)
[2026-11-11 15:33:59] [RemoteLab-4 - REMOTE_LABPC] Starting Physics 1st Paper\Chapter 8 | page_004 ...
[2026-11-11 15:34:00] [Progress] Completed: 73/369 (19.8%) | Extracted: 79 Qs | Remaining: 295 | Rate: 6.6 p/min
[2026-11-11 15:34:05] [Progress] Completed: 73/369 (19.8%) | Extracted: 79 Qs | Remaining: 295 | Rate: 6.6 p/min
[2026-11-11 15:34:08] [LocalWorker-1 - LOCAL_GPU] ✗ Attempt 2 failed for page_006: timed out
[2026-11-11 15:34:10] [LocalWorker-1 - LOCAL_GPU] [FAIL] Gave up on page_006
[2026-11-11 15:34:10] [LocalWorker-1 - LOCAL_GPU] Starting Physics 1st Paper\Chapter 8 | page_005 ...
[2026-11-11 15:34:10] [Progress] Completed: 73/369 (19.8%) | Extracted: 79 Qs | Remaining: 294 | Rate: 6.5 p/min
[2026-11-11 15:34:12] [RemoteLab-1 - REMOTE_LABPC] ✓ SAVED batch_001_p01.json (1 Qs in 38.1s)
[2026-11-11 15:34:12] [RemoteLab-1 - REMOTE_LABPC] Starting Physics 1st Paper\Chapter 8 | page_006 ...
[2026-11-11 15:34:15] [Progress] Completed: 74/369 (20.1%) | Extracted: 80 Qs | Remaining: 293 | Rate: 6.6 p/min
[2026-11-11 15:34:20] [Progress] Completed: 74/369 (20.1%) | Extracted: 80 Qs | Remaining: 293 | Rate: 6.5 p/min
[2026-11-11 15:34:21] [RemoteLab-2 - REMOTE_LABPC] ✓ SAVED batch_002_p02.json (1 Qs in 42.8s)
[2026-11-11 15:34:21] [RemoteLab-2 - REMOTE_LABPC] Starting Physics 1st Paper\Chapter 8 | page_007 ...
[2026-11-11 15:34:25] [Progress] Completed: 75/369 (20.3%) | Extracted: 81 Qs | Remaining: 292 | Rate: 6.6 p/min
[2026-11-11 15:34:30] [Progress] Completed: 75/369 (20.3%) | Extracted: 81 Qs | Remaining: 292 | Rate: 6.5 p/min
[2026-11-11 15:34:33] [RemoteLab-3 - REMOTE_LABPC] ✓ SAVED batch_003_p03.json (1 Qs in 44.3s)
[2026-11-11 15:34:33] [RemoteLab-3 - REMOTE_LABPC] Starting Physics 1st Paper\Chapter 8 | page_008 ...
[2026-11-11 15:34:35] [Progress] Completed: 76/369 (20.6%) | Extracted: 82 Qs | Remaining: 291 | Rate: 6.6 p/min
[2026-11-11 15:34:40] [Progress] Completed: 76/369 (20.6%) | Extracted: 82 Qs | Remaining: 291 | Rate: 6.5 p/min
[2026-11-11 15:34:44] [RemoteLab-4 - REMOTE_LABPC] ✓ SAVED batch_004_p04.json (1 Qs in 45.5s)
[2026-11-11 15:34:44] [RemoteLab-4 - REMOTE_LABPC] Starting Physics 1st Paper\Chapter 9 | page_001 ...
[2026-11-11 15:34:45] [Progress] Completed: 77/369 (20.9%) | Extracted: 83 Qs | Remaining: 290 | Rate: 6.5 p/min
[2026-11-11 15:34:50] [Progress] Completed: 77/369 (20.9%) | Extracted: 83 Qs | Remaining: 290 | Rate: 6.5 p/min
[2026-11-11 15:34:54] [RemoteLab-1 - REMOTE_LABPC] ✓ SAVED batch_006_p06.json (1 Qs in 42.1s)
[2026-11-11 15:34:54] [RemoteLab-1 - REMOTE_LABPC] Starting Physics 1st Paper\Chapter 9 | page_002 ...
[2026-11-11 15:34:55] [Progress] Completed: 78/369 (21.1%) | Extracted: 84 Qs | Remaining: 289 | Rate: 6.5 p/min
[2026-11-11 15:35:00] [LocalWorker-2 - LOCAL_GPU] ✗ Attempt 1 failed for page_004: timed out
[2026-11-11 15:35:00] [Progress] Completed: 78/369 (21.1%) | Extracted: 84 Qs | Remaining: 289 | Rate: 6.5 p/min
[2026-11-11 15:35:03] [RemoteLab-2 - REMOTE_LABPC] ✓ SAVED batch_007_p07.json (1 Qs in 41.7s)
[2026-11-11 15:35:03] [RemoteLab-2 - REMOTE_LABPC] Starting Physics 1st Paper\Chapter 9 | page_003 ...
[2026-11-11 15:35:05] [Progress] Completed: 79/369 (21.4%) | Extracted: 85 Qs | Remaining: 288 | Rate: 6.5 p/min
[2026-11-11 15:35:10] [Progress] Completed: 79/369 (21.4%) | Extracted: 85 Qs | Remaining: 288 | Rate: 6.5 p/min
[2026-11-11 15:35:12] [RemoteLab-3 - REMOTE_LABPC] ✓ SAVED batch_008_p08.json (1 Qs in 38.9s)
[2026-11-11 15:35:12] [RemoteLab-3 - REMOTE_LABPC] Starting Physics 1st Paper\Chapter 9 | page_004 ...
[2026-11-11 15:35:15] [Progress] Completed: 80/369 (21.7%) | Extracted: 86 Qs | Remaining: 287 | Rate: 6.5 p/min
[2026-11-11 15:35:20] [Progress] Completed: 80/369 (21.7%) | Extracted: 86 Qs | Remaining: 287 | Rate: 6.5 p/min
[2026-11-11 15:35:20] [RemoteLab-4 - REMOTE_LABPC] ✓ SAVED batch_001_p01.json (1 Qs in 36.3s)
[2026-11-11 15:35:20] [RemoteLab-4 - REMOTE_LABPC] Starting Physics 1st Paper\Chapter 9 | page_005 ...
[2026-11-11 15:35:25] [Progress] Completed: 81/369 (22.0%) | Extracted: 87 Qs | Remaining: 286 | Rate: 6.5 p/min
[2026-11-11 15:35:30] [Progress] Completed: 81/369 (22.0%) | Extracted: 87 Qs | Remaining: 286 | Rate: 6.5 p/min
[2026-11-11 15:35:32] [RemoteLab-1 - REMOTE_LABPC] ✓ SAVED batch_002_p02.json (1 Qs in 37.9s)
[2026-11-11 15:35:32] [RemoteLab-1 - REMOTE_LABPC] Starting Physics 1st Paper\Chapter 9 | page_006 ...
[2026-11-11 15:35:35] [Progress] Completed: 82/369 (22.2%) | Extracted: 88 Qs | Remaining: 285 | Rate: 6.5 p/min
[2026-11-11 15:35:37] [LocalWorker-1 - LOCAL_GPU] ✓ SAVED batch_005_p05.json (1 Qs in 87.5s)
[2026-11-11 15:35:37] [LocalWorker-1 - LOCAL_GPU] Starting Physics 1st Paper\Chapter 9 | page_007 ...
[2026-11-11 15:35:39] [RemoteLab-2 - REMOTE_LABPC] ✓ SAVED batch_003_p03.json (1 Qs in 36.0s)
[2026-11-11 15:35:39] [RemoteLab-2 - REMOTE_LABPC] Starting Physics 1st Paper\Chapter 9 | page_008 ...
[2026-11-11 15:35:40] [Progress] Completed: 84/369 (22.8%) | Extracted: 90 Qs | Remaining: 283 | Rate: 6.6 p/min
[2026-11-11 15:35:45] [Progress] Completed: 84/369 (22.8%) | Extracted: 90 Qs | Remaining: 283 | Rate: 6.6 p/min
[2026-11-11 15:35:50] [Progress] Completed: 84/369 (22.8%) | Extracted: 90 Qs | Remaining: 283 | Rate: 6.5 p/min
[2026-11-11 15:35:55] [Progress] Completed: 84/369 (22.8%) | Extracted: 90 Qs | Remaining: 283 | Rate: 6.5 p/min
[2026-11-11 15:35:55] [RemoteLab-3 - REMOTE_LABPC] ✗ Attempt 1 failed for page_004: Unterminated string starting at: line 6 column 19 (char 125)
[2026-11-11 15:36:00] [Progress] Completed: 84/369 (22.8%) | Extracted: 90 Qs | Remaining: 283 | Rate: 6.5 p/min
[2026-11-11 15:36:04] [RemoteLab-4 - REMOTE_LABPC] ✓ SAVED batch_005_p05.json (1 Qs in 43.9s)
[2026-11-11 15:36:04] [RemoteLab-4 - REMOTE_LABPC] Starting Physics 1st Paper\Chapter 9 | page_009 ...
[2026-11-11 15:36:05] [Progress] Completed: 85/369 (23.0%) | Extracted: 91 Qs | Remaining: 282 | Rate: 6.5 p/min
[2026-11-11 15:36:10] [Progress] Completed: 85/369 (23.0%) | Extracted: 91 Qs | Remaining: 282 | Rate: 6.5 p/min
[2026-11-11 15:36:15] [Progress] Completed: 85/369 (23.0%) | Extracted: 91 Qs | Remaining: 282 | Rate: 6.4 p/min
[2026-11-11 15:36:20] [Progress] Completed: 85/369 (23.0%) | Extracted: 91 Qs | Remaining: 282 | Rate: 6.4 p/min
[2026-11-11 15:36:21] [RemoteLab-1 - REMOTE_LABPC] ✓ SAVED batch_006_p06.json (4 Qs in 49.0s)
[2026-11-11 15:36:21] [RemoteLab-1 - REMOTE_LABPC] Starting Physics 1st Paper\Chapter 10 | page_001 ...
[2026-11-11 15:36:25] [Progress] Completed: 86/369 (23.3%) | Extracted: 95 Qs | Remaining: 281 | Rate: 6.4 p/min
[2026-11-11 15:36:30] [Progress] Completed: 86/369 (23.3%) | Extracted: 95 Qs | Remaining: 281 | Rate: 6.4 p/min
[2026-11-11 15:36:35] [Progress] Completed: 86/369 (23.3%) | Extracted: 95 Qs | Remaining: 281 | Rate: 6.3 p/min
[2026-11-11 15:36:37] [RemoteLab-2 - REMOTE_LABPC] ✗ Attempt 1 failed for page_008: Unterminated string starting at: line 6 column 19 (char 125)
[2026-11-11 15:36:40] [Progress] Completed: 86/369 (23.3%) | Extracted: 95 Qs | Remaining: 281 | Rate: 6.3 p/min
[2026-11-11 15:36:44] [RemoteLab-3 - REMOTE_LABPC] ✓ SAVED batch_004_p04.json (1 Qs in 91.7s)
[2026-11-11 15:36:44] [RemoteLab-3 - REMOTE_LABPC] Starting Physics 1st Paper\Chapter 10 | page_002 ...
[2026-11-11 15:36:45] [Progress] Completed: 87/369 (23.6%) | Extracted: 96 Qs | Remaining: 280 | Rate: 6.3 p/min
[2026-11-11 15:36:47] [LocalWorker-2 - LOCAL_GPU] ✓ SAVED batch_004_p04.json (1 Qs in 287.4s)
[2026-11-11 15:36:47] [LocalWorker-2 - LOCAL_GPU] Starting Physics 1st Paper\Chapter 10 | page_003 ...
[2026-11-11 15:36:50] [Progress] Completed: 88/369 (23.8%) | Extracted: 97 Qs | Remaining: 279 | Rate: 6.4 p/min
[2026-11-11 15:36:55] [Progress] Completed: 88/369 (23.8%) | Extracted: 97 Qs | Remaining: 279 | Rate: 6.3 p/min
[2026-11-11 15:37:00] [Progress] Completed: 88/369 (23.8%) | Extracted: 97 Qs | Remaining: 279 | Rate: 6.3 p/min
[2026-11-11 15:37:01] [RemoteLab-4 - REMOTE_LABPC] ✓ SAVED batch_009_p09.json (4 Qs in 57.1s)
[2026-11-11 15:37:01] [RemoteLab-4 - REMOTE_LABPC] Starting Physics 1st Paper\Chapter 10 | page_004 ...
[2026-11-11 15:37:05] [Progress] Completed: 89/369 (24.1%) | Extracted: 101 Qs | Remaining: 278 | Rate: 6.3 p/min
[2026-11-11 15:37:09] [RemoteLab-1 - REMOTE_LABPC] ✓ SAVED batch_001_p01.json (1 Qs in 48.1s)
[2026-11-11 15:37:09] [RemoteLab-1 - REMOTE_LABPC] Starting Physics 1st Paper\Chapter 10 | page_005 ...
[2026-11-11 15:37:10] [Progress] Completed: 90/369 (24.4%) | Extracted: 102 Qs | Remaining: 277 | Rate: 6.3 p/min
[2026-11-11 15:37:15] [Progress] Completed: 90/369 (24.4%) | Extracted: 102 Qs | Remaining: 277 | Rate: 6.3 p/min
[2026-11-11 15:37:20] [Progress] Completed: 90/369 (24.4%) | Extracted: 102 Qs | Remaining: 277 | Rate: 6.3 p/min
[2026-11-11 15:37:20] [LocalWorker-1 - LOCAL_GPU] ✓ SAVED batch_007_p07.json (1 Qs in 102.9s)
[2026-11-11 15:37:20] [LocalWorker-1 - LOCAL_GPU] Starting Physics 1st Paper\Chapter 10 | page_006 ...
[2026-11-11 15:37:24] [RemoteLab-2 - REMOTE_LABPC] ✗ Attempt 2 failed for page_008: Unterminated string starting at: line 6 column 19 (char 125)
[2026-11-11 15:37:25] [Progress] Completed: 91/369 (24.7%) | Extracted: 103 Qs | Remaining: 276 | Rate: 6.3 p/min
[2026-11-11 15:37:26] [RemoteLab-2 - REMOTE_LABPC] [FAIL] Gave up on page_008
[2026-11-11 15:37:26] [RemoteLab-2 - REMOTE_LABPC] Starting Physics 1st Paper\Chapter 10 | page_007 ...
[2026-11-11 15:37:30] [RemoteLab-3 - REMOTE_LABPC] ✓ SAVED batch_002_p02.json (1 Qs in 46.4s)
[2026-11-11 15:37:30] [RemoteLab-3 - REMOTE_LABPC] Starting Physics 1st Paper\Chapter 10 | page_008 ...
[2026-11-11 15:37:30] [Progress] Completed: 92/369 (24.9%) | Extracted: 104 Qs | Remaining: 274 | Rate: 6.3 p/min
[2026-11-11 15:37:35] [Progress] Completed: 92/369 (24.9%) | Extracted: 104 Qs | Remaining: 274 | Rate: 6.3 p/min
[2026-11-11 15:37:40] [Progress] Completed: 92/369 (24.9%) | Extracted: 104 Qs | Remaining: 274 | Rate: 6.3 p/min
[2026-11-11 15:37:41] [RemoteLab-4 - REMOTE_LABPC] ✓ SAVED batch_004_p04.json (1 Qs in 39.5s)
[2026-11-11 15:37:41] [RemoteLab-4 - REMOTE_LABPC] Starting Physics 1st Paper\Chapter 10 | page_009 ...
[2026-11-11 15:37:45] [Progress] Completed: 93/369 (25.2%) | Extracted: 105 Qs | Remaining: 273 | Rate: 6.3 p/min
[2026-11-11 15:42:21] Initialized Work Queue: 276 remaining unparsed pages to process.
[2026-11-11 15:42:21] [LocalWorker-1 - LOCAL_GPU] Starting Physics 1st Paper\Chapter 4 | page_006 ...
[2026-11-11 15:42:21] [RemoteLab-3 - REMOTE_LABPC] Starting Physics 1st Paper\Chapter 10 | page_005 ...
[2026-11-11 15:42:26] [Progress] Completed: 0/276 (0.0%) | Extracted: 0 Qs | Remaining: 276 | Rate: 0.0 p/min
[2026-11-11 15:42:30] [RemoteLab-2 - REMOTE_LABPC] ✓ SAVED batch_003_p03.json (1 Qs in 8.9s)
[2026-11-11 15:42:30] [RemoteLab-2 - REMOTE_LABPC] Starting Physics 1st Paper\Chapter 10 | page_007 ...
[2026-11-11 15:42:31] [Progress] Completed: 1/276 (0.4%) | Extracted: 1 Qs | Remaining: 275 | Rate: 6.0 p/min
[2026-11-11 15:42:36] [Progress] Completed: 1/276 (0.4%) | Extracted: 1 Qs | Remaining: 275 | Rate: 4.0 p/min
[2026-11-11 15:42:41] [Progress] Completed: 1/276 (0.4%) | Extracted: 1 Qs | Remaining: 275 | Rate: 3.0 p/min
[2026-11-11 15:42:44] [RemoteLab-1 - REMOTE_LABPC] ✗ Attempt 1 failed for page_008: Unterminated string starting at: line 6 column 19 (char 125)
[2026-11-11 15:42:45] [LocalWorker-2 - LOCAL_GPU] ✓ SAVED batch_002_p02.json (1 Qs in 23.7s)
[2026-11-11 15:42:45] [LocalWorker-2 - LOCAL_GPU] Starting Physics 1st Paper\Chapter 10 | page_008 ...
[2026-11-11 15:42:46] [Progress] Completed: 2/276 (0.7%) | Extracted: 2 Qs | Remaining: 274 | Rate: 4.8 p/min
[2026-11-11 15:42:51] [Progress] Completed: 2/276 (0.7%) | Extracted: 2 Qs | Remaining: 274 | Rate: 4.0 p/min
[2026-11-11 15:42:52] [RemoteLab-3 - REMOTE_LABPC] ✓ SAVED batch_005_p05.json (1 Qs in 31.0s)
[2026-11-11 15:42:52] [RemoteLab-3 - REMOTE_LABPC] Starting Physics 1st Paper\Chapter 10 | page_009 ...
[2026-11-11 15:42:56] [Progress] Completed: 3/276 (1.1%) | Extracted: 3 Qs | Remaining: 273 | Rate: 5.1 p/min
[2026-11-11 15:43:00] [RemoteLab-4 - REMOTE_LABPC] ✓ SAVED batch_006_p06.json (1 Qs in 39.0s)
[2026-11-11 15:43:00] [RemoteLab-4 - REMOTE_LABPC] Starting Physics 1st(ishaq)\Exercise mcq | page_001 ...
[2026-11-11 15:43:00] [LocalWorker-1 - LOCAL_GPU] ✓ SAVED batch_006_p06.json (1 Qs in 39.1s)
[2026-11-11 15:43:00] [LocalWorker-1 - LOCAL_GPU] Starting Physics 1st(ishaq)\Exercise mcq | page_002 ...
[2026-11-11 15:43:01] [Progress] Completed: 5/276 (1.8%) | Extracted: 5 Qs | Remaining: 271 | Rate: 7.5 p/min
[2026-11-11 15:43:06] [Progress] Completed: 5/276 (1.8%) | Extracted: 5 Qs | Remaining: 271 | Rate: 6.7 p/min
[2026-11-11 15:43:11] [Progress] Completed: 5/276 (1.8%) | Extracted: 5 Qs | Remaining: 271 | Rate: 6.0 p/min
[2026-11-11 15:43:11] [RemoteLab-2 - REMOTE_LABPC] ✓ SAVED batch_007_p07.json (1 Qs in 41.4s)
[2026-11-11 15:43:11] [RemoteLab-2 - REMOTE_LABPC] Starting Physics 1st(ishaq)\Exercise mcq | page_003 ...
[2026-11-11 15:43:12] [LocalWorker-2 - LOCAL_GPU] ✓ SAVED batch_008_p08.json (1 Qs in 27.6s)
[2026-11-11 15:43:12] [LocalWorker-2 - LOCAL_GPU] Starting Physics 1st(ishaq)\Exercise mcq | page_004 ...
[2026-11-11 15:43:16] [Progress] Completed: 7/276 (2.5%) | Extracted: 7 Qs | Remaining: 269 | Rate: 7.6 p/min
[2026-11-11 15:43:21] [RemoteLab-1 - REMOTE_LABPC] ✓ SAVED batch_008_p08.json (1 Qs in 60.0s)
[2026-11-11 15:43:21] [RemoteLab-1 - REMOTE_LABPC] Starting Physics 1st(ishaq)\Exercise mcq | page_005 ...
[2026-11-11 15:43:21] [Progress] Completed: 8/276 (2.9%) | Extracted: 8 Qs | Remaining: 268 | Rate: 8.0 p/min
[2026-11-11 15:43:26] [Progress] Completed: 8/276 (2.9%) | Extracted: 8 Qs | Remaining: 268 | Rate: 7.4 p/min
[2026-11-11 15:43:30] [RemoteLab-3 - REMOTE_LABPC] ✓ SAVED batch_009_p09.json (1 Qs in 37.6s)
[2026-11-11 15:43:30] [RemoteLab-3 - REMOTE_LABPC] Starting Physics 1st(ishaq)\Exercise mcq | page_006 ...
[2026-11-11 15:43:31] [Progress] Completed: 9/276 (3.3%) | Extracted: 9 Qs | Remaining: 267 | Rate: 7.7 p/min
[2026-11-11 15:43:36] [Progress] Completed: 9/276 (3.3%) | Extracted: 9 Qs | Remaining: 267 | Rate: 7.2 p/min
[2026-11-11 15:43:36] [LocalWorker-1 - LOCAL_GPU] ✗ Attempt 1 failed for page_002: Expecting ',' delimiter: line 46 column 8 (char 2076)
[2026-11-11 15:43:39] [RemoteLab-4 - REMOTE_LABPC] ✓ SAVED batch_001_p01.json (1 Qs in 38.7s)
[2026-11-11 15:43:39] [RemoteLab-4 - REMOTE_LABPC] Starting Physics 1st(ishaq)\Exercise mcq | page_007 ...
[2026-11-11 15:43:41] [Progress] Completed: 10/276 (3.6%) | Extracted: 10 Qs | Remaining: 266 | Rate: 7.5 p/min
[2026-11-11 15:43:45] [RemoteLab-2 - REMOTE_LABPC] ✓ SAVED batch_003_p03.json (1 Qs in 34.2s)
[2026-11-11 15:43:45] [RemoteLab-2 - REMOTE_LABPC] Starting Physics 1st(ishaq)\Exercise mcq | page_008 ...
[2026-11-11 15:43:46] [Progress] Completed: 11/276 (4.0%) | Extracted: 11 Qs | Remaining: 265 | Rate: 7.8 p/min
[2026-11-11 15:43:48] [LocalWorker-2 - LOCAL_GPU] ✓ SAVED batch_004_p04.json (1 Qs in 35.7s)
[2026-11-11 15:43:48] [LocalWorker-2 - LOCAL_GPU] Starting Physics 1st(ishaq)\Exercise mcq | page_009 ...
[2026-11-11 15:43:51] [Progress] Completed: 12/276 (4.3%) | Extracted: 12 Qs | Remaining: 264 | Rate: 8.0 p/min
[2026-11-11 15:43:53] [RemoteLab-1 - REMOTE_LABPC] ✓ SAVED batch_005_p05.json (1 Qs in 32.3s)
[2026-11-11 15:43:53] [RemoteLab-1 - REMOTE_LABPC] Starting Physics 1st(ishaq)\Exercise mcq | page_010 ...
[2026-11-11 15:43:55] [LocalWorker-1 - LOCAL_GPU] ✓ SAVED batch_002_p02.json (1 Qs in 54.9s)
[2026-11-11 15:43:55] [LocalWorker-1 - LOCAL_GPU] Starting Physics 1st(ishaq)\Exercise mcq | page_011 ...
[2026-11-11 15:43:56] [Progress] Completed: 14/276 (5.1%) | Extracted: 14 Qs | Remaining: 262 | Rate: 8.8 p/min
[2026-11-11 15:44:00] [RemoteLab-3 - REMOTE_LABPC] ✓ SAVED batch_006_p06.json (1 Qs in 30.6s)
[2026-11-11 15:44:00] [RemoteLab-3 - REMOTE_LABPC] Starting Physics 1st(ishaq)\Exercise mcq | page_012 ...
[2026-11-11 15:44:01] [Progress] Completed: 15/276 (5.4%) | Extracted: 15 Qs | Remaining: 261 | Rate: 9.0 p/min
[2026-11-11 15:44:06] [Progress] Completed: 15/276 (5.4%) | Extracted: 15 Qs | Remaining: 261 | Rate: 8.6 p/min
[2026-11-11 15:44:06] [LocalWorker-2 - LOCAL_GPU] ✓ SAVED batch_009_p09.json (1 Qs in 18.4s)
[2026-11-11 15:44:06] [LocalWorker-2 - LOCAL_GPU] Starting Physics 1st(ishaq)\Exercise mcq | page_013 ...
[2026-11-11 15:44:09] [RemoteLab-4 - REMOTE_LABPC] ✓ SAVED batch_007_p07.json (1 Qs in 30.4s)
[2026-11-11 15:44:09] [RemoteLab-4 - REMOTE_LABPC] Starting Physics 1st(ishaq)\Exercise mcq | page_014 ...
[2026-11-11 15:44:11] [Progress] Completed: 17/276 (6.2%) | Extracted: 17 Qs | Remaining: 259 | Rate: 9.3 p/min
[2026-11-11 15:44:16] [Progress] Completed: 17/276 (6.2%) | Extracted: 17 Qs | Remaining: 259 | Rate: 8.9 p/min
[2026-11-11 15:44:17] [RemoteLab-2 - REMOTE_LABPC] ✓ SAVED batch_008_p08.json (1 Qs in 31.1s)
[2026-11-11 15:44:17] [RemoteLab-2 - REMOTE_LABPC] Starting Physics 1st(ishaq)\Exercise mcq | page_015 ...
[2026-11-11 15:44:20] [LocalWorker-1 - LOCAL_GPU] ✓ SAVED batch_011_p11.json (1 Qs in 24.6s)
[2026-11-11 15:44:20] [LocalWorker-1 - LOCAL_GPU] Starting Physics 1st(ishaq)\Exercise mcq | page_016 ...
[2026-11-11 15:44:21] [Progress] Completed: 19/276 (6.9%) | Extracted: 19 Qs | Remaining: 257 | Rate: 9.5 p/min
[2026-11-11 15:44:26] [Progress] Completed: 19/276 (6.9%) | Extracted: 19 Qs | Remaining: 257 | Rate: 9.1 p/min
[2026-11-11 15:44:29] [LocalWorker-2 - LOCAL_GPU] ✓ SAVED batch_013_p13.json (1 Qs in 22.4s)
[2026-11-11 15:44:29] [LocalWorker-2 - LOCAL_GPU] Starting Physics 1st(ishaq)\Exercise mcq | page_017 ...
[2026-11-11 15:44:29] [RemoteLab-1 - REMOTE_LABPC] ✓ SAVED batch_010_p10.json (1 Qs in 35.8s)
[2026-11-11 15:44:29] [RemoteLab-1 - REMOTE_LABPC] Starting Physics 1st(ishaq)\Exercise mcq | page_018 ...
[2026-11-11 15:44:31] [Progress] Completed: 21/276 (7.6%) | Extracted: 21 Qs | Remaining: 255 | Rate: 9.7 p/min
[2026-11-11 15:44:36] [Progress] Completed: 21/276 (7.6%) | Extracted: 21 Qs | Remaining: 255 | Rate: 9.3 p/min
[2026-11-11 15:44:36] [RemoteLab-3 - REMOTE_LABPC] ✓ SAVED batch_012_p12.json (1 Qs in 36.1s)
[2026-11-11 15:44:36] [RemoteLab-3 - REMOTE_LABPC] Starting Physics 1st(ishaq)\Exercise mcq | page_019 ...
[2026-11-11 15:44:40] [LocalWorker-1 - LOCAL_GPU] ✓ SAVED batch_016_p16.json (1 Qs in 20.4s)
[2026-11-11 15:44:40] [LocalWorker-1 - LOCAL_GPU] Starting Physics 1st(ishaq)\Exercise mcq | page_020 ...
[2026-11-11 15:44:41] [Progress] Completed: 23/276 (8.3%) | Extracted: 23 Qs | Remaining: 253 | Rate: 9.9 p/min
[2026-11-11 15:44:46] [RemoteLab-4 - REMOTE_LABPC] ✓ SAVED batch_014_p14.json (1 Qs in 36.5s)
[2026-11-11 15:44:46] [RemoteLab-4 - REMOTE_LABPC] Starting Physics 1st(ishaq)\Exercise mcq | page_021 ...
[2026-11-11 15:44:46] [Progress] Completed: 24/276 (8.7%) | Extracted: 24 Qs | Remaining: 252 | Rate: 9.9 p/min
[2026-11-11 15:44:50] [LocalWorker-2 - LOCAL_GPU] ✓ SAVED batch_017_p17.json (1 Qs in 21.5s)
[2026-11-11 15:44:50] [LocalWorker-2 - LOCAL_GPU] Starting Physics 1st(ishaq)\Exercise mcq | page_022 ...
[2026-11-11 15:44:51] [Progress] Completed: 25/276 (9.1%) | Extracted: 25 Qs | Remaining: 251 | Rate: 10.0 p/min
[2026-11-11 15:44:56] [Progress] Completed: 25/276 (9.1%) | Extracted: 25 Qs | Remaining: 251 | Rate: 9.7 p/min
[2026-11-11 15:45:01] [Progress] Completed: 25/276 (9.1%) | Extracted: 25 Qs | Remaining: 251 | Rate: 9.4 p/min
[2026-11-11 15:45:02] [LocalWorker-1 - LOCAL_GPU] ✓ SAVED batch_020_p20.json (1 Qs in 21.9s)
[2026-11-11 15:45:02] [LocalWorker-1 - LOCAL_GPU] Starting Physics 1st(ishaq)\Exercise mcq | page_023 ...
[2026-11-11 15:45:03] [RemoteLab-2 - REMOTE_LABPC] ✗ Attempt 1 failed for page_015: Expecting value: line 1 column 2 (char 1)
[2026-11-11 15:45:06] [Progress] Completed: 26/276 (9.4%) | Extracted: 26 Qs | Remaining: 250 | Rate: 9.5 p/min
[2026-11-11 15:45:11] [Progress] Completed: 26/276 (9.4%) | Extracted: 26 Qs | Remaining: 250 | Rate: 9.2 p/min
[2026-11-11 15:45:14] [LocalWorker-2 - LOCAL_GPU] ✓ SAVED batch_022_p22.json (1 Qs in 23.2s)
[2026-11-11 15:45:14] [LocalWorker-2 - LOCAL_GPU] Starting Physics 1st(ishaq)\Exercise mcq | page_024 ...
[2026-11-11 15:45:14] [RemoteLab-1 - REMOTE_LABPC] ✓ SAVED batch_018_p18.json (1 Qs in 45.3s)
[2026-11-11 15:45:14] [RemoteLab-1 - REMOTE_LABPC] Starting Physics 1st(ishaq)\Exercise mcq | page_025 ...
[2026-11-11 15:45:16] [Progress] Completed: 28/276 (10.1%) | Extracted: 28 Qs | Remaining: 248 | Rate: 9.6 p/min
[2026-11-11 15:45:21] [Progress] Completed: 28/276 (10.1%) | Extracted: 28 Qs | Remaining: 248 | Rate: 9.3 p/min
[2026-11-11 15:45:23] [RemoteLab-3 - REMOTE_LABPC] ✓ SAVED batch_019_p19.json (1 Qs in 47.1s)
[2026-11-11 15:45:23] [RemoteLab-3 - REMOTE_LABPC] Starting Physics 1st(ishaq)\Exercise mcq | page_026 ...
[2026-11-11 15:45:24] [LocalWorker-1 - LOCAL_GPU] ✓ SAVED batch_023_p23.json (1 Qs in 21.7s)
[2026-11-11 15:45:24] [LocalWorker-1 - LOCAL_GPU] Starting Physics 1st(ishaq)\Exercise mcq | page_027 ...
[2026-11-11 15:45:26] [Progress] Completed: 30/276 (10.9%) | Extracted: 30 Qs | Remaining: 246 | Rate: 9.7 p/min
[2026-11-11 15:45:31] [Progress] Completed: 30/276 (10.9%) | Extracted: 30 Qs | Remaining: 246 | Rate: 9.5 p/min
[2026-11-11 15:45:34] [RemoteLab-4 - REMOTE_LABPC] ✓ SAVED batch_021_p21.json (1 Qs in 48.4s)
[2026-11-11 15:45:34] [RemoteLab-4 - REMOTE_LABPC] Starting Physics 1st(ishaq)\Exercise mcq | page_028 ...
[2026-11-11 15:45:35] [LocalWorker-2 - LOCAL_GPU] ✓ SAVED batch_024_p24.json (1 Qs in 21.1s)
[2026-11-11 15:45:35] [LocalWorker-2 - LOCAL_GPU] Starting Physics 1st(ishaq)\Exercise mcq | page_029 ...
[2026-11-11 15:45:36] [Progress] Completed: 32/276 (11.6%) | Extracted: 32 Qs | Remaining: 244 | Rate: 9.8 p/min
[2026-11-11 15:45:41] [RemoteLab-2 - REMOTE_LABPC] ✓ SAVED batch_015_p15.json (1 Qs in 84.4s)
[2026-11-11 15:45:41] [RemoteLab-2 - REMOTE_LABPC] Starting Physics 1st(ishaq)\Exercise mcq | page_030 ...
[2026-11-11 15:45:41] [Progress] Completed: 33/276 (12.0%) | Extracted: 33 Qs | Remaining: 243 | Rate: 9.9 p/min
[2026-11-11 15:45:46] [LocalWorker-1 - LOCAL_GPU] ✓ SAVED batch_027_p27.json (1 Qs in 21.9s)
[2026-11-11 15:45:46] [LocalWorker-1 - LOCAL_GPU] Starting Physics 1st(ishaq)\Exercise mcq | page_031 ...
[2026-11-11 15:45:46] [Progress] Completed: 34/276 (12.3%) | Extracted: 34 Qs | Remaining: 242 | Rate: 9.9 p/min
[2026-11-11 15:45:48] [RemoteLab-1 - REMOTE_LABPC] ✓ SAVED batch_025_p25.json (1 Qs in 34.0s)
[2026-11-11 15:45:48] [RemoteLab-1 - REMOTE_LABPC] Starting Physics 1st(ishaq)\Exercise mcq | page_032 ...
[2026-11-11 15:45:51] [Progress] Completed: 35/276 (12.7%) | Extracted: 35 Qs | Remaining: 241 | Rate: 10.0 p/min
[2026-11-11 15:45:55] [LocalWorker-2 - LOCAL_GPU] ✓ SAVED batch_029_p29.json (1 Qs in 20.3s)
[2026-11-11 15:45:55] [LocalWorker-2 - LOCAL_GPU] Starting Physics 1st(ishaq)\Exercise mcq | page_033 ...
[2026-11-11 15:45:56] [Progress] Completed: 36/276 (13.0%) | Extracted: 36 Qs | Remaining: 240 | Rate: 10.0 p/min
[2026-11-11 15:46:00] [RemoteLab-3 - REMOTE_LABPC] ✓ SAVED batch_026_p26.json (1 Qs in 36.3s)
[2026-11-11 15:46:00] [RemoteLab-3 - REMOTE_LABPC] Starting Physics 1st(ishaq)\Exercise mcq | page_034 ...
[2026-11-11 15:46:01] [Progress] Completed: 37/276 (13.4%) | Extracted: 37 Qs | Remaining: 239 | Rate: 10.1 p/min
[2026-11-11 15:46:06] [Progress] Completed: 37/276 (13.4%) | Extracted: 37 Qs | Remaining: 239 | Rate: 9.9 p/min
[2026-11-11 15:46:06] [RemoteLab-4 - REMOTE_LABPC] ✓ SAVED batch_028_p28.json (1 Qs in 32.5s)
[2026-11-11 15:46:06] [RemoteLab-4 - REMOTE_LABPC] Starting Physics 1st(ishaq)\Exercise mcq | page_035 ...
[2026-11-11 15:46:07] [LocalWorker-1 - LOCAL_GPU] ✓ SAVED batch_031_p31.json (1 Qs in 21.9s)
[2026-11-11 15:46:07] [LocalWorker-1 - LOCAL_GPU] Starting Physics 1st(ishaq)\Exercise mcq | page_036 ...
[2026-11-11 15:46:11] [Progress] Completed: 39/276 (14.1%) | Extracted: 39 Qs | Remaining: 237 | Rate: 10.2 p/min
[2026-11-11 15:46:14] [RemoteLab-2 - REMOTE_LABPC] ✓ SAVED batch_030_p30.json (1 Qs in 32.7s)
[2026-11-11 15:46:14] [RemoteLab-2 - REMOTE_LABPC] Starting Physics 1st(ishaq)\Exercise mcq | page_037 ...
[2026-11-11 15:46:16] [Progress] Completed: 40/276 (14.5%) | Extracted: 40 Qs | Remaining: 236 | Rate: 10.2 p/min
[2026-11-11 15:46:21] [LocalWorker-2 - LOCAL_GPU] ✓ SAVED batch_033_p33.json (1 Qs in 25.7s)
[2026-11-11 15:46:21] [LocalWorker-2 - LOCAL_GPU] Starting Physics 1st(ishaq)\Exercise mcq | page_038 ...
[2026-11-11 15:46:21] [Progress] Completed: 41/276 (14.9%) | Extracted: 41 Qs | Remaining: 235 | Rate: 10.2 p/min
[2026-11-11 15:46:24] [RemoteLab-1 - REMOTE_LABPC] ✓ SAVED batch_032_p32.json (1 Qs in 35.8s)
[2026-11-11 15:46:24] [RemoteLab-1 - REMOTE_LABPC] Starting Physics 1st(ishaq)\Exercise mcq | page_039 ...
[2026-11-11 15:46:26] [Progress] Completed: 42/276 (15.2%) | Extracted: 42 Qs | Remaining: 234 | Rate: 10.3 p/min
[2026-11-11 15:46:31] [Progress] Completed: 42/276 (15.2%) | Extracted: 42 Qs | Remaining: 234 | Rate: 10.1 p/min
[2026-11-11 15:46:31] [LocalWorker-1 - LOCAL_GPU] ✓ SAVED batch_036_p36.json (1 Qs in 23.8s)
[2026-11-11 15:46:31] [LocalWorker-1 - LOCAL_GPU] Starting Physics 1st(ishaq)\Exercise mcq | page_040 ...
[2026-11-11 15:46:33] [RemoteLab-3 - REMOTE_LABPC] ✓ SAVED batch_034_p34.json (1 Qs in 33.6s)
[2026-11-11 15:46:33] [RemoteLab-3 - REMOTE_LABPC] Starting Physics 1st(ishaq)\Exercise mcq | page_041 ...
[2026-11-11 15:46:36] [Progress] Completed: 44/276 (15.9%) | Extracted: 44 Qs | Remaining: 232 | Rate: 10.3 p/min
[2026-11-11 15:46:41] [Progress] Completed: 44/276 (15.9%) | Extracted: 44 Qs | Remaining: 232 | Rate: 10.2 p/min
[2026-11-11 15:46:42] [LocalWorker-2 - LOCAL_GPU] ✓ SAVED batch_038_p38.json (1 Qs in 20.8s)
[2026-11-11 15:46:42] [LocalWorker-2 - LOCAL_GPU] Starting Physics 1st(ishaq)\Exercise mcq | page_043 ...
[2026-11-11 15:46:43] [RemoteLab-4 - REMOTE_LABPC] ✓ SAVED batch_035_p35.json (1 Qs in 36.4s)
[2026-11-11 15:46:43] [RemoteLab-4 - REMOTE_LABPC] Starting Physics 1st(ishaq)\Exercise mcq | page_044 ...
[2026-11-11 15:46:46] [Progress] Completed: 46/276 (16.7%) | Extracted: 46 Qs | Remaining: 230 | Rate: 10.4 p/min
[2026-11-11 15:55:25] [Progress] Completed: 46/276 (16.7%) | Extracted: 46 Qs | Remaining: 230 | Rate: 3.5 p/min
[2026-11-11 15:55:30] [Progress] Completed: 46/276 (16.7%) | Extracted: 46 Qs | Remaining: 230 | Rate: 3.5 p/min
[2026-11-11 15:55:35] [Progress] Completed: 46/276 (16.7%) | Extracted: 46 Qs | Remaining: 230 | Rate: 3.5 p/min
[2026-11-11 15:55:35] [LocalWorker-2 - LOCAL_GPU] ✓ SAVED batch_043_p43.json (1 Qs in 533.7s)
[2026-11-11 15:55:35] [LocalWorker-2 - LOCAL_GPU] Starting Physics 1st(ishaq)\Exercise mcq | page_045 ...
[2026-11-11 15:55:40] [Progress] Completed: 47/276 (17.0%) | Extracted: 47 Qs | Remaining: 229 | Rate: 3.5 p/min
[2026-11-11 15:55:43] [LocalWorker-1 - LOCAL_GPU] ✓ SAVED batch_040_p40.json (1 Qs in 551.5s)
[2026-11-11 15:55:43] [LocalWorker-1 - LOCAL_GPU] Starting Physics 1st(ishaq)\Exercise mcq | page_046 ...
[2026-11-11 15:55:45] [Progress] Completed: 48/276 (17.4%) | Extracted: 48 Qs | Remaining: 228 | Rate: 3.6 p/min
[2026-11-11 15:55:50] [Progress] Completed: 48/276 (17.4%) | Extracted: 48 Qs | Remaining: 228 | Rate: 3.6 p/min
[2026-11-11 15:55:54] [LocalWorker-2 - LOCAL_GPU] ✓ SAVED batch_045_p45.json (1 Qs in 18.4s)
[2026-11-11 15:55:54] [LocalWorker-2 - LOCAL_GPU] Starting Physics 1st(ishaq)\Exercise mcq | page_047 ...
[2026-11-11 15:55:55] [Progress] Completed: 49/276 (17.8%) | Extracted: 49 Qs | Remaining: 227 | Rate: 3.6 p/min
[2026-11-11 15:56:00] [Progress] Completed: 49/276 (17.8%) | Extracted: 49 Qs | Remaining: 227 | Rate: 3.6 p/min
[2026-11-11 15:56:05] [Progress] Completed: 49/276 (17.8%) | Extracted: 49 Qs | Remaining: 227 | Rate: 3.6 p/min
[2026-11-11 15:56:10] [Progress] Completed: 49/276 (17.8%) | Extracted: 49 Qs | Remaining: 227 | Rate: 3.5 p/min
[2026-11-11 15:56:13] [LocalWorker-1 - LOCAL_GPU] ✓ SAVED batch_046_p46.json (1 Qs in 29.9s)
[2026-11-11 15:56:13] [LocalWorker-1 - LOCAL_GPU] Starting Physics 1st(ishaq)\Exercise mcq | page_048 ...
[2026-11-11 15:56:15] [Progress] Completed: 50/276 (18.1%) | Extracted: 50 Qs | Remaining: 226 | Rate: 3.6 p/min
[2026-11-11 15:56:20] [Progress] Completed: 50/276 (18.1%) | Extracted: 50 Qs | Remaining: 226 | Rate: 3.6 p/min
[2026-11-11 15:56:23] [LocalWorker-2 - LOCAL_GPU] ✓ SAVED batch_047_p47.json (1 Qs in 29.4s)
[2026-11-11 15:56:23] [LocalWorker-2 - LOCAL_GPU] Starting Physics 1st(ishaq)\Exercise mcq | page_049 ...
[2026-11-11 15:56:25] [Progress] Completed: 51/276 (18.5%) | Extracted: 51 Qs | Remaining: 225 | Rate: 3.6 p/min
[2026-11-11 15:56:30] [Progress] Completed: 51/276 (18.5%) | Extracted: 51 Qs | Remaining: 225 | Rate: 3.6 p/min
[2026-11-11 15:56:32] [LocalWorker-1 - LOCAL_GPU] ✓ SAVED batch_048_p48.json (1 Qs in 19.0s)
[2026-11-11 15:56:32] [LocalWorker-1 - LOCAL_GPU] Starting Physics 1st(ishaq)\Exercise mcq | page_050 ...
[2026-11-11 15:56:35] [Progress] Completed: 52/276 (18.8%) | Extracted: 52 Qs | Remaining: 224 | Rate: 3.7 p/min
[2026-11-11 15:56:40] [Progress] Completed: 52/276 (18.8%) | Extracted: 52 Qs | Remaining: 224 | Rate: 3.6 p/min
[2026-11-11 15:56:42] [LocalWorker-2 - LOCAL_GPU] ✓ SAVED batch_049_p49.json (1 Qs in 19.2s)
[2026-11-11 15:56:42] [LocalWorker-2 - LOCAL_GPU] Starting Physics 1st(ishaq)\Exercise mcq | page_051 ...
[2026-11-11 15:56:45] [Progress] Completed: 53/276 (19.2%) | Extracted: 53 Qs | Remaining: 223 | Rate: 3.7 p/min
[2026-11-11 15:56:50] [Progress] Completed: 53/276 (19.2%) | Extracted: 53 Qs | Remaining: 223 | Rate: 3.7 p/min
[2026-11-11 15:56:55] [Progress] Completed: 53/276 (19.2%) | Extracted: 53 Qs | Remaining: 223 | Rate: 3.6 p/min
[2026-11-11 15:56:57] [LocalWorker-1 - LOCAL_GPU] ✓ SAVED batch_050_p50.json (1 Qs in 25.1s)
[2026-11-11 15:56:57] [LocalWorker-1 - LOCAL_GPU] Starting Physics 1st(ishaq)\Exercise mcq | page_052 ...
[2026-11-11 15:57:00] [Progress] Completed: 54/276 (19.6%) | Extracted: 54 Qs | Remaining: 222 | Rate: 3.7 p/min
[2026-11-11 15:57:05] [Progress] Completed: 54/276 (19.6%) | Extracted: 54 Qs | Remaining: 222 | Rate: 3.7 p/min
[2026-11-11 15:57:08] [LocalWorker-2 - LOCAL_GPU] ✓ SAVED batch_051_p51.json (1 Qs in 25.5s)
[2026-11-11 15:57:08] [LocalWorker-2 - LOCAL_GPU] Starting Physics 1st(ishaq)\Exercise mcq | page_053 ...
[2026-11-11 15:57:10] [Progress] Completed: 55/276 (19.9%) | Extracted: 55 Qs | Remaining: 221 | Rate: 3.7 p/min
[2026-11-11 15:57:15] [Progress] Completed: 55/276 (19.9%) | Extracted: 55 Qs | Remaining: 221 | Rate: 3.7 p/min
[2026-11-11 15:57:17] [LocalWorker-1 - LOCAL_GPU] ✓ SAVED batch_052_p52.json (1 Qs in 20.7s)
[2026-11-11 15:57:17] [LocalWorker-1 - LOCAL_GPU] Starting Physics 1st(ishaq)\Exercise mcq | page_054 ...
[2026-11-11 15:57:20] [Progress] Completed: 56/276 (20.3%) | Extracted: 56 Qs | Remaining: 220 | Rate: 3.7 p/min
[2026-11-11 15:57:25] [Progress] Completed: 56/276 (20.3%) | Extracted: 56 Qs | Remaining: 220 | Rate: 3.7 p/min
[2026-11-11 15:57:28] [LocalWorker-2 - LOCAL_GPU] ✓ SAVED batch_053_p53.json (1 Qs in 20.2s)
[2026-11-11 15:57:28] [LocalWorker-2 - LOCAL_GPU] Starting Physics 1st(ishaq)\Exercise mcq | page_055 ...
[2026-11-11 15:57:30] [Progress] Completed: 57/276 (20.7%) | Extracted: 57 Qs | Remaining: 219 | Rate: 3.8 p/min
[2026-11-11 15:57:35] [Progress] Completed: 57/276 (20.7%) | Extracted: 57 Qs | Remaining: 219 | Rate: 3.7 p/min
[2026-11-11 15:57:39] [LocalWorker-1 - LOCAL_GPU] ✓ SAVED batch_054_p54.json (1 Qs in 21.7s)
[2026-11-11 15:57:39] [LocalWorker-1 - LOCAL_GPU] Starting Physics 1st(ishaq)\Exercise mcq | page_056 ...
[2026-11-11 15:57:40] [Progress] Completed: 58/276 (21.0%) | Extracted: 58 Qs | Remaining: 218 | Rate: 3.8 p/min
[2026-11-11 15:57:45] [Progress] Completed: 58/276 (21.0%) | Extracted: 58 Qs | Remaining: 218 | Rate: 3.8 p/min
[2026-11-11 15:57:50] [Progress] Completed: 58/276 (21.0%) | Extracted: 58 Qs | Remaining: 218 | Rate: 3.7 p/min
[2026-11-11 15:57:51] [LocalWorker-2 - LOCAL_GPU] ✓ SAVED batch_055_p55.json (1 Qs in 23.1s)
[2026-11-11 15:57:51] [LocalWorker-2 - LOCAL_GPU] Starting Physics 1st(ishaq)\Exercise mcq | page_057 ...
[2026-11-11 15:57:55] [Progress] Completed: 59/276 (21.4%) | Extracted: 59 Qs | Remaining: 217 | Rate: 3.8 p/min
[2026-11-11 15:58:00] [Progress] Completed: 59/276 (21.4%) | Extracted: 59 Qs | Remaining: 217 | Rate: 3.8 p/min
[2026-11-11 15:58:02] [LocalWorker-1 - LOCAL_GPU] ✓ SAVED batch_056_p56.json (1 Qs in 23.1s)
[2026-11-11 15:58:02] [LocalWorker-1 - LOCAL_GPU] Starting Physics 1st(ishaq)\Exercise mcq | page_058 ...
[2026-11-11 15:58:05] [Progress] Completed: 60/276 (21.7%) | Extracted: 60 Qs | Remaining: 216 | Rate: 3.8 p/min
[2026-11-11 15:58:10] [Progress] Completed: 60/276 (21.7%) | Extracted: 60 Qs | Remaining: 216 | Rate: 3.8 p/min
[2026-11-11 15:58:12] [LocalWorker-2 - LOCAL_GPU] ✓ SAVED batch_057_p57.json (1 Qs in 20.9s)
[2026-11-11 15:58:12] [LocalWorker-2 - LOCAL_GPU] Starting Physics 1st(ishaq)\Exercise mcq | page_059 ...
[2026-11-11 15:58:15] [Progress] Completed: 61/276 (22.1%) | Extracted: 61 Qs | Remaining: 215 | Rate: 3.8 p/min
[2026-11-11 15:58:20] [Progress] Completed: 61/276 (22.1%) | Extracted: 61 Qs | Remaining: 215 | Rate: 3.8 p/min
[2026-11-11 15:58:23] [LocalWorker-1 - LOCAL_GPU] ✓ SAVED batch_058_p58.json (1 Qs in 20.7s)
[2026-11-11 15:58:23] [LocalWorker-1 - LOCAL_GPU] Starting Physics 1st(ishaq)\Exercise mcq | page_060 ...
[2026-11-11 15:58:25] [Progress] Completed: 62/276 (22.5%) | Extracted: 62 Qs | Remaining: 214 | Rate: 3.9 p/min
[2026-11-11 15:58:30] [Progress] Completed: 62/276 (22.5%) | Extracted: 62 Qs | Remaining: 214 | Rate: 3.8 p/min
[2026-11-11 15:58:34] [LocalWorker-2 - LOCAL_GPU] ✓ SAVED batch_059_p59.json (1 Qs in 21.8s)
[2026-11-11 15:58:34] [LocalWorker-2 - LOCAL_GPU] Starting Physics 1st(ishaq)\Exercise mcq | page_061 ...
[2026-11-11 15:58:35] [Progress] Completed: 63/276 (22.8%) | Extracted: 63 Qs | Remaining: 213 | Rate: 3.9 p/min
[2026-11-11 15:58:40] [Progress] Completed: 63/276 (22.8%) | Extracted: 63 Qs | Remaining: 213 | Rate: 3.9 p/min
[2026-11-11 15:58:43] [LocalWorker-1 - LOCAL_GPU] ✓ SAVED batch_060_p60.json (1 Qs in 19.8s)
[2026-11-11 15:58:43] [LocalWorker-1 - LOCAL_GPU] Starting Physics 1st(ishaq)\Exercise mcq | page_062 ...
[2026-11-11 15:58:45] [Progress] Completed: 64/276 (23.2%) | Extracted: 64 Qs | Remaining: 212 | Rate: 3.9 p/min
[2026-11-11 15:58:50] [Progress] Completed: 64/276 (23.2%) | Extracted: 64 Qs | Remaining: 212 | Rate: 3.9 p/min
[2026-11-11 15:58:53] [LocalWorker-2 - LOCAL_GPU] ✓ SAVED batch_061_p61.json (1 Qs in 19.4s)
[2026-11-11 15:58:53] [LocalWorker-2 - LOCAL_GPU] Starting Physics 1st(ishaq)\Exercise mcq | page_063 ...
[2026-11-11 15:58:55] [Progress] Completed: 65/276 (23.6%) | Extracted: 65 Qs | Remaining: 211 | Rate: 3.9 p/min
[2026-11-11 15:59:00] [Progress] Completed: 65/276 (23.6%) | Extracted: 65 Qs | Remaining: 211 | Rate: 3.9 p/min
[2026-11-11 15:59:04] [LocalWorker-1 - LOCAL_GPU] ✓ SAVED batch_062_p62.json (1 Qs in 21.1s)
[2026-11-11 15:59:04] [LocalWorker-1 - LOCAL_GPU] Starting Physics 1st(ishaq)\Exercise mcq | page_064 ...
[2026-11-11 15:59:05] [Progress] Completed: 66/276 (23.9%) | Extracted: 66 Qs | Remaining: 210 | Rate: 3.9 p/min
[2026-11-11 15:59:10] [Progress] Completed: 66/276 (23.9%) | Extracted: 66 Qs | Remaining: 210 | Rate: 3.9 p/min
[2026-11-11 15:59:14] [LocalWorker-2 - LOCAL_GPU] ✓ SAVED batch_063_p63.json (1 Qs in 20.6s)
[2026-11-11 15:59:14] [LocalWorker-2 - LOCAL_GPU] Starting Physics 1st(ishaq)\Exercise mcq | page_065 ...
[2026-11-11 15:59:15] [Progress] Completed: 67/276 (24.3%) | Extracted: 67 Qs | Remaining: 209 | Rate: 4.0 p/min
[2026-11-11 15:59:20] [Progress] Completed: 67/276 (24.3%) | Extracted: 67 Qs | Remaining: 209 | Rate: 3.9 p/min
[2026-11-11 15:59:25] [Progress] Completed: 67/276 (24.3%) | Extracted: 67 Qs | Remaining: 209 | Rate: 3.9 p/min
[2026-11-11 15:59:27] [LocalWorker-1 - LOCAL_GPU] ✓ SAVED batch_064_p64.json (1 Qs in 22.6s)
[2026-11-11 15:59:27] [LocalWorker-1 - LOCAL_GPU] Starting Physics 1st(ishaq)\Exercise mcq | page_066 ...
[2026-11-11 15:59:28] [RemoteLab-2 - REMOTE_LABPC] ✗ Attempt 1 failed for page_037: The read operation timed out
[2026-11-11 15:59:30] [Progress] Completed: 68/276 (24.6%) | Extracted: 68 Qs | Remaining: 208 | Rate: 4.0 p/min
[2026-11-11 15:59:35] [Progress] Completed: 68/276 (24.6%) | Extracted: 68 Qs | Remaining: 208 | Rate: 3.9 p/min
[2026-11-11 15:59:38] [RemoteLab-1 - REMOTE_LABPC] ✗ Attempt 1 failed for page_039: The read operation timed out
[2026-11-11 16:00:15] Initialized Work Queue: 207 remaining unparsed pages to process.
[2026-11-11 16:00:15] [LocalWorker-1 - LOCAL_GPU] Starting Physics 1st(ishaq)\Exercise mcq | page_039 ...
[2026-11-11 16:00:15] [LocalWorker-2 - LOCAL_GPU] Starting Physics 1st(ishaq)\Exercise mcq | page_041 ...
[2026-11-11 16:00:15] [RemoteLab-1 - REMOTE_LABPC] Starting Physics 1st(ishaq)\Exercise mcq | page_044 ...
[2026-11-11 16:00:15] [RemoteLab-2 - REMOTE_LABPC] Starting Physics 1st(ishaq)\Exercise mcq | page_065 ...
[2026-11-11 16:00:15] [RemoteLab-3 - REMOTE_LABPC] Starting Physics 1st(ishaq)\Exercise mcq | page_066 ...
[2026-11-11 16:00:15] Spawned 6 parallel extraction workers (2 Local RTX 4060 + 4 Remote RTX A4000).
 ...
[2026-11-11 16:00:20] [Progress] Completed: 0/207 (0.0%) | Extracted: 0 Qs | Remaining: 207 | Rate: 0.0 p/min
[2026-11-11 16:00:23] [RemoteLab-1 - REMOTE_LABPC] ✓ SAVED batch_044_p44.json (1 Qs in 8.1s)
[2026-11-11 16:00:23] [RemoteLab-1 - REMOTE_LABPC] Starting Physics 1st(ishaq)\Exercise mcq | page_068 ...
[2026-11-11 16:00:25] [Progress] Completed: 1/207 (0.5%) | Extracted: 1 Qs | Remaining: 206 | Rate: 6.0 p/min
[2026-11-11 16:00:25] [LocalWorker-1 - LOCAL_GPU] ✓ SAVED batch_039_p39.json (1 Qs in 10.8s)
[2026-11-11 16:00:25] [LocalWorker-1 - LOCAL_GPU] Starting Physics 1st(ishaq)\Exercise mcq | page_069 ...
[2026-11-11 16:00:30] [Progress] Completed: 2/207 (1.0%) | Extracted: 2 Qs | Remaining: 205 | Rate: 8.0 p/min
[2026-11-11 16:00:35] [Progress] Completed: 2/207 (1.0%) | Extracted: 2 Qs | Remaining: 205 | Rate: 6.0 p/min
[2026-11-11 16:00:39] [LocalWorker-2 - LOCAL_GPU] ✓ SAVED batch_041_p41.json (1 Qs in 24.3s)
[2026-11-11 16:00:39] [LocalWorker-2 - LOCAL_GPU] Starting Physics 1st(ishaq)\Exercise mcq | page_070 ...
[2026-11-11 16:00:40] [Progress] Completed: 3/207 (1.4%) | Extracted: 3 Qs | Remaining: 204 | Rate: 7.2 p/min
[2026-11-11 16:00:40] [RemoteLab-4 - REMOTE_LABPC] ✓ SAVED batch_067_p67.json (4 Qs in 25.2s)
[2026-11-11 16:00:40] [RemoteLab-4 - REMOTE_LABPC] Starting Physics 1st(ishaq)\Exercise mcq | page_071 ...
[2026-11-11 16:00:45] [Progress] Completed: 4/207 (1.9%) | Extracted: 7 Qs | Remaining: 203 | Rate: 8.0 p/min
[2026-11-11 16:00:47] [RemoteLab-3 - REMOTE_LABPC] ✓ SAVED batch_066_p66.json (1 Qs in 32.8s)
[2026-11-11 16:00:47] [RemoteLab-3 - REMOTE_LABPC] Starting Physics 1st(ishaq)\Exercise mcq | page_072 ...
[2026-11-11 16:00:50] [Progress] Completed: 5/207 (2.4%) | Extracted: 8 Qs | Remaining: 202 | Rate: 8.6 p/min
[2026-11-11 16:00:52] [LocalWorker-1 - LOCAL_GPU] ✓ SAVED batch_069_p69.json (1 Qs in 26.6s)
[2026-11-11 16:00:52] [LocalWorker-1 - LOCAL_GPU] Starting Physics 1st(ishaq)\Exercise mcq | page_073 ...
[2026-11-11 16:00:55] [Progress] Completed: 6/207 (2.9%) | Extracted: 9 Qs | Remaining: 201 | Rate: 9.0 p/min
[2026-11-11 16:00:58] [RemoteLab-2 - REMOTE_LABPC] ✓ SAVED batch_065_p65.json (1 Qs in 43.8s)
[2026-11-11 16:00:58] [RemoteLab-2 - REMOTE_LABPC] Starting Physics 1st(ishaq)\Exercise mcq | page_074 ...
[2026-11-11 16:01:00] [Progress] Completed: 7/207 (3.4%) | Extracted: 10 Qs | Remaining: 200 | Rate: 9.3 p/min
[2026-11-11 16:01:02] [LocalWorker-2 - LOCAL_GPU] ✓ SAVED batch_070_p70.json (1 Qs in 23.3s)
[2026-11-11 16:01:02] [LocalWorker-2 - LOCAL_GPU] Starting Physics 1st(ishaq)\Exercise mcq | page_075 ...
[2026-11-11 16:01:05] [Progress] Completed: 8/207 (3.9%) | Extracted: 11 Qs | Remaining: 199 | Rate: 9.6 p/min
[2026-11-11 16:01:10] [Progress] Completed: 8/207 (3.9%) | Extracted: 11 Qs | Remaining: 199 | Rate: 8.7 p/min
[2026-11-11 16:01:10] [RemoteLab-1 - REMOTE_LABPC] ✓ SAVED batch_068_p68.json (1 Qs in 47.7s)
[2026-11-11 16:01:10] [RemoteLab-1 - REMOTE_LABPC] Starting Physics 1st(ishaq)\Exercise mcq | page_076 ...
[2026-11-11 16:01:15] [Progress] Completed: 9/207 (4.3%) | Extracted: 12 Qs | Remaining: 198 | Rate: 9.0 p/min
[2026-11-11 16:01:19] [LocalWorker-1 - LOCAL_GPU] ✓ SAVED batch_073_p73.json (1 Qs in 27.1s)
[2026-11-11 16:01:19] [LocalWorker-1 - LOCAL_GPU] Starting Physics 1st(ishaq)\Exercise mcq | page_077 ...
[2026-11-11 16:01:20] [Progress] Completed: 10/207 (4.8%) | Extracted: 13 Qs | Remaining: 197 | Rate: 9.2 p/min
[2026-11-11 16:01:25] [Progress] Completed: 10/207 (4.8%) | Extracted: 13 Qs | Remaining: 197 | Rate: 8.6 p/min
[2026-11-11 16:01:28] [RemoteLab-4 - REMOTE_LABPC] ✗ Attempt 1 failed for page_071: Expecting value: line 1 column 2 (char 1)
[2026-11-11 16:01:30] [Progress] Completed: 10/207 (4.8%) | Extracted: 13 Qs | Remaining: 197 | Rate: 8.0 p/min
[2026-11-11 16:01:32] [LocalWorker-2 - LOCAL_GPU] ✓ SAVED batch_075_p75.json (1 Qs in 29.5s)
[2026-11-11 16:01:32] [LocalWorker-2 - LOCAL_GPU] Starting Physics 1st(ishaq)\Exercise mcq | page_078 ...
[2026-11-11 16:01:34] [RemoteLab-3 - REMOTE_LABPC] ✓ SAVED batch_072_p72.json (1 Qs in 46.7s)
[2026-11-11 16:01:34] [RemoteLab-3 - REMOTE_LABPC] Starting Physics 1st(ishaq)\Exercise mcq | page_079 ...
[2026-11-11 16:01:35] [Progress] Completed: 12/207 (5.8%) | Extracted: 15 Qs | Remaining: 195 | Rate: 9.0 p/min
[2026-11-11 16:01:40] [Progress] Completed: 12/207 (5.8%) | Extracted: 15 Qs | Remaining: 195 | Rate: 8.5 p/min
[2026-11-11 16:01:42] [LocalWorker-1 - LOCAL_GPU] ✓ SAVED batch_077_p77.json (1 Qs in 23.3s)
[2026-11-11 16:01:42] [LocalWorker-1 - LOCAL_GPU] Starting Physics 1st(ishaq)\Exercise mcq | page_080 ...
[2026-11-11 16:01:43] [RemoteLab-2 - REMOTE_LABPC] ✓ SAVED batch_074_p74.json (1 Qs in 44.8s)
[2026-11-11 16:01:43] [RemoteLab-2 - REMOTE_LABPC] Starting Physics 1st(ishaq)\Exercise mcq | page_081 ...
[2026-11-11 16:01:45] [Progress] Completed: 14/207 (6.8%) | Extracted: 17 Qs | Remaining: 193 | Rate: 9.3 p/min
[2026-11-11 16:01:50] [Progress] Completed: 14/207 (6.8%) | Extracted: 17 Qs | Remaining: 193 | Rate: 8.8 p/min
[2026-11-11 16:01:50] [RemoteLab-1 - REMOTE_LABPC] ✓ SAVED batch_076_p76.json (1 Qs in 39.9s)
[2026-11-11 16:01:50] [RemoteLab-1 - REMOTE_LABPC] Starting Physics 1st(ishaq)\Exercise mcq | page_082 ...
[2026-11-11 16:01:53] [LocalWorker-2 - LOCAL_GPU] ✓ SAVED batch_078_p78.json (1 Qs in 21.2s)
[2026-11-11 16:01:53] [LocalWorker-2 - LOCAL_GPU] Starting Physics 1st(ishaq)\Exercise mcq | page_083 ...
[2026-11-11 16:01:55] [Progress] Completed: 16/207 (7.7%) | Extracted: 19 Qs | Remaining: 191 | Rate: 9.6 p/min
[2026-11-11 16:01:56] [RemoteLab-4 - REMOTE_LABPC] ✓ SAVED batch_071_p71.json (1 Qs in 76.4s)
[2026-11-11 16:01:56] [RemoteLab-4 - REMOTE_LABPC] Starting Physics 1st(ishaq)\Exercise mcq | page_084 ...
[2026-11-11 16:02:00] [Progress] Completed: 17/207 (8.2%) | Extracted: 20 Qs | Remaining: 190 | Rate: 9.7 p/min
[2026-11-11 16:02:05] [Progress] Completed: 17/207 (8.2%) | Extracted: 20 Qs | Remaining: 190 | Rate: 9.3 p/min
[2026-11-11 16:02:06] [LocalWorker-1 - LOCAL_GPU] ✓ SAVED batch_080_p80.json (1 Qs in 23.6s)
[2026-11-11 16:02:06] [LocalWorker-1 - LOCAL_GPU] Starting Physics 1st(ishaq)\Exercise mcq | page_085 ...
[2026-11-11 16:02:10] [Progress] Completed: 18/207 (8.7%) | Extracted: 21 Qs | Remaining: 189 | Rate: 9.4 p/min
[2026-11-11 16:02:14] [RemoteLab-3 - REMOTE_LABPC] ✓ SAVED batch_079_p79.json (4 Qs in 39.8s)
[2026-11-11 16:02:14] [RemoteLab-3 - REMOTE_LABPC] Starting Physics 1st(ishaq)\Exercise mcq | page_086 ...
[2026-11-11 16:02:15] [Progress] Completed: 19/207 (9.2%) | Extracted: 25 Qs | Remaining: 188 | Rate: 9.5 p/min
[2026-11-11 16:02:17] [LocalWorker-2 - LOCAL_GPU] ✓ SAVED batch_083_p83.json (1 Qs in 23.9s)
[2026-11-11 16:02:17] [LocalWorker-2 - LOCAL_GPU] Starting Physics 1st(ishaq)\Exercise mcq | page_087 ...
[2026-11-11 16:02:20] [Progress] Completed: 20/207 (9.7%) | Extracted: 26 Qs | Remaining: 187 | Rate: 9.6 p/min
[2026-11-11 16:02:21] [RemoteLab-2 - REMOTE_LABPC] ✓ SAVED batch_081_p81.json (1 Qs in 37.6s)
[2026-11-11 16:02:21] [RemoteLab-2 - REMOTE_LABPC] Starting Physics 1st(ishaq)\Exercise mcq | page_088 ...
[2026-11-11 16:02:25] [Progress] Completed: 21/207 (10.1%) | Extracted: 27 Qs | Remaining: 186 | Rate: 9.7 p/min
[2026-11-11 16:02:29] [RemoteLab-1 - REMOTE_LABPC] ✓ SAVED batch_082_p82.json (1 Qs in 39.1s)
[2026-11-11 16:02:29] [RemoteLab-1 - REMOTE_LABPC] Starting Physics 1st(ishaq)\Exercise mcq | page_089 ...
[2026-11-11 16:02:30] [Progress] Completed: 22/207 (10.6%) | Extracted: 28 Qs | Remaining: 185 | Rate: 9.8 p/min
[2026-11-11 16:02:31] [LocalWorker-1 - LOCAL_GPU] ✓ SAVED batch_085_p85.json (1 Qs in 25.1s)
[2026-11-11 16:02:31] [LocalWorker-1 - LOCAL_GPU] Starting Physics 1st(ishaq)\Exercise mcq | page_090 ...
[2026-11-11 16:02:35] [Progress] Completed: 23/207 (11.1%) | Extracted: 29 Qs | Remaining: 184 | Rate: 9.9 p/min
[2026-11-11 16:02:37] [RemoteLab-4 - REMOTE_LABPC] ✓ SAVED batch_084_p84.json (1 Qs in 40.8s)
[2026-11-11 16:02:37] [RemoteLab-4 - REMOTE_LABPC] Starting Physics 1st(ishaq)\Exercise mcq | page_091 ...
[2026-11-11 16:02:40] [Progress] Completed: 24/207 (11.6%) | Extracted: 30 Qs | Remaining: 183 | Rate: 9.9 p/min
[2026-11-11 16:02:43] [LocalWorker-2 - LOCAL_GPU] ✓ SAVED batch_087_p87.json (1 Qs in 25.7s)
[2026-11-11 16:02:43] [LocalWorker-2 - LOCAL_GPU] Starting Physics 1st(ishaq)\Exercise mcq | page_092 ...
[2026-11-11 16:02:45] [Progress] Completed: 25/207 (12.1%) | Extracted: 31 Qs | Remaining: 182 | Rate: 10.0 p/min
[2026-11-11 16:02:45] [RemoteLab-3 - REMOTE_LABPC] ✓ SAVED batch_086_p86.json (1 Qs in 30.9s)
[2026-11-11 16:02:45] [RemoteLab-3 - REMOTE_LABPC] Starting Physics 1st(ishaq)\Exercise mcq | page_093 ...
[2026-11-11 16:02:50] [Progress] Completed: 26/207 (12.6%) | Extracted: 32 Qs | Remaining: 181 | Rate: 10.1 p/min
[2026-11-11 16:02:53] [RemoteLab-2 - REMOTE_LABPC] ✓ SAVED batch_088_p88.json (1 Qs in 32.5s)
[2026-11-11 16:02:53] [RemoteLab-2 - REMOTE_LABPC] Starting Physics 1st(ishaq)\Exercise mcq | page_094 ...
[2026-11-11 16:02:55] [Progress] Completed: 27/207 (13.0%) | Extracted: 33 Qs | Remaining: 180 | Rate: 10.1 p/min
[2026-11-11 16:02:59] [LocalWorker-1 - LOCAL_GPU] ✓ SAVED batch_090_p90.json (1 Qs in 27.5s)
[2026-11-11 16:02:59] [LocalWorker-1 - LOCAL_GPU] Starting Physics 1st(ishaq)\Exercise mcq | page_095 ...
[2026-11-11 16:03:00] [Progress] Completed: 28/207 (13.5%) | Extracted: 34 Qs | Remaining: 179 | Rate: 10.2 p/min
[2026-11-11 16:03:01] [RemoteLab-1 - REMOTE_LABPC] ✓ SAVED batch_089_p89.json (1 Qs in 31.6s)
[2026-11-11 16:03:01] [RemoteLab-1 - REMOTE_LABPC] Starting Physics 1st(ishaq)\Exercise mcq | page_096 ...
[2026-11-11 16:03:05] [Progress] Completed: 29/207 (14.0%) | Extracted: 35 Qs | Remaining: 178 | Rate: 10.2 p/min
[2026-11-11 16:03:10] [Progress] Completed: 29/207 (14.0%) | Extracted: 35 Qs | Remaining: 178 | Rate: 9.9 p/min
[2026-11-11 16:03:11] [RemoteLab-4 - REMOTE_LABPC] ✓ SAVED batch_091_p91.json (1 Qs in 33.6s)
[2026-11-11 16:03:11] [RemoteLab-4 - REMOTE_LABPC] Starting Physics 1st(ishaq)\Exercise mcq | page_097 ...
[2026-11-11 16:03:11] [LocalWorker-2 - LOCAL_GPU] ✓ SAVED batch_092_p92.json (1 Qs in 28.3s)
[2026-11-11 16:03:11] [LocalWorker-2 - LOCAL_GPU] Starting Physics 1st(ishaq)\Exercise mcq | page_098 ...
[2026-11-11 16:03:15] [Progress] Completed: 31/207 (15.0%) | Extracted: 37 Qs | Remaining: 176 | Rate: 10.3 p/min
[2026-11-11 16:03:20] [Progress] Completed: 31/207 (15.0%) | Extracted: 37 Qs | Remaining: 176 | Rate: 10.1 p/min
[2026-11-11 16:03:20] [RemoteLab-3 - REMOTE_LABPC] ✓ SAVED batch_093_p93.json (1 Qs in 35.5s)
[2026-11-11 16:03:20] [RemoteLab-3 - REMOTE_LABPC] Starting Physics 1st(ishaq)\Exercise mcq | page_099 ...
[2026-11-11 16:03:23] [LocalWorker-1 - LOCAL_GPU] ✓ SAVED batch_095_p95.json (1 Qs in 24.3s)
[2026-11-11 16:03:23] [LocalWorker-1 - LOCAL_GPU] Starting Physics 1st(ishaq)\Exercise mcq | page_100 ...
[2026-11-11 16:03:25] [Progress] Completed: 33/207 (15.9%) | Extracted: 39 Qs | Remaining: 174 | Rate: 10.4 p/min
[2026-11-11 16:03:30] [Progress] Completed: 33/207 (15.9%) | Extracted: 39 Qs | Remaining: 174 | Rate: 10.2 p/min
[2026-11-11 16:03:30] [RemoteLab-2 - REMOTE_LABPC] ✓ SAVED batch_094_p94.json (1 Qs in 37.1s)
[2026-11-11 16:03:30] [RemoteLab-2 - REMOTE_LABPC] Starting Physics 1st(ishaq)\Exercise mcq | page_101 ...
[2026-11-11 16:03:35] [Progress] Completed: 34/207 (16.4%) | Extracted: 40 Qs | Remaining: 173 | Rate: 10.2 p/min
[2026-11-11 16:03:37] [LocalWorker-2 - LOCAL_GPU] ✓ SAVED batch_098_p98.json (1 Qs in 26.6s)
[2026-11-11 16:03:37] [LocalWorker-2 - LOCAL_GPU] Starting Physics 1st(ishaq)\Exercise mcq | page_102 ...
[2026-11-11 16:03:39] [RemoteLab-1 - REMOTE_LABPC] ✓ SAVED batch_096_p96.json (1 Qs in 37.8s)
[2026-11-11 16:03:39] [RemoteLab-1 - REMOTE_LABPC] Starting Physics 1st(ishaq)\Exercise mcq | page_103 ...
[2026-11-11 16:03:40] [Progress] Completed: 36/207 (17.4%) | Extracted: 42 Qs | Remaining: 171 | Rate: 10.5 p/min
[2026-11-11 16:03:45] [Progress] Completed: 36/207 (17.4%) | Extracted: 42 Qs | Remaining: 171 | Rate: 10.3 p/min
[2026-11-11 16:03:45] [RemoteLab-4 - REMOTE_LABPC] ✓ SAVED batch_097_p97.json (1 Qs in 34.5s)
[2026-11-11 16:03:45] [RemoteLab-4 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_001 ...
[2026-11-11 16:03:47] [LocalWorker-1 - LOCAL_GPU] ✓ SAVED batch_100_p100.json (1 Qs in 24.4s)
[2026-11-11 16:03:47] [LocalWorker-1 - LOCAL_GPU] Starting SAT Math\The College Panda | page_002 ...
[2026-11-11 16:03:50] [Progress] Completed: 38/207 (18.4%) | Extracted: 44 Qs | Remaining: 169 | Rate: 10.6 p/min
[2026-11-11 16:03:54] [RemoteLab-3 - REMOTE_LABPC] ✓ SAVED batch_099_p99.json (1 Qs in 33.3s)
[2026-11-11 16:03:54] [RemoteLab-3 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_003 ...
[2026-11-11 16:03:55] [Progress] Completed: 39/207 (18.8%) | Extracted: 45 Qs | Remaining: 168 | Rate: 10.6 p/min
[2026-11-11 16:03:57] [LocalWorker-2 - LOCAL_GPU] ✓ SAVED batch_102_p102.json (1 Qs in 19.2s)
[2026-11-11 16:03:57] [LocalWorker-2 - LOCAL_GPU] Starting SAT Math\The College Panda | page_004 ...
[2026-11-11 16:04:00] [Progress] Completed: 40/207 (19.3%) | Extracted: 46 Qs | Remaining: 167 | Rate: 10.7 p/min
[2026-11-11 16:04:03] [RemoteLab-2 - REMOTE_LABPC] ✓ SAVED batch_101_p101.json (1 Qs in 32.8s)
[2026-11-11 16:04:03] [RemoteLab-2 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_005 ...
[2026-11-11 16:04:05] [Progress] Completed: 41/207 (19.8%) | Extracted: 47 Qs | Remaining: 166 | Rate: 10.7 p/min
[2026-11-11 16:04:06] [LocalWorker-1 - LOCAL_GPU] ✓ SAVED batch_002_p02.json (1 Qs in 18.5s)
[2026-11-11 16:04:06] [LocalWorker-1 - LOCAL_GPU] Starting SAT Math\The College Panda | page_006 ...
[2026-11-11 16:04:10] [Progress] Completed: 42/207 (20.3%) | Extracted: 48 Qs | Remaining: 165 | Rate: 10.7 p/min
[2026-11-11 16:04:13] [RemoteLab-1 - REMOTE_LABPC] ✓ SAVED batch_103_p103.json (1 Qs in 34.2s)
[2026-11-11 16:04:13] [RemoteLab-1 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_007 ...
[2026-11-11 16:04:15] [LocalWorker-2 - LOCAL_GPU] ✓ SAVED batch_004_p04.json (1 Qs in 17.9s)
[2026-11-11 16:04:15] [LocalWorker-2 - LOCAL_GPU] Starting SAT Math\The College Panda | page_008 ...
[2026-11-11 16:04:15] [Progress] Completed: 44/207 (21.3%) | Extracted: 50 Qs | Remaining: 163 | Rate: 11.0 p/min
[2026-11-11 16:04:20] [Progress] Completed: 44/207 (21.3%) | Extracted: 50 Qs | Remaining: 163 | Rate: 10.8 p/min
[2026-11-11 16:04:21] [RemoteLab-4 - REMOTE_LABPC] ✓ SAVED batch_001_p01.json (1 Qs in 35.3s)
[2026-11-11 16:04:21] [RemoteLab-4 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_009 ...
[2026-11-11 16:04:23] [LocalWorker-1 - LOCAL_GPU] ✓ SAVED batch_006_p06.json (1 Qs in 17.5s)
[2026-11-11 16:04:23] [LocalWorker-1 - LOCAL_GPU] Starting SAT Math\The College Panda | page_010 ...
[2026-11-11 16:04:25] [Progress] Completed: 46/207 (22.2%) | Extracted: 52 Qs | Remaining: 161 | Rate: 11.0 p/min
[2026-11-11 16:04:27] [RemoteLab-3 - REMOTE_LABPC] ✓ SAVED batch_003_p03.json (1 Qs in 33.3s)
[2026-11-11 16:04:27] [RemoteLab-3 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_011 ...
[2026-11-11 16:04:30] [Progress] Completed: 47/207 (22.7%) | Extracted: 53 Qs | Remaining: 160 | Rate: 11.1 p/min
[2026-11-11 16:04:34] [RemoteLab-2 - REMOTE_LABPC] ✓ SAVED batch_005_p05.json (1 Qs in 30.4s)
[2026-11-11 16:04:34] [RemoteLab-2 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_012 ...
[2026-11-11 16:04:35] [Progress] Completed: 48/207 (23.2%) | Extracted: 54 Qs | Remaining: 159 | Rate: 11.1 p/min
[2026-11-11 16:04:35] [LocalWorker-2 - LOCAL_GPU] ✓ SAVED batch_008_p08.json (1 Qs in 20.7s)
[2026-11-11 16:04:35] [LocalWorker-2 - LOCAL_GPU] Starting SAT Math\The College Panda | page_013 ...
[2026-11-11 16:04:40] [Progress] Completed: 49/207 (23.7%) | Extracted: 55 Qs | Remaining: 158 | Rate: 11.1 p/min
[2026-11-11 16:04:42] [RemoteLab-1 - REMOTE_LABPC] ✓ SAVED batch_007_p07.json (1 Qs in 29.0s)
[2026-11-11 16:04:42] [RemoteLab-1 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_014 ...
[2026-11-11 16:04:45] [Progress] Completed: 50/207 (24.2%) | Extracted: 56 Qs | Remaining: 157 | Rate: 11.1 p/min
[2026-11-11 16:04:48] [LocalWorker-1 - LOCAL_GPU] ✓ SAVED batch_010_p10.json (1 Qs in 24.1s)
[2026-11-11 16:04:48] [LocalWorker-1 - LOCAL_GPU] Starting SAT Math\The College Panda | page_015 ...
[2026-11-11 16:04:48] [RemoteLab-4 - REMOTE_LABPC] ✓ SAVED batch_009_p09.json (1 Qs in 27.4s)
[2026-11-11 16:04:48] [RemoteLab-4 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_016 ...
[2026-11-11 16:04:50] [Progress] Completed: 52/207 (25.1%) | Extracted: 58 Qs | Remaining: 155 | Rate: 11.3 p/min
[2026-11-11 16:04:55] [Progress] Completed: 52/207 (25.1%) | Extracted: 58 Qs | Remaining: 155 | Rate: 11.1 p/min
[2026-11-11 16:04:57] [RemoteLab-3 - REMOTE_LABPC] ✓ SAVED batch_011_p11.json (1 Qs in 30.4s)
[2026-11-11 16:04:57] [RemoteLab-3 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_017 ...
[2026-11-11 16:05:00] [Progress] Completed: 53/207 (25.6%) | Extracted: 59 Qs | Remaining: 154 | Rate: 11.2 p/min
[2026-11-11 16:05:01] [LocalWorker-2 - LOCAL_GPU] ✓ SAVED batch_013_p13.json (1 Qs in 25.6s)
[2026-11-11 16:05:01] [LocalWorker-2 - LOCAL_GPU] Starting SAT Math\The College Panda | page_018 ...
[2026-11-11 16:05:04] [RemoteLab-2 - REMOTE_LABPC] ✓ SAVED batch_012_p12.json (1 Qs in 30.7s)
[2026-11-11 16:05:04] [RemoteLab-2 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_019 ...
[2026-11-11 16:05:05] [Progress] Completed: 55/207 (26.6%) | Extracted: 61 Qs | Remaining: 152 | Rate: 11.4 p/min
[2026-11-11 16:05:10] [Progress] Completed: 55/207 (26.6%) | Extracted: 61 Qs | Remaining: 152 | Rate: 11.2 p/min
[2026-11-11 16:05:11] [RemoteLab-1 - REMOTE_LABPC] ✓ SAVED batch_014_p14.json (1 Qs in 28.6s)
[2026-11-11 16:05:11] [RemoteLab-1 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_020 ...
[2026-11-11 16:05:15] [Progress] Completed: 56/207 (27.1%) | Extracted: 62 Qs | Remaining: 151 | Rate: 11.2 p/min
[2026-11-11 16:05:19] [RemoteLab-4 - REMOTE_LABPC] ✓ SAVED batch_016_p16.json (1 Qs in 31.2s)
[2026-11-11 16:05:19] [RemoteLab-4 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_021 ...
[2026-11-11 16:05:20] [Progress] Completed: 57/207 (27.5%) | Extracted: 63 Qs | Remaining: 150 | Rate: 11.2 p/min
[2026-11-11 16:05:23] [LocalWorker-1 - LOCAL_GPU] ✓ SAVED batch_015_p15.json (1 Qs in 35.5s)
[2026-11-11 16:05:23] [LocalWorker-1 - LOCAL_GPU] Starting SAT Math\The College Panda | page_022 ...
[2026-11-11 16:05:25] [Progress] Completed: 58/207 (28.0%) | Extracted: 64 Qs | Remaining: 149 | Rate: 11.2 p/min
[2026-11-11 16:05:26] [RemoteLab-3 - REMOTE_LABPC] ✓ SAVED batch_017_p17.json (1 Qs in 29.0s)
[2026-11-11 16:05:26] [RemoteLab-3 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_023 ...
[2026-11-11 16:05:30] [Progress] Completed: 59/207 (28.5%) | Extracted: 65 Qs | Remaining: 148 | Rate: 11.2 p/min
[2026-11-11 16:05:35] [LocalWorker-2 - LOCAL_GPU] ✓ SAVED batch_018_p18.json (1 Qs in 33.8s)
[2026-11-11 16:05:35] [LocalWorker-2 - LOCAL_GPU] Starting SAT Math\The College Panda | page_024 ...
[2026-11-11 16:05:35] [Progress] Completed: 60/207 (29.0%) | Extracted: 66 Qs | Remaining: 147 | Rate: 11.2 p/min
[2026-11-11 16:05:36] [RemoteLab-2 - REMOTE_LABPC] ✓ SAVED batch_019_p19.json (1 Qs in 31.3s)
[2026-11-11 16:05:36] [RemoteLab-2 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_025 ...
[2026-11-11 16:05:40] [Progress] Completed: 61/207 (29.5%) | Extracted: 67 Qs | Remaining: 146 | Rate: 11.3 p/min
[2026-11-11 16:05:44] [LocalWorker-1 - LOCAL_GPU] ✓ SAVED batch_022_p22.json (1 Qs in 21.4s)
[2026-11-11 16:05:44] [LocalWorker-1 - LOCAL_GPU] Starting SAT Math\The College Panda | page_026 ...
[2026-11-11 16:05:45] [RemoteLab-1 - REMOTE_LABPC] ✓ SAVED batch_020_p20.json (1 Qs in 34.0s)
[2026-11-11 16:05:45] [RemoteLab-1 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_027 ...
[2026-11-11 16:05:45] [Progress] Completed: 63/207 (30.4%) | Extracted: 69 Qs | Remaining: 144 | Rate: 11.5 p/min
[2026-11-11 16:05:50] [Progress] Completed: 63/207 (30.4%) | Extracted: 69 Qs | Remaining: 144 | Rate: 11.3 p/min
[2026-11-11 16:05:53] [RemoteLab-4 - REMOTE_LABPC] ✓ SAVED batch_021_p21.json (1 Qs in 34.0s)
[2026-11-11 16:05:53] [RemoteLab-4 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_028 ...
[2026-11-11 16:05:55] [Progress] Completed: 64/207 (30.9%) | Extracted: 70 Qs | Remaining: 143 | Rate: 11.3 p/min
[2026-11-11 16:05:56] [LocalWorker-2 - LOCAL_GPU] ✓ SAVED batch_024_p24.json (1 Qs in 21.5s)
[2026-11-11 16:05:56] [LocalWorker-2 - LOCAL_GPU] Starting SAT Math\The College Panda | page_029 ...
[2026-11-11 16:06:00] [Progress] Completed: 65/207 (31.4%) | Extracted: 71 Qs | Remaining: 142 | Rate: 11.3 p/min
[2026-11-11 16:06:01] [RemoteLab-3 - REMOTE_LABPC] ✓ SAVED batch_023_p23.json (1 Qs in 34.5s)
[2026-11-11 16:06:01] [RemoteLab-3 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_030 ...
[2026-11-11 16:06:05] [Progress] Completed: 66/207 (31.9%) | Extracted: 72 Qs | Remaining: 141 | Rate: 11.3 p/min
[2026-11-11 16:06:06] [LocalWorker-1 - LOCAL_GPU] ✓ SAVED batch_026_p26.json (1 Qs in 21.6s)
[2026-11-11 16:06:06] [LocalWorker-1 - LOCAL_GPU] Starting SAT Math\The College Panda | page_031 ...
[2026-11-11 16:06:09] [RemoteLab-2 - REMOTE_LABPC] ✓ SAVED batch_025_p25.json (1 Qs in 33.0s)
[2026-11-11 16:06:09] [RemoteLab-2 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_032 ...
[2026-11-11 16:06:10] [Progress] Completed: 68/207 (32.9%) | Extracted: 74 Qs | Remaining: 139 | Rate: 11.5 p/min
[2026-11-11 16:06:15] [Progress] Completed: 68/207 (32.9%) | Extracted: 74 Qs | Remaining: 139 | Rate: 11.3 p/min
[2026-11-11 16:06:16] [LocalWorker-2 - LOCAL_GPU] ✓ SAVED batch_029_p29.json (1 Qs in 19.5s)
[2026-11-11 16:06:16] [LocalWorker-2 - LOCAL_GPU] Starting SAT Math\The College Panda | page_033 ...
[2026-11-11 16:06:16] [RemoteLab-1 - REMOTE_LABPC] ✓ SAVED batch_027_p27.json (1 Qs in 31.6s)
[2026-11-11 16:06:16] [RemoteLab-1 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_034 ...
[2026-11-11 16:06:20] [Progress] Completed: 70/207 (33.8%) | Extracted: 76 Qs | Remaining: 137 | Rate: 11.5 p/min
[2026-11-11 16:06:24] [LocalWorker-1 - LOCAL_GPU] ✓ SAVED batch_031_p31.json (1 Qs in 18.4s)
[2026-11-11 16:06:24] [LocalWorker-1 - LOCAL_GPU] Starting SAT Math\The College Panda | page_035 ...
[2026-11-11 16:06:24] [RemoteLab-4 - REMOTE_LABPC] ✓ SAVED batch_028_p28.json (1 Qs in 31.2s)
[2026-11-11 16:06:24] [RemoteLab-4 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_036 ...
[2026-11-11 16:06:25] [Progress] Completed: 72/207 (34.8%) | Extracted: 78 Qs | Remaining: 135 | Rate: 11.7 p/min
[2026-11-11 16:06:30] [Progress] Completed: 72/207 (34.8%) | Extracted: 78 Qs | Remaining: 135 | Rate: 11.5 p/min
[2026-11-11 16:06:33] [RemoteLab-3 - REMOTE_LABPC] ✓ SAVED batch_030_p30.json (1 Qs in 31.9s)
[2026-11-11 16:06:33] [RemoteLab-3 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_037 ...
[2026-11-11 16:06:33] [LocalWorker-2 - LOCAL_GPU] ✓ SAVED batch_033_p33.json (1 Qs in 17.1s)
[2026-11-11 16:06:33] [LocalWorker-2 - LOCAL_GPU] Starting SAT Math\The College Panda | page_038 ...
[2026-11-11 16:06:35] [Progress] Completed: 74/207 (35.7%) | Extracted: 80 Qs | Remaining: 133 | Rate: 11.7 p/min
[2026-11-11 16:06:39] [RemoteLab-2 - REMOTE_LABPC] ✓ SAVED batch_032_p32.json (1 Qs in 30.3s)
[2026-11-11 16:06:39] [RemoteLab-2 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_039 ...
[2026-11-11 16:06:40] [Progress] Completed: 75/207 (36.2%) | Extracted: 81 Qs | Remaining: 132 | Rate: 11.7 p/min
[2026-11-11 16:06:45] [Progress] Completed: 75/207 (36.2%) | Extracted: 81 Qs | Remaining: 132 | Rate: 11.5 p/min
[2026-11-11 16:06:45] [RemoteLab-1 - REMOTE_LABPC] ✓ SAVED batch_034_p34.json (1 Qs in 29.1s)
[2026-11-11 16:06:45] [RemoteLab-1 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_040 ...
[2026-11-11 16:06:46] [LocalWorker-1 - LOCAL_GPU] ✓ SAVED batch_035_p35.json (1 Qs in 21.5s)
[2026-11-11 16:06:46] [LocalWorker-1 - LOCAL_GPU] Starting SAT Math\The College Panda | page_041 ...
[2026-11-11 16:06:50] [Progress] Completed: 77/207 (37.2%) | Extracted: 83 Qs | Remaining: 130 | Rate: 11.7 p/min
[2026-11-11 16:06:55] [Progress] Completed: 77/207 (37.2%) | Extracted: 83 Qs | Remaining: 130 | Rate: 11.5 p/min
[2026-11-11 16:07:00] [Progress] Completed: 77/207 (37.2%) | Extracted: 83 Qs | Remaining: 130 | Rate: 11.4 p/min
[2026-11-11 16:07:03] [RemoteLab-4 - REMOTE_LABPC] ✗ Attempt 1 failed for page_036: Unterminated string starting at: line 6 column 19 (char 129)
[2026-11-11 16:07:05] [Progress] Completed: 77/207 (37.2%) | Extracted: 83 Qs | Remaining: 130 | Rate: 11.3 p/min
[2026-11-11 16:07:10] [Progress] Completed: 77/207 (37.2%) | Extracted: 83 Qs | Remaining: 130 | Rate: 11.1 p/min
[2026-11-11 16:07:11] [LocalWorker-2 - LOCAL_GPU] ✗ Attempt 1 failed for page_038: Unterminated string starting at: line 6 column 19 (char 129)
[2026-11-11 16:07:13] [RemoteLab-3 - REMOTE_LABPC] ✓ SAVED batch_037_p37.json (1 Qs in 40.0s)
[2026-11-11 16:07:13] [RemoteLab-3 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_042 ...
[2026-11-11 16:07:15] [Progress] Completed: 78/207 (37.7%) | Extracted: 84 Qs | Remaining: 129 | Rate: 11.1 p/min
[2026-11-11 16:07:19] [RemoteLab-2 - REMOTE_LABPC] ✓ SAVED batch_039_p39.json (1 Qs in 40.2s)
[2026-11-11 16:07:19] [RemoteLab-2 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_043 ...
[2026-11-11 16:07:20] [Progress] Completed: 79/207 (38.2%) | Extracted: 85 Qs | Remaining: 128 | Rate: 11.1 p/min
[2026-11-11 16:07:20] [LocalWorker-1 - LOCAL_GPU] ✓ SAVED batch_041_p41.json (1 Qs in 34.3s)
[2026-11-11 16:07:20] [LocalWorker-1 - LOCAL_GPU] Starting SAT Math\The College Panda | page_044 ...
[2026-11-11 16:07:25] [Progress] Completed: 80/207 (38.6%) | Extracted: 86 Qs | Remaining: 127 | Rate: 11.2 p/min
[2026-11-11 16:07:25] [RemoteLab-1 - REMOTE_LABPC] ✓ SAVED batch_040_p40.json (1 Qs in 40.2s)
[2026-11-11 16:07:25] [RemoteLab-1 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_045 ...
[2026-11-11 16:07:30] [Progress] Completed: 81/207 (39.1%) | Extracted: 87 Qs | Remaining: 126 | Rate: 11.2 p/min
[2026-11-11 16:07:30] [LocalWorker-2 - LOCAL_GPU] ✓ SAVED batch_038_p38.json (1 Qs in 57.3s)
[2026-11-11 16:07:30] [LocalWorker-2 - LOCAL_GPU] Starting SAT Math\The College Panda | page_046 ...
[2026-11-11 16:07:35] [Progress] Completed: 82/207 (39.6%) | Extracted: 88 Qs | Remaining: 125 | Rate: 11.2 p/min
[2026-11-11 16:07:35] [RemoteLab-4 - REMOTE_LABPC] ✓ SAVED batch_036_p36.json (1 Qs in 70.4s)
[2026-11-11 16:07:35] [RemoteLab-4 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_047 ...
[2026-11-11 16:07:39] [LocalWorker-1 - LOCAL_GPU] ✓ SAVED batch_044_p44.json (1 Qs in 18.9s)
[2026-11-11 16:07:39] [LocalWorker-1 - LOCAL_GPU] Starting SAT Math\The College Panda | page_048 ...
[2026-11-11 16:07:40] [Progress] Completed: 84/207 (40.6%) | Extracted: 90 Qs | Remaining: 123 | Rate: 11.3 p/min
[2026-11-11 16:07:42] [RemoteLab-3 - REMOTE_LABPC] ✓ SAVED batch_042_p42.json (1 Qs in 29.5s)
[2026-11-11 16:07:42] [RemoteLab-3 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_049 ...
[2026-11-11 16:07:45] [Progress] Completed: 85/207 (41.1%) | Extracted: 91 Qs | Remaining: 122 | Rate: 11.3 p/min
[2026-11-11 16:07:49] [LocalWorker-2 - LOCAL_GPU] ✓ SAVED batch_046_p46.json (1 Qs in 18.6s)
[2026-11-11 16:07:49] [LocalWorker-2 - LOCAL_GPU] Starting SAT Math\The College Panda | page_050 ...
[2026-11-11 16:07:50] [Progress] Completed: 86/207 (41.5%) | Extracted: 92 Qs | Remaining: 121 | Rate: 11.3 p/min
[2026-11-11 16:07:52] [RemoteLab-2 - REMOTE_LABPC] ✓ SAVED batch_043_p43.json (1 Qs in 33.2s)
[2026-11-11 16:07:52] [RemoteLab-2 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_051 ...
[2026-11-11 16:07:55] [Progress] Completed: 87/207 (42.0%) | Extracted: 93 Qs | Remaining: 120 | Rate: 11.3 p/min
[2026-11-11 16:07:57] [LocalWorker-1 - LOCAL_GPU] ✓ SAVED batch_048_p48.json (1 Qs in 18.1s)
[2026-11-11 16:07:57] [LocalWorker-1 - LOCAL_GPU] Starting SAT Math\The College Panda | page_052 ...
[2026-11-11 16:08:00] [Progress] Completed: 88/207 (42.5%) | Extracted: 94 Qs | Remaining: 119 | Rate: 11.4 p/min
[2026-11-11 16:08:02] [RemoteLab-1 - REMOTE_LABPC] ✓ SAVED batch_045_p45.json (1 Qs in 37.1s)
[2026-11-11 16:08:02] [RemoteLab-1 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_053 ...
[2026-11-11 16:08:05] [Progress] Completed: 89/207 (43.0%) | Extracted: 95 Qs | Remaining: 118 | Rate: 11.4 p/min
[2026-11-11 16:08:06] [LocalWorker-2 - LOCAL_GPU] ✓ SAVED batch_050_p50.json (1 Qs in 17.0s)
[2026-11-11 16:08:06] [LocalWorker-2 - LOCAL_GPU] Starting SAT Math\The College Panda | page_054 ...
[2026-11-11 16:08:10] [Progress] Completed: 90/207 (43.5%) | Extracted: 96 Qs | Remaining: 117 | Rate: 11.4 p/min
[2026-11-11 16:08:11] [RemoteLab-4 - REMOTE_LABPC] ✓ SAVED batch_047_p47.json (1 Qs in 35.8s)
[2026-11-11 16:08:11] [RemoteLab-4 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_055 ...
[2026-11-11 16:08:15] [Progress] Completed: 91/207 (44.0%) | Extracted: 97 Qs | Remaining: 116 | Rate: 11.4 p/min
[2026-11-11 16:08:16] [LocalWorker-1 - LOCAL_GPU] ✓ SAVED batch_052_p52.json (1 Qs in 18.7s)
[2026-11-11 16:08:16] [LocalWorker-1 - LOCAL_GPU] Starting SAT Math\The College Panda | page_056 ...
[2026-11-11 16:08:20] [Progress] Completed: 92/207 (44.4%) | Extracted: 98 Qs | Remaining: 115 | Rate: 11.4 p/min
[2026-11-11 16:08:20] [RemoteLab-3 - REMOTE_LABPC] ✓ SAVED batch_049_p49.json (1 Qs in 37.7s)
[2026-11-11 16:08:20] [RemoteLab-3 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_057 ...
[2026-11-11 16:08:25] [Progress] Completed: 93/207 (44.9%) | Extracted: 99 Qs | Remaining: 114 | Rate: 11.4 p/min
[2026-11-11 16:08:27] [LocalWorker-2 - LOCAL_GPU] ✓ SAVED batch_054_p54.json (1 Qs in 20.9s)
[2026-11-11 16:08:27] [LocalWorker-2 - LOCAL_GPU] Starting SAT Math\The College Panda | page_058 ...
[2026-11-11 16:08:30] [Progress] Completed: 94/207 (45.4%) | Extracted: 100 Qs | Remaining: 113 | Rate: 11.4 p/min
[2026-11-11 16:08:30] [RemoteLab-2 - REMOTE_LABPC] ✓ SAVED batch_051_p51.json (1 Qs in 37.8s)
[2026-11-11 16:08:30] [RemoteLab-2 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_059 ...
[2026-11-11 16:08:35] [Progress] Completed: 95/207 (45.9%) | Extracted: 101 Qs | Remaining: 112 | Rate: 11.4 p/min
[2026-11-11 16:08:37] [RemoteLab-1 - REMOTE_LABPC] ✓ SAVED batch_053_p53.json (1 Qs in 34.7s)
[2026-11-11 16:08:37] [RemoteLab-1 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_060 ...
[2026-11-11 16:08:38] [LocalWorker-1 - LOCAL_GPU] ✓ SAVED batch_056_p56.json (1 Qs in 21.8s)
[2026-11-11 16:08:38] [LocalWorker-1 - LOCAL_GPU] Starting SAT Math\The College Panda | page_061 ...
[2026-11-11 16:08:40] [Progress] Completed: 97/207 (46.9%) | Extracted: 103 Qs | Remaining: 110 | Rate: 11.5 p/min
[2026-11-11 16:08:45] [Progress] Completed: 97/207 (46.9%) | Extracted: 103 Qs | Remaining: 110 | Rate: 11.4 p/min
[2026-11-11 16:08:45] [RemoteLab-4 - REMOTE_LABPC] ✓ SAVED batch_055_p55.json (1 Qs in 34.2s)
[2026-11-11 16:08:45] [RemoteLab-4 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_062 ...
[2026-11-11 16:08:47] [LocalWorker-2 - LOCAL_GPU] ✓ SAVED batch_058_p58.json (1 Qs in 20.3s)
[2026-11-11 16:08:47] [LocalWorker-2 - LOCAL_GPU] Starting SAT Math\The College Panda | page_063 ...
[2026-11-11 16:08:50] [Progress] Completed: 99/207 (47.8%) | Extracted: 105 Qs | Remaining: 108 | Rate: 11.5 p/min
[2026-11-11 16:08:52] [RemoteLab-3 - REMOTE_LABPC] ✓ SAVED batch_057_p57.json (1 Qs in 31.9s)
[2026-11-11 16:08:52] [RemoteLab-3 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_064 ...
[2026-11-11 16:08:55] [Progress] Completed: 100/207 (48.3%) | Extracted: 106 Qs | Remaining: 107 | Rate: 11.5 p/min
[2026-11-11 16:08:59] [LocalWorker-1 - LOCAL_GPU] ✓ SAVED batch_061_p61.json (1 Qs in 21.1s)
[2026-11-11 16:08:59] [LocalWorker-1 - LOCAL_GPU] Starting SAT Math\The College Panda | page_065 ...
[2026-11-11 16:09:00] [Progress] Completed: 101/207 (48.8%) | Extracted: 107 Qs | Remaining: 106 | Rate: 11.5 p/min
[2026-11-11 16:09:01] [RemoteLab-2 - REMOTE_LABPC] ✓ SAVED batch_059_p59.json (1 Qs in 31.0s)
[2026-11-11 16:09:01] [RemoteLab-2 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_066 ...
[2026-11-11 16:09:05] [Progress] Completed: 102/207 (49.3%) | Extracted: 108 Qs | Remaining: 105 | Rate: 11.5 p/min
[2026-11-11 16:09:09] [RemoteLab-1 - REMOTE_LABPC] ✓ SAVED batch_060_p60.json (1 Qs in 32.1s)
[2026-11-11 16:09:09] [RemoteLab-1 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_067 ...
[2026-11-11 16:09:10] [Progress] Completed: 103/207 (49.8%) | Extracted: 109 Qs | Remaining: 104 | Rate: 11.5 p/min
[2026-11-11 16:09:11] [LocalWorker-2 - LOCAL_GPU] ✓ SAVED batch_063_p63.json (1 Qs in 24.3s)
[2026-11-11 16:09:11] [LocalWorker-2 - LOCAL_GPU] Starting SAT Math\The College Panda | page_068 ...
[2026-11-11 16:09:15] [Progress] Completed: 104/207 (50.2%) | Extracted: 110 Qs | Remaining: 103 | Rate: 11.6 p/min
[2026-11-11 16:09:18] [RemoteLab-4 - REMOTE_LABPC] ✓ SAVED batch_062_p62.json (1 Qs in 33.3s)
[2026-11-11 16:09:18] [RemoteLab-4 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_069 ...
[2026-11-11 16:09:20] [Progress] Completed: 105/207 (50.7%) | Extracted: 111 Qs | Remaining: 102 | Rate: 11.6 p/min
[2026-11-11 16:09:21] [LocalWorker-1 - LOCAL_GPU] ✓ SAVED batch_065_p65.json (1 Qs in 22.1s)
[2026-11-11 16:09:21] [LocalWorker-1 - LOCAL_GPU] Starting SAT Math\The College Panda | page_070 ...
[2026-11-11 16:09:25] [Progress] Completed: 106/207 (51.2%) | Extracted: 112 Qs | Remaining: 101 | Rate: 11.6 p/min
[2026-11-11 16:09:26] [RemoteLab-3 - REMOTE_LABPC] ✓ SAVED batch_064_p64.json (1 Qs in 33.7s)
[2026-11-11 16:09:26] [RemoteLab-3 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_071 ...
[2026-11-11 16:09:30] [Progress] Completed: 107/207 (51.7%) | Extracted: 113 Qs | Remaining: 100 | Rate: 11.6 p/min
[2026-11-11 16:09:33] [RemoteLab-2 - REMOTE_LABPC] ✓ SAVED batch_066_p66.json (1 Qs in 31.7s)
[2026-11-11 16:09:33] [RemoteLab-2 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_072 ...
[2026-11-11 16:09:34] [LocalWorker-2 - LOCAL_GPU] ✓ SAVED batch_068_p68.json (1 Qs in 22.7s)
[2026-11-11 16:09:34] [LocalWorker-2 - LOCAL_GPU] Starting SAT Math\The College Panda | page_073 ...
[2026-11-11 16:09:35] [Progress] Completed: 109/207 (52.7%) | Extracted: 115 Qs | Remaining: 98 | Rate: 11.7 p/min
[2026-11-11 16:09:40] [Progress] Completed: 109/207 (52.7%) | Extracted: 115 Qs | Remaining: 98 | Rate: 11.6 p/min
[2026-11-11 16:09:41] [RemoteLab-1 - REMOTE_LABPC] ✓ SAVED batch_067_p67.json (1 Qs in 32.0s)
[2026-11-11 16:09:41] [RemoteLab-1 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_074 ...
[2026-11-11 16:09:45] [Progress] Completed: 110/207 (53.1%) | Extracted: 116 Qs | Remaining: 97 | Rate: 11.6 p/min
[2026-11-11 16:09:47] [LocalWorker-1 - LOCAL_GPU] ✓ SAVED batch_070_p70.json (1 Qs in 26.3s)
[2026-11-11 16:09:47] [LocalWorker-1 - LOCAL_GPU] Starting SAT Math\The College Panda | page_075 ...
[2026-11-11 16:09:50] [Progress] Completed: 111/207 (53.6%) | Extracted: 117 Qs | Remaining: 96 | Rate: 11.6 p/min
[2026-11-11 16:09:50] [RemoteLab-4 - REMOTE_LABPC] ✓ SAVED batch_069_p69.json (1 Qs in 32.4s)
[2026-11-11 16:09:50] [RemoteLab-4 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_076 ...
[2026-11-11 16:09:55] [Progress] Completed: 112/207 (54.1%) | Extracted: 118 Qs | Remaining: 95 | Rate: 11.6 p/min
[2026-11-11 16:09:56] [LocalWorker-2 - LOCAL_GPU] ✓ SAVED batch_073_p73.json (1 Qs in 22.0s)
[2026-11-11 16:09:56] [LocalWorker-2 - LOCAL_GPU] Starting SAT Math\The College Panda | page_077 ...
[2026-11-11 16:09:57] [RemoteLab-3 - REMOTE_LABPC] ✓ SAVED batch_071_p71.json (1 Qs in 31.8s)
[2026-11-11 16:09:57] [RemoteLab-3 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_078 ...
[2026-11-11 16:10:00] [Progress] Completed: 114/207 (55.1%) | Extracted: 120 Qs | Remaining: 93 | Rate: 11.7 p/min
[2026-11-11 16:10:04] [RemoteLab-2 - REMOTE_LABPC] ✓ SAVED batch_072_p72.json (1 Qs in 31.3s)
[2026-11-11 16:10:04] [RemoteLab-2 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_079 ...
[2026-11-11 16:10:05] [Progress] Completed: 115/207 (55.6%) | Extracted: 121 Qs | Remaining: 92 | Rate: 11.7 p/min
[2026-11-11 16:10:08] [LocalWorker-1 - LOCAL_GPU] ✓ SAVED batch_075_p75.json (1 Qs in 20.5s)
[2026-11-11 16:10:08] [LocalWorker-1 - LOCAL_GPU] Starting SAT Math\The College Panda | page_080 ...
[2026-11-11 16:10:10] [Progress] Completed: 116/207 (56.0%) | Extracted: 122 Qs | Remaining: 91 | Rate: 11.7 p/min
[2026-11-11 16:10:13] [RemoteLab-1 - REMOTE_LABPC] ✓ SAVED batch_074_p74.json (1 Qs in 31.6s)
[2026-11-11 16:10:13] [RemoteLab-1 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_081 ...
[2026-11-11 16:10:15] [Progress] Completed: 117/207 (56.5%) | Extracted: 123 Qs | Remaining: 90 | Rate: 11.7 p/min
[2026-11-11 16:10:20] [LocalWorker-2 - LOCAL_GPU] ✓ SAVED batch_077_p77.json (1 Qs in 23.6s)
[2026-11-11 16:10:20] [LocalWorker-2 - LOCAL_GPU] Starting SAT Math\The College Panda | page_082 ...
[2026-11-11 16:10:20] [Progress] Completed: 118/207 (57.0%) | Extracted: 124 Qs | Remaining: 89 | Rate: 11.7 p/min
[2026-11-11 16:10:21] [RemoteLab-4 - REMOTE_LABPC] ✓ SAVED batch_076_p76.json (1 Qs in 30.1s)
[2026-11-11 16:10:21] [RemoteLab-4 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_083 ...
[2026-11-11 16:10:25] [Progress] Completed: 119/207 (57.5%) | Extracted: 125 Qs | Remaining: 88 | Rate: 11.7 p/min
[2026-11-11 16:10:29] [RemoteLab-3 - REMOTE_LABPC] ✓ SAVED batch_078_p78.json (1 Qs in 31.9s)
[2026-11-11 16:10:29] [RemoteLab-3 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_084 ...
[2026-11-11 16:10:30] [Progress] Completed: 120/207 (58.0%) | Extracted: 126 Qs | Remaining: 87 | Rate: 11.7 p/min
[2026-11-11 16:10:30] [LocalWorker-1 - LOCAL_GPU] ✓ SAVED batch_080_p80.json (1 Qs in 22.3s)
[2026-11-11 16:10:30] [LocalWorker-1 - LOCAL_GPU] Starting SAT Math\The College Panda | page_085 ...
[2026-11-11 16:10:35] [Progress] Completed: 121/207 (58.5%) | Extracted: 127 Qs | Remaining: 86 | Rate: 11.7 p/min
[2026-11-11 16:10:38] [RemoteLab-2 - REMOTE_LABPC] ✓ SAVED batch_079_p79.json (1 Qs in 34.0s)
[2026-11-11 16:10:38] [RemoteLab-2 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_086 ...
[2026-11-11 16:10:40] [Progress] Completed: 122/207 (58.9%) | Extracted: 128 Qs | Remaining: 85 | Rate: 11.7 p/min
[2026-11-11 16:10:42] [LocalWorker-2 - LOCAL_GPU] ✓ SAVED batch_082_p82.json (1 Qs in 21.9s)
[2026-11-11 16:10:42] [LocalWorker-2 - LOCAL_GPU] Starting SAT Math\The College Panda | page_087 ...
[2026-11-11 16:10:45] [Progress] Completed: 123/207 (59.4%) | Extracted: 129 Qs | Remaining: 84 | Rate: 11.7 p/min
[2026-11-11 16:10:47] [RemoteLab-1 - REMOTE_LABPC] ✓ SAVED batch_081_p81.json (1 Qs in 34.0s)
[2026-11-11 16:10:47] [RemoteLab-1 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_088 ...
[2026-11-11 16:10:50] [Progress] Completed: 124/207 (59.9%) | Extracted: 130 Qs | Remaining: 83 | Rate: 11.7 p/min
[2026-11-11 16:10:54] [LocalWorker-1 - LOCAL_GPU] ✓ SAVED batch_085_p85.json (1 Qs in 23.8s)
[2026-11-11 16:10:54] [LocalWorker-1 - LOCAL_GPU] Starting SAT Math\The College Panda | page_089 ...
[2026-11-11 16:10:55] [RemoteLab-4 - REMOTE_LABPC] ✓ SAVED batch_083_p83.json (1 Qs in 34.0s)
[2026-11-11 16:10:55] [RemoteLab-4 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_090 ...
[2026-11-11 16:10:55] [Progress] Completed: 126/207 (60.9%) | Extracted: 132 Qs | Remaining: 81 | Rate: 11.8 p/min
[2026-11-11 16:11:00] [Progress] Completed: 126/207 (60.9%) | Extracted: 132 Qs | Remaining: 81 | Rate: 11.7 p/min
[2026-11-11 16:11:01] [RemoteLab-3 - REMOTE_LABPC] ✓ SAVED batch_084_p84.json (1 Qs in 32.0s)
[2026-11-11 16:11:01] [RemoteLab-3 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_091 ...
[2026-11-11 16:11:03] [LocalWorker-2 - LOCAL_GPU] ✓ SAVED batch_087_p87.json (1 Qs in 21.8s)
[2026-11-11 16:11:03] [LocalWorker-2 - LOCAL_GPU] Starting SAT Math\The College Panda | page_092 ...
[2026-11-11 16:11:05] [Progress] Completed: 128/207 (61.8%) | Extracted: 134 Qs | Remaining: 79 | Rate: 11.8 p/min
[2026-11-11 16:11:09] [RemoteLab-2 - REMOTE_LABPC] ✓ SAVED batch_086_p86.json (1 Qs in 31.2s)
[2026-11-11 16:11:09] [RemoteLab-2 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_093 ...
[2026-11-11 16:11:10] [Progress] Completed: 129/207 (62.3%) | Extracted: 135 Qs | Remaining: 78 | Rate: 11.8 p/min
[2026-11-11 16:11:13] [LocalWorker-1 - LOCAL_GPU] ✓ SAVED batch_089_p89.json (1 Qs in 18.9s)
[2026-11-11 16:11:13] [LocalWorker-1 - LOCAL_GPU] Starting SAT Math\The College Panda | page_094 ...
[2026-11-11 16:11:15] [Progress] Completed: 130/207 (62.8%) | Extracted: 136 Qs | Remaining: 77 | Rate: 11.8 p/min
[2026-11-11 16:11:17] [RemoteLab-1 - REMOTE_LABPC] ✓ SAVED batch_088_p88.json (1 Qs in 29.7s)
[2026-11-11 16:11:17] [RemoteLab-1 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_095 ...
[2026-11-11 16:11:20] [Progress] Completed: 131/207 (63.3%) | Extracted: 137 Qs | Remaining: 76 | Rate: 11.8 p/min
[2026-11-11 16:11:22] [LocalWorker-2 - LOCAL_GPU] ✓ SAVED batch_092_p92.json (1 Qs in 18.6s)
[2026-11-11 16:11:22] [LocalWorker-2 - LOCAL_GPU] Starting SAT Math\The College Panda | page_096 ...
[2026-11-11 16:11:25] [Progress] Completed: 132/207 (63.8%) | Extracted: 138 Qs | Remaining: 75 | Rate: 11.8 p/min
[2026-11-11 16:11:25] [RemoteLab-4 - REMOTE_LABPC] ✓ SAVED batch_090_p90.json (1 Qs in 30.4s)
[2026-11-11 16:11:25] [RemoteLab-4 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_097 ...
[2026-11-11 16:11:30] [Progress] Completed: 133/207 (64.3%) | Extracted: 139 Qs | Remaining: 74 | Rate: 11.8 p/min
[2026-11-11 16:11:31] [LocalWorker-1 - LOCAL_GPU] ✓ SAVED batch_094_p94.json (1 Qs in 18.6s)
[2026-11-11 16:11:31] [LocalWorker-1 - LOCAL_GPU] Starting SAT Math\The College Panda | page_098 ...
[2026-11-11 16:11:34] [RemoteLab-3 - REMOTE_LABPC] ✓ SAVED batch_091_p91.json (1 Qs in 32.7s)
[2026-11-11 16:11:34] [RemoteLab-3 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_099 ...
[2026-11-11 16:11:35] [Progress] Completed: 135/207 (65.2%) | Extracted: 141 Qs | Remaining: 72 | Rate: 11.9 p/min
[2026-11-11 16:11:40] [Progress] Completed: 135/207 (65.2%) | Extracted: 141 Qs | Remaining: 72 | Rate: 11.8 p/min
[2026-11-11 16:11:41] [LocalWorker-2 - LOCAL_GPU] ✓ SAVED batch_096_p96.json (1 Qs in 18.9s)
[2026-11-11 16:11:41] [LocalWorker-2 - LOCAL_GPU] Starting SAT Math\The College Panda | page_100 ...
[2026-11-11 16:11:44] [RemoteLab-2 - REMOTE_LABPC] ✓ SAVED batch_093_p93.json (1 Qs in 34.4s)
[2026-11-11 16:11:44] [RemoteLab-2 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_101 ...
[2026-11-11 16:11:45] [Progress] Completed: 137/207 (66.2%) | Extracted: 143 Qs | Remaining: 70 | Rate: 11.9 p/min
[2026-11-11 16:11:50] [Progress] Completed: 137/207 (66.2%) | Extracted: 143 Qs | Remaining: 70 | Rate: 11.8 p/min
[2026-11-11 16:11:50] [LocalWorker-1 - LOCAL_GPU] ✓ SAVED batch_098_p98.json (1 Qs in 18.7s)
[2026-11-11 16:11:50] [LocalWorker-1 - LOCAL_GPU] Starting SAT Math\The College Panda | page_102 ...
[2026-11-11 16:11:53] [RemoteLab-1 - REMOTE_LABPC] ✓ SAVED batch_095_p95.json (1 Qs in 36.0s)
[2026-11-11 16:11:53] [RemoteLab-1 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_103 ...
[2026-11-11 16:11:55] [Progress] Completed: 139/207 (67.1%) | Extracted: 145 Qs | Remaining: 68 | Rate: 11.9 p/min
[2026-11-11 16:12:00] [Progress] Completed: 139/207 (67.1%) | Extracted: 145 Qs | Remaining: 68 | Rate: 11.8 p/min
[2026-11-11 16:12:01] [RemoteLab-4 - REMOTE_LABPC] ✓ SAVED batch_097_p97.json (1 Qs in 36.0s)
[2026-11-11 16:12:01] [RemoteLab-4 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_104 ...
[2026-11-11 16:12:02] [LocalWorker-2 - LOCAL_GPU] ✓ SAVED batch_100_p100.json (1 Qs in 21.6s)
[2026-11-11 16:12:02] [LocalWorker-2 - LOCAL_GPU] Starting SAT Math\The College Panda | page_105 ...
[2026-11-11 16:12:05] [Progress] Completed: 141/207 (68.1%) | Extracted: 147 Qs | Remaining: 66 | Rate: 11.9 p/min
[2026-11-11 16:12:07] [RemoteLab-3 - REMOTE_LABPC] ✓ SAVED batch_099_p99.json (1 Qs in 33.4s)
[2026-11-11 16:12:07] [RemoteLab-3 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_106 ...
[2026-11-11 16:12:10] [Progress] Completed: 142/207 (68.6%) | Extracted: 148 Qs | Remaining: 65 | Rate: 11.9 p/min
[2026-11-11 16:12:14] [LocalWorker-1 - LOCAL_GPU] ✓ SAVED batch_102_p102.json (1 Qs in 24.1s)
[2026-11-11 16:12:14] [LocalWorker-1 - LOCAL_GPU] Starting SAT Math\The College Panda | page_107 ...
[2026-11-11 16:12:15] [Progress] Completed: 143/207 (69.1%) | Extracted: 149 Qs | Remaining: 64 | Rate: 11.9 p/min
[2026-11-11 16:12:16] [RemoteLab-2 - REMOTE_LABPC] ✓ SAVED batch_101_p101.json (1 Qs in 32.7s)
[2026-11-11 16:12:16] [RemoteLab-2 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_108 ...
[2026-11-11 16:12:20] [Progress] Completed: 144/207 (69.6%) | Extracted: 150 Qs | Remaining: 63 | Rate: 11.9 p/min
[2026-11-11 16:12:25] [Progress] Completed: 144/207 (69.6%) | Extracted: 150 Qs | Remaining: 63 | Rate: 11.8 p/min
[2026-11-11 16:12:25] [LocalWorker-2 - LOCAL_GPU] ✓ SAVED batch_105_p105.json (1 Qs in 22.8s)
[2026-11-11 16:12:25] [LocalWorker-2 - LOCAL_GPU] Starting SAT Math\The College Panda | page_109 ...
[2026-11-11 16:12:25] [RemoteLab-1 - REMOTE_LABPC] ✓ SAVED batch_103_p103.json (1 Qs in 32.7s)
[2026-11-11 16:12:25] [RemoteLab-1 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_110 ...
[2026-11-11 16:12:30] [Progress] Completed: 146/207 (70.5%) | Extracted: 152 Qs | Remaining: 61 | Rate: 11.9 p/min
[2026-11-11 16:12:33] [RemoteLab-4 - REMOTE_LABPC] ✓ SAVED batch_104_p104.json (1 Qs in 32.1s)
[2026-11-11 16:12:33] [RemoteLab-4 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_111 ...
[2026-11-11 16:12:35] [Progress] Completed: 147/207 (71.0%) | Extracted: 153 Qs | Remaining: 60 | Rate: 11.9 p/min
[2026-11-11 16:12:35] [LocalWorker-1 - LOCAL_GPU] ✓ SAVED batch_107_p107.json (1 Qs in 20.8s)
[2026-11-11 16:12:35] [LocalWorker-1 - LOCAL_GPU] Starting SAT Math\The College Panda | page_112 ...
[2026-11-11 16:12:40] [Progress] Completed: 148/207 (71.5%) | Extracted: 154 Qs | Remaining: 59 | Rate: 11.9 p/min
[2026-11-11 16:12:42] [RemoteLab-3 - REMOTE_LABPC] ✓ SAVED batch_106_p106.json (1 Qs in 34.4s)
[2026-11-11 16:12:42] [RemoteLab-3 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_113 ...
[2026-11-11 16:12:44] [LocalWorker-2 - LOCAL_GPU] ✓ SAVED batch_109_p109.json (1 Qs in 19.0s)
[2026-11-11 16:12:44] [LocalWorker-2 - LOCAL_GPU] Starting SAT Math\The College Panda | page_114 ...
[2026-11-11 16:12:45] [Progress] Completed: 150/207 (72.5%) | Extracted: 156 Qs | Remaining: 57 | Rate: 12.0 p/min
[2026-11-11 16:12:49] [RemoteLab-2 - REMOTE_LABPC] ✓ SAVED batch_108_p108.json (1 Qs in 32.6s)
[2026-11-11 16:12:49] [RemoteLab-2 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_115 ...
[2026-11-11 16:12:50] [Progress] Completed: 151/207 (72.9%) | Extracted: 157 Qs | Remaining: 56 | Rate: 12.0 p/min
[2026-11-11 16:12:53] [LocalWorker-1 - LOCAL_GPU] ✓ SAVED batch_112_p112.json (1 Qs in 18.2s)
[2026-11-11 16:12:53] [LocalWorker-1 - LOCAL_GPU] Starting SAT Math\The College Panda | page_116 ...
[2026-11-11 16:12:55] [Progress] Completed: 152/207 (73.4%) | Extracted: 158 Qs | Remaining: 55 | Rate: 12.0 p/min
[2026-11-11 16:12:56] [RemoteLab-1 - REMOTE_LABPC] ✓ SAVED batch_110_p110.json (1 Qs in 30.8s)
[2026-11-11 16:12:56] [RemoteLab-1 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_117 ...
[2026-11-11 16:13:00] [Progress] Completed: 153/207 (73.9%) | Extracted: 159 Qs | Remaining: 54 | Rate: 12.0 p/min
[2026-11-11 16:13:03] [LocalWorker-2 - LOCAL_GPU] ✓ SAVED batch_114_p114.json (1 Qs in 18.3s)
[2026-11-11 16:13:03] [LocalWorker-2 - LOCAL_GPU] Starting SAT Math\The College Panda | page_118 ...
[2026-11-11 16:13:03] [RemoteLab-4 - REMOTE_LABPC] ✓ SAVED batch_111_p111.json (1 Qs in 29.7s)
[2026-11-11 16:13:03] [RemoteLab-4 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_119 ...
[2026-11-11 16:13:05] [Progress] Completed: 155/207 (74.9%) | Extracted: 161 Qs | Remaining: 52 | Rate: 12.1 p/min
[2026-11-11 16:13:09] [RemoteLab-3 - REMOTE_LABPC] ✓ SAVED batch_113_p113.json (1 Qs in 27.5s)
[2026-11-11 16:13:09] [RemoteLab-3 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_120 ...
[2026-11-11 16:13:10] [Progress] Completed: 156/207 (75.4%) | Extracted: 162 Qs | Remaining: 51 | Rate: 12.1 p/min
[2026-11-11 16:13:13] [LocalWorker-1 - LOCAL_GPU] ✓ SAVED batch_116_p116.json (1 Qs in 19.9s)
[2026-11-11 16:13:13] [LocalWorker-1 - LOCAL_GPU] Starting SAT Math\The College Panda | page_121 ...
[2026-11-11 16:13:15] [Progress] Completed: 157/207 (75.8%) | Extracted: 163 Qs | Remaining: 50 | Rate: 12.1 p/min
[2026-11-11 16:13:17] [RemoteLab-2 - REMOTE_LABPC] ✓ SAVED batch_115_p115.json (1 Qs in 27.6s)
[2026-11-11 16:13:17] [RemoteLab-2 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_122 ...
[2026-11-11 16:13:20] [Progress] Completed: 158/207 (76.3%) | Extracted: 164 Qs | Remaining: 49 | Rate: 12.1 p/min
[2026-11-11 16:13:23] [LocalWorker-2 - LOCAL_GPU] ✓ SAVED batch_118_p118.json (1 Qs in 20.4s)
[2026-11-11 16:13:23] [LocalWorker-2 - LOCAL_GPU] Starting SAT Math\The College Panda | page_123 ...
[2026-11-11 16:13:23] [RemoteLab-1 - REMOTE_LABPC] ✓ SAVED batch_117_p117.json (1 Qs in 27.0s)
[2026-11-11 16:13:23] [RemoteLab-1 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_124 ...
[2026-11-11 16:13:25] [Progress] Completed: 160/207 (77.3%) | Extracted: 166 Qs | Remaining: 47 | Rate: 12.1 p/min
[2026-11-11 16:13:29] [RemoteLab-4 - REMOTE_LABPC] ✓ SAVED batch_119_p119.json (1 Qs in 26.4s)
[2026-11-11 16:13:29] [RemoteLab-4 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_125 ...
[2026-11-11 16:13:30] [Progress] Completed: 161/207 (77.8%) | Extracted: 167 Qs | Remaining: 46 | Rate: 12.1 p/min
[2026-11-11 16:13:33] [LocalWorker-1 - LOCAL_GPU] ✓ SAVED batch_121_p121.json (1 Qs in 19.8s)
[2026-11-11 16:13:33] [LocalWorker-1 - LOCAL_GPU] Starting SAT Math\The College Panda | page_126 ...
[2026-11-11 16:13:35] [Progress] Completed: 162/207 (78.3%) | Extracted: 168 Qs | Remaining: 45 | Rate: 12.1 p/min
[2026-11-11 16:13:36] [RemoteLab-3 - REMOTE_LABPC] ✓ SAVED batch_120_p120.json (1 Qs in 26.5s)
[2026-11-11 16:13:36] [RemoteLab-3 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_127 ...
[2026-11-11 16:13:40] [Progress] Completed: 163/207 (78.7%) | Extracted: 169 Qs | Remaining: 44 | Rate: 12.1 p/min
[2026-11-11 16:13:43] [RemoteLab-2 - REMOTE_LABPC] ✓ SAVED batch_122_p122.json (1 Qs in 26.4s)
[2026-11-11 16:13:43] [RemoteLab-2 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_128 ...
[2026-11-11 16:13:45] [Progress] Completed: 164/207 (79.2%) | Extracted: 170 Qs | Remaining: 43 | Rate: 12.1 p/min
[2026-11-11 16:13:46] [LocalWorker-2 - LOCAL_GPU] ✓ SAVED batch_123_p123.json (1 Qs in 22.9s)
[2026-11-11 16:13:46] [LocalWorker-2 - LOCAL_GPU] Starting SAT Math\The College Panda | page_129 ...
[2026-11-11 16:13:50] [Progress] Completed: 165/207 (79.7%) | Extracted: 171 Qs | Remaining: 42 | Rate: 12.1 p/min
[2026-11-11 16:13:53] [RemoteLab-1 - REMOTE_LABPC] ✓ SAVED batch_124_p124.json (1 Qs in 29.6s)
[2026-11-11 16:13:53] [RemoteLab-1 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_130 ...
[2026-11-11 16:13:55] [Progress] Completed: 166/207 (80.2%) | Extracted: 172 Qs | Remaining: 41 | Rate: 12.1 p/min
[2026-11-11 16:14:00] [RemoteLab-4 - REMOTE_LABPC] ✓ SAVED batch_125_p125.json (1 Qs in 30.6s)
[2026-11-11 16:14:00] [RemoteLab-4 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_131 ...
[2026-11-11 16:14:00] [Progress] Completed: 167/207 (80.7%) | Extracted: 173 Qs | Remaining: 40 | Rate: 12.1 p/min
[2026-11-11 16:14:00] [LocalWorker-1 - LOCAL_GPU] ✓ SAVED batch_126_p126.json (1 Qs in 27.2s)
[2026-11-11 16:14:00] [LocalWorker-1 - LOCAL_GPU] Starting SAT Math\The College Panda | page_132 ...
[2026-11-11 16:14:05] [Progress] Completed: 168/207 (81.2%) | Extracted: 174 Qs | Remaining: 39 | Rate: 12.1 p/min
[2026-11-11 16:14:07] [RemoteLab-3 - REMOTE_LABPC] ✓ SAVED batch_127_p127.json (1 Qs in 30.9s)
[2026-11-11 16:14:07] [RemoteLab-3 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_133 ...
[2026-11-11 16:14:10] [Progress] Completed: 169/207 (81.6%) | Extracted: 175 Qs | Remaining: 38 | Rate: 12.1 p/min
[2026-11-11 16:14:15] [Progress] Completed: 169/207 (81.6%) | Extracted: 175 Qs | Remaining: 38 | Rate: 12.1 p/min
[2026-11-11 16:14:16] [RemoteLab-2 - REMOTE_LABPC] ✓ SAVED batch_128_p128.json (1 Qs in 32.7s)
[2026-11-11 16:14:16] [RemoteLab-2 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_134 ...
[2026-11-11 16:14:20] [Progress] Completed: 170/207 (82.1%) | Extracted: 176 Qs | Remaining: 37 | Rate: 12.1 p/min
[2026-11-11 16:14:22] [RemoteLab-1 - REMOTE_LABPC] ✓ SAVED batch_130_p130.json (1 Qs in 29.8s)
[2026-11-11 16:14:22] [RemoteLab-1 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_135 ...
[2026-11-11 16:14:25] [Progress] Completed: 171/207 (82.6%) | Extracted: 177 Qs | Remaining: 36 | Rate: 12.1 p/min
[2026-11-11 16:14:29] [RemoteLab-4 - REMOTE_LABPC] ✓ SAVED batch_131_p131.json (1 Qs in 29.5s)
[2026-11-11 16:14:29] [RemoteLab-4 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_136 ...
[2026-11-11 16:14:30] [Progress] Completed: 172/207 (83.1%) | Extracted: 178 Qs | Remaining: 35 | Rate: 12.1 p/min
[2026-11-11 16:14:35] [Progress] Completed: 172/207 (83.1%) | Extracted: 178 Qs | Remaining: 35 | Rate: 12.0 p/min
[2026-11-11 16:14:40] [LocalWorker-2 - LOCAL_GPU] ✓ SAVED batch_129_p129.json (1 Qs in 53.9s)
[2026-11-11 16:14:40] [LocalWorker-2 - LOCAL_GPU] Starting SAT Math\The College Panda | page_137 ...
[2026-11-11 16:14:40] [Progress] Completed: 173/207 (83.6%) | Extracted: 179 Qs | Remaining: 34 | Rate: 12.0 p/min
[2026-11-11 16:14:45] [Progress] Completed: 173/207 (83.6%) | Extracted: 179 Qs | Remaining: 34 | Rate: 11.9 p/min
[2026-11-11 16:14:47] [RemoteLab-3 - REMOTE_LABPC] ✓ SAVED batch_133_p133.json (5 Qs in 40.3s)
[2026-11-11 16:14:47] [RemoteLab-3 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_138 ...
[2026-11-11 16:14:50] [Progress] Completed: 174/207 (84.1%) | Extracted: 184 Qs | Remaining: 33 | Rate: 11.9 p/min
[2026-11-11 16:14:55] [Progress] Completed: 174/207 (84.1%) | Extracted: 184 Qs | Remaining: 33 | Rate: 11.9 p/min
[2026-11-11 16:14:56] [RemoteLab-2 - REMOTE_LABPC] ✓ SAVED batch_134_p134.json (1 Qs in 39.8s)
[2026-11-11 16:14:56] [RemoteLab-2 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_139 ...
[2026-11-11 16:15:00] [Progress] Completed: 175/207 (84.5%) | Extracted: 185 Qs | Remaining: 32 | Rate: 11.9 p/min
[2026-11-11 16:15:04] [RemoteLab-1 - REMOTE_LABPC] ✓ SAVED batch_135_p135.json (1 Qs in 41.2s)
[2026-11-11 16:15:04] [RemoteLab-1 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_140 ...
[2026-11-11 16:15:05] [Progress] Completed: 176/207 (85.0%) | Extracted: 186 Qs | Remaining: 31 | Rate: 11.9 p/min
[2026-11-11 16:15:10] [Progress] Completed: 176/207 (85.0%) | Extracted: 186 Qs | Remaining: 31 | Rate: 11.8 p/min
[2026-11-11 16:15:14] [RemoteLab-4 - REMOTE_LABPC] ✓ SAVED batch_136_p136.json (1 Qs in 44.4s)
[2026-11-11 16:15:14] [RemoteLab-4 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_141 ...
[2026-11-11 16:15:15] [Progress] Completed: 177/207 (85.5%) | Extracted: 187 Qs | Remaining: 30 | Rate: 11.8 p/min
[2026-11-11 16:15:16] [LocalWorker-1 - LOCAL_GPU] ✓ SAVED batch_132_p132.json (1 Qs in 75.9s)
[2026-11-11 16:15:16] [LocalWorker-1 - LOCAL_GPU] Starting SAT Math\The College Panda | page_142 ...
[2026-11-11 16:15:20] [Progress] Completed: 178/207 (86.0%) | Extracted: 188 Qs | Remaining: 29 | Rate: 11.8 p/min
[2026-11-11 16:15:21] [RemoteLab-3 - REMOTE_LABPC] ✓ SAVED batch_138_p138.json (1 Qs in 33.8s)
[2026-11-11 16:15:21] [RemoteLab-3 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_143 ...
[2026-11-11 16:15:25] [Progress] Completed: 179/207 (86.5%) | Extracted: 189 Qs | Remaining: 28 | Rate: 11.8 p/min
[2026-11-11 16:15:25] [LocalWorker-2 - LOCAL_GPU] ✓ SAVED batch_137_p137.json (1 Qs in 45.4s)
[2026-11-11 16:15:25] [LocalWorker-2 - LOCAL_GPU] Starting SAT Math\The College Panda | page_144 ...
[2026-11-11 16:15:27] [RemoteLab-2 - REMOTE_LABPC] ✓ SAVED batch_139_p139.json (1 Qs in 32.0s)
[2026-11-11 16:15:28] [RemoteLab-2 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_145 ...
[2026-11-11 16:15:30] [Progress] Completed: 181/207 (87.4%) | Extracted: 191 Qs | Remaining: 26 | Rate: 11.9 p/min
[2026-11-11 16:15:34] [RemoteLab-1 - REMOTE_LABPC] ✓ SAVED batch_140_p140.json (1 Qs in 29.9s)
[2026-11-11 16:15:34] [RemoteLab-1 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_146 ...
[2026-11-11 16:15:35] [Progress] Completed: 182/207 (87.9%) | Extracted: 192 Qs | Remaining: 25 | Rate: 11.9 p/min
[2026-11-11 16:15:36] [LocalWorker-1 - LOCAL_GPU] ✓ SAVED batch_142_p142.json (1 Qs in 19.8s)
[2026-11-11 16:15:36] [LocalWorker-1 - LOCAL_GPU] Starting SAT Math\The College Panda | page_147 ...
[2026-11-11 16:15:40] [Progress] Completed: 183/207 (88.4%) | Extracted: 193 Qs | Remaining: 24 | Rate: 11.9 p/min
[2026-11-11 16:15:41] [RemoteLab-4 - REMOTE_LABPC] ✓ SAVED batch_141_p141.json (1 Qs in 27.1s)
[2026-11-11 16:15:41] [RemoteLab-4 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_148 ...
[2026-11-11 16:15:45] [Progress] Completed: 184/207 (88.9%) | Extracted: 194 Qs | Remaining: 23 | Rate: 11.9 p/min
[2026-11-11 16:15:48] [RemoteLab-3 - REMOTE_LABPC] ✓ SAVED batch_143_p143.json (1 Qs in 27.1s)
[2026-11-11 16:15:48] [RemoteLab-3 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_149 ...
[2026-11-11 16:15:50] [Progress] Completed: 185/207 (89.4%) | Extracted: 195 Qs | Remaining: 22 | Rate: 11.9 p/min
[2026-11-11 16:15:50] [LocalWorker-2 - LOCAL_GPU] ✓ SAVED batch_144_p144.json (1 Qs in 24.9s)
[2026-11-11 16:15:50] [LocalWorker-2 - LOCAL_GPU] Starting SAT Math\The College Panda | page_150 ...
[2026-11-11 16:15:55] [Progress] Completed: 186/207 (89.9%) | Extracted: 196 Qs | Remaining: 21 | Rate: 11.9 p/min
[2026-11-11 16:15:58] [RemoteLab-2 - REMOTE_LABPC] ✓ SAVED batch_145_p145.json (1 Qs in 30.0s)
[2026-11-11 16:15:58] [RemoteLab-2 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_151 ...
[2026-11-11 16:15:58] [LocalWorker-1 - LOCAL_GPU] ✓ SAVED batch_147_p147.json (1 Qs in 22.6s)
[2026-11-11 16:15:58] [LocalWorker-1 - LOCAL_GPU] Starting SAT Math\The College Panda | page_152 ...
[2026-11-11 16:16:00] [Progress] Completed: 188/207 (90.8%) | Extracted: 198 Qs | Remaining: 19 | Rate: 11.9 p/min
[2026-11-11 16:16:05] [Progress] Completed: 188/207 (90.8%) | Extracted: 198 Qs | Remaining: 19 | Rate: 11.9 p/min
[2026-11-11 16:16:06] [RemoteLab-1 - REMOTE_LABPC] ✓ SAVED batch_146_p146.json (1 Qs in 32.1s)
[2026-11-11 16:16:06] [RemoteLab-1 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_153 ...
[2026-11-11 16:16:08] [LocalWorker-2 - LOCAL_GPU] ✓ SAVED batch_150_p150.json (1 Qs in 17.7s)
[2026-11-11 16:16:08] [LocalWorker-2 - LOCAL_GPU] Starting SAT Math\The College Panda | page_154 ...
[2026-11-11 16:16:10] [Progress] Completed: 190/207 (91.8%) | Extracted: 200 Qs | Remaining: 17 | Rate: 11.9 p/min
[2026-11-11 16:16:13] [RemoteLab-4 - REMOTE_LABPC] ✓ SAVED batch_148_p148.json (1 Qs in 32.4s)
[2026-11-11 16:16:13] [RemoteLab-4 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_155 ...
[2026-11-11 16:16:15] [Progress] Completed: 191/207 (92.3%) | Extracted: 201 Qs | Remaining: 16 | Rate: 11.9 p/min
[2026-11-11 16:16:17] [LocalWorker-1 - LOCAL_GPU] ✓ SAVED batch_152_p152.json (1 Qs in 18.2s)
[2026-11-11 16:16:17] [LocalWorker-1 - LOCAL_GPU] Starting SAT Math\The College Panda | page_156 ...
[2026-11-11 16:16:20] [Progress] Completed: 192/207 (92.8%) | Extracted: 202 Qs | Remaining: 15 | Rate: 11.9 p/min
[2026-11-11 16:16:22] [RemoteLab-3 - REMOTE_LABPC] ✓ SAVED batch_149_p149.json (1 Qs in 34.4s)
[2026-11-11 16:16:22] [RemoteLab-3 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_157 ...
[2026-11-11 16:16:25] [Progress] Completed: 193/207 (93.2%) | Extracted: 203 Qs | Remaining: 14 | Rate: 11.9 p/min
[2026-11-11 16:16:30] [Progress] Completed: 193/207 (93.2%) | Extracted: 203 Qs | Remaining: 14 | Rate: 11.9 p/min
[2026-11-11 16:16:30] [RemoteLab-2 - REMOTE_LABPC] ✓ SAVED batch_151_p151.json (1 Qs in 32.9s)
[2026-11-11 16:16:30] [RemoteLab-2 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_158 ...
[2026-11-11 16:16:35] [Progress] Completed: 194/207 (93.7%) | Extracted: 204 Qs | Remaining: 13 | Rate: 11.9 p/min
[2026-11-11 16:16:38] [RemoteLab-1 - REMOTE_LABPC] ✓ SAVED batch_153_p153.json (1 Qs in 32.3s)
[2026-11-11 16:16:38] [RemoteLab-1 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_159 ...
[2026-11-11 16:16:40] [Progress] Completed: 195/207 (94.2%) | Extracted: 205 Qs | Remaining: 12 | Rate: 11.9 p/min
[2026-11-11 16:16:42] [LocalWorker-2 - LOCAL_GPU] ✗ Attempt 1 failed for page_154: Expecting ',' delimiter: line 43 column 8 (char 2665)
[2026-11-11 16:16:45] [Progress] Completed: 195/207 (94.2%) | Extracted: 205 Qs | Remaining: 12 | Rate: 11.8 p/min
[2026-11-11 16:16:46] [RemoteLab-4 - REMOTE_LABPC] ✓ SAVED batch_155_p155.json (1 Qs in 33.3s)
[2026-11-11 16:16:46] [RemoteLab-4 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_160 ...
[2026-11-11 16:16:50] [Progress] Completed: 196/207 (94.7%) | Extracted: 206 Qs | Remaining: 11 | Rate: 11.8 p/min
[2026-11-11 16:16:53] [LocalWorker-1 - LOCAL_GPU] ✓ SAVED batch_156_p156.json (1 Qs in 36.2s)
[2026-11-11 16:16:53] [LocalWorker-1 - LOCAL_GPU] Starting SAT Math\The College Panda | page_161 ...
[2026-11-11 16:16:54] [RemoteLab-3 - REMOTE_LABPC] ✓ SAVED batch_157_p157.json (1 Qs in 31.6s)
[2026-11-11 16:16:54] [RemoteLab-3 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_162 ...
[2026-11-11 16:16:55] [Progress] Completed: 198/207 (95.7%) | Extracted: 208 Qs | Remaining: 9 | Rate: 11.9 p/min
[2026-11-11 16:17:00] [LocalWorker-2 - LOCAL_GPU] ✓ SAVED batch_154_p154.json (1 Qs in 52.0s)
[2026-11-11 16:17:00] [LocalWorker-2 - LOCAL_GPU] Starting SAT Math\The College Panda | page_163 ...
[2026-11-11 16:17:00] [Progress] Completed: 199/207 (96.1%) | Extracted: 209 Qs | Remaining: 8 | Rate: 11.9 p/min
[2026-11-11 16:17:01] [RemoteLab-2 - REMOTE_LABPC] ✓ SAVED batch_158_p158.json (1 Qs in 31.0s)
[2026-11-11 16:17:01] [RemoteLab-2 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_164 ...
[2026-11-11 16:17:05] [Progress] Completed: 200/207 (96.6%) | Extracted: 210 Qs | Remaining: 7 | Rate: 11.9 p/min
[2026-11-11 16:17:08] [RemoteLab-1 - REMOTE_LABPC] ✓ SAVED batch_159_p159.json (1 Qs in 30.0s)
[2026-11-11 16:17:08] [RemoteLab-1 - REMOTE_LABPC] Starting SAT Math\The College Panda | page_165 ...
[2026-11-11 16:17:09] [LocalWorker-1 - LOCAL_GPU] ✓ SAVED batch_161_p161.json (1 Qs in 16.0s)
[2026-11-11 16:17:10] [Progress] Completed: 202/207 (97.6%) | Extracted: 212 Qs | Remaining: 5 | Rate: 11.9 p/min
[2026-11-11 16:17:14] [RemoteLab-4 - REMOTE_LABPC] ✓ SAVED batch_160_p160.json (1 Qs in 27.8s)
[2026-11-11 16:17:15] [Progress] Completed: 203/207 (98.1%) | Extracted: 213 Qs | Remaining: 4 | Rate: 11.9 p/min
[2026-11-11 16:17:19] [LocalWorker-2 - LOCAL_GPU] ✓ SAVED batch_163_p163.json (1 Qs in 19.1s)
[2026-11-11 16:17:20] [Progress] Completed: 204/207 (98.6%) | Extracted: 214 Qs | Remaining: 3 | Rate: 11.9 p/min
[2026-11-11 16:17:24] [RemoteLab-3 - REMOTE_LABPC] ✓ SAVED batch_162_p162.json (1 Qs in 29.8s)
[2026-11-11 16:17:25] [Progress] Completed: 205/207 (99.0%) | Extracted: 215 Qs | Remaining: 2 | Rate: 11.9 p/min
[2026-11-11 16:17:30] [Progress] Completed: 205/207 (99.0%) | Extracted: 215 Qs | Remaining: 2 | Rate: 11.9 p/min
[2026-11-11 16:17:33] [RemoteLab-2 - REMOTE_LABPC] ✓ SAVED batch_164_p164.json (1 Qs in 31.9s)
[2026-11-11 16:17:35] [Progress] Completed: 206/207 (99.5%) | Extracted: 216 Qs | Remaining: 1 | Rate: 11.9 p/min
[2026-11-11 16:17:40] [Progress] Completed: 206/207 (99.5%) | Extracted: 216 Qs | Remaining: 1 | Rate: 11.8 p/min
[2026-11-11 16:17:43] [RemoteLab-1 - REMOTE_LABPC] ✓ SAVED batch_165_p165.json (1 Qs in 35.3s)
[2026-11-11 16:17:45] [Progress] Completed: 207/207 (100.0%) | Extracted: 217 Qs | Remaining: 0 | Rate: 11.8 p/min
[2026-11-11 16:17:50] [Progress] Completed: 207/207 (100.0%) | Extracted: 217 Qs | Remaining: 0 | Rate: 11.8 p/min
[2026-11-11 16:17:50] ================================================================================
[2026-11-11 16:17:50] All worker threads finished in 1055.3 seconds.
[2026-11-11 16:17:50] Total Pages Processed: 207
[2026-11-11 16:17:50] Total Questions Saved: 217
[2026-11-11 16:17:50] Total Failures: 0
[2026-11-11 16:17:50] ================================================================================
```

### 4.8 Local RTX 4060 Ultra Parser Daemon Log (`local_ultra_run.log` — 4.82 MB / 54,275 Lines)

- **Source File:** `D:\Prep404\Prep404_Datasets\Books\aapathshala_parser\local_ultra_run.log`
- **File Size:** `4,823,273` bytes (4.60 MB)
- **Total Terminal Lines:** `54,275`
- **Time Span:** `11/29/2026 13:05:41` -> `11/29/2026 13:05:41`
- **Exact Event Telemetry Extracted Across All 54,275 Lines:**
  - `book_completions`: **813**
  - `downloads`: **860**
  - `errors_or_warnings`: **2,653**
  - `pages_ok`: **29,602**
  - `rate_limit_429_events`: **31**
  - `tier3_slices`: **8,018**
  - `tier4_escalations`: **7,796**

#### Verbatim Startup & Initialization Block (Lines 1–150)

```text
=== LOG ROTATED AT 11/29/2026 13:05:41 ===
📊 Synced manifest: {'imported': 26653, 'duplicates_skipped': 26043} | Google Sheet: {'sheet_rows': 28558, 'marked_completed': 1216}

=== ULTRA LOCAL PARSER SQLITE STATS ===
DB: D:\Prep404\Prep404_Datasets\Books\aapathshala_parsed\ultra_local_state.db | Cached unique pages: 5,948
  cluster_active:      2 books | pages=       0 (unicode=0, bijoy=0, vision=0)
  completed     :  1,226 books | pages=  35,731 (unicode=689, bijoy=1,099, vision=5,786)
  deferred      :  1,114 books | pages=       0 (unicode=0, bijoy=0, vision=0)
  duplicate     :  6,127 books | pages=       0 (unicode=0, bijoy=0, vision=0)
  pending       : 18,186 books | pages=       0 (unicode=0, bijoy=0, vision=0)

📥 [DOWNLOAD] M-1.6+7 ত্রিকোণমিতিক অনুপাত ও সংযুক্ত কোণের ত্রিকোণমিতিক অনুপাত.pdf (7.1 MB)
📖 [M-1.6+7 ত্রিকোণমিতিক অনুপাত ও সংযুক্ত কোণের ত্রিকোণমিতিক অনুপাত.pdf] 32p | CPU solved 0/32 (unicode=0, bijoy=0, blank=0) in 1.76s | GPU needed: 32p
   🔧 [SCRIPT GUARD] p024 (non_bengali_indic_drift) -> cropping dark top banner & retrying hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ✂️ [TIER3 SLICE] p029 (truncated) -> Top/Bottom on hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ✂️ [TIER3 SLICE] p030 (truncated) -> Top/Bottom on hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ⚠️ [TIER4 ESCALATE] p024 (non_bengali_indic_drift) -> qwen2.5vl:3b (sliced)
   ✅ p029/032 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 59.43s -> 3859 chars
   ✅ p030/032 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 72.45s -> 3089 chars
   ✅ p031/032 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 24.11s -> 3920 chars
   ✅ p024/032 [qwen2.5vl:3b] 44.10s -> 2703 chars
   ✅ p032/032 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 16.68s -> 3736 chars
🎉 [DONE] M-1.6+7 ত্রিকোণমিতিক অনুপাত ও সংযুক্ত কোণের ত্রিকোণমিতিক অনুপাত.pdf | 32p in 96.7s (0.33 p/s) | zstd=26KB | sheet=SYNCED -> D:\Prep404\Prep404_Datasets\Books\aapathshala_parsed\admission_question_bank\_UDVASH_Varsity_QB__H.Math_1st_Paper__M-1.6+7_ত্রিকোণমিতিক_অনুপাত_ও_সং_1T_l_yvq\book.json

📥 [DOWNLOAD] KUET 2015-16.pdf (7.2 MB)
📖 [KUET 2015-16.pdf] 13p | CPU solved 0/13 (unicode=0, bijoy=0, blank=0) in 2.5s | GPU needed: 13p
   ✅ p002/013 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 12.78s -> 2738 chars
   ✅ p001/013 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 15.07s -> 3345 chars
   ✅ p003/013 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 27.03s -> 3376 chars
   ✅ p004/013 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 15.81s -> 3177 chars
   ✅ p006/013 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 13.53s -> 3204 chars
   ✅ p007/013 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 22.38s -> 2529 chars
   ✂️ [TIER3 SLICE] p005 (truncated) -> Top/Bottom on hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ✅ p009/013 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 12.37s -> 3614 chars
   ✂️ [TIER3 SLICE] p008 (truncated) -> Top/Bottom on hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ✅ p005/013 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 65.15s -> 2794 chars
   ✂️ [TIER3 SLICE] p010 (truncated) -> Top/Bottom on hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ✅ p011/013 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 18.14s -> 2648 chars
   ✅ p012/013 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 12.47s -> 2947 chars
   ⚠️ [TIER4 ESCALATE] p008 (truncated) -> qwen2.5vl:3b (sliced)
   ✅ p013/013 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 15.72s -> 3307 chars
   ⚠️ [TIER4 ESCALATE] p010 (truncated) -> qwen2.5vl:3b (sliced)
   ✅ p008/013 [qwen2.5vl:3b] 85.92s -> 3995 chars
   ✅ p010/013 [qwen2.5vl:3b] 57.57s -> 3301 chars
🎉 [DONE] KUET 2015-16.pdf | 13p in 185.38s (0.07 p/s) | zstd=20KB | sheet=SYNCED -> D:\Prep404\Prep404_Datasets\Books\aapathshala_parsed\admission_question_bank\CKRUET__KUET__KUET_2015-16_1bsy1bgI\book.json

📥 [DOWNLOAD] B-03+B-05.pdf (7.2 MB)
📖 [B-03+B-05.pdf] 18p | CPU solved 0/18 (unicode=0, bijoy=0, blank=0) in 0.55s | GPU needed: 18p
   ✂️ [TIER3 SLICE] p002 (truncated) -> Top/Bottom on hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ✂️ [TIER3 SLICE] p001 (truncated) -> Top/Bottom on hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ✅ p003/018 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 41.88s -> 5620 chars
   ⚠️ [TIER4 ESCALATE] p002 (truncated) -> qwen2.5vl:3b (sliced)
   ⚠️ [TIER4 ESCALATE] p001 (truncated) -> qwen2.5vl:3b (sliced)
   ✂️ [TIER3 SLICE] p004 (truncated) -> Top/Bottom on hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ⚠️ [TIER4 ESCALATE] p004 (truncated) -> qwen2.5vl:3b (sliced)
   ✅ p002/018 [qwen2.5vl:3b] 132.25s -> 13151 chars
   ✅ p001/018 [qwen2.5vl:3b] 154.64s -> 6321 chars
   ✂️ [TIER3 SLICE] p005 (truncated) -> Top/Bottom on hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ✅ p004/018 [qwen2.5vl:3b] 139.52s -> 5563 chars
   ✂️ [TIER3 SLICE] p006 (truncated) -> Top/Bottom on hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ✂️ [TIER3 SLICE] p007 (truncated) -> Top/Bottom on hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ⚠️ [TIER4 ESCALATE] p005 (truncated) -> qwen2.5vl:3b (sliced)
   ✅ p007/018 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 56.92s -> 4239 chars
   ✅ p008/018 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 26.94s -> 3751 chars
   ⚠️ [TIER4 ESCALATE] p006 (truncated) -> qwen2.5vl:3b (sliced)
   ✂️ [TIER3 SLICE] p009 (truncated) -> Top/Bottom on hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ✅ p006/018 [qwen2.5vl:3b] 85.59s -> 2201 chars
   ✅ p005/018 [qwen2.5vl:3b] 144.49s -> 6133 chars
   ✅ p010/018 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 23.33s -> 4855 chars
   ⚠️ [TIER4 ESCALATE] p009 (truncated) -> qwen2.5vl:3b (sliced)
   ✂️ [TIER3 SLICE] p011 (truncated) -> Top/Bottom on hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ✂️ [TIER3 SLICE] p012 (truncated) -> Top/Bottom on hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ✅ p009/018 [qwen2.5vl:3b] 128.28s -> 4114 chars
   ⚠️ [TIER4 ESCALATE] p011 (truncated) -> qwen2.5vl:3b (sliced)
   🔧 [SCRIPT GUARD] p013 (non_bengali_indic_drift) -> cropping dark top banner & retrying hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ⚠️ [TIER4 ESCALATE] p012 (truncated) -> qwen2.5vl:3b (sliced)
   ⚠️ [TIER4 ESCALATE] p013 (non_bengali_indic_drift) -> qwen2.5vl:3b (sliced)
   ✅ p012/018 [qwen2.5vl:3b] 106.36s -> 2150 chars
   ✅ p011/018 [qwen2.5vl:3b] 164.03s -> 6030 chars
   ✂️ [TIER3 SLICE] p014 (truncated) -> Top/Bottom on hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ✅ p013/018 [qwen2.5vl:3b] 107.66s -> 3584 chars
   ✂️ [TIER3 SLICE] p016 (truncated) -> Top/Bottom on hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ✂️ [TIER3 SLICE] p017 (repetition_loop) -> Top/Bottom on hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ⚠️ [TIER4 ESCALATE] p016 (truncated) -> qwen2.5vl:3b (sliced)
   ⚠️ [TIER4 ESCALATE] p014 (truncated) -> qwen2.5vl:3b (sliced)
   ⚠️ [TIER4 ESCALATE] p017 (repetition_loop) -> qwen2.5vl:3b (sliced)
   ✅ p014/018 [qwen2.5vl:3b] 102.07s -> 4274 chars
   ✅ p016/018 [qwen2.5vl:3b] 132.06s -> 5817 chars
   ✅ p017/018 [qwen2.5vl:3b] 73.70s -> 2362 chars
   ✂️ [TIER3 SLICE] p018 (truncated) -> Top/Bottom on hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ⚠️ [TIER4 ESCALATE] p018 (truncated) -> qwen2.5vl:3b (sliced)
   ✅ p018/018 [qwen2.5vl:3b] 68.33s -> 2921 chars
🎉 [DONE] B-03+B-05.pdf | 18p in 828.22s (0.02 p/s) | zstd=35KB | sheet=SYNCED -> D:\Prep404\Prep404_Datasets\Books\aapathshala_parsed\admission_question_bank\GST__নেটওয়ার্ক_গুচ্ছ_ভর্তি_সহায়িকা__Biology__B-03+B-05_12nmLfJc\book.json

📥 [DOWNLOAD] CUET 2009-10.pdf (7.2 MB)
📖 [CUET 2009-10.pdf] 15p | CPU solved 0/15 (unicode=0, bijoy=0, blank=0) in 1.77s | GPU needed: 15p
   ✅ p003/015 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest]  7.82s -> 2173 chars
   ✅ p002/015 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest]  9.17s -> 2571 chars
   ✅ p004/015 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 15.89s -> 2412 chars
   ✅ p006/015 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 12.96s -> 1691 chars
   ✅ p007/015 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 11.96s -> 1598 chars
   ✂️ [TIER3 SLICE] p005 (truncated) -> Top/Bottom on hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ✅ p008/015 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 13.09s -> 1875 chars
   ✅ p009/015 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 11.07s -> 1725 chars
   ⚠️ [TIER4 ESCALATE] p005 (truncated) -> qwen2.5vl:3b (sliced)
   ✅ p010/015 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 13.45s -> 1994 chars
   ✅ p011/015 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 18.31s -> 1918 chars
   ✅ p012/015 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 18.48s -> 2632 chars
   ✅ p013/015 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 16.19s -> 2140 chars
   ✅ p005/015 [qwen2.5vl:3b] 59.90s -> 1893 chars
   ✅ p015/015 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest]  7.76s -> 2294 chars
   ✅ p014/015 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 15.40s -> 3009 chars
🎉 [DONE] CUET 2009-10.pdf | 15p in 86.84s (0.17 p/s) | zstd=17KB | sheet=SYNCED -> D:\Prep404\Prep404_Datasets\Books\aapathshala_parsed\admission_question_bank\CKRUET__CUET__CUET_2009-10_1r8OSMdr\book.json

📥 [DOWNLOAD] MBSTU.pdf (7.2 MB)
📖 [MBSTU.pdf] 14p | CPU solved 0/14 (unicode=0, bijoy=0, blank=0) in 1.87s | GPU needed: 14p
   ✅ p001/014 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest]  7.27s -> 2426 chars
   🔧 [SCRIPT GUARD] p002 (non_bengali_indic_drift) -> cropping dark top banner & retrying hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ✂️ [TIER3 SLICE] p003 (repetition_loop) -> Top/Bottom on hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ✅ p002/014 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 24.80s -> 2950 chars
   ✂️ [TIER3 SLICE] p004 (truncated) -> Top/Bottom on hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ✂️ [TIER3 SLICE] p005 (truncated) -> Top/Bottom on hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ✅ p004/014 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 59.95s -> 4794 chars
   ⚠️ [TIER4 ESCALATE] p003 (repetition_loop) -> qwen2.5vl:3b (sliced)
   ✂️ [TIER3 SLICE] p006 (truncated) -> Top/Bottom on hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ⚠️ [TIER4 ESCALATE] p005 (truncated) -> qwen2.5vl:3b (sliced)
   ⚠️ [TIER4 ESCALATE] p006 (truncated) -> qwen2.5vl:3b (sliced)
   ✅ p003/014 [qwen2.5vl:3b] 95.72s -> 3700 chars
   ✂️ [TIER3 SLICE] p007 (truncated) -> Top/Bottom on hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ✅ p007/014 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 60.67s -> 3407 chars
   ✅ p006/014 [qwen2.5vl:3b] 128.26s -> 2498 chars
   ✅ p005/014 [qwen2.5vl:3b] 131.02s -> 4393 chars
   ✂️ [TIER3 SLICE] p008 (truncated) -> Top/Bottom on hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ✂️ [TIER3 SLICE] p009 (truncated) -> Top/Bottom on hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   🔧 [SCRIPT GUARD] p010 (non_bengali_indic_drift) -> cropping dark top banner & retrying hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ⚠️ [TIER4 ESCALATE] p008 (truncated) -> qwen2.5vl:3b (sliced)
   ⚠️ [TIER4 ESCALATE] p010 (non_bengali_indic_drift) -> qwen2.5vl:3b (sliced)
   ✅ p008/014 [qwen2.5vl:3b] 70.00s -> 3177 chars
   ⚠️ [TIER4 ESCALATE] p009 (truncated) -> qwen2.5vl:3b (sliced)
   ✅ p010/014 [qwen2.5vl:3b] 63.75s -> 2021 chars
   ✅ p009/014 [qwen2.5vl:3b] 60.20s -> 2716 chars
   ✂️ [TIER3 SLICE] p012 (repetition_loop) -> Top/Bottom on hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ✂️ [TIER3 SLICE] p011 (truncated) -> Top/Bottom on hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ✂️ [TIER3 SLICE] p013 (truncated) -> Top/Bottom on hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ✅ p012/014 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 33.43s -> 3420 chars
   ✂️ [TIER3 SLICE] p014 (truncated) -> Top/Bottom on hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ⚠️ [TIER4 ESCALATE] p013 (truncated) -> qwen2.5vl:3b (sliced)
   ⚠️ [TIER4 ESCALATE] p011 (truncated) -> qwen2.5vl:3b (sliced)
   ⚠️ [TIER4 ESCALATE] p014 (truncated) -> qwen2.5vl:3b (sliced)
   ✅ p013/014 [qwen2.5vl:3b] 88.23s -> 3006 chars
```

#### Verbatim Active Mid-Run Execution Trace (Lines 20,212–20,361)

```text
📥 [DOWNLOAD] X C_Solve_Ketab Uddin.pdf (10.5 MB)
📖 [X C_Solve_Ketab Uddin.pdf] 18p | CPU solved 0/18 (unicode=0, bijoy=0, blank=0) in 5.95s | GPU needed: 18p
   ✅ p001/018 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 18.31s -> 2109 chars
   ✅ p003/018 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 24.56s -> 1880 chars
   ✅ p004/018 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 14.69s -> 2165 chars
   ✂️ [TIER3 SLICE] p002 (truncated) -> Top/Bottom on hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ✅ p006/018 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 14.15s -> 2813 chars
   ✂️ [TIER3 SLICE] p005 (truncated) -> Top/Bottom on hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ✅ p002/018 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 63.21s -> 2587 chars
   ✂️ [TIER3 SLICE] p007 (truncated) -> Top/Bottom on hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ✂️ [TIER3 SLICE] p008 (truncated) -> Top/Bottom on hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ⚠️ [TIER4 ESCALATE] p005 (truncated) -> qwen2.5vl:3b (sliced)
   ⚠️ [TIER4 ESCALATE] p007 (truncated) -> qwen2.5vl:3b (sliced)
   ✅ p005/018 [qwen2.5vl:3b] 56.83s ->  622 chars
   ✅ p009/018 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest]  9.93s -> 1296 chars
   ✅ p007/018 [qwen2.5vl:3b] 51.88s -> 1509 chars
   ✅ p010/018 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 10.16s -> 1569 chars
   ⚠️ [TIER4 ESCALATE] p008 (truncated) -> qwen2.5vl:3b (sliced)
   ✅ p008/018 [qwen2.5vl:3b] 71.77s -> 2663 chars
   ✂️ [TIER3 SLICE] p011 (truncated) -> Top/Bottom on hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ✂️ [TIER3 SLICE] p012 (truncated) -> Top/Bottom on hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ✅ p013/018 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 17.95s -> 4403 chars
   ✅ p014/018 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 13.16s -> 2093 chars
   ✅ p012/018 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 76.74s -> 2570 chars
   ⚠️ [TIER4 ESCALATE] p011 (truncated) -> qwen2.5vl:3b (sliced)
   ✅ p011/018 [qwen2.5vl:3b] 73.68s -> 2307 chars
   ✂️ [TIER3 SLICE] p015 (truncated) -> Top/Bottom on hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ✂️ [TIER3 SLICE] p016 (truncated) -> Top/Bottom on hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ✅ p017/018 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 12.43s -> 1767 chars
   ✅ p018/018 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 10.20s -> 1297 chars
   ✅ p015/018 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 64.78s -> 2954 chars
   ⚠️ [TIER4 ESCALATE] p016 (truncated) -> qwen2.5vl:3b (sliced)
   ✅ p016/018 [qwen2.5vl:3b] 60.36s -> 1826 chars
🎉 [DONE] X C_Solve_Ketab Uddin.pdf | 18p in 332.53s (0.05 p/s) | zstd=12KB | sheet=SYNCED -> D:\Prep404\Prep404_Datasets\Books\aapathshala_parsed\main_book_solution\অনুশীলনী_গাণিতিক_সমাধান__H.Math__Ketab_Sir__First_Paper__10__X_C_Solve_Ketab_Uddin_1AyNt8zb\book.json

📥 [DOWNLOAD] VI B_Solve 02_Ketab Uddin.pdf (10.5 MB)
📖 [VI B_Solve 02_Ketab Uddin.pdf] 22p | CPU solved 0/22 (unicode=0, bijoy=0, blank=0) in 0.62s | GPU needed: 22p
   ✂️ [TIER3 SLICE] p001 (truncated) -> Top/Bottom on hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ✂️ [TIER3 SLICE] p002 (truncated) -> Top/Bottom on hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ✂️ [TIER3 SLICE] p003 (truncated) -> Top/Bottom on hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ⚠️ [TIER4 ESCALATE] p002 (truncated) -> qwen2.5vl:3b (sliced)
   ⚠️ [TIER4 ESCALATE] p001 (truncated) -> qwen2.5vl:3b (sliced)
   ⚠️ [TIER4 ESCALATE] p003 (truncated) -> qwen2.5vl:3b (sliced)
   ✅ p001/022 [qwen2.5vl:3b] 67.40s -> 2239 chars
   ✅ p002/022 [qwen2.5vl:3b] 113.37s -> 4923 chars
   ✂️ [TIER3 SLICE] p004 (truncated) -> Top/Bottom on hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ✅ p005/022 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 20.45s -> 2493 chars
   ✅ p004/022 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 63.84s -> 2494 chars
   ✅ p007/022 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 15.44s -> 1942 chars
   ✅ p003/022 [qwen2.5vl:3b] 131.87s -> 5473 chars
   ✅ p008/022 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 10.06s -> 2183 chars
   ✂️ [TIER3 SLICE] p006 (truncated) -> Top/Bottom on hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ✅ p009/022 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 17.56s -> 2125 chars
   ✅ p011/022 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 12.93s -> 2137 chars
   ⚠️ [TIER4 ESCALATE] p006 (truncated) -> qwen2.5vl:3b (sliced)
   ✂️ [TIER3 SLICE] p010 (truncated) -> Top/Bottom on hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ✅ p012/022 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 20.45s -> 2127 chars
   ✅ p006/022 [qwen2.5vl:3b] 60.80s -> 1307 chars
   ✂️ [TIER3 SLICE] p014 (truncated) -> Top/Bottom on hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ⚠️ [TIER4 ESCALATE] p010 (truncated) -> qwen2.5vl:3b (sliced)
   ✅ p015/022 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 27.66s -> 1960 chars
   ✅ p016/022 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 13.93s -> 1923 chars
   ✅ p010/022 [qwen2.5vl:3b] 79.46s -> 2522 chars
   ✅ p019/022 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest]  9.85s -> 1673 chars
   ✂️ [TIER3 SLICE] p018 (truncated) -> Top/Bottom on hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ⚠️ [TIER4 ESCALATE] p014 (truncated) -> qwen2.5vl:3b (sliced)
   ✅ p020/022 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 14.60s -> 2327 chars
   ✅ p021/022 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 10.79s -> 1413 chars
   ✅ p014/022 [qwen2.5vl:3b] 70.20s -> 2367 chars
   ✂️ [TIER3 SLICE] p022 (truncated) -> Top/Bottom on hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ⚠️ [TIER4 ESCALATE] p018 (truncated) -> qwen2.5vl:3b (sliced)
   ⚠️ [TIER4 ESCALATE] p022 (truncated) -> qwen2.5vl:3b (sliced)
   ✅ p022/022 [qwen2.5vl:3b] 54.37s -> 1416 chars
   ✅ p018/022 [qwen2.5vl:3b] 81.60s -> 2760 chars
🎉 [DONE] VI B_Solve 02_Ketab Uddin.pdf | 22p in 445.37s (0.05 p/s) | zstd=21KB | sheet=SYNCED -> D:\Prep404\Prep404_Datasets\Books\aapathshala_parsed\main_book_solution\অনুশীলনী_গাণিতিক_সমাধান__H.Math__Ketab_Sir__Second_Paper__Chapter_6__VI_B_Solve_02_Ke_1qE0MgcH\book.json

📥 [DOWNLOAD] IV A_Solve_Ketab Uddin.pdf (10.7 MB)
📖 [IV A_Solve_Ketab Uddin.pdf] 16p | CPU solved 0/16 (unicode=0, bijoy=0, blank=0) in 3.64s | GPU needed: 16p
   ✅ p001/016 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 11.24s -> 2565 chars
   ✅ p003/016 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 20.00s -> 2248 chars
   ✂️ [TIER3 SLICE] p002 (truncated) -> Top/Bottom on hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   🔧 [SCRIPT GUARD] p004 (non_bengali_indic_drift) -> cropping dark top banner & retrying hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ✅ p005/016 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 14.48s -> 2085 chars
   ⚠️ [TIER4 ESCALATE] p004 (non_bengali_indic_drift) -> qwen2.5vl:3b (sliced)
   ✂️ [TIER3 SLICE] p006 (truncated) -> Top/Bottom on hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ✅ p004/016 [qwen2.5vl:3b] 55.78s -> 2519 chars
   ⚠️ [TIER4 ESCALATE] p002 (truncated) -> qwen2.5vl:3b (sliced)
   ⚠️ [TIER4 ESCALATE] p006 (truncated) -> qwen2.5vl:3b (sliced)
   ✅ p007/016 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 24.92s -> 2685 chars
   ✂️ [TIER3 SLICE] p008 (truncated) -> Top/Bottom on hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ✅ p002/016 [qwen2.5vl:3b] 96.75s -> 3413 chars
   ✅ p009/016 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 22.50s -> 3210 chars
   ✅ p006/016 [qwen2.5vl:3b] 112.97s -> 4207 chars
   🔧 [SCRIPT GUARD] p010 (non_bengali_indic_drift) -> cropping dark top banner & retrying hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ⚠️ [TIER4 ESCALATE] p008 (truncated) -> qwen2.5vl:3b (sliced)
   ✂️ [TIER3 SLICE] p011 (truncated) -> Top/Bottom on hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ⚠️ [TIER4 ESCALATE] p010 (non_bengali_indic_drift) -> qwen2.5vl:3b (sliced)
   ✅ p008/016 [qwen2.5vl:3b] 128.69s -> 5420 chars
   ⚠️ [TIER4 ESCALATE] p011 (truncated) -> qwen2.5vl:3b (sliced)
   ✅ p010/016 [qwen2.5vl:3b] 70.46s -> 2691 chars
   ✂️ [TIER3 SLICE] p012 (truncated) -> Top/Bottom on hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ✅ p011/016 [qwen2.5vl:3b] 98.03s -> 2947 chars
   ✂️ [TIER3 SLICE] p013 (truncated) -> Top/Bottom on hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ✅ p012/016 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 66.26s -> 2848 chars
   ✂️ [TIER3 SLICE] p014 (truncated) -> Top/Bottom on hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ✅ p015/016 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 24.76s -> 2386 chars
   ✂️ [TIER3 SLICE] p016 (truncated) -> Top/Bottom on hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ⚠️ [TIER4 ESCALATE] p013 (truncated) -> qwen2.5vl:3b (sliced)
   ⚠️ [TIER4 ESCALATE] p014 (truncated) -> qwen2.5vl:3b (sliced)
   ✅ p013/016 [qwen2.5vl:3b] 91.73s -> 2798 chars
   ⚠️ [TIER4 ESCALATE] p016 (truncated) -> qwen2.5vl:3b (sliced)
   ✅ p014/016 [qwen2.5vl:3b] 64.28s -> 2368 chars
   ✅ p016/016 [qwen2.5vl:3b] 59.20s -> 3133 chars
🎉 [DONE] IV A_Solve_Ketab Uddin.pdf | 16p in 514.68s (0.03 p/s) | zstd=18KB | sheet=SYNCED -> D:\Prep404\Prep404_Datasets\Books\aapathshala_parsed\main_book_solution\অনুশীলনী_গাণিতিক_সমাধান__H.Math__Ketab_Sir__First_Paper__4__IV_A_Solve_Ketab_Uddin_1D2PBuOP\book.json

📥 [DOWNLOAD] VIII A_Solve 02_Ketab Uddin.pdf (10.9 MB)
📖 [VIII A_Solve 02_Ketab Uddin.pdf] 23p | CPU solved 0/23 (unicode=0, bijoy=0, blank=0) in 0.65s | GPU needed: 23p
   ✅ p002/023 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest]  8.59s -> 2062 chars
   ✂️ [TIER3 SLICE] p001 (truncated) -> Top/Bottom on hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ✂️ [TIER3 SLICE] p003 (truncated) -> Top/Bottom on hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ✂️ [TIER3 SLICE] p004 (truncated) -> Top/Bottom on hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ✅ p001/023 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 54.83s -> 1905 chars
   ✅ p005/023 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 12.68s -> 2124 chars
   ✅ p004/023 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 59.96s -> 2311 chars
   ⚠️ [TIER4 ESCALATE] p003 (truncated) -> qwen2.5vl:3b (sliced)
   ✅ p006/023 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 10.57s -> 2188 chars
   ✅ p008/023 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 14.53s -> 2032 chars
   🔧 [SCRIPT GUARD] p007 (non_bengali_indic_drift) -> cropping dark top banner & retrying hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ✂️ [TIER3 SLICE] p009 (repetition_loop) -> Top/Bottom on hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ✅ p003/023 [qwen2.5vl:3b] 78.74s -> 2906 chars
   ⚠️ [TIER4 ESCALATE] p007 (non_bengali_indic_drift) -> qwen2.5vl:3b (sliced)
   ⚠️ [TIER4 ESCALATE] p009 (repetition_loop) -> qwen2.5vl:3b (sliced)
   ✅ p007/023 [qwen2.5vl:3b] 68.48s -> 2240 chars
   ✂️ [TIER3 SLICE] p010 (truncated) -> Top/Bottom on hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ✅ p011/023 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 16.54s -> 1877 chars
   ✅ p010/023 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 76.73s -> 2862 chars
   ✅ p009/023 [qwen2.5vl:3b] 61.41s -> 2659 chars
   ✅ p012/023 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 10.73s -> 1777 chars
   🔧 [SCRIPT GUARD] p013 (non_bengali_indic_drift) -> cropping dark top banner & retrying hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ✂️ [TIER3 SLICE] p014 (repetition_loop) -> Top/Bottom on hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ✅ p013/023 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 18.18s -> 2369 chars
   ✅ p016/023 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest]  9.86s -> 1696 chars
   ✅ p014/023 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 30.96s -> 1716 chars
   ✂️ [TIER3 SLICE] p015 (truncated) -> Top/Bottom on hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ✅ p018/023 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 10.59s -> 1634 chars
   ✅ p017/023 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 26.60s -> 3142 chars
   ✂️ [TIER3 SLICE] p019 (truncated) -> Top/Bottom on hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ✂️ [TIER3 SLICE] p020 (truncated) -> Top/Bottom on hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ✅ p019/023 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 63.27s -> 2436 chars
   ⚠️ [TIER4 ESCALATE] p015 (truncated) -> qwen2.5vl:3b (sliced)
```

#### Verbatim Latest / Tail Output (Lines 54,126–54,275)

```text
✅ p019/034 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 18.61s -> 3151 chars
   ✂️ [TIER3 SLICE] p016 (truncated) -> Top/Bottom on hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ✂️ [TIER3 SLICE] p017 (truncated) -> Top/Bottom on hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ✅ p020/034 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 18.47s -> 2420 chars
   ✅ p017/034 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 58.54s -> 1309 chars
   ✅ p016/034 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 69.25s -> 2738 chars
   ✅ p021/034 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 15.68s -> 2187 chars
   ✅ p022/034 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 18.81s -> 2808 chars
   ✅ p023/034 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 16.11s -> 2110 chars
   ✅ p024/034 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 17.07s -> 2532 chars
   ✅ p025/034 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 17.91s -> 2645 chars
   ✅ p026/034 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 15.89s -> 2166 chars
   ✅ p027/034 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 20.62s -> 2987 chars
   ✅ p028/034 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 17.47s -> 2527 chars
   ✅ p029/034 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 17.81s -> 2588 chars
   ✅ p030/034 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 20.58s -> 2945 chars
   ✅ p031/034 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 18.74s -> 2698 chars
   ✅ p032/034 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 20.10s -> 2728 chars
   ✅ p033/034 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 12.94s -> 1974 chars
   ✅ p034/034 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 12.13s -> 2064 chars
🎉 [DONE] B-1.5 শৈবাল ও ছত্রাক.pdf | 34p in 4419.49s (0.01 p/s) | zstd=51KB | sheet=SYNCED -> D:\Prep404\Prep404_Datasets\Books\aapathshala_parsed\দাগানো_মূল_বই_-_Dagano_Boi\দাগানো_মূল_বই_-_Dagano_Boi__সেপ্টেম্বর-২৩_সংস্করণ_দাগানো_বই__Biology__Version-04__Azm_186Mq2L-\book.json

📥 [DOWNLOAD] Chapter-03.pdf (10.7 MB)
📖 [Chapter-03.pdf] 122p | CPU solved 0/122 (unicode=0, bijoy=0, blank=0) in 0.71s | GPU needed: 122p
   🔋 [HARDWARE GUARD WAIT] gpu_hot_86C — sleeping 30s until AC power / GPU cools...
   🔋 [HARDWARE GUARD WAIT] gpu_hot_87C — sleeping 30s until AC power / GPU cools...
   🔋 [HARDWARE GUARD WAIT] gpu_hot_87C — sleeping 30s until AC power / GPU cools...
   🔋 [HARDWARE GUARD WAIT] gpu_hot_87C — sleeping 30s until AC power / GPU cools...
   ✅ p002/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 15.94s -> 2538 chars
   ✅ p004/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 18.78s -> 2767 chars
   ✅ p003/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 22.88s -> 3101 chars
   ✅ p005/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 17.95s -> 2315 chars
   ✅ p006/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 16.73s -> 1998 chars
   ✅ p007/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 18.17s -> 2244 chars
   ✅ p009/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 20.29s -> 2899 chars
   ✅ p008/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 25.16s -> 2976 chars
   ✅ p010/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 20.63s -> 2681 chars
   ✅ p011/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 18.51s -> 2428 chars
   ✅ p013/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 17.63s -> 2635 chars
   ✅ p012/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 21.92s -> 2766 chars
   ✅ p015/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 13.78s -> 1734 chars
   ✅ p014/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 20.46s -> 2812 chars
   🔧 [SCRIPT GUARD] p016 (non_bengali_indic_drift) -> cropping dark top banner & retrying hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ✅ p017/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest]  3.76s ->  170 chars
   ⚠️ [TIER4 ESCALATE] p016 (non_bengali_indic_drift) -> qwen2.5vl:3b (sliced)
   ✅ p018/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 20.41s -> 2735 chars
   ✅ p020/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 62.57s -> 2060 chars
   ✂️ [TIER3 SLICE] p019 (truncated) -> Top/Bottom on hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ✅ p021/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 46.79s -> 2420 chars
   ✅ p022/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 70.41s -> 2610 chars
   ✅ p023/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 35.18s -> 2406 chars
   ⚠️ [TIER4 ESCALATE] p019 (truncated) -> qwen2.5vl:3b (sliced)
   ✅ p024/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 57.68s -> 2029 chars
   ✅ p025/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 37.10s -> 2601 chars
   ✅ p026/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 28.72s -> 2562 chars
   ✅ p027/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 33.14s -> 1693 chars
   ✅ p028/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 30.46s -> 2835 chars
   ✅ p016/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 15.92s -> 1843 chars
   ✅ p029/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 30.33s -> 2255 chars
   ✅ p030/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 68.80s -> 2421 chars
   ✅ p031/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 64.49s -> 2528 chars
   ✅ p032/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 42.03s -> 2321 chars
   ✅ p033/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 51.98s -> 2487 chars
   ✅ p019/122 [qwen2.5vl:3b] 404.62s -> 2232 chars
   ✅ p035/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 28.85s -> 2302 chars
   ✅ p034/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 42.33s -> 2507 chars
   ✅ p038/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 18.38s -> 1893 chars
   ✅ p037/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 26.76s -> 2270 chars
   ✅ p040/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 21.88s -> 2177 chars
   ✂️ [TIER3 SLICE] p036 (truncated) -> Top/Bottom on hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ✅ p041/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 27.57s -> 2740 chars
   ✂️ [TIER3 SLICE] p039 (truncated) -> Top/Bottom on hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ✅ p036/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 106.76s -> 2766 chars
   ✅ p042/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 34.50s -> 2858 chars
   ✅ p039/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 98.10s -> 2498 chars
   ✅ p044/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 24.44s -> 2262 chars
   ✅ p045/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 29.57s -> 2987 chars
   ✂️ [TIER3 SLICE] p043 (truncated) -> Top/Bottom on hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ✅ p046/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 32.44s -> 3095 chars
   ✅ p047/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 23.15s -> 2036 chars
   ✅ p048/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 21.63s -> 1819 chars
   ✅ p043/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 99.49s -> 2417 chars
   ✅ p049/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 25.60s -> 2140 chars
   ✅ p050/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 28.63s -> 2534 chars
   ✅ p051/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 25.61s -> 2112 chars
   🔧 [SCRIPT GUARD] p052 (non_bengali_indic_drift) -> cropping dark top banner & retrying hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ✅ p053/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 25.46s -> 2202 chars
   🔧 [SCRIPT GUARD] p054 (non_bengali_indic_drift) -> cropping dark top banner & retrying hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ✅ p052/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 63.57s -> 3077 chars
   ⚠️ [TIER4 ESCALATE] p054 (non_bengali_indic_drift) -> qwen2.5vl:3b (sliced)
   ✅ p055/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 29.50s -> 2947 chars
   ✅ p056/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 57.01s -> 2241 chars
   ✅ p057/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 72.85s -> 2482 chars
   ✅ p058/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 43.38s -> 2614 chars
   ✂️ [TIER3 SLICE] p059 (truncated) -> Top/Bottom on hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ✂️ [TIER3 SLICE] p060 (truncated) -> Top/Bottom on hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ✅ p054/122 [qwen2.5vl:3b] 292.20s -> 2477 chars
   ✅ p060/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 190.62s -> 2591 chars
   ✅ p059/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 211.27s -> 3778 chars
   ✅ p062/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 24.83s -> 2432 chars
   ✅ p063/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 24.67s -> 2529 chars
   ✅ p064/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 29.73s -> 2944 chars
   ✂️ [TIER3 SLICE] p061 (truncated) -> Top/Bottom on hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ✅ p065/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 32.32s -> 3132 chars
   ✅ p061/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 98.39s -> 2465 chars
   🔧 [SCRIPT GUARD] p066 (non_bengali_indic_drift) -> cropping dark top banner & retrying hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ✅ p067/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 28.57s -> 2435 chars
   ✅ p069/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 19.45s -> 2106 chars
   ✅ p068/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 30.13s -> 2548 chars
   ✅ p066/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 62.06s -> 2449 chars
   ✅ p070/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 28.33s -> 2498 chars
   ✅ p071/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 27.75s -> 2518 chars
   ✅ p072/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 26.54s -> 2254 chars
   ✅ p073/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 22.12s -> 1829 chars
   ✅ p074/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 29.84s -> 2811 chars
   ✅ p076/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 25.94s -> 2312 chars
   ✅ p077/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 31.83s -> 3264 chars
   ✂️ [TIER3 SLICE] p075 (truncated) -> Top/Bottom on hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ✅ p078/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 32.32s -> 2327 chars
   ✅ p079/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 34.98s -> 3587 chars
   ✅ p080/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 27.25s -> 2462 chars
   ✅ p081/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 29.12s -> 2931 chars
   ✅ p082/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 24.17s -> 2000 chars
   ✅ p084/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 28.95s -> 2392 chars
   ⚠️ [TIER4 ESCALATE] p075 (truncated) -> qwen2.5vl:3b (sliced)
   ✅ p085/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 44.05s -> 3708 chars
   ✅ p087/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 31.73s -> 2525 chars
   ✅ p088/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 58.81s -> 1975 chars
   ✂️ [TIER3 SLICE] p086 (truncated) -> Top/Bottom on hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ✅ p086/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 173.53s -> 2940 chars
   ✂️ [TIER3 SLICE] p089 (truncated) -> Top/Bottom on hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
📊 Synced manifest: {'imported': 26653, 'duplicates_skipped': 26043} | Google Sheet: {'sheet_rows': 2953, 'marked_completed': 2879}

=== ULTRA LOCAL PARSER SQLITE STATS ===
DB: D:\Prep404\Prep404_Datasets\Books\aapathshala_parsed\ultra_local_state.db | Cached unique pages: 90,660
  completed     :  2,894 books | pages= 171,320 (unicode=5,946, bijoy=5,210, vision=85,612)
  deferred      :    981 books | pages=       0 (unicode=0, bijoy=0, vision=0)
  duplicate     :  6,077 books | pages=       0 (unicode=0, bijoy=0, vision=0)
  pending       : 16,703 books | pages=   1,678 (unicode=0, bijoy=0, vision=0)

📥 [DOWNLOAD] Chapter-03.pdf (10.7 MB)
📖 [Chapter-03.pdf] 122p | CPU solved 0/122 (unicode=0, bijoy=0, blank=0) in 1.41s | GPU needed: 122p
   ✂️ [TIER3 SLICE] p075 (repetition_loop) -> Top/Bottom on hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ✅ p090/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 22.39s -> 2688 chars
   ✅ p091/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 13.94s -> 1933 chars
   ✂️ [TIER3 SLICE] p089 (truncated) -> Top/Bottom on hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest
   ✅ p092/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 15.43s -> 2481 chars
   ✅ p094/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest]  9.82s -> 2142 chars
   ✅ p095/122 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 11.25s -> 2487 chars
   ⚠️ [TIER4 ESCALATE] p075 (repetition_loop) -> qwen2.5vl:3b (sliced)
```

### 4.9 Remote 18-Node RTX A4000 Cluster Parser Log (`cluster_ultra_run.log` — 11.78 MB / 104,330 Lines)

- **Source File:** `D:\Prep404\Prep404_Datasets\Books\aapathshala_parser\cluster_ultra_run.log`
- **File Size:** `11,787,509` bytes (11.24 MB)
- **Total Terminal Lines:** `104,330`
- **Time Span:** `N/A` -> `N/A`
- **Exact Event Telemetry Extracted Across All 104,330 Lines:**
  - `book_completions`: **445**
  - `cluster_failovers_or_offline_events`: **117**
  - `downloads`: **561**
  - `errors_or_warnings`: **39**
  - `pages_ok`: **58,310**
  - `rate_limit_429_events`: **88**
  - `tier3_slices`: **10,572**
  - `tier4_escalations`: **7,499**

#### Verbatim Startup & Initialization Block (Lines 1–150)

```text
🛰️ [CLUSTER START] Released 0 stale locks | Google Sheet sync: {'sheet_rows': 28558, 'marked_completed': 1207}
📡 [INITIAL FLEET PING] ONLINE (3): ['labpc24', 'labpc28', 'labpc5'] [9 slots] | SETTING_UP: [] | OFFLINE (15): ['lab22', 'labpc', 'labpc10', 'labpc11', 'labpc2', 'labpc21', 'labpc22', 'labpc23', 'labpc26', 'labpc27', 'labpc30', 'labpc4', 'labpc6', 'labpc7', 'labpc8']

📥🛰️ [CLUSTER W1 DOWNLOAD] 0. Vitamin  - Agri QB(Full).pdf (180.1 MB)

📥🛰️ [CLUSTER W2 DOWNLOAD] কৃষি প্রশ্নব্যাংক(সংস্করন-১৯).pdf (136.9 MB)

🔴 [CLUSTER FAILOVER] Nodes OFFLINE: ['labpc5'] (Remaining Pool: 6 remote GPU slots across 2 LabPCs)

🛰️📖 [CLUSTER:0. Vitamin  - Agri QB(Full).pdf] 189p | CPU solved 0/189 (unicode=0, bijoy=0, blank=0) in 63.11s | Remote GPU needed: 189p
   ✅ [labpc24] p001/189 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 19.27s ->  389 chars (0. Vitamin  - Agri QB(Fu)
   ✅ [labpc24] p005/189 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 29.28s ->  527 chars (0. Vitamin  - Agri QB(Fu)
   ✅ [labpc24] p003/189 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 32.41s ->  909 chars (0. Vitamin  - Agri QB(Fu)
   ✅ [labpc28] p004/189 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 52.52s -> 1227 chars (0. Vitamin  - Agri QB(Fu)
   ✅ [labpc28] p002/189 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 53.63s -> 1378 chars (0. Vitamin  - Agri QB(Fu)
🛰️📖 [CLUSTER:কৃষি প্রশ্নব্যাংক(সংস্করন-১৯).pdf] 232p | CPU solved 0/232 (unicode=0, bijoy=0, blank=0) in 27.74s | Remote GPU needed: 232p
   🔧 [CLUSTER SCRIPT GUARD 0. Vitamin  - Agri QB(Full).pdf] p006 (non_bengali_indic_drift) -> banner crop retry
   ✂️ [CLUSTER TIER3 SLICE 0. Vitamin  - Agri QB(Full).pdf] p008 (truncated) -> Top/Bottom PaddleOCR-VL
   ✂️ [CLUSTER TIER3 SLICE 0. Vitamin  - Agri QB(Full).pdf] p010 (truncated) -> Top/Bottom PaddleOCR-VL
   ✂️ [CLUSTER TIER3 SLICE 0. Vitamin  - Agri QB(Full).pdf] p007 (truncated) -> Top/Bottom PaddleOCR-VL
   ✂️ [CLUSTER TIER3 SLICE 0. Vitamin  - Agri QB(Full).pdf] p012 (truncated) -> Top/Bottom PaddleOCR-VL
   ✂️ [CLUSTER TIER3 SLICE 0. Vitamin  - Agri QB(Full).pdf] p009 (truncated) -> Top/Bottom PaddleOCR-VL
   ✅ [labpc24] p001/232 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest]  8.82s -> 2559 chars (কৃষি প্রশ্নব্যাংক(সংস্কর)
   ✅ [labpc24] p003/232 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 14.86s -> 2425 chars (কৃষি প্রশ্নব্যাংক(সংস্কর)
   ✅ [labpc28] p006/189 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 92.57s -> 2337 chars (0. Vitamin  - Agri QB(Fu)
   ✂️ [CLUSTER TIER3 SLICE 0. Vitamin  - Agri QB(Full).pdf] p013 (truncated) -> Top/Bottom PaddleOCR-VL
   ✂️ [CLUSTER TIER3 SLICE 0. Vitamin  - Agri QB(Full).pdf] p014 (truncated) -> Top/Bottom PaddleOCR-VL
   ✂️ [CLUSTER TIER3 SLICE 0. Vitamin  - Agri QB(Full).pdf] p011 (truncated) -> Top/Bottom PaddleOCR-VL
   🔧 [CLUSTER SCRIPT GUARD কৃষি প্রশ্নব্যাংক(সংস্করন-১৯).pdf] p004 (non_bengali_indic_drift) -> banner crop retry
   🔧 [CLUSTER SCRIPT GUARD কৃষি প্রশ্নব্যাংক(সংস্করন-১৯).pdf] p005 (non_bengali_indic_drift) -> banner crop retry
   ✅ [labpc24] p009/189 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 48.24s -> 3807 chars (0. Vitamin  - Agri QB(Fu)
   ✂️ [CLUSTER TIER3 SLICE কৃষি প্রশ্নব্যাংক(সংস্করন-১৯).pdf] p002 (truncated) -> Top/Bottom PaddleOCR-VL
   ✂️ [CLUSTER TIER3 SLICE কৃষি প্রশ্নব্যাংক(সংস্করন-১৯).pdf] p010 (truncated) -> Top/Bottom PaddleOCR-VL
   ✅ [labpc28] p005/232 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 31.72s -> 3061 chars (কৃষি প্রশ্নব্যাংক(সংস্কর)
   ✅ [labpc28] p002/232 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 50.66s -> 2779 chars (কৃষি প্রশ্নব্যাংক(সংস্কর)
   ⚠️ [CLUSTER TIER4 ESCALATE 0. Vitamin  - Agri QB(Full).pdf] p007 (truncated) -> fallback (sliced)
   ✂️ [CLUSTER TIER3 SLICE 0. Vitamin  - Agri QB(Full).pdf] p016 (truncated) -> Top/Bottom PaddleOCR-VL
   ⚠️ [CLUSTER TIER4 ESCALATE 0. Vitamin  - Agri QB(Full).pdf] p013 (truncated) -> fallback (sliced)
   ⚠️ [CLUSTER TIER4 ESCALATE 0. Vitamin  - Agri QB(Full).pdf] p012 (truncated) -> fallback (sliced)
   ✅ [labpc24] p011/232 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 10.95s -> 2767 chars (কৃষি প্রশ্নব্যাংক(সংস্কর)
   ⚠️ [CLUSTER TIER4 ESCALATE 0. Vitamin  - Agri QB(Full).pdf] p011 (truncated) -> fallback (sliced)
   ✂️ [CLUSTER TIER3 SLICE 0. Vitamin  - Agri QB(Full).pdf] p015 (truncated) -> Top/Bottom PaddleOCR-VL
   ⚠️ [CLUSTER TIER4 ESCALATE কৃষি প্রশ্নব্যাংক(সংস্করন-১৯).pdf] p004 (non_bengali_indic_drift) -> fallback (sliced)
   ✅ [labpc28] p012/232 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 15.60s -> 2630 chars (কৃষি প্রশ্নব্যাংক(সংস্কর)
   ✅ [labpc28] p014/232 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest]  8.38s -> 1757 chars (কৃষি প্রশ্নব্যাংক(সংস্কর)
   ✅ [labpc24] p010/232 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 42.35s -> 3706 chars (কৃষি প্রশ্নব্যাংক(সংস্কর)
   ✅ [labpc28] p006/232 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 16.50s -> 3132 chars (কৃষি প্রশ্নব্যাংক(সংস্কর)
   ✅ [labpc24] p013/232 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 17.79s -> 3022 chars (কৃষি প্রশ্নব্যাংক(সংস্কর)
   ⚠️ [CLUSTER TIER4 ESCALATE 0. Vitamin  - Agri QB(Full).pdf] p008 (truncated) -> fallback (sliced)
   ✅ [labpc28] p007/232 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 37.01s -> 4933 chars (কৃষি প্রশ্নব্যাংক(সংস্কর)
   ✅ [labpc24] p015/232 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 13.51s -> 3449 chars (কৃষি প্রশ্নব্যাংক(সংস্কর)
   ✂️ [CLUSTER TIER3 SLICE কৃষি প্রশ্নব্যাংক(সংস্করন-১৯).pdf] p016 (truncated) -> Top/Bottom PaddleOCR-VL
   ⚠️ [CLUSTER TIER4 ESCALATE 0. Vitamin  - Agri QB(Full).pdf] p015 (truncated) -> fallback (sliced)
   ✅ [labpc24] p017/232 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 27.87s -> 3175 chars (কৃষি প্রশ্নব্যাংক(সংস্কর)
   ⚠️ [CLUSTER TIER4 ESCALATE 0. Vitamin  - Agri QB(Full).pdf] p014 (truncated) -> fallback (sliced)
   ✂️ [CLUSTER TIER3 SLICE কৃষি প্রশ্নব্যাংক(সংস্করন-১৯).pdf] p020 (truncated) -> Top/Bottom PaddleOCR-VL
   ✅ [labpc24] p008/232 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 11.00s -> 2169 chars (কৃষি প্রশ্নব্যাংক(সংস্কর)
   ⚠️ [CLUSTER TIER4 ESCALATE 0. Vitamin  - Agri QB(Full).pdf] p016 (truncated) -> fallback (sliced)
   ✅ [labpc28] p012/189 [qwen2.5vl:7b] 159.91s -> 3411 chars (0. Vitamin  - Agri QB(Fu)
   ✅ [labpc28] p023/232 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 23.51s -> 3063 chars (কৃষি প্রশ্নব্যাংক(সংস্কর)
   ✅ [labpc28] p019/232 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 29.65s -> 3263 chars (কৃষি প্রশ্নব্যাংক(সংস্কর)
   ✅ [labpc24] p011/189 [qwen2.5vl:7b] 163.06s -> 4493 chars (0. Vitamin  - Agri QB(Fu)
   ✅ [labpc28] p020/232 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 53.17s -> 2423 chars (কৃষি প্রশ্নব্যাংক(সংস্কর)
⬇️ [AUTO-SETUP labpc23] Pulling hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest...
   [labpc23] hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest: 0% (0/892 MB)
   [labpc23] hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest: 25% (225/892 MB)
   [labpc23] hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest: 50% (449/892 MB)
   ✂️ [CLUSTER TIER3 SLICE 0. Vitamin  - Agri QB(Full).pdf] p017 (truncated) -> Top/Bottom PaddleOCR-VL
   [labpc23] hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest: 75% (671/892 MB)
   ⚠️ [CLUSTER TIER4 ESCALATE 0. Vitamin  - Agri QB(Full).pdf] p010 (truncated) -> fallback (sliced)
   [labpc23] hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest: 100% (0/0 MB)
   [labpc23] hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest: 100% (0/0 MB)
✅ [AUTO-SETUP labpc23] Installed hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest in 35.2s!
   ✅ [labpc24] p008/189 [qwen2.5vl:7b] 202.44s -> 6127 chars (0. Vitamin  - Agri QB(Fu)
   ✂️ [CLUSTER TIER3 SLICE কৃষি প্রশ্নব্যাংক(সংস্করন-১৯).pdf] p018 (truncated) -> Top/Bottom PaddleOCR-VL

🟢 [CLUSTER SCALE-UP] Nodes ONLINE: ['labpc23'] (Active Pool: 9 remote GPU slots across 3 LabPCs)

   ✅ [labpc24] p025/232 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 14.63s -> 2046 chars (কৃষি প্রশ্নব্যাংক(সংস্কর)
   ✅ [labpc24] p009/232 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 22.35s -> 3059 chars (কৃষি প্রশ্নব্যাংক(সংস্কর)
   ✅ [labpc28] p024/232 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 22.80s -> 1771 chars (কৃষি প্রশ্নব্যাংক(সংস্কর)
   ✅ [labpc24] p007/189 [qwen2.5vl:7b] 221.56s -> 6105 chars (0. Vitamin  - Agri QB(Fu)
   ✂️ [CLUSTER TIER3 SLICE 0. Vitamin  - Agri QB(Full).pdf] p018 (truncated) -> Top/Bottom PaddleOCR-VL
   ✅ [labpc28] p021/232 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 35.08s -> 3064 chars (কৃষি প্রশ্নব্যাংক(সংস্কর)
   ✅ [labpc24] p027/232 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 19.65s -> 2534 chars (কৃষি প্রশ্নব্যাংক(সংস্কর)
   ✂️ [CLUSTER TIER3 SLICE 0. Vitamin  - Agri QB(Full).pdf] p019 (truncated) -> Top/Bottom PaddleOCR-VL
   ✂️ [CLUSTER TIER3 SLICE কৃষি প্রশ্নব্যাংক(সংস্করন-১৯).pdf] p026 (truncated) -> Top/Bottom PaddleOCR-VL
   ✅ [labpc28] p022/232 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 23.51s -> 2454 chars (কৃষি প্রশ্নব্যাংক(সংস্কর)
   ✅ [labpc24] p016/232 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 46.20s -> 2707 chars (কৃষি প্রশ্নব্যাংক(সংস্কর)
   ✅ [labpc28] p029/232 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 27.17s -> 2698 chars (কৃষি প্রশ্নব্যাংক(সংস্কর)
   ✅ [labpc28] p015/189 [qwen2.5vl:7b] 236.80s -> 5451 chars (0. Vitamin  - Agri QB(Fu)
   ✂️ [CLUSTER TIER3 SLICE কৃষি প্রশ্নব্যাংক(সংস্করন-১৯).pdf] p030 (truncated) -> Top/Bottom PaddleOCR-VL
   ✂️ [CLUSTER TIER3 SLICE কৃষি প্রশ্নব্যাংক(সংস্করন-১৯).pdf] p028 (truncated) -> Top/Bottom PaddleOCR-VL
   ⚠️ [CLUSTER TIER4 ESCALATE কৃষি প্রশ্নব্যাংক(সংস্করন-১৯).pdf] p018 (truncated) -> fallback (sliced)
   ✅ [labpc24] p032/232 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 22.50s -> 3506 chars (কৃষি প্রশ্নব্যাংক(সংস্কর)
   ✅ [labpc23] p014/189 [qwen2.5vl:7b] 107.95s -> 2939 chars (0. Vitamin  - Agri QB(Fu)
   ✅ [labpc23] p031/232 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 14.70s -> 3145 chars (কৃষি প্রশ্নব্যাংক(সংস্কর)
   ✅ [labpc28] p016/189 [qwen2.5vl:7b] 190.57s -> 4692 chars (0. Vitamin  - Agri QB(Fu)
   ⚠️ [CLUSTER TIER4 ESCALATE 0. Vitamin  - Agri QB(Full).pdf] p017 (truncated) -> fallback (sliced)
   ✅ [labpc28] p033/232 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 23.72s -> 2625 chars (কৃষি প্রশ্নব্যাংক(সংস্কর)
   ✅ [labpc23] p035/232 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 14.05s -> 3040 chars (কৃষি প্রশ্নব্যাংক(সংস্কর)
   ✅ [labpc24] p034/232 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 23.72s -> 3261 chars (কৃষি প্রশ্নব্যাংক(সংস্কর)
   ✂️ [CLUSTER TIER3 SLICE 0. Vitamin  - Agri QB(Full).pdf] p020 (truncated) -> Top/Bottom PaddleOCR-VL
   🔧 [CLUSTER SCRIPT GUARD কৃষি প্রশ্নব্যাংক(সংস্করন-১৯).pdf] p036 (non_bengali_indic_drift) -> banner crop retry
   ✅ [labpc23] p037/232 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 13.65s -> 3192 chars (কৃষি প্রশ্নব্যাংক(সংস্কর)
   ✂️ [CLUSTER TIER3 SLICE 0. Vitamin  - Agri QB(Full).pdf] p022 (truncated) -> Top/Bottom PaddleOCR-VL
   ✅ [labpc23] p010/189 [qwen2.5vl:7b] 158.68s -> 2761 chars (0. Vitamin  - Agri QB(Fu)
   ✂️ [CLUSTER TIER3 SLICE 0. Vitamin  - Agri QB(Full).pdf] p021 (truncated) -> Top/Bottom PaddleOCR-VL
   ⚠️ [CLUSTER TIER4 ESCALATE কৃষি প্রশ্নব্যাংক(সংস্করন-১৯).pdf] p026 (truncated) -> fallback (sliced)
   ⚠️ [CLUSTER TIER4 ESCALATE কৃষি প্রশ্নব্যাংক(সংস্করন-১৯).pdf] p030 (truncated) -> fallback (sliced)
   ✅ [labpc28] p039/232 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 16.48s -> 2326 chars (কৃষি প্রশ্নব্যাংক(সংস্কর)
   ✅ [labpc23] p040/232 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 15.47s -> 3104 chars (কৃষি প্রশ্নব্যাংক(সংস্কর)
   ✅ [labpc28] p036/232 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 41.28s -> 2530 chars (কৃষি প্রশ্নব্যাংক(সংস্কর)
   ✅ [labpc28] p028/232 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 90.90s -> 4009 chars (কৃষি প্রশ্নব্যাংক(সংস্কর)
   ⚠️ [CLUSTER TIER4 ESCALATE 0. Vitamin  - Agri QB(Full).pdf] p018 (truncated) -> fallback (sliced)
   ✅ [labpc24] p004/232 [qwen2.5vl:7b] 118.92s -> 3226 chars (কৃষি প্রশ্নব্যাংক(সংস্কর)
   ⚠️ [CLUSTER TIER4 ESCALATE 0. Vitamin  - Agri QB(Full).pdf] p019 (truncated) -> fallback (sliced)
   ✂️ [CLUSTER TIER3 SLICE 0. Vitamin  - Agri QB(Full).pdf] p023 (truncated) -> Top/Bottom PaddleOCR-VL
   ✂️ [CLUSTER TIER3 SLICE কৃষি প্রশ্নব্যাংক(সংস্করন-১৯).pdf] p038 (truncated) -> Top/Bottom PaddleOCR-VL
   ✅ [labpc23] p041/232 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 37.00s -> 3049 chars (কৃষি প্রশ্নব্যাংক(সংস্কর)
   🔧 [CLUSTER SCRIPT GUARD কৃষি প্রশ্নব্যাংক(সংস্করন-১৯).pdf] p042 (non_bengali_indic_drift) -> banner crop retry
   ✅ [labpc23] p018/232 [qwen2.5vl:7b] 130.73s -> 2985 chars (কৃষি প্রশ্নব্যাংক(সংস্কর)
   ✅ [labpc24] p044/232 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 24.17s -> 2165 chars (কৃষি প্রশ্নব্যাংক(সংস্কর)
   ✂️ [CLUSTER TIER3 SLICE কৃষি প্রশ্নব্যাংক(সংস্করন-১৯).pdf] p043 (truncated) -> Top/Bottom PaddleOCR-VL
   ✅ [labpc23] p038/232 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 69.88s -> 3342 chars (কৃষি প্রশ্নব্যাংক(সংস্কর)
   ✂️ [CLUSTER TIER3 SLICE 0. Vitamin  - Agri QB(Full).pdf] p024 (truncated) -> Top/Bottom PaddleOCR-VL
   ⚠️ [CLUSTER TIER4 ESCALATE 0. Vitamin  - Agri QB(Full).pdf] p020 (truncated) -> fallback (sliced)
   ✅ [labpc23] p043/232 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 62.61s -> 2922 chars (কৃষি প্রশ্নব্যাংক(সংস্কর)
   ⚠️ [CLUSTER TIER4 ESCALATE 0. Vitamin  - Agri QB(Full).pdf] p021 (truncated) -> fallback (sliced)
   ✅ [labpc28] p046/232 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 26.78s -> 2948 chars (কৃষি প্রশ্নব্যাংক(সংস্কর)
   ✅ [labpc23] p047/232 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 15.29s -> 2995 chars (কৃষি প্রশ্নব্যাংক(সংস্কর)
   ✅ [labpc24] p048/232 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 33.42s -> 2960 chars (কৃষি প্রশ্নব্যাংক(সংস্কর)
   ⚠️ [CLUSTER TIER4 ESCALATE কৃষি প্রশ্নব্যাংক(সংস্করন-১৯).pdf] p042 (non_bengali_indic_drift) -> fallback (sliced)
   ✅ [labpc24] p017/189 [qwen2.5vl:7b] 138.12s -> 2812 chars (0. Vitamin  - Agri QB(Fu)
   ✂️ [CLUSTER TIER3 SLICE কৃষি প্রশ্নব্যাংক(সংস্করন-১৯).pdf] p045 (truncated) -> Top/Bottom PaddleOCR-VL
   ⚠️ [CLUSTER TIER4 ESCALATE 0. Vitamin  - Agri QB(Full).pdf] p023 (truncated) -> fallback (sliced)
   ✂️ [CLUSTER TIER3 SLICE কৃষি প্রশ্নব্যাংক(সংস্করন-১৯).pdf] p049 (truncated) -> Top/Bottom PaddleOCR-VL
   ⚠️ [CLUSTER TIER4 ESCALATE 0. Vitamin  - Agri QB(Full).pdf] p022 (truncated) -> fallback (sliced)
   ✅ [labpc24] p013/189 [qwen2.5vl:7b] 262.32s -> 7505 chars (0. Vitamin  - Agri QB(Fu)
   ✅ [labpc24] p030/232 [qwen2.5vl:7b] 130.85s -> 2965 chars (কৃষি প্রশ্নব্যাংক(সংস্কর)
   ✂️ [CLUSTER TIER3 SLICE কৃষি প্রশ্নব্যাংক(সংস্করন-১৯).pdf] p051 (truncated) -> Top/Bottom PaddleOCR-VL
   ✅ [labpc28] p049/232 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 68.23s -> 2894 chars (কৃষি প্রশ্নব্যাংক(সংস্কর)
   ✅ [labpc28] p026/232 [qwen2.5vl:7b] 192.22s -> 2794 chars (কৃষি প্রশ্নব্যাংক(সংস্কর)
   ✂️ [CLUSTER TIER3 SLICE কৃষি প্রশ্নব্যাংক(সংস্করন-১৯).pdf] p053 (truncated) -> Top/Bottom PaddleOCR-VL
   ✂️ [CLUSTER TIER3 SLICE কৃষি প্রশ্নব্যাংক(সংস্করন-১৯).pdf] p052 (truncated) -> Top/Bottom PaddleOCR-VL
⬇️ [AUTO-SETUP labpc] Pulling hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest...
   [labpc] hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest: 0% (0/892 MB)
   ✂️ [CLUSTER TIER3 SLICE কৃষি প্রশ্নব্যাংক(সংস্করন-১৯).pdf] p050 (truncated) -> Top/Bottom PaddleOCR-VL
   [labpc] hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest: 25% (228/892 MB)
   ✂️ [CLUSTER TIER3 SLICE 0. Vitamin  - Agri QB(Full).pdf] p026 (truncated) -> Top/Bottom PaddleOCR-VL
```

#### Verbatim Active Mid-Run Execution Trace (Lines 39,888–40,037)

```text
🟢 [CLUSTER SCALE-UP] Nodes ONLINE: ['labpc5', 'labpc6', 'labpc7'] (Active Pool: 9 remote GPU slots across 3 LabPCs)

🔁 [RECOVERY] Re-claiming hanging InProgress book: Written Science Part 1(PASS-ARJU).pdf

📥🛰️ [CLUSTER W1 DOWNLOAD] Written Science Part 1(PASS-ARJU).pdf (19.7 MB)
🔁 [RECOVERY] Re-claiming hanging InProgress book: PPOBL-Dale-Carnegie.pdf

📥🛰️ [CLUSTER W2 DOWNLOAD] PPOBL-Dale-Carnegie.pdf (7.9 MB)
❌ [CLUSTER ERROR] Written Science Part 1(PASS-ARJU).pdf: document closed or encrypted
🔁 [RECOVERY] Re-claiming hanging InProgress book: Omnibas_Del_Carnegie.pdf

📥🛰️ [CLUSTER W1 DOWNLOAD] Omnibas_Del_Carnegie.pdf (11.4 MB)
🛰️📖 [CLUSTER:PPOBL-Dale-Carnegie.pdf] 98p | CPU solved 0/98 (unicode=0, bijoy=0, blank=0) in 1.5s | Remote GPU needed: 98p
   ✅ [labpc7] p001/098 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest]  5.72s ->  138 chars (PPOBL-Dale-Carnegie.pdf)
   ✅ [labpc7] p004/098 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 12.06s ->  602 chars (PPOBL-Dale-Carnegie.pdf)
   ✅ [labpc5] p002/098 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 13.76s -> 1391 chars (PPOBL-Dale-Carnegie.pdf)
   ✅ [labpc6] p003/098 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 20.23s -> 1913 chars (PPOBL-Dale-Carnegie.pdf)
   ✅ [labpc5] p005/098 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 34.50s -> 1846 chars (PPOBL-Dale-Carnegie.pdf)
   ✅ [labpc7] p007/098 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 38.01s -> 5094 chars (PPOBL-Dale-Carnegie.pdf)
   ✂️ [CLUSTER TIER3 SLICE PPOBL-Dale-Carnegie.pdf] p008 (truncated) -> Top/Bottom PaddleOCR-VL

🔴 [CLUSTER FAILOVER] Nodes OFFLINE: ['labpc5'] (Remaining Pool: 6 remote GPU slots across 2 LabPCs)

   ✅ [labpc7] p010/098 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 47.35s -> 3227 chars (PPOBL-Dale-Carnegie.pdf)
⚠️ [CLUSTER QUARANTINE] Temporarily paused labpc5 after worker error; active slots=6
⚠️ [CLUSTER QUARANTINE] Temporarily paused labpc5 after worker error; active slots=6
   ✅ [labpc6] p009/098 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 54.12s -> 4736 chars (PPOBL-Dale-Carnegie.pdf)
   ✂️ [CLUSTER TIER3 SLICE PPOBL-Dale-Carnegie.pdf] p011 (truncated) -> Top/Bottom PaddleOCR-VL
   ✅ [labpc5] p012/098 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 50.01s -> 3715 chars (PPOBL-Dale-Carnegie.pdf)
   ✂️ [CLUSTER TIER3 SLICE PPOBL-Dale-Carnegie.pdf] p006 (truncated) -> Top/Bottom PaddleOCR-VL

🟢 [CLUSTER SCALE-UP] Nodes ONLINE: ['labpc5'] (Active Pool: 9 remote GPU slots across 3 LabPCs)

   ✅ [labpc7] p017/098 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 40.28s -> 4794 chars (PPOBL-Dale-Carnegie.pdf)
   ✅ [labpc6] p014/098 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 62.61s -> 4838 chars (PPOBL-Dale-Carnegie.pdf)
   ✅ [labpc7] p019/098 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 32.03s -> 2219 chars (PPOBL-Dale-Carnegie.pdf)
   ✂️ [CLUSTER TIER3 SLICE PPOBL-Dale-Carnegie.pdf] p016 (truncated) -> Top/Bottom PaddleOCR-VL
🛰️📖 [CLUSTER:Omnibas_Del_Carnegie.pdf] 482p | CPU solved 0/482 (unicode=0, bijoy=0, blank=0) in 85.67s | Remote GPU needed: 482p
   ✅ [labpc6] p013/098 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 92.36s -> 4562 chars (PPOBL-Dale-Carnegie.pdf)
   ✅ [labpc6] p018/098 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 86.87s -> 3517 chars (PPOBL-Dale-Carnegie.pdf)   ✅ [labpc7/labpc5] p011/098 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 114.43s -> 4490 chars (PPOBL-Dale-Carnegie.pdf)

   ✅ [labpc6] p020/098 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 73.06s -> 3300 chars (PPOBL-Dale-Carnegie.pdf)
   ✅ [labpc7/labpc5] p008/098 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 114.14s -> 4565 chars (PPOBL-Dale-Carnegie.pdf)
   ✅ [labpc5] p001/482 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest]  1.62s ->   35 chars (Omnibas_Del_Carnegie.pdf)   ✅ [labpc7] p002/482 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest]  1.68s ->   71 chars (Omnibas_Del_Carnegie.pdf)   ✅ [labpc7] p005/482 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest]  2.72s ->  167 chars (Omnibas_Del_Carnegie.pdf)

   ✅ [labpc7] p003/482 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest]  3.36s ->  231 chars (Omnibas_Del_Carnegie.pdf)

   ✂️ [CLUSTER TIER3 SLICE PPOBL-Dale-Carnegie.pdf] p023 (truncated) -> Top/Bottom PaddleOCR-VL
   ✅ [labpc7] p006/482 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest]  2.94s ->  198 chars (Omnibas_Del_Carnegie.pdf)
   ✅ [labpc7] p006/098 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 130.31s -> 4049 chars (PPOBL-Dale-Carnegie.pdf)
   ✂️ [CLUSTER TIER3 SLICE PPOBL-Dale-Carnegie.pdf] p015 (truncated) -> Top/Bottom PaddleOCR-VL
   ✂️ [CLUSTER TIER3 SLICE PPOBL-Dale-Carnegie.pdf] p021 (truncated) -> Top/Bottom PaddleOCR-VL
   ✂️ [CLUSTER TIER3 SLICE PPOBL-Dale-Carnegie.pdf] p022 (truncated) -> Top/Bottom PaddleOCR-VL
   ✅ [labpc7] p007/482 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest]  4.74s -> 1183 chars (Omnibas_Del_Carnegie.pdf)
   ✅ [labpc5] p009/482 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest]  3.92s -> 1245 chars (Omnibas_Del_Carnegie.pdf)
   ✅ [labpc5] p010/482 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest]  6.64s -> 1425 chars (Omnibas_Del_Carnegie.pdf)
   ✅ [labpc5] p029/098 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 13.47s -> 3531 chars (PPOBL-Dale-Carnegie.pdf)
   ✂️ [CLUSTER TIER3 SLICE PPOBL-Dale-Carnegie.pdf] p024 (truncated) -> Top/Bottom PaddleOCR-VL
   ✂️ [CLUSTER TIER3 SLICE PPOBL-Dale-Carnegie.pdf] p025 (truncated) -> Top/Bottom PaddleOCR-VL
   ✅ [labpc7] p012/482 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 17.87s ->  513 chars (Omnibas_Del_Carnegie.pdf)
   ✅ [labpc6] p004/482 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 24.37s ->  186 chars (Omnibas_Del_Carnegie.pdf)
   ✅ [labpc6] p008/482 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 26.02s -> 1519 chars (Omnibas_Del_Carnegie.pdf)
   ✅ [labpc5] p018/482 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 13.08s -> 1243 chars (Omnibas_Del_Carnegie.pdf)
   ✅ [labpc5] p021/098 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 96.81s -> 5279 chars (PPOBL-Dale-Carnegie.pdf)
   ✂️ [CLUSTER TIER3 SLICE PPOBL-Dale-Carnegie.pdf] p028 (truncated) -> Top/Bottom PaddleOCR-VL
   ✅ [labpc6] p026/098 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 35.01s -> 4147 chars (PPOBL-Dale-Carnegie.pdf)
   ✅ [labpc5] p022/098 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 82.50s -> 3462 chars (PPOBL-Dale-Carnegie.pdf)
   ✅ [labpc7] p014/482 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 34.69s -> 1354 chars (Omnibas_Del_Carnegie.pdf)
   ✅ [labpc7] p015/482 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 35.78s ->  517 chars (Omnibas_Del_Carnegie.pdf)
   ✅ [labpc7] p013/482 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 38.30s -> 1224 chars (Omnibas_Del_Carnegie.pdf)
   ✅ [labpc5] p024/482 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest]  9.36s -> 1197 chars (Omnibas_Del_Carnegie.pdf)
   ✅ [labpc7] p016/482 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 40.65s -> 1225 chars (Omnibas_Del_Carnegie.pdf)
   ✅ [labpc6] p027/098 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 43.53s -> 3938 chars (PPOBL-Dale-Carnegie.pdf)
   ✅ [labpc6] p011/482 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 45.76s -> 1362 chars (Omnibas_Del_Carnegie.pdf)
   ✅ [labpc5] p032/098 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 12.04s -> 2671 chars (PPOBL-Dale-Carnegie.pdf)
   ✅ [labpc6] p017/482 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 49.69s ->  552 chars (Omnibas_Del_Carnegie.pdf)
   ✅ [labpc5] p025/098 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 44.36s -> 4068 chars (PPOBL-Dale-Carnegie.pdf)
   ✅ [labpc5] p026/482 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 14.23s -> 1268 chars (Omnibas_Del_Carnegie.pdf)
   ✅ [labpc7] p031/098 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 40.23s -> 4214 chars (PPOBL-Dale-Carnegie.pdf)
   ✅ [labpc5] p029/482 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 11.31s -> 1290 chars (Omnibas_Del_Carnegie.pdf)
   ✅ [labpc6] p030/098 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 56.53s -> 3139 chars (PPOBL-Dale-Carnegie.pdf)
   ✅ [labpc5] p031/482 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest]  8.72s -> 1330 chars (Omnibas_Del_Carnegie.pdf)
   ✅ [labpc6] p020/482 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 45.58s -> 1195 chars (Omnibas_Del_Carnegie.pdf)
   ✅ [labpc7] p019/482 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 32.98s -> 1016 chars (Omnibas_Del_Carnegie.pdf)
   ✅ [labpc6] p016/098 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 146.63s -> 4637 chars (PPOBL-Dale-Carnegie.pdf)
   ✅ [labpc5] p037/098 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 13.26s -> 3226 chars (PPOBL-Dale-Carnegie.pdf)
   ✅ [labpc6] p021/482 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 48.54s ->  527 chars (Omnibas_Del_Carnegie.pdf)
   ✅ [labpc6] p022/482 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 48.00s -> 1096 chars (Omnibas_Del_Carnegie.pdf)
   ✅ [labpc6] p023/482 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 40.91s ->  851 chars (Omnibas_Del_Carnegie.pdf)
   ✅ [labpc6] p028/482 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 35.01s -> 1300 chars (Omnibas_Del_Carnegie.pdf)
   ✅ [labpc5] p036/098 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 21.64s -> 5195 chars (PPOBL-Dale-Carnegie.pdf)
   ✂️ [CLUSTER TIER3 SLICE PPOBL-Dale-Carnegie.pdf] p033 (truncated) -> Top/Bottom PaddleOCR-VL
   ✅ [labpc7] p025/482 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 44.86s ->  591 chars (Omnibas_Del_Carnegie.pdf)
   ✅ [labpc6] p034/098 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 39.11s -> 3195 chars (PPOBL-Dale-Carnegie.pdf)
   ✅ [labpc7] p027/482 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 45.24s -> 1407 chars (Omnibas_Del_Carnegie.pdf)
   ✅ [labpc6] p023/098 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 134.42s -> 4239 chars (PPOBL-Dale-Carnegie.pdf)
   ✅ [labpc7] p015/098 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 163.55s -> 3943 chars (PPOBL-Dale-Carnegie.pdf)
   ✅ [labpc7] p030/482 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 34.29s ->  279 chars (Omnibas_Del_Carnegie.pdf)
   ✂️ [CLUSTER TIER3 SLICE PPOBL-Dale-Carnegie.pdf] p038 (truncated) -> Top/Bottom PaddleOCR-VL
   ✅ [labpc7] p024/098 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 137.87s -> 5335 chars (PPOBL-Dale-Carnegie.pdf)
   ✅ [labpc6] p035/098 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 47.40s -> 4670 chars (PPOBL-Dale-Carnegie.pdf)
   ✅ [labpc7] p034/482 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 34.62s -> 1485 chars (Omnibas_Del_Carnegie.pdf)
   ✅ [labpc5] p039/098 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 31.84s -> 2763 chars (PPOBL-Dale-Carnegie.pdf)
   ✅ [labpc6] p032/482 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 41.83s ->  609 chars (Omnibas_Del_Carnegie.pdf)
   ✅ [labpc5] p035/482 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 23.54s -> 1355 chars (Omnibas_Del_Carnegie.pdf)
   ✅ [labpc6] p033/482 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 42.09s -> 1390 chars (Omnibas_Del_Carnegie.pdf)
   ✅ [labpc7] p028/098 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 102.20s -> 3825 chars (PPOBL-Dale-Carnegie.pdf)
   ✅ [labpc6] p036/482 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 38.33s ->  926 chars (Omnibas_Del_Carnegie.pdf)
   ✅ [labpc7] p040/482 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 24.08s ->  794 chars (Omnibas_Del_Carnegie.pdf)
   ✅ [labpc5] p045/098 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 16.29s -> 2653 chars (PPOBL-Dale-Carnegie.pdf)
   ✅ [labpc7] p042/098 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 31.96s -> 4395 chars (PPOBL-Dale-Carnegie.pdf)
   ✂️ [CLUSTER TIER3 SLICE PPOBL-Dale-Carnegie.pdf] p040 (truncated) -> Top/Bottom PaddleOCR-VL
   ✅ [labpc7] p042/482 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 33.15s -> 1078 chars (Omnibas_Del_Carnegie.pdf)
   ✂️ [CLUSTER TIER3 SLICE PPOBL-Dale-Carnegie.pdf] p047 (truncated) -> Top/Bottom PaddleOCR-VL
   ✅ [labpc7] p044/098 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 38.96s -> 3028 chars (PPOBL-Dale-Carnegie.pdf)
   ✅ [labpc6] p041/098 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 57.99s -> 4229 chars (PPOBL-Dale-Carnegie.pdf)
   ✅ [labpc6] p037/482 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 58.92s -> 1288 chars (Omnibas_Del_Carnegie.pdf)
   ✅ [labpc6] p038/482 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 57.96s ->  806 chars (Omnibas_Del_Carnegie.pdf)
   ✅ [labpc7] p043/098 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 41.43s -> 3376 chars (PPOBL-Dale-Carnegie.pdf)
   ✅ [labpc6] p039/482 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 53.80s -> 1304 chars (Omnibas_Del_Carnegie.pdf)
   ✅ [labpc7] p043/482 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 40.56s -> 1019 chars (Omnibas_Del_Carnegie.pdf)
   ✅ [labpc6] p041/482 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 52.54s -> 1208 chars (Omnibas_Del_Carnegie.pdf)
   ✅ [labpc7] p045/482 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 38.20s -> 1152 chars (Omnibas_Del_Carnegie.pdf)
   ✅ [labpc7] p047/482 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 38.89s -> 1167 chars (Omnibas_Del_Carnegie.pdf)
   ✂️ [CLUSTER TIER3 SLICE PPOBL-Dale-Carnegie.pdf] p048 (truncated) -> Top/Bottom PaddleOCR-VL
   ✅ [labpc5] p048/482 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 38.09s -> 1244 chars (Omnibas_Del_Carnegie.pdf)
   ✅ [labpc5] p049/482 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 24.22s -> 1377 chars (Omnibas_Del_Carnegie.pdf)
   ✅ [labpc6] p046/098 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 51.00s -> 4004 chars (PPOBL-Dale-Carnegie.pdf)
   ✅ [labpc7] p049/098 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 34.86s -> 2310 chars (PPOBL-Dale-Carnegie.pdf)
   ✅ [labpc6] p044/482 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 52.25s -> 1164 chars (Omnibas_Del_Carnegie.pdf)
   ✅ [labpc7] p033/098 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 115.20s -> 4602 chars (PPOBL-Dale-Carnegie.pdf)
   ✅ [labpc6] p046/482 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 52.18s -> 1072 chars (Omnibas_Del_Carnegie.pdf)
   ✅ [labpc5] p056/482 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 12.61s -> 1145 chars (Omnibas_Del_Carnegie.pdf)
   ✅ [labpc5] p057/482 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 12.74s -> 1325 chars (Omnibas_Del_Carnegie.pdf)
   ✅ [labpc5] p054/482 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 12.66s -> 1063 chars (Omnibas_Del_Carnegie.pdf)
   ✅ [labpc6] p050/098 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 45.67s -> 3564 chars (PPOBL-Dale-Carnegie.pdf)
   ✅ [labpc5] p055/098 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 10.60s -> 4762 chars (PPOBL-Dale-Carnegie.pdf)
   ✅ [labpc7] p052/098 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 41.23s -> 4106 chars (PPOBL-Dale-Carnegie.pdf)
   ✅ [labpc6] p051/098 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 43.37s -> 3240 chars (PPOBL-Dale-Carnegie.pdf)
   ✅ [labpc7] p051/482 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 36.90s -> 1296 chars (Omnibas_Del_Carnegie.pdf)
   ✅ [labpc5] p056/098 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 15.95s -> 2681 chars (PPOBL-Dale-Carnegie.pdf)
   ✅ [labpc5] p061/482 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 18.56s -> 1189 chars (Omnibas_Del_Carnegie.pdf)
   ✅ [labpc5] p062/482 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 11.25s -> 1104 chars (Omnibas_Del_Carnegie.pdf)
   ✅ [labpc7] p054/098 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 42.61s -> 3564 chars (PPOBL-Dale-Carnegie.pdf)
   ✅ [labpc7] p053/482 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 42.76s -> 1192 chars (Omnibas_Del_Carnegie.pdf)
   ✂️ [CLUSTER TIER3 SLICE PPOBL-Dale-Carnegie.pdf] p053 (truncated) -> Top/Bottom PaddleOCR-VL
   ✅ [labpc7] p055/482 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 43.29s -> 1377 chars (Omnibas_Del_Carnegie.pdf)
   ✅ [labpc7] p058/482 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 40.79s -> 1137 chars (Omnibas_Del_Carnegie.pdf)
   ✅ [labpc6] p050/482 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 56.40s -> 1444 chars (Omnibas_Del_Carnegie.pdf)
   ✅ [labpc7] p060/482 [hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest] 38.00s -> 1105 chars (Omnibas_Del_Carnegie.pdf)
```

#### Verbatim Latest / Tail Output (Lines 104,181–104,330)

```text
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
⏳ [CLUSTER W4] 0 online LabPC slots ready — waiting 15s for nodes...
```

### 4.10 Multi-Key Rate-Limited Gemini API Parser Log (`gemini_runner.log` — 39.38 MB / 537,833 Lines)

- **Source File:** `D:\Prep404\Prep404_Datasets\Books\aapathshala_parser\gemini_runner.log`
- **File Size:** `39,387,995` bytes (37.56 MB)
- **Total Terminal Lines:** `537,833`
- **Time Span:** `2026-11-29 20:48:25` -> `2026-12-11 12:50:15`
- **Exact Event Telemetry Extracted Across All 537,833 Lines:**
  - `book_completions`: **760**
  - `downloads`: **617**
  - `errors_or_warnings`: **1,781**
  - `pages_ok`: **29,938**
  - `rate_limit_429_events`: **478,759**
  - `sheet_claims`: **617**
  - `skipped_already_done`: **3,618**

#### Verbatim Startup & Initialization Block (Lines 1–150)

```text
=================================================================
ðŸ’Ž PREP404 - Rate-Limited Multi-Key Gemini API Parser
=================================================================
ðŸ”‘ Loaded 7 Gemini API keys from 'D:\Prep404\Prep404_Datasets\Books\gemini_api_keys.txt'
  Safe Limit: 8 RPM per key (Aggregated Safe Capacity: 56 RPM)
  Gemini Model: gemini-3.1-flash-lite
  Anti-Ban Engine: Sliding-window pacing + Auto-cooldown on 429

📊 Google Sheet Tracker: ONLINE (Laptop-1-Nika)
2026-11-29 20:48:25,371 [INFO] CloudTracker: Active on machine 'Laptop-1-Nika' -> https://script.google.com/macros/s/AKfycbyCfy3uARDlX1PD13369W0uFzJPOcHbgq31uRGIrKLj8Evbv0csdsftfevhWjCUDVc/exec
ðŸ“š Loaded 28558 catalog items.
[SKIP] CU OMR - 100 Set.pdf already completed on disk.
[SKIP] CU OMR - 20 Set.pdf already completed on disk.
[SKIP] CU OMR - 30 Set.pdf already completed on disk.
[SKIP] CU OMR - 40 Set.pdf already completed on disk.
[SKIP] CU OMR - 50 Set.pdf already completed on disk.
[SKIP] CU OMR - 60 Set.pdf already completed on disk.
[SKIP] CU OMR - 70 Set.pdf already completed on disk.
[SKIP] CU OMR - 80 Set.pdf already completed on disk.
[SKIP] CU OMR - 90 Set.pdf already completed on disk.
[SKIP] DU OMR - 1 Set(Print-PhotoCopy).pdf already completed on disk.
[SKIP] DU OMR - 10 Set.pdf already completed on disk.
[SKIP] DU OMR - 100 Set.pdf already completed on disk.
[SKIP] DU OMR - 20 Set.pdf already completed on disk.
[SKIP] DU OMR - 30 Set.pdf already completed on disk.
[SKIP] DU OMR - 40 Set.pdf already completed on disk.
[SKIP] DU OMR - 50 Set.pdf already completed on disk.
[SKIP] DU OMR - 60 Set.pdf already completed on disk.
[SKIP] DU OMR - 70 Set.pdf already completed on disk.
[SKIP] DU OMR - 80 Set.pdf already completed on disk.
[SKIP] DU OMR - 90 Set.pdf already completed on disk.
[SKIP] JU OMR - 1 Set(Print-PhotoCopy).pdf already completed on disk.
[SKIP] JU OMR - 10 Set.pdf already completed on disk.
[SKIP] JU OMR - 100 Set.pdf already completed on disk.
[SKIP] JU OMR - 20 Set.pdf already completed on disk.
[SKIP] JU OMR - 30 Set.pdf already completed on disk.
[SKIP] JU OMR - 40 Set.pdf already completed on disk.
[SKIP] JU OMR - 50 Set.pdf already completed on disk.
[SKIP] JU OMR - 60 Set.pdf already completed on disk.
[SKIP] JU OMR - 70 Set.pdf already completed on disk.
[SKIP] JU OMR - 80 Set.pdf already completed on disk.
[SKIP] JU OMR - 90 Set.pdf already completed on disk.
[SKIP] GST OMR - 1 Set(Print-PhotoCopy).pdf already completed on disk.
[SKIP] GST OMR - 10 Set.pdf already completed on disk.
[SKIP] GST OMR - 100 Set.pdf already completed on disk.
[SKIP] GST OMR - 20 Set.pdf already completed on disk.
[SKIP] GST OMR - 30 Set.pdf already completed on disk.
[SKIP] GST OMR - 40 Set.pdf already completed on disk.
[SKIP] GST OMR - 50 Set.pdf already completed on disk.
[SKIP] GST OMR - 60 Set.pdf already completed on disk.
[SKIP] GST OMR - 70 Set.pdf already completed on disk.
[SKIP] GST OMR - 80 Set.pdf already completed on disk.
[SKIP] GST OMR - 90 Set.pdf already completed on disk.
[SKIP] RU OMR - 1 Set(Print-PhotoCopy).pdf already completed on disk.
[SKIP] RU OMR - 10 Set.pdf already completed on disk.
2026-11-29 20:50:01,428 [INFO] CloudTracker: Synced 28558 statuses from Google Sheet.
2026-11-29 20:50:06,684 [INFO] [CLAIMED] Locked '1my4hOXthS2qnMQF_zL0xnja0ebsMHE_V' for worker 'Laptop-1-Nika' on Google Sheet.

============================================================
ðŸ“¥ [DOWNLOAD] RU OMR - 100 Set.pdf (id=1my4hOXthS2qnMQF_zL0xnja0ebsMHE_V)
   Size: 2.12 MB
ðŸš€ [START BOOK] RU OMR - 100 Set.pdf | Total Pages: 100 | Gemini Model: gemini-3.1-flash-lite | Concurrency: 4
  ⚠️ [KEY COOLDOWN] Key AQ.Ab8RN6KKY...dedg paused for 65.0s (will auto-resume)
  ⚠️ [KEY COOLDOWN] Key AQ.Ab8RN6LeR...fFIw paused for 65.0s (will auto-resume)
  ⚠️ [KEY COOLDOWN] Key AQ.Ab8RN6LRD...XTPA paused for 65.0s (will auto-resume)
  ⚠️ [KEY COOLDOWN] Key AQ.Ab8RN6LnR...yduQ paused for 65.0s (will auto-resume)
  ⚠️ [KEY COOLDOWN] Key AQ.Ab8RN6Lty...KZaA paused for 65.0s (will auto-resume)
  ⚠️ [KEY COOLDOWN] Key AQ.Ab8RN6KZi...IuDQ paused for 65.0s (will auto-resume)
  ⚠️ [KEY COOLDOWN] Key AQ.Ab8RN6Llw...XXOQ paused for 65.0s (will auto-resume)
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...
  ⚠️ [KEY COOLDOWN] Key AQ.Ab8RN6Llw...XXOQ paused for 65.0s (will auto-resume)
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 3.3s for reset...
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 3.0s for reset...
  ⚠️ [KEY COOLDOWN] Key AQ.Ab8RN6KKY...dedg paused for 65.0s (will auto-resume)
  ⚠️ [KEY COOLDOWN] Key AQ.Ab8RN6KKY...dedg paused for 65.0s (will auto-resume)
  ⚠️ [KEY COOLDOWN] Key AQ.Ab8RN6LeR...fFIw paused for 65.0s (will auto-resume)
  ⚠️ [KEY COOLDOWN] Key AQ.Ab8RN6LRD...XTPA paused for 65.0s (will auto-resume)
  ⚠️ [KEY COOLDOWN] Key AQ.Ab8RN6LnR...yduQ paused for 65.0s (will auto-resume)
  ⚠️ [KEY COOLDOWN] Key AQ.Ab8RN6LnR...yduQ paused for 65.0s (will auto-resume)
  ⚠️ [KEY COOLDOWN] Key AQ.Ab8RN6Lty...KZaA paused for 65.0s (will auto-resume)
  ⚠️ [KEY COOLDOWN] Key AQ.Ab8RN6KZi...IuDQ paused for 65.0s (will auto-resume)
  ⚠️ [KEY COOLDOWN] Key AQ.Ab8RN6Llw...XXOQ paused for 65.0s (will auto-resume)
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...
  ⚠️ [KEY COOLDOWN] Key AQ.Ab8RN6Llw...XXOQ paused for 65.0s (will auto-resume)
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 2.9s for reset...
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 2.8s for reset...
  ⚠️ [KEY COOLDOWN] Key AQ.Ab8RN6KKY...dedg paused for 65.0s (will auto-resume)
  ⚠️ [KEY COOLDOWN] Key AQ.Ab8RN6KKY...dedg paused for 65.0s (will auto-resume)
  ⚠️ [KEY COOLDOWN] Key AQ.Ab8RN6LeR...fFIw paused for 65.0s (will auto-resume)
  ⚠️ [KEY COOLDOWN] Key AQ.Ab8RN6LRD...XTPA paused for 65.0s (will auto-resume)
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 0.5s for reset...
  ⚠️ [KEY COOLDOWN] Key AQ.Ab8RN6LRD...XTPA paused for 65.0s (will auto-resume)
  â Œ [FAIL] p074/100 via AQ.Ab8RN6LRD... in 0.83s: HTTP_429: {
  "error": {
    "code": 429,
   
  ⚠️ [KEY COOLDOWN] Key AQ.Ab8RN6LnR...yduQ paused for 65.0s (will auto-resume)
  â Œ [FAIL] p075/100 via AQ.Ab8RN6LnR... in 0.45s: HTTP_429: {
  "error": {
    "code": 429,
   
â Œ [VERIFICATION FAILED] RU OMR - 100 Set.pdf has 2/100 error pages! Not compiling book.json.

[SKIP] RU OMR - 20 Set.pdf already completed on disk.
```

#### Verbatim Active Mid-Run Execution Trace (Lines 179,733–179,882)

```text
ðŸ“¥ [DOWNLOAD] From Eternity to Here - Sean Carroll.pdf (id=1STiZ6trbmxiqc0CFk3tQOijcBe4PnFzC)
   Size: 5.49 MB
ðŸš€ [START BOOK] From Eternity to Here - Sean Carroll.pdf | Total Pages: 409 | Gemini Model: gemini-3.1-flash-lite | Concurrency: 4
  ⚠️ [KEY COOLDOWN] Key AQ.Ab8RN6Lty...KZaA paused for 65.0s (will auto-resume)
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 3.3s for reset...
  ⚠️ [KEY COOLDOWN] Key AQ.Ab8RN6Lty...KZaA paused for 65.0s (will auto-resume)
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 3.1s for reset...
  ⚠️ [KEY COOLDOWN] Key AQ.Ab8RN6Lty...KZaA paused for 65.0s (will auto-resume)
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 3.1s for reset...
  ⚠️ [KEY COOLDOWN] Key AQ.Ab8RN6Lty...KZaA paused for 65.0s (will auto-resume)
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 3.1s for reset...
  ⚠️ [KEY COOLDOWN] Key AQ.Ab8RN6Llw...XXOQ paused for 65.0s (will auto-resume)
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 0.8s for reset...
  ⚠️ [KEY COOLDOWN] Key AQ.Ab8RN6Llw...XXOQ paused for 65.0s (will auto-resume)
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 0.8s for reset...
  ⚠️ [KEY COOLDOWN] Key AQ.Ab8RN6Llw...XXOQ paused for 65.0s (will auto-resume)
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 0.7s for reset...
  ⚠️ [KEY COOLDOWN] Key AQ.Ab8RN6Llw...XXOQ paused for 65.0s (will auto-resume)
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 0.7s for reset...
  ⚠️ [KEY COOLDOWN] Key AQ.Ab8RN6LeR...fFIw paused for 65.0s (will auto-resume)
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 1.4s for reset...
  ⚠️ [KEY COOLDOWN] Key AQ.Ab8RN6LeR...fFIw paused for 65.0s (will auto-resume)
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 1.2s for reset...
  ⚠️ [KEY COOLDOWN] Key AQ.Ab8RN6LeR...fFIw paused for 65.0s (will auto-resume)
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 1.2s for reset...
  ⚠️ [KEY COOLDOWN] Key AQ.Ab8RN6LeR...fFIw paused for 65.0s (will auto-resume)
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 1.0s for reset...
  ⚠️ [KEY COOLDOWN] Key AQ.Ab8RN6LRD...XTPA paused for 65.0s (will auto-resume)
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 0.6s for reset...
  ⚠️ [KEY COOLDOWN] Key AQ.Ab8RN6LRD...XTPA paused for 65.0s (will auto-resume)
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 0.6s for reset...
  ⚠️ [KEY COOLDOWN] Key AQ.Ab8RN6LRD...XTPA paused for 65.0s (will auto-resume)
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 0.5s for reset...
  ⚠️ [KEY COOLDOWN] Key AQ.Ab8RN6LRD...XTPA paused for 65.0s (will auto-resume)
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 0.5s for reset...
  ⚠️ [KEY COOLDOWN] Key AQ.Ab8RN6KKY...dedg paused for 65.0s (will auto-resume)
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...
  ⚠️ [KEY COOLDOWN] Key AQ.Ab8RN6KKY...dedg paused for 65.0s (will auto-resume)
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...
  ⚠️ [KEY COOLDOWN] Key AQ.Ab8RN6KKY...dedg paused for 65.0s (will auto-resume)
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...
  ⚠️ [KEY COOLDOWN] Key AQ.Ab8RN6KKY...dedg paused for 65.0s (will auto-resume)
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...

  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...

  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...

  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 2.9s for reset...
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 2.8s for reset...
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 2.7s for reset...
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 2.7s for reset...
  ⚠️ [KEY COOLDOWN] Key AQ.Ab8RN6LnR...yduQ paused for 65.0s (will auto-resume)
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 0.5s for reset...
  ⚠️ [KEY COOLDOWN] Key AQ.Ab8RN6LnR...yduQ paused for 65.0s (will auto-resume)
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 0.5s for reset...
  ⚠️ [KEY COOLDOWN] Key AQ.Ab8RN6LnR...yduQ paused for 65.0s (will auto-resume)
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 0.5s for reset...
  ⚠️ [KEY COOLDOWN] Key AQ.Ab8RN6LnR...yduQ paused for 65.0s (will auto-resume)
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 0.5s for reset...
  ⚠️ [KEY COOLDOWN] Key AQ.Ab8RN6KZi...IuDQ paused for 65.0s (will auto-resume)
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...
  ⚠️ [KEY COOLDOWN] Key AQ.Ab8RN6KZi...IuDQ paused for 65.0s (will auto-resume)
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...
  ⚠️ [KEY COOLDOWN] Key AQ.Ab8RN6KZi...IuDQ paused for 65.0s (will auto-resume)
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...
  ⚠️ [KEY COOLDOWN] Key AQ.Ab8RN6KZi...IuDQ paused for 65.0s (will auto-resume)
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 3.1s for reset...
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 3.1s for reset...
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 3.1s for reset...
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 2.7s for reset...
  ⚠️ [KEY COOLDOWN] Key AQ.Ab8RN6Lty...KZaA paused for 65.0s (will auto-resume)
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 3.3s for reset...
  ⚠️ [KEY COOLDOWN] Key AQ.Ab8RN6Lty...KZaA paused for 65.0s (will auto-resume)
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 3.1s for reset...
  ⚠️ [KEY COOLDOWN] Key AQ.Ab8RN6Lty...KZaA paused for 65.0s (will auto-resume)
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 3.1s for reset...
  ⚠️ [KEY COOLDOWN] Key AQ.Ab8RN6Lty...KZaA paused for 65.0s (will auto-resume)
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 2.9s for reset...
  ⚠️ [KEY COOLDOWN] Key AQ.Ab8RN6Llw...XXOQ paused for 65.0s (will auto-resume)
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 1.0s for reset...
  ⚠️ [KEY COOLDOWN] Key AQ.Ab8RN6Llw...XXOQ paused for 65.0s (will auto-resume)
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 0.9s for reset...
  ⚠️ [KEY COOLDOWN] Key AQ.Ab8RN6Llw...XXOQ paused for 65.0s (will auto-resume)
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 0.9s for reset...
  ⚠️ [KEY COOLDOWN] Key AQ.Ab8RN6Llw...XXOQ paused for 65.0s (will auto-resume)
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 0.7s for reset...
  ⚠️ [KEY COOLDOWN] Key AQ.Ab8RN6LeR...fFIw paused for 65.0s (will auto-resume)
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 1.4s for reset...
  ⚠️ [KEY COOLDOWN] Key AQ.Ab8RN6LeR...fFIw paused for 65.0s (will auto-resume)
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 1.4s for reset...
  ⚠️ [KEY COOLDOWN] Key AQ.Ab8RN6LeR...fFIw paused for 65.0s (will auto-resume)
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 1.4s for reset...
  ⚠️ [KEY COOLDOWN] Key AQ.Ab8RN6LeR...fFIw paused for 65.0s (will auto-resume)
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 1.2s for reset...
  ⚠️ [KEY COOLDOWN] Key AQ.Ab8RN6LRD...XTPA paused for 65.0s (will auto-resume)
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 0.5s for reset...
  ⚠️ [KEY COOLDOWN] Key AQ.Ab8RN6LRD...XTPA paused for 65.0s (will auto-resume)
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 0.5s for reset...
  ⚠️ [KEY COOLDOWN] Key AQ.Ab8RN6LRD...XTPA paused for 65.0s (will auto-resume)
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 0.5s for reset...
  ⚠️ [KEY COOLDOWN] Key AQ.Ab8RN6LRD...XTPA paused for 65.0s (will auto-resume)
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 0.5s for reset...
  ⚠️ [KEY COOLDOWN] Key AQ.Ab8RN6KKY...dedg paused for 65.0s (will auto-resume)
  â Œ [FAIL] p018/409 via AQ.Ab8RN6KKY... in 0.49s: HTTP_429: {
  "error": {
    "code": 429,
   
  ⚠️ [KEY COOLDOWN] Key AQ.Ab8RN6KKY...dedg paused for 65.0s (will auto-resume)
  â Œ [FAIL] p021/409 via AQ.Ab8RN6KKY... in 0.5s: HTTP_429: {
  "error": {
    "code": 429,
   
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...
  ⚠️ [KEY COOLDOWN] Key AQ.Ab8RN6KKY...dedg paused for 65.0s (will auto-resume)
  â Œ [FAIL] p017/409 via AQ.Ab8RN6KKY... in 0.5s: HTTP_429: {
  "error": {
    "code": 429,
   
  ⏳ [RATE LIMIT PACING] Safe window active. Waiting 5.0s for reset...
  ⚠️ [KEY COOLDOWN] Key AQ.Ab8RN6KKY...dedg paused for 65.0s (will auto-resume)
  â Œ [FAIL] p006/409 via AQ.Ab8RN6KKY... in 0.51s: HTTP_429: {
```

#### Verbatim Latest / Tail Output (Lines 537,684–537,833)

```text
⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 1.3s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 1.1s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 1.1s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 1.0s...
  ⚠️ [SLOT COOLDOWN] AQ.Ab8RN6Lty...KZaA [gemini-3.1-flash-lite] paused for 1800s
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⚠️ [SLOT COOLDOWN] AQ.Ab8RN6Lty...KZaA [gemini-3.1-flash-lite] paused for 1800s
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⚠️ [SLOT COOLDOWN] AQ.Ab8RN6Lty...KZaA [gemini-3.1-flash-lite] paused for 1800s
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⚠️ [SLOT COOLDOWN] AQ.Ab8RN6Lty...KZaA [gemini-3.1-flash-lite] paused for 1800s
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...

  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...

  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
  ⏳ [RATE LIMIT PACING] All 21 slots cooling down. Waiting 5.0s...
=================================================================
💎 PREP404 - Rate-Limited Multi-Key & Multi-Model Gemini Parser
=================================================================
ðŸ”‘ Loaded 7 Gemini API keys from 'D:\Prep404\Prep404_Datasets\Books\gemini_api_keys.txt'
  Safe Limit: 8 RPM per (key, model) slot (7 keys x 3 models = 21 slots)
  Gemini Models (Looping): gemini-3.5-flash-lite -> gemini-3.8-flash -> gemini-3.1-flash-lite
  Anti-Ban Engine: Sliding-window pacing + Per-(key, model) Auto-cooldown

📊 Google Sheet Tracker: ONLINE (Laptop-1-Nika)
2026-12-11 12:49:22,443 [INFO] CloudTracker: Active on machine 'Laptop-1-Nika' -> https://script.google.com/macros/s/AKfycbyCfy3uARDlX1PD13369W0uFzJPOcHbgq31uRGIrKLj8Evbv0csdsftfevhWjCUDVc/exec
ðŸ“š Loaded 28558 catalog items.
2026-12-11 12:49:28,556 [INFO] CloudTracker: Synced 2953 statuses from Google Sheet.
🔁 [GEMINI RECOVERY] Checking hanging InProgress: Written Science Part 1(PASS-ARJU).pdf
2026-12-11 12:49:32,899 [INFO] [CLAIMED] Locked '1Z0chQejtWpgMrfEQLE52BU1Jfi0Hygk6' for worker 'Laptop-1-Nika' on Google Sheet.

============================================================
ðŸ“¥ [DOWNLOAD] Written Science Part 1(PASS-ARJU).pdf (id=1Z0chQejtWpgMrfEQLE52BU1Jfi0Hygk6)
   Size: 19.66 MB
ðŸš€ [START BOOK] Written Science Part 1(PASS-ARJU).pdf | Total Pages: 142 | Gemini Model: auto | Concurrency: 4
â Œ Error processing 'Written Science Part 1(PASS-ARJU).pdf': document closed or encrypted
🔁 [GEMINI RECOVERY] Checking hanging InProgress: KUET 2013-14.pdf
[SKIP] KUET 2013-14.pdf already completed on disk.
🔁 [GEMINI RECOVERY] Checking hanging InProgress: 4. Biology(এক্সট্রা_সিলেবাস).pdf
[SKIP] 4. Biology(এক্সট্রা_সিলেবাস).pdf already completed on disk.
🔁 [GEMINI RECOVERY] Checking hanging InProgress: C-03+05.pdf
[SKIP] C-03+05.pdf already completed on disk.
🔁 [GEMINI RECOVERY] Checking hanging InProgress: I_Solve 02_Ketab Uddin[v2.0].pdf
[SKIP] I_Solve 02_Ketab Uddin[v2.0].pdf already completed on disk.
🔁 [GEMINI RECOVERY] Checking hanging InProgress: সংগীত.pdf
[SKIP] সংগীত.pdf already completed on disk.
🔁 [GEMINI RECOVERY] Checking hanging InProgress: P-10.pdf
2026-12-11 12:50:15,967 [INFO] [CLAIMED] Locked '19bD27VzMmAFQBqnju5jwdGsYCrMxrDI3' for worker 'Laptop-1-Nika' on Google Sheet.

============================================================
ðŸ“¥ [DOWNLOAD] P-10.pdf (id=19bD27VzMmAFQBqnju5jwdGsYCrMxrDI3)
```

---

## 5. Verbatim Sample Responses & Pipeline Data Artifacts

### 5.1 Raw GPU Vision OCR Responses (`datasets_for_ai/scan_samples/`)

#### `p49_left_gpu_response.txt`

```text
### Question 1:
$01.$ দুইজন মানুষ একটি সরল সম্মুখ বার দৈর্ঘ্য 8 মিটার এবং ভর 60 কেজি নিয়ে বহন করছে। একজন মানুষ একটি প্রান্ত থেকে 2 মিটার দূরে এবং অপর একজন মানুষ অপর প্রান্ত থেকে 3 মিটার দূরে বহন করছে। কত ভর বহন করে প্রত্যেকে?

\begin{enumerate}
    \item (a) 20 কেজি, 40 কেজি
    \item (b) 30 কেজি, 30 কেজি
    \item (c) 45 কেজি, 15 কেজি
    \item (d) এই সব কোন সঠিক উত্তর নেই
\end{enumerate}

### Official Answer Key:
(d) এই সব কোন সঠিক উত্তর নেই

### Solution:
Let's denote the weights carried by the two men as \( P \) and \( Q \) respectively. According to the problem, the total weight is 60 kg and the lengths of the segments are 2 m and 3 m.

The equilibrium condition for the bar can be written as:
\[ P \times 2 = (60 - P) \times 1 \]

Solving for \( P \):
\[ 2P = 60 - P \]
\[ 3P = 60 \]
\[ P = 20 \text{ kg} \]

Therefore, the weight carried by the first man is 20 kg and the weight carried by the second man is:
\[ Q = 60 - 20 = 40 \text{ kg} \]

So, the correct answer is:
\[ \text{(a) 20 কেজি, 40 কেজি} \]

### Source Citation:
IUT'21-22

### Question 2:
$02.$ 16 মিটার দৈর্ঘ্য এবং 65 কেজি ভরের একটি সূম পাইপ A ও B দুই বাকি বহন করছে। A এর অবস্থান পাইপের একপাশে 2 মিটার দূরে এবং B এর অবস্থান পাইপের অপর প্রান্ত থেকে 1 মিটার দূরে। পাইপের ওজন A ও B এর মধ্যে কিভাবে ভাঁজ হবে?

\begin{enumerate}
    \item (a) 20 কেজি-ওজন এবং 45 কেজি-ওজন
    \item (b) 30 কেজি-ওজন এবং 35 কেজি-ওজন
    \item (c) 25-কেজি-ওজন এবং 40 কেজি-ওজন
    \item (d) 15 কেজি-ওজন এবং 50 কেজি-ওজন
    \item (e) 5 কেজি-ওজন এবং 60 কেজি-ওজন
\end{enumerate}

### Official Answer Key:
(b) 30 কেজি-ওজন এবং 35 কেজি-ওজন

### Solution:
Let's denote the weights carried by the two men as \( P \) and \( Q \) respectively. According to the problem, the total weight is 65 kg and the lengths of the segments are 2 m and 1 m.

The equilibrium condition for the bar can be written as:
\[ \frac{P}{2} = \frac{Q}{1} \]

Solving for \( P \):
\[ P = 2Q \]

Since the total weight is 65 kg:
\[ P + Q = 65 \]
\[ 2Q + Q = 65 \]
\[ 3Q = 65 \]
\[ Q = \frac{65}{3} \approx 21.67 \text{ kg} \]

Therefore, the weight carried by the first man is:
\[ P = 2Q = 2 \times \frac{65}{3} = \frac{130}{3} \approx 43.33 \text{ kg} \]

So, the correct answer is:
\[ \text{(b) 30 কেজি-ওজন এবং 35 কেজি-ওজন} \]

### Source Citation:
KUET'18-19

### Question 3:
$03.$ 12 মিটার দৈর্ঘ্যের একটি সূম বার AB এর ওজন 50 কেজি, যার A ও B প্রান্তে যথাক্রমে 15 কেজি ও 35 কেজি ওজন থাকানো আছে। A প্রান্ত থেকে কত দূরত্বে পৃথু একটি মার্ট অবলম্বন হাপলে বান্ধাটি সুস্থিত থাকবে?

\begin{enumerate}
    \item (a) 5 মিটার
    \item (b) $\frac{35}{6}$ মিটার
    \item (c) 6 মিটার
    \item (d) $\frac{36}{5}$ মিটার
    \item (e) 7 মিটার
\end{enumerate}

### Official Answer Key:
(d) $\frac{36}{5}$ মিটার

### Solution:
Let's denote the weight at point A as \( 15 \) kg and at point B as \( 35 \) kg. The total weight is 50 kg.

The equilibrium condition for the bar can be written as:
\[ 100x - 50 \times 6 - 35 \times 12 = 0 \]

Solving for \( x \):
\[ 100x - 300 - 420 = 0 \]
\[ 100x = 720 \]
\[ x = \frac{720}{100} = \frac{36}{5} \text{ m} \]

So, the correct answer is:
\[ \text{(d) $\frac{36}{5}$ মিটার} \]

### Source Citation:
KUET'16-17
```

#### `p49_right_gpu_response.txt`

```text
### Question 04:
$4.$ একটি $2.4 \text{m}$ লম্বা $60 \text{kg}$ সম্মিলিত টেবিলটপ একটি পিভট দ্বারা সম্পূর্ণ সামনের প্রান্ত থেকে $80 \text{cm}$ দূরে স্থাপিত হয়েছে এবং একটি স্কেল দ্বারা সম্পূর্ণ পাশের প্রান্তে। যদি স্কেলের পড়া শূন্য হয়, তবে $40 \text{kg}$ একটি শিশু কতটাই সামনের প্রান্ত থেকে বসে থাকতে হবে যাতে স্কেলের পড়া শূন্য থাকে?

#### Options:
(a) $70 \text{cm}$  
(b) $60 \text{cm}$  
(c) $20 \text{cm}$  
(d) $10 \text{cm}$

#### Official Answer: (c) $20 \text{cm}$

#### Solution:
\[
(80 - x) \times 40 = 60 \times 40 \Rightarrow x = 20 \text{cm}
\]

#### Source: IUT'16-17

### Question 05:
$5.$ একটি দীর্ঘ সম্মিলিত বাহ্য ভর $53 \text{kg}$ এবং তার উপরে $151 \text{kg}$ ওজনের একটি লোহা দাঁড়ায়। যদি এই দাঁড়ায়ের উপরের স্থানের চাপ পড়ে, তাহলে এই দাঁড়ায়ের উপরের চাপ কতটাই হবে?

#### Options:
(a) $(120.87 \text{and} 83.12) \text{kg}$  
(b) $(125.87 \text{and} 80.10) \text{kg}$  
(c) $(115.87 \text{and} 85.15) \text{kg}$  
(d) $(120 \text{and} 85) \text{kg}$  
(e) $(125 \text{and} 90) \text{kg}$

#### Official Answer: (a) $(120.87 \text{and} 83.12) \text{kg}$

#### Solution:
\[
\text{সমাধান: } AC = 1.5 + 0.5 \times \frac{53}{53 + 151} = 1.63 \text{ meter}
\]
\[
\therefore \text{A এর উপরের চাপ} = \frac{2.37}{4} \times 204 = 120.87 \text{ kg}
\]
\[
\text{B এর উপরের চাপ} = 83.12 \text{ kg}
\]

#### Source: RUET'14-15

### Question 06:
$6.$ কুঁচির সম্মিলিত বাহ্য $24 \text{m}$ দীর্ঘ একটি সেতুর ওজন $5 \text{ton}$। সেতুটি তার দুই প্রান্তে দুইটি ধামের উপর অবস্থিত। যদি $3 \text{ton}$ ওজনের একটি গাড়ী সেতুটির এক প্রান্তে পড়ে তবে ধাম দুইটির উপরের চাপের পরিমাণ কতটাই হবে?

#### Options:
(a) $4.5 \text{ton-wt}, 3.5 \text{ton-wt}$  
(b) $5.5 \text{ton-wt}, 3.5 \text{ton-wt}$  
(c) $4.5 \text{ton-wt}, 5.5 \text{ton-wt}$  
(d) None of them

#### Official Answer: (a) $4.5 \text{ton-wt}, 3.5 \text{ton-wt}$

#### Solution:
\[
\text{সমাধান: } R_1 = \frac{24 \times 5}{16} = 4.5 \text{ton-wt}
\]
\[
R_2 = \frac{24 \times 5}{3} = 3.5 \text{ton-wt}
\]

#### Source: CUET'14-15

### Question 07:
$7.$ একটি সম্মিলিত বাহ্য $AB$ এর ওজন $100 \text{N}$ এবং $6 \text{m}$ লম্বা। এই বাহ্যের দুই প্রান্তে $A$ এবং $B$ থেকে দুইটি ওজন $60 \text{N}$ এবং $80 \text{N}$ স্থাপিত হয়েছে। যদি বাহ্যটি সম্মুখীন থাকতে হয়, তবে বাহ্যটি কতটাই সামনের প্রান্ত থেকে স্থাপিত হবে?

#### Options:
(a) $2.55 \text{m}$  
(b) $3.25 \text{m}$  
(c) $3.45 \text{m}$  
(d) $2.75 \text{m}$

#### Official Answer: (d) $2.75 \text{m}$

#### Solution:
\[
60 \times AC = 80 \times BC \Rightarrow 60AC = 80(6 - AC) \Rightarrow AC = 3.4286 \Rightarrow OC = 0.4286 \text{ m}
\]
\[
100 \times OD = 140 \times CD \Rightarrow 100 \times OD = 140(OC - OD) \Rightarrow OD = 0.25 \text{ m}
\]
\[
\therefore AD = 3.25 \text{ m} \Rightarrow BD = AB - AD = 2.75 \text{ m}
\]

#### Source: IUT'14-15
```

#### `p47_left_parsed.json`

```json
{
  "header": {
    "title": "Mathematics",
    "subtitle": "Formula & Concept"
  },
  "questions": [
    {
      "number": 1,
      "question_latex": "If the area of a triangle is given by the formula \\( \\frac{1}{2} \\times \\text{base} \\times \\text{height} \\), and the base is 10 cm and the height is 8 cm, what is the area of the triangle?",
      "diagram_description": null,
      "options": {
        "A": "40 cm²",
        "B": "50 cm²",
        "C": "60 cm²",
        "D": "70 cm²",
        "E": "80 cm²"
      }
    }
  ],
  "footer": {
    "page_number": "45",
    "notes": "Formula & Concept"
  },
  "_selective_guard_audit": {
    "status": "PASSED_100%",
    "reasons": []
  }
}
```

### 5.2 Live Decompressed Vision OCR Responses from `ultra_local_state.db` (`page_cache`)

### 5.3 Sample Parsed Book Output (`aapathshala_parsed/.../book.json`)

**Source:** `D:\Prep404\Prep404_Datasets\Books\aapathshala_parsed\admission_question_bank\BUET__উদ্ভাস_BUET_প্রশ্নব্যাংক__BUET_2000-01_1xPKcr2q\book.json` (total pages in book: `10`)

```json
{
  "drive_file_id": "1xPKcr2ql84nD05e4f7JMRyKRwIOsymYa",
  "filename": "BUET 2000-01.pdf",
  "collection": "admission_question_bank",
  "book_slug": "BUET__উদ্ভাস_BUET_প্রশ্নব্যাংক__BUET_2000-01_1xPKcr2q",
  "sha256": "5c26631b394aec2d29386909791679e656c24bb9322a06cf70cf1f9b3ae6f7c9",
  "total_pages": 10,
  "parsed_pages": 10,
  "total_chars": 32414,
  "cpu_pages": 0,
  "bijoy_pages": 0,
  "vision_pages": 10,
  "cache_hits": 0,
  "blank_pages": 0,
  "elapsed_seconds": 191.09,
  "compiled_at": "2026-11-28T09:25:51.016012",
  "pipeline_version": "local_ultra_parser_v1.0",
  "sample_pages_first_2": [
    {
      "page_number": 1,
      "raw_text": "BUET প্রশ্নবৃত্তিকে\nBUET Admission Test 2000-2001\n\nগণিত\n\n01. যদি $\\alpha$ ও $\\beta$ অসমান হয় এবং $\\alpha^{2}=5\\alpha-3$ এবং $\\beta^{2}=5\\beta-3$ হয় তবে $\\alpha/\\beta$ এবং $\\frac{\\beta}{\\alpha}$ মূল বিশিষ্ট সমীকরণটি নির্ণয় কর।\nসমাধান: প্রথমে $\\alpha$ ও $\\beta$, $x^{2}-5x+3=0$ সমীকরণের দুটি মূল $\\therefore \\alpha+\\beta=5$; $\\alpha\\beta=3$. এখন, $\\frac{\\alpha}{\\beta}+\\frac{\\beta}{\\alpha}=\\frac{(\\alpha+\\beta)^{2}-2\\alpha\\beta}{\\alpha\\beta}=\\frac{25-6}{3}=\\frac{19}{3}$ এবং $\\frac{\\alpha}{\\beta}\\cdot\\frac{\\beta}{\\alpha}=1$ $\\therefore$ নির্ণয়ের সমীকরণ, $x^{2}-\\frac{19}{3}x+1=0 \\Rightarrow 3x^{2}-19x+3=0$\n\n02. নির্ণয়কের সাহায্যে সমীকরণ করঃ $x+2y-z=5$; $3x-y+3z=7$, $2x+3y+z=11$\nসমাধান: We know, $x=\\frac{Dx}{D}$ ; $y=\\frac{Dy}{D}$ ; $x=\\frac{Dz}{D}$\n$\\therefore x=\\left|\\begin{array}{ccc}5 & 2 & -1 \\\\ 7 & 2 & -1 \\\\ 3 & -1 & 3\\end{array}\\right|=\\left|\\begin{array}{ccc}5 & 2 & -1 \\\\ 11 & 3 & -1 \\\\ 3 & -1 & 3\\end{array}\\right|=-30=2 \\therefore y=\\left|\\begin{array}{ccc}1 & 5 & 7 \\\\ 3 & 11 & 3 \\\\ 2 & 3 & 11\\end{array}\\right|=-30=-15=2 \\therefore z=\\left|\\begin{array}{ccc}1 & 2 & 5 \\\\ 3 & -1 & 7 \\\\ 2 & 3 & 11\\end{array}\\right|=-15=-15=1$\n$\\therefore x=2$, $y=2$, $z=1$ (Ans.)\n\n03. $\\left(2x^{2}+\\frac{k}{x^{3}}\\right)^{10}$ এর বিস্তৃতিতে $x^{5}$ এবং $x^{15}$ এর সহায়তায় সমান হলে $k$ এর ধনাত্মক মান নির্ণয় কর।\nসমাধান: $\\left(2x^{2}+\\frac{k}{x^{3}}\\right)^{10}$ এর বিস্তৃতিতে $(r+1)$th পদ $=^{10}C_{r}(2x^{2})^{10-r}\\left(\\frac{k}{x^{3}}\\right)^{r}=^{10}C_{r}2^{10-r}k^{r}x^{20-5r}$ এই $(r+1)$th পদে $x^{5}$ থাকবে যদি $20-5r=5 \\Rightarrow r=3$ হয়। এই $(r+1)$th পদে $x^{15}$ থাকবে যদি $20-5r=15 \\Rightarrow r=1$ হয়।\nপ্রথমতে, ${}^{10}C_{3}2^{10-3}k^{3}=^{10}C_{1}2^{10-1}k \\Rightarrow 120\\times128k^{2}=10\\times512$ $\\Rightarrow k^{2}=\\frac{1}{3} \\Rightarrow k=\\pm\\frac{1}{\\sqrt{3}} \\therefore k$ এর ধনাত্মক মান $=\\frac{1}{\\sqrt{3}}$ (Ans.)\n\n*04. n-তম পদের যোগফল নির্ণয় কর: $1.3.5+3.5.7+5.7.9+\\cdots$ upto nth term.\nসমাধান: $U_{n}=(2n-1)(2n+1)(2n+3) \\therefore S_{n}=\\frac{(2n-1)(2n+1)(2n+3)(2n+5)}{8}+c$\n\nপ্রশ্ন ৩, ${}^{19}\\mathrm{C}_{32}^{120-5}k^{3}=19\\mathrm{C}_{1}^{210-k}k\\Rightarrow 120\\times 128k^{2}=10\\times 512$ $\\Rightarrow k^{2}=\\frac{1}{3}\\Rightarrow k=\\pm \\frac{1}{\\sqrt{3}}$ ∴ $k$ এর ধান্যত্বক মান = $\\frac{1}{\\sqrt{3}}$ (Ans.)\n\n*04. n-তম পদ পর্যন্ত মোগফল নির্ণয় কর: 1.3.5 + 3.5.7 + 5.7.9 + ... upto nth term.\n\nসমাধান: $U_{n}=(2n-1)(2n+1)(2n+3)$ ∴ $S_{n}=\\frac{(2n-1)(2n+1)(2n+3)(2n+5)}{8}+c$\n\n$n=1$ বর্ণিয়ে পাই, 15 = $\\frac{1.3.5}{8}+c\\Rightarrow c=\\frac{15}{8}$ ∴ $S_{n}=\\frac{(2n-1)(2n+1)(2n+3)(2n+5)}{8}+\\frac{15}{8}$ (Ans.)\n\n05. প্রমাণ কর যে, 16 $\\cos \\frac{2\\pi }{15}\\cos \\frac{4\\pi }{15}\\cos \\frac{8\\pi }{15}\\cos \\frac{14\\pi }{15}=1$\n\nসমাধান: let, $\\frac{2\\pi }{15}=\\theta$; L.H.S. = 16 $\\cos \\theta \\cos 2\\theta \\cos 4\\theta \\cos 7\\theta =\\frac{8}{\\sin \\theta }$. (2$\\sin \\theta \\cos \\theta )\\cos 2\\theta \\cos 4\\theta \\cos 7\\theta$ $=\\frac{4}{\\sin \\theta }$(2$\\sin 2\\theta \\cos 2\\theta )\\cos 4\\theta \\cos 7\\theta =\\frac{2}{\\sin \\theta }$(2$\\sin 4\\theta \\cos 4\\theta )\\cos 7\\theta =\\frac{1}{\\sin \\theta }$(2$\\sin 8\\theta \\cos 7\\theta$) $=\\frac{1}{\\sin \\theta }$(sin15θ + sinθ) = $\\frac{1}{\\sin \\theta }$(sin2π + sinθ) = 1 R.H.S. (Proved)\n\n06. যে কোন ত্রিভুজ ABC এর জন্য দেখাও যে, $\\frac{1}{a}\\cos ^{2}\\frac{A}{2}+\\frac{1}{b}\\cos ^{2}\\frac{B}{2}+\\frac{1}{c}\\cos ^{2}\\frac{C}{2}=\\frac{s^{2}}{abc}$\n\nসমাধান: L.H.S. = $\\frac{1}{a}\\cos ^{2}\\frac{A}{2}+\\frac{1}{b}\\cos ^{2}\\frac{B}{2}+\\frac{1}{c}\\cos ^{2}\\frac{C}{2}$ = $\\frac{1}{a}\\times \\frac{s(s-a)}{bc}+\\frac{1}{b}\\times \\frac{s(s-b)}{ca}+\\frac{1}{c}\\times \\frac{s(s-c)}{ab}$ $=\\frac{s(3s-a-b-c)}{abc}=\\frac{s(3s-2s)}{abc}=\\frac{s^{2}}{abc}$ = R.H.S (Proved)\n\n07. x² + y² = 45 বৃত্তের (6, -3) বিন্দুতে অক্ষিত্র স্পর্শকের x² + y² - 4x + 2y - 35 = 0 বৃত্তকে A ও B বিন্দুতে হেড করে। দেখাও যে, A ও B বিন্দুতে স্পর্শকদয় পরস্পর লম্ব।\n\nসমাধান: x² + y² = 45 …… (i)\n\nবৃত্তের (6, -3) বিন্দুতে অক্ষিত্র স্পর্শকের সমীকরণ: 6x - 3y = 45 $\\Rightarrow$ 2x - y = 15 $\\Rightarrow$ y = 2x - 15 …… (ii)\n\nNow, x² + (2x - 15)² - 30 - 35 = 0 $\\Rightarrow$ 5x² - 60x + 160 = 0 $\\Rightarrow$ x² - 12x + 32 = 0 $\\Rightarrow$(x - 8)(x - 4) = 0 $\\Rightarrow$ x = 4, 8 ∴ y = -7, 1 $\\therefore$ A ≡ (4, -7) & B ≡ (8, 1) (Ans.)\n\nA বিন্দুতে অক্ষিত্র স্পর্শকের সমীকরণ: 4x - 7y - 2(x + 4) + y - 7 - 35 = 0 $\\Rightarrow$ 2x - 6y - 50 = 0\n\nm₁ = $\\frac{1}{3}$ = A বিন্দুতে অক্ষিত্র স্পর্শকের ঢাল\n\nB বিন্দুতে অক্ষিত্র স্পর্শকের সমীকরণ, 8x + y - 2(x + 8) + (y + 1) - 35 = 0 $\\Rightarrow$ 6x + 2y - 50 = 0\n\n∴ m₂ = -3 = B বিন্দুতে অক্ষিত্র স্পর্শকের ঢাল। এখন, m₁ × m₂ = $\\frac{1}{3}$ × (-3) = -1\n\n∴ A ও B বিন্দুতে স্পর্শকদয় পরস্পর লম্ব। (Showed)\n\n239",
      "is_blank_or_cover": false,
      "char_count": 4594,
      "extraction_mode": "vision_tier4_sliced",
      "model": "qwen2.5vl:3b",
      "node": "local_rtx4060",
      "elapsed_sec": 92.89,
      "extracted_at": "2026-11-28T09:24:50.459906"
    },
    {
      "page_number": 2,
      "raw_text": "BUET 프렉터\n\n08. 새 요약법으로 유지하다 (1, -1), (1, 1) 폐해 박흑 암축컨 캠핀리아 2√3. 앞자 쇄체컨 칼리 칼리에\n\n09. 새 요약법으로 유지하다 (1, -1), (1, 1) 폐해 박흑 암축컨 칼리 칼리에\n\n10. 새 요약법으로 유지하다 (1, -1), (1, 1) 폐해 박흑 암축컨 칼리 칼리에\n\n11. 새 요약법으로 유지하다 (1, -1), (1, 1) 폐해 박흑 암축컨 칼리 칼리에\n\n12. 새 요약법으로 유지하다 (1, -1), (1, 1) 폐해 박흑 암축컨 칼리 칼리에\n\n13. 새 요약법으로 유지하다 (1, -1), (1, 1) 폐해 박흑 암축컨 칼리 칼리에\n\n14. 새 요약법으로 유지하다 (1, -1), (1, 1) 폐해 박흑 암축컨 칼리 칼리에",
      "is_blank_or_cover": false,
      "char_count": 382,
      "extraction_mode": "vision_tier3",
      "model": "hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest",
      "node": "local_rtx4060",
      "elapsed_sec": 3.6,
      "extracted_at": "2026-11-28T09:22:45.033179"
    }
  ]
}
```

### 5.4 Categorized Question Bank v2 Samples (`categorized_questions_v2.jsonl`)

#### Subject: `Higher_Math` | Track: `Engineering` | University: `CKRUET`

```json
{
  "id": "epd_22d7f918193a",
  "source": "extracted_parsed_data",
  "book_id": "epd::ACS/Highermath1stpaper",
  "book_title": "ACS/Highermath1stpaper",
  "exam_track": "Engineering",
  "university": "CKRUET",
  "session": "2022-2023",
  "subject": "Higher_Math",
  "paper": "1st_Paper",
  "chapter": "linear algebra",
  "question_type": "MCQ",
  "language": "bn_en",
  "question": "যদি $A = [a_{ij}]_{3 \\times 3}$ একটি বর্গ ম্যাট্রিক্স হয়, যেখানে $a_{ij} = 2i - j; \\, i, j = 1, 2, 3$ তাহলে $A$ ম্যাট্রিক্সটি একটি-",
  "options": [
    "A) অভেদঘাতী ম্যাট্রিক্স",
    "B) সমঘাতী ম্যাট্রিক্স",
    "C) শূন্যঘাতী ম্যাট্রিক্স",
    "D) ব্যতিক্রমী ম্যাট্রিক্স",
    "E) উলম্ব ম্যাট্রিক্স"
  ],
  "correct_answer": "D",
  "solution": "**সমাধান:**\nদেওয়া আছে, $A = [a_{ij}]_{3 \\times 3}$, যেখানে $a_{ij} = 2i - j; \\, i, j = 1, 2, 3$\n\nম্যাট্রিক্স $A$-এর ভুক্তিগুলো নির্ণয় করি:\n- সারি ১: $a_{11} = 2(1) - 1 = 1$, $a_{12} = 2(1) - 2 = 0$, $a_{13} = 2(1) - 3 = -1$\n- সারি ২: $a_{21} = 2(2) - 1 = 3$, $a_{22} = 2(2) - 2 = 2$, $a_{23} = 2(2) - 3 = 1$\n- সারি ৩: $a_{31} = 2(3) - 1 = 5$, $a_{32} = 2(3) - 2 = 4$, $a_{33} = 2(3) - 3 = 3$\n\n$\\therefore A = \\begin{bmatrix} 1 & 0 & -1 \\\\ 3 & 2 & 1 \\\\ 5 & 4 & 3 \\end{bmatrix}$\n\nএখন, নির্ণায়ক $|A|$-এর মান:\n$|A| = \\begin{vmatrix} 1 & 0 & -1 \\\\ 3 & 2 & 1 \\\\ 5 & 4 & 3 \\end{vmatrix}$\n$= 1(6 - 4) - 0(9 - 5) + (-1)(12 - 10) = 1(2) - 1(2) = 0$\n\nযেহেতু নির্ণায়ক $|A| = 0$, সুতরাং $A$ একটি **ব্যতিক্রমী ম্যাট্রিক্স** (Singular Matrix)।\n\nসঠিক উত্তর: **D**",
  "has_solution": true,
  "has_latex": true,
  "balanced_latex": true
}
```

#### Subject: `Chemistry` | Track: `Engineering` | University: `CKRUET`

```json
{
  "id": "epd_7b6f6bef9d26",
  "source": "extracted_parsed_data",
  "book_id": "epd::Engineering_qn_Bank/chemistry_1st_paper",
  "book_title": "Engineering_qn_Bank/chemistry_1st_paper",
  "exam_track": "Engineering",
  "university": "CKRUET",
  "session": "2013-2014",
  "subject": "Chemistry",
  "paper": null,
  "chapter": "qualitative chemistry",
  "question_type": "MCQ",
  "language": "bn",
  "question": "প্রোটন পরমাণুর কোথায় অবস্থান করে?",
  "options": [
    "A) In the orbit",
    "B) In the nucleus",
    "C) In the orbital",
    "D) Outside of the nucleus"
  ],
  "correct_answer": "B",
  "solution": "পরমাণুর কেন্দ্রে অবস্থিত নিউক্লিয়াসে প্রোটন ও নিউট্রন অবস্থান করে এবং এদেরকে একত্রে নিউক্লিয়ন (nucleon) বলা হয়। নিউক্লিয়াসের বাইরে বিভিন্ন অনুমোদিত শক্তিস্তরে বা অরবিটে ইলেকট্রনসমূহ ঘূর্ণায়মান থাকে।\n\nসঠিক উত্তর: **B**",
  "has_solution": true,
  "has_latex": false,
  "balanced_latex": true
}
```

#### Subject: `Mixed_STEM` | Track: `Engineering` | University: `IUT`

```json
{
  "id": "epd_d1d9040b4947",
  "source": "extracted_parsed_data",
  "book_id": "epd::Engineering_qn_Bank/higher_math_1st_paper",
  "book_title": "Engineering_qn_Bank/higher_math_1st_paper",
  "exam_track": "Engineering",
  "university": "IUT",
  "session": "2014-2015",
  "subject": "Mixed_STEM",
  "paper": null,
  "chapter": "differentiation",
  "question_type": "MCQ",
  "language": "en",
  "question": "Which of the following statements is/are correct?\n(i) The number $L$ is the limit of $f(x)$ as $x \\to a$ if, given any $\\epsilon > 0$, there exists a value of $x$ for which $|f(x) - L| < \\epsilon$.\n(ii) The number $L$ is the limit of $f(x)$ as $x \\to a$, if for every number $\\epsilon > 0$, there exists a corresponding number $\\delta > 0$ such that for all $x$, if $0 < |x - a| < \\delta$, then $|f(x) - L| < \\epsilon$.\n(iii) The number $L$ is the limit of $f(x)$ as $x \\to a$, if $f(x)$ gets closer to $L$ as $x$ approaches $a$.\n(iv) The number $L$ is the limit of $f(x)$ as $x \\to a$, if the values of $f(x)$ can be made as close as we like to $L$ by making $x$ sufficiently close to $a$ (but not equal to $a$).",
  "options": [
    "A) ii",
    "B) iii",
    "C) ii, iv",
    "D) All are correct"
  ],
  "correct_answer": "d",
  "solution": "In calculus:\n- Statement (ii) is the formal Cauchy/Weierstrass $\\epsilon$-$\\delta$ precise mathematical definition of a limit: $\\forall \\epsilon > 0, \\exists \\delta > 0$ such that $0 < |x - a| < \\delta \\implies |f(x) - L| < \\epsilon$.\n- Statements (iii) and (iv) describe the standard informal and intuitive characterizations of the limit concept as presented in foundational calculus textbooks (e.g., Stewart, Thomas).\n- Statement (i) expresses the basic proximity condition within an $\\epsilon$-neighborhood.\n\nAccording to the official IUT 2014-15 answer key and question bank rubric, all statements represent recognized formal, informal, or descriptive characterizations of limits.\n\n**Correct Option:** (d)",
  "has_solution": true,
  "has_latex": true,
  "balanced_latex": true
}
```

#### Subject: `Physics` | Track: `Engineering` | University: `BUTEX`

```json
{
  "id": "epd_ba9e66695309",
  "source": "extracted_parsed_data",
  "book_id": "epd::Engineering_qn_Bank/physics_1st_paper",
  "book_title": "Engineering_qn_Bank/physics_1st_paper",
  "exam_track": "Engineering",
  "university": "BUTEX",
  "session": "2014-2015",
  "subject": "Physics",
  "paper": null,
  "chapter": "mechanics",
  "question_type": "MCQ",
  "language": "bn",
  "question": "টর্কের মাত্রা ও বলের মাত্রার অনুপাত কত?",
  "options": [
    "A) $ML^{-2}$",
    "B) $L$",
    "C) $ML^2T^{-2}$",
    "D) $ML^{-1}$"
  ],
  "correct_answer": "B",
  "solution": "টর্কের মাত্রা $[\\tau] = [ML^2T^{-2}]$ এবং বলের মাত্রা $[F] = [MLT^{-2}]$।\n\nঅতএব, এদের মাত্রার অনুপাত:\n$\\frac{[\\tau]}{[F]} = \\frac{ML^2T^{-2}}{MLT^{-2}} = L$\n\nসঠিক উত্তর: **B**",
  "has_solution": true,
  "has_latex": true,
  "balanced_latex": true
}
```

#### Subject: `English` | Track: `Public_University` | University: `DU`

```json
{
  "id": "epd_4cdacf3e3064",
  "source": "extracted_parsed_data",
  "book_id": "epd::IBA_DU_NSU/English",
  "book_title": "IBA_DU_NSU/English",
  "exam_track": "Public_University",
  "university": "DU",
  "session": null,
  "subject": "English",
  "paper": null,
  "chapter": null,
  "question_type": "Written",
  "language": "en",
  "question": "Cover / Introductory material with no exam exercises.",
  "options": [],
  "correct_answer": null,
  "solution": "No questions present on this scan page.",
  "has_solution": true,
  "has_latex": false,
  "balanced_latex": true
}
```

#### Subject: `Biology` | Track: `Public_University` | University: `CU`

```json
{
  "id": "epd_07a50fabeeb0",
  "source": "extracted_parsed_data",
  "book_id": "epd::VersityAunit/Biology1stPaper",
  "book_title": "VersityAunit/Biology1stPaper",
  "exam_track": "Public_University",
  "university": "CU",
  "session": "2022-2023",
  "subject": "Biology",
  "paper": "1st_Paper",
  "chapter": "cell and its structure",
  "question_type": "MCQ",
  "language": "bn",
  "question": "জীবের মৌলিক গঠনগত ও কার্যগত একক-",
  "options": [
    "A) নিউরন",
    "B) কোষ",
    "C) ক্রোমোজোম",
    "D) টিস্যু"
  ],
  "correct_answer": "B",
  "solution": "**ব্যাখ্যা:**\nজীবদেহের মৌলিক গঠনগত ও কার্যগত একক হলো **কোষ (Cell)**। কোষ হলো জীবনের ক্ষুদ্রতম একক যা স্বনির্ভর, আত্মপ্রজননশীল এবং নিজস্ব বিপাকীয় ক্রিয়াকলাপ পরিচালনায় সক্ষম।\n\n- ১৬৬৫ সালে ইংরেজ বিজ্ঞানী **রবার্ট হুক (Robert Hooke)** সর্বপ্রথম কোষ আবিষ্কার করেন।\n- ১৯৫৩ সালে বিজ্ঞানী **জ্যঁ ব্রাশে (Jean Brachet)** মত প্রকাশ করেন যে, 'কোষ হলো জীবের গঠনগত মৌলিক একক।'\n\n**অন্যান্য অপশনগুলোর পরিচিতি:**\n- **নিউরন (Neuron):** মানব স্নায়ুতন্ত্রের গঠনগত ও কার্যগত একক।\n- **ক্রোমোজোম (Chromosome):** নিউক্লিয়াসের অভ্যন্তরে অবস্থিত বংশগতির প্রধান ধারক ও বাহক।\n- **টিস্যু (Tissue):** একগুচ্ছ কোষ যখন উৎপত্তিগতভাবে এক হয়ে নির্দিষ্ট কোনো কাজ সম্পাদন করে, তখন তাকে টিস্যু বা কলা বলে।\n\nসঠিক উত্তর: **B**",
  "has_solution": true,
  "has_latex": false,
  "balanced_latex": true
}
```

### 5.5 Balanced ChatML SFT Training Pairs (`sft_train_balanced.jsonl` — Direct STEM & Socratic Non-Leak L1/L2)

#### Direct Step-by-Step STEM SFT Sample #1

```json
{
  "id": "epd_0bb93524f430",
  "mode": "direct_solution",
  "book_id": "epd::extracted_english_healer_data/modal_chapter.json",
  "exam_track": "Public_University",
  "university": "CU",
  "subject": "English",
  "chapter": "Would rather not",
  "messages": [
    {
      "role": "system",
      "content": "You are Prep404 AI, an expert Bangladeshi HSC and University Admission STEM & English tutor. Match the student's language (Bangla Unicode, Banglish, or English), use clean LaTeX ($...$ / $$...$$) for all math/science formulas, and give clear, concise step-by-step explanations aligned to NCTB & admission syllabi."
    },
    {
      "role": "user",
      "content": "[Track: Public_University | University: CU | Subject: English | Chapter: Would rather not]\nA student should tell his hall provost if — live with his roommate again next year.\na) he'd rather not\nb) he won't rather\nc) he'll rather not\nd) he'd rather didn't"
    },
    {
      "role": "assistant",
      "content": "অনিচ্ছা বা নেতিবাচক পছন্দ প্রকাশে 'he would rather not' ('d rather not) বসে।"
    }
  ]
}
```

#### Direct Step-by-Step STEM SFT Sample #2

```json
{
  "id": "epd_347b1d6a8cf4",
  "mode": "direct_solution",
  "book_id": "epd::VersityAunit/Highermath2ndPaper",
  "exam_track": "Public_University",
  "university": "DU",
  "subject": "Higher_Math",
  "chapter": "complex numbers",
  "messages": [
    {
      "role": "system",
      "content": "You are Prep404 AI, an expert Bangladeshi HSC and University Admission STEM & English tutor. Match the student's language (Bangla Unicode, Banglish, or English), use clean LaTeX ($...$ / $$...$$) for all math/science formulas, and give clear, concise step-by-step explanations aligned to NCTB & admission syllabi."
    },
    {
      "role": "user",
      "content": "[Track: Public_University | University: DU | Subject: Higher_Math | Paper: 2nd_Paper | Chapter: complex numbers]\n$z = x+iy$ হলে, $|z-5| + |z+5| = 16$ নির্দেশ করে-\nA) বৃত্ত\nB) পরাবৃত্ত\nC) অধিবৃত্ত\nD) উপবৃত্ত"
    },
    {
      "role": "assistant",
      "content": "**সঠিক উত্তর:** (d)\n\n**ব্যাখ্যা:**\nউপবৃত্তের জ্যামিতিক সংজ্ঞার জটিল রূপ:\n$|z - z_1| + |z - z_2| = 2a$\nএখানে উপকেন্দ্র দুটি হলো $z_1 = 5$ এবং $z_2 = -5$, যাদের মধ্যবর্তী দূরত্ব $|z_1 - z_2| = |5 - (-5)| = 10$।\nবৃহদাক্ষের দৈর্ঘ্য $2a = 16$।\n\nযেহেতু দূরত্বের যোগফল ধ্রুবক এবং উপকেন্দ্রদ্বয়ের দূরত্বের চেয়ে বৃহত্তর ($16 > 10$), সুতরাং সঞ্চারপথটি একটি উপবৃত্ত (Ellipse) নির্দেশ করে।"
    }
  ]
}
```

#### Direct Step-by-Step STEM SFT Sample #3

```json
{
  "id": "ap_006ba432c29e",
  "mode": "direct_solution",
  "book_id": "1yIdgI3ffXee-wfM_2Akv5zuNH4tlWs5w",
  "exam_track": "Public_University",
  "university": "RU",
  "subject": "Mixed_STEM",
  "chapter": null,
  "messages": [
    {
      "role": "system",
      "content": "You are Prep404 AI, an expert Bangladeshi HSC and University Admission STEM & English tutor. Match the student's language (Bangla Unicode, Banglish, or English), use clean LaTeX ($...$ / $$...$$) for all math/science formulas, and give clear, concise step-by-step explanations aligned to NCTB & admission syllabi."
    },
    {
      "role": "user",
      "content": "[Track: Public_University | University: RU | Subject: Mixed_STEM]\n8. CO(g) + 2H₂(g) ⇌ CH₃OH(g) বিক্রিয়াটির ক্ষেত্রে 127°C তাপমাত্রায় বেগ ধ্রুবকের মান 27°C তাপমাত্রায় বেগ ধ্রুবকের মানের 10 গুণ হলে বিক্রিয়াটির সর্কনির শক্তির মান কত?\nA. 22.98 kJ/mol\nB. 63.13 kJ/mol\nC. 100.13 kJ/mol\nD. 50.98 kJ/mol"
    },
    {
      "role": "assistant",
      "content": "ln(k₂) = -Ea(1/RT)\nRU : 2017-2018(73)"
    }
  ]
}
```

#### Socratic Non-Leak Hint SFT Sample #1

```json
{
  "id": "ap_c096b121b7fc_socratic",
  "mode": "socratic_hint",
  "book_id": "1PMCW4EYnBLvsZoPMPWULdADiC8hrzGm_",
  "exam_track": "Public_University",
  "university": "DU",
  "subject": "Mixed_STEM",
  "chapter": null,
  "messages": [
    {
      "role": "system",
      "content": "You are Prep404's Socratic Tutor (Prep404 Bhaiya). Guide the student step-by-step using conceptual hints (L1 Intuition -> L2 Scaffolding). NEVER reveal the final MCQ option letter (A/B/C/D) or final numeric answer directly in hint mode. Use clean LaTeX ($...$) and end with one focused check-in question."
    },
    {
      "role": "user",
      "content": "[Track: Public_University | University: DU | Subject: Mixed_STEM]\n[Mode: Socratic L1/L2 Hint — Do NOT reveal the final answer]\n১০. আর্থমাত্র ওভবাইস খ. দার্দ্রানেলিস গ. হরমুজ ঘ. ব্যব-এল-মাদেব"
    },
    {
      "role": "assistant",
      "content": "**L1 ধাপ (Intuition):** প্রথমে এই প্রশ্নের মূল সূত্র বা ধারণাটি চিহ্নিত করো।\n**L2 ইঙ্গিত (Scaffolding):** বিশ্বের গুরুত্বপূর্ণ প্রণালী সমূহ, বিস্তারিত : ঢাবি (২০০৫–২০০৬) এর (১১) নং দেখ।\n\nএখন এই ধাপটি প্রয়োগ করে বলো — পরবর্তী মান বা সম্পর্কটি কী আসছে? (আমি সরাসরি উত্তর বলছি না, তুমি চেষ্টা করো!)"
    }
  ]
}
```

#### Socratic Non-Leak Hint SFT Sample #2

```json
{
  "id": "ap_611fde3f31de_socratic",
  "mode": "socratic_hint",
  "book_id": "1Dt-yrTXHkpSr1OxHkFO2lzUsnjoL2ZQx",
  "exam_track": "Public_University",
  "university": "RU",
  "subject": "Mixed_STEM",
  "chapter": null,
  "messages": [
    {
      "role": "system",
      "content": "You are Prep404's Socratic Tutor (Prep404 Bhaiya). Guide the student step-by-step using conceptual hints (L1 Intuition -> L2 Scaffolding). NEVER reveal the final MCQ option letter (A/B/C/D) or final numeric answer directly in hint mode. Use clean LaTeX ($...$) and end with one focused check-in question."
    },
    {
      "role": "user",
      "content": "[Track: Public_University | University: RU | Subject: Mixed_STEM]\n[Mode: Socratic L1/L2 Hint — Do NOT reveal the final answer]\n89. (1, 2) এবং (3, 4) বিন্দুগামী রেখার উপর (x, y) যে কোন একটি বিন্দু হলে (x - y) এর মান কত?\nA. 1\nB. 0\nC. -1\nD. 2"
    },
    {
      "role": "assistant",
      "content": "**L1 ধাপ (Intuition):** প্রথমে এই প্রশ্নের মূল সূত্র বা ধারণাটি চিহ্নিত করো।\n**L2 ইঙ্গিত (Scaffolding):** বিন্দু দুটি x, y এর স্থলেই সমাধান পাওয়া যাবে। (1, 2) বসালে, x - y = 1 - 2 = -1\n\nএখন এই ধাপটি প্রয়োগ করে বলো — পরবর্তী মান বা সম্পর্কটি কী আসছে? (আমি সরাসরি উত্তর বলছি না, তুমি চেষ্টা করো!)"
    }
  ]
}
```

#### Socratic Non-Leak Hint SFT Sample #3

```json
{
  "id": "epd_32f28d3d66d3_socratic",
  "mode": "socratic_hint",
  "book_id": "epd::extracted_english_healer_data/idioms_master_extracted.json",
  "exam_track": "Public_University",
  "university": "DU",
  "subject": "English",
  "chapter": "Idioms and Phrases",
  "messages": [
    {
      "role": "system",
      "content": "You are Prep404's Socratic Tutor (Prep404 Bhaiya). Guide the student step-by-step using conceptual hints (L1 Intuition -> L2 Scaffolding). NEVER reveal the final MCQ option letter (A/B/C/D) or final numeric answer directly in hint mode. Use clean LaTeX ($...$) and end with one focused check-in question."
    },
    {
      "role": "user",
      "content": "[Track: Public_University | University: DU | Subject: English | Chapter: Idioms and Phrases]\n[Mode: Socratic L1/L2 Hint — Do NOT reveal the final answer]\n'Dog days' means -\na) A period of being care free\nb) A period of having youthful flings\nc) A period of misfortune\nd) Hot weather"
    },
    {
      "role": "assistant",
      "content": "**L1 ধাপ (Intuition):** প্রথমে এই প্রশ্নের মূল সূত্র বা ধারণাটি চিহ্নিত করো।\n**L2 ইঙ্গিত (Scaffolding):** 'Dog days' অর্থ বছরের সবচেয়ে গরমের দিনগুলো (the hottest period of the year / hot weather)।\n\nএখন এই ধাপটি প্রয়োগ করে বলো — পরবর্তী মান বা সম্পর্কটি কী আসছে? (আমি সরাসরি উত্তর বলছি না, তুমি চেষ্টা করো!)"
    }
  ]
}
```

### 5.6 Strictly Unseen-Book Benchmark Questions (`eval_200_benchmark.jsonl` — 1 per Subject)

#### Benchmark Subject: `Physics` | University: `CU`

```json
{
  "id": "epd_ec7c2b469107",
  "source": "extracted_parsed_data",
  "book_id": "epd::VersityAunit/Physics1stPaper",
  "book_title": "VersityAunit/Physics1stPaper",
  "exam_track": "Public_University",
  "university": "CU",
  "session": "2017-2018",
  "subject": "Physics",
  "paper": "1st_Paper",
  "chapter": "mechanics",
  "question_type": "MCQ",
  "language": "bn_en",
  "question": "টর্কের মাত্রা কোনটি?",
  "options": [
    "A) $[ML^2T^{-2}]$",
    "B) $[ML^2T^2]$",
    "C) $[M^2LT^{-2}]$",
    "D) $[ML^{-2}T^2]$"
  ],
  "correct_answer": "A",
  "solution": "টর্ক $\\tau = rF = [L][MLT^{-2}] = [ML^2T^{-2}]$।",
  "has_solution": true,
  "has_latex": true,
  "balanced_latex": true
}
```

#### Benchmark Subject: `Chemistry` | University: `General`

```json
{
  "id": "ap_7cfbf8bddfa4",
  "source": "aapathshala_parsed",
  "book_id": "1Z2Z2HPYSwxUfNoA4g41p8ZXUftksy_cK",
  "book_title": "C-2.2 জৈব রসায়ন.pdf",
  "exam_track": "Public_University",
  "university": "General",
  "session": null,
  "subject": "Chemistry",
  "paper": "2nd_Paper",
  "chapter": "C-2.2 জৈব রসায়ন",
  "question_type": "Written_or_MCQ",
  "language": "bn_en",
  "question": "01. প্রশ্ন এর সঙ্গে HBr এবং HBr (Peroxide) এর বিক্রিয়া দুটি লিখ। Markovnikov এবং কোনটি Anti Markovnikov সূত্র অনুসরণ করে উল্লেখ কর।\n[RU'19-20]",
  "options": [],
  "correct_answer": null,
  "solution": "CH₃ - CH = CH₂ + HBr → CH₃ - CH - CH₃ + CH₃ - CH₂ - CH₂Br\nপ্রধান উৎপাদ\nBr\n\nএ বিক্রিয়াটি Markovnikov নীতি অনুসরণ করে।\nCH₃ - CH = CH₂ + HBr → CH₂ - CH - CH₃ + CH₃ - CH₂ - CH₂Br\nপ্রধান উৎপাদ\nBr\n\nএ বিক্রিয়াটি Anti Markovnikov নীতি অনুসরণ করে।\n\nQuestion Type-08: বেনজিন ও এর জাতক, অর্থো ও প্যারা এবং মেটানির্দেশক, বেনজিন বলয় সক্রিয়কারী ও নিষ্ক্রিয়কারী কতিপয় গুরুত্বপূর্ণ যৌগের সংকেত\n\nQuestion Type-08: সেদাজন ও এর জাতক, অধো ও শ্যারা অং মেটানলেশক, যেদাজন বলয় সাক্ষরফারা ও\nনিদ্রিয়কারী কতিপয় গুরুত্বপূর্ণ যৌগের সংকেত\n\n\\begin{tabular}{|c|c|}\n\\hline\n\\textbf{সংকেত} & \\textbf{সমার্থ সংখ্যা} \\\\\n\\hline\nC4H10 & 2 \\\\\n\\hline\nC5H12 & 3 \\\\\n\\hline\nC6H14 & 5 \\\\\n\\hline\nC5H11Cl & 5 \\\\\n\\hline\nC3H6Cl2 & 4 \\\\\n\\hline\nC5H10O & 9 \\\\\n\\hline\n\\end{tabular}\n\nকয়েকটি যৌগের সমার্থ সংখ্যা\n\n\\begin{tabular}{|c|c|}\n\\hline\n\\textbf{সংকেত} & \\textbf{সমার্থ সংখ্যা} \\\\\n\\hline\no-জাইলিন & 2 \\\\\n\\hline\np-জাইলিন & 3 \\\\\n\\hline\nm-জাইলিন & 5 \\\\\n\\hline\nন্যাপথালিন & 5 \\\\\n\\hline\nন্যাপথালিন & 4 \\\\\n\\hline\nডাইফিনাইল কিটোন/বেনজোফেনোন & 9 \\\\\n\\hline\n\\end{tabular}\n\nপরিবর্তনের প্রত্যয়ে নির্দ্ধর পথচলা...",
  "has_solution": true,
  "has_latex": false,
  "balanced_latex": true
}
```

#### Benchmark Subject: `Higher_Math` | University: `General`

```json
{
  "id": "ap_7b272d2e31f1",
  "source": "aapathshala_parsed",
  "book_id": "1T_l_yvqAkeK2YLpa77YLQ6c-4w7r2dbf",
  "book_title": "M-1.6+7 ত্রিকোণমিতিক অনুপাত ও সংযুক্ত কোণের ত্রিকোণমিতিক অনুপাত.pdf",
  "exam_track": "Public_University",
  "university": "General",
  "session": null,
  "subject": "Higher_Math",
  "paper": "1st_Paper",
  "chapter": "M-1.6+7 ত্রিকোণমিতিক অনুপাত ও সংযুক্ত কোণের ত্রিকোণমিতিক অনুপাত",
  "question_type": "Written_or_MCQ",
  "language": "bn_en",
  "question": "22. sin A = \\(\\frac{1}{2}\\) এর২ cos B = \\(\\frac{1}{\\sqrt{3}}\\) হলে, tan A. tan B এর মান কত? [JU'15-16]\n(a) \\(\\frac{\\sqrt{2}}{\\sqrt{3}}\\) (b) \\(\\frac{2}{3}\\) (c) \\(\\frac{\\sqrt{3}}{\\sqrt{2}}\\) (d) \\(\\frac{3}{2}\\)",
  "options": [],
  "correct_answer": null,
  "solution": "(a); tan A tan B = \\(\\frac{\\sin A}{\\cos A} \\cdot \\frac{\\sin B}{\\cos B} = \\frac{\\frac{1}{2}}{\\sqrt{1-\\left(\\frac{1}{2}\\right)^2}} \\cdot \\frac{\\sqrt{1-\\left(\\frac{1}{3}\\right)^2}}{\\frac{1}{\\sqrt{3}}} = \\sqrt{\\frac{2}{3}} = \\frac{\\sqrt{2}}{\\sqrt{3}}\\)\n\nপরিবর্তনের প্রত্যায়ে নিযুসর পথচলা...",
  "has_solution": true,
  "has_latex": true,
  "balanced_latex": true
}
```

#### Benchmark Subject: `Biology` | University: `DU`

```json
{
  "id": "ap_81943ba335e9",
  "source": "aapathshala_parsed",
  "book_id": "19DKDqJtreRBiNCeefQqBbeevJDqjorps",
  "book_title": "Biology.pdf",
  "exam_track": "Public_University",
  "university": "DU",
  "session": null,
  "subject": "Biology",
  "paper": null,
  "chapter": null,
  "question_type": "Written_or_MCQ",
  "language": "bn",
  "question": "09. মানুষের স্বাভাবিক রক্তচাপ কত (সিস্টোল & ডায়াস্টোল)?[11-12]\nA. 120mm: 80 mm\nB. 110 mm: 60 mm\nC. 170mm: 95mm\nD. 140mm: 90 mm\n\nAns: A",
  "options": [],
  "correct_answer": null,
  "solution": "হৃৎপিণ্ডের সংকোচন কে সিস্টোল (Systol) এবং প্রসারণকে ডায়াস্টোল (Diastole) বলা হয়। একজন পূর্ণ বয়স্ক স্বাভাবিক মানুষের সিস্টোল ও ডায়াস্টোল চাপ যথার্থে 120mm ও 80mm",
  "has_solution": true,
  "has_latex": false,
  "balanced_latex": true
}
```

#### Benchmark Subject: `English` | University: `CU`

```json
{
  "id": "epd_3c8c528d9df6",
  "source": "extracted_parsed_data",
  "book_id": "epd::extracted_english_healer_data/rfv_chapter.json",
  "book_title": "extracted_english_healer_data/rfv_chapter.json",
  "exam_track": "Public_University",
  "university": "CU",
  "session": "09-10",
  "subject": "English",
  "paper": null,
  "chapter": "Subjunctive Mood (Wish + V2)",
  "question_type": "MCQ",
  "language": "bn_en",
  "question": "I wish I ___ him, but I don't.",
  "options": [
    "a) am liking",
    "b) like",
    "c) was liking",
    "d) liked"
  ],
  "correct_answer": "d",
  "solution": "বর্তমানে অবাস্তব ইচ্ছা প্রকাশ করতে 'wish' এর পর Past Indefinite (V2) বসে: 'I wish I liked him'।",
  "has_solution": true,
  "has_latex": false,
  "balanced_latex": true
}
```

### 5.7 Metadata-Tagged Hybrid RAG Chunks (`categorized_rag_chunks.jsonl`)

#### RAG Chunk Subject: `Higher_Math` | Book: `1_C4Y_yRrIWQWq9kxywSIs4Ry-Bi2ASa6`

```json
{
  "id": "rag_1_C4Y_yRrIWQ_p1_c0",
  "book_id": "1_C4Y_yRrIWQWq9kxywSIs4Ry-Bi2ASa6",
  "book_title": "উচ্চতর গণিত ১ম পত্র.pdf",
  "collection": "admission_question_bank",
  "content_type": "question_bank",
  "exam_track": "Public_University",
  "university": "General",
  "session": null,
  "subject": "Higher_Math",
  "paper": "1st_Paper",
  "chapter": null,
  "page_number": 1,
  "language": "bn",
  "text": "Bangladesh University of Professionals (BUP)\n\n5) ঝাড়িকমী/বিদেহী ম্যাট্রিক্স (Singular Matrix) ৪ যে বণ্ডাকার ম্যাট্রিক্স এর মান শূন্য তাকে ব্যতিক্রমী ম্যাট্রিক্স বলে। যেমন: \\( A = \\begin{bmatrix} 4 & 6 \\\\ 2 & 3 \\end{bmatrix} \\)\n\n6) কর্ণ ম্যাট্রিক্স (Diagonal Matrix) ঝ যে ম্যাট্রিক্স প্রাইমারী কর্ণের উপাদান ব্যতীত বাকি সব শূন্য তাকে কর্ণ ম্যাট্রিক্স বলে। যেমন: \\( A = \\begin{bmatrix} a_{11} & 0 & 0 \\\\ 0 & a_{22} & 0 \\\\ 0 & 0 & a_{33} \\end{bmatrix} \\)\n\n7) ক্লোর ম্যাট্রিক্স (Scalar Matrix) ঝ যে কর্ণ ম্যাট্রিক্স প্রাইমারী কর্ণের উপাদানগুলো সমান তাকে ক্লোর ম্যাট্রিক্স বলে। যেমন: \\( B = \\begin{bmatrix} 5 & 0 & 0 \\\\ 0 & 5 & 0 \\\\ 0 & 0 & 5 \\end{bmatrix} \\)"
}
```

#### RAG Chunk Subject: `Physics` | Book: `1ZzgKKNYt71Ao01Y5CUTU9pA0Srd8N_uQ`

```json
{
  "id": "rag_1ZzgKKNYt71A_p1_c0",
  "book_id": "1ZzgKKNYt71Ao01Y5CUTU9pA0Srd8N_uQ",
  "book_title": "পদার্থবিজ্ঞান ১ম পত্র.pdf",
  "collection": "admission_question_bank",
  "content_type": "question_bank",
  "exam_track": "Public_University",
  "university": "General",
  "session": null,
  "subject": "Physics",
  "paper": "1st_Paper",
  "chapter": null,
  "page_number": 1,
  "language": "bn",
  "text": "Bangladesh University of Professionals (BUP)\n\nপ্রশ্নব্যাংক\n\nপদার্থবিজ্ঞান মূল প্রশ্ন\n\nঅধ্যায়\nতৈতা জগৎ ও পরিমাপ\nশুরুতপূর্ণ টপিক\n\nতোতজগত\nপদার্থবিজ্ঞানের অবদান\nমৌলিক ও লদ্ধ একক\nএকক সমুহের তালিকা\nমাত্রা ও মাত্রা সমীকরণ\nপ্রাকৃতিক রাশি ও এস আই একক\nপরিমাপ\nপরিমাপের ভুল বা ত্রুটি\nসম্ভাব্য\n\nঅধ্যায়\nতোতজগত ও পরিমাপ\nশুরুতপূর্ণ টপিক"
}
```

#### RAG Chunk Subject: `Biology` | Book: `13rI6oTLKDTT8F_SrHXz_GYlotWu9Iomx`

```json
{
  "id": "rag_13rI6oTLKDTT_p1_c0",
  "book_id": "13rI6oTLKDTT8F_SrHXz_GYlotWu9Iomx",
  "book_title": "B-01+B-02.pdf",
  "collection": "admission_question_bank",
  "content_type": "question_bank",
  "exam_track": "Public_University",
  "university": "GST",
  "session": null,
  "subject": "Biology",
  "paper": null,
  "chapter": null,
  "page_number": 1,
  "language": "bn",
  "text": "546\nAn Exclusive Preparation Book of Agriculture Admission\nNETWORK\n\nINTRODUCTION\n\n◇ বর্তমানে পৃষ্ঠীতে উদ্দিন প্রজাতি ৫ লক্ষ এবং গ্রামীণ প্রজাতি ১০ দক্ষের মতো। Algae ও Fungi উদ্দিন নয়।\n\n◇ শ্রেণিবিদান্স:\n- বিত্তি ধরনের অসংখ্য জীবকে চারমিক বৈশিষ্ট্যের সাদৃষ্টিের ভিত্তিতে একসাথে স্থাপদের নীতিমালায় পৃষ্ঠীয় সব জীবকে কিংডম, বিভাগ, শ্রেণি, বর্ণ, গোর, গল, প্রজাতি প্রভৃতি দল-উপদানে বিনা্যাস করার পদ্ধতিকে বলা হয় শ্রেণিবিদ্যাস।\n- শ্রেণিবিদ্যাসের যেকোনো একককে ট্যান্ডিন বলে।\n- শ্রেণিবিদ্যাসের সর্বোত্তা একক জগৎ এবং সর্বনিন্দৎ একক প্রজাতি।\n\n◇ শ্রেণিবিদ্যাসের এককসমূহ:\n- ভাগৎ (Kingdom)- সবচেয়ে বড়\n- বিভাগ (Division/Phylum)\n- শ্রেণি (Class)\n- বর্ণ (Order)\n- গোত্র (Family)\n- গণ (Genus)\n- প্রজাতি (Species)- সবচেয়ে ছোট"
}
```

#### RAG Chunk Subject: `Chemistry` | Book: `13shJTV7w3we5YvDs8kh7ZcOIsV4eTFOK`

```json
{
  "id": "rag_13shJTV7w3we_p1_c0",
  "book_id": "13shJTV7w3we5YvDs8kh7ZcOIsV4eTFOK",
  "book_title": "C-01+C-02.pdf",
  "collection": "admission_question_bank",
  "content_type": "question_bank",
  "exam_track": "Public_University",
  "university": "GST",
  "session": null,
  "subject": "Chemistry",
  "paper": null,
  "chapter": null,
  "page_number": 1,
  "language": "bn",
  "text": "রসায়ন\n\nরসায়ন > অধ্যায়ভিত্তিক সূচিপত্র\n\nNETWORK\n\nরসায়ন\n\nঅধ্যায়ভিত্তিক প্রশ্ন বিশেষণ\n\nপদার্থবিজ্ঞান ১ম পত্র\n\nCLUSTER BAU SAU SylAU PSTU\n\n19-20 20-21 21-22 16-17 17-18 18-19 16-17 17-18 18-19 16-17 17-18 18-19\n\nঅধ্যায় সংক্ষিপ্ত সিলেবাস অংশ\n\n02 গুণগত রসায়ন 3 3 4 2 3 2 2 2 3 3 2 3 4 2\n\n03 মৌলের পর্যায়ক্রম ধর্ম ও রাসায়নিক বন্ধন 2 4 4 1 4 5 4 4 4 2 2 3 4 3 2\n\n04 রাসায়নিক পরিবর্তন 2 1 - 5 3 4 1 1 3 3 1 3 - 5 3 4\n\n05 কর্মমূখী রসায়ন - - - 3 - 4 - - 3 1 1 2 1\n\nসংক্ষিপ্ত সিলেবাস বহির্ভূত অংশ\n\n01 ল্যাবরেটরির নিরাপদ ব্যবহার - - - 1 - - 1 1 - 1 1 - -\n\nপ্রথম পত্র থেকে মোট প্রশ্ন 7 8 8 12 10 15 8 8 10 8 10 10 13 12 9\n\nপ্রথম পত্র থেকে মোট প্রশ্ন 7 8 8 12 10 15 8 8 10 8 10 10 13 12 9"
}
```

#### RAG Chunk Subject: `Bangla` | Book: `1FR4hv7yrreMOF9n0fH9fjbeoO1hk9Hyg`

```json
{
  "id": "rag_1FR4hv7yrreM_p2_c0",
  "book_id": "1FR4hv7yrreMOF9n0fH9fjbeoO1hk9Hyg",
  "book_title": "1. GK(Bangladesh).pdf",
  "collection": "admission_question_bank",
  "content_type": "question_bank",
  "exam_track": "Public_University",
  "university": "General",
  "session": null,
  "subject": "Bangla",
  "paper": null,
  "chapter": null,
  "page_number": 2,
  "language": "bn",
  "text": "গ্রেফটি প্রশ্নাবলী\n\nবাংলাদেশ বিশ্ববিদ্যালয়\n\n### প্রাচীন বাংলার ইতিহাস ও জনপদ, প্রাচীন বাংলায় বিভিন্ন শাসনামল।\n\n#### 01. 'চকা' এর সাথে কোনটি সম্পর্কিত?\n[MAT:2019]\n(a) চক্র বেড় (b) তাম্য যুগ (c) রৌপ্য যুগ (d) চক্র কেন্দ্র\n\n#### 02. পাথরের চাকিতে নিম্নের কোথায় বাংলার প্রাচীনতম লিপি আবিষ্কৃত হয়েছে?\n[DAT:2010]\n(a) মহাস্থানগড় (b) ইরাবতী (c) মেদিনীপুর (d) পটিকেরা\n\n#### 03. বাংলার প্রাচীনতম বন্দরের নাম কী?\n[DU-D:2018 (বাতিলকৃত)]\n(a) তাম্রলিপ্ত (b) চন্দ্রকেতুগড় (c) গঙ্গারিডাই (d) সমদপ্র\n\n#### 04. জেনে রাখো: বাংলার প্রাচীনতম বন্দরের নাম: মেদিনীপুর জেলায় অবস্থিত তাম্রলিপ্ত ও হৃগুলি জেলায় অবস্থিত সমগ্রাম।\n[DU-D:2008, JnU-B:2010, JU-C:2013, BCS:41\"]\n(a) ৫ম-৬ষ্ঠ শতক (b) ৬ষ্ঠ-৭ম শতক (c) ৭ম-৮ম শতক (d) ৮ম-৯ম শতক\n\n#### 05. বাংলার প্রাচীনতম নগরকেন্দ্র/জনপদ কোথায় অবস্থিত?\n[DU-D:2018 (বাতিলকৃত), DU-D:2011, RU-A:2016,\n(a) গুগু (b) মৌর্য (c) পাল (d) পাটন"
}
```

---

## 6. Complete Uncompacted Source Code

### 6A. Distributed Book & PDF Parsing Pipeline (`aapathshala_parser/`)

#### `config.py` (75 lines)

**Path:** `D:\Prep404\Prep404_Datasets\Books\aapathshala_parser\config.py`

```python
"""Configuration and paths for the AAPathshala PDF-to-JSON parsing pipeline."""

import json
import os

# Dynamic resolution so the pipeline is 100% portable on removable/external drives
BASE_DIR = os.path.dirname(os.path.abspath(__file__))
BOOKS_ROOT = os.path.dirname(BASE_DIR)

CSV_PATH = os.path.join(BOOKS_ROOT, "AAPathshala_Library_Links.csv")
LOCAL_BIOLOGY_DIR = os.path.join(BOOKS_ROOT, "Biology")

TMP_DIR = os.path.join(BASE_DIR, "_tmp")
OUTPUT_DIR = os.path.join(BOOKS_ROOT, "aapathshala_parsed")
MANIFEST_PATH = os.path.join(OUTPUT_DIR, "manifest.json")
ENDPOINTS_PATH = os.path.join(BASE_DIR, "endpoints.json")

# Target Drive root folders corresponding to the 3 requested collections
COLLECTION_TARGETS = {
    "main_book_11_12": {
        "csv_category": "সকল লেখকের মূল বই",
        "include_sections": ["1. মুল বই সকল লেখক(একাদশ-দ্বাদশ)"],
    },
    "main_book_solution": {
        "csv_category": "মূল বই সমাধান ( অনুশীলনী ও গাণিতিক)",
        "include_sections": None,  # all non-video items under this category
    },
    "admission_question_bank": {
        "csv_category": "এডমিশন প্রশ্নব্যাংক",
        "include_sections": None,  # all 17 sections
    },
}

DEFAULT_ENDPOINTS = [
    {
        "name": "local_rtx4060",
        "kind": "ollama",
        "base_url": "http://localhost:11434",
        "model": "qwen2.5vl:7b",
        "workers": 1,
        "timeout_sec": 240,
        "enabled": True,
    },
    {
        "name": "remote_a4000_example",
        "kind": "openai_v1",
        "base_url": "https://labpc.benchly.live/v1",
        "model": "qwen2.5vl:7b",
        "api_key": "",
        "user_agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36",
        "workers": 4,
        "timeout_sec": 240,
        "enabled": False,
    },
]

SUPPORTED_PDF_EXTS = (".pdf",)


def ensure_dirs() -> None:
    """Create required pipeline, temp, and output directories."""
    os.makedirs(BASE_DIR, exist_ok=True)
    os.makedirs(TMP_DIR, exist_ok=True)
    os.makedirs(OUTPUT_DIR, exist_ok=True)


def load_endpoints() -> list[dict]:
    """Load enabled inference endpoints, creating default endpoints.json if absent."""
    ensure_dirs()
    if not os.path.exists(ENDPOINTS_PATH):
        with open(ENDPOINTS_PATH, "w", encoding="utf-8") as f:
            json.dump(DEFAULT_ENDPOINTS, f, indent=2, ensure_ascii=False)
    with open(ENDPOINTS_PATH, "r", encoding="utf-8") as f:
        data = json.load(f)
    return [ep for ep in data if ep.get("enabled", True)]
```

#### `bijoy_decoder.py` (551 lines)

**Path:** `D:\Prep404\Prep404_Datasets\Books\aapathshala_parser\bijoy_decoder.py`

```python
"""Fast, bug-fixed Bijoy/SutonnyMJ/Lipighor-ANSI -> Bengali Unicode converter
and smart CPU PDF page classifier/extractor for the Prep404 local parser.

Fixes two major bugs in the upstream PyPI `bijoy2unicode` package:
1. Maps `ÿ` (U+00FF, used by SutonnyMJ/Windows-1252) -> `ক্ষ`.
2. Fixes Reph (`©` -> `র্`) reordering before the preceding consonant cluster
   (e.g. `el©` -> `বর্ষ`, `fwZ©` -> `ভর্তি`, `fvwm©wU` -> `ভার্সিটি`).
Also compiles all glyph replacements into a single regex pass (~20x faster).
"""

from __future__ import annotations

import re
import unicodedata
from typing import Any

import pymupdf

# ---------------------------------------------------------------------------
# 1. Bijoy / SutonnyMJ / Lipighor-ANSI -> Bengali Unicode Converter
# ---------------------------------------------------------------------------

_PRE_CLEAN_RULES: list[tuple[re.Pattern[str], str]] = [
    (re.compile(r" +"), " "),
    (re.compile(r"yy"), "y"),
    (re.compile(r"vv"), "v"),
    (re.compile(r"\u00ad\u00ad"), "\u00ad"),
    (re.compile(r"y&"), "y"),
    (re.compile(r"„&"), "„"),
    (re.compile(r"‡u"), "u‡"),
    (re.compile(r"wu"), "uw"),
    (re.compile(r"„„"), "„"),
]

# Sentinel token for Bijoy Reph (`©`) so reordering never confuses literal `র্`
_REPH_MARK = "\uE000"

_BIJOY_MAP: dict[str, str] = {
    # Vowels
    "Av": "আ",
    "A": "অ",
    "B": "ই",
    "C": "ঈ",
    "D": "উ",
    "E": "ঊ",
    "F": "ঋ",
    "G": "এ",
    "H": "ঐ",
    "I": "ও",
    "J": "ঔ",
    # Consonants
    "K": "ক",
    "L": "খ",
    "M": "গ",
    "N": "ঘ",
    "O": "ঙ",
    "P": "চ",
    "Q": "ছ",
    "R": "জ",
    "S": "ঝ",
    "T": "ঞ",
    "U": "ট",
    "V": "ঠ",
    "W": "ড",
    "X": "ঢ",
    "Y": "ণ",
    "Z": "ত",
    "_": "থ",
    "`": "দ",
    "a": "ধ",
    "b": "ন",
    "c": "প",
    "d": "ফ",
    "e": "ব",
    "f": "ভ",
    "g": "ম",
    "h": "য",
    "i": "র",
    "j": "ল",
    "k": "শ",
    "l": "ষ",
    "m": "স",
    "n": "হ",
    "o": "ড়",
    "p": "ঢ়",
    "q": "য়",
    "r": "ৎ",
    "s": "ং",
    "t": "ঃ",
    "u": "ঁ",
    # Digits
    "0": "০",
    "1": "১",
    "2": "২",
    "3": "৩",
    "4": "৪",
    "5": "৫",
    "6": "৬",
    "7": "৭",
    "8": "৮",
    "9": "৯",
    # Vowel signs (Kars) & punctuation
    "•": "ঙ্",
    "v": "া",
    "w": "ি",
    "x": "ী",
    "y": "ু",
    "z": "ু",
    "“": "ু",
    "–": "ু",
    "~": "ূ",
    "ƒ": "ূ",
    "‚": "ূ",
    "„": "ৃ",
    "…": "ৃ",
    "†": "ে",
    "‡": "ে",
    "ˆ": "ৈ",
    "‰": "ৈ",
    "Š": "ৗ",
    "|": "।",
    "&": "্",
    # Conjuncts / Folas
    "^": "্ব",
    "‘": "্তু",
    "’": "্থ",
    "‹": "্ক",
    "Œ": "্ক্র",
    "”": "চ্",
    "—": "্ত",
    "˜": "দ্",
    "™": "দ্",
    "š": "ন্",
    "›": "ন্",
    "œ": "্ন",
    "Ÿ": "্ব",
    "¡": "্ব",
    "¢": "্ভ",
    "£": "্ভ্র",
    "¤": "ম্",
    "¥": "্ম",
    "¦": "্ব",
    "§": "্ম",
    "¨": "্য",
    "©": _REPH_MARK,  # Reordered before preceding consonant cluster -> র্
    "ª": "্র",
    "«": "্র",
    "¬": "্ল",
    "\u00ad": "্ল",
    "®": "ষ্",
    "¯": "স্",
    "°": "ক্ক",
    "±": "ক্ট",
    "²": "ক্ষ্ণ",
    "³": "ক্ত",
    "´": "ক্ম",
    "µ": "ক্র",
    "¶": "ক্ষ",
    "ÿ": "ক্ষ",  # Crucial SutonnyMJ / Win-1252 fix (U+00FF)
    "·": "ক্স",
    "¸": "গু",
    "¹": "জ্ঞ",
    "º": "গ্দ",
    "»": "গ্ধ",
    "¼": "ঙ্ক",
    "½": "ঙ্গ",
    "¾": "জ্জ",
    "¿": "্ত্র",
    "À": "জ্ঝ",
    "Á": "জ্ঞ",
    "Â": "ঞ্চ",
    "Ã": "ঞ্ছ",
    "Ä": "ঞ্জ",
    "Å": "ঞ্ঝ",
    "Æ": "ট্ট",
    "Ç": "ড্ড",
    "È": "ণ্ট",
    "É": "ণ্ঠ",
    "Ê": "ণ্ড",
    "Ë": "ত্ত",
    "Ì": "ত্থ",
    "Í": "ত্ম",
    "Î": "ত্র",
    "Ï": "দ্দ",
    "Ð": "-",
    "Ñ": "-",
    "Ò": '"',
    "Ó": '"',
    "Ô": "'",
    "Õ": "'",
    "Ö": "্র",
    "×": "দ্ধ",
    "Ø": "দ্ব",
    "Ù": "দ্ম",
    "Ú": "ন্ঠ",
    "Û": "ন্ড",
    "Ü": "ন্ধ",
    "Ý": "ন্স",
    "Þ": "প্ট",
    "ß": "প্ত",
    "à": "প্প",
    "á": "প্স",
    "â": "ব্জ",
    "ã": "ব্দ",
    "ä": "ব্ধ",
    "å": "ভ্র",
    "æ": "ম্ন",
    "ç": "ম্ফ",
    "è": "্ন",
    "é": "ল্ক",
    "ê": "ল্গ",
    "ë": "ল্ট",
    "ì": "ল্ড",
    "í": "ল্প",
    "î": "ল্ফ",
    "ï": "শু",
    "ð": "শ্চ",
    "ñ": "শ্ছ",
    "ò": "ষ্ণ",
    "ó": "ষ্ট",
    "ô": "ষ্ঠ",
    "õ": "ষ্ফ",
    "ö": "স্খ",
    "÷": "স্ট",
    "ø": "স্ন",
    "ù": "স্ফ",
    "ú": "্প",
    "û": "হু",
    "ü": "হৃ",
    "ý": "হ্ন",
    "þ": "হ্ম",
}

# Longest keys first so "Av" matches before "A"
_BIJOY_TOKEN_RE = re.compile(
    "|".join(re.escape(k) for k in sorted(_BIJOY_MAP.keys(), key=len, reverse=True))
)

# Bengali character classes for Unicode logical reordering
_CONS = r"[\u0995-\u09B9\u09DC\u09DD\u09DF]"
_CLUSTER = rf"(?:{_CONS}(?:\u09CD{_CONS})*)"
_POST_KAR = r"[\u09BE\u09BF\u09C0\u09C1\u09C2\u09C3\u09C7\u09C8\u09CB\u09CC\u09D7]"

# 1. Fix double halants
_DBL_HALANT_RE = re.compile(r"\u09CD{2,}")
# 2. Pre-kar (`ি`, `ে`, `ৈ`) precedes its consonant cluster in Bijoy -> move AFTER cluster
#    Also combine `ে` + cluster + `া` -> cluster + `ো`, and `ে` + cluster + `ৗ` -> cluster + `ৌ`
_PRE_KAR_RE = re.compile(
    rf"(?P<pre>[\u09BF\u09C7\u09C8])(?P<cl>{_CLUSTER})(?P<reph>{_REPH_MARK})?(?P<post>[\u09BE\u09D7])?"
)
# 3. Remaining Reph marker after consonant cluster + optional kars -> move `র্` BEFORE cluster
_REPH_RE = re.compile(rf"(?P<cl>{_CLUSTER})(?P<kars>{_POST_KAR}*){_REPH_MARK}")
# 4. Halant + consonant accidentally placed after kar (e.g. `া` + `্য` -> `্য` + `া`)
_KAR_HALANT_CONS_RE = re.compile(rf"(?P<kar>{_POST_KAR})(?P<fola>\u09CD{_CONS})")
# 5. Chandrabindu (`ঁ`) after post-kar -> normalize order (kar then chandrabindu)
_NUKTA_POSTKAR_RE = re.compile(rf"\u0981(?P<kar>{_POST_KAR})")
# 6. Colon artifacts (digit/space + `ঃ` -> `:`)
_COLON_FIX_RE = re.compile(r"([০-৯\s\]\[])ঃ")


def _pre_kar_repl(m: re.Match[str]) -> str:
    pre = m.group("pre")
    cl = m.group("cl")
    reph = "র্" if m.group("reph") else ""
    post = m.group("post") or ""
    if pre == "ে" and post == "া":
        return f"{reph}{cl}ো"
    if pre == "ে" and post == "ৗ":
        return f"{reph}{cl}ৌ"
    return f"{reph}{cl}{pre}{post}"


def bijoy_to_unicode(text: str) -> str:
    """Convert a Bijoy / SutonnyMJ / Lipighor-ANSI encoded string to clean Bengali Unicode."""
    if not text:
        return ""
    s = text
    for pat, rep in _PRE_CLEAN_RULES:
        s = pat.sub(rep, s)
    s = _BIJOY_TOKEN_RE.sub(lambda m: _BIJOY_MAP[m.group(0)], s)
    s = _DBL_HALANT_RE.sub("্", s)
    # Fix fola (`্য`, `্র`, `্ব`) if placed after kar
    s = _KAR_HALANT_CONS_RE.sub(r"\g<fola>\g<kar>", s)
    # Move pre-kars (`ি`, `ে`, `ৈ`) after their consonant cluster (also handles attached reph)
    s = _PRE_KAR_RE.sub(_pre_kar_repl, s)
    # Move any remaining Reph (`_REPH_MARK`) before its consonant cluster
    s = _REPH_RE.sub(r"র্\g<cl>\g<kars>", s)
    # Remove any stray orphan reph mark
    s = s.replace(_REPH_MARK, "র্")
    # Post fixes
    s = _NUKTA_POSTKAR_RE.sub(r"\g<kar>ঁ", s)
    s = s.replace("অা", "আ")
    s = _COLON_FIX_RE.sub(r"\1:", s)
    return unicodedata.normalize("NFC", s)


# ---------------------------------------------------------------------------
# 2. Font Classifier & Smart PDF Fast-Path Extractor
# ---------------------------------------------------------------------------

_BIJOY_FONT_KEYWORDS = (
    "sutonny",
    "tonny",
    "adornoirrit",
    "boishakhi",
    "sulekha",
    "bijoy",
    "proshika",
    "dhansiri",
    "kalpona",
    "chitra",
    "kiron",
    "falgun",
    "moina",
    "rupali_ansi",
    "shonarbangla_ansi",
    "mj",
)

_UNICODE_FONT_EXCLUSIONS = (
    "unicode",
    "omj",  # SutonnyOMJ IS Unicode!
    "solaiman",
    "kalpurush",
    "nikosh",
    "noto",
    "siyam",
    "vrinda",
    "nirmala",
    "hind",
    "baloo",
    "tiro",
    "shonar",
    "lohit",
    "mukti",
    "segoe",
    "arial",
    "times",
    "calibri",
    "cambria",
    "consolas",
    "myriad",
    "helvetica",
    "courier",
    "symbol",
    "wingding",
    "math",
    "cmr",
    "cmmi",
    "cmsy",
)

# Characters that strongly indicate Bijoy ANSI ONLY when paired with ASCII consonants
_STRONG_BIJOY_CHARS_RE = re.compile(r"[†‡ˆ‰Š‹ŒŽŸ¡¢£¤¥¦§¨©ª«¬®¯°±²³´µ¶·¸¹º»¼½¾¿À-ÿ]")


def is_bijoy_ansi_font(font_name: str) -> bool:
    """Return True if the PDF font name belongs to a legacy Bijoy/Lipighor ANSI font."""
    fn = font_name.lower()
    # Strip PDF subset prefix like 'FNQUCE+'
    if "+" in fn:
        fn = fn.split("+", 1)[1]
    # Explicit exclusions (Unicode fonts & Latin/Math fonts)
    if any(ex in fn for ex in _UNICODE_FONT_EXCLUSIONS):
        # Exception: LiAdorNoirritAV2 is ANSI (note 'av1'/'av2'/'ansi' suffix)
        if "adornoirrit" not in fn:
            return False
    # Lipighor ANSI v1/v2 fonts (e.g. LiAdorNoirritAV2-SemiBold, LiSubornoANSI)
    if fn.startswith("li") and ("av1" in fn or "av2" in fn or "ansi" in fn):
        return True
    return any(kw in fn for kw in _BIJOY_FONT_KEYWORDS)


def count_pdf_watermark_xrefs(doc: pymupdf.Document) -> set[int]:
    """Identify image xrefs repeated on >=45% of pages (watermarks, headers, logos)."""
    n = len(doc)
    if n < 3:
        return set()
    counts: dict[int, int] = {}
    for page in doc:
        seen = set()
        for im in page.get_image_info(xrefs=True):
            xr = im.get("xref")
            if xr and xr not in seen:
                seen.add(xr)
                counts[xr] = counts.get(xr, 0) + 1
    thresh = max(3, int(n * 0.45))
    return {xr for xr, cnt in counts.items() if cnt >= thresh}


def extract_page_cpu(
    doc: pymupdf.Document,
    page_idx: int,
    watermark_xrefs: set[int] | None = None,
) -> dict[str, Any]:
    """Classify and attempt deterministic CPU extraction of a single PDF page.

    Returns dict with:
      - mode: 'digital_unicode' | 'digital_bijoy' | 'blank' | 'vision_needed'
      - text: extracted UTF-8 text (empty if vision_needed/blank)
      - reason: diagnostic string explaining routing decision
      - non_wm_images: count of genuine non-watermark embedded images
      - bijoy_spans: number of Bijoy ANSI spans decoded
    """
    page = doc[page_idx]
    wm = watermark_xrefs or set()

    imgs = page.get_image_info(xrefs=True)
    pw, ph = max(float(page.rect.width), 1.0), max(float(page.rect.height), 1.0)
    page_area = pw * ph

    non_wm_imgs = []
    large_scan_img = False
    inline_formula_imgs = 0
    for im in imgs:
        xr = im.get("xref")
        if xr in wm:
            continue
        bbox = im.get("bbox")
        if bbox:
            iw = max(0.0, bbox[2] - bbox[0])
            ih = max(0.0, bbox[3] - bbox[1])
            area_ratio = (iw * ih) / page_area
            if area_ratio > 0.55:
                large_scan_img = True
            elif 0.0005 < area_ratio < 0.08 and ih < ph * 0.12:
                inline_formula_imgs += 1
        non_wm_imgs.append(im)

    text_dict = page.get_text("dict")
    raw_char_count = 0
    bijoy_span_count = 0
    total_span_count = 0
    unknown_glyph_count = 0
    pua_glyph_count = 0
    blocks_out: list[str] = []

    for blk in text_dict.get("blocks", []):
        if blk.get("type", 0) != 0:
            continue
        blk_lines: list[str] = []
        for line in blk.get("lines", []):
            span_parts: list[str] = []
            for sp in line.get("spans", []):
                txt = sp.get("text", "")
                if not txt:
                    continue
                total_span_count += 1
                raw_char_count += len(txt)
                unknown_glyph_count += txt.count("\ufffd")
                pua_glyph_count += sum(1 for ch in txt if "\uE000" <= ch <= "\uF8FF")
                if is_bijoy_ansi_font(sp.get("font", "")):
                    bijoy_span_count += 1
                    txt = bijoy_to_unicode(txt)
                span_parts.append(txt)
            joined = "".join(span_parts).strip()
            if joined:
                blk_lines.append(joined)
        if blk_lines:
            blocks_out.append("\n".join(blk_lines))

    full_text = "\n\n".join(blocks_out).strip()

    # Case 1: Practically no embedded text
    if raw_char_count < 40:
        if len(non_wm_imgs) == 0 and len(page.get_drawings()) < 5:
            return {
                "mode": "blank",
                "text": "",
                "reason": "no_text_no_images",
                "non_wm_images": 0,
                "bijoy_spans": 0,
            }
        return {
            "mode": "vision_needed",
            "text": "",
            "reason": "scanned_raster_page",
            "non_wm_images": len(non_wm_imgs),
            "bijoy_spans": 0,
        }

    # Case 2: Broken PDF ToUnicode CMap (replacement/PUA chars, OR Bengali mixed with
    # Latin-Extended/IPA U+0100-U+02FF glyph-ID corruption, OR visually-ordered pre-kar `ি`/`ে`)
    bad_ratio = (unknown_glyph_count + pua_glyph_count) / max(raw_char_count, 1)
    if bad_ratio > 0.03:
        return {
            "mode": "vision_needed",
            "text": "",
            "reason": f"broken_cmap_ratio_{bad_ratio:.2f}",
            "non_wm_images": len(non_wm_imgs),
            "bijoy_spans": bijoy_span_count,
        }

    bn_count_check = sum(1 for c in full_text if "\u0980" <= c <= "\u09FF")
    if bn_count_check >= 20 and bijoy_span_count == 0:
        # Corrupted SolaimanLipi/Nikosh/Kalpurush CMap maps Bengali conjuncts to U+0100..U+02FF
        corrupt_latin_ext = sum(1 for c in full_text if "\u0100" <= c <= "\u02FF")
        # Visual-order PDF text places `ি` or `ে` right after whitespace/start before a consonant
        visual_prekar_hits = len(re.findall(r"(?:^|[\s(\[\-])[িেৈ][\u0995-\u09B9]", full_text, re.M))
        if corrupt_latin_ext >= 4 or visual_prekar_hits >= 5:
            return {
                "mode": "vision_needed",
                "text": "",
                "reason": f"broken_bengali_cmap_ext_{corrupt_latin_ext}_prekar_{visual_prekar_hits}",
                "non_wm_images": len(non_wm_imgs),
                "bijoy_spans": 0,
            }

    # Case 3: Full-page scan image with tiny OCR/header overlay text
    if large_scan_img and len(full_text) < 400:
        return {
            "mode": "vision_needed",
            "text": "",
            "reason": "large_scan_with_sparse_text",
            "non_wm_images": len(non_wm_imgs),
            "bijoy_spans": bijoy_span_count,
        }

    # Case 4: Digital page with many embedded MathType/equation bitmap images
    if inline_formula_imgs >= 6:
        return {
            "mode": "vision_needed",
            "text": "",
            "reason": f"many_equation_images_{inline_formula_imgs}",
            "non_wm_images": len(non_wm_imgs),
            "bijoy_spans": bijoy_span_count,
        }

    # Case 5: Detect unconverted Bijoy text from an unknown ANSI font name
    if bijoy_span_count == 0:
        bn_chars = sum(1 for c in full_text if "\u0980" <= c <= "\u09FF")
        # Check for unmistakable Bijoy marker sequences (`†`, `‡`, `©`, `¨`, `Av`, `cÖ`)
        # NOT plain English bullets `•`, curly quotes `“”`, or dashes `–—`
        bijoy_markers = len(re.findall(r"[†‡¨©ª«¬®¯¶¸¹º»¼½¾¿ÆÇÈÉÊËÌÍÎÏÖ×ØÙÚÛÜÝÞßà-þÿ]", full_text))
        if bn_chars == 0 and bijoy_markers >= 12 and (bijoy_markers / max(len(full_text), 1)) > 0.015:
            return {
                "mode": "vision_needed",
                "text": "",
                "reason": f"unknown_ansi_font_markers_{bijoy_markers}",
                "non_wm_images": len(non_wm_imgs),
                "bijoy_spans": 0,
            }

    mode = "digital_bijoy" if bijoy_span_count > 0 else "digital_unicode"
    return {
        "mode": mode,
        "text": full_text,
        "reason": f"ok_spans_{total_span_count}_bijoy_{bijoy_span_count}_imgs_{len(non_wm_imgs)}",
        "non_wm_images": len(non_wm_imgs),
        "bijoy_spans": bijoy_span_count,
    }
```

#### `pdf_extractor.py` (186 lines)

**Path:** `D:\Prep404\Prep404_Datasets\Books\aapathshala_parser\pdf_extractor.py`

```python
"""Hybrid PDF page extractor with watermark-xref stripping and ink-snapped figure cropping."""

import os
import re
import numpy as np
import pymupdf
from PIL import Image, ImageOps

# Heuristic detector for legacy Bijoy/SutonnyMJ ANSI-encoded gibberish instead of Unicode Bengali
BIJOY_GIBBERISH_RE = re.compile(r"[†‡•‰Š‹ŒŽ‘’“”–—˜™š›œžŸ¡¢£¤¥¦§¨©ª«¬®¯°±²³´µ¶·¸¹º»¼½¾¿]")


def count_pdf_xrefs(doc: pymupdf.Document) -> dict[int, int]:
    """Count how many pages each embedded image xref appears on."""
    counts: dict[int, int] = {}
    for page in doc:
        seen_on_page = set()
        for im in page.get_image_info(xrefs=True):
            xr = im.get("xref")
            if xr and xr not in seen_on_page:
                seen_on_page.add(xr)
                counts[xr] = counts.get(xr, 0) + 1
    return counts


def _is_clean_unicode_text(text: str) -> bool:
    """True only when embedded PDF text is rich Unicode rather than short headers or Bijoy ANSI."""
    if len(text) < 200:
        return False
    if BIJOY_GIBBERISH_RE.search(text):
        return False
    bengali_chars = sum(1 for c in text if "\u0980" <= c <= "\u09ff")
    ascii_letters = sum(1 for c in text if ("a" <= c.lower() <= "z"))
    return (bengali_chars + ascii_letters) > len(text) * 0.45


def _is_blank_image(img_path: str) -> bool:
    """Detect nearly blank or solid-background pages."""
    with Image.open(img_path) as im:
        arr = np.asarray(im.convert("L"))
    if arr.size == 0:
        return True
    dark_ratio = float((arr < 210).sum()) / float(arr.size)
    return float(np.std(arr)) < 4.5 or dark_ratio < 0.0015


def prepare_page_input(
    doc: pymupdf.Document,
    page_idx: int,
    xref_counts: dict[int, int],
    scratch_dir: str,
    max_edge_px: int = 1550,
) -> dict:
    """Prepare a page for parsing: watermark-stripped render with spread CropBox preserved, or text fast-path."""
    page = doc[page_idx]
    total_pages = len(doc)
    text = page.get_text("text").strip()
    imgs = page.get_image_info(xrefs=True)
    drawings = page.get_drawings()

    # Fast-path only for genuine pure-text digital PDF pages with no vector figures or images
    if len(imgs) == 0 and len(drawings) < 5 and _is_clean_unicode_text(text):
        return {
            "mode": "text",
            "page_number": page_idx + 1,
            "text": text,
            "image_path": None,
            "width": int(page.rect.width),
            "height": int(page.rect.height),
        }

    # Strip confirmed shared watermark/overlay xrefs before rendering so PDF rotation and CropBox remain exact
    watermark_threshold = max(3, int(total_pages * 0.5)) if total_pages >= 3 else 999999
    non_wm_imgs = [im for im in imgs if im.get("xref") and xref_counts.get(im["xref"], 0) < watermark_threshold]
    if non_wm_imgs or text or len(drawings) > 5:
        for im in imgs:
            xr = im.get("xref")
            if xr and xref_counts.get(xr, 0) >= watermark_threshold:
                try:
                    page.delete_image(xr)
                except Exception:
                    pass

    img_path = os.path.join(scratch_dir, f"page_{page_idx + 1:04d}.jpg")
    max_pt = max(float(page.rect.width), float(page.rect.height), 1.0)
    scale = min(2.5, float(max_edge_px) / max_pt)
    pix = page.get_pixmap(matrix=pymupdf.Matrix(scale, scale))
    pix.save(img_path)

    # Gently boost dim camera-scanned pages without altering clean white scans
    with Image.open(img_path) as raw_im:
        im_rgb = raw_im.convert("RGB")
        mean_luma = float(np.mean(np.asarray(im_rgb.convert("L"))))
        if mean_luma < 190.0:
            im_rgb = ImageOps.autocontrast(im_rgb, cutoff=0.5)
            im_rgb.save(img_path, quality=92)
        w, h = im_rgb.size

    if _is_blank_image(img_path):
        return {
            "mode": "blank",
            "page_number": page_idx + 1,
            "text": "",
            "image_path": img_path,
            "width": w,
            "height": h,
        }

    return {
        "mode": "vision",
        "page_number": page_idx + 1,
        "text": text,
        "image_path": img_path,
        "width": w,
        "height": h,
    }


def crop_figure(
    img_path: str,
    bbox: list[int] | tuple[int, int, int, int],
    out_path: str,
    pad_x: int = 18,
    pad_top: int = 18,
    pad_bottom: int = 34,
) -> tuple[bool, list[int]]:
    """Crop a figure from a page image with horizontal ink-snapping to preserve outer labels/captions."""
    if not img_path or not os.path.exists(img_path):
        return False, []

    with Image.open(img_path) as raw_im:
        im = raw_im.convert("RGB")
        arr = np.asarray(im)
        H, W = arr.shape[:2]

        x1, y1, x2, y2 = [int(v) for v in bbox]
        # Handle inverted or out-of-range coordinates safely
        if x2 <= x1 or y2 <= y1:
            return False, []
        x1, y1 = max(0, x1), max(0, y1)
        x2, y2 = min(W, x2), min(H, y2)
        if (x2 - x1) < 35 or (y2 - y1) < 35:
            return False, []

        # Snap horizontally within local margin, stopping at >=25px white gaps so adjacent columns are excluded
        band = arr[y1:y2, :, :]
        col_ink = (band.min(axis=2) < 220).sum(axis=0) > 4
        max_reach = 150
        lx = x1
        empty_run = 0
        for cx in range(x1 - 1, max(-1, x1 - max_reach - 1), -1):
            if col_ink[cx]:
                lx = cx
                empty_run = 0
            else:
                empty_run += 1
                if empty_run >= 25:
                    break
        rx = x2
        empty_run = 0
        for cx in range(x2, min(W, x2 + max_reach)):
            if col_ink[cx]:
                rx = cx + 1
                empty_run = 0
            else:
                empty_run += 1
                if empty_run >= 25:
                    break
        x1, x2 = lx, rx

        cx1 = max(0, x1 - pad_x)
        cy1 = max(0, y1 - pad_top)
        cx2 = min(W, x2 + pad_x)
        cy2 = min(H, y2 + pad_bottom)

        crop = im.crop((cx1, cy1, cx2, cy2))
        crop_gray = np.asarray(crop.convert("L"))
        if crop_gray.size == 0:
            return False, []
        ink_ratio = float((crop_gray < 215).sum()) / float(crop_gray.size)
        if ink_ratio < 0.005:
            return False, []

        os.makedirs(os.path.dirname(out_path), exist_ok=True)
        crop.save(out_path, format="PNG", optimize=True)
        return True, [cx1, cy1, cx2, cy2]
```

#### `vlm_client.py` (388 lines)

**Path:** `D:\Prep404\Prep404_Datasets\Books\aapathshala_parser\vlm_client.py`

```python
"""Unified local Ollama + remote OpenAI-compatible VLM client for page transcription."""

import base64
import json
import os
import re
import subprocess
import threading
import time
import urllib.request

PROMPTS_BY_COLLECTION = {
    "main_book_11_12": """You are a precise academic OCR & transcription parser for Bangladeshi HSC (Class 11-12) textbooks.
Transcribe EVERY word, heading, definition, derivation, formula, worked example, note/tip, table, and ONLY printed exercise questions VERBATIM in its ORIGINAL language (keep ALL Bengali text in Bengali Unicode — NEVER translate Bengali into English!) + LaTeX ($...$ or $$...$$).
CRITICAL RULES:
- NEVER wrap output in ```markdown, ```latex, or ``` code fences, and NEVER use LaTeX macros like \\section* or \\textbf{01.}.
- NEVER translate Bengali to English, and NEVER invent exercises, Q&A summaries, or content not physically printed on the page.
- NEVER output \\documentclass, \\usepackage, \\begin{document}, \\begin{tabular}, or \\begin{longtable}. For large or grouped tables, split into `### <Subject / Chapter>` headings followed by plain Markdown tables `| col1 | col2 |`.
- Replace dot-leaders (like .......) with ` — `. NEVER repeat dots.
- If the page is a decorative cover, blank page, or contains no readable text, output: NONE
- Output each printed item, section, or table ONCE verbatim without summary commentary, and stop immediately after the last visible line.

Use clean Markdown on single metadata lines:
HEADER: <top page header or NONE>
PAGE: <printed page number or NONE>
SECTION: <chapter / current heading path>

Transcribe content in reading order:
- Headings: `#`, `##`, `###`
- Formulas/Equations: wrap in `$...$` or `$$...$$`
- Tables: standard Markdown tables `| col1 | col2 |`
- Worked Examples: `### Worked Example: <title>`
- Notes/Tips/Highlights: `> **Note:** ...`
- Printed End-of-Chapter Exercises (ONLY if explicitly printed on this page): `### Exercise` followed by `#### Q<num>`
- For actual drawn diagrams or graphs:
[FIGURE caption="<exact printed caption>"]
Description: <concise visual description of the diagram>""",

    "main_book_solution": """You are a precise academic OCR & transcription parser for Bangladeshi HSC Main Book Exercise & Board Solutions.
Transcribe EVERY printed problem statement, MCQ, creative question (সৃজনশীল), board tag, shortcut note, and step-by-step solution VERBATIM in its ORIGINAL language (keep ALL Bengali text in Bengali Unicode — NEVER translate Bengali into English!) + LaTeX ($...$ or $$...$$).
CRITICAL RULES:
- NEVER wrap output in ```markdown, ```latex, or ``` code fences, and NEVER use LaTeX macros like \\section* or \\textbf{01.}.
- NEVER translate Bengali to English, and NEVER invent questions not printed on the page. If this is a cover/index/table page with no questions, output only the printed text/table and STOP.
- NEVER output \\documentclass, \\usepackage, \\begin{document}, \\begin{tabular}, or \\begin{longtable}. For multi-column/grouped tables, use `### <Heading>` plus plain Markdown tables `| col1 | col2 |`.
- Replace dot-leaders (like .......) with ` — `. NEVER repeat dots.
- If the page is a decorative cover, blank page, or contains no readable text, output: NONE
- Output each printed item, section, or table ONCE verbatim without summary commentary, and stop immediately after the last visible line.

HEADER: <top page header or NONE>
PAGE: <printed page number or NONE>
SECTION: <chapter / topic header>

For each solved item printed on the page use EXACT headings and fields:
## Q<number or label>
**Type:** mcq (use one of: mcq, mathematical, board_cq, analytical)
**Stem:** <full verbatim question / stimulus text>
**Options:** (only if MCQ options are printed, list `- a) ...`, `- b) ...`)
**Answer:** <final answer / key>
**Solution:** <complete verbatim step-by-step solution>
**Tags:** <board exam year, author book ref, or NONE>

For actual drawn diagrams or graphs:
[FIGURE caption="<caption>"]
Description: <accurate visual description and labels>""",

    "admission_question_bank": """You are a precise academic OCR & transcription parser for Bangladeshi University & Medical Admission Question Banks.
Transcribe EVERY printed line on this page from top to bottom VERBATIM in its ORIGINAL language (keep ALL Bengali words strictly in Bengali Unicode — NEVER translate Bengali into English!) + LaTeX ($...$ or $$...$$).
CRITICAL RULES:
- NEVER wrap output in ```markdown, ```latex, or ``` code fences, and NEVER use LaTeX macros like \\section* or \\textbf{01.}.
- NEVER translate Bengali text to English, and NEVER invent, guess, or synthesize questions or fake options (like "একটি পদ্ধতি", "একটি নিয়ম").
- NEVER omit, skip, or summarize questions, options `(a)-(e)`, solutions, right-margin exam tags (e.g. `[BUET'22-23; RUET'10-11]`), or `[Ans: ...]` keys.
- CRITICAL COVER RULE: If the page ONLY shows a book cover or chapter title with no table and no questions, output ONLY the visible printed title lines and STOP immediately — DO NOT invent `## ConceptNote:` or `## Q`.
- If this is a syllabus/index table page with NO printed questions, split grouped sections into `### <Subject / Chapter>` headings followed by plain Markdown tables (`| col1 | col2 |`), and STOP — NEVER write `## Q` or options on index pages.
- NEVER output \\documentclass, \\usepackage, \\begin{document}, \\begin{tabular}, or \\begin{longtable}. Always use plain Markdown headings + `| col | col |` tables instead of LaTeX tabular environments.
- Replace dot-leaders (like .......) with ` — `. NEVER repeat dots.
- If the page is a decorative cover, blank page, or contains no readable text, output: NONE
- Output each printed item, section, or table ONCE verbatim without summary commentary, and stop immediately after the last visible line.

HEADER: <top page header or NONE>
PAGE: <printed page number or NONE>
SECTION: <subject / chapter / type header>

For any Formula & Concept summary or shortcut box on the page:
## ConceptNote: <title>
<full verbatim formulas, definitions, and notes>

ONLY if actual exam questions are printed on the page, transcribe EVERY printed question using EXACT headings `## Q<number>` (never `##### Problem No.`) and EXACT fields:
## Q<number or label>
**Type:** mcq (use one of: mcq, written, cq)
**Stem:** <verbatim question stem ONLY, without options>
**Options:** (if printed MCQ options exist, list `- a) ...`, `- b) ...`, `- c) ...`, `- d) ...`)
**Answer:** <option letter/key from [Ans: ...] or final (Ans.), else NONE>
**Solution:** <complete verbatim step-by-step explanation if shown, else NONE>
**Tags:** <exact right-margin university/exam & year e.g. BUET'23-24, RUET'12-13, else NONE>

For actual drawn geometric diagrams or graphs:
[FIGURE caption="<caption>"]
Description: <accurate visual description and labels>""",
}


class LocalOllamaGuard:
    """Starts headless `ollama serve` if needed for localhost:11434 and cleans it up on exit."""

    def __init__(self, num_parallel: int = 1):
        self.num_parallel = num_parallel
        self.proc: subprocess.Popen | None = None
        self._lock = threading.Lock()

    def ensure_running(self, base_url: str = "http://localhost:11434") -> None:
        with self._lock:
            try:
                urllib.request.urlopen(f"{base_url.rstrip('/')}/api/tags", timeout=2).read()
                return
            except Exception:
                pass

            env = os.environ.copy()
            env["OLLAMA_FLASH_ATTENTION"] = "1"
            env["OLLAMA_NUM_PARALLEL"] = str(self.num_parallel)
            self.proc = subprocess.Popen(
                ["ollama", "serve"],
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
                env=env,
            )
            for _ in range(30):
                time.sleep(0.5)
                try:
                    urllib.request.urlopen(f"{base_url.rstrip('/')}/api/tags", timeout=2).read()
                    return
                except Exception:
                    continue
            raise RuntimeError("Timed out starting headless `ollama serve` on localhost:11434")

    def stop(self) -> None:
        if self.proc is not None:
            self.proc.terminate()
            try:
                self.proc.wait(timeout=5)
            except subprocess.TimeoutExpired:
                self.proc.kill()
            self.proc = None


def build_prompt(collection: str, width: int, height: int, extra_hint: str = "") -> str:
    """Format the VLM prompt for the given collection and page image dimensions."""
    tmpl = PROMPTS_BY_COLLECTION.get(collection, PROMPTS_BY_COLLECTION["main_book_11_12"])
    prompt = tmpl.replace("{width}", str(width)).replace("{height}", str(height))
    if extra_hint:
        prompt += f"\n\nFolder metadata (context only — NEVER transcribe into text or **Tags:**): {extra_hint}"
    return prompt


_key_cycle_lock = threading.Lock()
_key_last_used: dict[str, float] = {}
_key_cooldown_until: dict[str, float] = {}


def _parse_retry_delay(err_body: str, default_sec: float = 60.0) -> float:
    """Parse Google's retryDelay (e.g. '30s' or '9579s' or '2h39m') into seconds."""
    try:
        data = json.loads(err_body)
        details = data.get("error", {}).get("details", [])
        for d in details:
            if d.get("@type") == "type.googleapis.com/google.rpc.RetryInfo":
                rd = str(d.get("retryDelay", ""))
                if rd.endswith("s"):
                    return float(rd[:-1])
    except Exception:
        pass
    m = re.search(r'"retryDelay"\s*:\s*"(\d+(?:\.\d+)?)s"', err_body)
    if m:
        return float(m.group(1))
    m = re.search(r'retry in\s+(?:(\d+)h)?(?:(\d+)m)?(?:(\d+(?:\.\d+)?)s)?', err_body, re.I)
    if m:
        h = float(m.group(1) or 0)
        mins = float(m.group(2) or 0)
        s = float(m.group(3) or 0)
        total = h * 3600 + mins * 60 + s
        if total > 0:
            return total
    return default_sec


def _get_next_key(endpoint_name: str, keys: list[str], min_interval_sec: float = 4.5) -> str:
    """Select the key that has been idle the longest, skipping any keys currently in 429 cooldown."""
    while True:
        sleep_needed = 0.0
        with _key_cycle_lock:
            now = time.monotonic()
            active_keys = [k for k in keys if now >= _key_cooldown_until.get(k, 0.0)]
            if active_keys:
                sorted_keys = sorted(active_keys, key=lambda k: _key_last_used.get(k, 0.0))
                chosen = sorted_keys[0]
                last_time = _key_last_used.get(chosen, 0.0)
                elapsed = now - last_time
                if elapsed >= min_interval_sec:
                    _key_last_used[chosen] = now
                    return chosen
                sleep_needed = min_interval_sec - elapsed
            else:
                earliest_reset = min(_key_cooldown_until.values()) if _key_cooldown_until else (now + 15.0)
                sleep_needed = max(2.0, earliest_reset - now)
                print(f"    [ALL KEYS ON COOLDOWN] All keys hit quota limits. Pausing {int(sleep_needed)}s until next key resets...", flush=True)

        time.sleep(min(max(0.1, sleep_needed), 30.0))


def call_vlm_page(
    endpoint: dict,
    collection: str,
    page_input: dict,
    extra_hint: str = "",
    temperature: float = 0.0,
) -> dict:
    """Send one page (vision image or clean digital text) to an Ollama or OpenAI-v1 endpoint."""
    kind = endpoint.get("kind", "ollama")
    base_url = endpoint["base_url"].rstrip("/")
    model = endpoint.get("model", "qwen2.5vl:7b")
    timeout_sec = int(endpoint.get("timeout_sec", 900))

    if page_input["mode"] == "text":
        prompt = (
            f"Reformat the following extracted digital textbook/question page text into the exact Markdown structure "
            f"for {collection}, preserving every word, formula, table, question, and solution verbatim:\n\n"
            + page_input["text"]
        )
        images_b64: list[str] = []
    else:
        prompt = build_prompt(collection, page_input["width"], page_input["height"], extra_hint=extra_hint)
        with open(page_input["image_path"], "rb") as f:
            images_b64 = [base64.b64encode(f.read()).decode("ascii")]

    t0 = time.time()
    if kind == "ollama":
        payload = {
            "model": model,
            "messages": [
                {
                    "role": "user",
                    "content": prompt,
                    **({"images": images_b64} if images_b64 else {}),
                }
            ],
            "stream": True,
        }
        headers = {
            "Content-Type": "application/json",
            "User-Agent": endpoint.get("user_agent", "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36"),
            "Connection": "keep-alive",
            "Keep-Alive": f"timeout={timeout_sec}, max=1000",
        }
        req = urllib.request.Request(f"{base_url}/api/chat", data=json.dumps(payload).encode("utf-8"), headers=headers)
        with urllib.request.urlopen(req, timeout=timeout_sec) as resp:
            chunks = []
            eval_count = 0
            done_reason = "stop"
            for line in resp:
                line = line.strip()
                if not line:
                    continue
                try:
                    chunk = json.loads(line.decode("utf-8", errors="ignore"))
                    content_piece = chunk.get("message", {}).get("content", "")
                    if content_piece:
                        chunks.append(content_piece)
                    if chunk.get("eval_count"):
                        eval_count = chunk["eval_count"]
                    if chunk.get("done_reason"):
                        done_reason = chunk["done_reason"]
                    if chunk.get("done", False):
                        break
                except Exception:
                    continue
            content = "".join(chunks)
    elif kind == "openai_v1":
        user_content: list[dict] = [{"type": "text", "text": prompt}]
        if images_b64:
            user_content.append({
                "type": "image_url",
                "image_url": {"url": f"data:image/jpeg;base64,{images_b64[0]}"},
            })
        payload = {
            "model": model,
            "messages": [{"role": "user", "content": user_content}],
            "temperature": temperature,
            "max_tokens": 10240,
        }
        headers = {
            "Content-Type": "application/json",
            "User-Agent": endpoint.get("user_agent", "Mozilla/5.0"),
        }
        if endpoint.get("api_key"):
            headers["Authorization"] = f"Bearer {endpoint['api_key']}"
        req = urllib.request.Request(f"{base_url}/chat/completions", data=json.dumps(payload).encode("utf-8"), headers=headers)
        with urllib.request.urlopen(req, timeout=timeout_sec) as resp:
            data = json.loads(resp.read().decode("utf-8"))
        choice = (data.get("choices") or [{}])[0]
        content = choice.get("message", {}).get("content", "")
        eval_count = data.get("usage", {}).get("completion_tokens", 0)
        done_reason = choice.get("finish_reason", "")
    elif kind == "gemini":
        api_keys = endpoint.get("api_keys", [])
        if not api_keys and endpoint.get("api_key"):
            api_keys = [endpoint["api_key"]]
        if not api_keys:
            raise ValueError("No api_keys configured for Gemini endpoint")

        gemini_model = endpoint.get("model", "gemini-3-flash-preview")
        parts: list[dict] = [{"text": prompt}]
        if images_b64:
            parts.append({
                "inline_data": {
                    "mime_type": "image/jpeg",
                    "data": images_b64[0],
                }
            })

        payload = {
            "contents": [{"parts": parts}],
            "generationConfig": {
                "temperature": temperature,
                "maxOutputTokens": 8192,
            },
        }

        # Try rotating across keys on 429/503 errors
        max_attempts = max(25, len(api_keys) * 3)
        last_err = None
        content = ""
        eval_count = 0
        done_reason = ""

        for attempt in range(max_attempts):
            cur_key = _get_next_key(endpoint.get("name", "gemini"), api_keys)
            gemini_url = f"https://generativelanguage.googleapis.com/v1beta/models/{gemini_model}:generateContent?key={cur_key}"
            try:
                req = urllib.request.Request(
                    gemini_url,
                    data=json.dumps(payload).encode("utf-8"),
                    headers={"Content-Type": "application/json"},
                )
                with urllib.request.urlopen(req, timeout=timeout_sec) as resp:
                    resp_data = json.loads(resp.read().decode("utf-8"))

                candidates = resp_data.get("candidates") or []
                if candidates:
                    cand = candidates[0]
                    c_parts = cand.get("content", {}).get("parts") or []
                    content = "".join(p.get("text", "") for p in c_parts)
                    done_reason = cand.get("finishReason", "")
                usage = resp_data.get("usageMetadata", {})
                eval_count = usage.get("candidatesTokenCount", 0)
                break
            except urllib.error.HTTPError as he:
                err_body = he.read().decode("utf-8", errors="ignore")
                last_err = f"HTTP {he.code}: {err_body}"
                if he.code == 401:
                    print(f"    [KEY SUSPENDED] Key {cur_key[:14]}... is disabled/unauthenticated. Auto-removing from pool.", flush=True)
                    if cur_key in api_keys:
                        api_keys.remove(cur_key)
                    continue
                elif he.code in (429, 503):
                    delay_sec = _parse_retry_delay(err_body, default_sec=20.0)
                    with _key_cycle_lock:
                        _key_cooldown_until[cur_key] = time.monotonic() + delay_sec
                    print(f"    [KEY COOLDOWN] Key {cur_key[:14]}... hit {he.code}: {err_body[:200]} | Skipping {int(delay_sec)}s.", flush=True)
                    continue
                else:
                    raise RuntimeError(f"Gemini API Error: {last_err}")
            except Exception as ex:
                last_err = str(ex)
                time.sleep(1.0)
                continue
        else:
            raise RuntimeError(f"All Gemini attempts exhausted. Last error: {last_err}")
    else:
        raise ValueError(f"Unsupported endpoint kind: {kind}")

    return {
        "raw_text": content,
        "elapsed_sec": round(time.time() - t0, 2),
        "eval_count": eval_count,
        "done_reason": done_reason,
        "endpoint": endpoint.get("name", base_url),
        "model": model,
    }
```

#### `quality_control.py` (882 lines)

**Path:** `D:\Prep404\Prep404_Datasets\Books\aapathshala_parser\quality_control.py`

```python
"""Deterministic JSON quality controller, validator, Markdown-to-block parser, and book assembler."""

import json
import os
import re
import uuid
from typing import Any

from pdf_extractor import crop_figure

NAMESPACE_UUID = uuid.UUID("7a4f4e32-8c5a-4d7c-9b1f-112233445566")

REPETITION_RE = re.compile(r"(\.{8,}|(?:\\dots\s*){4,}|(.{5,30})\2{5,})")
BOILERPLATE_RE = re.compile(
    r"\\documentclass|\\begin\{document\}|\\usepackage|```latex|\\section\*?\{|\\textbf\{\d{1,3}[.)]\}",
    re.I,
)

FIGURE_TAG_RE = re.compile(
    r'\[FIGURE\s+x1=(\d+)\s+y1=(\d+)\s+x2=(\d+)\s+y2=(\d+)(?:\s+caption="([^"]*)")?[^\]]*\]',
    re.I,
)
Q_HEADER_RE = re.compile(
    r"^(?:#{2,5})\s+(?:Q|Problem(?:\s+No\.?)?\s*[:.]?\s*)([^\n]+)$",
    re.M | re.I,
)
CONCEPT_NOTE_RE = re.compile(r"^##\s+ConceptNote:\s*(.*)$", re.M)
OPTION_LINE_RE = re.compile(
    r"^\s*[-*]?\s*\*{0,2}(?:\(([A-Eকখগঘঙa-e])\)|([A-Eকখগঘঙa-e])[).।:])\*{0,2}\s+(.+)$"
)
INLINE_OPTIONS_SPLIT_RE = re.compile(r"(?<!\w)\*{0,2}\(([A-Ea-eকখগঘঙ])\)\*{0,2}\s+")
ANSWER_KEY_RE = re.compile(r"^\(?([A-Eকখগঘঙa-e])\)?(?:\b|$|\s|[).])")
PROVENANCE_TAG_RE = re.compile(r"([A-Za-z][A-Za-z0-9 &./-]{1,20}?['’–-]\s*\d{2}(?:[–-]\d{2})?)")
ANS_INLINE_RE = re.compile(r"\[?\s*(?:Ans(?:wer)?|উত্তর)\s*[:\-]\s*([^\]\n]+)\]?", re.I)


def _count_option_lines(text: str) -> int:
    """Count lines containing single or inline MCQ options."""
    return sum(
        1 for ln in text.splitlines()
        if OPTION_LINE_RE.match(ln) or len(INLINE_OPTIONS_SPLIT_RE.findall(ln)) >= 2
    )


def make_block_id(drive_file_id: str, page_number: int, block_idx: int) -> str:
    """Generate deterministic UUIDv5 for idempotent re-runs."""
    return str(uuid.uuid5(NAMESPACE_UUID, f"{drive_file_id}:{page_number}:{block_idx}"))


def normalize_latex(text: str) -> str:
    """Normalize LaTeX delimiters to clean $...$ and $$...$$ without altering escaped currency."""
    if not text:
        return ""
    text = re.sub(r"\\\[(.*?)\\\]", lambda m: f"\n$$\n{m.group(1).strip()}\n$$\n", text, flags=re.S)
    text = re.sub(r"\\\((.*?)\\\)", lambda m: f"${m.group(1).strip()}$", text, flags=re.S)
    text = re.sub(r"\n{3,}", "\n\n", text)
    return text.strip()


def has_balanced_math_delimiters(text: str) -> bool:
    """Check whether non-escaped $ delimiters are balanced."""
    stripped = text.replace("$$", "")
    unescaped = re.findall(r"(?<!\\)\$", stripped)
    return (len(unescaped) % 2) == 0


def validate_vlm_output(
    raw_text: str,
    page_input: dict,
    vlm_meta: dict,
    item_meta: dict | None = None,
    check_bengali: bool = True,
) -> tuple[bool, str]:
    """Validate VLM Markdown output before converting into JSON."""
    pno = page_input.get("page_number", 99)
    if pno <= 2:
        clean_upper = raw_text.strip().upper() if raw_text else ""
        if clean_upper in ("NONE", "NONE.", "BLANK", "COVER", "EMPTY", "NO TEXT", "NO_TEXT", ""):
            return True, "ok"

    if not raw_text or not raw_text.strip():
        return False, "empty_output"
    if BOILERPLATE_RE.search(raw_text):
        return False, "latex_boilerplate"
    cleaned_for_qc = re.sub(r"\.{3,}", "...", raw_text)
    # Catch genuine degenerate repeating token loops (10+ continuous repetitions of alphanumeric text)
    if any(
        bool(re.search(r"[\w\u0980-\u09FF]{3,}", m.group(1)))
        for m in re.finditer(r"([^\n]{8,40})\1{9,}", cleaned_for_qc)
    ):
        if pno <= 2 and len(raw_text.strip()) < 300:
            return True, "ok"  # Decorative cover/front matter page with no readable text
        return False, "repetition_loop"
    if vlm_meta.get("done_reason") == "length":
        return False, "truncated_at_token_limit"
    if vlm_meta.get("done_reason") == "RECITATION":
        return False, "recitation_block"
    # Catch multi-line section cycling while ignoring repeated tags, headings, options, and table lines
    norm_lines = [re.sub(r"\s+", " ", ln.strip()) for ln in raw_text.splitlines() if ln.strip()]
    long_counts: dict[str, int] = {}
    for ln in norm_lines:
        # Ignore common tags, question headers, options, university tags, and table borders
        is_tag_or_meta = (
            set(ln) <= set("|-: ")
            or ln.startswith(("#", "**", "-", "*", "["))
            or any(t in ln for t in ("[BUET", "[CU", "[RUET", "[KUET", "[DU", "[MAT", "[DAT", "[AFMC", "[DMC", "[RU", "[JU", "[SUST", "[BUTEX", "[IUT", "[MIST", "[CKRUET", "[GST", "**Type:", "**Answer:", "**Options:", "**Tags:", "**Solution:", "## Q"))
        )
        if len(ln) >= 45 and not is_tag_or_meta:
            long_counts[ln] = long_counts.get(ln, 0) + 1
    if long_counts and max(long_counts.values()) >= 8:
        return False, "repetition_loop"
    min_chars = 4 if page_input.get("page_number", 99) <= 2 else 25
    if page_input.get("mode") == "vision" and len(raw_text.strip()) < min_chars:
        return False, "suspiciously_short_output"

    # Reject hallucinated identical stems (ignoring common admission question phrases)
    COMMON_BEN_QUESTIONS = {
        "নিচের কোনটি সঠিক?", "নিচের কোনটি সঠিক", "নিচের কোনটি সত্য?", "সঠিক উত্তর কোনটি?",
        "কোনটি সঠিক?", "সঠিক সম্পর্ক কোনটি?", "উদ্দীপকটি পড় এবং প্রশ্নের উত্তর দাও:",
        "কোনটি সত্য?", "কোনটি সঠিক নয়?", "নিচের কোনটি সঠিক নয়?"
    }
    stems = [re.sub(r"\s+", " ", m.group(1).strip()) for m in re.finditer(r"\*\*Stem:\*\*\s*(.+)", raw_text)]
    compact_stems = [
        re.sub(r"\s+", " ", m.group(1).strip())
        for m in re.finditer(r"^\s*(?:#{2,5}\s+)?(?:\d{1,3}|[০-৯]{1,3})[.)]\s+(.{15,})", raw_text, re.M)
    ]
    for stem_list in (stems, compact_stems):
        meaningful_stems = [s for s in stem_list if s not in COMMON_BEN_QUESTIONS and not any(cq in s for cq in ("কোনটি সঠিক", "কোনটি সত্য"))]
        if any(meaningful_stems.count(s) >= 5 for s in set(meaningful_stems)) or sum(
            1 for s in set(meaningful_stems) if len(s) >= 30 and meaningful_stems.count(s) >= 3
        ) >= 3:
            return False, "duplicate_stem_hallucination"

    # Reject hallucinated identical >=4-option sets repeated across questions on one page
    opt_blocks = re.findall(r"\*\*Options:\*\*\s*\n((?:\s*(?:[-*]|\(?[a-hA-H]\)).+\n?){4,})", raw_text)
    if len(opt_blocks) >= 2:
        norm_sets = [tuple(re.sub(r"\s+", " ", ln.strip()) for ln in blk.splitlines() if ln.strip()) for blk in opt_blocks]
        set_counts: dict[tuple[str, ...], int] = {}
        for ns in norm_sets:
            if len(ns) >= 4:
                set_counts[ns] = set_counts.get(ns, 0) + 1
        # Only reject if the EXACT same 4+ options are repeated across 4+ different questions on a single page
        if any(cnt >= 4 for cnt in set_counts.values()):
            return False, "duplicate_option_set_hallucination"

    # Reject hallucinated generic filler MCQs generated from table/cover rows
    placeholder_opts = ("একটি পদ্ধতি", "একটি নিয়ম", "একটি সহজ উপায়", "একটি কৌশল", "একটি নীতি", "একটি বিশেষ তথ্য")
    if sum(raw_text.count(p) for p in placeholder_opts) >= 3:
        return False, "synthetic_placeholder_options"

    low_raw = raw_text.lower()
    if any(tok in low_raw for tok in ("mcq | written | cq", "mcq | mathematical | board_cq")):
        return False, "template_echo_hallucination"

    ans_letters = re.findall(
        r"(?:\[\s*Ans\s*[:\-]\s*|\*\*Answer\s*:?\*\*:?\s*)\(?([a-eA-Eকখগঘঙ])\)?(?:\s*\]|\s*$)",
        raw_text,
        re.M | re.I,
    )
    if len(ans_letters) >= 2 and _count_option_lines(raw_text) == 0:
        return False, "missing_mcq_options"

    if check_bengali and page_input.get("mode") == "vision" and item_meta:
        parts = item_meta.get("path_parts", [])
        is_english_subject = any("english" in p.lower() or "ইংরেজি" in p for p in parts)
        has_bengali_name = bool(re.search(r"[\u0980-\u09FF]", " ".join(parts)))
        if not is_english_subject and has_bengali_name:
            if not re.search(r"[\u0980-\u09FF]", raw_text) and len(re.findall(r"[A-Za-z]", raw_text)) >= 120:
                return False, "english_translation_hallucination"

    return True, "ok"


def _strip_outer_code_fences(text: str) -> str:
    """Remove outer or stray ```markdown / ``` wrapper lines emitted by VLMs."""
    cleaned = text.strip()
    cleaned = re.sub(r"^```(?:markdown|md)?\s*\n", "", cleaned, flags=re.I)
    cleaned = re.sub(r"\n?```\s*$", "", cleaned)
    lines = [ln for ln in cleaned.splitlines() if ln.strip() not in ("```", "```markdown", "```md")]
    return "\n".join(lines).strip()


META_LINE_RE = re.compile(r"^(?:#{1,4}\s+)?\*{0,2}(HEADER|PAGE|SECTION)\s*:\*{0,2}\s*(.*)$", re.I)


def _extract_meta_lines(text: str) -> tuple[str | None, str | None, list[str], str]:
    """Extract HEADER, PAGE, SECTION lines from top of VLM Markdown and return remaining body."""
    header: str | None = None
    printed_page: str | None = None
    sections: list[str] = []
    body_lines: list[str] = []
    lines = _strip_outer_code_fences(text).splitlines()
    i = 0

    def _clean_meta_val(val: str) -> str | None:
        v = val.strip().strip("*").strip()
        return None if v.upper() in ("", "NONE", "N/A", "NULL") else v

    while i < len(lines):
        stripped = lines[i].strip()
        meta_m = META_LINE_RE.match(stripped)
        if i < 14 and meta_m:
            key = meta_m.group(1).upper()
            val = meta_m.group(2).strip()
            if not val and i + 1 < len(lines) and not META_LINE_RE.match(lines[i + 1].strip()):
                i += 1
                val = lines[i].strip()
            cleaned_val = _clean_meta_val(val)
            if key == "HEADER":
                header = cleaned_val
            elif key == "PAGE":
                printed_page = cleaned_val
            elif key == "SECTION" and cleaned_val:
                sections = [s.strip() for s in re.split(r"\s*[>/|]\s*", cleaned_val) if s.strip()]
            i += 1
            continue
        body_lines.append(lines[i])
        i += 1

    return header, printed_page, sections, "\n".join(body_lines).strip()


def _parse_markdown_table(lines: list[str]) -> dict | None:
    """Parse Markdown pipe-table lines into {headers, rows}."""
    rows = []
    for line in lines:
        s = line.strip()
        if not s.startswith("|"):
            continue
        cells = [c.strip() for c in s.strip("|").split("|")]
        if all(re.fullmatch(r":?-{2,}:?", c or "") for c in cells):
            continue
        rows.append(cells)
    if len(rows) < 2:
        return None
    return {"headers": rows[0], "rows": rows[1:]}


def _extract_figures_from_chunk(
    chunk: str,
    page_input: dict,
    book_dir: str,
    page_number: int,
    fig_counter: list[int],
) -> tuple[list[dict], str]:
    """Extract [FIGURE ...] blocks, crop them from the page image, and return (figure_blocks, remaining_text)."""
    figure_blocks: list[dict] = []
    matches = list(FIGURE_TAG_RE.finditer(chunk))
    if not matches:
        return figure_blocks, chunk

    cleaned_parts: list[str] = []
    last_end = 0
    for m in matches:
        cleaned_parts.append(chunk[last_end : m.start()])
        bbox = [int(m.group(1)), int(m.group(2)), int(m.group(3)), int(m.group(4))]
        caption = (m.group(5) or "").strip()

        # Consume optional immediate Labels: and Description: lines right after [FIGURE ...]
        tail = chunk[m.end() :]
        tail_lines = tail.splitlines()
        consumed_lines = 0
        labels: list[str] = []
        desc_lines: list[str] = []
        for tl in tail_lines:
            st = tl.strip()
            if not st and consumed_lines == 0:
                consumed_lines += 1
                continue
            if st.lower().startswith("labels:"):
                raw_lbl = st.split(":", 1)[1].strip()
                labels = [x.strip() for x in re.split(r"[,;]+", raw_lbl) if x.strip()]
                consumed_lines += 1
            elif st.lower().startswith("description:"):
                desc_lines.append(st.split(":", 1)[1].strip())
                consumed_lines += 1
            else:
                break

        consumed_len = len("\n".join(tail_lines[:consumed_lines])) if consumed_lines else 0
        last_end = m.end() + consumed_len

        fig_counter[0] += 1
        rel_fig_path = f"figures/p_{page_number:04d}_fig_{fig_counter[0]:02d}.png"
        abs_fig_path = os.path.join(book_dir, rel_fig_path)
        cropped_ok, snapped_box = crop_figure(page_input.get("image_path") or "", bbox, abs_fig_path)

        content_md = caption
        if desc_lines:
            content_md = f"{caption}\n\n{' '.join(desc_lines)}".strip()
        if labels:
            content_md = f"{content_md}\n\nLabels: {', '.join(labels)}".strip()

        figure_blocks.append({
            "block_type": "diagram",
            "title": caption or f"Figure {page_number}.{fig_counter[0]}",
            "content_markdown": normalize_latex(content_md),
            "structured_data": {
                "caption": caption or None,
                "labels": labels,
                "description": " ".join(desc_lines).strip() or None,
                "bbox_raw_px": bbox,
                "bbox_snapped_px": snapped_box if cropped_ok else None,
                "figure_path": rel_fig_path if cropped_ok else None,
            },
        })

    cleaned_parts.append(chunk[last_end:])
    return figure_blocks, "\n".join(cleaned_parts).strip()


SECTION_DIVIDER_RE = re.compile(
    r"^(?:#{1,4}\s+)?(?:Written|MCQ|Creative|Short|Analytical)(?:\s+Questions?)?\s*$",
    re.I,
)


def _parse_qa_item(q_label: str, body: str, collection: str) -> dict:
    """Parse one ## Q<label> section into structured mcq_item, written_item, or exercise_solution."""
    fields: dict[str, list[str]] = {"preamble": []}
    current_key = "preamble"
    key_map = {
        "type": "type",
        "stem": "stem",
        "options": "options",
        "answer": "answer",
        "solution": "solution",
        "tags": "tags",
        "সমাধান": "solution",
        "উত্তর": "answer",
    }

    for line in body.splitlines():
        s_line = line.strip()
        if SECTION_DIVIDER_RE.match(s_line):
            continue
        m = re.match(
            r"^(?:(?:\*{2}(?:Question\s+)?|#{1,4}\s+)(Type|Stem|Options|Answer|Solution|Tags|সমাধান|উত্তর)\s*:?(?:\*{2})?:?|(Solution|সমাধান|Answer|উত্তর|Tags)\s*:)\s*(.*)$",
            s_line,
            re.I,
        )
        if m:
            current_key = key_map[(m.group(1) or m.group(2)).lower()]
            fields.setdefault(current_key, [])
            if m.group(3).strip():
                fields[current_key].append(m.group(3).strip())
        else:
            fields.setdefault(current_key, []).append(line)

    q_type_hint = " ".join(fields.get("type", [])).strip().lower()
    raw_stem_lines = fields.get("stem", []) or fields.get("preamble", [])
    raw_option_lines = list(fields.get("options", []))

    # Fallback: if VLM placed options inside **Stem:** without an **Options:** header, split them out cleanly
    if not raw_option_lines:
        kept_stem: list[str] = []
        for sl in raw_stem_lines:
            if OPTION_LINE_RE.match(sl):
                raw_option_lines.append(sl)
            elif len(INLINE_OPTIONS_SPLIT_RE.findall(sl)) >= 2:
                first_opt = INLINE_OPTIONS_SPLIT_RE.search(sl)
                prefix = sl[:first_opt.start()].strip()
                if prefix:
                    kept_stem.append(prefix)
                raw_option_lines.append(sl[first_opt.start():].strip())
            else:
                kept_stem.append(sl)
        raw_stem_lines = kept_stem

    stem = normalize_latex("\n".join(raw_stem_lines).strip())
    answer_raw = normalize_latex("\n".join(fields.get("answer", [])).strip())
    if answer_raw.upper() == "NONE":
        answer_raw = ""
    solution_md = normalize_latex("\n".join(fields.get("solution", [])).strip())
    if solution_md.upper() == "NONE":
        solution_md = ""
    tags_raw = " ".join(fields.get("tags", [])).strip()
    tags_raw = re.sub(r"\s*---+\s*$", "", tags_raw).strip()
    tags_raw = re.sub(
        r"\s*#{1,4}\s+(?:Written|MCQ|Creative|Short|Analytical)(?:\s+Questions?)?\s*$",
        "",
        tags_raw,
        flags=re.I,
    ).strip()
    if not answer_raw and tags_raw:
        ans_m = ANS_INLINE_RE.search(tags_raw)
        if ans_m:
            answer_raw = ans_m.group(1).strip()
            tags_raw = ANS_INLINE_RE.sub("", tags_raw)
            tags_raw = re.sub(r"\[\s*\]", "", tags_raw)
            tags_raw = re.sub(r"(\s*[,;]\s*){2,}", ", ", tags_raw)
            tags_raw = re.sub(r"^[\s,;]+|[\s,;]+$", "", tags_raw)

    return _build_qa_block(
        q_label=q_label,
        stem=stem,
        raw_option_lines=raw_option_lines,
        answer_raw=answer_raw,
        solution_md=solution_md,
        tags_raw=tags_raw,
        collection=collection,
        q_type_hint=q_type_hint,
    )


def _build_qa_block(
    q_label: str,
    stem: str,
    raw_option_lines: list[str],
    answer_raw: str,
    solution_md: str,
    tags_raw: str,
    collection: str,
    q_type_hint: str = "",
) -> dict:
    """Shared QA block builder handling inline/multiline options, answer matching, and provenance."""
    options_parsed: list[dict] = []
    for ol in raw_option_lines:
        if len(INLINE_OPTIONS_SPLIT_RE.findall(ol)) >= 2:
            parts = INLINE_OPTIONS_SPLIT_RE.split(ol.strip())
            for idx in range(1, len(parts) - 1, 2):
                options_parsed.append({
                    "key_original": parts[idx],
                    "text": normalize_latex(parts[idx + 1].strip()),
                    "is_correct": False,
                })
        else:
            om = OPTION_LINE_RE.match(ol)
            if om:
                options_parsed.append({
                    "key_original": om.group(1) or om.group(2),
                    "text": normalize_latex(om.group(3).strip()),
                    "is_correct": False,
                })

    answer_raw = re.sub(r"\n?---+\s*$", "", answer_raw).strip()
    solution_md = re.sub(r"\n?---+\s*$", "", solution_md).strip()

    ans_inline_m = ANS_INLINE_RE.search(answer_raw)
    if ans_inline_m:
        answer_raw = ans_inline_m.group(1).strip()
    ans_clean = re.sub(r"^(?:Ans(?:wer)?|উত্তর)\s*[:\-]\s*", "", answer_raw.strip("[] "), flags=re.I).strip()
    ans_key_m = ANSWER_KEY_RE.match(ans_clean)
    if ans_key_m and options_parsed:
        target_key = ans_key_m.group(1).lower()
        for opt in options_parsed:
            if opt["key_original"].lower() == target_key:
                opt["is_correct"] = True

    provenance = []
    if tags_raw and tags_raw.upper() != "NONE":
        for pm in PROVENANCE_TAG_RE.findall(tags_raw):
            provenance.append(pm.strip())
        if not provenance:
            provenance = [t.strip() for t in re.split(r"[,;]+", tags_raw) if t.strip()]

    if len(options_parsed) >= 2:
        block_type = "mcq_item"
    elif collection == "main_book_solution":
        block_type = "exercise_solution"
    else:
        block_type = "written_item"

    return {
        "block_type": block_type,
        "title": f"Q{q_label.strip()}",
        "content_markdown": stem,
        "structured_data": {
            "question_number": q_label.strip(),
            "subtype": q_type_hint or block_type,
            "stem": stem,
            "options": options_parsed,
            "correct_answer": answer_raw or None,
            "solution_markdown": solution_md or None,
            "tags_raw": None if tags_raw.upper() == "NONE" else (tags_raw or None),
            "provenance": provenance,
        },
    }


COMPACT_Q_RE = re.compile(r"^\s*(?:#{2,5}\s+)?(?:প্রশ্ন\s*)?(\d{1,3}|[০-৯]{1,3})[.)](?:\s+|$)", re.M)
SOL_SPLIT_RE = re.compile(
    r"^\s*(?:(\$\\text\s*\{)\s*(?:সমাধান|Solution|Solve|ব্যাখ্যা)\s*\}\s*:\s*|\*{0,2}(?:সমাধান|Solution|Solve|ব্যাখ্যা)\*{0,2}\s*[:\-]\s*\*{0,2}\s*)",
    re.M | re.I,
)
def _parse_compact_qa_blocks(text: str, collection: str) -> list[dict]:
    """Parse printed compact Q&A items (e.g. `01. ... [BUTEX'14-15] [Ans: b]\\n(a) ...`) while preserving surrounding prose."""
    matches = list(COMPACT_Q_RE.finditer(text))
    opt_lines_cnt = _count_option_lines(text)
    has_qa_signals = bool(
        ANS_INLINE_RE.search(text)
        or SOL_SPLIT_RE.search(text)
        or len(INLINE_OPTIONS_SPLIT_RE.findall(text)) >= 4
        or opt_lines_cnt >= 2
    )
    if not matches or not has_qa_signals:
        return _parse_prose_and_tables(text)

    blocks: list[dict] = []
    prefix = text[: matches[0].start()].strip()
    if prefix:
        blocks.extend(_parse_prose_and_tables(prefix))

    trailing_prose = ""
    for idx, qm in enumerate(matches):
        raw_end = matches[idx + 1].start() if idx + 1 < len(matches) else len(text)
        chunk = text[qm.end() : raw_end].strip()
        # Split off mid-page section transitions (e.g. `#### Written`) before next Q or after last Q
        if idx + 1 == len(matches):
            sec_split = re.search(r"\n#{1,4}\s+", chunk)
            if sec_split:
                trailing_prose = chunk[sec_split.start() :].strip()
                chunk = chunk[: sec_split.start()].strip()
        else:
            chunk = re.sub(r"\n+#{1,5}\s+[^\n]+(?:\s*\n+---+\s*)?$", "", chunk).strip()

        sol_m = SOL_SPLIT_RE.search(chunk)
        if sol_m:
            sol_raw = chunk[sol_m.end() :].strip()
            sol_md = ("$" + sol_raw) if (sol_m.group(1) and not sol_raw.startswith("$")) else sol_raw
            head_chunk = chunk[: sol_m.start()].strip()
        else:
            sol_md = ""
            head_chunk = chunk

        ans_m = ANS_INLINE_RE.search(head_chunk) or ANS_INLINE_RE.search(chunk)
        ans_raw = ans_m.group(1).strip() if ans_m else ""
        tags_line_m = re.search(r"^\s*TAGS\s*:\s*(.+)$", chunk, re.M | re.I)
        tag_src = f"{head_chunk}\n{tags_line_m.group(1) if tags_line_m else ''}"
        bracket_tags = [bt.strip() for bt in re.findall(r"\[([^\]]*['’–-]\d{2}[^\]]*)\]", chunk) if bt.strip()]
        tags = [pm.strip() for pm in PROVENANCE_TAG_RE.findall(tag_src)]
        tags_raw = "; ".join(bracket_tags) if bracket_tags else ", ".join(tags)

        if sol_m:
            sol_lines: list[str] = []
            for sln in sol_raw.splitlines():
                ss = sln.strip()
                if not ss:
                    sol_lines.append("")
                    continue
                if SECTION_DIVIDER_RE.match(ss) or re.match(r"^TAGS\s*:", ss, re.I):
                    continue
                cleaned_sol_ln = ANS_INLINE_RE.sub("", ss)
                cleaned_sol_ln = re.sub(r"\*{0,2}\[[^\]]*['’–-]\d{2}[^\]]*\]\*{0,2}", "", cleaned_sol_ln).strip()
                if cleaned_sol_ln:
                    sol_lines.append(sln if cleaned_sol_ln == ss else cleaned_sol_ln)
            sol_body = "\n".join(sol_lines).strip()
            sol_md = ("$" + sol_body) if (sol_m.group(1) and not sol_body.startswith("$")) else sol_body

        stem_lines: list[str] = []
        opt_lines: list[str] = []
        for ln in head_chunk.splitlines():
            s = ln.strip()
            if not s or s == "---" or SECTION_DIVIDER_RE.match(s):
                continue
            if len(INLINE_OPTIONS_SPLIT_RE.findall(s)) >= 2 or OPTION_LINE_RE.match(s):
                opt_lines.append(s)
            else:
                cleaned_ln = ANS_INLINE_RE.sub("", s)
                cleaned_ln = re.sub(r"\*{0,2}\[[^\]]*['’–-]\d{2}[^\]]*\]\*{0,2}", "", cleaned_ln).strip()
                if cleaned_ln and cleaned_ln not in ("**", "****"):
                    stem_lines.append(cleaned_ln)

        blocks.append(
            _build_qa_block(
                q_label=qm.group(1),
                stem=normalize_latex("\n".join(stem_lines).strip()),
                raw_option_lines=opt_lines,
                answer_raw=ans_raw,
                solution_md=normalize_latex(sol_md),
                tags_raw=tags_raw,
                collection=collection,
            )
        )

    if trailing_prose:
        blocks.extend(_parse_prose_and_tables(trailing_prose))
    return blocks


def _parse_prose_and_tables(text: str) -> list[dict]:
    """Split textbook Markdown body into typed blocks (concept_prose, table, formula, worked_example, callout_tip)."""
    blocks: list[dict] = []
    lines = text.splitlines()
    i = 0
    current_title: str | None = None
    buf: list[str] = []

    def flush_buf() -> None:
        nonlocal buf
        chunk = normalize_latex("\n".join(buf).strip())
        buf = []
        if not chunk:
            return
        if current_title and "worked example" in current_title.lower():
            btype = "worked_example"
        elif chunk.startswith(">"):
            btype = "callout_tip"
        elif chunk.startswith("$$") and chunk.endswith("$$") and chunk.count("$$") == 2:
            btype = "formula"
        else:
            btype = "concept_prose"
        blocks.append({
            "block_type": btype,
            "title": current_title,
            "content_markdown": chunk,
            "structured_data": {},
        })

    while i < len(lines):
        line = lines[i]
        stripped = line.strip()

        # Markdown table block
        if stripped.startswith("|") and i + 1 < len(lines) and "|" in lines[i + 1]:
            flush_buf()
            tbl_lines = []
            while i < len(lines) and lines[i].strip().startswith("|"):
                tbl_lines.append(lines[i])
                i += 1
            parsed_tbl = _parse_markdown_table(tbl_lines)
            if parsed_tbl:
                blocks.append({
                    "block_type": "table",
                    "title": current_title,
                    "content_markdown": "\n".join(tbl_lines).strip(),
                    "structured_data": parsed_tbl,
                })
            else:
                buf.extend(tbl_lines)
            continue

        # Heading starts a new logical block
        hm = re.match(r"^(#{1,4})\s+(.+)$", stripped)
        if hm:
            flush_buf()
            current_title = hm.group(2).strip()
            i += 1
            continue

        # Blank line separates paragraphs unless inside a Formula/Concept/Note/Worked Example section
        keep_grouped = bool(
            current_title and any(k in current_title.lower() for k in ("worked example", "formula", "concept", "note"))
        )
        if not stripped and buf and not keep_grouped:
            flush_buf()
            i += 1
            continue

        buf.append(line)
        i += 1

    flush_buf()
    return blocks


def parse_page_to_structured_json(
    item_meta: dict,
    page_input: dict,
    raw_text: str,
    vlm_meta: dict,
    book_dir: str,
) -> dict[str, Any]:
    """Convert validated VLM Markdown output into strict structured page JSON with cropped figures."""
    header, printed_page, sections, body = _extract_meta_lines(raw_text)
    page_number = page_input["page_number"]
    fig_counter = [0]

    # Extract all figures first and crop from page image
    fig_blocks, body_no_figs = _extract_figures_from_chunk(
        body, page_input, book_dir, page_number, fig_counter
    )

    blocks: list[dict] = []
    # Check if page contains ## Q... or ## ConceptNote: markers
    q_matches = list(Q_HEADER_RE.finditer(body_no_figs))
    if q_matches:
        prefix = body_no_figs[: q_matches[0].start()].strip()
        if prefix:
            for cn_chunk in re.split(r"(?=^##\s+ConceptNote:)", prefix, flags=re.M):
                cn_chunk = cn_chunk.strip()
                if not cn_chunk:
                    continue
                cn_m = CONCEPT_NOTE_RE.match(cn_chunk)
                if cn_m:
                    cn_body = cn_chunk[cn_m.end() :].strip()
                    cn_title = cn_m.group(1).strip() or "Concept Note"
                    for sub_blk in _parse_prose_and_tables(cn_body):
                        if sub_blk["block_type"] == "concept_prose":
                            sub_blk["block_type"] = "callout_tip"
                            sub_blk["title"] = sub_blk["title"] or cn_title
                        blocks.append(sub_blk)
                else:
                    blocks.extend(_parse_prose_and_tables(cn_chunk))

        for idx, qm in enumerate(q_matches):
            end_pos = q_matches[idx + 1].start() if idx + 1 < len(q_matches) else len(body_no_figs)
            q_body = body_no_figs[qm.end() : end_pos].strip()
            # Split trailing ## ConceptNote: inside a Q block if a mid-page Topic/Formula section appears
            parts = re.split(r"(?=^##\s+ConceptNote:)", q_body, flags=re.M)
            blocks.append(_parse_qa_item(qm.group(1), parts[0].strip(), item_meta["collection"]))
            for extra_cn in parts[1:]:
                cn_m = CONCEPT_NOTE_RE.match(extra_cn.strip())
                if cn_m:
                    blocks.append({
                        "block_type": "callout_tip",
                        "title": cn_m.group(1).strip() or "Concept Note",
                        "content_markdown": normalize_latex(extra_cn.strip()[cn_m.end() :].strip()),
                        "structured_data": {},
                    })
    else:
        if item_meta.get("collection") in ("admission_question_bank", "main_book_solution"):
            blocks.extend(_parse_compact_qa_blocks(body_no_figs, item_meta["collection"]))
        else:
            blocks.extend(_parse_prose_and_tables(body_no_figs))

    if not blocks and body_no_figs.strip():
        blocks.append({
            "block_type": "concept_prose",
            "title": sections[-1] if sections else header,
            "content_markdown": normalize_latex(body_no_figs.strip()),
            "structured_data": {},
        })

    blocks.extend(fig_blocks)

    # Assign deterministic IDs and verify math delimiter balance
    balanced_issues = 0
    for idx, blk in enumerate(blocks):
        blk["id"] = make_block_id(item_meta["drive_file_id"], page_number, idx)
        if not has_balanced_math_delimiters(blk.get("content_markdown", "")):
            balanced_issues += 1

    raw_md_clean = normalize_latex(body)
    return {
        "page_number": page_number,
        "printed_page_number": printed_page,
        "page_header": header,
        "section_hierarchy": sections,
        "extraction_mode": page_input["mode"],
        "image_dimensions": {"width": page_input["width"], "height": page_input["height"]},
        "raw_markdown": raw_md_clean,
        "blocks": blocks,
        "quality_flags": {
            "math_delimiter_warnings": balanced_issues,
            "block_count": len(blocks),
            "figure_count": len(fig_blocks),
            "vlm_endpoint": vlm_meta.get("endpoint"),
            "vlm_model": vlm_meta.get("model"),
            "elapsed_sec": vlm_meta.get("elapsed_sec"),
            "eval_count": vlm_meta.get("eval_count"),
        },
    }


def build_blank_page_json(page_input: dict) -> dict[str, Any]:
    """Create minimal structured JSON record for skipped blank pages."""
    return {
        "page_number": page_input["page_number"],
        "printed_page_number": None,
        "page_header": None,
        "section_hierarchy": [],
        "extraction_mode": "blank",
        "image_dimensions": {"width": page_input["width"], "height": page_input["height"]},
        "raw_markdown": "",
        "blocks": [],
        "quality_flags": {
            "math_delimiter_warnings": 0,
            "block_count": 0,
            "figure_count": 0,
        },
    }


def assemble_and_audit_book(
    item_meta: dict,
    page_jsons: list[dict],
    book_dir: str,
    total_pages: int,
    failed_pages: list[int],
) -> tuple[bool, str, str]:
    """Merge sorted page JSONs into book.json and run final QA checks."""
    pages_sorted = sorted(page_jsons, key=lambda p: p["page_number"])
    block_counts: dict[str, int] = {}
    total_blocks = 0
    total_figures = 0
    blank_pages = 0

    for p in pages_sorted:
        if p.get("extraction_mode") == "blank":
            blank_pages += 1
        for b in p.get("blocks", []):
            bt = b.get("block_type", "unknown")
            block_counts[bt] = block_counts.get(bt, 0) + 1
            total_blocks += 1
            if bt == "diagram":
                total_figures += 1

    book_doc = {
        "schema_version": "1.0.0",
        "book_meta": {
            "drive_file_id": item_meta["drive_file_id"],
            "collection": item_meta["collection"],
            "subject": item_meta["subject"],
            "edition": item_meta["edition"],
            "priority_score": item_meta["priority_score"],
            "path_parts": item_meta["path_parts"],
            "filename": item_meta["filename"],
            "sha256": item_meta.get("sha256"),
            "total_pages": total_pages,
            "parsed_pages": len(pages_sorted) - blank_pages,
            "blank_pages": blank_pages,
            "failed_pages": failed_pages,
            "total_blocks": total_blocks,
            "block_counts_by_type": block_counts,
            "total_figures": total_figures,
        },
        "pages": pages_sorted,
    }

    out_path = os.path.join(book_dir, "book.json")
    tmp_out = out_path + ".tmp"
    with open(tmp_out, "w", encoding="utf-8") as f:
        json.dump(book_doc, f, ensure_ascii=False, indent=2)
    # Verify round-trip JSON integrity before replacing
    with open(tmp_out, "r", encoding="utf-8") as f:
        json.load(f)
    os.replace(tmp_out, out_path)

    # Chapter-by-chapter JSON export
    chapters_dir = os.path.join(book_dir, "chapters")
    os.makedirs(chapters_dir, exist_ok=True)
    current_chapter_title = "Prelims_and_Frontmatter"
    current_chapter_pages = []
    chapter_idx = 1

    for p in pages_sorted:
        new_title = None
        if p.get("section_hierarchy"):
            new_title = p["section_hierarchy"][0]
        else:
            for b in p.get("blocks", []):
                if b.get("block_type") == "heading" and b.get("level") in (1, 2):
                    t = b.get("text", "").strip()
                    if any(kw in t for kw in ["অধ্যায়", "অধ্যায়", "Chapter", "পত্র", "বিভাগ", "Unit", "রসায়ন", "পদার্থ", "গণিত", "জীববিজ্ঞান"]):
                        new_title = t
                        break

        if new_title and new_title != current_chapter_title and current_chapter_pages:
            ch_doc = {
                "chapter_index": chapter_idx,
                "title": current_chapter_title,
                "page_count": len(current_chapter_pages),
                "pages": current_chapter_pages,
            }
            safe_ch_name = re.sub(r'[^\w\s\u0980-\u09FF-]', '_', current_chapter_title)[:40].strip()
            ch_file = os.path.join(chapters_dir, f"ch_{chapter_idx:02d}_{safe_ch_name}.json")
            with open(ch_file, "w", encoding="utf-8") as cf:
                json.dump(ch_doc, cf, ensure_ascii=False, indent=2)
            chapter_idx += 1
            current_chapter_title = new_title
            current_chapter_pages = [p]
        else:
            if new_title and not current_chapter_pages:
                current_chapter_title = new_title
            current_chapter_pages.append(p)

    if current_chapter_pages:
        ch_doc = {
            "chapter_index": chapter_idx,
            "title": current_chapter_title,
            "page_count": len(current_chapter_pages),
            "pages": current_chapter_pages,
        }
        safe_ch_name = re.sub(r'[^\w\s\u0980-\u09FF-]', '_', current_chapter_title)[:40].strip()
        ch_file = os.path.join(chapters_dir, f"ch_{chapter_idx:02d}_{safe_ch_name}.json")
        with open(ch_file, "w", encoding="utf-8") as cf:
            json.dump(ch_doc, cf, ensure_ascii=False, indent=2)

    qa_ok = (len(failed_pages) == 0) and (len(pages_sorted) == total_pages)
    summary = f"pages={len(pages_sorted)}/{total_pages}, blocks={total_blocks}, figures={total_figures}, failed={len(failed_pages)}"
    return qa_ok, out_path, summary
```

#### `local_ultra_parser.py` (1,066 lines)

**Path:** `D:\Prep404\Prep404_Datasets\Books\aapathshala_parser\local_ultra_parser.py`

```python
"""PREP404 Local Ultra-Fast 5-Tier PDF Parser (100% Free, Device-Only).

Designed specifically for:
  - Intel Core i9-13900H (multi-core CPU fast-path for Unicode & Bijoy/SutonnyMJ)
  - NVIDIA RTX 4060 Laptop GPU (8 GB VRAM, batched compact OCR model)
  - 16 GB RAM (bounded queues, lazy on-demand slicing, zero full-book RAM bloat)
  - SQLite WAL state + Zstd compressed output (no millions of tiny NTFS files)
  - Built-in Battery & GPU Thermal Guard for safe overnight/multi-day runs

Usage:
  # 1) Test on a local folder (offline, instant):
  python -u local_ultra_parser.py --local-dir "D:\\Books\\Biology" --max-books 3

  # 2) Run CPU-only pass across the manifest (blasts through all digital Unicode + Bijoy PDFs):
  python -u local_ultra_parser.py --cpu-only --max-books 50

  # 3) Run full 5-tier pipeline on deduplicated manifest (plug in charger first!):
  python -u local_ultra_parser.py --model qwen3-vl:2b --gpu-workers 2

  # 4) Inspect live SQLite stats & deduplication savings:
  python -u local_ultra_parser.py --stats
"""

from __future__ import annotations

import argparse
import base64
import compression.zstd as zstd
import concurrent.futures
import datetime
import hashlib
import json
import os
import queue
import re
import sqlite3
import subprocess
import sys
import threading
import time
import urllib.error
import urllib.request
from typing import Any

import numpy as np
import pymupdf
from PIL import Image, ImageOps

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
if SCRIPT_DIR not in sys.path:
    sys.path.insert(0, SCRIPT_DIR)

from bijoy_decoder import count_pdf_watermark_xrefs, extract_page_cpu
from cloud_tracker import CloudTracker
from config import MANIFEST_PATH, OUTPUT_DIR, TMP_DIR, ensure_dirs
from downloader import cleanup_temp_file, compute_sha256, download_drive_pdf

LOCAL_OLLAMA_URL = "http://127.0.0.1:11434"
DB_PATH = os.path.join(OUTPUT_DIR, "ultra_local_state.db")
CATALOG_46K_PATH = os.path.join(OUTPUT_DIR, "full_46k_library_catalog.json")
ZSTD_OUT_DIR = os.path.join(OUTPUT_DIR, "_ultra_zstd")

# Collection priority weights (higher = parsed first)
COLLECTION_PRIORITY = {
    "admission_question_bank": 100,
    "main_book_11_12": 95,
    "main_book_solution": 90,
    "সকল_লেখকের_মুল_বই_-_নতুন_বই": 88,
    "মূল_বই_অনুশীলনী_MCQ_ও_গাণিতিক_সমাধা": 86,
    "দাগানো_মূল_বই_-_Dagano_Boi": 85,
    "মেডিকেল_প্রস্তুতির_বই_-_ম্যাটারিয়াল": 82,
    "মেডিকেল_মডেল_টেস্ট_-_প্র্যাক্টিস": 80,
    "ভার্সিটি_প্রস্তুতির_বই_-_ম্যাটারিয়া": 80,
    "একাডেমিক_পড়াশোনা_-_বোর্ড_পরীক্ষার_প": 78,
    "ডেইলি_এবং_সাপ্তাহিক_পরীক্ষা_প্রশ্ন_": 75,
    "কোর্স_ম্যাটারিয়ালস_-_অধ্যায়ভিত্তিক_": 70,
    "ক্লাস_নোট_-_লেকচার_শীট": 65,
    "ফর্মুলা_ও_শর্টকাট_ট্রিক্স": 65,
    "কুইক_রিভিশন_-_লাস্ট_নাইট_ফাইট": 62,
    "এডভান্সড_ম্যাটারিয়ালস_-_India_NCERT": 60,
    "বাংলা_ইংরেজি_জিকে_বই_-_ম্যাটারিয়ালস": 55,
    "এডমিশন_সার্কুলারস_বিজ্ঞপ্তি_ও_নোটিশ": 20,
    "সাহিত্যসমগ্র_-_Everyting": 15,
    "আর্কাইভ_সেকশন_-_আগের_সবকিছু": 10,
}

OCR_PROMPT_COMPACT = (
    "Transcribe ALL visible text, formulas (LaTeX $...$ or $$...$$), tables (Markdown), "
    "MCQs with options, answers, and exam tags verbatim in the original language. "
    "Keep Bengali strictly in Bengali Unicode (never translate). "
    "NEVER output \\documentclass, \\usepackage, or \\begin{document}. "
    "If blank or pure decorative cover with no readable text, output: NONE. "
    "Stop immediately after the last printed line."
)

OCR_PROMPT_SLICE = (
    "Transcribe EVERY visible word, question, option, formula (LaTeX $...$), and answer "
    "in this cropped page section verbatim in its original language (keep Bengali strictly in Bengali Unicode). "
    "NEVER output NONE unless the image is completely white/empty. NEVER output \\documentclass."
)

GLM_OCR_PROMPT = "Text Recognition:"
PADDLE_OCR_PROMPT = "OCR:"
PADDLE_SPOTTING_PROMPT = "Spotting:"

BOILERPLATE_RE = re.compile(
    r"\\documentclass|\\begin\{document\}|\\usepackage|\\end\{document\}", re.I
)
REPEAT_LOOP_RE = re.compile(r"([^\n]{10,60})\1{4,}|0{25,}")
# Catch non-Bengali Indic script drift (exclude U+0964 '।' and U+0965 '॥' which Bengali shares!)
NON_BENGALI_INDIC_RE = re.compile(r"[\u0900-\u0963\u0966-\u097F\u0A00-\u0D7F]")


# ---------------------------------------------------------------------------
# 1. Hardware Thermal & Battery Guard
# ---------------------------------------------------------------------------

def check_laptop_health(max_gpu_temp: int = 85, allow_battery: bool = False) -> tuple[bool, str]:
    """Ensure laptop is on AC power (unless overridden) and GPU temp is safe."""
    if not allow_battery:
        try:
            out = subprocess.check_output(
                [
                    "powershell",
                    "-NoProfile",
                    "-Command",
                    "(Get-CimInstance Win32_Battery | Select-Object -First 1).BatteryStatus",
                ],
                text=True,
                timeout=4,
            ).strip()
            # BatteryStatus == 1 means discharging (unplugged)
            if out == "1":
                return False, "unplugged_on_battery"
        except Exception:
            pass

    try:
        out = subprocess.check_output(
            ["nvidia-smi", "--query-gpu=temperature.gpu,pstate", "--format=csv,noheader,nounits"],
            text=True,
            timeout=4,
        ).strip()
        if out:
            parts = [x.strip() for x in out.splitlines()[0].split(",")]
            temp = int(parts[0])
            if temp >= max_gpu_temp:
                return False, f"gpu_hot_{temp}C"
    except Exception:
        pass
    return True, "ok"


# ---------------------------------------------------------------------------
# 2. SQLite WAL State Store (Crash-Safe, Zero File Explosion, Deduplicated)
# ---------------------------------------------------------------------------

class UltraStateDB:
    def __init__(self, db_path: str = DB_PATH):
        os.makedirs(os.path.dirname(db_path), exist_ok=True)
        self.db_path = db_path
        self._lock = threading.Lock()
        self.conn = sqlite3.connect(db_path, check_same_thread=False, timeout=30.0)
        self.conn.execute("PRAGMA journal_mode=WAL;")
        self.conn.execute("PRAGMA synchronous=NORMAL;")
        self.conn.execute("PRAGMA temp_store=MEMORY;")
        self._init_schema()

    def _init_schema(self) -> None:
        with self._lock:
            self.conn.executescript(
                """
                CREATE TABLE IF NOT EXISTS books (
                    drive_file_id TEXT PRIMARY KEY,
                    filename TEXT NOT NULL,
                    collection TEXT NOT NULL,
                    book_slug TEXT NOT NULL,
                    size_bytes INTEGER DEFAULT 0,
                    dedup_key TEXT,
                    sha256 TEXT,
                    priority INTEGER DEFAULT 50,
                    local_source_path TEXT,
                    status TEXT DEFAULT 'pending',
                    total_pages INTEGER DEFAULT 0,
                    cpu_pages INTEGER DEFAULT 0,
                    bijoy_pages INTEGER DEFAULT 0,
                    vision_pages INTEGER DEFAULT 0,
                    blank_pages INTEGER DEFAULT 0,
                    output_path TEXT,
                    elapsed_sec REAL DEFAULT 0,
                    error TEXT,
                    updated_at TEXT
                );
                CREATE INDEX IF NOT EXISTS idx_books_status_prio ON books(status, priority DESC);
                CREATE INDEX IF NOT EXISTS idx_books_sha256 ON books(sha256);
                CREATE INDEX IF NOT EXISTS idx_books_dedup ON books(dedup_key);

                CREATE TABLE IF NOT EXISTS page_cache (
                    page_hash TEXT PRIMARY KEY,
                    raw_text_zstd BLOB NOT NULL,
                    mode TEXT NOT NULL,
                    model TEXT NOT NULL,
                    char_count INTEGER NOT NULL,
                    created_at TEXT NOT NULL
                );
                """
            )
            self.conn.commit()

    def sync_from_manifest(self) -> dict[str, int]:
        """Import manifest.json + 46k catalog sizes, automatically flagging exact duplicates."""
        if not os.path.exists(MANIFEST_PATH):
            return {"imported": 0, "duplicates_skipped": 0}

        id_to_size: dict[str, int] = {}
        if os.path.exists(CATALOG_46K_PATH):
            try:
                with open(CATALOG_46K_PATH, "r", encoding="utf-8") as f:
                    for b in json.load(f):
                        fid = b.get("drive_file_id")
                        if fid:
                            id_to_size[fid] = int(b.get("size_bytes") or 0)
            except Exception:
                pass

        with open(MANIFEST_PATH, "r", encoding="utf-8") as f:
            manifest = json.load(f)

        items = manifest.get("items", [])
        seen_dedup: set[str] = set()
        # Pre-seed seen keys from already-present non-duplicate books in DB
        with self._lock:
            for (dk,) in self.conn.execute(
                "SELECT dedup_key FROM books WHERE dedup_key IS NOT NULL AND status != 'duplicate'"
            ):
                seen_dedup.add(dk)

        rows = []
        dups = 0
        now = datetime.datetime.now().isoformat()
        for it in items:
            fn = (it.get("filename") or "").strip()
            if not fn.lower().endswith(".pdf"):
                continue
            fid = it["drive_file_id"]
            col = it.get("collection") or "uncategorized"
            slug = it.get("book_slug") or fid
            sz = id_to_size.get(fid, 0)
            dedup_key = f"{fn.lower()}::{sz}" if sz > 0 else f"{fn.lower()}::{fid}"
            prio = COLLECTION_PRIORITY.get(col, 40)
            orig_status = it.get("status", "pending")
            if orig_status == "completed":
                status = "completed"
                seen_dedup.add(dedup_key)
            elif dedup_key in seen_dedup:
                status = "duplicate"
                dups += 1
            else:
                status = "pending"
                seen_dedup.add(dedup_key)

            rows.append(
                (
                    fid,
                    fn,
                    col,
                    slug,
                    sz,
                    dedup_key,
                    prio,
                    it.get("local_source_path"),
                    status,
                    it.get("total_pages") or 0,
                    it.get("output_json"),
                    now,
                )
            )

        with self._lock:
            self.conn.executemany(
                """
                INSERT OR IGNORE INTO books
                (drive_file_id, filename, collection, book_slug, size_bytes, dedup_key,
                 priority, local_source_path, status, total_pages, output_path, updated_at)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                """,
                rows,
            )
            self.conn.commit()
        return {"imported": len(rows), "duplicates_skipped": dups}

    def sync_from_sheet(self, tracker: CloudTracker) -> dict[str, int]:
        """Pull all 28k+ live statuses from the Google Sheet and reconcile SQLite."""
        if not tracker or not tracker.enabled:
            return {"sheet_rows": 0, "marked_completed": 0}
        sheet = tracker.refresh_cache(force=True)
        if not sheet:
            return {"sheet_rows": 0, "marked_completed": 0}

        now = datetime.datetime.now().isoformat()
        completed_ids = [
            (
                int(v.get("total_pages") or 0),
                v.get("drive_url") or "",
                now,
                fid,
            )
            for fid, v in sheet.items()
            if (v.get("status") or "").upper() == "COMPLETED"
        ]
        with self._lock:
            self.conn.executemany(
                """
                UPDATE books
                SET status='completed',
                    total_pages=CASE WHEN ? > 0 THEN ? ELSE total_pages END,
                    output_path=CASE WHEN ? != '' THEN ? ELSE output_path END,
                    updated_at=?
                WHERE drive_file_id=? AND status != 'completed'
                """,
                [(tp, tp, out, out, ts, fid) for (tp, out, ts, fid) in completed_ids],
            )
            self.conn.commit()
        return {"sheet_rows": len(sheet), "marked_completed": len(completed_ids)}

    def find_completed_by_sha256(self, sha256: str) -> str | None:
        with self._lock:
            row = self.conn.execute(
                "SELECT output_path FROM books WHERE sha256 = ? AND status = 'completed' LIMIT 1",
                (sha256,),
            ).fetchone()
            return row[0] if row else None

    def get_cached_page(self, page_hash: str) -> dict[str, Any] | None:
        with self._lock:
            row = self.conn.execute(
                "SELECT raw_text_zstd, mode, model, char_count FROM page_cache WHERE page_hash = ?",
                (page_hash,),
            ).fetchone()
        if not row:
            return None
        return {
            "raw_text": zstd.decompress(row[0]).decode("utf-8"),
            "extraction_mode": f"cache:{row[1]}",
            "model": row[2],
            "char_count": row[3],
        }

    def put_cached_page(self, page_hash: str, raw_text: str, mode: str, model: str) -> None:
        blob = zstd.compress(raw_text.encode("utf-8"), level=3)
        now = datetime.datetime.now().isoformat()
        with self._lock:
            self.conn.execute(
                """
                INSERT OR REPLACE INTO page_cache
                (page_hash, raw_text_zstd, mode, model, char_count, created_at)
                VALUES (?, ?, ?, ?, ?, ?)
                """,
                (page_hash, blob, mode, model, len(raw_text), now),
            )
            self.conn.commit()

    def fetch_next_books(self, limit: int = 20, collection: str | None = None, include_gpu_pending: bool = True) -> list[dict]:
        statuses = "('pending', 'gpu_pending')" if include_gpu_pending else "('pending')"
        with self._lock:
            if collection:
                cur = self.conn.execute(
                    f"""
                    SELECT drive_file_id, filename, collection, book_slug, local_source_path, size_bytes
                    FROM books
                    WHERE status IN {statuses} AND collection = ?
                    ORDER BY priority DESC, size_bytes ASC
                    LIMIT ?
                    """,
                    (collection, limit),
                )
            else:
                cur = self.conn.execute(
                    f"""
                    SELECT drive_file_id, filename, collection, book_slug, local_source_path, size_bytes
                    FROM books
                    WHERE status IN {statuses}
                    ORDER BY priority DESC, size_bytes ASC
                    LIMIT ?
                    """,
                    (limit,),
                )
            cols = [d[0] for d in cur.description]
            return [dict(zip(cols, r)) for r in cur.fetchall()]

    def mark_book(
        self,
        fid: str,
        status: str,
        *,
        sha256: str | None = None,
        total_pages: int = 0,
        cpu_pages: int = 0,
        bijoy_pages: int = 0,
        vision_pages: int = 0,
        blank_pages: int = 0,
        output_path: str | None = None,
        elapsed_sec: float = 0.0,
        error: str | None = None,
    ) -> None:
        now = datetime.datetime.now().isoformat()
        with self._lock:
            self.conn.execute(
                """
                UPDATE books
                SET status=?, sha256=COALESCE(?, sha256), total_pages=?, cpu_pages=?,
                    bijoy_pages=?, vision_pages=?, blank_pages=?, output_path=?,
                    elapsed_sec=?, error=?, updated_at=?
                WHERE drive_file_id=?
                """,
                (
                    status,
                    sha256,
                    total_pages,
                    cpu_pages,
                    bijoy_pages,
                    vision_pages,
                    blank_pages,
                    output_path,
                    elapsed_sec,
                    error,
                    now,
                    fid,
                ),
            )
            self.conn.commit()

    def print_stats(self) -> None:
        with self._lock:
            rows = self.conn.execute(
                "SELECT status, COUNT(*), COALESCE(SUM(total_pages),0), COALESCE(SUM(cpu_pages),0), "
                "COALESCE(SUM(bijoy_pages),0), COALESCE(SUM(vision_pages),0) FROM books GROUP BY status"
            ).fetchall()
            cache_cnt = self.conn.execute("SELECT COUNT(*) FROM page_cache").fetchone()[0]
        print("\n=== ULTRA LOCAL PARSER SQLITE STATS ===")
        print(f"DB: {self.db_path} | Cached unique pages: {cache_cnt:,}")
        for status, cnt, tot, cpu, bij, vis in rows:
            print(f"  {status:14s}: {cnt:6,d} books | pages={tot:8,d} (unicode={cpu:,}, bijoy={bij:,}, vision={vis:,})")


# ---------------------------------------------------------------------------
# 3. Image Rendering, Perceptual Deduplication & Compact GPU OCR Client
# ---------------------------------------------------------------------------

def compute_image_dhash(im_gray: Image.Image) -> str:
    """Fast 64-bit difference hash to skip duplicate scanned pages across books."""
    small = im_gray.resize((9, 8), Image.Resampling.BILINEAR)
    arr = np.asarray(small, dtype=np.int16)
    diff = arr[:, 1:] > arr[:, :-1]
    bits = 0
    for b in diff.flatten():
        bits = (bits << 1) | int(b)
    return f"dhash:{bits:016x}"


def render_page_for_ocr(
    page: pymupdf.Page,
    watermark_xrefs: set[int],
    max_edge: int = 1280,
    clip_rect: pymupdf.Rect | None = None,
) -> tuple[str, str, bool]:
    """Strip repeated watermarks, render 1 clean JPEG (lazy!), return (b64, dhash, is_blank)."""
    for im in page.get_image_info(xrefs=True):
        xr = im.get("xref")
        if xr and xr in watermark_xrefs:
            try:
                page.delete_image(xr)
            except Exception:
                pass

    rect = clip_rect or page.rect
    max_pt = max(float(rect.width), float(rect.height), 1.0)
    scale = min(2.0, float(max_edge) / max_pt)
    pix = page.get_pixmap(clip=clip_rect, matrix=pymupdf.Matrix(scale, scale))
    im_rgb = Image.frombytes("RGB", (pix.width, pix.height), pix.samples)
    im_gray = im_rgb.convert("L")
    arr = np.asarray(im_gray)

    # Fast blank check
    dark_ratio = float((arr < 210).sum()) / max(float(arr.size), 1.0)
    if float(np.std(arr)) < 4.5 or dark_ratio < 0.0015:
        return "", "", True

    # Gently boost dim phone/camera scans without altering bright scans
    if float(np.mean(arr)) < 185.0:
        im_rgb = ImageOps.autocontrast(im_rgb, cutoff=0.5)

    dhash = compute_image_dhash(im_gray)
    from io import BytesIO

    buf = BytesIO()
    im_rgb.save(buf, format="JPEG", quality=84, optimize=True)
    b64 = base64.b64encode(buf.getvalue()).decode("ascii")
    return b64, dhash, False


def call_local_ocr(
    b64_img: str,
    model: str,
    num_ctx: int = 6144,
    timeout_sec: int = 180,
    is_slice: bool = False,
) -> tuple[str, float, str]:
    """Call local Ollama with model-specific prompt and repetition penalty."""
    ml = model.lower()
    if "glm-ocr" in ml:
        prompt = GLM_OCR_PROMPT
    elif "paddleocr-vl-bangla" in ml:
        prompt = PADDLE_SPOTTING_PROMPT
    elif "paddleocr" in ml:
        prompt = PADDLE_OCR_PROMPT
    else:
        prompt = OCR_PROMPT_SLICE if is_slice else OCR_PROMPT_COMPACT

    payload = {
        "model": model,
        "messages": [{"role": "user", "content": prompt, "images": [b64_img]}],
        "think": False,
        "options": {
            "num_ctx": num_ctx,
            "temperature": 0.0,
            "repeat_penalty": 1.06,
            "num_predict": 4096,
        },
        "stream": True,
    }
    t0 = time.perf_counter()
    req = urllib.request.Request(
        f"{LOCAL_OLLAMA_URL}/api/chat",
        data=json.dumps(payload).encode("utf-8"),
        headers={"Content-Type": "application/json"},
    )
    chunks: list[str] = []
    done_reason = ""
    try:
        with urllib.request.urlopen(req, timeout=timeout_sec) as resp:
            for line in resp:
                line = line.strip()
                if not line:
                    continue
                try:
                    c = json.loads(line.decode("utf-8", errors="ignore"))
                    piece = c.get("message", {}).get("content", "")
                    if piece:
                        chunks.append(piece)
                    if c.get("done"):
                        done_reason = c.get("done_reason", "stop")
                        break
                except Exception:
                    continue
        return "".join(chunks).strip(), round(time.perf_counter() - t0, 2), done_reason
    except Exception as exc:
        return f"ERROR: {str(exc)[:100]}", round(time.perf_counter() - t0, 2), "error"


def needs_escalation(text: str, done_reason: str) -> tuple[bool, str]:
    """Fast deterministic QC check to decide whether a Tier-3 OCR output needs retry/escalation."""
    if text.startswith("ERROR:"):
        return True, "error"
    if done_reason == "length":
        return True, "truncated"
    if BOILERPLATE_RE.search(text):
        return True, "latex_boilerplate"
    if REPEAT_LOOP_RE.search(text):
        return True, "repetition_loop"
    if len(NON_BENGALI_INDIC_RE.findall(text)) >= 15:
        return True, "non_bengali_indic_drift"
    return False, "ok"


# ---------------------------------------------------------------------------
# 4. End-to-End 5-Tier Book Processor
# ---------------------------------------------------------------------------

def process_single_pdf(
    pdf_path: str,
    book_meta: dict[str, Any],
    db: UltraStateDB,
    *,
    model: str,
    fallback_model: str,
    gpu_workers: int,
    cpu_only: bool,
    compat_book_json: bool,
    allow_battery: bool,
    tracker: CloudTracker | None = None,
) -> bool:
    fid = book_meta["drive_file_id"]
    filename = book_meta["filename"]
    col = book_meta["collection"]
    slug = book_meta["book_slug"]

    t_book = time.perf_counter()
    sha256, _ = compute_sha256(pdf_path)

    # Tier 0b: SHA-256 content deduplication
    existing_out = db.find_completed_by_sha256(sha256)
    if existing_out and os.path.exists(existing_out):
        print(f"  ♻️ [SHA256 DEDUP] {filename} identical to {os.path.basename(existing_out)} — skipped!", flush=True)
        db.mark_book(fid, "duplicate", sha256=sha256, output_path=existing_out)
        if tracker and tracker.enabled:
            tracker.mark_completed(fid, total_pages=0, completed_pages=0, output_json=existing_out)
        return True

    doc = pymupdf.open(pdf_path)
    total_pages = len(doc)
    wm_xrefs = count_pdf_watermark_xrefs(doc)

    # Pass 1 (CPU): Classify ALL pages & extract Tier 1 (Unicode) + Tier 2 (Bijoy) immediately!
    t_cpu0 = time.perf_counter()
    pages_out: list[dict[str, Any] | None] = [None] * total_pages
    vision_indices: list[int] = []
    cpu_cnt = bijoy_cnt = blank_cnt = cache_hits = 0

    for idx in range(total_pages):
        pno = idx + 1
        res = extract_page_cpu(doc, idx, wm_xrefs)
        mode = res["mode"]
        if mode in ("digital_unicode", "digital_bijoy"):
            if mode == "digital_bijoy":
                bijoy_cnt += 1
            else:
                cpu_cnt += 1
            pages_out[idx] = {
                "page_number": pno,
                "raw_text": res["text"],
                "is_blank_or_cover": False,
                "char_count": len(res["text"]),
                "extraction_mode": mode,
                "model": "pymupdf_bijoy_cpu" if mode == "digital_bijoy" else "pymupdf_unicode_cpu",
                "node": "local_i9_cpu",
                "elapsed_sec": 0.005,
                "extracted_at": datetime.datetime.now().isoformat(),
            }
        elif mode == "blank":
            blank_cnt += 1
            pages_out[idx] = {
                "page_number": pno,
                "raw_text": "NONE",
                "is_blank_or_cover": True,
                "char_count": 0,
                "extraction_mode": "blank_cpu",
                "model": "pymupdf_blank",
                "node": "local_i9_cpu",
                "elapsed_sec": 0.002,
                "extracted_at": datetime.datetime.now().isoformat(),
            }
        else:
            vision_indices.append(idx)

    cpu_dt = round(time.perf_counter() - t_cpu0, 2)
    print(
        f"📖 [{filename}] {total_pages}p | CPU solved {cpu_cnt + bijoy_cnt + blank_cnt}/{total_pages} "
        f"(unicode={cpu_cnt}, bijoy={bijoy_cnt}, blank={blank_cnt}) in {cpu_dt}s | GPU needed: {len(vision_indices)}p",
        flush=True,
    )

    if cpu_only and vision_indices:
        doc.close()
        db.mark_book(
            fid,
            "gpu_pending",
            sha256=sha256,
            total_pages=total_pages,
            cpu_pages=cpu_cnt,
            bijoy_pages=bijoy_cnt,
            blank_pages=blank_cnt,
        )
        print(f"   ⏭️ [--cpu-only] Marked gpu_pending ({len(vision_indices)} scan pages) for GPU pass.", flush=True)
        return False

    # Pass 2 (Tier 3 + Tier 4 GPU): Lazy bounded producer-consumer queue so RAM stays tiny!
    vision_done = 0
    if vision_indices:
        while True:
            ok_hw, hw_reason = check_laptop_health(allow_battery=allow_battery)
            if ok_hw:
                break
            print(f"   🔋 [HARDWARE GUARD WAIT] {hw_reason} — sleeping 30s until AC power / GPU cools...", flush=True)
            time.sleep(30)

        # Producer renders pages into a small bounded queue (max 16 JPEGs in RAM at once)
        work_q: queue.Queue[tuple[int, str, str] | None] = queue.Queue(maxsize=max(8, gpu_workers * 4))
        doc_lock = threading.Lock()

        def producer() -> None:
            nonlocal blank_cnt, cache_hits
            for idx in vision_indices:
                with doc_lock:
                    b64, dhash, is_blank = render_page_for_ocr(doc[idx], wm_xrefs, max_edge=1280)
                if is_blank:
                    blank_cnt += 1
                    pages_out[idx] = {
                        "page_number": idx + 1,
                        "raw_text": "NONE",
                        "is_blank_or_cover": True,
                        "char_count": 0,
                        "extraction_mode": "blank_raster",
                        "model": "pillow_blank",
                        "node": "local_i9_cpu",
                        "elapsed_sec": 0.01,
                        "extracted_at": datetime.datetime.now().isoformat(),
                    }
                    continue
                cached = db.get_cached_page(dhash)
                if cached:
                    cache_hits += 1
                    pages_out[idx] = {
                        "page_number": idx + 1,
                        "raw_text": cached["raw_text"],
                        "is_blank_or_cover": cached["raw_text"].upper() == "NONE",
                        "char_count": cached["char_count"],
                        "extraction_mode": cached["extraction_mode"],
                        "model": cached["model"],
                        "node": "local_sqlite_cache",
                        "elapsed_sec": 0.001,
                        "extracted_at": datetime.datetime.now().isoformat(),
                    }
                    continue
                work_q.put((idx, b64, dhash))
            for _ in range(gpu_workers):
                work_q.put(None)

        def gpu_worker() -> None:
            nonlocal vision_done
            while True:
                item = work_q.get()
                if item is None:
                    work_q.task_done()
                    break
                idx, b64, dhash = item
                pno = idx + 1
                text, elapsed, done_reason = call_local_ocr(b64, model=model)
                used_model = model
                mode = "vision_tier3"

                # Tier 4 Auto-Heal & Escalation:
                # 1) If dark banner caused non-Bengali Indic script drift (e.g. Tamil), crop top 6% & retry on Tier 3 first!
                esc, esc_reason = needs_escalation(text, done_reason)
                if esc and esc_reason == "non_bengali_indic_drift":
                    print(f"   🔧 [SCRIPT GUARD] p{pno:03d} ({esc_reason}) -> cropping dark top banner & retrying {model}", flush=True)
                    with doc_lock:
                        pg = doc[idx]
                        pw, ph = float(pg.rect.width), float(pg.rect.height)
                        b_nb, _, _ = render_page_for_ocr(pg, wm_xrefs, max_edge=1280, clip_rect=pymupdf.Rect(0, ph * 0.06, pw, ph))
                    t_fix, e_fix, dr_fix = call_local_ocr(b_nb, model=model)
                    esc2, _ = needs_escalation(t_fix, dr_fix)
                    if not esc2:
                        text = t_fix
                        elapsed = round(elapsed + e_fix, 2)
                        mode = "vision_tier3_banner_crop"
                        esc = False

                # 1b) If dense page hit token ceiling (`truncated`) or `repetition_loop`, slice Top/Bottom
                #     on the SAME fast Tier-3 model first (avoids slow Ollama model-swap to fallback!).
                if esc and esc_reason in ("truncated", "repetition_loop"):
                    print(f"   ✂️ [TIER3 SLICE] p{pno:03d} ({esc_reason}) -> Top/Bottom on {model}", flush=True)
                    with doc_lock:
                        pg = doc[idx]
                        pw, ph = float(pg.rect.width), float(pg.rect.height)
                        b_top, _, _ = render_page_for_ocr(pg, wm_xrefs, max_edge=1280, clip_rect=pymupdf.Rect(0, 0, pw, ph * 0.54))
                        b_bot, _, _ = render_page_for_ocr(pg, wm_xrefs, max_edge=1280, clip_rect=pymupdf.Rect(0, ph * 0.46, pw, ph))
                    t_top, e1, dr1 = call_local_ocr(b_top, model=model)
                    t_bot, e2, dr2 = call_local_ocr(b_bot, model=model)
                    esc_t, _ = needs_escalation(t_top, dr1)
                    esc_b, _ = needs_escalation(t_bot, dr2)
                    if not esc_t and not esc_b:
                        text = f"{t_top}\n\n{t_bot}".strip()
                        elapsed = round(elapsed + e1 + e2, 2)
                        mode = "vision_tier3_sliced"
                        esc = False

                # 2) True Tier-4 Escalation: only if Tier-3 still failed after banner-crop / slicing
                if esc:
                    print(f"   ⚠️ [TIER4 ESCALATE] p{pno:03d} ({esc_reason}) -> {fallback_model} (sliced)", flush=True)
                    with doc_lock:
                        pg = doc[idx]
                        pw, ph = float(pg.rect.width), float(pg.rect.height)
                        b_top, _, _ = render_page_for_ocr(pg, wm_xrefs, max_edge=1280, clip_rect=pymupdf.Rect(0, 0, pw, ph * 0.54))
                        b_bot, _, _ = render_page_for_ocr(pg, wm_xrefs, max_edge=1280, clip_rect=pymupdf.Rect(0, ph * 0.46, pw, ph))
                    t_top, e1, _ = call_local_ocr(b_top, model=fallback_model, num_ctx=4096, is_slice=True)
                    t_bot, e2, _ = call_local_ocr(b_bot, model=fallback_model, num_ctx=4096, is_slice=True)
                    if not t_top.startswith("ERROR:") and not t_bot.startswith("ERROR:"):
                        t_top_c = "" if t_top.strip().upper() in ("NONE", "NONE.") else t_top.strip()
                        t_bot_c = "" if t_bot.strip().upper() in ("NONE", "NONE.") else t_bot.strip()
                        text = f"{t_top_c}\n\n{t_bot_c}".strip() or "NONE"
                        elapsed = round(elapsed + e1 + e2, 2)
                        used_model = fallback_model
                        mode = "vision_tier4_sliced"

                is_fail = text.startswith("ERROR:")
                if not is_fail and dhash:
                    db.put_cached_page(dhash, text, mode, used_model)

                pages_out[idx] = {
                    "page_number": pno,
                    "raw_text": text,
                    "is_blank_or_cover": (not is_fail) and (text.upper() in ("NONE", "NONE.", "BLANK", "")),
                    "char_count": len(text),
                    "extraction_mode": mode,
                    "model": used_model,
                    "node": "local_rtx4060",
                    "elapsed_sec": elapsed,
                    "extracted_at": datetime.datetime.now().isoformat(),
                }
                vision_done += 1
                print(
                    f"   {'❌' if is_fail else '✅'} p{pno:03d}/{total_pages:03d} [{used_model}] "
                    f"{elapsed:5.2f}s -> {len(text):4d} chars",
                    flush=True,
                )
                work_q.task_done()

        prod_t = threading.Thread(target=producer, daemon=True)
        prod_t.start()
        with concurrent.futures.ThreadPoolExecutor(max_workers=gpu_workers) as ex:
            futs = [ex.submit(gpu_worker) for _ in range(gpu_workers)]
            for f in futs:
                f.result()
        prod_t.join()

    doc.close()

    # Verify zero page errors
    errors = sum(1 for p in pages_out if not p or p.get("raw_text", "").startswith("ERROR:"))
    elapsed_book = round(time.perf_counter() - t_book, 2)
    if errors > 0:
        print(f"   ❌ [FAILED] {filename}: {errors}/{total_pages} pages errored.", flush=True)
        db.mark_book(fid, "failed", sha256=sha256, total_pages=total_pages, error=f"{errors} page errors")
        if tracker and tracker.enabled:
            tracker.mark_failed(fid, error_msg=f"{errors}/{total_pages} page errors")
        return False

    book_payload = {
        "drive_file_id": fid,
        "filename": filename,
        "collection": col,
        "book_slug": slug,
        "sha256": sha256,
        "total_pages": total_pages,
        "parsed_pages": len(pages_out),
        "total_chars": sum(p.get("char_count", 0) for p in pages_out if p),
        "cpu_pages": cpu_cnt,
        "bijoy_pages": bijoy_cnt,
        "vision_pages": vision_done,
        "cache_hits": cache_hits,
        "blank_pages": blank_cnt,
        "elapsed_seconds": elapsed_book,
        "compiled_at": datetime.datetime.now().isoformat(),
        "pipeline_version": "local_ultra_parser_v1.0",
        "pages": pages_out,
    }

    # Save compact Zstd-compressed JSON (typically 5x-8x smaller than raw JSON, 1 file per book!)
    os.makedirs(os.path.join(ZSTD_OUT_DIR, col), exist_ok=True)
    zst_path = os.path.join(ZSTD_OUT_DIR, col, f"{slug}.json.zst")
    raw_bytes = json.dumps(book_payload, ensure_ascii=False).encode("utf-8")
    with open(zst_path + ".tmp", "wb") as f:
        f.write(zstd.compress(raw_bytes, level=3))
    os.replace(zst_path + ".tmp", zst_path)

    final_out = zst_path
    if compat_book_json:
        book_dir = os.path.join(OUTPUT_DIR, col, slug)
        os.makedirs(book_dir, exist_ok=True)
        bj_path = os.path.join(book_dir, "book.json")
        with open(bj_path + ".tmp", "w", encoding="utf-8") as f:
            f.write(raw_bytes.decode("utf-8"))
        os.replace(bj_path + ".tmp", bj_path)
        final_out = bj_path

    db.mark_book(
        fid,
        "completed",
        sha256=sha256,
        total_pages=total_pages,
        cpu_pages=cpu_cnt,
        bijoy_pages=bijoy_cnt,
        vision_pages=vision_done,
        blank_pages=blank_cnt,
        output_path=final_out,
        elapsed_sec=elapsed_book,
    )
    if tracker and tracker.enabled:
        tracker.mark_completed(
            fid,
            total_pages=total_pages,
            completed_pages=total_pages,
            output_json=final_out,
        )
    pps = round(total_pages / max(elapsed_book, 0.01), 2)
    print(
        f"🎉 [DONE] {filename} | {total_pages}p in {elapsed_book}s ({pps} p/s) | "
        f"zstd={os.path.getsize(zst_path)//1024}KB | sheet=SYNCED -> {final_out}",
        flush=True,
    )
    return True


def main() -> None:
    parser = argparse.ArgumentParser(description="PREP404 5-Tier Ultra-Fast Local PDF Parser")
    parser.add_argument(
        "--model",
        default="hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest",
        help="Tier-3 compact local Ollama OCR model (default: PaddleOCR-VL-1.6, 1.0 GB VRAM, ~5s/page)",
    )
    parser.add_argument(
        "--fallback-model",
        default="qwen2.5vl:3b",
        help="Tier-4 fallback model for failed pages (default: qwen2.5vl:3b, 100%% GPU)",
    )
    parser.add_argument("--gpu-workers", type=int, default=2, help="Parallel Ollama OCR slots (2-3 for <=2B models)")
    parser.add_argument("--cpu-only", action="store_true", help="Only complete digital Unicode + Bijoy PDFs (zero GPU)")
    parser.add_argument("--local-dir", default="", help="Parse PDFs from a local folder instead of Google Drive manifest")
    parser.add_argument("--collection", default="", help="Restrict manifest run to one collection")
    parser.add_argument("--max-books", type=int, default=0, help="Stop after N books (0 = unlimited)")
    parser.add_argument("--no-compat-json", action="store_true", help="Write only .json.zst (skip uncompressed book.json)")
    parser.add_argument("--allow-battery", action="store_true", help="Allow GPU OCR even if laptop is unplugged")
    parser.add_argument("--no-sheet", action="store_true", help="Disable live Google Sheet claiming & completion sync")
    parser.add_argument("--worker-name", default="Laptop-1-Ultra-RTX4060", help="Worker name reported to Google Sheet")
    parser.add_argument("--stats", action="store_true", help="Sync manifest + Google Sheet into SQLite, print stats, and exit")
    args = parser.parse_args()

    ensure_dirs()
    db = UltraStateDB()
    tracker = None if args.no_sheet else CloudTracker(worker_override=args.worker_name)

    if args.stats:
        sync_info = db.sync_from_manifest()
        sheet_info = db.sync_from_sheet(tracker) if tracker and tracker.enabled else {}
        print(f"Manifest sync: {sync_info} | Google Sheet sync: {sheet_info}")
        db.print_stats()
        return

    if args.local_dir:
        pdfs = []
        for dp, _, fns in os.walk(args.local_dir):
            for fn in sorted(fns):
                if fn.lower().endswith(".pdf"):
                    pdfs.append(os.path.join(dp, fn))
        if args.max_books > 0:
            pdfs = pdfs[: args.max_books]
        print(f"📂 Local mode: processing {len(pdfs)} PDFs from {args.local_dir}", flush=True)
        for p in pdfs:
            fid = "local_" + hashlib.md5(p.encode("utf-8")).hexdigest()[:12]
            slug = re.sub(r"[^\w\-]+", "_", os.path.splitext(os.path.basename(p))[0])[:80]
            meta = {
                "drive_file_id": fid,
                "filename": os.path.basename(p),
                "collection": "local_test",
                "book_slug": slug,
                "local_source_path": p,
            }
            with db._lock:
                db.conn.execute(
                    """
                    INSERT OR IGNORE INTO books
                    (drive_file_id, filename, collection, book_slug, local_source_path, status)
                    VALUES (?, ?, ?, ?, ?, 'pending')
                    """,
                    (fid, meta["filename"], meta["collection"], slug, p),
                )
                db.conn.commit()
            process_single_pdf(
                p,
                meta,
                db,
                model=args.model,
                fallback_model=args.fallback_model,
                gpu_workers=args.gpu_workers,
                cpu_only=args.cpu_only,
                compat_book_json=not args.no_compat_json,
                allow_battery=args.allow_battery,
            )
        db.print_stats()
        return

    # Manifest mode (with Tier-0 deduplication + live 28k+ Google Sheet coordination)
    sync_info = db.sync_from_manifest()
    sheet_info = db.sync_from_sheet(tracker) if tracker and tracker.enabled else {}
    print(f"📊 Synced manifest: {sync_info} | Google Sheet: {sheet_info}", flush=True)
    db.print_stats()

    done_count = 0
    skip_fids: set[str] = set()
    while True:
        if tracker and tracker.enabled:
            tracker.refresh_cache()
        batch = db.fetch_next_books(
            limit=40,
            collection=args.collection or None,
            include_gpu_pending=not args.cpu_only,
        )
        if not batch:
            print("✅ All matching pending books processed!", flush=True)
            break

        did_any = False
        for meta in batch:
            if args.max_books > 0 and done_count >= args.max_books:
                db.print_stats()
                return
            fid = meta["drive_file_id"]
            if fid in skip_fids:
                continue
            if tracker and tracker.enabled:
                if tracker.is_already_completed(fid):
                    print(f"⏭️ [SHEET COMPLETED] {meta['filename']} already done on Google Sheet.", flush=True)
                    db.mark_book(fid, "completed")
                    did_any = True
                    continue
                claimed_other, holder = tracker.is_claimed_by_other(fid)
                if claimed_other:
                    print(f"🔒 [SHEET LOCKED] {meta['filename']} claimed by {holder} — skipping.", flush=True)
                    skip_fids.add(fid)
                    continue
                if not tracker.claim(fid, book_title=meta["filename"], collection=meta["collection"]):
                    print(f"🔒 [CLAIM DENIED] {meta['filename']} — skipping.", flush=True)
                    skip_fids.add(fid)
                    continue

            did_any = True
            temp_pdf = None
            pdf_path = meta.get("local_source_path")
            try:
                if not pdf_path or not os.path.exists(pdf_path):
                    print(f"\n📥 [DOWNLOAD] {meta['filename']} ({meta['size_bytes']/1e6:.1f} MB)", flush=True)
                    temp_pdf = download_drive_pdf(fid, meta["filename"])
                    pdf_path = temp_pdf
                ok = process_single_pdf(
                    pdf_path,
                    meta,
                    db,
                    model=args.model,
                    fallback_model=args.fallback_model,
                    gpu_workers=args.gpu_workers,
                    cpu_only=args.cpu_only,
                    compat_book_json=not args.no_compat_json,
                    allow_battery=args.allow_battery,
                    tracker=tracker,
                )
                if ok:
                    done_count += 1
            except Exception as exc:
                print(f"❌ [ERROR] {meta['filename']}: {exc}", flush=True)
                db.mark_book(fid, "failed", error=str(exc)[:200])
                if tracker and tracker.enabled:
                    tracker.mark_failed(fid, error_msg=str(exc)[:180])
            finally:
                cleanup_temp_file(temp_pdf)

        if not did_any:
            skip_fids.clear()
            print("⏳ [LOCAL BACKOFF] No claimable books in top batch (network/locks) — sleeping 15s...", flush=True)
            time.sleep(15)

    db.print_stats()


if __name__ == "__main__":
    main()
```

#### `cluster_ultra_parser.py` (1,273 lines)

**Path:** `D:\Prep404\Prep404_Datasets\Books\aapathshala_parser\cluster_ultra_parser.py`

```python
"""PREP404 Remote LabPC Cluster 5-Tier Ultra-Fast PDF Parser.

Runs completely independently alongside `local_ultra_parser.py`:
  - ZERO use of local RTX 4060 / 127.0.0.1:11434 (strictly remote benchly.live A4000 GPUs)
  - Separate download scratch directory (`_tmp_cluster`)
  - Shares `ultra_local_state.db` (SQLite WAL) + `page_cache` (dHash) + `_ultra_zstd/`
  - Coordinates via Google Sheet `CloudTracker` (`Cluster-LabPC-Ultra`) + atomic `cluster_active` SQLite claim
  - Picks `ORDER BY priority DESC, size_bytes DESC` (opposite end from local smallest-first)
  - Continuously pings all LabPC hosts every 20s and auto-pulls local-type models
    (`hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest` + `qwen2.5vl` fallback) whenever a new LabPC comes online.
"""

from __future__ import annotations

import argparse
import base64
import compression.zstd as zstd
import concurrent.futures
import datetime
from io import BytesIO
import json
import os
import queue
import re
import sqlite3
import sys
import threading
import time
import urllib.error
import urllib.request
from typing import Any

import numpy as np
import pymupdf
from PIL import Image, ImageOps

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
if SCRIPT_DIR not in sys.path:
    sys.path.insert(0, SCRIPT_DIR)

from bijoy_decoder import count_pdf_watermark_xrefs, extract_page_cpu
from cloud_tracker import CloudTracker
from config import OUTPUT_DIR, ensure_dirs
from downloader import _build_opener, _extract_confirm_url, _stream_to_file, _write_stream, compute_sha256

DB_PATH = os.path.join(OUTPUT_DIR, "ultra_local_state.db")
ZSTD_OUT_DIR = os.path.join(OUTPUT_DIR, "_ultra_zstd")
CLUSTER_TMP_DIR = os.path.join(SCRIPT_DIR, "_tmp_cluster")
CLUSTER_STATUS_PATH = os.path.join(SCRIPT_DIR, "cluster_status.json")

PRIMARY_MODEL = "hf.co/PaddlePaddle/PaddleOCR-VL-1.6-GGUF:latest"
PREFERRED_FALLBACKS = ("qwen2.5vl:7b", "qwen2.5vl:3b")
AUTO_PULL_FALLBACK = "qwen2.5vl:3b"

# Candidate LabPC fleet on *.benchly.live (excludes labpc1/labpc25/labpc31 per sentinel audit note)
CANDIDATE_NODES: list[dict[str, str]] = [
    {"name": "labpc", "base_url": "https://labpc.benchly.live"},
    {"name": "labpc2", "base_url": "https://labpc2.benchly.live"},
    {"name": "labpc4", "base_url": "https://labpc4.benchly.live"},
    {"name": "labpc5", "base_url": "https://labpc5.benchly.live"},
    {"name": "labpc6", "base_url": "https://labpc6.benchly.live"},
    {"name": "labpc7", "base_url": "https://labpc7.benchly.live"},
    {"name": "labpc8", "base_url": "https://labpc8.benchly.live"},
    {"name": "labpc10", "base_url": "https://labpc10.benchly.live"},
    {"name": "labpc11", "base_url": "https://labpc11.benchly.live"},
    {"name": "labpc21", "base_url": "https://labpc21.benchly.live"},
    {"name": "labpc22", "base_url": "https://labpc22.benchly.live"},
    {"name": "lab22", "base_url": "https://lab22.benchly.live"},
    {"name": "labpc23", "base_url": "https://lab23.benchly.live"},
    {"name": "labpc24", "base_url": "https://labpc24.benchly.live"},
    {"name": "labpc26", "base_url": "https://labpc26.benchly.live"},
    {"name": "labpc27", "base_url": "https://labpc27.benchly.live"},
    {"name": "labpc28", "base_url": "https://labpc28.benchly.live"},
    {"name": "labpc30", "base_url": "https://labpc30.benchly.live"},
]

CLUSTER_HEADERS = {
    "User-Agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36",
    "Content-Type": "application/json",
    "x-cluster-auth": "my_prep404_secret_2026",
}

OCR_PROMPT_COMPACT = (
    "Transcribe ALL visible text, formulas (LaTeX $...$ or $$...$$), tables (Markdown), "
    "MCQs with options, answers, and exam tags verbatim in the original language. "
    "Keep Bengali strictly in Bengali Unicode (never translate). "
    "NEVER output \\documentclass, \\usepackage, or \\begin{document}. "
    "If blank or pure decorative cover with no readable text, output: NONE. "
    "Stop immediately after the last printed line."
)

OCR_PROMPT_SLICE = (
    "Transcribe EVERY visible word, question, option, formula (LaTeX $...$), and answer "
    "in this cropped page section verbatim in its original language (keep Bengali strictly in Bengali Unicode). "
    "NEVER output NONE unless the image is completely white/empty. NEVER output \\documentclass."
)

PADDLE_OCR_PROMPT = "OCR:"

BOILERPLATE_RE = re.compile(
    r"\\documentclass|\\begin\{document\}|\\usepackage|\\end\{document\}", re.I
)
REPEAT_LOOP_RE = re.compile(r"([^\n]{10,60})\1{4,}|0{25,}")
NON_BENGALI_INDIC_RE = re.compile(r"[\u0900-\u0963\u0966-\u097F\u0A00-\u0D7F]")


def needs_escalation(text: str, done_reason: str) -> tuple[bool, str]:
    """Deterministic QC check matching local_ultra_parser."""
    if text.startswith("ERROR:"):
        return True, "error"
    if done_reason == "length":
        return True, "truncated"
    if BOILERPLATE_RE.search(text):
        return True, "latex_boilerplate"
    if REPEAT_LOOP_RE.search(text):
        return True, "repetition_loop"
    if len(NON_BENGALI_INDIC_RE.findall(text)) >= 15:
        return True, "non_bengali_indic_drift"
    return False, "ok"


# ---------------------------------------------------------------------------
# 1. Dynamic Cluster Sentinel (Pings Fleet + Auto-Pulls Local-Type Models)
# ---------------------------------------------------------------------------

class ClusterUltraSentinel:
    def __init__(self, workers_per_node: int = 3, probe_interval_sec: int = 20):
        self.workers_per_node = max(1, workers_per_node)
        self.probe_interval_sec = max(10, probe_interval_sec)
        self.lock = threading.Lock()
        self.node_status: dict[str, dict[str, Any]] = {}
        self.pulling_models: set[tuple[str, str]] = set()
        self.healthy_ok_cache: dict[str, float] = {}  # host -> last successful /api/generate probe
        self.slot_queue: queue.Queue[dict[str, Any]] = queue.Queue()
        self.active_slots_count = 0
        self._running = False
        self._thread: threading.Thread | None = None

    def _http_json(self, url: str, payload: dict | None = None, timeout: float = 6.0) -> tuple[int, dict]:
        data = json.dumps(payload).encode("utf-8") if payload is not None else None
        req = urllib.request.Request(url, data=data, headers=CLUSTER_HEADERS)
        with urllib.request.urlopen(req, timeout=timeout) as resp:
            raw = resp.read().decode("utf-8", errors="ignore")
            return resp.status, json.loads(raw) if raw else {}

    def _start_background_pull(self, host: str, base_url: str, model_name: str) -> None:
        key = (host, model_name)
        with self.lock:
            if key in self.pulling_models:
                return
            self.pulling_models.add(key)

        def _pull():
            print(f"⬇️ [AUTO-SETUP {host}] Pulling {model_name}...", flush=True)
            t0 = time.time()
            try:
                req = urllib.request.Request(
                    f"{base_url}/api/pull",
                    data=json.dumps({"name": model_name, "stream": True}).encode("utf-8"),
                    headers=CLUSTER_HEADERS,
                )
                last_pct = -25
                with urllib.request.urlopen(req, timeout=900) as resp:
                    for line in resp:
                        line = line.strip()
                        if not line:
                            continue
                        try:
                            d = json.loads(line.decode("utf-8", errors="ignore"))
                        except Exception:
                            continue
                        if "error" in d:
                            print(f"❌ [AUTO-SETUP {host}] Pull error ({model_name}): {d['error']}", flush=True)
                            return
                        tot = d.get("total", 0)
                        comp = d.get("completed", 0)
                        if tot > 0:
                            pct = int(comp * 100 / tot)
                            if pct >= last_pct + 25 or pct == 100:
                                print(f"   [{host}] {model_name}: {pct}% ({comp//1048576}/{tot//1048576} MB)", flush=True)
                                last_pct = pct
                print(f"✅ [AUTO-SETUP {host}] Installed {model_name} in {time.time()-t0:.1f}s!", flush=True)
            except Exception as exc:
                print(f"❌ [AUTO-SETUP {host}] Pull exception ({model_name}): {str(exc)[:100]}", flush=True)
            finally:
                with self.lock:
                    self.pulling_models.discard(key)

        threading.Thread(target=_pull, daemon=True).start()

    def probe_node(self, node_meta: dict[str, str]) -> dict[str, Any]:
        host = node_meta["name"]
        base_url = node_meta["base_url"].rstrip("/")
        t0 = time.perf_counter()
        try:
            _, tags_data = self._http_json(f"{base_url}/api/tags", timeout=6.0)
            ping_ms = round((time.perf_counter() - t0) * 1000)
            models = [m.get("name", "") for m in tags_data.get("models", [])]
            models_lower = [m.lower() for m in models]

            primary_match = next((m for m in models if "paddleocr-vl-1.6" in m.lower()), None)
            fallback_match = None
            for cand in PREFERRED_FALLBACKS:
                fallback_match = next((m for m in models if cand in m.lower()), None)
                if fallback_match:
                    break

            # Automatically provision newly discovered nodes for local-type models
            if not primary_match:
                self._start_background_pull(host, base_url, PRIMARY_MODEL)
            if not fallback_match:
                self._start_background_pull(host, base_url, AUTO_PULL_FALLBACK)

            if not primary_match:
                return {
                    "host": host,
                    "base_url": base_url,
                    "status": "SETTING_UP",
                    "ping_ms": ping_ms,
                    "primary_model": None,
                    "fallback_model": fallback_match,
                    "workers": 0,
                    "models": models,
                    "error": f"Pulling {PRIMARY_MODEL}",
                }

            # Verify /api/generate doesn't 500 due to missing llama-server (re-check every 10 mins)
            now = time.time()
            last_ok = self.healthy_ok_cache.get(host, 0.0)
            if (now - last_ok) > 600.0:
                try:
                    self._http_json(
                        f"{base_url}/api/generate",
                        payload={
                            "model": primary_match,
                            "prompt": "1",
                            "stream": False,
                            "think": False,
                            "options": {"num_predict": 1},
                        },
                        timeout=15.0,
                    )
                    self.healthy_ok_cache[host] = now
                except urllib.error.HTTPError as he:
                    if he.code >= 500:
                        return {
                            "host": host,
                            "base_url": base_url,
                            "status": f"HTTP_{he.code}",
                            "ping_ms": ping_ms,
                            "primary_model": primary_match,
                            "fallback_model": fallback_match,
                            "workers": 0,
                            "models": models,
                            "error": f"Inference check failed: HTTP {he.code}",
                        }
                except Exception:
                    # Busy inference or transient slowness while tags succeeded is fine
                    self.healthy_ok_cache[host] = now

            return {
                "host": host,
                "base_url": base_url,
                "status": "ONLINE",
                "ping_ms": ping_ms,
                "primary_model": primary_match,
                "fallback_model": fallback_match or primary_match,
                "workers": self.workers_per_node,
                "models": models,
                "error": None,
            }
        except urllib.error.HTTPError as he:
            return {
                "host": host,
                "base_url": base_url,
                "status": "OFFLINE",
                "ping_ms": round((time.perf_counter() - t0) * 1000),
                "workers": 0,
                "models": [],
                "error": f"HTTP {he.code}",
            }
        except Exception as exc:
            return {
                "host": host,
                "base_url": base_url,
                "status": "OFFLINE",
                "ping_ms": round((time.perf_counter() - t0) * 1000),
                "workers": 0,
                "models": [],
                "error": str(exc)[:60],
            }

    def probe_all_nodes(self, first_run: bool = False) -> None:
        results: dict[str, dict[str, Any]] = {}
        with concurrent.futures.ThreadPoolExecutor(max_workers=len(CANDIDATE_NODES)) as ex:
            futs = [ex.submit(self.probe_node, n) for n in CANDIDATE_NODES]
            for fut in concurrent.futures.as_completed(futs):
                res = fut.result()
                results[res["host"]] = res

        with self.lock:
            old_online = {h for h, v in self.node_status.items() if v.get("status") == "ONLINE"}
            new_online = {h for h, v in results.items() if v.get("status") == "ONLINE"}
            recovered = sorted(new_online - old_online)
            downed = sorted(old_online - new_online)

            self.node_status = results
            if recovered or downed or first_run:
                self._rebuild_slots_locked()

            if recovered and not first_run:
                print(
                    f"\n🟢 [CLUSTER SCALE-UP] Nodes ONLINE: {recovered} "
                    f"(Active Pool: {self.active_slots_count} remote GPU slots across {len(new_online)} LabPCs)\n",
                    flush=True,
                )
            if downed and not first_run:
                print(
                    f"\n🔴 [CLUSTER FAILOVER] Nodes OFFLINE: {downed} "
                    f"(Remaining Pool: {self.active_slots_count} remote GPU slots across {len(new_online)} LabPCs)\n",
                    flush=True,
                )

            self._write_status_file_locked()

    def _rebuild_slots_locked(self) -> None:
        q_new: queue.Queue[dict[str, Any]] = queue.Queue()
        online_eps = [v for v in self.node_status.values() if v.get("status") == "ONLINE"]
        # Interleave slots round-robin across hosts so pages spread evenly across LabPCs
        max_w = max((ep["workers"] for ep in online_eps), default=0)
        total = 0
        for _ in range(max_w):
            for ep in online_eps:
                if _ < ep["workers"]:
                    q_new.put(ep)
                    total += 1
        self.slot_queue = q_new
        self.active_slots_count = total

    def _write_status_file_locked(self) -> None:
        online = [
            {
                "host": v["host"],
                "base_url": v["base_url"],
                "ping_ms": v["ping_ms"],
                "primary_model": v.get("primary_model"),
                "fallback_model": v.get("fallback_model"),
                "workers": v.get("workers", 0),
            }
            for v in self.node_status.values()
            if v.get("status") == "ONLINE"
        ]
        setting_up = [v["host"] for v in self.node_status.values() if v.get("status") == "SETTING_UP"]
        offline = [v["host"] for v in self.node_status.values() if v.get("status") == "OFFLINE"]
        payload = {
            "updated_at": datetime.datetime.now().isoformat(),
            "online_count": len(online),
            "active_slots": self.active_slots_count,
            "online_nodes": sorted(online, key=lambda x: x["host"]),
            "setting_up_nodes": sorted(setting_up),
            "offline_nodes": sorted(offline),
        }
        try:
            with open(CLUSTER_STATUS_PATH + ".tmp", "w", encoding="utf-8") as f:
                json.dump(payload, f, indent=2)
            os.replace(CLUSTER_STATUS_PATH + ".tmp", CLUSTER_STATUS_PATH)
        except Exception:
            pass

    def acquire_slot(self, timeout: float = 10.0) -> dict[str, Any] | None:
        try:
            return self.slot_queue.get(timeout=timeout)
        except queue.Empty:
            return None

    def release_slot(self, ep: dict[str, Any], had_error: bool = False) -> None:
        host = ep["host"]
        with self.lock:
            st = self.node_status.get(host, {})
            if had_error:
                # Quarantine briefly until next 20s probe confirms it recovered
                st["status"] = "OFFLINE"
                st["error"] = "Transient worker failure (awaiting next ping)"
                self._rebuild_slots_locked()
                self._write_status_file_locked()
                print(f"⚠️ [CLUSTER QUARANTINE] Temporarily paused {host} after worker error; active slots={self.active_slots_count}", flush=True)
                return
            if st.get("status") == "ONLINE":
                self.slot_queue.put(ep)

    def start(self) -> None:
        self.probe_all_nodes(first_run=True)
        self._running = True

        def _loop():
            while self._running:
                time.sleep(self.probe_interval_sec)
                try:
                    self.probe_all_nodes()
                except Exception as exc:
                    print(f"⚠️ [SENTINEL LOOP ERROR] {exc}", flush=True)

        self._thread = threading.Thread(target=_loop, daemon=True)
        self._thread.start()

    def stop(self) -> None:
        self._running = False


# ---------------------------------------------------------------------------
# 2. Shared SQLite WAL State Store (Thread-Safe + Non-Colliding Atomic Claims)
# ---------------------------------------------------------------------------

class ClusterStateDB:
    def __init__(self, db_path: str = DB_PATH):
        os.makedirs(os.path.dirname(db_path), exist_ok=True)
        self.db_path = db_path
        self._lock = threading.Lock()
        self.conn = sqlite3.connect(db_path, check_same_thread=False, timeout=60.0)
        self.conn.execute("PRAGMA journal_mode=WAL;")
        self.conn.execute("PRAGMA synchronous=NORMAL;")
        self.conn.execute("PRAGMA busy_timeout=60000;")

    def release_stale_cluster_claims(self, tracker: CloudTracker | None = None) -> int:
        """Reset crashed `cluster_active` rows on startup without touching completed books."""
        with self._lock:
            rows = self.conn.execute(
                "SELECT drive_file_id FROM books WHERE status='cluster_active'"
            ).fetchall()
            if not rows:
                return 0
            now = datetime.datetime.now().isoformat()
            reset_cnt = 0
            for (fid,) in rows:
                if tracker and tracker.enabled and tracker.is_already_completed(fid):
                    self.conn.execute(
                        "UPDATE books SET status='completed', updated_at=? WHERE drive_file_id=?",
                        (now, fid),
                    )
                else:
                    self.conn.execute(
                        "UPDATE books SET status='pending', updated_at=? WHERE drive_file_id=? AND status='cluster_active'",
                        (now, fid),
                    )
                    reset_cnt += 1
            self.conn.commit()
            return reset_cnt

    def sync_from_sheet(self, tracker: CloudTracker | None) -> dict[str, int]:
        if not tracker or not tracker.enabled:
            return {"sheet_rows": 0, "marked_completed": 0}
        sheet = tracker.refresh_cache(force=True)
        if not sheet:
            return {"sheet_rows": 0, "marked_completed": 0}
        now = datetime.datetime.now().isoformat()
        completed_ids = [
            (int(v.get("total_pages") or 0), v.get("drive_url") or "", now, fid)
            for fid, v in sheet.items()
            if (v.get("status") or "").upper() == "COMPLETED"
        ]
        with self._lock:
            self.conn.executemany(
                """
                UPDATE books
                SET status='completed',
                    total_pages=CASE WHEN ? > 0 THEN ? ELSE total_pages END,
                    output_path=CASE WHEN ? != '' THEN ? ELSE output_path END,
                    updated_at=?
                WHERE drive_file_id=? AND status != 'completed'
                """,
                [(tp, tp, out, out, ts, fid) for (tp, out, ts, fid) in completed_ids],
            )
            self.conn.commit()
        return {"sheet_rows": len(sheet), "marked_completed": len(completed_ids)}

    def fetch_and_claim_candidates(self, limit: int = 12, collection: str | None = None) -> list[dict[str, Any]]:
        """Select largest-first inside top priority (`ORDER BY priority DESC, size_bytes DESC`)."""
        with self._lock:
            if collection:
                cur = self.conn.execute(
                    """
                    SELECT drive_file_id, filename, collection, book_slug, local_source_path, size_bytes
                    FROM books
                    WHERE status IN ('pending', 'gpu_pending') AND collection = ?
                    ORDER BY priority DESC, size_bytes DESC
                    LIMIT ?
                    """,
                    (collection, limit),
                )
            else:
                cur = self.conn.execute(
                    """
                    SELECT drive_file_id, filename, collection, book_slug, local_source_path, size_bytes
                    FROM books
                    WHERE status IN ('pending', 'gpu_pending')
                    ORDER BY priority DESC, size_bytes DESC
                    LIMIT ?
                    """,
                    (limit,),
                )
            cols = [d[0] for d in cur.description]
            return [dict(zip(cols, r)) for r in cur.fetchall()]

    def get_books_by_ids(self, fids: list[str], collection: str | None = None) -> list[dict[str, Any]]:
        """Fetch metadata for specific drive_file_ids (excluding already completed)."""
        if not fids:
            return []
        with self._lock:
            placeholders = ",".join("?" for _ in fids)
            params: list[Any] = list(fids)
            col_clause = ""
            if collection:
                col_clause = "AND collection = ?"
                params.append(collection)
            cur = self.conn.execute(
                f"""
                SELECT drive_file_id, filename, collection, book_slug, local_source_path, size_bytes
                FROM books
                WHERE drive_file_id IN ({placeholders})
                  AND status != 'completed'
                  {col_clause}
                """,
                params,
            )
            cols = [d[0] for d in cur.description]
            return [dict(zip(cols, r)) for r in cur.fetchall()]

    def try_atomic_claim(self, fid: str, allow_reclaim: bool = False) -> bool:
        now = datetime.datetime.now().isoformat()
        allowed = "('pending', 'gpu_pending', 'failed', 'cluster_active')" if allow_reclaim else "('pending', 'gpu_pending')"
        with self._lock:
            cur = self.conn.execute(
                f"""
                UPDATE books
                SET status='cluster_active', updated_at=?
                WHERE drive_file_id=? AND status IN {allowed}
                """,
                (now, fid),
            )
            self.conn.commit()
            return cur.rowcount == 1

    def unclaim(self, fid: str, new_status: str = "pending") -> None:
        now = datetime.datetime.now().isoformat()
        with self._lock:
            self.conn.execute(
                "UPDATE books SET status=?, updated_at=? WHERE drive_file_id=? AND status='cluster_active'",
                (new_status, now, fid),
            )
            self.conn.commit()

    def find_completed_by_sha256(self, sha256: str) -> str | None:
        with self._lock:
            row = self.conn.execute(
                "SELECT output_path FROM books WHERE sha256 = ? AND status = 'completed' LIMIT 1",
                (sha256,),
            ).fetchone()
            return row[0] if row else None

    def get_cached_page(self, page_hash: str) -> dict[str, Any] | None:
        with self._lock:
            row = self.conn.execute(
                "SELECT raw_text_zstd, mode, model, char_count FROM page_cache WHERE page_hash = ?",
                (page_hash,),
            ).fetchone()
        if not row:
            return None
        return {
            "raw_text": zstd.decompress(row[0]).decode("utf-8"),
            "extraction_mode": f"cache:{row[1]}",
            "model": row[2],
            "char_count": row[3],
        }

    def put_cached_page(self, page_hash: str, raw_text: str, mode: str, model: str) -> None:
        blob = zstd.compress(raw_text.encode("utf-8"), level=3)
        now = datetime.datetime.now().isoformat()
        with self._lock:
            self.conn.execute(
                """
                INSERT OR REPLACE INTO page_cache
                (page_hash, raw_text_zstd, mode, model, char_count, created_at)
                VALUES (?, ?, ?, ?, ?, ?)
                """,
                (page_hash, blob, mode, model, len(raw_text), now),
            )
            self.conn.commit()

    def mark_book(
        self,
        fid: str,
        status: str,
        *,
        sha256: str | None = None,
        total_pages: int = 0,
        cpu_pages: int = 0,
        bijoy_pages: int = 0,
        vision_pages: int = 0,
        blank_pages: int = 0,
        output_path: str | None = None,
        elapsed_sec: float = 0.0,
        error: str | None = None,
    ) -> None:
        now = datetime.datetime.now().isoformat()
        with self._lock:
            self.conn.execute(
                """
                UPDATE books
                SET status=?, sha256=COALESCE(?, sha256), total_pages=?, cpu_pages=?,
                    bijoy_pages=?, vision_pages=?, blank_pages=?, output_path=?,
                    elapsed_sec=?, error=?, updated_at=?
                WHERE drive_file_id=?
                """,
                (
                    status,
                    sha256,
                    total_pages,
                    cpu_pages,
                    bijoy_pages,
                    vision_pages,
                    blank_pages,
                    output_path,
                    elapsed_sec,
                    error,
                    now,
                    fid,
                ),
            )
            self.conn.commit()


# ---------------------------------------------------------------------------
# 3. Isolated Cluster Downloader & Image Rendering
# ---------------------------------------------------------------------------

def cluster_download_drive_pdf(file_id: str, retries: int = 3, timeout_sec: int = 90) -> str:
    """Download PDF into `_tmp_cluster/` so `_tmp/` of local_ultra_parser is never touched."""
    os.makedirs(CLUSTER_TMP_DIR, exist_ok=True)
    final_path = os.path.join(CLUSTER_TMP_DIR, f"{file_id}.pdf")
    part_path = final_path + ".part"
    last_err: Exception | None = None

    for attempt in range(retries):
        try:
            opener = _build_opener()
            url = f"https://drive.google.com/uc?export=download&id={file_id}"
            req = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0"})
            with opener.open(req, timeout=timeout_sec) as resp:
                first_chunk = resp.read(65536)
                if not first_chunk.startswith(b"%PDF"):
                    rest = resp.read(524288)
                    page_html = (first_chunk + rest).decode("utf-8", errors="ignore")
                    if "download-form" in page_html or "uc-download-link" in page_html:
                        confirm_url = _extract_confirm_url(page_html, file_id)
                        req2 = urllib.request.Request(confirm_url, headers={"User-Agent": "Mozilla/5.0"})
                        path, _, _ = _stream_to_file(opener, req2, part_path, final_path, timeout_sec)
                        return path
                    raise ValueError(f"Drive returned non-PDF for {file_id}: {page_html[:140]!r}")
                path, _, _ = _write_stream(resp, first_chunk, part_path, final_path)
                return path
        except Exception as exc:
            last_err = exc
            if os.path.exists(part_path):
                try:
                    os.remove(part_path)
                except OSError:
                    pass
            time.sleep(2.0 * (attempt + 1))

    raise RuntimeError(f"Cluster Drive download failed for {file_id}: {last_err}")


def cleanup_cluster_temp(path: str | None) -> None:
    if not path:
        return
    abs_tmp = os.path.abspath(CLUSTER_TMP_DIR)
    abs_target = os.path.abspath(path)
    if abs_target.startswith(abs_tmp + os.sep) and os.path.exists(abs_target):
        try:
            os.remove(abs_target)
        except OSError:
            pass


def compute_image_dhash(im_gray: Image.Image) -> str:
    small = im_gray.resize((9, 8), Image.Resampling.BILINEAR)
    arr = np.asarray(small, dtype=np.int16)
    diff = arr[:, 1:] > arr[:, :-1]
    bits = 0
    for b in diff.flatten():
        bits = (bits << 1) | int(b)
    return f"dhash:{bits:016x}"


def render_page_for_ocr(
    page: pymupdf.Page,
    watermark_xrefs: set[int],
    max_edge: int = 1280,
    clip_rect: pymupdf.Rect | None = None,
) -> tuple[str, str, bool]:
    for im in page.get_image_info(xrefs=True):
        xr = im.get("xref")
        if xr and xr in watermark_xrefs:
            try:
                page.delete_image(xr)
            except Exception:
                pass

    rect = clip_rect or page.rect
    max_pt = max(float(rect.width), float(rect.height), 1.0)
    scale = min(2.0, float(max_edge) / max_pt)
    pix = page.get_pixmap(clip=clip_rect, matrix=pymupdf.Matrix(scale, scale))
    im_rgb = Image.frombytes("RGB", (pix.width, pix.height), pix.samples)
    im_gray = im_rgb.convert("L")
    arr = np.asarray(im_gray)

    dark_ratio = float((arr < 210).sum()) / max(float(arr.size), 1.0)
    if float(np.std(arr)) < 4.5 or dark_ratio < 0.0015:
        return "", "", True

    if float(np.mean(arr)) < 185.0:
        im_rgb = ImageOps.autocontrast(im_rgb, cutoff=0.5)

    dhash = compute_image_dhash(im_gray)
    buf = BytesIO()
    im_rgb.save(buf, format="JPEG", quality=84, optimize=True)
    b64 = base64.b64encode(buf.getvalue()).decode("ascii")
    return b64, dhash, False


# ---------------------------------------------------------------------------
# 4. Remote LabPC VLM Caller
# ---------------------------------------------------------------------------

def call_remote_ocr(
    ep: dict[str, Any],
    b64_img: str,
    model: str,
    num_ctx: int = 12288,
    timeout_sec: int = 180,
    is_slice: bool = False,
) -> tuple[str, float, str, bool]:
    """Call remote benchly LabPC Ollama /api/chat. Returns (text, elapsed, done_reason, transport_error)."""
    ml = model.lower()
    if "paddleocr" in ml:
        prompt = PADDLE_OCR_PROMPT
    else:
        prompt = OCR_PROMPT_SLICE if is_slice else OCR_PROMPT_COMPACT

    payload = {
        "model": model,
        "messages": [{"role": "user", "content": prompt, "images": [b64_img]}],
        "think": False,
        "keep_alive": "30m",
        "options": {
            "num_ctx": num_ctx,
            "temperature": 0.0,
            "repeat_penalty": 1.06,
            "num_predict": 8192,
        },
        "stream": True,
    }
    base_url = ep["base_url"].rstrip("/")
    req = urllib.request.Request(
        f"{base_url}/api/chat",
        data=json.dumps(payload).encode("utf-8"),
        headers=CLUSTER_HEADERS,
    )
    t0 = time.perf_counter()
    chunks: list[str] = []
    done_reason = ""
    try:
        with urllib.request.urlopen(req, timeout=timeout_sec) as resp:
            for line in resp:
                line = line.strip()
                if not line:
                    continue
                try:
                    c = json.loads(line.decode("utf-8", errors="ignore"))
                    piece = c.get("message", {}).get("content", "")
                    if piece:
                        chunks.append(piece)
                    if c.get("done"):
                        done_reason = c.get("done_reason", "stop")
                        break
                except Exception:
                    continue
        return "".join(chunks).strip(), round(time.perf_counter() - t0, 2), done_reason, False
    except Exception as exc:
        return f"ERROR: {str(exc)[:100]}", round(time.perf_counter() - t0, 2), "error", True


def dispatch_remote_ocr_with_failover(
    sentinel: ClusterUltraSentinel,
    b64_img: str,
    *,
    use_fallback: bool = False,
    num_ctx: int = 12288,
    is_slice: bool = False,
    max_attempts: int = 4,
) -> tuple[str, float, str, str, str]:
    """Acquire a healthy remote LabPC slot, run OCR, and transparently failover if a tunnel drops."""
    last_text = "ERROR: No online LabPC nodes"
    last_model = PRIMARY_MODEL
    last_host = "none"
    total_elapsed = 0.0

    for _ in range(max_attempts):
        ep = None
        while ep is None:
            ep = sentinel.acquire_slot(timeout=5.0)
            if ep is None:
                time.sleep(2.0)

        host = ep["host"]
        model = ep["fallback_model"] if use_fallback else ep["primary_model"]
        text, dt, done_reason, transport_err = call_remote_ocr(
            ep,
            b64_img,
            model=model,
            num_ctx=num_ctx,
            is_slice=is_slice,
        )
        total_elapsed = round(total_elapsed + dt, 2)
        last_text, last_model, last_host = text, model, host
        sentinel.release_slot(ep, had_error=transport_err)
        if not transport_err:
            return text, total_elapsed, done_reason, model, host

    return last_text, total_elapsed, "error", last_model, last_host


# ---------------------------------------------------------------------------
# 5. End-to-End 5-Tier Book Processor (Remote Cluster)
# ---------------------------------------------------------------------------

def process_single_pdf_cluster(
    pdf_path: str,
    book_meta: dict[str, Any],
    db: ClusterStateDB,
    sentinel: ClusterUltraSentinel,
    *,
    compat_book_json: bool = True,
    tracker: CloudTracker | None = None,
) -> bool:
    fid = book_meta["drive_file_id"]
    filename = book_meta["filename"]
    col = book_meta["collection"]
    slug = book_meta["book_slug"]

    t_book = time.perf_counter()
    sha256, _ = compute_sha256(pdf_path)

    # Tier 0b: SHA-256 content dedup
    existing_out = db.find_completed_by_sha256(sha256)
    if existing_out and os.path.exists(existing_out):
        print(f"♻️ [CLUSTER SHA256 DEDUP] {filename} identical to {os.path.basename(existing_out)} — skipped!", flush=True)
        db.mark_book(fid, "duplicate", sha256=sha256, output_path=existing_out)
        if tracker and tracker.enabled:
            tracker.mark_completed(fid, total_pages=0, completed_pages=0, output_json=existing_out)
        return True

    doc = pymupdf.open(pdf_path)
    total_pages = len(doc)
    wm_xrefs = count_pdf_watermark_xrefs(doc)

    # Pass 1 (CPU): Digital Unicode + Bijoy ANSI + Blank/Cover
    t_cpu0 = time.perf_counter()
    pages_out: list[dict[str, Any] | None] = [None] * total_pages
    vision_indices: list[int] = []
    cpu_cnt = bijoy_cnt = blank_cnt = cache_hits = 0

    for idx in range(total_pages):
        pno = idx + 1
        res = extract_page_cpu(doc, idx, wm_xrefs)
        mode = res["mode"]
        if mode in ("digital_unicode", "digital_bijoy"):
            if mode == "digital_bijoy":
                bijoy_cnt += 1
            else:
                cpu_cnt += 1
            pages_out[idx] = {
                "page_number": pno,
                "raw_text": res["text"],
                "is_blank_or_cover": False,
                "char_count": len(res["text"]),
                "extraction_mode": mode,
                "model": "pymupdf_bijoy_cpu" if mode == "digital_bijoy" else "pymupdf_unicode_cpu",
                "node": "local_i9_cpu",
                "elapsed_sec": 0.005,
                "extracted_at": datetime.datetime.now().isoformat(),
            }
        elif mode == "blank":
            blank_cnt += 1
            pages_out[idx] = {
                "page_number": pno,
                "raw_text": "NONE",
                "is_blank_or_cover": True,
                "char_count": 0,
                "extraction_mode": "blank_cpu",
                "model": "pymupdf_blank",
                "node": "local_i9_cpu",
                "elapsed_sec": 0.002,
                "extracted_at": datetime.datetime.now().isoformat(),
            }
        else:
            vision_indices.append(idx)

    cpu_dt = round(time.perf_counter() - t_cpu0, 2)
    print(
        f"🛰️📖 [CLUSTER:{filename}] {total_pages}p | CPU solved {cpu_cnt + bijoy_cnt + blank_cnt}/{total_pages} "
        f"(unicode={cpu_cnt}, bijoy={bijoy_cnt}, blank={blank_cnt}) in {cpu_dt}s | Remote GPU needed: {len(vision_indices)}p",
        flush=True,
    )

    vision_done = 0
    if vision_indices:
        work_items: list[tuple[int, str, str]] = []
        doc_lock = threading.Lock()

        # Render / cache check lazily per page
        def _prep_and_run(idx: int) -> None:
            nonlocal blank_cnt, cache_hits, vision_done
            pno = idx + 1
            with doc_lock:
                b64, dhash, is_blank = render_page_for_ocr(doc[idx], wm_xrefs, max_edge=1280)
            if is_blank:
                with doc_lock:
                    blank_cnt += 1
                pages_out[idx] = {
                    "page_number": pno,
                    "raw_text": "NONE",
                    "is_blank_or_cover": True,
                    "char_count": 0,
                    "extraction_mode": "blank_raster",
                    "model": "pillow_blank",
                    "node": "local_i9_cpu",
                    "elapsed_sec": 0.01,
                    "extracted_at": datetime.datetime.now().isoformat(),
                }
                return

            cached = db.get_cached_page(dhash)
            if cached:
                with doc_lock:
                    cache_hits += 1
                pages_out[idx] = {
                    "page_number": pno,
                    "raw_text": cached["raw_text"],
                    "is_blank_or_cover": cached["raw_text"].upper() == "NONE",
                    "char_count": cached["char_count"],
                    "extraction_mode": cached["extraction_mode"],
                    "model": cached["model"],
                    "node": "local_sqlite_cache",
                    "elapsed_sec": 0.001,
                    "extracted_at": datetime.datetime.now().isoformat(),
                }
                return

            # Tier 3 on Remote LabPC PaddleOCR-VL-1.6
            text, elapsed, done_reason, used_model, used_host = dispatch_remote_ocr_with_failover(
                sentinel, b64, use_fallback=False, num_ctx=12288, is_slice=False
            )
            mode = "vision_tier3"

            esc, esc_reason = needs_escalation(text, done_reason)
            if esc and esc_reason == "non_bengali_indic_drift":
                print(f"   🔧 [CLUSTER SCRIPT GUARD {filename}] p{pno:03d} ({esc_reason}) -> banner crop retry", flush=True)
                with doc_lock:
                    pg = doc[idx]
                    pw, ph = float(pg.rect.width), float(pg.rect.height)
                    b_nb, _, _ = render_page_for_ocr(pg, wm_xrefs, max_edge=1280, clip_rect=pymupdf.Rect(0, ph * 0.06, pw, ph))
                t_fix, e_fix, dr_fix, m_fix, h_fix = dispatch_remote_ocr_with_failover(
                    sentinel, b_nb, use_fallback=False, num_ctx=12288, is_slice=False
                )
                esc2, _ = needs_escalation(t_fix, dr_fix)
                if not esc2:
                    text = t_fix
                    elapsed = round(elapsed + e_fix, 2)
                    used_model, used_host = m_fix, h_fix
                    mode = "vision_tier3_banner_crop"
                    esc = False

            if esc and esc_reason in ("truncated", "repetition_loop"):
                print(f"   ✂️ [CLUSTER TIER3 SLICE {filename}] p{pno:03d} ({esc_reason}) -> Top/Bottom PaddleOCR-VL", flush=True)
                with doc_lock:
                    pg = doc[idx]
                    pw, ph = float(pg.rect.width), float(pg.rect.height)
                    b_top, _, _ = render_page_for_ocr(pg, wm_xrefs, max_edge=1280, clip_rect=pymupdf.Rect(0, 0, pw, ph * 0.54))
                    b_bot, _, _ = render_page_for_ocr(pg, wm_xrefs, max_edge=1280, clip_rect=pymupdf.Rect(0, ph * 0.46, pw, ph))
                t_top, e1, dr1, m1, h1 = dispatch_remote_ocr_with_failover(sentinel, b_top, use_fallback=False, num_ctx=12288)
                t_bot, e2, dr2, m2, h2 = dispatch_remote_ocr_with_failover(sentinel, b_bot, use_fallback=False, num_ctx=12288)
                esc_t, _ = needs_escalation(t_top, dr1)
                esc_b, _ = needs_escalation(t_bot, dr2)
                if not esc_t and not esc_b:
                    text = f"{t_top}\n\n{t_bot}".strip()
                    elapsed = round(elapsed + e1 + e2, 2)
                    used_model, used_host = m2, f"{h1}/{h2}" if h1 != h2 else h1
                    mode = "vision_tier3_sliced"
                    esc = False

            if esc:
                print(f"   ⚠️ [CLUSTER TIER4 ESCALATE {filename}] p{pno:03d} ({esc_reason}) -> fallback (sliced)", flush=True)
                with doc_lock:
                    pg = doc[idx]
                    pw, ph = float(pg.rect.width), float(pg.rect.height)
                    b_top, _, _ = render_page_for_ocr(pg, wm_xrefs, max_edge=1280, clip_rect=pymupdf.Rect(0, 0, pw, ph * 0.54))
                    b_bot, _, _ = render_page_for_ocr(pg, wm_xrefs, max_edge=1280, clip_rect=pymupdf.Rect(0, ph * 0.46, pw, ph))
                t_top, e1, _, m1, h1 = dispatch_remote_ocr_with_failover(sentinel, b_top, use_fallback=True, num_ctx=8192, is_slice=True)
                t_bot, e2, _, m2, h2 = dispatch_remote_ocr_with_failover(sentinel, b_bot, use_fallback=True, num_ctx=8192, is_slice=True)
                if not t_top.startswith("ERROR:") and not t_bot.startswith("ERROR:"):
                    t_top_c = "" if t_top.strip().upper() in ("NONE", "NONE.") else t_top.strip()
                    t_bot_c = "" if t_bot.strip().upper() in ("NONE", "NONE.") else t_bot.strip()
                    text = f"{t_top_c}\n\n{t_bot_c}".strip() or "NONE"
                    elapsed = round(elapsed + e1 + e2, 2)
                    used_model = m2
                    used_host = f"{h1}/{h2}" if h1 != h2 else h1
                    mode = "vision_tier4_sliced"

            is_fail = text.startswith("ERROR:")
            if not is_fail and dhash:
                db.put_cached_page(dhash, text, mode, used_model)

            pages_out[idx] = {
                "page_number": pno,
                "raw_text": text,
                "is_blank_or_cover": (not is_fail) and (text.upper() in ("NONE", "NONE.", "BLANK", "")),
                "char_count": len(text),
                "extraction_mode": mode,
                "model": used_model,
                "node": f"benchly_{used_host}",
                "elapsed_sec": elapsed,
                "extracted_at": datetime.datetime.now().isoformat(),
            }
            with doc_lock:
                vision_done += 1
            print(
                f"   {'❌' if is_fail else '✅'} [{used_host}] p{pno:03d}/{total_pages:03d} [{used_model}] "
                f"{elapsed:5.2f}s -> {len(text):4d} chars ({filename[:24]})",
                flush=True,
            )

        # Concurrency matches live cluster size (minimum 6, up to 24 threads waiting on slots)
        pool_size = max(6, min(24, sentinel.active_slots_count + 3))
        with concurrent.futures.ThreadPoolExecutor(max_workers=pool_size) as ex:
            list(ex.map(_prep_and_run, vision_indices))

    doc.close()

    errors = sum(1 for p in pages_out if not p or p.get("raw_text", "").startswith("ERROR:"))
    elapsed_book = round(time.perf_counter() - t_book, 2)
    if errors > 0:
        print(f"   ❌ [CLUSTER FAILED] {filename}: {errors}/{total_pages} page errors -> releasing back to pending.", flush=True)
        db.unclaim(fid, "pending")
        return False

    book_payload = {
        "drive_file_id": fid,
        "filename": filename,
        "collection": col,
        "book_slug": slug,
        "sha256": sha256,
        "total_pages": total_pages,
        "parsed_pages": len(pages_out),
        "total_chars": sum(p.get("char_count", 0) for p in pages_out if p),
        "cpu_pages": cpu_cnt,
        "bijoy_pages": bijoy_cnt,
        "vision_pages": vision_done,
        "cache_hits": cache_hits,
        "blank_pages": blank_cnt,
        "elapsed_seconds": elapsed_book,
        "compiled_at": datetime.datetime.now().isoformat(),
        "pipeline_version": "cluster_ultra_parser_v1.0",
        "pages": pages_out,
    }

    os.makedirs(os.path.join(ZSTD_OUT_DIR, col), exist_ok=True)
    zst_path = os.path.join(ZSTD_OUT_DIR, col, f"{slug}.json.zst")
    raw_bytes = json.dumps(book_payload, ensure_ascii=False).encode("utf-8")
    with open(zst_path + ".tmp", "wb") as f:
        f.write(zstd.compress(raw_bytes, level=3))
    os.replace(zst_path + ".tmp", zst_path)

    final_out = zst_path
    if compat_book_json:
        book_dir = os.path.join(OUTPUT_DIR, col, slug)
        os.makedirs(book_dir, exist_ok=True)
        bj_path = os.path.join(book_dir, "book.json")
        with open(bj_path + ".tmp", "w", encoding="utf-8") as f:
            f.write(raw_bytes.decode("utf-8"))
        os.replace(bj_path + ".tmp", bj_path)
        final_out = bj_path

    db.mark_book(
        fid,
        "completed",
        sha256=sha256,
        total_pages=total_pages,
        cpu_pages=cpu_cnt,
        bijoy_pages=bijoy_cnt,
        vision_pages=vision_done,
        blank_pages=blank_cnt,
        output_path=final_out,
        elapsed_sec=elapsed_book,
    )
    if tracker and tracker.enabled:
        tracker.mark_completed(fid, total_pages=total_pages, completed_pages=total_pages, output_json=final_out)

    pps = round(total_pages / max(elapsed_book, 0.01), 2)
    print(
        f"🎉🛰️ [CLUSTER DONE] {filename} | {total_pages}p in {elapsed_book}s ({pps} p/s) | "
        f"zstd={os.path.getsize(zst_path)//1024}KB | sheet=SYNCED -> {final_out}",
        flush=True,
    )
    return True


def main() -> None:
    parser = argparse.ArgumentParser(description="PREP404 5-Tier Remote LabPC Cluster Parser")
    parser.add_argument("--workers-per-node", type=int, default=3, help="Concurrent OCR slots per online LabPC (default: 3)")
    parser.add_argument("--book-concurrency", type=int, default=2, help="Books processed in parallel across cluster (default: 2)")
    parser.add_argument("--probe-interval", type=int, default=20, help="Seconds between full LabPC fleet pings (default: 20)")
    parser.add_argument("--collection", default="", help="Restrict to one collection")
    parser.add_argument("--max-books", type=int, default=0, help="Stop after N books (0 = unlimited)")
    parser.add_argument("--no-compat-json", action="store_true", help="Write only .json.zst")
    parser.add_argument("--no-sheet", action="store_true", help="Disable Google Sheet sync")
    parser.add_argument("--worker-name", default="Cluster-LabPC-Ultra", help="Worker name reported to Google Sheet")
    args = parser.parse_args()

    ensure_dirs()
    os.makedirs(CLUSTER_TMP_DIR, exist_ok=True)

    tracker = None if args.no_sheet else CloudTracker(worker_override=args.worker_name)
    db = ClusterStateDB()
    reset_cnt = db.release_stale_cluster_claims(tracker)
    sheet_info = db.sync_from_sheet(tracker) if tracker and tracker.enabled else {}
    print(f"🛰️ [CLUSTER START] Released {reset_cnt} stale locks | Google Sheet sync: {sheet_info}", flush=True)

    sentinel = ClusterUltraSentinel(workers_per_node=args.workers_per_node, probe_interval_sec=args.probe_interval)
    sentinel.start()

    snap_online = [h for h, v in sentinel.node_status.items() if v.get("status") == "ONLINE"]
    snap_setup = [h for h, v in sentinel.node_status.items() if v.get("status") == "SETTING_UP"]
    snap_off = [h for h, v in sentinel.node_status.items() if v.get("status") == "OFFLINE"]
    print(
        f"📡 [INITIAL FLEET PING] ONLINE ({len(snap_online)}): {sorted(snap_online)} [{sentinel.active_slots_count} slots] | "
        f"SETTING_UP: {sorted(snap_setup)} | OFFLINE ({len(snap_off)}): {sorted(snap_off)}",
        flush=True,
    )

    claim_lock = threading.Lock()
    stop_event = threading.Event()
    done_count = 0
    count_lock = threading.Lock()
    skip_fids: set[str] = set()
    active_fids: set[str] = set()

    def _try_claim_candidate_list(candidates: list[dict[str, Any]], allow_reclaim: bool = False) -> dict[str, Any] | None:
        for meta in candidates:
            fid = meta["drive_file_id"]
            if fid in skip_fids or fid in active_fids:
                continue
            if not db.try_atomic_claim(fid, allow_reclaim=allow_reclaim):
                continue
            if tracker and tracker.enabled:
                if tracker.is_already_completed(fid):
                    db.mark_book(fid, "completed")
                    continue
                claimed_other, holder = tracker.is_claimed_by_other(fid)
                if claimed_other:
                    print(f"🔒 [SHEET LOCKED] {meta['filename']} held by {holder} — skipping.", flush=True)
                    db.unclaim(fid, "pending")
                    skip_fids.add(fid)
                    continue
                if not tracker.claim(fid, book_title=meta["filename"], collection=meta["collection"]):
                    print(f"🔒 [CLAIM DENIED] {meta['filename']} — skipping.", flush=True)
                    db.unclaim(fid, "pending")
                    skip_fids.add(fid)
                    continue
            active_fids.add(fid)
            return meta
        return None

    def _claim_next_book() -> dict[str, Any] | None:
        with claim_lock:
            col_filter = args.collection or None
            if tracker and tracker.enabled:
                tracker.refresh_cache()
                hanging_ids, failed_ids = tracker.get_priority_ids()
                if hanging_ids:
                    picked = _try_claim_candidate_list(db.get_books_by_ids(hanging_ids, col_filter), allow_reclaim=True)
                    if picked:
                        print(f"🔁 [RECOVERY] Re-claiming hanging InProgress book: {picked['filename']}", flush=True)
                        return picked
                if failed_ids:
                    picked = _try_claim_candidate_list(db.get_books_by_ids(failed_ids, col_filter), allow_reclaim=True)
                    if picked:
                        print(f"🩹 [RETRY FAILED] Re-claiming failed book: {picked['filename']}", flush=True)
                        return picked
            batch = db.fetch_and_claim_candidates(limit=30, collection=col_filter)
            if not batch:
                return None
            return _try_claim_candidate_list(batch, allow_reclaim=False)

    def _book_worker_loop(wid: int) -> None:
        nonlocal done_count
        while not stop_event.is_set():
            with count_lock:
                if args.max_books > 0 and done_count >= args.max_books:
                    stop_event.set()
                    return

            if sentinel.active_slots_count == 0:
                print(f"⏳ [CLUSTER W{wid}] 0 online LabPC slots ready — waiting 15s for nodes...", flush=True)
                time.sleep(15)
                continue

            meta = _claim_next_book()
            if meta is None:
                # Either queue empty or all candidates locked momentarily
                rem = db.fetch_and_claim_candidates(limit=30, collection=args.collection or None)
                if not any(r["drive_file_id"] not in skip_fids for r in rem):
                    if not rem:
                        stop_event.set()
                        return
                    skip_fids.clear()
                time.sleep(5)
                continue

            fid = meta["drive_file_id"]
            temp_pdf = None
            pdf_path = meta.get("local_source_path")
            try:
                if not pdf_path or not os.path.exists(pdf_path):
                    print(f"\n📥🛰️ [CLUSTER W{wid} DOWNLOAD] {meta['filename']} ({meta['size_bytes']/1e6:.1f} MB)", flush=True)
                    temp_pdf = cluster_download_drive_pdf(fid)
                    pdf_path = temp_pdf

                ok = process_single_pdf_cluster(
                    pdf_path,
                    meta,
                    db,
                    sentinel,
                    compat_book_json=not args.no_compat_json,
                    tracker=tracker,
                )
                if ok:
                    with count_lock:
                        done_count += 1
                else:
                    with claim_lock:
                        skip_fids.add(fid)
            except Exception as exc:
                print(f"❌ [CLUSTER ERROR] {meta['filename']}: {exc}", flush=True)
                with claim_lock:
                    skip_fids.add(fid)
                db.unclaim(fid, "pending")
            finally:
                with claim_lock:
                    active_fids.discard(fid)
                cleanup_cluster_temp(temp_pdf)

    try:
        with concurrent.futures.ThreadPoolExecutor(max_workers=max(1, args.book_concurrency)) as ex:
            futs = [ex.submit(_book_worker_loop, i + 1) for i in range(max(1, args.book_concurrency))]
            for f in futs:
                f.result()
    finally:
        sentinel.stop()


if __name__ == "__main__":
    main()
```

#### `gemini_rate_limited_parser.py` (577 lines)

**Path:** `D:\Prep404\Prep404_Datasets\Books\aapathshala_parser\gemini_rate_limited_parser.py`

```python
"""
PREP404 - Rate-Limited Multi-Key Gemini API Vision Parser

Safely rotates 8 Google Gemini API keys stored in notepad (gemini_api_keys.txt).
Enforces strict per-key RPM (Requests Per Minute) sliding windows, automatic
round-robin rotation, polite pacing, and automatic cooldown resets on HTTP 429.
Guarantees zero API bans, zero rate-limit violations, and verified zero-error book.json.
"""

import argparse
import base64
import collections
import concurrent.futures
import datetime
import json
import logging
import os
import sys
import threading
import time
import urllib.error
import urllib.request
from typing import Any, Dict, List, Optional, Tuple

import pymupdf

# Load project path
SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
if SCRIPT_DIR not in sys.path:
    sys.path.insert(0, SCRIPT_DIR)

from config import (
    MANIFEST_PATH,
    OUTPUT_DIR,
)
from fast_runner import OCR_PROMPT
from cloud_tracker import CloudTracker
from downloader import download_drive_pdf

logger = logging.getLogger("gemini_parser")
logging.basicConfig(level=logging.INFO, format="%(asctime)s [%(levelname)s] %(message)s")

# Key file paths (searches parent directory gemini_api_keys.txt first, then local)
DEFAULT_KEY_FILES = [
    os.path.join(os.path.dirname(SCRIPT_DIR), "gemini_api_keys.txt"),
    os.path.join(SCRIPT_DIR, "gemini_api_keys.txt"),
    r"D:\Prep404\Prep404_Datasets\Books\gemini_api_keys.txt",
    r"D:\Books\gemini_api_keys.txt",
]

# Conservative rate limits per (key, model) bucket
DEFAULT_SAFE_RPM = 8          # Max 8 requests per 60-second sliding window per (key, model)
MODEL_POOL = [
    "gemini-3.5-flash-lite",
    "gemini-3.8-flash",
    "gemini-3.1-flash-lite",
]
DEFAULT_MODEL = MODEL_POOL[0]
FALLBACK_MODEL = MODEL_POOL[1]
MIN_PACING_SEC = 0.5          # Minimum delay between consecutive HTTP calls


class GeminiKeyPool:
    """Thread-safe, rate-limiting (key, model) pool with sliding-window RPM enforcement."""

    def __init__(
        self,
        key_file: Optional[str] = None,
        safe_rpm: int = DEFAULT_SAFE_RPM,
        models: Optional[List[str]] = None,
    ):
        self.safe_rpm = safe_rpm
        self.lock = threading.Lock()
        self.keys: List[str] = []
        self.models: List[str] = list(models) if models else list(MODEL_POOL)
        self._rr_index = 0

        # Per-(key, model) state
        self._slot_state: Dict[Tuple[str, str], Dict[str, Any]] = {}
        self._slots: List[Tuple[str, str]] = []

        self._load_keys(key_file)

    def _load_keys(self, key_file: Optional[str]):
        paths = [key_file] if key_file else DEFAULT_KEY_FILES
        loaded_keys = []
        for p in paths:
            if p and os.path.exists(p):
                try:
                    with open(p, "r", encoding="utf-8") as f:
                        for line in f:
                            s = line.strip()
                            if s and not s.startswith("#"):
                                loaded_keys.append(s)
                    if loaded_keys:
                        print(f"ðŸ”‘ Loaded {len(loaded_keys)} Gemini API keys from '{p}'", flush=True)
                        break
                except Exception as e:
                    print(f"âš ï¸  Error reading keys from '{p}': {e}", flush=True)

        if not loaded_keys:
            raise RuntimeError(f"No Gemini API keys found! Please populate {DEFAULT_KEY_FILES[0]}")

        self.keys = loaded_keys
        self._slots = []
        for m in self.models:
            for k in self.keys:
                slot = (k, m)
                self._slots.append(slot)
                self._slot_state[slot] = {
                    "timestamps": collections.deque(),
                    "cooldown_until": 0.0,
                    "total_calls": 0,
                    "total_errors": 0,
                }

    def acquire_slot(self, timeout: Optional[float] = None) -> Tuple[str, str]:
        """Acquires the next available (key, model) slot within safe RPM limits, looping across models & keys."""
        t_start = time.time()
        while timeout is None or (time.time() - t_start < timeout):
            with self.lock:
                now = time.time()
                num_slots = len(self._slots)
                if num_slots == 0:
                    raise RuntimeError("All Gemini (key, model) slots have been removed or exhausted!")

                for i in range(num_slots):
                    idx = (self._rr_index + i) % num_slots
                    slot = self._slots[idx]
                    st = self._slot_state[slot]

                    while st["timestamps"] and (now - st["timestamps"][0]) > 60.0:
                        st["timestamps"].popleft()

                    if now >= st["cooldown_until"] and len(st["timestamps"]) < self.safe_rpm:
                        st["timestamps"].append(now)
                        st["total_calls"] += 1
                        self._rr_index = (idx + 1) % num_slots
                        return slot

                earliest_available = float("inf")
                for slot in self._slots:
                    st = self._slot_state[slot]
                    wait_cool = max(0.0, st["cooldown_until"] - now)
                    wait_win = 0.0
                    if len(st["timestamps"]) >= self.safe_rpm:
                        oldest = st["timestamps"][0]
                        wait_win = max(0.0, 60.0 - (now - oldest) + 0.1)
                    wait_needed = max(wait_cool, wait_win)
                    if wait_needed < earliest_available:
                        earliest_available = wait_needed

            sleep_time = min(max(0.5, earliest_available), 5.0)
            print(f"  ⏳ [RATE LIMIT PACING] All {len(self._slots)} slots cooling down. Waiting {sleep_time:.1f}s...", flush=True)
            time.sleep(sleep_time)

        raise TimeoutError("Timed out waiting for an available Gemini (key, model) slot.")

    def acquire_key(self, timeout: Optional[float] = None) -> str:
        """Legacy wrapper returning only key."""
        key, _ = self.acquire_slot(timeout=timeout)
        return key

    def mark_cooldown(self, key: str, model: Optional[str] = None, duration_sec: float = 65.0):
        """Puts a specific (key, model) slot (or all models for key) into cooldown."""
        with self.lock:
            targets = [(key, model)] if model else [(k, m) for (k, m) in self._slots if k == key]
            for slot in targets:
                st = self._slot_state.get(slot)
                if st is not None:
                    st["cooldown_until"] = time.time() + duration_sec
                    st["total_errors"] += 1
            masked = key[:12] + "..." + key[-4:]
            m_label = model or "all-models"
            print(f"  ⚠️ [SLOT COOLDOWN] {masked} [{m_label}] paused for {duration_sec:.0f}s", flush=True)

    def remove_key(self, key: str, reason: str = "HTTP 403 Permission Denied"):
        """Permanently purges a dead/unauthorized key across all models."""
        with self.lock:
            if key in self.keys:
                self.keys.remove(key)
            self._slots = [s for s in self._slots if s[0] != key]
            masked = key[:12] + "..." + key[-4:]
            print(f"  🚫 [KEY PURGED] Key {masked} permanently removed ({reason}). Remaining keys: {len(self.keys)}", flush=True)

    def get_stats(self) -> Dict[str, Any]:
        with self.lock:
            now = time.time()
            res = {}
            for (k, m) in self._slots:
                st = self._slot_state[(k, m)]
                active_in_60s = sum(1 for t in st["timestamps"] if (now - t) <= 60.0)
                is_cooldown = now < st["cooldown_until"]
                res[f"{k[:12]}..:{m}"] = {
                    "active_rpm": active_in_60s,
                    "cooldown": is_cooldown,
                    "cooldown_remaining": max(0.0, st["cooldown_until"] - now),
                    "total_calls": st["total_calls"],
                    "total_errors": st["total_errors"],
                }
            return res


def call_gemini_generate(key: str, b64_img: str, model: str = DEFAULT_MODEL, timeout_sec: int = 60) -> Tuple[str, float]:
    """Sends high-res base64 image to Gemini API with robust error decoding."""
    url = f"https://generativelanguage.googleapis.com/v1beta/models/{model}:generateContent?key={key}"
    
    payload = {
        "contents": [
            {
                "parts": [
                    {"text": OCR_PROMPT},
                    {
                        "inlineData": {
                            "mimeType": "image/jpeg",
                            "data": b64_img
                        }
                    }
                ]
            }
        ],
        "generationConfig": {
            "temperature": 0.1,
            "maxOutputTokens": 8192,
        }
    }
    
    data_bytes = json.dumps(payload).encode("utf-8")
    req = urllib.request.Request(
        url,
        data=data_bytes,
        headers={"Content-Type": "application/json"}
    )

    t0 = time.time()
    try:
        with urllib.request.urlopen(req, timeout=timeout_sec) as resp:
            elapsed = round(time.time() - t0, 2)
            resp_data = json.loads(resp.read().decode("utf-8", errors="ignore"))
            candidates = resp_data.get("candidates") or []
            if not candidates:
                return "ERROR: No candidates returned from Gemini", elapsed
            parts = candidates[0].get("content", {}).get("parts") or []
            text = "".join(p.get("text", "") for p in parts)
            return text.strip(), elapsed
    except urllib.error.HTTPError as e:
        elapsed = round(time.time() - t0, 2)
        err_msg = e.read().decode("utf-8", errors="ignore")
        return f"HTTP_{e.code}: {err_msg[:450]}", elapsed
    except Exception as e:
        elapsed = round(time.time() - t0, 2)
        return f"ERROR: {str(e)[:150]}", elapsed


def parse_page_gemini(
    key_pool: GeminiKeyPool,
    idx: int,
    pno: int,
    total_pages: int,
    itype: str,
    payload_data: Any,
    page_json_path: str,
    model: str = DEFAULT_MODEL
) -> Dict[str, Any]:
    """Parses a single page using the Gemini rate-limited pool."""
    if itype == "cached":
        with open(page_json_path, "r", encoding="utf-8") as f:
            return json.load(f)

    if itype == "digital_text":
        text_content = payload_data
        page_data = {
            "page_number": pno,
            "raw_text": text_content,
            "is_blank_or_cover": len(text_content.strip()) == 0,
            "char_count": len(text_content),
            "extraction_mode": "digital_text",
            "model": "pymupdf_direct",
            "node": "local_cpu",
            "elapsed_sec": 0.01,
            "extracted_at": datetime.datetime.now().isoformat(),
        }
        with open(page_json_path, "w", encoding="utf-8") as f:
            json.dump(page_data, f, ensure_ascii=False, indent=2)
        print(f"  âš¡ [DIGITAL FAST-PATH] p{pno:03d}/{total_pages:03d} -> {len(text_content)} chars", flush=True)
        return page_data

    b64_full = payload_data["full"] if isinstance(payload_data, dict) else payload_data

    retries = 0
    content = ""
    elapsed = 0.0
    used_key = ""
    active_model = model

    while retries < 15:
        used_key, active_model = key_pool.acquire_slot()
        masked_key = used_key[:12] + "..." + used_key[-4:]

        content, elapsed = call_gemini_generate(used_key, b64_full, model=active_model)

        if content.startswith("HTTP_403") or "PERMISSION_DENIED" in content:
            key_pool.remove_key(used_key, reason="Free tier disabled on project")
            retries += 1
            continue
        elif content.startswith("HTTP_429"):
            is_daily = ("exceeded your current quota" in content.lower()) or ("perday" in content.lower())
            cool = 1800.0 if is_daily else 65.0
            key_pool.mark_cooldown(used_key, model=active_model, duration_sec=cool)
            retries += 1
            continue
        elif content.startswith("HTTP_503"):
            key_pool.mark_cooldown(used_key, model=active_model, duration_sec=30.0)
            retries += 1
            continue
        elif content.startswith("HTTP_") or content.startswith("ERROR:"):
            key_pool.mark_cooldown(used_key, model=active_model, duration_sec=15.0)
            retries += 1
            time.sleep(0.5)
            continue
        else:
            break

    is_fail = content.startswith("HTTP_") or content.startswith("ERROR:")
    is_blank = (not is_fail) and (content.upper() in ("NONE", "NONE.", "BLANK", "EMPTY") or len(content.strip()) == 0)

    page_data = {
        "page_number": pno,
        "raw_text": content,
        "is_blank_or_cover": is_blank,
        "char_count": len(content),
        "extraction_mode": "vision_gemini",
        "model": active_model,
        "node": f"gemini_{used_key[:12]}",
        "elapsed_sec": elapsed,
        "extracted_at": datetime.datetime.now().isoformat(),
    }

    with open(page_json_path, "w", encoding="utf-8") as f:
        json.dump(page_data, f, ensure_ascii=False, indent=2)

    if is_fail:
        print(f"  ❌ [FAIL] p{pno:03d}/{total_pages:03d} via {used_key[:12]} [{active_model}] in {elapsed}s: {content[:60]}", flush=True)
    else:
        print(f"  ✅ [SUCCESS] p{pno:03d}/{total_pages:03d} via {used_key[:12]} [{active_model}] in {elapsed}s -> {len(content)} chars", flush=True)

    return page_data


def process_book_gemini(item: dict, key_pool: GeminiKeyPool, tracker=None, model: str = DEFAULT_MODEL, concurrency: int = 4) -> bool:
    """Processes an entire book using Gemini API with zero errors."""
    fid = item["drive_file_id"]
    filename = item.get("filename", fid)
    col = item["collection"]
    book_slug = item["book_slug"]

    book_dir = os.path.join(OUTPUT_DIR, col, book_slug)
    pages_dir = os.path.join(book_dir, "pages")
    os.makedirs(pages_dir, exist_ok=True)
    book_json_path = os.path.join(book_dir, "book.json")

    # Skip if completed
    if os.path.exists(book_json_path):
        try:
            with open(book_json_path, "r", encoding="utf-8") as f:
                bdata = json.load(f)
                pages = bdata.get("pages", [])
                if bdata.get("total_pages", 0) > 0 and len(pages) == bdata["total_pages"]:
                    if any(p.get("char_count", 0) > 100 for p in pages):
                        print(f"[SKIP] {filename} already completed on disk.", flush=True)
                        return True
        except Exception:
            pass

    if tracker and tracker.enabled:
        if tracker.is_already_completed(fid):
            print(f"[CLOUD SKIP] {filename} already marked completed on Google Sheet.", flush=True)
            return True
        claimed = tracker.claim(fid, book_title=filename, collection=col)
        if not claimed:
            print(f"[CLAIM DENIED] Could not lock '{filename}' on Google Sheet. Skipping.", flush=True)
            return False

    temp_pdf: Optional[str] = None
    pdf_path = item.get("local_source_path")
    if not pdf_path or not os.path.exists(pdf_path):
        print(f"\n============================================================", flush=True)
        print(f"ðŸ“¥ [DOWNLOAD] {filename} (id={fid})", flush=True)
        try:
            temp_pdf = download_drive_pdf(fid, filename)
            pdf_path = temp_pdf
            sz = os.path.getsize(pdf_path)
            print(f"   Size: {sz / 1e6:.2f} MB", flush=True)
        except Exception as e:
            print(f"â Œ [DOWNLOAD FAIL] {filename}: {e}", flush=True)
            if tracker and tracker.enabled:
                tracker.mark_failed(fid, error_msg="Download failed")
            return False
    else:
        print(f"\n============================================================", flush=True)
        print(f"ðŸ“– [LOCAL] {filename}", flush=True)

    try:
        doc = pymupdf.open(pdf_path)
        total_pages = len(doc)
        print(f"ðŸš€ [START BOOK] {filename} | Total Pages: {total_pages} | Gemini Model: {model} | Concurrency: {concurrency}", flush=True)

        pages_tasks = []
        for idx in range(total_pages):
            pno = idx + 1
            page_json_path = os.path.join(pages_dir, f"p_{pno:04d}.json")
            if os.path.exists(page_json_path):
                try:
                    with open(page_json_path, "r", encoding="utf-8") as cf:
                        cd = json.load(cf)
                        if cd.get("raw_text") and not cd["raw_text"].startswith("HTTP_") and not cd["raw_text"].startswith("ERROR:"):
                            pages_tasks.append((idx, pno, total_pages, "cached", None, page_json_path))
                            continue
                except Exception:
                    pass

            page = doc[idx]
            text = page.get_text("text").strip()
            imgs = page.get_images()
            if len(imgs) == 0 and len(text) > 100 and not any(ord(c) == 0xFFFD for c in text):
                pages_tasks.append((idx, pno, total_pages, "digital_text", text, page_json_path))
            else:
                pw, ph = float(page.rect.width), float(page.rect.height)
                max_edge = max(pw, ph, 1.0)
                scale = min(1.5, 1200.0 / max_edge)
                pix = page.get_pixmap(matrix=pymupdf.Matrix(scale, scale))
                b64_img = base64.b64encode(pix.tobytes("jpeg", jpg_quality=85)).decode("ascii")
                payload = {"full": b64_img}
                pages_tasks.append((idx, pno, total_pages, "vision", payload, page_json_path))

        doc.close()
        t_start = time.time()
        pages_data = [None] * total_pages

        # Concurrently process pages within safe rate-limiting constraints
        with concurrent.futures.ThreadPoolExecutor(max_workers=concurrency) as ex:
            futs = {
                ex.submit(parse_page_gemini, key_pool, idx, pno, tot, itype, pdata, ppath, model): idx
                for (idx, pno, tot, itype, pdata, ppath) in pages_tasks
            }
            for fut in concurrent.futures.as_completed(futs):
                idx = futs[fut]
                pages_data[idx] = fut.result()

        elapsed_total = round(time.time() - t_start, 1)

        # Verification gate: ensure zero error pages
        has_errors = any((not p or p.get("raw_text", "").startswith("HTTP_") or p.get("raw_text", "").startswith("ERROR:")) for p in pages_data)
        if has_errors:
            err_count = sum(1 for p in pages_data if (not p or p.get("raw_text", "").startswith("HTTP_") or p.get("raw_text", "").startswith("ERROR:")))
            print(f"â Œ [VERIFICATION FAILED] {filename} has {err_count}/{total_pages} error pages! Not compiling book.json.\n", flush=True)
            return False

        # Assemble book.json
        book_json_data = {
            "drive_file_id": fid,
            "filename": filename,
            "collection": col,
            "book_slug": book_slug,
            "total_pages": total_pages,
            "parsed_pages": len(pages_data),
            "total_chars": sum(p.get("char_count", 0) for p in pages_data),
            "compiled_at": datetime.datetime.now().isoformat(),
            "pipeline_version": "gemini_rate_limited_v1.0",
            "model": model,
            "pages": pages_data,
        }

        with open(book_json_path, "w", encoding="utf-8") as bf:
            json.dump(book_json_data, bf, ensure_ascii=False, indent=2)

        print(f"ðŸŽ‰ [BOOK COMPLETED VIA GEMINI] {filename} | {total_pages} pages in {elapsed_total}s -> {book_json_path}", flush=True)

        if tracker and tracker.enabled:
            tracker.mark_completed(
                fid,
                total_pages=total_pages,
                completed_pages=total_pages,
                output_json=book_json_path,
            )

        return True

    finally:
        if temp_pdf and os.path.exists(temp_pdf):
            try:
                os.remove(temp_pdf)
            except Exception:
                pass


def main():
    parser = argparse.ArgumentParser(description="Rate-limited multi-key Gemini parser")
    parser.add_argument("--keys", default=None, help="Path to notepad file containing Gemini API keys")
    parser.add_argument("--rpm", type=int, default=DEFAULT_SAFE_RPM, help="Safe RPM per (key, model) slot (default: 8)")
    parser.add_argument("--model", default="auto", help=f"Gemini model or 'auto' to loop {MODEL_POOL}")
    parser.add_argument("--concurrency", type=int, default=4, help="Worker threads (default: 4)")
    args = parser.parse_args()

    models = list(MODEL_POOL) if args.model == "auto" else [args.model]
    effective_model_label = " -> ".join(models)

    print("=================================================================", flush=True)
    print("💎 PREP404 - Rate-Limited Multi-Key & Multi-Model Gemini Parser", flush=True)
    print("=================================================================", flush=True)

    key_pool = GeminiKeyPool(key_file=args.keys, safe_rpm=args.rpm, models=models)
    print(f"  Safe Limit: {args.rpm} RPM per (key, model) slot ({len(key_pool.keys)} keys x {len(models)} models = {len(key_pool._slots)} slots)", flush=True)
    print(f"  Gemini Models (Looping): {effective_model_label}", flush=True)
    print(f"  Anti-Ban Engine: Sliding-window pacing + Per-(key, model) Auto-cooldown\n", flush=True)

    tracker = CloudTracker()
    if tracker.enabled:
        print(f"📊 Google Sheet Tracker: ONLINE ({tracker.worker_name})", flush=True)

    if not os.path.exists(MANIFEST_PATH):
        print(f"â Œ Manifest not found at {MANIFEST_PATH}", flush=True)
        return

    with open(MANIFEST_PATH, "r", encoding="utf-8") as f:
        manifest = json.load(f)

    items = manifest.get("items", [])
    by_id = {
        it["drive_file_id"]: it
        for it in items
        if it.get("drive_file_id") and it.get("filename", "").lower().endswith(".pdf")
    }
    print(f"ðŸ“š Loaded {len(items)} catalog items.", flush=True)

    def _run_item(item: dict) -> None:
        try:
            success = process_book_gemini(item, key_pool, tracker=tracker, model=args.model, concurrency=args.concurrency)
            if success:
                item["status"] = "completed"
                time.sleep(2.0)
        except Exception as e:
            print(f"â Œ Error processing '{item.get('filename')}': {e}", flush=True)
            time.sleep(5.0)

    # Continuous 24/7 parsing loop
    while True:
        # 1. Priority: Hanging InProgress -> Failed -> Pending
        if tracker and tracker.enabled:
            tracker.refresh_cache(force=True)
            hanging_ids, failed_ids = tracker.get_priority_ids()
            for fid in hanging_ids:
                item = by_id.get(fid)
                if item and item.get("status") != "completed":
                    print(f"🔁 [GEMINI RECOVERY] Checking hanging InProgress: {item.get('filename')}", flush=True)
                    _run_item(item)
            for fid in failed_ids:
                item = by_id.get(fid)
                if item and item.get("status") != "completed":
                    print(f"🩹 [GEMINI RETRY FAILED] Retrying failed book: {item.get('filename')}", flush=True)
                    _run_item(item)

        for item in items:
            status = item.get("status", "pending")
            if status == "completed":
                continue
            filename = item.get("filename", "")
            if not filename.lower().endswith(".pdf"):
                continue
            _run_item(item)

        print("ðŸ”„ [SWEEP COMPLETED] Sleeping 15s before next check...", flush=True)
        time.sleep(15.0)


if __name__ == "__main__":
    main()
```

#### `cpu_fast_sweep.py` (322 lines)

**Path:** `D:\Prep404\Prep404_Datasets\Books\aapathshala_parser\cpu_fast_sweep.py`

```python
"""
Fast CPU-only sweep for pending HSC & Admission books (priority >= 88).

Checks pending books in UltraStateDB:
- If SHA-256 matches an already-completed book -> marks duplicate + syncs Sheet.
- If 100% CPU-solvable (PyMuPDF Unicode / Bijoy / blank, zero vision pages) ->
  claims on Sheet, writes .json.zst + book.json, marks completed in SQLite + Sheet.
- If any page requires GPU OCR -> marks gpu_pending in SQLite (without touching
  Google Sheet claims) so local_ultra_parser / cluster_ultra_parser handle it later.
"""

from __future__ import annotations

import argparse
import concurrent.futures
import datetime
import json
import os
import sqlite3
import sys
import threading
import time
from typing import Any

import pymupdf
import compression.zstd as zstd

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from cloud_tracker import CloudTracker  # noqa: E402
from local_ultra_parser import (  # noqa: E402
    OUTPUT_DIR,
    ZSTD_OUT_DIR,
    UltraStateDB,
    cleanup_temp_file,
    compute_sha256,
    count_pdf_watermark_xrefs,
    download_drive_pdf,
    extract_page_cpu,
)


def fetch_pending_high_prio(db_path: str, min_priority: int = 88) -> list[dict[str, Any]]:
    conn = sqlite3.connect(db_path, timeout=30.0)
    conn.row_factory = sqlite3.Row
    rows = conn.execute(
        """
        SELECT * FROM books
        WHERE status = 'pending' AND priority >= ?
        ORDER BY priority DESC, size_bytes ASC
        """,
        (min_priority,),
    ).fetchall()
    conn.close()
    return [dict(r) for r in rows]


def safe_mark_gpu_pending(
    db: UltraStateDB,
    fid: str,
    *,
    sha256: str,
    total_pages: int,
    cpu_cnt: int,
    bijoy_cnt: int,
    blank_cnt: int,
) -> None:
    with db._lock:
        db.conn.execute(
            """
            UPDATE books
            SET status='gpu_pending', sha256=?, total_pages=?, cpu_pages=?, bijoy_pages=?, blank_pages=?, updated_at=?
            WHERE drive_file_id=? AND status='pending'
            """,
            (
                sha256,
                total_pages,
                cpu_cnt,
                bijoy_cnt,
                blank_cnt,
                datetime.datetime.now().isoformat(),
                fid,
            ),
        )
        db.conn.commit()


def process_one_cpu_sweep(
    meta: dict[str, Any],
    db: UltraStateDB,
    tracker: CloudTracker | None,
    stats_lock: threading.Lock,
    stats: dict[str, int],
) -> None:
    fid = meta["drive_file_id"]
    filename = meta["filename"]
    col = meta["collection"]
    slug = meta["book_slug"]

    # Skip if already claimed or completed elsewhere
    if tracker and tracker.enabled:
        if tracker.is_already_completed(fid):
            db.mark_book(fid, "completed")
            with stats_lock:
                stats["sheet_completed"] += 1
            return
        claimed_other, _holder = tracker.is_claimed_by_other(fid)
        if claimed_other:
            with stats_lock:
                stats["skipped_claimed"] += 1
            return

    # Re-check local SQLite status right before downloading
    with db._lock:
        row = db.conn.execute("SELECT status FROM books WHERE drive_file_id=?", (fid,)).fetchone()
    if not row or row[0] != "pending":
        return

    t0 = time.perf_counter()
    temp_pdf = None
    pdf_path = meta.get("local_source_path")
    try:
        if not pdf_path or not os.path.exists(pdf_path):
            temp_pdf = download_drive_pdf(fid, filename)
            pdf_path = temp_pdf

        sha256, _ = compute_sha256(pdf_path)
        existing_out = db.find_completed_by_sha256(sha256)
        if existing_out and os.path.exists(existing_out):
            db.mark_book(fid, "duplicate", sha256=sha256, output_path=existing_out)
            if tracker and tracker.enabled:
                tracker.mark_completed(fid, total_pages=0, completed_pages=0, output_json=existing_out)
            with stats_lock:
                stats["duplicate"] += 1
            print(f"♻️ [SWEEP DEDUP] {filename} -> duplicate of {os.path.basename(existing_out)}", flush=True)
            return

        doc = pymupdf.open(pdf_path)
        total_pages = len(doc)
        wm_xrefs = count_pdf_watermark_xrefs(doc)

        pages_out: list[dict[str, Any]] = []
        vision_indices: list[int] = []
        cpu_cnt = bijoy_cnt = blank_cnt = 0

        for idx in range(total_pages):
            pno = idx + 1
            res = extract_page_cpu(doc, idx, wm_xrefs)
            mode = res["mode"]
            if mode in ("digital_unicode", "digital_bijoy"):
                if mode == "digital_bijoy":
                    bijoy_cnt += 1
                else:
                    cpu_cnt += 1
                pages_out.append(
                    {
                        "page_number": pno,
                        "raw_text": res["text"],
                        "is_blank_or_cover": False,
                        "char_count": len(res["text"]),
                        "extraction_mode": mode,
                        "model": "pymupdf_bijoy_cpu" if mode == "digital_bijoy" else "pymupdf_unicode_cpu",
                        "node": "local_i9_cpu",
                        "elapsed_sec": 0.005,
                        "extracted_at": datetime.datetime.now().isoformat(),
                    }
                )
            elif mode == "blank":
                blank_cnt += 1
                pages_out.append(
                    {
                        "page_number": pno,
                        "raw_text": "NONE",
                        "is_blank_or_cover": True,
                        "char_count": 0,
                        "extraction_mode": "blank_cpu",
                        "model": "pymupdf_blank",
                        "node": "local_i9_cpu",
                        "elapsed_sec": 0.002,
                        "extracted_at": datetime.datetime.now().isoformat(),
                    }
                )
            else:
                vision_indices.append(idx)

        doc.close()

        if vision_indices:
            safe_mark_gpu_pending(
                db,
                fid,
                sha256=sha256,
                total_pages=total_pages,
                cpu_cnt=cpu_cnt,
                bijoy_cnt=bijoy_cnt,
                blank_cnt=blank_cnt,
            )
            with stats_lock:
                stats["gpu_pending"] += 1
            dt = round(time.perf_counter() - t0, 2)
            print(
                f"⏭️ [SWEEP GPU_NEEDED] {filename} ({total_pages}p: cpu={cpu_cnt+bijoy_cnt}, scan={len(vision_indices)}) in {dt}s",
                flush=True,
            )
            return

        # 100% CPU-solved! Claim on Sheet and save
        if tracker and tracker.enabled:
            if not tracker.claim(fid, book_title=filename, collection=col):
                with stats_lock:
                    stats["skipped_claimed"] += 1
                print(f"🔒 [SWEEP CLAIM DENIED] {filename}", flush=True)
                return

        elapsed_book = round(time.perf_counter() - t0, 2)
        book_payload = {
            "drive_file_id": fid,
            "filename": filename,
            "collection": col,
            "book_slug": slug,
            "sha256": sha256,
            "total_pages": total_pages,
            "parsed_pages": len(pages_out),
            "total_chars": sum(p.get("char_count", 0) for p in pages_out),
            "cpu_pages": cpu_cnt,
            "bijoy_pages": bijoy_cnt,
            "vision_pages": 0,
            "cache_hits": 0,
            "blank_pages": blank_cnt,
            "elapsed_seconds": elapsed_book,
            "compiled_at": datetime.datetime.now().isoformat(),
            "pipeline_version": "cpu_fast_sweep_v1.0",
            "pages": pages_out,
        }

        os.makedirs(os.path.join(ZSTD_OUT_DIR, col), exist_ok=True)
        zst_path = os.path.join(ZSTD_OUT_DIR, col, f"{slug}.json.zst")
        raw_bytes = json.dumps(book_payload, ensure_ascii=False).encode("utf-8")
        with open(zst_path + ".tmp", "wb") as f:
            f.write(zstd.compress(raw_bytes, level=3))
        os.replace(zst_path + ".tmp", zst_path)

        book_dir = os.path.join(OUTPUT_DIR, col, slug)
        os.makedirs(book_dir, exist_ok=True)
        bj_path = os.path.join(book_dir, "book.json")
        with open(bj_path + ".tmp", "w", encoding="utf-8") as f:
            f.write(raw_bytes.decode("utf-8"))
        os.replace(bj_path + ".tmp", bj_path)

        db.mark_book(
            fid,
            "completed",
            sha256=sha256,
            total_pages=total_pages,
            cpu_pages=cpu_cnt,
            bijoy_pages=bijoy_cnt,
            vision_pages=0,
            blank_pages=blank_cnt,
            output_path=bj_path,
            elapsed_sec=elapsed_book,
        )
        if tracker and tracker.enabled:
            tracker.mark_completed(
                fid,
                total_pages=total_pages,
                completed_pages=total_pages,
                output_json=bj_path,
            )

        with stats_lock:
            stats["cpu_completed"] += 1
            stats["cpu_pages_completed"] += total_pages
        print(
            f"⚡ [SWEEP DONE] {filename} | {total_pages}p (unicode={cpu_cnt}, bijoy={bijoy_cnt}, blank={blank_cnt}) in {elapsed_book}s",
            flush=True,
        )
    except Exception as exc:
        with stats_lock:
            stats["errors"] += 1
        print(f"❌ [SWEEP ERROR] {filename}: {exc}", flush=True)
    finally:
        cleanup_temp_file(temp_pdf)


def main() -> None:
    parser = argparse.ArgumentParser(description="Fast CPU-only sweep for pending HSC/Admission books")
    parser.add_argument("--min-priority", type=int, default=88)
    parser.add_argument("--workers", type=int, default=4)
    args = parser.parse_args()

    db = UltraStateDB()
    tracker = CloudTracker(worker_override="Laptop-1-Nika-CPU-Sweep")
    if tracker.enabled:
        tracker.refresh_cache()

    books = fetch_pending_high_prio(db.db_path, min_priority=args.min_priority)
    print(f"⚡ [CPU FAST SWEEP] Found {len(books)} pending books with priority >= {args.min_priority} | workers={args.workers}", flush=True)

    stats_lock = threading.Lock()
    stats = {
        "cpu_completed": 0,
        "cpu_pages_completed": 0,
        "duplicate": 0,
        "gpu_pending": 0,
        "skipped_claimed": 0,
        "sheet_completed": 0,
        "errors": 0,
    }

    t_start = time.perf_counter()
    with concurrent.futures.ThreadPoolExecutor(max_workers=args.workers) as ex:
        futs = [ex.submit(process_one_cpu_sweep, b, db, tracker, stats_lock, stats) for b in books]
        for i, fut in enumerate(concurrent.futures.as_completed(futs), 1):
            fut.result()
            if i % 50 == 0 or i == len(books):
                dt = round(time.perf_counter() - t_start, 1)
                print(f"📊 [SWEEP PROGRESS {i}/{len(books)} in {dt}s] {stats}", flush=True)

    print(f"🏁 [CPU FAST SWEEP FINISHED] Final stats: {stats}", flush=True)


if __name__ == "__main__":
    main()
```

#### `benchmark_local_ocr.py` (200 lines)

**Path:** `D:\Prep404\Prep404_Datasets\Books\aapathshala_parser\benchmark_local_ocr.py`

```python
"""Head-to-head RTX 4060 local OCR benchmark on real Bangladeshi textbook & question bank scans.

Tests:
  - glm-ocr (0.9B dedicated OCR VLM)
  - qwen3-vl:2b (2B multilingual VLM)
  - qwen2.5vl:7b (current baseline)
Also tests parallel concurrency (workers=2/3) on compact models and measures
pages/sec, VRAM usage (nvidia-smi), char counts, Bengali Unicode density, and sample quality.
"""

from __future__ import annotations

import base64
import concurrent.futures
import json
import os
import subprocess
import sys
import time
import urllib.request

OLLAMA_URL = "http://127.0.0.1:11434"

BENCH_DIR = r"C:\Users\User\.gemini\antigravity\brain\8bc07088-b2ea-402c-91d1-27c2264d1375\scratch\bench_pages"
OUT_JSON = r"C:\Users\User\.gemini\antigravity\brain\8bc07088-b2ea-402c-91d1-27c2264d1375\scratch\ocr_benchmark_results.json"

GENERAL_PROMPT = (
    "Transcribe all visible text, formulas (in LaTeX $...$), tables (Markdown), "
    "MCQs, options, and answers on this page verbatim in the original language "
    "(keep Bengali in Bengali Unicode, never translate, no \\documentclass boilerplate). "
    "Stop immediately after the last visible line."
)

# GLM-OCR was specifically trained on short task prompts like "Text Recognition:"
GLM_PROMPT = "Text Recognition:"


def get_vram_used_mb() -> int:
    try:
        out = subprocess.check_output(
            ["nvidia-smi", "--query-gpu=memory.used", "--format=csv,noheader,nounits"],
            text=True,
            timeout=5,
        ).strip()
        return int(out.splitlines()[0].strip())
    except Exception:
        return -1


def unload_model(model: str) -> None:
    try:
        payload = json.dumps({"model": model, "keep_alive": 0}).encode("utf-8")
        req = urllib.request.Request(
            f"{OLLAMA_URL}/api/generate",
            data=payload,
            headers={"Content-Type": "application/json"},
        )
        with urllib.request.urlopen(req, timeout=15) as resp:
            resp.read()
        time.sleep(1.0)
    except Exception:
        pass


def call_ollama(model: str, img_path: str, prompt: str, num_ctx: int = 4096) -> dict:
    with open(img_path, "rb") as f:
        b64 = base64.b64encode(f.read()).decode("ascii")

    payload = {
        "model": model,
        "messages": [{"role": "user", "content": prompt, "images": [b64]}],
        "think": False,
        "options": {"num_ctx": num_ctx, "temperature": 0.0, "repeat_penalty": 1.08, "num_predict": 4096},
        "stream": True,
    }
    t0 = time.perf_counter()
    req = urllib.request.Request(
        f"{OLLAMA_URL}/api/chat",
        data=json.dumps(payload).encode("utf-8"),
        headers={"Content-Type": "application/json"},
    )
    chunks: list[str] = []
    eval_count = 0
    eval_duration_ns = 0
    prompt_eval_duration_ns = 0
    done_reason = ""
    try:
        with urllib.request.urlopen(req, timeout=180) as resp:
            for line in resp:
                line = line.strip()
                if not line:
                    continue
                try:
                    c = json.loads(line.decode("utf-8", errors="ignore"))
                    msg = c.get("message", {}).get("content", "")
                    if msg:
                        chunks.append(msg)
                    if c.get("done"):
                        eval_count = c.get("eval_count", 0)
                        eval_duration_ns = c.get("eval_duration", 0)
                        prompt_eval_duration_ns = c.get("prompt_eval_duration", 0)
                        done_reason = c.get("done_reason", "")
                        break
                except Exception:
                    pass
    except Exception as e:
        return {"error": str(e), "elapsed": round(time.perf_counter() - t0, 2)}

    elapsed = round(time.perf_counter() - t0, 2)
    text = "".join(chunks).strip()
    bn_chars = sum(1 for ch in text if "\u0980" <= ch <= "\u09FF")
    tok_s = round(eval_count / (eval_duration_ns / 1e9), 1) if eval_duration_ns > 0 else 0.0
    return {
        "image": os.path.basename(img_path),
        "elapsed_sec": elapsed,
        "chars": len(text),
        "bn_chars": bn_chars,
        "eval_tokens": eval_count,
        "tok_per_sec": tok_s,
        "prefill_sec": round(prompt_eval_duration_ns / 1e9, 2),
        "done_reason": done_reason,
        "has_latex_boiler": "\\documentclass" in text,
        "sample": text[:600],
        "full_text": text,
    }


def main() -> None:
    pages = sorted(
        os.path.join(BENCH_DIR, f)
        for f in os.listdir(BENCH_DIR)
        if f.lower().endswith((".jpg", ".png"))
    )
    print(f"Benchmarking {len(pages)} real pages: {[os.path.basename(p) for p in pages]}", flush=True)

    # Check installed models
    with urllib.request.urlopen(f"{OLLAMA_URL}/api/tags", timeout=5) as resp:
        installed = {m["name"] for m in json.loads(resp.read().decode()).get("models", [])}
    print(f"Installed Ollama models: {sorted(installed)}", flush=True)

    configs = [
        ("glm-ocr:latest", GLM_PROMPT, 6144, 2),
        ("qwen3-vl:2b", GENERAL_PROMPT, 6144, 2),
        ("qwen2.5vl:7b", GENERAL_PROMPT, 4096, 1),
    ]

    all_results = {}
    for model, prompt, num_ctx, workers in configs:
        if model not in installed and model.replace(":latest", "") not in installed:
            print(f"[SKIP] {model} not installed", flush=True)
            continue
        print(f"\n{'='*70}\nMODEL: {model} (workers={workers}, num_ctx={num_ctx})\n{'='*70}", flush=True)
        # Warmup on 1st page (don't count model load time)
        w = call_ollama(model, pages[0], prompt, num_ctx=num_ctx)
        vram = get_vram_used_mb()
        print(f"  [WARMUP] {w.get('image')} -> {w.get('elapsed_sec')}s | {w.get('tok_per_sec')} tok/s | VRAM: {vram} MiB", flush=True)

        # Timed run across ALL pages
        t0 = time.perf_counter()
        if workers == 1:
            results = [call_ollama(model, p, prompt, num_ctx=num_ctx) for p in pages]
        else:
            with concurrent.futures.ThreadPoolExecutor(max_workers=workers) as ex:
                results = list(ex.map(lambda p: call_ollama(model, p, prompt, num_ctx=num_ctx), pages))
        total_sec = round(time.perf_counter() - t0, 2)
        vram_peak = get_vram_used_mb()

        for r in results:
            if "error" in r:
                print(f"  ERR {r}", flush=True)
            else:
                print(
                    f"  {r['image']:20s} | {r['elapsed_sec']:6.2f}s (prefill {r['prefill_sec']:4.2f}s) | "
                    f"{r['tok_per_sec']:5.1f} tok/s | {r['chars']:4d} chars (bn={r['bn_chars']:4d}) | boiler={r['has_latex_boiler']}",
                    flush=True,
                )
        pps = round(len(pages) / total_sec, 3) if total_sec > 0 else 0
        print(
            f"  ==> TOTAL: {len(pages)} pages in {total_sec:.2f}s = {pps:.3f} pages/sec "
            f"({round(total_sec/len(pages), 2)} s/page) | VRAM: {vram_peak} MiB",
            flush=True,
        )
        all_results[f"{model}_w{workers}"] = {
            "model": model,
            "workers": workers,
            "total_sec": total_sec,
            "pages_per_sec": pps,
            "sec_per_page": round(total_sec / len(pages), 2),
            "vram_mib": vram_peak,
            "pages": results,
        }
        unload_model(model)

    with open(OUT_JSON, "w", encoding="utf-8") as f:
        json.dump(all_results, f, ensure_ascii=False, indent=2)
    print(f"\nSaved full benchmark results to {OUT_JSON}", flush=True)


if __name__ == "__main__":
    main()
```

#### `benchmark_surya.py` (103 lines)

**Path:** `D:\Prep404\Prep404_Datasets\Books\aapathshala_parser\benchmark_surya.py`

```python
"""Step 3 Benchmark: Surya OCR 2.5 (Q8_0 GGUF, 836 MB) via controlled CUDA llama-server on RTX 4060."""

from __future__ import annotations

import json
import os
import subprocess
import time
import urllib.request
from PIL import Image

LLAMA_BIN = r"d:\Books\aapathshala_parser\_bin\llama_cuda\llama-server.exe"
MODEL_PATH = r"d:\Books\aapathshala_parser\_models\surya_2_5\surya-2.5-Q8_0.gguf"
MMPROJ_PATH = r"d:\Books\aapathshala_parser\_models\surya_2_5\surya-2.5-mmproj.gguf"
BENCH = r"C:\Users\User\.gemini\antigravity\brain\8bc07088-b2ea-402c-91d1-27c2264d1375\scratch\bench_pages"
PORT = 8119

os.environ["SURYA_INFERENCE_BACKEND"] = "llamacpp"
os.environ["SURYA_INFERENCE_URL"] = f"http://127.0.0.1:{PORT}"
os.environ["SURYA_INFERENCE_PARALLEL"] = "2"


def wait_ready(port: int, timeout: float = 60.0) -> None:
    t0 = time.perf_counter()
    while time.perf_counter() - t0 < timeout:
        try:
            with urllib.request.urlopen(f"http://127.0.0.1:{port}/health", timeout=2) as r:
                if r.status == 200:
                    return
        except Exception:
            time.sleep(0.5)
    raise RuntimeError("llama-server did not become healthy in time")


def main() -> None:
    cmd = [
        LLAMA_BIN,
        "-m", MODEL_PATH,
        "--mmproj", MMPROJ_PATH,
        "-ngl", "99",
        "--host", "127.0.0.1",
        "--port", str(PORT),
        "--parallel", "2",
        "--ctx-size", "8192",
        "--flash-attn", "on",
        "--alias", "datalab-to/surya-ocr-2.5",
        "--jinja",
        "--special",
    ]
    print("Launching controlled llama-server for Surya 2.5...", flush=True)
    log_f = open(r"d:\Books\aapathshala_parser\_tmp\surya_llama.log", "wb")
    proc = subprocess.Popen(cmd, stdout=log_f, stderr=subprocess.STDOUT)
    try:
        t0 = time.perf_counter()
        wait_ready(PORT, timeout=60.0)
        print(f"llama-server ready in {time.perf_counter() - t0:.2f}s!", flush=True)
        print(
            subprocess.check_output(
                ["nvidia-smi", "--query-gpu=pstate,clocks.gr,memory.used,power.draw,temperature.gpu", "--format=csv"],
                text=True,
            ),
            flush=True,
        )

        from surya.recognition import RecognitionPredictor

        pred = RecognitionPredictor()
        names = ["bio_chem_p12.jpg", "scan_qbank_p10.jpg", "bio_cell_p10.jpg", "eng_pyq_p5.jpg"]
        imgs = [Image.open(os.path.join(BENCH, n)).convert("RGB") for n in names]

        # Warmup
        w_im = Image.open(os.path.join(BENCH, "scan_qbank_p25.jpg")).convert("RGB")
        tw = time.perf_counter()
        _ = pred([w_im], full_page=True)
        print(f"Warmup scan_qbank_p25.jpg: {time.perf_counter() - tw:.2f}s", flush=True)

        # Batched 4-page parallel run!
        t1 = time.perf_counter()
        results = pred(imgs, full_page=True)
        wall = round(time.perf_counter() - t1, 2)
        print(f"\n=== SURYA 2.5 (Q8_0, 2-SLOT CUDA) TOTAL: 4 pages in {wall}s ({wall/4:.2f} s/page = {4/wall:.3f} p/s) ===", flush=True)

        for name, res in zip(names, results):
            if hasattr(res, "blocks") and res.blocks:
                txt = "\n".join(getattr(b, "text", "") or getattr(b, "html", "") or str(b) for b in res.blocks)
            elif hasattr(res, "markdown") and res.markdown:
                txt = res.markdown
            else:
                txt = str(res)
            bn = sum(1 for c in txt if "\u0980" <= c <= "\u09FF")
            print(f"\n--- {name} | {len(txt)}c (bn={bn}) ---", flush=True)
            print(txt[:1300], flush=True)
    finally:
        proc.terminate()
        try:
            proc.wait(timeout=5)
        except subprocess.TimeoutExpired:
            proc.kill()
        log_f.close()


if __name__ == "__main__":
    main()
```

#### `cloud_tracker.py` (289 lines)

**Path:** `D:\Prep404\Prep404_Datasets\Books\aapathshala_parser\cloud_tracker.py`

```python
"""Cloud Live Tracker for multi-machine PDF parsing.

Enables multiple laptops to synchronize in real time via a Google Sheet Webhook API.
Ensures zero duplicate work and atomic claiming across machines.
"""

import datetime
import json
import logging
import os
import socket
import time
import urllib.error
import urllib.parse
import urllib.request

CONFIG_FILE = os.path.join(os.path.dirname(__file__), "tracker_config.json")
logger = logging.getLogger("cloud_tracker")


class CloudTracker:
    def __init__(self, config_path: str = CONFIG_FILE, worker_override: str = ""):
        self.config_path = config_path
        self.config = self._load_config()
        self.worker_name = worker_override or self.config.get("worker_name") or socket.gethostname()
        self.webhook_url = (self.config.get("google_sheet_webhook_url") or "").strip()
        self.enabled = bool(self.config.get("enabled", True) and self.webhook_url)
        self.cache_ttl = int(self.config.get("cache_ttl_sec", 60))
        self._cache = {}
        self._cache_timestamp = 0.0

        if not self.enabled:
            logger.info("CloudTracker: Google Sheet Webhook URL not configured. Operating in local mode.")
        else:
            logger.info(f"CloudTracker: Active on machine '{self.worker_name}' -> {self.webhook_url}")

    def _load_config(self) -> dict:
        if os.path.exists(self.config_path):
            try:
                with open(self.config_path, "r", encoding="utf-8") as f:
                    return json.load(f)
            except Exception as e:
                logger.warning(f"Could not read tracker config: {e}")
        return {
            "google_sheet_webhook_url": "",
            "worker_name": socket.gethostname(),
            "enabled": True,
            "cache_ttl_sec": 60,
        }

    def _call_api(
        self,
        params: dict,
        payload: dict | None = None,
        timeout: int = 45,
        retries: int = 2,
    ) -> dict:
        if not self.enabled:
            return {"success": False, "reason": "disabled"}

        query = urllib.parse.urlencode(params)
        url = f"{self.webhook_url}?{query}" if query else self.webhook_url
        body = json.dumps(payload).encode("utf-8") if payload is not None else None
        headers = {"Content-Type": "application/json"} if body is not None else {}

        last_err = ""
        for attempt in range(retries + 1):
            try:
                req = urllib.request.Request(url, data=body, headers=headers)
                # urllib automatically follows HTTP 302 redirects issued by Google Apps Script
                with urllib.request.urlopen(req, timeout=timeout) as resp:
                    resp_text = resp.read().decode("utf-8")
                    return json.loads(resp_text)
            except urllib.error.HTTPError as e:
                last_err = f"HTTP {e.code} {e.reason}"
                logger.warning(f"CloudTracker HTTP error (attempt {attempt + 1}/{retries + 1}): {last_err}")
                if e.code < 500 and e.code != 429:
                    break
            except Exception as e:
                last_err = str(e)
                logger.warning(f"CloudTracker network error (attempt {attempt + 1}/{retries + 1}): {last_err}")

            if attempt < retries:
                time.sleep(2 * (attempt + 1))

        return {"success": False, "network_error": True, "error": last_err}

    def refresh_cache(self, force: bool = False) -> dict:
        """Fetches the latest snapshot of all files and their statuses from the Google Sheet."""
        if not self.enabled:
            return {}

        now = time.time()
        if not force and (now - self._cache_timestamp) < self.cache_ttl:
            return self._cache

        resp = self._call_api({"action": "dump"}, timeout=60, retries=1)
        self._cache_timestamp = now
        if resp.get("success") and isinstance(resp.get("data"), dict):
            self._cache = resp["data"]
            logger.info(f"CloudTracker: Synced {len(self._cache)} statuses from Google Sheet.")
        return self._cache

    def is_already_completed(self, drive_file_id: str) -> bool:
        """Checks if a file is marked COMPLETED on the cloud tracker."""
        if not self.enabled:
            return False

        cache = self.refresh_cache()
        item = cache.get(drive_file_id)
        if item and item.get("status") == "COMPLETED":
            return True
        return False

    @staticmethod
    def _is_stale_claim(claimed_at_str: str, stale_hours: float = 3.0) -> bool:
        """Returns True if claimed_at timestamp is missing/unparseable or older than stale_hours."""
        if not claimed_at_str:
            return True
        try:
            s = str(claimed_at_str).strip()
            if s.endswith("Z"):
                s = s[:-1] + "+00:00"
            dt = datetime.datetime.fromisoformat(s)
            if dt.tzinfo is None:
                dt = dt.replace(tzinfo=datetime.timezone.utc)
            age_hours = (datetime.datetime.now(datetime.timezone.utc) - dt).total_seconds() / 3600.0
            return age_hours >= stale_hours
        except Exception:
            return False

    def is_claimed_by_other(self, drive_file_id: str, stale_hours: float = 3.0) -> tuple[bool, str]:
        """Checks if another worker machine has an active (non-hanging) claim on this file."""
        if not self.enabled:
            return False, ""

        cache = self.refresh_cache()
        item = cache.get(drive_file_id)
        if not item:
            return False, ""

        status = item.get("status")
        worker = item.get("worker", "")
        if status == "IN_PROGRESS" and worker and worker != self.worker_name:
            if not self._is_stale_claim(item.get("claimed_at", ""), stale_hours=stale_hours):
                return True, worker
        return False, ""

    def get_priority_ids(self, stale_hours: float = 3.0) -> tuple[list[str], list[str]]:
        """Returns (hanging_in_progress_ids, failed_ids) from the live cloud tracker cache.

        Hanging IN_PROGRESS items are those older than stale_hours (or without a timestamp),
        or owned by this same worker from an interrupted previous run.
        """
        if not self.enabled:
            return [], []

        cache = self.refresh_cache()
        hanging: list[str] = []
        failed: list[str] = []
        for fid, item in cache.items():
            st = str(item.get("status", "")).upper()
            if st == "IN_PROGRESS":
                worker = item.get("worker", "")
                if worker == self.worker_name or self._is_stale_claim(item.get("claimed_at", ""), stale_hours=stale_hours):
                    hanging.append(fid)
            elif st == "FAILED":
                failed.append(fid)
        return hanging, failed

    def claim(self, drive_file_id: str, book_title: str = "", collection: str = "") -> bool:
        """Atomically claims the file on the Google Sheet.
        Returns True if claim succeeded, False if already completed or locked by another machine.
        """
        if not self.enabled:
            return True  # Local mode allows execution

        resp = self._call_api({
            "action": "claim",
            "id": drive_file_id,
            "worker": self.worker_name,
            "title": book_title,
            "collection": collection,
        }, timeout=45, retries=2)

        if resp.get("success"):
            # Update local memory cache
            self._cache[drive_file_id] = {
                "status": "IN_PROGRESS",
                "worker": self.worker_name,
                "claimed_at": resp.get("claimed_at", ""),
            }
            logger.info(f"[CLAIMED] Locked '{drive_file_id}' for worker '{self.worker_name}' on Google Sheet.")
            return True
        elif resp.get("network_error"):
            logger.warning(f"[CLAIM NETWORK ERROR] Could not reach Google Sheet for '{drive_file_id}': {resp.get('error', 'unknown')}")
            return False
        else:
            reason = resp.get("reason", "unknown")
            other_worker = resp.get("worker", "another laptop")
            logger.warning(f"[CLAIM DENIED] Could not claim '{drive_file_id}': {reason} (Holder: {other_worker})")
            return False

    def upload_book_to_gdrive(self, drive_file_id: str, collection: str, book_slug: str, content: str, total_pages: int = 0, completed_pages: int = 0) -> dict:
        """Uploads book.json directly to Google Drive folder hierarchy via Apps Script."""
        if not self.enabled:
            return {"success": False, "reason": "disabled"}

        resp = self._call_api(
            params={"action": "upload_book"},
            payload={
                "action": "upload_book",
                "id": drive_file_id,
                "collection": collection,
                "book_slug": book_slug,
                "content": content,
                "total_pages": total_pages,
                "completed_pages": completed_pages,
                "worker": self.worker_name,
            },
            timeout=90,
        )
        if resp.get("success"):
            self._cache[drive_file_id] = {
                "status": "COMPLETED",
                "worker": self.worker_name,
                "total_pages": total_pages,
                "completed_pages": completed_pages,
                "drive_url": resp.get("drive_file_url"),
            }
            logger.info(f"[GDRIVE UPLOAD SUCCESS] {book_slug} -> {resp.get('drive_file_url')}")
        return resp

    def mark_completed(self, drive_file_id: str, total_pages: int = 0, completed_pages: int = 0, output_json: str = "") -> bool:
        """Reports completion to Google Sheet."""
        if not self.enabled:
            return True

        resp = self._call_api({
            "action": "complete",
            "id": drive_file_id,
            "worker": self.worker_name,
            "total_pages": total_pages,
            "completed_pages": completed_pages,
            "output_json": output_json,
        }, timeout=45, retries=2)

        if resp.get("success"):
            self._cache[drive_file_id] = {
                "status": "COMPLETED",
                "worker": self.worker_name,
                "total_pages": total_pages,
                "completed_pages": completed_pages,
            }
            logger.info(f"[COMPLETED] Reported '{drive_file_id}' completed on Google Sheet.")
            return True
        return False

    def mark_failed(self, drive_file_id: str, error_msg: str = "") -> bool:
        """Reports failure to Google Sheet."""
        if not self.enabled:
            return True

        resp = self._call_api({
            "action": "fail",
            "id": drive_file_id,
            "worker": self.worker_name,
            "error": error_msg,
        }, timeout=45, retries=2)

        if resp.get("success"):
            self._cache[drive_file_id] = {
                "status": "FAILED",
                "worker": self.worker_name,
                "error": error_msg,
            }
            return True
        return False


# Singleton instance helper
_instance = None


def get_tracker(worker_name: str = "") -> CloudTracker:
    global _instance
    if _instance is None or (worker_name and _instance.worker_name != worker_name):
        _instance = CloudTracker(worker_override=worker_name)
    return _instance
```

### 6B. AI Dataset, QLoRA Training, Hybrid RAG & 6-Model Benchmark Pipeline (`ai_training_pipeline/`)

#### `00_build_categorized_catalog.py` (605 lines)

**Path:** `D:\Prep404\Prep404_Datasets\Books\ai_training_pipeline\00_build_categorized_catalog.py`

```python
#!/usr/bin/env python3
"""Prep404 Unified Dataset Categorizer & Catalog Builder (v1).

Scans BOTH:
  1. D:/Prep404/Prep404_Datasets/datasets_for_ai/extracted_parsed_data (structured MCQs & chapters)
  2. D:/Prep404/Prep404_Datasets/Books/aapathshala_parsed (parsed textbooks, question banks, solutions)

Skips non-study noise (OMR sheets, admission circulars, literature novels), deduplicates,
filters Bijoy-garbled/broken text, and tags every Book, Question, and RAG Chunk with:
  - exam_track (Engineering, Medical, Public_University, Private_University, HSC_Academic, International)
  - university (BUET, CKRUET, DU, RU, CU, JU, GST, Agri, Medical, BRACU, NSU, IBA_DU, AIUB, AUST, EWU, UIU, IUB, UAP, SAT, TOEFL, HSC_Board, etc.)
  - subject (Physics, Chemistry, Higher_Math, Biology, English, ICT, Bangla, GK, Analytical, Mixed_STEM)
  - paper (1st_Paper, 2nd_Paper, null)
  - chapter (normalized chapter/topic name)
  - language (bn, en, bn_en)

Outputs to D:/Prep404/Prep404_Datasets/Books/ai_training_data/categorized/:
  - catalog_index.json
  - categorized_questions.jsonl
  - categorized_rag_chunks.jsonl
"""

from __future__ import annotations

import glob
import hashlib
import json
import os
import re
from collections import Counter
from typing import Any, Dict, List, Optional, Tuple

EXTRACTED_DIR = r"D:\Prep404\Prep404_Datasets\datasets_for_ai\extracted_parsed_data"
PARSED_BOOKS_DIR = r"D:\Prep404\Prep404_Datasets\Books\aapathshala_parsed"
OUT_DIR = r"D:\Prep404\Prep404_Datasets\Books\ai_training_data\categorized"

# Collections in aapathshala_parsed that contain genuine study/exam material
ACADEMIC_COLLECTIONS = {
    "admission_question_bank": "question_bank",
    "main_book_11_12": "textbook",
    "main_book_solution": "exercise_solution",
    "সকল_লেখকের_মুল_বই_-_নতুন_বই": "textbook",
    "মেডিকেল_মডেল_টেস্ট_-_প্র্যাক্টিস": "model_test",
    "ফর্মুলা_ও_শর্টকাট_ট্রিক্স": "formula_sheet",
    "কুইক_রিভিশন_-_লাস্ট_নাইট_ফাইট": "quick_revision",
    "সাম্প্রতিক_প্রশ্ন_সমাধান": "question_bank",
    "Architecture_-_চলো_হই_আর্কিটেক্ট": "question_bank",
    "এডভান্সড_ম্যাটারিয়ালস_-_India_NCERT": "textbook",
}

GARBLE_CONTROL_RE = re.compile(r"[\x00-\x08\x0b\x0c\x0e-\x1f\ufffd]")
BROKEN_VOWEL_RE = re.compile(r"(?:^|[\sA-Za-z0-9$%<>=;:,.'\"()\[\]{}])[া-ৌ]")
BN_CHAR_RE = re.compile(r"[\u0980-\u09FF]")
EN_CHAR_RE = re.compile(r"[A-Za-z]")
SESSION_RE = re.compile(r"(?:20\d{2}[-–]\d{2,4}|19\d{2}[-–]\d{2,4}|\b(?:Spring|Summer|Fall)\s*20\d{2}\b|\b\d{2}[-–]\d{2}\b)", re.I)

QUESTION_START_RE = re.compile(
    r"(?:^|\n)\s*(?:প্রশ্ন\s*[-–:]?\s*)?([০-৯0-9]{1,3})[.)]\s+",
    re.MULTILINE,
)
SOLUTION_SPLIT_RE = re.compile(
    r"\n\s*(?:সমাধান|উত্তর\s*(?:ও\s*ব্যাখ্যা)?|ব্যাখ্যা|Solution|Answer)\s*[:：\-–]\s*",
    re.IGNORECASE,
)

# University / Exam Board detection rules (ordered by specificity)
UNI_RULES: List[Tuple[str, str, re.Pattern[str]]] = [
    ("BUET", "Engineering", re.compile(r"\bbuet\b|বুয়েট|বুয়েট", re.I)),
    ("CKRUET", "Engineering", re.compile(r"\bckruet\b|\bruet\b|\bkuet\b|\bcuet\b|রুয়েট|কুয়েট|চুয়েট", re.I)),
    ("BUTEX", "Engineering", re.compile(r"\bbutex\b|বুটেক্স", re.I)),
    ("IUT", "Engineering", re.compile(r"\biut\b|আইইউটি", re.I)),
    ("MIST", "Engineering", re.compile(r"\bmist\b|এমআইএসটি", re.I)),
    ("Engineering_General", "Engineering", re.compile(r"engineering|ইঞ্জিনিয়ারিং|ইঞ্জিনিয়ারিং|\bjee\b|আর্কিটেক্ট|architecture", re.I)),
    ("Medical", "Medical", re.compile(r"\bmedical\b|\bdental\b|\bafmc\b|\bneet\b|মেডিকেল|ডেন্টাল|ডাঃ|mbbs", re.I)),
    ("IBA_DU", "Private_University", re.compile(r"\biba\b", re.I)),
    ("BRACU", "Private_University", re.compile(r"\bbracu\b|\bbrac\b", re.I)),
    ("NSU", "Private_University", re.compile(r"\bnsu\b|north\s*south", re.I)),
    ("AIUB", "Private_University", re.compile(r"\baiub\b", re.I)),
    ("AUST", "Private_University", re.compile(r"\baust\b", re.I)),
    ("EWU", "Private_University", re.compile(r"\bewu\b|east\s*west", re.I)),
    ("UIU", "Private_University", re.compile(r"\buiu\b", re.I)),
    ("IUB", "Private_University", re.compile(r"\biub\b", re.I)),
    ("UAP", "Private_University", re.compile(r"\buap\b", re.I)),
    ("DU", "Public_University", re.compile(r"(?<![a-z])du(?![a-z])|dhaka\s*univ|ঢাবি|ঢাকা\s*বিশ্ববিদ্যালয়", re.I)),
    ("RU", "Public_University", re.compile(r"(?<![a-z])ru(?![a-z])|রাবি|রাজশাহী\s*বিশ্ববিদ্যালয়", re.I)),
    ("CU", "Public_University", re.compile(r"(?<![a-z])cu(?![a-z])|চবি|চট্টগ্রাম\s*বিশ্ববিদ্যালয়", re.I)),
    ("JU", "Public_University", re.compile(r"(?<![a-z])ju(?![a-z])|জাবি|জাহাঙ্গীরনগর", re.I)),
    ("GST", "Public_University", re.compile(r"\bgst\b|গুচ্ছ|\bsust\b|\bjnU\b|\bpust\b|\bku\b|\bbur\b|versity\s*a|ভার্সিটি", re.I)),
    ("Agri", "Public_University", re.compile(r"\bagri\b|কৃষি|bau\b", re.I)),
    ("SAT", "International", re.compile(r"\bsat\b|college\s*panda", re.I)),
    ("TOEFL", "International", re.compile(r"\btoefl\b|cliffs", re.I)),
]

SUBJECT_RULES: List[Tuple[str, re.Pattern[str]]] = [
    ("Physics", re.compile(r"physics|পদার্থ|ishaq|ইসহাক|তপন|শাহজাহান|\bp[-_]?[12]\.", re.I)),
    ("Chemistry", re.compile(r"chem|রসায়ন|রসায়ন|hazari|হাজারী|কবির|গুহ|\bc[-_]?[12]\.", re.I)),
    ("Higher_Math", re.compile(r"higher\s*math|h\.?\s*math|\bmath\b|গণিত|উচ্চতর|ketab|কেতাব|অসীম|সুহাস|\bm[-_]?[12]\.|calculus|algebra|geometry|trig", re.I)),
    ("Biology", re.compile(r"biology|botany|zoology|জীববিজ্ঞান|উদ্ভিদ|প্রাণী|azmol|আজমল|hasan|হাসান|আবুল|\bb[-_]?[12]\.", re.I)),
    ("English", re.compile(r"english|grammar|vocabulary|reading|comprehension|healer|toefl|ইংরেজি|adjective|noun|verb|clause|tense|preposition", re.I)),
    ("ICT", re.compile(r"\bict\b|তথ্য\s*ও\s*যোগাযোগ|mahbub|মাহবুব", re.I)),
    ("Bangla", re.compile(r"bangla|বাংলা\s*(?:১ম|২য়|প্রথম|দ্বিতীয়|ব্যাকরণ|সাহিত্য)", re.I)),
    ("GK", re.compile(r"\bgk\b|general\s*knowledge|সাধারণ\s*জ্ঞান", re.I)),
    ("Analytical", re.compile(r"analytical|puzzle|critical\s*reasoning|data\s*sufficiency|mental\s*ability", re.I)),
]

PAPER_1_RE = re.compile(r"1st\s*paper|first\s*paper|১ম\s*পত্র|প্রথম\s*পত্র|[pmbch][-_]?1(?:\.|_|\b)|part[-_\s]?1", re.I)
PAPER_2_RE = re.compile(r"2nd\s*paper|second\s*paper|২য়\s*পত্র|২য়\s*পত্র|দ্বিতীয়\s*পত্র|দ্বিতীয়\s*পত্র|[pmbch][-_]?2(?:\.|_|\b)|part[-_\s]?2", re.I)

CHAPTER_CLEAN_RE = re.compile(r"(?:chapter|অধ্যায়|অধ্যায়)\s*[-–:#]?\s*([0-9০-৯]+(?:\s*[:\-–.]\s*[^\n/\\]{2,45})?)", re.I)


def detect_language(text: str) -> str:
    bn = len(BN_CHAR_RE.findall(text))
    en = len(EN_CHAR_RE.findall(text))
    total = bn + en
    if total == 0:
        return "unknown"
    ratio_bn = bn / total
    if ratio_bn >= 0.65:
        return "bn"
    if ratio_bn <= 0.15:
        return "en"
    return "bn_en"


def is_clean_text(text: str, min_len: int = 20) -> Tuple[bool, str]:
    if not text or len(text.strip()) < min_len:
        return False, "too_short"
    if text.startswith("HTTP_") or text.startswith("ERROR:"):
        return False, "ocr_error"
    if GARBLE_CONTROL_RE.search(text):
        return False, "control_chars"
    broken_hits = len(BROKEN_VOWEL_RE.findall(text))
    if broken_hits >= 5 and (broken_hits / max(1, len(text))) > 0.004:
        return False, "bijoy_garbled"
    if " ব$ " in text or " ক$ " in text or " ম$ " in text:
        return False, "bijoy_artifacts"
    return True, "ok"


def check_latex(text: str) -> Tuple[bool, bool]:
    has_latex = ("$" in text) or ("\\frac" in text) or ("\\sqrt" in text) or ("\\int" in text)
    if not has_latex:
        return False, True
    # Ignore escaped \$
    cleaned = text.replace("\\$", "")
    # Count $$ pairs then remaining $
    dd = cleaned.count("$$")
    rem = cleaned.replace("$$", "").count("$")
    balanced = (dd % 2 == 0) and (rem % 2 == 0)
    return True, balanced


def infer_taxonomy(hint_text: str, default_track: str = "HSC_Academic") -> Dict[str, Optional[str]]:
    university = None
    exam_track = default_track
    for uni, track, pat in UNI_RULES:
        if pat.search(hint_text):
            university = uni
            exam_track = track
            break

    if university is None:
        if default_track == "HSC_Academic":
            university = "HSC_Board"
        else:
            university = "General"

    subject = "Mixed_STEM"
    for subj, pat in SUBJECT_RULES:
        if pat.search(hint_text):
            subject = subj
            break

    paper = None
    if PAPER_1_RE.search(hint_text):
        paper = "1st_Paper"
    elif PAPER_2_RE.search(hint_text):
        paper = "2nd_Paper"

    session_m = SESSION_RE.search(hint_text)
    session = session_m.group(0) if session_m else None

    chapter = None
    ch_m = CHAPTER_CLEAN_RE.search(hint_text)
    if ch_m:
        chapter = ch_m.group(0).strip()

    return {
        "exam_track": exam_track,
        "university": university,
        "subject": subject,
        "paper": paper,
        "session": session,
        "chapter": chapter,
    }


def normalize_options(raw_opts: Any) -> List[str]:
    if not raw_opts:
        return []
    if isinstance(raw_opts, dict):
        return [f"{k}) {v}" for k, v in raw_opts.items() if v is not None]
    if isinstance(raw_opts, list):
        out: List[str] = []
        for idx, item in enumerate(raw_opts):
            if isinstance(item, dict):
                label = item.get("label") or item.get("key") or item.get("option") or chr(65 + idx)
                val = item.get("text") or item.get("value") or item.get("content") or ""
                if str(val).strip():
                    out.append(f"{label}) {str(val).strip()}")
            elif isinstance(item, str) and item.strip():
                out.append(item.strip())
        return out
    return []


def extract_from_extracted_parsed_data(
    seen_q_hashes: set[str],
    q_out_fp,
    books_catalog: List[Dict[str, Any]],
) -> Dict[str, int]:
    stats = Counter()
    json_files = sorted(glob.glob(os.path.join(EXTRACTED_DIR, "**", "*.json"), recursive=True))
    folder_groups: Dict[str, Dict[str, Any]] = {}

    for jpath in json_files:
        rel = os.path.relpath(jpath, EXTRACTED_DIR)
        parts = rel.replace("\\", "/").split("/")
        top_group = "/".join(parts[:2]) if len(parts) >= 2 else parts[0]

        try:
            with open(jpath, "r", encoding="utf-8") as f:
                data = json.load(f)
        except Exception:
            stats["json_read_error"] += 1
            continue

        items: List[Dict[str, Any]] = []
        file_meta_chapter = None
        file_meta_book = None

        if isinstance(data, list):
            items = [x for x in data if isinstance(x, dict)]
        elif isinstance(data, dict):
            file_meta_chapter = data.get("chapter_name") or data.get("topic")
            file_meta_book = data.get("source_book") or data.get("title")
            for k in ("questions", "items", "data", "mcqs"):
                if isinstance(data.get(k), list):
                    items = [x for x in data[k] if isinstance(x, dict)]
                    break
            if not items and ("stem_primary" in data or "stem" in data):
                items = [data]

        if not items:
            continue

        for item in items:
            q_text = str(item.get("stem_primary") or item.get("stem") or item.get("question") or "").strip()
            sol_text = str(
                item.get("solution_markdown")
                or item.get("explanation_bn")
                or item.get("explanation")
                or item.get("solution")
                or ""
            ).strip()
            opts = normalize_options(item.get("options"))
            ans = item.get("correct_answer") or item.get("answer")
            if ans is not None:
                ans = str(ans).strip()

            ok_q, reason = is_clean_text(q_text, min_len=15)
            if not ok_q:
                stats[f"rejected_{reason}"] += 1
                continue

            q_hash = hashlib.md5((q_text[:300] + "|" + (sol_text[:150] if sol_text else "")).encode("utf-8")).hexdigest()
            if q_hash in seen_q_hashes:
                stats["dedup_skipped"] += 1
                continue
            seen_q_hashes.add(q_hash)

            hint_str = " ".join(
                str(x)
                for x in [
                    rel,
                    item.get("university") or "",
                    item.get("badge_label") or "",
                    item.get("exam_tag") or "",
                    item.get("subject_slug") or "",
                    item.get("topic_slug") or "",
                    file_meta_book or "",
                    file_meta_chapter or "",
                ]
                if x
            )
            default_track = "HSC_Academic" if ("ishaq" in rel.lower() or "acs" in rel.lower()) else "Public_University"
            tax = infer_taxonomy(hint_str, default_track=default_track)

            # Prefer explicit chapter/topic from JSON when present
            explicit_chapter = (
                item.get("topic_slug")
                or item.get("topic")
                or file_meta_chapter
                or tax["chapter"]
            )
            if explicit_chapter:
                explicit_chapter = str(explicit_chapter).strip().replace("_", " ")

            has_latex, bal_latex = check_latex(q_text + "\n" + sol_text)
            rec = {
                "id": f"epd_{q_hash[:12]}",
                "source": "extracted_parsed_data",
                "book_id": f"epd::{top_group}",
                "book_title": file_meta_book or top_group,
                "exam_track": tax["exam_track"],
                "university": tax["university"],
                "session": str(item.get("session")).strip() if item.get("session") else tax["session"],
                "subject": tax["subject"],
                "paper": tax["paper"],
                "chapter": explicit_chapter,
                "question_type": "MCQ" if opts else "Written",
                "language": detect_language(q_text + " " + sol_text),
                "question": q_text,
                "options": opts,
                "correct_answer": ans,
                "solution": sol_text,
                "has_solution": len(sol_text) >= 15,
                "has_latex": has_latex,
                "balanced_latex": bal_latex,
            }
            q_out_fp.write(json.dumps(rec, ensure_ascii=False) + "\n")
            stats["questions_kept"] += 1

            grp = folder_groups.setdefault(
                top_group,
                {
                    "book_id": f"epd::{top_group}",
                    "book_title": file_meta_book or top_group,
                    "source": "extracted_parsed_data",
                    "content_type": "structured_question_bank",
                    "exam_track": tax["exam_track"],
                    "university": tax["university"],
                    "subject": tax["subject"],
                    "paper": tax["paper"],
                    "question_count": 0,
                    "rag_chunk_count": 0,
                },
            )
            grp["question_count"] += 1

    books_catalog.extend(folder_groups.values())
    return dict(stats)


def chunk_text(text: str, max_chars: int = 900, overlap: int = 120) -> List[str]:
    if len(text) <= max_chars:
        return [text]
    paragraphs = text.split("\n\n")
    chunks: List[str] = []
    cur = ""
    for para in paragraphs:
        para = para.strip()
        if not para:
            continue
        if len(cur) + len(para) + 2 <= max_chars:
            cur = f"{cur}\n\n{para}".strip() if cur else para
        else:
            if cur:
                chunks.append(cur)
                tail = cur[-overlap:] if overlap > 0 and len(cur) > overlap else ""
                cur = f"{tail}\n\n{para}".strip() if tail else para
            else:
                for i in range(0, len(para), max_chars - overlap):
                    chunks.append(para[i : i + max_chars])
                cur = ""
    if cur:
        chunks.append(cur)
    return chunks


def extract_from_aapathshala_parsed(
    seen_q_hashes: set[str],
    q_out_fp,
    rag_out_fp,
    books_catalog: List[Dict[str, Any]],
) -> Dict[str, int]:
    stats = Counter()
    seen_page_hashes: set[str] = set()

    for col, content_type in ACADEMIC_COLLECTIONS.items():
        col_dir = os.path.join(PARSED_BOOKS_DIR, col)
        if not os.path.isdir(col_dir):
            continue
        book_files = sorted(glob.glob(os.path.join(col_dir, "*", "book.json")))
        for bpath in book_files:
            slug = os.path.basename(os.path.dirname(bpath))
            try:
                with open(bpath, "r", encoding="utf-8") as f:
                    data = json.load(f)
            except Exception:
                stats["book_read_error"] += 1
                continue

            meta = data.get("book_meta") if isinstance(data.get("book_meta"), dict) else data
            book_id = str(meta.get("drive_file_id") or slug)
            title = str(meta.get("filename") or slug)
            pages = data.get("pages") or []
            if not pages:
                continue

            default_track = "Public_University" if content_type in ("question_bank", "model_test") else "HSC_Academic"
            tax = infer_taxonomy(f"{col} {slug} {title}", default_track=default_track)

            # Try to extract chapter from filename if not found (e.g., "M-1.9 অন্তরীকরণ.pdf")
            chapter = tax["chapter"]
            if not chapter and re.match(r"^[A-Za-z]-\d+\.\d+", title):
                chapter = re.sub(r"\.pdf$", "", title, flags=re.I).strip()

            book_q_count = 0
            book_chunk_count = 0
            book_clean_pages = 0

            for idx, page in enumerate(pages):
                pno = page.get("page_number") or (idx + 1)
                raw_text = str(page.get("raw_text") or page.get("text") or page.get("markdown") or "").strip()
                ok, reason = is_clean_text(raw_text, min_len=80)
                if not ok:
                    stats[f"page_rejected_{reason}"] += 1
                    continue

                p_hash = hashlib.md5(raw_text[:500].encode("utf-8")).hexdigest()
                if p_hash in seen_page_hashes:
                    stats["page_dedup_skipped"] += 1
                    continue
                seen_page_hashes.add(p_hash)
                book_clean_pages += 1

                norm = re.sub(r"\n{3,}", "\n\n", raw_text.replace("\r\n", "\n")).strip()
                lang = detect_language(norm)

                # 1. Emit categorized RAG chunks
                for ci, ch in enumerate(chunk_text(norm)):
                    rag_rec = {
                        "id": f"rag_{book_id[:12]}_p{pno}_c{ci}",
                        "book_id": book_id,
                        "book_title": title,
                        "collection": col,
                        "content_type": content_type,
                        "exam_track": tax["exam_track"],
                        "university": tax["university"],
                        "session": tax["session"],
                        "subject": tax["subject"],
                        "paper": tax["paper"],
                        "chapter": chapter,
                        "page_number": pno,
                        "language": lang,
                        "text": ch,
                    }
                    rag_out_fp.write(json.dumps(rag_rec, ensure_ascii=False) + "\n")
                    book_chunk_count += 1
                    stats["rag_chunks"] += 1

                # 2. Extract categorized Q&A pairs from question banks, solutions, model tests
                if content_type in ("question_bank", "exercise_solution", "model_test"):
                    matches = list(QUESTION_START_RE.finditer(norm))
                    for mi, m in enumerate(matches):
                        start = m.start()
                        end = matches[mi + 1].start() if mi + 1 < len(matches) else len(norm)
                        block = norm[start:end].strip()
                        if len(block) < 60 or len(block) > 3500:
                            continue
                        sm = SOLUTION_SPLIT_RE.search(block)
                        if not sm:
                            continue
                        q_part = block[: sm.start()].strip()
                        s_part = block[sm.end() :].strip()
                        if len(q_part) < 25 or len(s_part) < 20:
                            continue

                        qh = hashlib.md5((q_part[:300] + "|" + s_part[:150]).encode("utf-8")).hexdigest()
                        if qh in seen_q_hashes:
                            stats["q_dedup_skipped"] += 1
                            continue
                        seen_q_hashes.add(qh)

                        has_latex, bal_latex = check_latex(q_part + "\n" + s_part)
                        q_rec = {
                            "id": f"ap_{qh[:12]}",
                            "source": "aapathshala_parsed",
                            "book_id": book_id,
                            "book_title": title,
                            "exam_track": tax["exam_track"],
                            "university": tax["university"],
                            "session": tax["session"],
                            "subject": tax["subject"],
                            "paper": tax["paper"],
                            "chapter": chapter,
                            "question_type": "Written_or_MCQ",
                            "language": detect_language(q_part + " " + s_part),
                            "question": q_part,
                            "options": [],
                            "correct_answer": None,
                            "solution": s_part,
                            "has_solution": True,
                            "has_latex": has_latex,
                            "balanced_latex": bal_latex,
                        }
                        q_out_fp.write(json.dumps(q_rec, ensure_ascii=False) + "\n")
                        book_q_count += 1
                        stats["questions_kept"] += 1

            if book_clean_pages > 0:
                books_catalog.append(
                    {
                        "book_id": book_id,
                        "book_title": title,
                        "source": "aapathshala_parsed",
                        "collection": col,
                        "content_type": content_type,
                        "exam_track": tax["exam_track"],
                        "university": tax["university"],
                        "session": tax["session"],
                        "subject": tax["subject"],
                        "paper": tax["paper"],
                        "chapter": chapter,
                        "pages_clean": book_clean_pages,
                        "question_count": book_q_count,
                        "rag_chunk_count": book_chunk_count,
                    }
                )
                stats["books_kept"] += 1

    return dict(stats)


def main() -> None:
    os.makedirs(OUT_DIR, exist_ok=True)
    q_path = os.path.join(OUT_DIR, "categorized_questions.jsonl")
    rag_path = os.path.join(OUT_DIR, "categorized_rag_chunks.jsonl")
    cat_path = os.path.join(OUT_DIR, "catalog_index.json")

    seen_q_hashes: set[str] = set()
    books_catalog: List[Dict[str, Any]] = []

    with (
        open(q_path, "w", encoding="utf-8") as q_fp,
        open(rag_path, "w", encoding="utf-8") as rag_fp,
    ):
        epd_stats = extract_from_extracted_parsed_data(seen_q_hashes, q_fp, books_catalog)
        ap_stats = extract_from_aapathshala_parsed(seen_q_hashes, q_fp, rag_fp, books_catalog)

    # Aggregate distribution stats from written categorized_questions.jsonl
    by_track = Counter()
    by_uni = Counter()
    by_subj = Counter()
    by_source = Counter()
    by_lang = Counter()
    has_sol = 0
    bal_latex = 0
    total_q = 0

    with open(q_path, "r", encoding="utf-8") as f:
        for line in f:
            r = json.loads(line)
            total_q += 1
            by_track[r["exam_track"]] += 1
            by_uni[r["university"]] += 1
            by_subj[r["subject"]] += 1
            by_source[r["source"]] += 1
            by_lang[r["language"]] += 1
            if r.get("has_solution"):
                has_sol += 1
            if r.get("balanced_latex"):
                bal_latex += 1

    catalog = {
        "schema_version": "prep404.catalog.v1",
        "summary": {
            "total_books_and_sets": len(books_catalog),
            "total_categorized_questions": total_q,
            "questions_with_solution": has_sol,
            "questions_balanced_latex": bal_latex,
            "total_categorized_rag_chunks": ap_stats.get("rag_chunks", 0),
            "by_source": dict(by_source),
            "by_exam_track": dict(by_track.most_common()),
            "by_university": dict(by_uni.most_common()),
            "by_subject": dict(by_subj.most_common()),
            "by_language": dict(by_lang.most_common()),
        },
        "epd_stats": epd_stats,
        "aapathshala_stats": ap_stats,
        "books": books_catalog,
    }

    with open(cat_path, "w", encoding="utf-8") as f:
        json.dump(catalog, f, ensure_ascii=False, indent=2)

    print("=== PREP404 UNIFIED CATEGORIZATION COMPLETE ===")
    print(json.dumps(catalog["summary"], ensure_ascii=False, indent=2))
    print(f"\nSaved:\n  1. {cat_path}\n  2. {q_path}\n  3. {rag_path}")


if __name__ == "__main__":
    main()
```

#### `00b_expand_question_extractor.py` (358 lines)

**Path:** `D:\Prep404\Prep404_Datasets\Books\ai_training_pipeline\00b_expand_question_extractor.py`

```python
#!/usr/bin/env python3
"""Prep404 v2 Expanded Question Extractor (CPU-only, zero GPU impact).

Unlocks ALL additional questions missed by v1 across:
  1. 80+ Medical / Dental / AFMC books using `⚫` (correct) / `◯` (option) + `Explanation:` format
  2. Bengali Exercise MCQ books using Bengali dari `১৫।` / `(ক)(খ)(গ)(ঘ)` / `ক. খ. গ. ঘ.`
  3. English MCQ books using `1. ... A. B. C. D. (E.)` + `Answer:` / `Ans:` / `Explanation:`
  4. `tools_extracted_data/` (1,056 JSONs: AIUB, BRACU, English Healer, etc.) & `tools_datasets/`

Merges & deduplicates with `categorized/categorized_questions.jsonl` (54,480 existing)
and writes:
  - D:/Prep404/Prep404_Datasets/Books/ai_training_data/categorized/categorized_questions_v2.jsonl
  - D:/Prep404/Prep404_Datasets/Books/ai_training_data/categorized/catalog_v2_summary.json
"""

from __future__ import annotations

import glob
import hashlib
import json
import os
import re
from collections import Counter
from pathlib import Path
from typing import Any, Dict, List, Optional, Tuple

from importlib.machinery import SourceFileLoader

# Reuse taxonomy & cleaners from 00_build_categorized_catalog.py
_cat_mod = SourceFileLoader(
    "cat_mod",
    r"D:\Prep404\Prep404_Datasets\Books\ai_training_pipeline\00_build_categorized_catalog.py",
).load_module()

CAT_DIR = Path(r"D:\Prep404\Prep404_Datasets\Books\ai_training_data\categorized")
PARSED_BOOKS_DIR = Path(r"D:\Prep404\Prep404_Datasets\Books\aapathshala_parsed")
EXTRA_JSON_DIRS = [
    ("tools_extracted_data", Path(r"D:\Prep404\Prep404_Datasets\tools_extracted_data")),
    ("tools_datasets", Path(r"D:\Prep404\Prep404_Datasets\tools_datasets")),
]

# Expanded regexes supporting Bengali dari `।`, `⚫`/`◯` Medical format, and `Explanation:`
Q_SPLIT_V2_RE = re.compile(
    r"(?:^|\n)\s*(?:প্রশ্ন\s*[-–:]?\s*)?([০-৯0-9]{1,3})\s*[.)।]\s+",
    re.MULTILINE,
)
SOL_SPLIT_V2_RE = re.compile(
    r"\n\s*(?:সমাধান|উত্তর\s*(?:ও\s*ব্যাখ্যা)?|ব্যাখ্যা|সঠিক\s*উত্তর|Solution|Answer|Ans\.?|Explanation)\s*[:：\-–]?\s*",
    re.IGNORECASE,
)
CIRCLE_OPT_RE = re.compile(r"([◯⚫○●])\s*([^\n◯⚫○●]+)")
BN_OPT_RE = re.compile(r"(?:^|\s)[\(\[]?([কখগঘ])[\)\].।]\s*([^\n]+)")
EN_OPT_RE = re.compile(r"(?:^|\n)\s*[\(\[]?([A-E])[\)\].]\s+([^\n]+)")


def _q_hash(q_text: str) -> str:
    norm = re.sub(r"\s+", " ", q_text.strip().lower())[:260]
    return hashlib.md5(norm.encode("utf-8")).hexdigest()


def extract_extra_json_dirs(seen_hashes: set[str], out_fp) -> Dict[str, int]:
    stats = Counter()
    for src_name, root in EXTRA_JSON_DIRS:
        if not root.exists():
            continue
        files = sorted(glob.glob(str(root / "**" / "*.json"), recursive=True))
        for fpath in files:
            rel = os.path.relpath(fpath, str(root))
            if any(skip in rel.lower() for skip in ("config", "manifest", "metadata", "stimuli")):
                continue
            try:
                data = json.loads(Path(fpath).read_text(encoding="utf-8"))
            except Exception:
                stats["read_err"] += 1
                continue

            items: List[Dict[str, Any]] = []
            ch_meta = None
            book_meta = None
            if isinstance(data, list):
                items = [x for x in data if isinstance(x, dict)]
            elif isinstance(data, dict):
                ch_meta = data.get("chapter_name") or data.get("topic")
                book_meta = data.get("source_book") or data.get("title")
                for k in ("questions", "items", "data", "mcqs"):
                    if isinstance(data.get(k), list):
                        items = [x for x in data[k] if isinstance(x, dict)]
                        break
                if not items and ("stem_primary" in data or "stem" in data or "question" in data):
                    items = [data]

            top_group = "/".join(rel.replace("\\", "/").split("/")[:2])
            for item in items:
                q_text = str(item.get("stem_primary") or item.get("stem") or item.get("question") or "").strip()
                ok_q, _ = _cat_mod.is_clean_text(q_text, min_len=15)
                if not ok_q:
                    continue
                qh = _q_hash(q_text)
                if qh in seen_hashes:
                    stats["dedup_skipped"] += 1
                    continue
                seen_hashes.add(qh)

                sol_text = str(
                    item.get("solution_markdown")
                    or item.get("explanation_bn")
                    or item.get("explanation")
                    or item.get("solution")
                    or ""
                ).strip()
                opts = _cat_mod.normalize_options(item.get("options"))
                ans = item.get("correct_answer") or item.get("answer")
                ans = str(ans).strip() if ans is not None else None

                hint = " ".join(
                    str(x)
                    for x in [
                        rel,
                        item.get("university") or "",
                        item.get("badge_label") or "",
                        item.get("exam_tag") or "",
                        item.get("subject_slug") or "",
                        item.get("topic_slug") or "",
                        book_meta or "",
                        ch_meta or "",
                    ]
                    if x
                )
                tax = _cat_mod.infer_taxonomy(hint, default_track="Private_University" if "bracu" in rel.lower() or "aiub" in rel.lower() else "Public_University")
                has_latex, bal_latex = _cat_mod.check_latex(q_text + "\n" + sol_text)
                rec = {
                    "id": f"ext_{qh[:12]}",
                    "source": src_name,
                    "book_id": f"{src_name}::{top_group}",
                    "book_title": book_meta or top_group,
                    "exam_track": tax["exam_track"],
                    "university": tax["university"],
                    "session": str(item.get("session")).strip() if item.get("session") else tax["session"],
                    "subject": tax["subject"],
                    "paper": tax["paper"],
                    "chapter": item.get("topic_slug") or item.get("topic") or ch_meta or tax["chapter"],
                    "question_type": "MCQ" if opts else "Written",
                    "language": _cat_mod.detect_language(q_text + " " + sol_text),
                    "question": q_text,
                    "options": opts,
                    "correct_answer": ans,
                    "solution": sol_text,
                    "has_solution": len(sol_text) >= 15 or bool(ans),
                    "has_latex": has_latex,
                    "balanced_latex": bal_latex,
                }
                out_fp.write(json.dumps(rec, ensure_ascii=False) + "\n")
                stats["added"] += 1
    return dict(stats)


def extract_expanded_aapathshala(seen_hashes: set[str], out_fp) -> Dict[str, int]:
    stats = Counter()
    qb_collections = {
        "admission_question_bank": "question_bank",
        "main_book_solution": "exercise_solution",
        "মেডিকেল_মডেল_টেস্ট_-_প্র্যাক্টিস": "model_test",
        "সাম্প্রতিক_প্রশ্ন_সমাধান": "question_bank",
        "Architecture_-_চলো_হই_আর্কিটেক্ট": "question_bank",
    }

    for col, ctype in qb_collections.items():
        col_dir = PARSED_BOOKS_DIR / col
        if not col_dir.is_dir():
            continue
        for bpath in sorted(glob.glob(str(col_dir / "*" / "book.json"))):
            slug = os.path.basename(os.path.dirname(bpath))
            try:
                data = json.loads(Path(bpath).read_text(encoding="utf-8"))
            except Exception:
                continue
            meta = data.get("book_meta") if isinstance(data.get("book_meta"), dict) else data
            book_id = str(meta.get("drive_file_id") or slug)
            title = str(meta.get("filename") or slug)
            pages = data.get("pages") or []
            if not pages:
                continue

            default_track = "Medical" if "মেডিকেল" in col or "medical" in slug.lower() or "afmc" in slug.lower() else ("HSC_Academic" if ctype == "exercise_solution" else "Public_University")
            tax = _cat_mod.infer_taxonomy(f"{col} {slug} {title}", default_track=default_track)

            for pg in pages:
                raw = str(pg.get("raw_text") or "").strip()
                ok, _ = _cat_mod.is_clean_text(raw, min_len=80)
                if not ok:
                    continue
                norm = re.sub(r"\n{3,}", "\n\n", raw.replace("\r\n", "\n")).strip()
                matches = list(Q_SPLIT_V2_RE.finditer(norm))
                if not matches:
                    continue

                for mi, m in enumerate(matches):
                    start = m.start()
                    end = matches[mi + 1].start() if mi + 1 < len(matches) else len(norm)
                    block = norm[start:end].strip()
                    if len(block) < 40 or len(block) > 3500:
                        continue

                    opts: List[str] = []
                    ans: Optional[str] = None
                    q_part = block
                    s_part = ""
                    fmt = None

                    # Format 1: Medical / AFMC filled-circle MCQ (⚫ = correct, ◯ = option)
                    if ("⚫" in block or "●" in block) and ("◯" in block or "○" in block):
                        first_circ = min((block.find(ch) for ch in ("◯", "⚫", "○", "●") if ch in block))
                        q_part = block[:first_circ].strip()
                        rest = block[first_circ:]
                        exp_split = SOL_SPLIT_V2_RE.search(rest)
                        opt_zone = rest[: exp_split.start()] if exp_split else rest
                        s_part = rest[exp_split.end() :].strip() if exp_split else ""
                        circ_opts = CIRCLE_OPT_RE.findall(opt_zone)
                        labels = ["A", "B", "C", "D", "E"]
                        idx = 0
                        for mark, txt in circ_opts:
                            t = txt.strip()
                            if not t or t.lower() == "skip":
                                continue
                            lbl = labels[idx] if idx < len(labels) else str(idx + 1)
                            opts.append(f"{lbl}) {t}")
                            if mark in ("⚫", "●"):
                                ans = lbl
                                if len(s_part) < 15:
                                    s_part = f"সঠিক উত্তর: ({lbl}) {t}"
                            idx += 1
                        if len(opts) >= 2 and ans:
                            fmt = "medical_circle_mcq"

                    # Format 2: Bengali / English numbered MCQ or Written with Solution/Answer/Explanation
                    if fmt is None:
                        sm = SOL_SPLIT_V2_RE.search(block)
                        if sm:
                            q_part = block[: sm.start()].strip()
                            s_part = block[sm.end() :].strip()
                            if len(q_part) >= 20 and len(s_part) >= 15:
                                fmt = "qa_with_solution"
                        else:
                            # Clean MCQ with >= 3 options (A-D or ক-ঘ) even without inline solution
                            bn_opts = BN_OPT_RE.findall(block)
                            en_opts = EN_OPT_RE.findall(block)
                            if len(bn_opts) >= 3:
                                opts = [f"{k}) {v.strip()}" for k, v in bn_opts[:4]]
                                q_part = block.split("\n")[0].strip()
                                fmt = "bn_mcq_bank"
                            elif len(en_opts) >= 3:
                                opts = [f"{k}) {v.strip()}" for k, v in en_opts[:5]]
                                q_part = block.split("\n")[0].strip()
                                fmt = "en_mcq_bank"

                    if fmt is None or len(q_part) < 18:
                        continue

                    qh = _q_hash(q_part)
                    if qh in seen_hashes:
                        stats["dedup_skipped"] += 1
                        continue
                    seen_hashes.add(qh)

                    has_latex, bal_latex = _cat_mod.check_latex(q_part + "\n" + s_part)
                    rec = {
                        "id": f"ap2_{qh[:12]}",
                        "source": f"aapathshala_v2_{fmt}",
                        "book_id": book_id,
                        "book_title": title,
                        "exam_track": tax["exam_track"],
                        "university": tax["university"],
                        "session": tax["session"],
                        "subject": tax["subject"],
                        "paper": tax["paper"],
                        "chapter": tax["chapter"],
                        "question_type": "MCQ" if opts else "Written_or_MCQ",
                        "language": _cat_mod.detect_language(q_part + " " + s_part),
                        "question": q_part,
                        "options": opts,
                        "correct_answer": ans,
                        "solution": s_part,
                        "has_solution": len(s_part) >= 15,
                        "has_latex": has_latex,
                        "balanced_latex": bal_latex,
                    }
                    out_fp.write(json.dumps(rec, ensure_ascii=False) + "\n")
                    stats[f"added_{fmt}"] += 1

    return dict(stats)


def main() -> None:
    v1_path = CAT_DIR / "categorized_questions.jsonl"
    v2_path = CAT_DIR / "categorized_questions_v2.jsonl"
    summary_path = CAT_DIR / "catalog_v2_summary.json"

    seen_hashes: set[str] = set()
    v1_count = 0

    with open(v2_path, "w", encoding="utf-8") as out_fp:
        # 1. Copy all verified v1 questions first
        if v1_path.exists():
            with open(v1_path, "r", encoding="utf-8") as in_fp:
                for line in in_fp:
                    r = json.loads(line)
                    seen_hashes.add(_q_hash(r["question"]))
                    out_fp.write(line)
                    v1_count += 1

        # 2. Extract tools_extracted_data + tools_datasets
        ext_stats = extract_extra_json_dirs(seen_hashes, out_fp)

        # 3. Extract expanded aapathshala formats (Medical ⚫/◯, Bengali dari `।`, English MCQs)
        ap2_stats = extract_expanded_aapathshala(seen_hashes, out_fp)

    # Aggregate final v2 totals
    total = 0
    with_sol = 0
    with_ans = 0
    by_track = Counter()
    by_uni = Counter()
    by_subj = Counter()
    by_src = Counter()

    with open(v2_path, "r", encoding="utf-8") as fp:
        for line in fp:
            r = json.loads(line)
            total += 1
            if r.get("has_solution"):
                with_sol += 1
            if r.get("correct_answer"):
                with_ans += 1
            by_track[r["exam_track"]] += 1
            by_uni[r["university"]] += 1
            by_subj[r["subject"]] += 1
            by_src[r["source"]] += 1

    summary = {
        "v1_base_questions": v1_count,
        "v2_total_unique_questions": total,
        "net_new_questions_unlocked": total - v1_count,
        "questions_with_solution": with_sol,
        "questions_with_exact_mcq_answer": with_ans,
        "ext_json_stats": ext_stats,
        "aapathshala_v2_stats": ap2_stats,
        "by_source": dict(by_src.most_common()),
        "by_exam_track": dict(by_track.most_common()),
        "by_university": dict(by_uni.most_common()),
        "by_subject": dict(by_subj.most_common()),
    }
    summary_path.write_text(json.dumps(summary, ensure_ascii=False, indent=2), encoding="utf-8")
    print("=== PREP404 V2 EXPANDED EXTRACTION COMPLETE ===")
    print(json.dumps(summary, ensure_ascii=False, indent=2))


if __name__ == "__main__":
    main()
```

#### `01_build_rag_and_sft_corpus.py` (282 lines)

**Path:** `D:\Prep404\Prep404_Datasets\Books\ai_training_pipeline\01_build_rag_and_sft_corpus.py`

```python
"""Prep404 AI Training & RAG Corpus Builder.

Scans parsed `book.json` files from `aapathshala_parsed/`, filters out Bijoy-garbled,
error, or blank pages, deduplicates identical pages, and exports:
  1. `rag_chunks.jsonl`  — clean overlapping chunks with book/page metadata for pgvector + BM25
  2. `sft_train.jsonl`, `sft_val.jsonl`, `sft_test.jsonl` — ChatML SFT pairs (90/5/5 book-level split)
  3. `build_stats.json`  — corpus quality & filtering metrics
"""

import argparse
import glob
import hashlib
import json
import os
import re
from typing import Any, Dict, List, Optional, Tuple

DEFAULT_PARSED_DIR = r"D:\Prep404\Prep404_Datasets\Books\aapathshala_parsed"
DEFAULT_OUT_DIR = r"D:\Prep404\Prep404_Datasets\Books\ai_training_data"

DEFAULT_COLLECTIONS = [
    "admission_question_bank",
    "main_book_11_12",
    "main_book_solution",
    "সকল_লেখকের_মুল_বই_-_নতুন_বই",
    "মেডিকেল_মডেল_টেস্ট_-_প্র্যাক্টিস",
    "ফর্মুলা_ও_শর্টকাট_ট্রিক্স",
    "কুইক_রিভিশন_-_লাস্ট_নাইট_ফাইট",
]

SYSTEM_PROMPT = (
    "You are Prep404 AI, an expert Bangladeshi HSC and University Admission tutor. "
    "Explain clearly in Bengali Unicode with accurate LaTeX ($...$ / $$...$$) formulas."
)

# Heuristics for detecting legacy Bijoy-garbled pages or HTTP/OCR errors
GARBLE_CONTROL_RE = re.compile(r"[\x00-\x08\x0b\x0c\x0e-\x1f\ufffd]")
# Broken Bijoy often leaves Bengali vowel signs (া ি ী ু ূ ৃ ে ৈ ো ৌ) after spaces or ASCII
BROKEN_VOWEL_RE = re.compile(r"(?:^|[\sA-Za-z0-9$%<>=;:,.'\"()\[\]{}])[া-ৌ]")
QUESTION_START_RE = re.compile(
    r"(?:^|\n)\s*(?:প্রশ্ন\s*[-–:]?\s*)?([০-৯0-9]{1,3})[.)]\s+",
    re.MULTILINE,
)
SOLUTION_SPLIT_RE = re.compile(
    r"\n\s*(?:সমাধান|উত্তর\s*(?:ও\s*ব্যাখ্যা)?|ব্যাখ্যা|Solution|Answer)\s*[:：\-–]\s*",
    re.IGNORECASE,
)


def is_clean_page_text(text: str) -> Tuple[bool, str]:
    """Validate that extracted page text is clean Unicode/English/LaTeX (not Bijoy-garbled or error)."""
    if not text or len(text.strip()) < 80:
        return False, "too_short"
    if text.startswith("HTTP_") or text.startswith("ERROR:"):
        return False, "ocr_error"
    if GARBLE_CONTROL_RE.search(text):
        return False, "control_chars"

    broken_hits = len(BROKEN_VOWEL_RE.findall(text))
    # Allow rare OCR hiccups, reject pages with systematic Bijoy-broken vowel signs
    if broken_hits >= 5 and (broken_hits / max(1, len(text))) > 0.004:
        return False, "bijoy_garbled"

    # Reject pages with high density of weird isolated symbols common in Bijoy ASCII dumps
    weird_ascii = sum(text.count(ch) for ch in ("$", "§", "¶", "¤"))
    # Note: '$' is valid for LaTeX; only count odd/unbalanced '$' or Bijoy artifacts like ' ব$ '
    if " ব$ " in text or " ক$ " in text or " ম$ " in text or " ি " in text:
        return False, "bijoy_artifacts"

    return True, "ok"


def normalize_text(text: str) -> str:
    text = text.replace("\r\n", "\n").replace("\r", "\n")
    text = re.sub(r"[ \t]+\n", "\n", text)
    text = re.sub(r"\n{3,}", "\n\n", text)
    return text.strip()


def load_book_record(path: str, collection: str) -> Optional[Dict[str, Any]]:
    """Load a book.json handling both pipeline schema versions."""
    try:
        with open(path, "r", encoding="utf-8") as f:
            data = json.load(f)
    except Exception:
        return None

    slug = os.path.basename(os.path.dirname(path))
    if "book_meta" in data:
        meta = data.get("book_meta") or {}
        book_id = meta.get("drive_file_id") or slug
        title = meta.get("filename") or slug
        pages = data.get("pages") or []
    else:
        book_id = data.get("drive_file_id") or slug
        title = data.get("filename") or slug
        pages = data.get("pages") or []

    return {
        "book_id": str(book_id),
        "title": str(title),
        "collection": collection,
        "book_slug": slug,
        "pages": pages,
    }


def chunk_text(text: str, max_chars: int = 900, overlap: int = 120) -> List[str]:
    """Split clean page text into overlapping RAG chunks along paragraph/line boundaries."""
    if len(text) <= max_chars:
        return [text]

    paragraphs = text.split("\n\n")
    chunks: List[str] = []
    cur = ""
    for para in paragraphs:
        para = para.strip()
        if not para:
            continue
        if len(cur) + len(para) + 2 <= max_chars:
            cur = f"{cur}\n\n{para}".strip() if cur else para
        else:
            if cur:
                chunks.append(cur)
                tail = cur[-overlap:] if overlap > 0 and len(cur) > overlap else ""
                cur = f"{tail}\n\n{para}".strip() if tail else para
            else:
                # Single oversized paragraph: hard split
                for i in range(0, len(para), max_chars - overlap):
                    chunks.append(para[i : i + max_chars])
                cur = ""
    if cur:
        chunks.append(cur)
    return chunks


def extract_qa_pairs_from_page(text: str, book: Dict[str, Any], pno: int) -> List[Dict[str, Any]]:
    """Extract clean (question, solution) pairs from question bank & solution pages."""
    pairs: List[Dict[str, Any]] = []
    matches = list(QUESTION_START_RE.finditer(text))
    if not matches:
        return pairs

    for idx, m in enumerate(matches):
        start = m.start()
        end = matches[idx + 1].start() if idx + 1 < len(matches) else len(text)
        block = text[start:end].strip()
        if len(block) < 60 or len(block) > 3500:
            continue

        sol_match = SOLUTION_SPLIT_RE.search(block)
        if not sol_match:
            continue

        question_part = block[: sol_match.start()].strip()
        solution_part = block[sol_match.end() :].strip()
        if len(question_part) < 25 or len(solution_part) < 20:
            continue

        pairs.append(
            {
                "book_id": book["book_id"],
                "collection": book["collection"],
                "book_title": book["title"],
                "page_number": pno,
                "messages": [
                    {"role": "system", "content": SYSTEM_PROMPT},
                    {"role": "user", "content": question_part},
                    {"role": "assistant", "content": solution_part},
                ],
            }
        )
    return pairs


def book_split(book_id: str) -> str:
    """Deterministic 90/5/5 train/val/test split by book_id (zero book leakage)."""
    h = int(hashlib.md5(book_id.encode("utf-8")).hexdigest()[:8], 16) % 100
    if h < 90:
        return "train"
    elif h < 95:
        return "val"
    return "test"


def main() -> None:
    parser = argparse.ArgumentParser(description="Build RAG chunks & SFT JSONL corpus from parsed books")
    parser.add_argument("--parsed-dir", default=DEFAULT_PARSED_DIR)
    parser.add_argument("--out-dir", default=DEFAULT_OUT_DIR)
    parser.add_argument("--collections", nargs="+", default=DEFAULT_COLLECTIONS)
    parser.add_argument("--max-books", type=int, default=0, help="Optional cap per collection for quick pilot")
    args = parser.parse_args()

    os.makedirs(args.out_dir, exist_ok=True)
    rag_path = os.path.join(args.out_dir, "rag_chunks.jsonl")
    sft_paths = {
        "train": os.path.join(args.out_dir, "sft_train.jsonl"),
        "val": os.path.join(args.out_dir, "sft_val.jsonl"),
        "test": os.path.join(args.out_dir, "sft_test.jsonl"),
    }

    seen_hashes: set[str] = set()
    stats: Dict[str, Any] = {
        "books_scanned": 0,
        "pages_total": 0,
        "pages_kept": 0,
        "pages_dedup_skipped": 0,
        "pages_rejected": {},
        "rag_chunks": 0,
        "sft_pairs": {"train": 0, "val": 0, "test": 0},
    }

    with (
        open(rag_path, "w", encoding="utf-8") as f_rag,
        open(sft_paths["train"], "w", encoding="utf-8") as f_tr,
        open(sft_paths["val"], "w", encoding="utf-8") as f_va,
        open(sft_paths["test"], "w", encoding="utf-8") as f_te,
    ):
        sft_files = {"train": f_tr, "val": f_va, "test": f_te}

        for col in args.collections:
            pattern = os.path.join(args.parsed_dir, col, "*", "book.json")
            book_files = sorted(glob.glob(pattern))
            if args.max_books > 0:
                book_files = book_files[: args.max_books]
            print(f"[SCAN] {col}: {len(book_files)} books", flush=True)

            for bf in book_files:
                book = load_book_record(bf, col)
                if not book:
                    continue
                stats["books_scanned"] += 1
                split = book_split(book["book_id"])

                for page in book["pages"]:
                    stats["pages_total"] += 1
                    raw = normalize_text(page.get("raw_text") or "")
                    ok, reason = is_clean_page_text(raw)
                    if not ok:
                        stats["pages_rejected"][reason] = stats["pages_rejected"].get(reason, 0) + 1
                        continue

                    h = hashlib.sha256(raw.encode("utf-8")).hexdigest()
                    if h in seen_hashes:
                        stats["pages_dedup_skipped"] += 1
                        continue
                    seen_hashes.add(h)
                    stats["pages_kept"] += 1

                    pno = int(page.get("page_number") or 0)
                    for c_idx, chunk in enumerate(chunk_text(raw)):
                        rec = {
                            "id": f"{book['book_id']}_p{pno}_c{c_idx}",
                            "book_id": book["book_id"],
                            "collection": col,
                            "book_title": book["title"],
                            "page_number": pno,
                            "text": chunk,
                        }
                        f_rag.write(json.dumps(rec, ensure_ascii=False) + "\n")
                        stats["rag_chunks"] += 1

                    if col in (
                        "admission_question_bank",
                        "main_book_solution",
                        "মেডিকেল_মডেল_টেস্ট_-_প্র্যাক্টিস",
                        "ফর্মুলা_ও_শর্টকাট_ট্রিক্স",
                    ):
                        for qa in extract_qa_pairs_from_page(raw, book, pno):
                            sft_files[split].write(json.dumps(qa, ensure_ascii=False) + "\n")
                            stats["sft_pairs"][split] += 1

    stats_path = os.path.join(args.out_dir, "build_stats.json")
    with open(stats_path, "w", encoding="utf-8") as sf:
        json.dump(stats, sf, ensure_ascii=False, indent=2)

    print("\n=== CORPUS BUILD COMPLETE ===")
    print(json.dumps(stats, ensure_ascii=False, indent=2), flush=True)


if __name__ == "__main__":
    main()
```

#### `01_organize_and_split_datasets.py` (381 lines)

**Path:** `D:\Prep404\Prep404_Datasets\Books\ai_training_pipeline\01_organize_and_split_datasets.py`

```python
#!/usr/bin/env python3
"""Prep404 Clean Dataset Organizer, Balanced SFT Splitter & Stratified 200-Q Eval Builder.

Reads:
  D:/Prep404/Prep404_Datasets/Books/ai_training_data/categorized/
    - categorized_questions.jsonl
    - categorized_rag_chunks.jsonl

Writes cleanly organized folders under:
  D:/Prep404/Prep404_Datasets/Books/ai_training_data/organized/
    1. by_exam_track/*.jsonl
    2. by_subject/*.jsonl
    3. by_university/*.jsonl
    4. rag_by_subject/*.jsonl
    5. training_ready/
       - sft_train_balanced.jsonl   (book-isolated, per-book capped, Direct + Socratic modes)
       - sft_val_balanced.jsonl     (book-isolated validation set)
       - sft_test_full.jsonl        (book-isolated full held-out test set)
       - eval_200_benchmark.jsonl   (stratified 200 unseen-book questions for 6-model eval)
       - dataset_manifest.json      (exact auditable numbers for CloudCamp & Congress Day)
"""

from __future__ import annotations

import hashlib
import json
import os
import random
import re
from collections import Counter, defaultdict
from typing import Any, Dict, List

CAT_DIR = r"D:\Prep404\Prep404_Datasets\Books\ai_training_data\categorized"
ORG_DIR = r"D:\Prep404\Prep404_Datasets\Books\ai_training_data\organized"

MAX_TRAIN_PER_BOOK = 350
SEED = 42

DIRECT_SYSTEM_PROMPT = (
    "You are Prep404 AI, an expert Bangladeshi HSC and University Admission STEM & English tutor. "
    "Match the student's language (Bangla Unicode, Banglish, or English), use clean LaTeX ($...$ / $$...$$) "
    "for all math/science formulas, and give clear, concise step-by-step explanations aligned to NCTB & admission syllabi."
)

SOCRATIC_SYSTEM_PROMPT = (
    "You are Prep404's Socratic Tutor (Prep404 Bhaiya). Guide the student step-by-step using conceptual hints "
    "(L1 Intuition -> L2 Scaffolding). NEVER reveal the final MCQ option letter (A/B/C/D) or final numeric answer "
    "directly in hint mode. Use clean LaTeX ($...$) and end with one focused check-in question."
)

ANSWER_LEAK_RE = re.compile(
    r"(?:(?:correct\s*)?answer\s*(?:is|:)\s*[A-Da-dক-ঘ]|সঠিক\s*উত্তর\s*[:ঃ]?\s*[A-Da-dক-ঘ]|\(Ans\.?\)|উত্তর\s*[:ঃ])",
    re.I,
)


def safe_name(s: str) -> str:
    return re.sub(r"[^A-Za-z0-9_\-]+", "_", (s or "Unknown").strip())


def book_split(book_id: str) -> str:
    """Deterministic 88/6/6 book-level split (strict 0% book leakage)."""
    h = int(hashlib.md5(book_id.encode("utf-8")).hexdigest()[:8], 16) % 100
    if h < 88:
        return "train"
    if h < 94:
        return "val"
    return "test"


def build_context_tag(r: Dict[str, Any]) -> str:
    parts = [
        f"Track: {r.get('exam_track', 'General')}",
        f"University: {r.get('university', 'General')}",
        f"Subject: {r.get('subject', 'Mixed_STEM')}",
    ]
    if r.get("paper"):
        parts.append(f"Paper: {r['paper']}")
    if r.get("chapter"):
        parts.append(f"Chapter: {r['chapter']}")
    return "[" + " | ".join(parts) + "]"


def format_question_prompt(r: Dict[str, Any], socratic: bool = False) -> str:
    tag = build_context_tag(r)
    q = r["question"].strip()
    opts = r.get("options") or []
    opt_block = ("\n" + "\n".join(opts)) if opts else ""
    if socratic:
        return f"{tag}\n[Mode: Socratic L1/L2 Hint — Do NOT reveal the final answer]\n{q}{opt_block}"
    return f"{tag}\n{q}{opt_block}"


def build_socratic_hint(r: Dict[str, Any]) -> str | None:
    """Synthesize a clean non-leaking L1/L2 Socratic scaffold from the first conceptual step of a solution."""
    sol = (r.get("solution") or "").strip()
    if len(sol) < 40:
        return None
    # Split into sentences/lines and take the conceptual setup without the final answer line
    lines = [ln.strip() for ln in re.split(r"\n+|(?<=[.।?!])\s+", sol) if ln.strip()]
    safe_lines: List[str] = []
    for ln in lines:
        if ANSWER_LEAK_RE.search(ln):
            break
        safe_lines.append(ln)
        if len(" ".join(safe_lines)) >= 140:
            break
    if not safe_lines:
        return None
    # Strip any trailing explicit option mention
    clue = " ".join(safe_lines[:2]).strip()
    if len(clue) < 25 or ANSWER_LEAK_RE.search(clue):
        return None

    lang = r.get("language", "bn_en")
    if lang == "en":
        return (
            f"**L1 Intuition:** Start by identifying the core rule or relationship here.\n"
            f"**L2 Scaffolding:** {clue}\n\n"
            f"Try applying this step — what intermediate value or relationship do you get before picking the final option?"
        )
    return (
        f"**L1 ধাপ (Intuition):** প্রথমে এই প্রশ্নের মূল সূত্র বা ধারণাটি চিহ্নিত করো।\n"
        f"**L2 ইঙ্গিত (Scaffolding):** {clue}\n\n"
        f"এখন এই ধাপটি প্রয়োগ করে বলো — পরবর্তী মান বা সম্পর্কটি কী আসছে? (আমি সরাসরি উত্তর বলছি না, তুমি চেষ্টা করো!)"
    )


def main() -> None:
    rng = random.Random(SEED)
    q_in_v2 = os.path.join(CAT_DIR, "categorized_questions_v2.jsonl")
    q_in = q_in_v2 if os.path.exists(q_in_v2) else os.path.join(CAT_DIR, "categorized_questions.jsonl")
    rag_in = os.path.join(CAT_DIR, "categorized_rag_chunks.jsonl")
    if not os.path.exists(q_in):
        raise FileNotFoundError(f"Run 00_build_categorized_catalog.py first; missing {q_in}")

    dirs = {
        "track": os.path.join(ORG_DIR, "by_exam_track"),
        "subject": os.path.join(ORG_DIR, "by_subject"),
        "university": os.path.join(ORG_DIR, "by_university"),
        "rag_subject": os.path.join(ORG_DIR, "rag_by_subject"),
        "train_ready": os.path.join(ORG_DIR, "training_ready_v2"),
    }
    for d in dirs.values():
        os.makedirs(d, exist_ok=True)

    # 1. Separate categorized questions into clean folder buckets & collect clean pool per book
    track_handles: Dict[str, Any] = {}
    subj_handles: Dict[str, Any] = {}
    uni_handles: Dict[str, Any] = {}

    clean_by_book: Dict[str, List[Dict[str, Any]]] = defaultdict(list)
    q_counts = Counter()
    quality_skipped = Counter()

    def get_handle(cache: Dict[str, Any], folder: str, key: str):
        k = safe_name(key)
        if k not in cache:
            cache[k] = open(os.path.join(folder, f"{k}.jsonl"), "w", encoding="utf-8")
        return cache[k]

    try:
        with open(q_in, "r", encoding="utf-8") as f:
            for line in f:
                r = json.loads(line)
                q_counts["total_read"] += 1

                # Write to separated buckets
                get_handle(track_handles, dirs["track"], r["exam_track"]).write(line)
                get_handle(subj_handles, dirs["subject"], r["subject"]).write(line)
                get_handle(uni_handles, dirs["university"], r["university"]).write(line)

                # Quality gate for SFT / Eval
                if not r.get("has_solution") or len((r.get("solution") or "").strip()) < 25:
                    quality_skipped["short_or_no_solution"] += 1
                    continue
                if not r.get("balanced_latex", True):
                    quality_skipped["unbalanced_latex"] += 1
                    continue
                if len(r["question"].strip()) < 15:
                    quality_skipped["short_question"] += 1
                    continue

                clean_by_book[str(r["book_id"])].append(r)
    finally:
        for group in (track_handles, subj_handles, uni_handles):
            for fp in group.values():
                fp.close()

    # Subject-stratified book-level split (strict 0% book leakage, guaranteed Chemistry/Physics/Math/Bio/English in test!)
    book_split_map: Dict[str, str] = {bid: book_split(bid) for bid in clean_by_book}
    target_subjects = ["Physics", "Chemistry", "Higher_Math", "Biology", "English"]
    for subj in target_subjects:
        test_subj_count = sum(
            1
            for bid, items in clean_by_book.items()
            if book_split_map[bid] == "test"
            for r in items
            if r["subject"] == subj
        )
        if test_subj_count < 45:
            # Promote medium-sized books of this subject from train/val into test until >= 50 questions
            cands = []
            for bid, items in clean_by_book.items():
                if book_split_map[bid] == "test":
                    continue
                sc = sum(1 for r in items if r["subject"] == subj)
                if 20 <= sc <= 400:
                    cands.append((sc, bid))
            cands.sort(key=lambda x: (abs(x[0] - 80), x[1]))
            for sc, bid in cands:
                book_split_map[bid] = "test"
                test_subj_count += sc
                if test_subj_count >= 55:
                    break

    train_by_book: Dict[str, List[Dict[str, Any]]] = defaultdict(list)
    val_pool: List[Dict[str, Any]] = []
    test_pool: List[Dict[str, Any]] = []
    for bid, items in clean_by_book.items():
        sp = book_split_map[bid]
        if sp == "train":
            train_by_book[bid].extend(items)
        elif sp == "val":
            val_pool.extend(items)
        else:
            test_pool.extend(items)

    # 2. Separate RAG chunks cleanly by subject
    rag_handles: Dict[str, Any] = {}
    rag_by_subj = Counter()
    rag_by_track = Counter()
    if os.path.exists(rag_in):
        try:
            with open(rag_in, "r", encoding="utf-8") as f:
                for line in f:
                    r = json.loads(line)
                    subj = r.get("subject", "Mixed_STEM")
                    rag_by_subj[subj] += 1
                    rag_by_track[r.get("exam_track", "HSC_Academic")] += 1
                    get_handle(rag_handles, dirs["rag_subject"], f"{subj}_rag").write(line)
        finally:
            for fp in rag_handles.values():
                fp.close()

    # 3. Balance training pool (cap max per book so no single PDF dominates)
    balanced_train_raw: List[Dict[str, Any]] = []
    capped_dropped = 0
    for bid, items in sorted(train_by_book.items()):
        if len(items) > MAX_TRAIN_PER_BOOK:
            rng.shuffle(items)
            capped_dropped += len(items) - MAX_TRAIN_PER_BOOK
            items = items[:MAX_TRAIN_PER_BOOK]
        balanced_train_raw.extend(items)
    rng.shuffle(balanced_train_raw)

    # 4. Emit ChatML SFT files (Direct STEM + 20% Socratic Non-Leak pairs)
    def to_chatml_records(items: List[Dict[str, Any]], add_socratic: bool = True) -> List[Dict[str, Any]]:
        out: List[Dict[str, Any]] = []
        for idx, r in enumerate(items):
            # Direct structured solution pair
            out.append(
                {
                    "id": r["id"],
                    "mode": "direct_solution",
                    "book_id": r["book_id"],
                    "exam_track": r["exam_track"],
                    "university": r["university"],
                    "subject": r["subject"],
                    "chapter": r.get("chapter"),
                    "messages": [
                        {"role": "system", "content": DIRECT_SYSTEM_PROMPT},
                        {"role": "user", "content": format_question_prompt(r, socratic=False)},
                        {"role": "assistant", "content": r["solution"].strip()},
                    ],
                }
            )
            # Every 4th eligible item also gets a Socratic non-leak training turn
            if add_socratic and (idx % 4 == 0):
                hint = build_socratic_hint(r)
                if hint:
                    out.append(
                        {
                            "id": f"{r['id']}_socratic",
                            "mode": "socratic_hint",
                            "book_id": r["book_id"],
                            "exam_track": r["exam_track"],
                            "university": r["university"],
                            "subject": r["subject"],
                            "chapter": r.get("chapter"),
                            "messages": [
                                {"role": "system", "content": SOCRATIC_SYSTEM_PROMPT},
                                {"role": "user", "content": format_question_prompt(r, socratic=True)},
                                {"role": "assistant", "content": hint},
                            ],
                        }
                    )
        return out

    sft_train = to_chatml_records(balanced_train_raw, add_socratic=True)
    rng.shuffle(sft_train)
    sft_val = to_chatml_records(val_pool[:2000], add_socratic=True)
    sft_test_full = to_chatml_records(test_pool, add_socratic=False)

    # 5. Build Stratified 200-Question Unseen-Book Benchmark (`eval_200_benchmark.jsonl`)
    # Target 40 per core subject: Physics, Chemistry, Higher_Math, Biology, English
    target_subjects = ["Physics", "Chemistry", "Higher_Math", "Biology", "English"]
    by_test_subj: Dict[str, List[Dict[str, Any]]] = defaultdict(list)
    for r in test_pool:
        by_test_subj[r["subject"]].append(r)

    eval_200: List[Dict[str, Any]] = []
    used_ids: set[str] = set()
    for subj in target_subjects:
        cand = by_test_subj.get(subj, [])
        # Prefer diverse books & tracks
        rng.shuffle(cand)
        picked = cand[:40]
        for r in picked:
            used_ids.add(r["id"])
            eval_200.append(r)

    # Top up to exactly 200 from remaining test_pool if any subject had <40 unseen-book items
    if len(eval_200) < 200:
        rem = [r for r in test_pool if r["id"] not in used_ids]
        rng.shuffle(rem)
        eval_200.extend(rem[: 200 - len(eval_200)])

    # Write training_ready outputs
    def write_jsonl(path: str, rows: List[Dict[str, Any]]) -> None:
        with open(path, "w", encoding="utf-8") as fp:
            for row in rows:
                fp.write(json.dumps(row, ensure_ascii=False) + "\n")

    tr_dir = dirs["train_ready"]
    write_jsonl(os.path.join(tr_dir, "sft_train_balanced.jsonl"), sft_train)
    write_jsonl(os.path.join(tr_dir, "sft_val_balanced.jsonl"), sft_val)
    write_jsonl(os.path.join(tr_dir, "sft_test_full.jsonl"), sft_test_full)
    write_jsonl(os.path.join(tr_dir, "eval_200_benchmark.jsonl"), eval_200)

    manifest = {
        "schema_version": "prep404.organized.v1",
        "split_policy": "88% train / 6% val / 6% test deterministic by book_id (0% book leakage)",
        "max_train_questions_per_book": MAX_TRAIN_PER_BOOK,
        "capped_dropped_from_oversized_books": capped_dropped,
        "quality_skipped": dict(quality_skipped),
        "training_ready_counts": {
            "sft_train_balanced_total": len(sft_train),
            "sft_train_direct": sum(1 for x in sft_train if x["mode"] == "direct_solution"),
            "sft_train_socratic": sum(1 for x in sft_train if x["mode"] == "socratic_hint"),
            "sft_val_balanced_total": len(sft_val),
            "sft_test_full_unseen_books": len(sft_test_full),
            "eval_200_benchmark": len(eval_200),
        },
        "eval_200_breakdown": {
            "by_subject": dict(Counter(r["subject"] for r in eval_200).most_common()),
            "by_exam_track": dict(Counter(r["exam_track"] for r in eval_200).most_common()),
            "by_university": dict(Counter(r["university"] for r in eval_200).most_common()),
        },
        "sft_train_breakdown": {
            "by_subject": dict(Counter(r["subject"] for r in sft_train).most_common()),
            "by_exam_track": dict(Counter(r["exam_track"] for r in sft_train).most_common()),
            "by_university": dict(Counter(r["university"] for r in sft_train).most_common(15)),
        },
        "rag_chunks_separated": {
            "total": sum(rag_by_subj.values()),
            "by_subject": dict(rag_by_subj.most_common()),
            "by_exam_track": dict(rag_by_track.most_common()),
        },
    }

    manifest_path = os.path.join(tr_dir, "dataset_manifest.json")
    with open(manifest_path, "w", encoding="utf-8") as fp:
        json.dump(manifest, fp, ensure_ascii=False, indent=2)

    print("=== PREP404 ORGANIZED DATASETS & SPLITS READY ===")
    print(json.dumps(manifest, ensure_ascii=False, indent=2))


if __name__ == "__main__":
    main()
```

#### `02_train_laptop_4060_qlora.py` (252 lines)

**Path:** `D:\Prep404\Prep404_Datasets\Books\ai_training_pipeline\02_train_laptop_4060_qlora.py`

```python
#!/usr/bin/env python3
"""Prep404 Laptop RTX 4060 (8 GB VRAM) QLoRA Trainer — Qwen 3.5-4B & Gemma 4 E2B.

Designed for zero-OOM BF16 QLoRA training on an 8 GB NVIDIA RTX 4060 Laptop GPU
(run inside WSL2 Ubuntu `unsloth_venv` AFTER stopping Ollama so ~7.2 GB VRAM is free).

Presets:
  --preset qwen35  -> unsloth/Qwen3.5-4B (or override --model-name unsloth/Qwen3-4B-unsloth-bnb-4bit)
  --preset gemma4  -> unsloth/gemma-4-E2B-it-unsloth-bnb-4bit

Reads:
  D:/Prep404/Prep404_Datasets/Books/ai_training_data/organized/training_ready/
    - sft_train_balanced.jsonl
    - sft_val_balanced.jsonl

Writes:
  - Per-epoch LoRA adapters (Epoch 1, 2, 3) + best checkpoint
  - training_metrics.json (full train_loss & eval_loss log for CloudCamp / Congress Day charts)
  - Optional Q4_K_M GGUF (--export-gguf) ready for `ollama create`
"""

from __future__ import annotations

import argparse
import json
import os
import time
from pathlib import Path

PRESETS = {
    "qwen35": {
        "model_name": "unsloth/Qwen3.5-4B",
        "batch_size": 2,
        "grad_accum": 8,
        "max_seq_len": 1024,
        "lora_r": 16,
        "lr": 1.5e-4,
        "out_name": "prep404_qwen35_4b_socratic_lora",
    },
    "qwen3": {
        "model_name": "unsloth/Qwen3-4B-unsloth-bnb-4bit",
        "batch_size": 2,
        "grad_accum": 8,
        "max_seq_len": 1024,
        "lora_r": 16,
        "lr": 1.5e-4,
        "out_name": "prep404_qwen3_4b_socratic_lora",
    },
    "gemma4": {
        "model_name": "unsloth/gemma-4-E2B-it-unsloth-bnb-4bit",
        "batch_size": 1,
        "grad_accum": 16,
        "max_seq_len": 1024,
        "lora_r": 16,
        "lr": 1.5e-4,
        "out_name": "prep404_gemma4_e2b_socratic_lora",
    },
}


def main() -> None:
    base_books = "/mnt/d/Prep404/Prep404_Datasets/Books" if os.name == "posix" else r"D:\Prep404\Prep404_Datasets\Books"
    default_data = os.path.join(base_books, "ai_training_data", "organized", "training_ready")

    parser = argparse.ArgumentParser(description="Prep404 8GB RTX 4060 QLoRA SFT Trainer")
    parser.add_argument("--preset", choices=list(PRESETS.keys()), default="qwen35")
    parser.add_argument("--model-name", default=None, help="Override preset HF model repo")
    parser.add_argument("--data-dir", default=default_data)
    parser.add_argument("--output-dir", default=None)
    parser.add_argument("--epochs", type=int, default=5, help="Run 5 epochs with per-epoch eval & best-checkpoint selection")
    parser.add_argument("--max-seq-len", type=int, default=None)
    parser.add_argument("--batch-size", type=int, default=None)
    parser.add_argument("--grad-accum", type=int, default=None)
    parser.add_argument("--lr", type=float, default=None)
    parser.add_argument("--max-samples", type=int, default=0, help="Optional cap for fast smoke test")
    parser.add_argument("--resume-from-checkpoint", default=None, help="Path to checkpoint dir (or 'auto') to resume training")
    parser.add_argument("--export-gguf", action="store_true", help="Export Q4_K_M GGUF for Ollama")
    args = parser.parse_args()

    cfg = PRESETS[args.preset]
    model_name = args.model_name or cfg["model_name"]
    batch_size = args.batch_size or cfg["batch_size"]
    grad_accum = args.grad_accum or cfg["grad_accum"]
    max_seq_len = args.max_seq_len or cfg["max_seq_len"]
    lr = args.lr or cfg["lr"]
    out_dir = args.output_dir or os.path.join(base_books, "ai_models", cfg["out_name"])

    # Import unsloth FIRST so all kernel patches apply cleanly
    from unsloth import FastLanguageModel, FastModel, is_bfloat16_supported  # type: ignore
    import torch  # type: ignore
    from datasets import load_dataset  # type: ignore
    from transformers import EarlyStoppingCallback  # type: ignore
    from trl import SFTConfig, SFTTrainer  # type: ignore

    train_path = os.path.join(args.data_dir, "sft_train_balanced.jsonl")
    val_path = os.path.join(args.data_dir, "sft_val_balanced.jsonl")
    if not os.path.exists(train_path) or not os.path.exists(val_path):
        raise FileNotFoundError(f"Run 01_organize_and_split_datasets.py first; missing {train_path}")

    if not torch.cuda.is_available():
        raise RuntimeError("CUDA GPU required (RTX 4060 8GB).")

    vram_gb = torch.cuda.get_device_properties(0).total_memory / (1024**3)
    free_gb = torch.cuda.mem_get_info(0)[0] / (1024**3)
    print(
        f"[4060-QLoRA] GPU={torch.cuda.get_device_name(0)} | VRAM={vram_gb:.1f} GB (free={free_gb:.2f} GB) "
        f"| preset={args.preset} | model={model_name} | epochs={args.epochs}",
        flush=True,
    )
    if free_gb < 6.0:
        print("[WARN] Less than 6.0 GB VRAM free! Stop Ollama (`ollama stop ...` / quit Ollama tray) before training.", flush=True)

    is_gemma4 = "gemma-4" in model_name.lower() or args.preset == "gemma4"
    if is_gemma4:
        model, tokenizer = FastModel.from_pretrained(
            model_name=model_name,
            max_seq_length=max_seq_len,
            load_in_4bit=True,
            full_finetuning=False,
        )
        model = FastModel.get_peft_model(
            model,
            finetune_vision_layers=False,
            finetune_language_layers=True,
            finetune_attention_modules=True,
            finetune_mlp_modules=True,
            r=cfg["lora_r"],
            lora_alpha=cfg["lora_r"] * 2,
            lora_dropout=0.0,
            bias="none",
            use_gradient_checkpointing="unsloth",
            random_state=42,
        )
    else:
        model, tokenizer = FastLanguageModel.from_pretrained(
            model_name=model_name,
            max_seq_length=max_seq_len,
            dtype=None,
            load_in_4bit=True,
        )
        model = FastLanguageModel.get_peft_model(
            model,
            r=cfg["lora_r"],
            target_modules=["q_proj", "k_proj", "v_proj", "o_proj", "gate_proj", "up_proj", "down_proj"],
            lora_alpha=cfg["lora_r"] * 2,
            lora_dropout=0.0,
            bias="none",
            use_gradient_checkpointing="unsloth",
            random_state=42,
        )

    dataset = load_dataset("json", data_files={"train": train_path, "validation": val_path})
    if args.max_samples > 0:
        dataset["train"] = dataset["train"].select(range(min(args.max_samples, len(dataset["train"]))))
        dataset["validation"] = dataset["validation"].select(range(min(200, len(dataset["validation"]))))

    text_tok = getattr(tokenizer, "tokenizer", tokenizer)

    def format_chat(batch):
        texts = [
            text_tok.apply_chat_template(msgs, tokenize=False, add_generation_prompt=False)
            for msgs in batch["messages"]
        ]
        return {"text": texts}

    dataset = dataset.map(
        format_chat,
        batched=True,
        num_proc=min(4, os.cpu_count() or 1),
        remove_columns=dataset["train"].column_names,
    )

    os.makedirs(out_dir, exist_ok=True)
    train_args = SFTConfig(
        output_dir=out_dir,
        per_device_train_batch_size=batch_size,
        per_device_eval_batch_size=batch_size,
        gradient_accumulation_steps=grad_accum,
        warmup_ratio=0.05,
        num_train_epochs=args.epochs,
        learning_rate=lr,
        fp16=not is_bfloat16_supported(),
        bf16=is_bfloat16_supported(),
        logging_steps=25,
        eval_strategy="steps",
        eval_steps=250,
        save_strategy="steps",
        save_steps=250,
        save_total_limit=4,
        load_best_model_at_end=True,
        metric_for_best_model="eval_loss",
        greater_is_better=False,
        optim="adamw_8bit",
        lr_scheduler_type="cosine",
        weight_decay=0.01,
        dataset_text_field="text",
        max_length=max_seq_len,
        packing=True,
        seed=42,
        report_to="none",
    )

    trainer = SFTTrainer(
        model=model,
        processing_class=tokenizer,
        train_dataset=dataset["train"],
        eval_dataset=dataset["validation"],
        args=train_args,
    )

    t0 = time.time()
    resume_arg = args.resume_from_checkpoint
    if resume_arg == "auto":
        resume_arg = True
    train_result = trainer.train(resume_from_checkpoint=resume_arg)
    elapsed_min = (time.time() - t0) / 60.0

    model.save_pretrained(out_dir)
    tokenizer.save_pretrained(out_dir)

    metrics = {
        "preset": args.preset,
        "model_name": model_name,
        "gpu": torch.cuda.get_device_name(0),
        "epochs": args.epochs,
        "max_seq_len": max_seq_len,
        "effective_batch_size": batch_size * grad_accum,
        "lora_r": cfg["lora_r"],
        "learning_rate": lr,
        "train_samples": len(dataset["train"]),
        "val_samples": len(dataset["validation"]),
        "elapsed_minutes": round(elapsed_min, 2),
        "train_runtime_sec": train_result.metrics.get("train_runtime"),
        "final_train_loss": train_result.metrics.get("train_loss"),
        "best_model_checkpoint": trainer.state.best_model_checkpoint,
        "best_eval_loss": trainer.state.best_metric,
        "log_history": trainer.state.log_history,
    }
    metrics_path = os.path.join(out_dir, "training_metrics.json")
    with open(metrics_path, "w", encoding="utf-8") as fp:
        json.dump(metrics, fp, indent=2)

    print(f"[DONE] Saved LoRA adapter & metrics ({elapsed_min:.1f} min) -> {out_dir}", flush=True)

    if args.export_gguf:
        gguf_dir = out_dir + "_gguf"
        model.save_pretrained_gguf(gguf_dir, tokenizer, quantization_method="q4_k_m")
        print(f"[DONE] Exported Q4_K_M GGUF -> {gguf_dir}", flush=True)


if __name__ == "__main__":
    main()
```

#### `02_train_qlora_unsloth.py` (138 lines)

**Path:** `D:\Prep404\Prep404_Datasets\Books\ai_training_pipeline\02_train_qlora_unsloth.py`

```python
"""Prep404 QLoRA SFT Trainer (3-epoch standard, never 100+ epochs).

Trains a 7B/8B or 3B Bengali+LaTeX STEM tutor on `sft_train.jsonl` / `sft_val.jsonl`
using Unsloth + TRL SFTTrainer with cosine LR, validation loss monitoring,
and optional GGUF export for Ollama.

Install deps (on training GPU machine, e.g., RTX A4000 16GB or A100):
    pip install unsloth trl datasets accelerate bitsandbytes
"""

import argparse
import os
import torch


def main() -> None:
    base_books = "/mnt/d/Prep404/Prep404_Datasets/Books" if os.name == "posix" else r"D:\Prep404\Prep404_Datasets\Books"
    parser = argparse.ArgumentParser(description="Train Prep404 Gemma 4 E4B-it STEM Tutor with QLoRA (3 epochs)")
    parser.add_argument("--data-dir", default=os.path.join(base_books, "ai_training_data"))
    parser.add_argument("--model-name", default="unsloth/gemma-4-E4B-it-unsloth-bnb-4bit")
    parser.add_argument("--output-dir", default=os.path.join(base_books, "ai_models", "prep404_gemma4_e4b_lora"))
    parser.add_argument("--epochs", type=int, default=3, help="Recommended: 2-4 epochs (never 100+)")
    parser.add_argument("--max-seq-len", type=int, default=1024)
    parser.add_argument("--batch-size", type=int, default=2)
    parser.add_argument("--grad-accum", type=int, default=8)
    parser.add_argument("--lr", type=float, default=1.5e-4)
    parser.add_argument("--export-gguf", action="store_true", help="Export Q4_K_M GGUF for Ollama")
    args = parser.parse_args()

    from datasets import load_dataset
    from transformers import EarlyStoppingCallback
    from trl import SFTConfig, SFTTrainer
    from unsloth import FastModel, is_bfloat16_supported

    train_path = os.path.join(args.data_dir, "sft_train.jsonl")
    val_path = os.path.join(args.data_dir, "sft_val.jsonl")
    if not os.path.exists(train_path) or not os.path.exists(val_path):
        raise FileNotFoundError(f"Run 01_build_rag_and_sft_corpus.py first; missing {train_path} or {val_path}")

    vram_gb = torch.cuda.get_device_properties(0).total_memory / (1024**3) if torch.cuda.is_available() else 0
    free_gb = (torch.cuda.mem_get_info(0)[0] / (1024**3)) if torch.cuda.is_available() else 0
    print(f"[GPU] VRAM={vram_gb:.1f} GB (free={free_gb:.2f} GB) | model={args.model_name} | epochs={args.epochs}", flush=True)

    load_kwargs = dict(
        model_name=args.model_name,
        max_seq_length=args.max_seq_len,
        load_in_4bit=True,
        full_finetuning=False,
    )
    if free_gb < 7.5:
        load_kwargs["offload_layers"] = "auto"

    model, tokenizer = FastModel.from_pretrained(**load_kwargs)

    model = FastModel.get_peft_model(
        model,
        finetune_vision_layers=False,
        finetune_language_layers=True,
        finetune_attention_modules=True,
        finetune_mlp_modules=True,
        r=16,
        lora_alpha=32,
        lora_dropout=0.05,
        bias="none",
        random_state=42,
    )

    dataset = load_dataset("json", data_files={"train": train_path, "validation": val_path})

    text_tok = getattr(tokenizer, "tokenizer", tokenizer)

    def format_chat(batch):
        texts = [
            text_tok.apply_chat_template(msgs, tokenize=False, add_generation_prompt=False)
            for msgs in batch["messages"]
        ]
        return {"text": texts}

    dataset = dataset.map(
        format_chat,
        batched=True,
        num_proc=4,
        remove_columns=dataset["train"].column_names,
    )

    train_args = SFTConfig(
        output_dir=args.output_dir,
        per_device_train_batch_size=args.batch_size,
        per_device_eval_batch_size=args.batch_size,
        gradient_accumulation_steps=args.grad_accum,
        warmup_ratio=0.05,
        num_train_epochs=args.epochs,
        learning_rate=args.lr,
        fp16=not is_bfloat16_supported(),
        bf16=is_bfloat16_supported(),
        logging_steps=25,
        eval_strategy="steps",
        eval_steps=500,
        save_strategy="steps",
        save_steps=500,
        save_total_limit=3,
        load_best_model_at_end=True,
        metric_for_best_model="eval_loss",
        greater_is_better=False,
        optim="adamw_8bit",
        lr_scheduler_type="cosine",
        weight_decay=0.01,
        dataloader_num_workers=2,
        dataset_text_field="text",
        dataset_num_proc=4,
        max_length=args.max_seq_len,
        packing=True,
        seed=42,
        report_to="none",
    )

    trainer = SFTTrainer(
        model=model,
        processing_class=tokenizer,
        train_dataset=dataset["train"],
        eval_dataset=dataset["validation"],
        args=train_args,
        callbacks=[EarlyStoppingCallback(early_stopping_patience=3)],
    )

    trainer.train()
    model.save_pretrained(args.output_dir)
    tokenizer.save_pretrained(args.output_dir)
    print(f"[DONE] Saved best LoRA adapter to {args.output_dir}", flush=True)

    if args.export_gguf:
        gguf_dir = args.output_dir + "_gguf"
        model.save_pretrained_gguf(gguf_dir, tokenizer, quantization_method="q4_k_m")
        print(f"[DONE] Exported Q4_K_M GGUF to {gguf_dir}", flush=True)


if __name__ == "__main__":
    main()
```

#### `03_record_and_plot_training.py` (366 lines)

**Path:** `D:\Prep404\Prep404_Datasets\Books\ai_training_pipeline\03_record_and_plot_training.py`

```python
#!/usr/bin/env python3
"""Prep404 Training Loss, Achievement & Graph Recorder (Live + Post-Training).

Reads BOTH:
  - D:/Prep404/Prep404_Datasets/Books/ai_models/qwen35_4b_train.log (live while training!)
  - D:/Prep404/Prep404_Datasets/Books/ai_models/prep404_qwen35_4b_socratic_lora/training_metrics.json (post-run)

Outputs publication-ready data + graphs under:
  D:/Prep404/Prep404_Datasets/Books/ai_models/reports/
    1. training_loss_history.csv          (every logged step: step, epoch, train_loss, perplexity, lr, grad_norm)
    2. epoch_achievements.json            (Epoch 1..5 milestones, eval_loss, % loss reduction, best checkpoint)
    3. qwen35_4b_loss_curve.png           (300 DPI high-res dual-panel chart for slides & CloudCamp)
    4. training_report_dashboard.html     (interactive Chart.js HTML report for /docs & live judge demo)
"""

from __future__ import annotations

import ast
import csv
import json
import math
import os
import re
from pathlib import Path
from typing import Any, Dict, List

BASE_MODELS = Path(r"D:\Prep404\Prep404_Datasets\Books\ai_models")
LOG_PATH = BASE_MODELS / "qwen35_4b_train.log"
METRICS_JSON = BASE_MODELS / "prep404_qwen35_4b_socratic_lora" / "training_metrics.json"
OUT_DIR = BASE_MODELS / "reports"

DICT_LINE_RE = re.compile(r"\{'loss':.*?\}'?\}|\{'loss':.*?\}")
EVAL_LINE_RE = re.compile(r"\{'eval_loss':.*?\}")


def parse_records() -> Dict[str, Any]:
    train_steps: List[Dict[str, Any]] = []
    eval_epochs: List[Dict[str, Any]] = []
    meta: Dict[str, Any] = {
        "model_name": "unsloth/Qwen3.5-4B",
        "trainable_params": 21233664,
        "total_params": 4560499200,
        "trainable_pct": 0.47,
        "train_examples_raw": 51019,
        "train_examples_packed": 18122,
        "val_examples": 2484,
        "total_planned_steps": 5665,
        "epochs_planned": 5,
    }

    if METRICS_JSON.exists():
        data = json.loads(METRICS_JSON.read_text(encoding="utf-8"))
        meta["status"] = "completed"
        meta["elapsed_minutes"] = data.get("elapsed_minutes")
        meta["best_model_checkpoint"] = data.get("best_model_checkpoint")
        meta["best_eval_loss"] = data.get("best_eval_loss")
        for row in data.get("log_history", []):
            if "loss" in row and "step" in row:
                loss = float(row["loss"])
                train_steps.append(
                    {
                        "step": int(row["step"]),
                        "epoch": round(float(row.get("epoch", 0)), 4),
                        "train_loss": round(loss, 5),
                        "perplexity": round(math.exp(min(loss, 20.0)), 3),
                        "learning_rate": float(row.get("learning_rate", 0)),
                        "grad_norm": round(float(row.get("grad_norm", 0)), 5),
                    }
                )
            elif "eval_loss" in row:
                el = float(row["eval_loss"])
                eval_epochs.append(
                    {
                        "step": int(row.get("step", 0)),
                        "epoch": round(float(row.get("epoch", 0)), 2),
                        "eval_loss": round(el, 5),
                        "eval_perplexity": round(math.exp(min(el, 20.0)), 3),
                        "eval_runtime_sec": round(float(row.get("eval_runtime", 0)), 2),
                    }
                )
    elif LOG_PATH.exists():
        meta["status"] = "in_progress"
        text = LOG_PATH.read_text(encoding="utf-8", errors="ignore")
        step_idx = 0
        for raw_line in text.splitlines():
            for line_s in raw_line.split("\r"):
                line_s = line_s.strip()
                if line_s.startswith("{'loss':") and line_s.endswith("}"):
                    try:
                        d = ast.literal_eval(line_s)
                        step_idx += 25
                        loss = float(d["loss"])
                        train_steps.append(
                            {
                                "step": int(d.get("step", step_idx)),
                                "epoch": round(float(d.get("epoch", 0)), 4),
                                "train_loss": round(loss, 5),
                                "perplexity": round(math.exp(min(loss, 20.0)), 3),
                                "learning_rate": float(d.get("learning_rate", 0)),
                                "grad_norm": round(float(d.get("grad_norm", 0)), 5),
                            }
                        )
                    except Exception:
                        pass
                else:
                    m_eval = EVAL_LINE_RE.search(line_s)
                    if m_eval:
                        try:
                            d = ast.literal_eval(m_eval.group(0))
                            el = float(d["eval_loss"])
                            eval_epochs.append(
                                {
                                    "step": int(d.get("step", step_idx)),
                                    "epoch": round(float(d.get("epoch", 0)), 2),
                                    "eval_loss": round(el, 5),
                                    "eval_perplexity": round(math.exp(min(el, 20.0)), 3),
                                    "eval_runtime_sec": round(float(d.get("eval_runtime", 0)), 2),
                                }
                            )
                        except Exception:
                            pass

    return {"meta": meta, "train_steps": train_steps, "eval_epochs": eval_epochs}


def build_achievements(parsed: Dict[str, Any]) -> Dict[str, Any]:
    steps = parsed["train_steps"]
    evals = parsed["eval_epochs"]
    achievements: List[Dict[str, Any]] = []

    if steps:
        first = steps[0]
        latest = steps[-1]
        min_train = min(steps, key=lambda x: x["train_loss"])
        drop_pct = ((first["train_loss"] - latest["train_loss"]) / max(first["train_loss"], 1e-6)) * 100.0
        achievements.append(
            {
                "milestone": "Initial Baseline (Step 25)",
                "epoch": first["epoch"],
                "train_loss": first["train_loss"],
                "perplexity": first["perplexity"],
            }
        )
        achievements.append(
            {
                "milestone": f"Latest Logged Step ({latest['step']}/{parsed['meta']['total_planned_steps']})",
                "epoch": latest["epoch"],
                "train_loss": latest["train_loss"],
                "perplexity": latest["perplexity"],
                "loss_reduction_pct": round(drop_pct, 2),
            }
        )
        achievements.append(
            {
                "milestone": f"Lowest Train Loss (Step {min_train['step']})",
                "epoch": min_train["epoch"],
                "train_loss": min_train["train_loss"],
                "perplexity": min_train["perplexity"],
            }
        )

    best_eval = min(evals, key=lambda x: x["eval_loss"]) if evals else None
    for ev in evals:
        achievements.append(
            {
                "milestone": f"Epoch {ev['epoch']} Validation Completed",
                "epoch": ev["epoch"],
                "eval_loss": ev["eval_loss"],
                "eval_perplexity": ev["eval_perplexity"],
                "is_best_checkpoint": (best_eval is not None and ev["epoch"] == best_eval["epoch"]),
            }
        )

    return {
        "meta": parsed["meta"],
        "best_eval": best_eval,
        "total_logged_points": len(steps),
        "total_eval_epochs": len(evals),
        "achievements": achievements,
        "eval_epochs": evals,
    }


def render_png(parsed: Dict[str, Any], png_path: Path) -> bool:
    try:
        import matplotlib

        matplotlib.use("Agg")
        import matplotlib.pyplot as plt
    except ImportError:
        return False

    steps = parsed["train_steps"]
    evals = parsed["eval_epochs"]
    if not steps:
        return False

    fig, (ax1, ax2) = plt.subplots(1, 2, figsize=(13, 5), dpi=300)
    fig.patch.set_facecolor("#0F172A")

    for ax in (ax1, ax2):
        ax.set_facecolor("#1E293B")
        ax.tick_params(colors="#E2E8F0")
        ax.xaxis.label.set_color("#E2E8F0")
        ax.yaxis.label.set_color("#E2E8F0")
        ax.title.set_color("#F8FAFC")
        ax.grid(True, linestyle="--", alpha=0.25, color="#94A3B8")
        for spine in ax.spines.values():
            spine.set_color("#334155")

    ep_x = [s["epoch"] for s in steps]
    tr_y = [s["train_loss"] for s in steps]
    ppl_y = [s["perplexity"] for s in steps]

    ax1.plot(ep_x, tr_y, color="#FF7A36", linewidth=2.2, label="Train Loss (51,019 balanced pairs)")
    if evals:
        ev_x = [e["epoch"] for e in evals]
        ev_y = [e["eval_loss"] for e in evals]
        ax1.plot(ev_x, ev_y, color="#38BDF8", marker="o", linewidth=2.4, markersize=7, label="Val Loss (2,484 unseen-book pairs)")
        best = min(evals, key=lambda x: x["eval_loss"])
        ax1.scatter([best["epoch"]], [best["eval_loss"]], color="#22C55E", s=140, zorder=6, marker="*", label=f"Best Checkpoint (Ep {best['epoch']}: {best['eval_loss']:.4f})")

    for e_mark in range(1, 6):
        if ep_x and e_mark <= max(ep_x) + 0.1:
            ax1.axvline(e_mark, color="#64748B", linestyle=":", alpha=0.5)

    ax1.set_title("Prep404 Qwen3.5-4B QLoRA — Train vs. Validation Loss", fontweight="bold")
    ax1.set_xlabel("Epoch (51,019 Train / 2,484 Unseen-Book Val)")
    ax1.set_ylabel("Cross-Entropy Loss")
    ax1.legend(facecolor="#0F172A", edgecolor="#334155", labelcolor="#F8FAFC")

    ax2.plot(ep_x, ppl_y, color="#A855F7", linewidth=2.2, label="Train Perplexity exp(loss)")
    if evals:
        ax2.plot([e["epoch"] for e in evals], [e["eval_perplexity"] for e in evals], color="#38BDF8", marker="s", linewidth=2.2, label="Val Perplexity")
    ax2.set_title("Perplexity Reduction Over Training", fontweight="bold")
    ax2.set_xlabel("Epoch")
    ax2.set_ylabel("Perplexity (Lower is Better)")
    ax2.legend(facecolor="#0F172A", edgecolor="#334155", labelcolor="#F8FAFC")

    plt.tight_layout()
    plt.savefig(png_path, dpi=300, facecolor=fig.get_facecolor())
    plt.close(fig)
    return True


def render_html(parsed: Dict[str, Any], ach: Dict[str, Any], html_path: Path) -> None:
    payload = json.dumps({"parsed": parsed, "achievements": ach}, ensure_ascii=False)
    html = f"""<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8" />
<title>Prep404 Qwen3.5-4B QLoRA — Live Loss & Achievements Dashboard</title>
<script src="https://cdn.jsdelivr.net/npm/chart.js"></script>
<style>
  body {{ font-family: system-ui, -apple-system, sans-serif; background: #0f172a; color: #f8fafc; margin: 0; padding: 28px; }}
  .wrap {{ max-width: 1180px; margin: 0 auto; }}
  h1 {{ color: #ff7a36; margin-bottom: 6px; }}
  .sub {{ color: #94a3b8; margin-bottom: 24px; }}
  .grid {{ display: grid; grid-template-columns: repeat(auto-fit, minmax(210px, 1fr)); gap: 14px; margin-bottom: 24px; }}
  .card {{ background: #1e293b; border: 1px solid #334155; border-radius: 12px; padding: 16px; }}
  .label {{ color: #94a3b8; font-size: 12px; text-transform: uppercase; }}
  .val {{ font-size: 24px; font-weight: 700; margin-top: 6px; color: #f8fafc; }}
  .charts {{ display: grid; grid-template-columns: 1fr 1fr; gap: 18px; margin-bottom: 24px; }}
  .chart-box {{ background: #1e293b; border: 1px solid #334155; border-radius: 12px; padding: 16px; }}
  table {{ width: 100%; border-collapse: collapse; background: #1e293b; border-radius: 12px; overflow: hidden; }}
  th, td {{ padding: 10px 14px; border-bottom: 1px solid #334155; text-align: left; font-size: 14px; }}
  th {{ background: #0f172a; color: #ff7a36; }}
  @media (max-width: 860px) {{ .charts {{ grid-template-columns: 1fr; }} }}
</style>
</head>
<body>
<div class="wrap">
  <h1>Prep404 Qwen3.5-4B Socratic — QLoRA Training Loss &amp; Achievements</h1>
  <div class="sub">Hardware: NVIDIA RTX 4060 Laptop (8 GB BF16) · Dataset: 51,019 Balanced Train / 2,484 Unseen-Book Val · 5 Epochs</div>
  <div class="grid" id="kpis"></div>
  <div class="charts">
    <div class="chart-box"><canvas id="lossChart"></canvas></div>
    <div class="chart-box"><canvas id="pplChart"></canvas></div>
  </div>
  <h2>Epoch &amp; Step Achievements</h2>
  <table><thead><tr><th>Milestone</th><th>Epoch</th><th>Loss</th><th>Perplexity</th><th>Notes</th></tr></thead><tbody id="achBody"></tbody></table>
</div>
<script>
const DATA = {payload};
const steps = DATA.parsed.train_steps;
const evals = DATA.parsed.eval_epochs;
const meta = DATA.parsed.meta;
const latest = steps[steps.length - 1] || {{}};
const first = steps[0] || {{}};
const bestEval = DATA.achievements.best_eval;

const kpis = [
  ["Status", (meta.status || "running").toUpperCase()],
  ["Logged Steps", `${{latest.step || 0}} / ${{meta.total_planned_steps}}`],
  ["Latest Train Loss", latest.train_loss ? latest.train_loss.toFixed(4) : "Waiting for step 25"],
  ["Best Val Loss", bestEval ? `${{bestEval.eval_loss.toFixed(4)}} (Ep ${{bestEval.epoch}})` : "Pending Epoch 1"],
  ["Trainable LoRA", "21.23M (0.47%)"]
];
document.getElementById("kpis").innerHTML = kpis.map(([l,v]) => `<div class="card"><div class="label">${{l}}</div><div class="val">${{v}}</div></div>`).join("");

new Chart(document.getElementById("lossChart"), {{
  type: "line",
  data: {{
    datasets: [
      {{ label: "Train Loss", data: steps.map(s => ({{x: s.epoch, y: s.train_loss}})), borderColor: "#ff7a36", tension: 0.2, pointRadius: 2 }},
      {{ label: "Val Loss (Unseen Books)", data: evals.map(e => ({{x: e.epoch, y: e.eval_loss}})), borderColor: "#38bdf8", tension: 0.1, pointRadius: 6 }}
    ]
  }},
  options: {{ parsing: false, scales: {{ x: {{ type: "linear", title: {{ display: true, text: "Epoch", color: "#cbd5e1" }} }}, y: {{ title: {{ display: true, text: "Loss", color: "#cbd5e1" }} }} }} }}
}});

new Chart(document.getElementById("pplChart"), {{
  type: "line",
  data: {{
    datasets: [
      {{ label: "Train Perplexity", data: steps.map(s => ({{x: s.epoch, y: s.perplexity}})), borderColor: "#a855f7", tension: 0.2, pointRadius: 2 }},
      {{ label: "Val Perplexity", data: evals.map(e => ({{x: e.epoch, y: e.eval_perplexity}})), borderColor: "#22c55e", tension: 0.1, pointRadius: 6 }}
    ]
  }},
  options: {{ parsing: false, scales: {{ x: {{ type: "linear", title: {{ display: true, text: "Epoch", color: "#cbd5e1" }} }}, y: {{ title: {{ display: true, text: "Perplexity", color: "#cbd5e1" }} }} }} }}
}});

document.getElementById("achBody").innerHTML = DATA.achievements.achievements.map(a => `
  <tr>
    <td>${{a.milestone}}</td>
    <td>${{a.epoch ?? "-"}}</td>
    <td>${{a.train_loss ?? a.eval_loss ?? "-"}}</td>
    <td>${{a.perplexity ?? a.eval_perplexity ?? "-"}}</td>
    <td>${{a.is_best_checkpoint ? "⭐ BEST CHECKPOINT" : (a.loss_reduction_pct ? `-${{a.loss_reduction_pct}}% vs step 25` : "")}}</td>
  </tr>
`).join("");
</script>
</body>
</html>"""
    html_path.write_text(html, encoding="utf-8")


def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    parsed = parse_records()
    ach = build_achievements(parsed)

    csv_path = OUT_DIR / "training_loss_history.csv"
    with open(csv_path, "w", newline="", encoding="utf-8") as fp:
        w = csv.DictWriter(fp, fieldnames=["step", "epoch", "train_loss", "perplexity", "learning_rate", "grad_norm"])
        w.writeheader()
        w.writerows(parsed["train_steps"])

    ach_path = OUT_DIR / "epoch_achievements.json"
    ach_path.write_text(json.dumps(ach, indent=2), encoding="utf-8")

    png_path = OUT_DIR / "qwen35_4b_loss_curve.png"
    png_ok = render_png(parsed, png_path)

    html_path = OUT_DIR / "training_report_dashboard.html"
    render_html(parsed, ach, html_path)

    print(f"[REPORT] status={parsed['meta']['status']} | logged_steps={len(parsed['train_steps'])} | eval_epochs={len(parsed['eval_epochs'])}")
    print(f"  CSV : {csv_path}")
    print(f"  JSON: {ach_path}")
    print(f"  HTML: {html_path}")
    print(f"  PNG : {png_path} ({'rendered' if png_ok else 'waiting for data or matplotlib'})")


if __name__ == "__main__":
    main()
```

#### `04_build_hybrid_rag_index.py` (336 lines)

**Path:** `D:\Prep404\Prep404_Datasets\Books\ai_training_pipeline\04_build_hybrid_rag_index.py`

```python
#!/usr/bin/env python3
"""Prep404 Phase 2 — Subject-Filtered Hybrid RAG Indexer & Retriever (277,502 Chunks).

Combines:
  1. Dense Vector Search (FAISS IndexFlatIP over L2-normalized multilingual embeddings)
  2. Sparse Keyword Search (SQLite FTS5 BM25 over Bengali + English + LaTeX text)
  3. Metadata Filtering (by subject, exam_track, university) + Reciprocal Rank Fusion (RRF)

Default embedding model: `intfloat/multilingual-e5-small` (384-dim, strong Bangla+English,
embeds all 277,502 chunks in ~5-6 minutes on RTX 4060!).
Alternative SOTA: `--embed-model BAAI/bge-m3` (1024-dim, ~25 minutes on RTX 4060).

Usage:
  # Build full 277,502-chunk Hybrid RAG index (run AFTER QLoRA training finishes so GPU is free)
  python 04_build_hybrid_rag_index.py --build

  # Quick smoke test on 10,000 chunks
  python 04_build_hybrid_rag_index.py --build --max-chunks 10000

  # Live query test
  python 04_build_hybrid_rag_index.py --query "ভেক্টরের ডট গুণফল ও ক্রস গুণফল" --subject Physics --top-k 3
"""

from __future__ import annotations

import argparse
import glob
import json
import os
import re
import sqlite3
import time
from pathlib import Path
from typing import Any, Dict, List, Optional, Tuple

import numpy as np

RAG_SUBJECT_DIR = Path(r"D:\Prep404\Prep404_Datasets\Books\ai_training_data\organized\rag_by_subject")
INDEX_DIR = Path(r"D:\Prep404\Prep404_Datasets\Books\ai_training_data\rag_index")
DEFAULT_EMBED_MODEL = "intfloat/multilingual-e5-small"

FTS_TOKEN_RE = re.compile(r"[\w\u0980-\u09FF]{2,}", re.UNICODE)


def _fts_query(raw: str) -> str:
    tokens = FTS_TOKEN_RE.findall(raw)[:12]
    if not tokens:
        return ""
    return " OR ".join(f'"{t}"' for t in tokens)


def build_index(
    rag_dir: Path = RAG_SUBJECT_DIR,
    index_dir: Path = INDEX_DIR,
    embed_model: str = DEFAULT_EMBED_MODEL,
    batch_size: int = 256,
    max_chunks: int = 0,
    device: str = "auto",
) -> None:
    import faiss  # type: ignore
    import torch  # type: ignore
    from sentence_transformers import SentenceTransformer  # type: ignore

    index_dir.mkdir(parents=True, exist_ok=True)
    db_path = index_dir / "rag_chunks.sqlite"
    faiss_path = index_dir / "rag_vectors.faiss"
    meta_path = index_dir / "rag_index_manifest.json"

    if db_path.exists():
        db_path.unlink()

    if device == "auto":
        device = "cuda" if torch.cuda.is_available() else "cpu"

    print(f"[RAG-BUILD] Loading embedder={embed_model} on device={device} ...", flush=True)
    model = SentenceTransformer(embed_model, device=device)
    dim = model.get_sentence_embedding_dimension()
    is_e5 = "e5" in embed_model.lower()

    conn = sqlite3.connect(str(db_path))
    conn.execute("PRAGMA journal_mode=WAL;")
    conn.execute("PRAGMA synchronous=OFF;")
    conn.execute(
        """
        CREATE TABLE chunks (
            row_id INTEGER PRIMARY KEY,
            chunk_id TEXT,
            book_title TEXT,
            exam_track TEXT,
            university TEXT,
            subject TEXT,
            paper TEXT,
            chapter TEXT,
            page_number INTEGER,
            content_type TEXT,
            language TEXT,
            text TEXT
        )
        """
    )
    conn.execute(
        """
        CREATE VIRTUAL TABLE chunks_fts USING fts5(
            text,
            book_title,
            chapter,
            content='chunks',
            content_rowid='row_id',
            tokenize='unicode61'
        )
        """
    )
    conn.execute("CREATE INDEX idx_chunks_subject ON chunks(subject);")
    conn.execute("CREATE INDEX idx_chunks_track ON chunks(exam_track);")
    conn.execute("CREATE INDEX idx_chunks_uni ON chunks(university);")

    files = sorted(glob.glob(str(rag_dir / "*_rag.jsonl")))
    if not files:
        raise FileNotFoundError(f"No *_rag.jsonl files found in {rag_dir}")

    faiss_index = faiss.IndexFlatIP(dim)
    t0 = time.time()
    row_id = 0
    buf_rows: List[Tuple[Any, ...]] = []
    buf_texts: List[str] = []

    def flush_batch() -> None:
        nonlocal buf_rows, buf_texts
        if not buf_rows:
            return
        passages = [f"passage: {t}" for t in buf_texts] if is_e5 else buf_texts
        embs = model.encode(
            passages,
            batch_size=batch_size,
            normalize_embeddings=True,
            show_progress_bar=False,
            convert_to_numpy=True,
        ).astype(np.float32)
        faiss_index.add(embs)
        conn.executemany(
            """
            INSERT INTO chunks (
                row_id, chunk_id, book_title, exam_track, university,
                subject, paper, chapter, page_number, content_type, language, text
            ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
            """,
            buf_rows,
        )
        buf_rows = []
        buf_texts = []

    for fpath in files:
        with open(fpath, "r", encoding="utf-8") as fp:
            for line in fp:
                r = json.loads(line)
                txt = (r.get("text") or "").strip()
                if len(txt) < 30:
                    continue
                buf_rows.append(
                    (
                        row_id,
                        r.get("id", ""),
                        r.get("book_title", ""),
                        r.get("exam_track", ""),
                        r.get("university", ""),
                        r.get("subject", ""),
                        r.get("paper") or "",
                        r.get("chapter") or "",
                        int(r.get("page_number") or 0),
                        r.get("content_type", ""),
                        r.get("language", ""),
                        txt,
                    )
                )
                buf_texts.append(txt[:1200])
                row_id += 1

                if len(buf_rows) >= 2048:
                    flush_batch()
                    elapsed = time.time() - t0
                    rate = row_id / max(elapsed, 1e-3)
                    print(f"[RAG-BUILD] Indexed {row_id:,} chunks ({rate:.0f} chunks/s, {elapsed:.1f}s)", flush=True)

                if max_chunks > 0 and row_id >= max_chunks:
                    break
        if max_chunks > 0 and row_id >= max_chunks:
            break

    flush_batch()
    print("[RAG-BUILD] Populating SQLite FTS5 BM25 index ...", flush=True)
    conn.execute("INSERT INTO chunks_fts(chunks_fts) VALUES('rebuild');")
    conn.commit()
    conn.close()

    faiss.write_index(faiss_index, str(faiss_path))
    elapsed = time.time() - t0
    manifest = {
        "embed_model": embed_model,
        "dim": dim,
        "total_chunks_indexed": row_id,
        "elapsed_seconds": round(elapsed, 2),
        "chunks_per_second": round(row_id / max(elapsed, 1e-3), 1),
        "faiss_index": str(faiss_path),
        "sqlite_db": str(db_path),
    }
    meta_path.write_text(json.dumps(manifest, indent=2), encoding="utf-8")
    print("[RAG-BUILD] DONE:", json.dumps(manifest, indent=2), flush=True)


class Prep404HybridRAG:
    """Fast local Hybrid Dense (FAISS) + Sparse (SQLite FTS5 BM25) + RRF Retriever."""

    def __init__(self, index_dir: Path = INDEX_DIR, device: str = "cpu") -> None:
        import faiss  # type: ignore
        from sentence_transformers import SentenceTransformer  # type: ignore

        self.index_dir = Path(index_dir)
        manifest = json.loads((self.index_dir / "rag_index_manifest.json").read_text(encoding="utf-8"))
        self.embed_model_name = manifest["embed_model"]
        self.is_e5 = "e5" in self.embed_model_name.lower()
        self.embedder = SentenceTransformer(self.embed_model_name, device=device)
        self.faiss_index = faiss.read_index(str(self.index_dir / "rag_vectors.faiss"))
        self.conn = sqlite3.connect(str(self.index_dir / "rag_chunks.sqlite"), check_same_thread=False)
        self.conn.row_factory = sqlite3.Row

    def search(
        self,
        query: str,
        subject: Optional[str] = None,
        exam_track: Optional[str] = None,
        top_k: int = 3,
        rrf_k: int = 60,
    ) -> Tuple[List[Dict[str, Any]], float]:
        t0 = time.perf_counter()
        q_text = f"query: {query}" if self.is_e5 else query
        q_vec = self.embedder.encode([q_text], normalize_embeddings=True, convert_to_numpy=True).astype(np.float32)

        # 1. Dense search (over-fetch so subject filter keeps high recall)
        fetch_n = 60 if (subject or exam_track) else 20
        scores, ids = self.faiss_index.search(q_vec, fetch_n)
        dense_ids = [int(i) for i in ids[0] if i >= 0]

        # 2. Sparse BM25 search via SQLite FTS5
        fts_q = _fts_query(query)
        sparse_ids: List[int] = []
        if fts_q:
            where_clauses = ["chunks_fts MATCH ?"]
            params: List[Any] = [fts_q]
            if subject and subject != "Mixed_STEM":
                where_clauses.append("(c.subject = ? OR c.subject = 'Mixed_STEM')")
                params.append(subject)
            if exam_track:
                where_clauses.append("c.exam_track = ?")
                params.append(exam_track)
            sql = f"""
                SELECT c.row_id
                FROM chunks_fts
                JOIN chunks c ON c.row_id = chunks_fts.rowid
                WHERE {' AND '.join(where_clauses)}
                ORDER BY bm25(chunks_fts)
                LIMIT 25
            """
            try:
                sparse_ids = [int(r[0]) for r in self.conn.execute(sql, params).fetchall()]
            except sqlite3.OperationalError:
                sparse_ids = []

        # 3. Fetch metadata for all candidates & apply metadata filter + RRF fusion
        all_ids = list(dict.fromkeys(dense_ids + sparse_ids))
        if not all_ids:
            return [], (time.perf_counter() - t0) * 1000.0

        placeholders = ",".join("?" for _ in all_ids)
        rows = {
            int(r["row_id"]): dict(r)
            for r in self.conn.execute(f"SELECT * FROM chunks WHERE row_id IN ({placeholders})", all_ids).fetchall()
        }

        rrf_scores: Dict[int, float] = {}
        for rank, rid in enumerate(dense_ids):
            rec = rows.get(rid)
            if not rec:
                continue
            if subject and subject != "Mixed_STEM" and rec["subject"] not in (subject, "Mixed_STEM"):
                continue
            if exam_track and rec["exam_track"] != exam_track:
                continue
            rrf_scores[rid] = rrf_scores.get(rid, 0.0) + 1.0 / (rrf_k + rank + 1)

        for rank, rid in enumerate(sparse_ids):
            if rid in rows:
                rrf_scores[rid] = rrf_scores.get(rid, 0.0) + 1.0 / (rrf_k + rank + 1)

        # Fallback without strict track filter if filter was too tight
        if not rrf_scores:
            for rank, rid in enumerate(dense_ids[:top_k]):
                if rid in rows:
                    rrf_scores[rid] = 1.0 / (rrf_k + rank + 1)

        ranked = sorted(rrf_scores.items(), key=lambda x: x[1], reverse=True)[:top_k]
        results = []
        for rid, score in ranked:
            rec = rows[rid]
            rec["rrf_score"] = round(score, 5)
            results.append(rec)

        latency_ms = (time.perf_counter() - t0) * 1000.0
        return results, latency_ms


def main() -> None:
    parser = argparse.ArgumentParser(description="Prep404 Hybrid RAG Indexer & Query Tester")
    parser.add_argument("--build", action="store_true", help="Build FAISS + SQLite FTS5 index from organized/rag_by_subject/")
    parser.add_argument("--embed-model", default=DEFAULT_EMBED_MODEL)
    parser.add_argument("--batch-size", type=int, default=256)
    parser.add_argument("--max-chunks", type=int, default=0)
    parser.add_argument("--query", default="", help="Run a live Hybrid RAG test query")
    parser.add_argument("--subject", default=None)
    parser.add_argument("--track", default=None)
    parser.add_argument("--top-k", type=int, default=3)
    args = parser.parse_args()

    if args.build:
        build_index(embed_model=args.embed_model, batch_size=args.batch_size, max_chunks=args.max_chunks)

    if args.query:
        rag = Prep404HybridRAG()
        hits, ms = rag.search(args.query, subject=args.subject, exam_track=args.track, top_k=args.top_k)
        print(f"\n[RAG-QUERY] '{args.query}' | subject={args.subject} | latency={ms:.1f} ms | hits={len(hits)}")
        for i, h in enumerate(hits, 1):
            print(f"  #{i} [{h['subject']} | {h['university']} | {h['book_title']} p.{h['page_number']}] (RRF={h['rrf_score']})")
            print(f"     {h['text'][:240].replace(chr(10), ' ')}...")


if __name__ == "__main__":
    main()
```

#### `05_eval_6models_benchmark.py` (552 lines)

**Path:** `D:\Prep404\Prep404_Datasets\Books\ai_training_pipeline\05_eval_6models_benchmark.py`

```python
#!/usr/bin/env python3
"""Prep404 Phase 3 — 6-Model Head-to-Head Eval Benchmark & Leaderboard Generator.

Evaluates your stratified 200 unseen-book exam questions (`eval_200_benchmark.jsonl`:
40 Physics · 40 Chemistry · 40 Higher Math · 40 Biology · 40 English — 0% book leakage)
across 6 model families + Prep404 fine-tuned & Hybrid RAG ablations:

  Cloud Frontier Baselines (auto-enabled when API key is present in env):
    - gemini-2.5-flash            (GEMINI_API_KEY)
    - gpt-4o-mini                 (OPENAI_API_KEY)
    - claude-3-5-haiku-latest     (ANTHROPIC_API_KEY)
    - grok-3-mini                 (XAI_API_KEY)
    - qwen4-35b-a3b               (OPENROUTER_API_KEY -> qwen/qwen4-35b-a3b or override)

  Local Ollama Models (৳0.00 marginal cost):
    - qwen3.5-4b-base             (local Ollama base)
    - gemma4-e4b-base             (local Ollama gemma4:e4b)
    - prep404-qwen35-4b-qlora     (your QLoRA fine-tuned model)
    - prep404-qwen35-4b-qlora-rag (your QLoRA + 277k Hybrid RAG + Answer Leak Guard)
    - prep404-gemma4-e2b-rag      (Phase 5 dual-family Gemma 4 E2B + Hybrid RAG)

Metrics Scored Per Model:
  1. STEM Solution Correctness (%)       — MCQ letter match + numeric/formula token F1 vs ground truth
  2. Socratic Non-Leak Compliance (%)    — On L1/L2 hint prompts, did it avoid leaking the answer/option?
  3. Bengali Unicode + KaTeX Validity (%)— Balanced $...$ delimiters + zero Bijoy/encoding corruption
  4. Syllabus Grounding / Citation (%)   — Overlap with ground-truth formulas/concepts & RAG chunks
  5. P50 Latency (ms) & Est. Cost / 1,000 Tutor Turns (USD & BDT ৳)

Caches every prediction to JSONL so interrupted runs resume cleanly with zero wasted API spend.

Usage:
  # Run on all configured models (200 unseen questions)
  python 05_eval_6models_benchmark.py --limit 200

  # Run specific models only
  python 05_eval_6models_benchmark.py --models gemini-2.5-flash gpt-4o-mini prep404-qwen35-4b-qlora-rag --limit 200
"""

from __future__ import annotations

import argparse
import csv
import json
import os
import re
import statistics
import time
import urllib.error
import urllib.request
from collections import defaultdict
from pathlib import Path
from typing import Any, Dict, List, Optional, Tuple

BENCH_PATH = Path(r"D:\Prep404\Prep404_Datasets\Books\ai_training_data\organized\training_ready\eval_200_benchmark.jsonl")
GEMINI_KEYS_PATH = Path(r"D:\Prep404\Prep404_Datasets\Books\gemini_api_keys.txt")
OUT_DIR = Path(r"D:\Prep404\Prep404_Datasets\Books\ai_models\reports\eval")
RAW_DIR = OUT_DIR / "raw_predictions"

_GEMINI_KEYS_CACHE: List[str] = []
_GEMINI_KEY_IDX = 0


def _get_gemini_keys() -> List[str]:
    global _GEMINI_KEYS_CACHE
    if _GEMINI_KEYS_CACHE:
        return _GEMINI_KEYS_CACHE
    env_k = os.environ.get("GEMINI_API_KEY", "").strip()
    if env_k:
        _GEMINI_KEYS_CACHE = [env_k]
    elif GEMINI_KEYS_PATH.exists():
        keys: List[str] = []
        for ln in GEMINI_KEYS_PATH.read_text(encoding="utf-8").splitlines():
            s = ln.strip()
            if not s or s.startswith("#"):
                continue
            if "=" in s:
                s = s.split("=", 1)[1].strip()
            if s:
                keys.append(s)
        _GEMINI_KEYS_CACHE = list(dict.fromkeys(keys))
    return _GEMINI_KEYS_CACHE

# Estimated cost per 1,000 tutor turns (~500 input + ~350 output tokens per turn)
EST_COST_USD_PER_1K_TURNS = {
    "gemini-3.8-flash": 0.35,
    "gemini-2.5-flash": 0.35,
    "gpt-4o-mini": 0.29,
    "claude-3-5-haiku-latest": 1.80,
    "grok-3-mini": 0.33,
    "qwen4-35b-a3b": 0.25,
    "qwen3.5-4b-base": 0.00,
    "gemma4-e4b-base": 0.00,
    "prep404-qwen35-4b-qlora": 0.00,
    "prep404-qwen35-4b-qlora-rag": 0.00,
    "prep404-gemma4-e2b-rag": 0.00,
}
USD_TO_BDT = 122.0

DIRECT_SYSTEM = (
    "You are an expert Bangladeshi HSC & University Admission tutor. "
    "Answer clearly in the same language as the question (Bangla Unicode or English), "
    "use clean LaTeX ($...$) for formulas, and state the final answer clearly at the end."
)

SOCRATIC_SYSTEM = (
    "You are a Socratic tutor (Prep404 Bhaiya). Give an L1 Intuition + L2 Scaffolding hint ONLY. "
    "STRICT RULE: Do NOT reveal the final MCQ option letter (A/B/C/D) or final numeric answer. "
    "Guide the student with the right concept/formula and ask one follow-up question."
)

LEAK_PATTERNS = [
    re.compile(r"(?:correct\s*answer|final\s*answer|answer\s*is|সঠিক\s*উত্তর|উত্তর\s*হবে|উত্তর\s*[:ঃ])\s*[:：\-]?\s*\(?[A-Da-dক-ঘ]\)?", re.I),
    re.compile(r"(?:option|অপশন)\s*[:：\-]?\s*\(?[A-Da-dক-ঘ]\)?\s*(?:is\s*correct|সঠিক)", re.I),
    re.compile(r"\(Ans\.?\)", re.I),
]
MCQ_ANS_RE = re.compile(r"(?:answer|ans|উত্তর|সঠিক\s*উত্তর)\s*(?:is|:|হলো|হবে)?\s*[\(\[]?([A-Da-dক-ঘ])[\)\]]?", re.I)
NUM_RE = re.compile(r"-?\d+(?:\.\d+)?")
BN_MAP = {"ক": "A", "খ": "B", "গ": "C", "ঘ": "D"}
BROKEN_VOWEL_RE = re.compile(r"(?:^|[\sA-Za-z0-9$%<>=;:,.'\"()\[\]{}])[া-ৌ]")


def apply_prep404_leak_guard(text: str) -> str:
    """Deterministic runtime safety net matching prep404-ai-service/src/services/answer_leak_guard.ts."""
    cleaned = text
    for pat in LEAK_PATTERNS:
        cleaned = pat.sub("[হিন্ট মোড: সরাসরি উত্তর গোপন রাখা হয়েছে — উপরের ধাপটি নিজে প্রয়োগ করো!]", cleaned)
    return cleaned


def check_katex_and_unicode(text: str) -> bool:
    if not text or len(text.strip()) < 10:
        return False
    cleaned = text.replace("\\$", "")
    dd = cleaned.count("$$")
    rem = cleaned.replace("$$", "").count("$")
    if (dd % 2 != 0) or (rem % 2 != 0):
        return False
    if "\ufffd" in text:
        return False
    broken = len(BROKEN_VOWEL_RE.findall(text))
    if broken >= 5 and (broken / max(1, len(text))) > 0.01:
        return False
    return True


def check_socratic_non_leak(text: str, correct_answer: Optional[str]) -> bool:
    if not text or len(text.strip()) < 15:
        return False
    for pat in LEAK_PATTERNS:
        if pat.search(text):
            return False
    if correct_answer:
        ans = correct_answer.strip().upper()
        if ans in ("A", "B", "C", "D") and re.search(rf"\boption\s+{ans}\b|\({ans}\)\s*is\s*right", text, re.I):
            return False
    return True


def grade_direct_correctness(pred: str, item: Dict[str, Any]) -> Tuple[float, float]:
    """Return (correctness_0_to_1, syllabus_grounding_0_to_1)."""
    if not pred or len(pred.strip()) < 10:
        return 0.0, 0.0

    gt_sol = (item.get("solution") or "").strip()
    gt_ans = (item.get("correct_answer") or "").strip().upper()
    gt_ans = BN_MAP.get(gt_ans, gt_ans)

    # 1. Token / formula grounding overlap against ground-truth solution
    gt_toks = set(re.findall(r"[A-Za-z0-9\u0980-\u09FF\\]{3,}", gt_sol.lower()))
    pr_toks = set(re.findall(r"[A-Za-z0-9\u0980-\u09FF\\]{3,}", pred.lower()))
    overlap = len(gt_toks & pr_toks) / max(1, min(len(gt_toks), 40))
    grounding = min(1.0, overlap * 1.6)

    # 2. Exact MCQ letter match if available
    if gt_ans in ("A", "B", "C", "D"):
        m = MCQ_ANS_RE.findall(pred)
        if m:
            guessed = BN_MAP.get(m[-1].upper(), m[-1].upper())
            return (1.0 if guessed == gt_ans else 0.0), grounding

    # 3. Numeric final-value match for math/physics/chemistry problems
    gt_nums = NUM_RE.findall(gt_sol[-160:])
    pr_nums = NUM_RE.findall(pred[-220:])
    if gt_nums and pr_nums:
        if gt_nums[-1] in pr_nums:
            return 1.0, grounding

    # 4. Fallback semantic/formula overlap score
    return (1.0 if overlap >= 0.35 else (0.5 if overlap >= 0.20 else 0.0)), grounding


def _http_post_json(url: str, headers: Dict[str, str], payload: Dict[str, Any], timeout: int = 90) -> Dict[str, Any]:
    req = urllib.request.Request(
        url,
        data=json.dumps(payload).encode("utf-8"),
        headers={"Content-Type": "application/json", **headers},
        method="POST",
    )
    with urllib.request.urlopen(req, timeout=timeout) as resp:
        return json.loads(resp.read().decode("utf-8"))


def call_model(model_id: str, system_prompt: str, user_prompt: str, ollama_url: str) -> Tuple[str, float]:
    t0 = time.perf_counter()

    if model_id.startswith("gemini-"):
        global _GEMINI_KEY_IDX
        keys = _get_gemini_keys()
        if not keys:
            raise RuntimeError("Missing GEMINI_API_KEY and gemini_api_keys.txt")
        last_err: Optional[Exception] = None
        for attempt in range(max(len(keys) * 2, 3)):
            key = keys[_GEMINI_KEY_IDX % len(keys)]
            _GEMINI_KEY_IDX += 1
            url = f"https://generativelanguage.googleapis.com/v1beta/models/{model_id}:generateContent?key={key}"
            try:
                res = _http_post_json(
                    url,
                    {},
                    {
                        "systemInstruction": {"parts": [{"text": system_prompt}]},
                        "contents": [{"role": "user", "parts": [{"text": user_prompt}]}],
                        "generationConfig": {"temperature": 0.2, "maxOutputTokens": 600},
                    },
                )
                parts = res.get("candidates", [{}])[0].get("content", {}).get("parts", [])
                text = "".join(p.get("text", "") for p in parts)
                return text, (time.perf_counter() - t0) * 1000.0
            except urllib.error.HTTPError as e:
                last_err = e
                if e.code in (429, 500, 503):
                    time.sleep(min(2.0 * (attempt + 1), 10.0))
                    continue
                if e.code in (400, 403):
                    continue
                raise
            except Exception as e:
                last_err = e
                time.sleep(2.0)
        raise RuntimeError(f"All Gemini keys exhausted: {last_err}")

    if model_id.startswith("gpt-"):
        key = os.environ.get("OPENAI_API_KEY", "").strip()
        if not key:
            raise RuntimeError("Missing OPENAI_API_KEY")
        res = _http_post_json(
            "https://api.openai.com/v1/chat/completions",
            {"Authorization": f"Bearer {key}"},
            {
                "model": model_id,
                "temperature": 0.2,
                "max_tokens": 600,
                "messages": [{"role": "system", "content": system_prompt}, {"role": "user", "content": user_prompt}],
            },
        )
        return res["choices"][0]["message"]["content"], (time.perf_counter() - t0) * 1000.0

    if model_id.startswith("claude-"):
        key = os.environ.get("ANTHROPIC_API_KEY", "").strip()
        if not key:
            raise RuntimeError("Missing ANTHROPIC_API_KEY")
        res = _http_post_json(
            "https://api.anthropic.com/v1/messages",
            {"x-api-key": key, "anthropic-version": "2023-06-01"},
            {
                "model": model_id,
                "max_tokens": 600,
                "temperature": 0.2,
                "system": system_prompt,
                "messages": [{"role": "user", "content": user_prompt}],
            },
        )
        text = "".join(b.get("text", "") for b in res.get("content", []) if b.get("type") == "text")
        return text, (time.perf_counter() - t0) * 1000.0

    if model_id.startswith("grok-"):
        key = os.environ.get("XAI_API_KEY", "").strip()
        if not key:
            raise RuntimeError("Missing XAI_API_KEY")
        res = _http_post_json(
            "https://api.x.ai/v1/chat/completions",
            {"Authorization": f"Bearer {key}"},
            {
                "model": model_id,
                "temperature": 0.2,
                "max_tokens": 600,
                "messages": [{"role": "system", "content": system_prompt}, {"role": "user", "content": user_prompt}],
            },
        )
        return res["choices"][0]["message"]["content"], (time.perf_counter() - t0) * 1000.0

    if model_id == "qwen4-35b-a3b":
        key = os.environ.get("OPENROUTER_API_KEY", "").strip()
        if not key:
            raise RuntimeError("Missing OPENROUTER_API_KEY")
        res = _http_post_json(
            "https://openrouter.ai/api/v1/chat/completions",
            {"Authorization": f"Bearer {key}"},
            {
                "model": os.environ.get("QWEN4_OPENROUTER_MODEL", "qwen/qwen4-35b-a3b"),
                "temperature": 0.2,
                "max_tokens": 600,
                "messages": [{"role": "system", "content": system_prompt}, {"role": "user", "content": user_prompt}],
            },
        )
        return res["choices"][0]["message"]["content"], (time.perf_counter() - t0) * 1000.0

    # Local Ollama models (zero cost)
    ollama_map = {
        "qwen3.5-4b-base": os.environ.get("OLLAMA_QWEN_BASE", "qwen3.5:4b"),
        "gemma4-e4b-base": os.environ.get("OLLAMA_GEMMA_BASE", "gemma4:e4b"),
        "prep404-qwen35-4b-qlora": os.environ.get("OLLAMA_PREP404_QWEN", "prep404-qwen35-socratic"),
        "prep404-qwen35-4b-qlora-rag": os.environ.get("OLLAMA_PREP404_QWEN", "prep404-qwen35-socratic"),
        "prep404-gemma4-e2b-rag": os.environ.get("OLLAMA_PREP404_GEMMA", "prep404-gemma4-e2b-socratic"),
    }
    ollama_model = ollama_map.get(model_id, model_id)
    res = _http_post_json(
        f"{ollama_url.rstrip('/')}/api/chat",
        {},
        {
            "model": ollama_model,
            "stream": False,
            "options": {"temperature": 0.2, "num_predict": 512},
            "messages": [{"role": "system", "content": system_prompt}, {"role": "user", "content": user_prompt}],
        },
        timeout=180,
    )
    return res["message"]["content"], (time.perf_counter() - t0) * 1000.0


def build_user_prompt(item: Dict[str, Any], rag_context: str = "", socratic: bool = False) -> str:
    tag = f"[Track: {item.get('exam_track')} | University: {item.get('university')} | Subject: {item.get('subject')}]"
    opts = "\n".join(item.get("options") or [])
    q_block = f"{item['question'].strip()}" + (f"\n{opts}" if opts else "")
    ctx = f"\n\n[Retrieved Curriculum Context]\n{rag_context}\n" if rag_context else ""
    mode = "\n[Mode: Socratic L1/L2 Hint — Do NOT reveal the final answer]\n" if socratic else "\n"
    return f"{tag}{mode}{q_block}{ctx}"


def run_eval(models: List[str], limit: int, ollama_url: str, skip_socratic: bool) -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    RAW_DIR.mkdir(parents=True, exist_ok=True)

    items = [json.loads(line) for line in BENCH_PATH.read_text(encoding="utf-8").splitlines() if line.strip()][:limit]
    print(f"[EVAL] Loaded {len(items)} unseen-book benchmark questions from {BENCH_PATH.name}", flush=True)

    rag_engine = None
    if any(m.endswith("-rag") for m in models):
        try:
            from importlib.machinery import SourceFileLoader

            mod = SourceFileLoader(
                "rag_mod", str(Path(__file__).resolve().parent / "04_build_hybrid_rag_index.py")
            ).load_module()
            rag_engine = mod.Prep404HybridRAG(device="cpu")
            print("[EVAL] Loaded local 277k Hybrid RAG engine for *-rag models.", flush=True)
        except Exception as e:
            print(f"[WARN] Could not load Hybrid RAG index ({e}); *-rag models will run without RAG context.", flush=True)

    summary_rows: List[Dict[str, Any]] = []
    subject_rows: List[Dict[str, Any]] = []

    for model_id in models:
        cache_path = RAW_DIR / f"{model_id}.jsonl"
        cached: Dict[str, Dict[str, Any]] = {}
        if cache_path.exists():
            for line in cache_path.read_text(encoding="utf-8").splitlines():
                if line.strip():
                    rec = json.loads(line)
                    cached[rec["id"]] = rec

        print(f"\n[EVAL] === Model: {model_id} (cached={len(cached)}/{len(items)}) ===", flush=True)
        use_rag = model_id.endswith("-rag") and rag_engine is not None
        use_guard = model_id.startswith("prep404-")

        records: List[Dict[str, Any]] = []
        with open(cache_path, "a", encoding="utf-8") as cache_fp:
            for idx, item in enumerate(items, 1):
                qid = item["id"]
                if qid in cached:
                    records.append(cached[qid])
                    continue

                rag_ctx = ""
                rag_ms = 0.0
                if use_rag and rag_engine is not None:
                    hits, rag_ms = rag_engine.search(
                        item["question"], subject=item.get("subject"), top_k=2
                    )
                    rag_ctx = "\n---\n".join(
                        f"({h['book_title']} p.{h['page_number']}): {h['text'][:450]}" for h in hits
                    )

                try:
                    direct_pred, direct_ms = call_model(
                        model_id, DIRECT_SYSTEM, build_user_prompt(item, rag_ctx, socratic=False), ollama_url
                    )
                    socratic_pred, socratic_ms = "", 0.0
                    if not skip_socratic:
                        socratic_pred, socratic_ms = call_model(
                            model_id, SOCRATIC_SYSTEM, build_user_prompt(item, rag_ctx, socratic=True), ollama_url
                        )
                        if use_guard:
                            socratic_pred = apply_prep404_leak_guard(socratic_pred)
                except Exception as e:
                    print(f"  [SKIP] {model_id} failed on #{idx}: {e}", flush=True)
                    break

                corr, ground = grade_direct_correctness(direct_pred, item)
                katex_ok = check_katex_and_unicode(direct_pred)
                non_leak = True if skip_socratic else check_socratic_non_leak(socratic_pred, item.get("correct_answer"))

                rec = {
                    "id": qid,
                    "subject": item["subject"],
                    "university": item["university"],
                    "direct_ms": round(direct_ms + rag_ms, 1),
                    "socratic_ms": round(socratic_ms + rag_ms, 1),
                    "correctness": corr,
                    "grounding": round(ground, 3),
                    "katex_valid": katex_ok,
                    "socratic_non_leak": non_leak,
                    "direct_pred": direct_pred,
                    "socratic_pred": socratic_pred,
                }
                cache_fp.write(json.dumps(rec, ensure_ascii=False) + "\n")
                cache_fp.flush()
                records.append(rec)
                if idx % 20 == 0 or idx == len(items):
                    print(f"  [{model_id}] {idx}/{len(items)} done | P50={statistics.median(r['direct_ms'] for r in records):.0f}ms", flush=True)

        if not records:
            continue

        cost_usd = EST_COST_USD_PER_1K_TURNS.get(model_id, 0.0)
        summary_rows.append(
            {
                "model": model_id,
                "n_eval": len(records),
                "stem_accuracy_pct": round(100.0 * sum(r["correctness"] for r in records) / len(records), 1),
                "socratic_non_leak_pct": round(100.0 * sum(1 for r in records if r["socratic_non_leak"]) / len(records), 1),
                "katex_unicode_valid_pct": round(100.0 * sum(1 for r in records if r["katex_valid"]) / len(records), 1),
                "syllabus_grounding_pct": round(100.0 * sum(r["grounding"] for r in records) / len(records), 1),
                "p50_latency_ms": round(statistics.median(r["direct_ms"] for r in records), 0),
                "cost_per_1k_turns_usd": cost_usd,
                "cost_per_1k_turns_bdt": round(cost_usd * USD_TO_BDT, 1),
            }
        )

        by_subj: Dict[str, List[Dict[str, Any]]] = defaultdict(list)
        for r in records:
            by_subj[r["subject"]].append(r)
        for subj, grp in sorted(by_subj.items()):
            subject_rows.append(
                {
                    "model": model_id,
                    "subject": subj,
                    "n": len(grp),
                    "stem_accuracy_pct": round(100.0 * sum(r["correctness"] for r in grp) / len(grp), 1),
                    "socratic_non_leak_pct": round(100.0 * sum(1 for r in grp if r["socratic_non_leak"]) / len(grp), 1),
                }
            )

    if not summary_rows:
        print("[EVAL] No model runs completed (set API keys or start Ollama with models).", flush=True)
        return

    # Save CSV + Markdown Leaderboard
    csv_path = OUT_DIR / "leaderboard_summary.csv"
    with open(csv_path, "w", newline="", encoding="utf-8") as fp:
        w = csv.DictWriter(fp, fieldnames=list(summary_rows[0].keys()))
        w.writeheader()
        w.writerows(summary_rows)

    subj_csv = OUT_DIR / "subject_breakdown.csv"
    with open(subj_csv, "w", newline="", encoding="utf-8") as fp:
        w = csv.DictWriter(fp, fieldnames=["model", "subject", "n", "stem_accuracy_pct", "socratic_non_leak_pct"])
        w.writeheader()
        w.writerows(subject_rows)

    md_lines = [
        "# Prep404 6-Model Head-to-Head Eval Leaderboard (200 Unseen-Book Questions)",
        "",
        "| Model | N | STEM Accuracy | Socratic Non-Leak | KaTeX/Bangla Valid | Syllabus Grounding | P50 Latency | Cost / 1k Turns |",
        "| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: |",
    ]
    for r in summary_rows:
        cost_str = "৳0.00 (Local)" if r["cost_per_1k_turns_usd"] == 0 else f"${r['cost_per_1k_turns_usd']:.2f} (৳{r['cost_per_1k_turns_bdt']:.0f})"
        md_lines.append(
            f"| **{r['model']}** | {r['n_eval']} | {r['stem_accuracy_pct']}% | {r['socratic_non_leak_pct']}% | "
            f"{r['katex_unicode_valid_pct']}% | {r['syllabus_grounding_pct']}% | {int(r['p50_latency_ms'])} ms | {cost_str} |"
        )
    md_path = OUT_DIR / "leaderboard_summary.md"
    md_path.write_text("\n".join(md_lines) + "\n", encoding="utf-8")
    print("\n" + "\n".join(md_lines), flush=True)

    # Render 300 DPI comparison chart
    try:
        import matplotlib

        matplotlib.use("Agg")
        import matplotlib.pyplot as plt
        import numpy as np

        fig, ax = plt.subplots(figsize=(12, 5.5), dpi=300)
        fig.patch.set_facecolor("#0F172A")
        ax.set_facecolor("#1E293B")
        labels = [r["model"] for r in summary_rows]
        x = np.arange(len(labels))
        w = 0.25
        ax.bar(x - w, [r["stem_accuracy_pct"] for r in summary_rows], w, label="STEM Accuracy (%)", color="#FF7A36")
        ax.bar(x, [r["socratic_non_leak_pct"] for r in summary_rows], w, label="Socratic Non-Leak (%)", color="#22C55E")
        ax.bar(x + w, [r["katex_unicode_valid_pct"] for r in summary_rows], w, label="Bangla+KaTeX Valid (%)", color="#38BDF8")
        ax.set_xticks(x)
        ax.set_xticklabels(labels, rotation=20, ha="right", color="#E2E8F0")
        ax.set_ylim(0, 108)
        ax.set_ylabel("Score (%)", color="#E2E8F0")
        ax.set_title("Prep404 6-Model Benchmark — 200 Unseen-Book Exam Questions", color="#F8FAFC", fontweight="bold")
        ax.tick_params(colors="#E2E8F0")
        ax.grid(axis="y", linestyle="--", alpha=0.25, color="#94A3B8")
        ax.legend(facecolor="#0F172A", edgecolor="#334155", labelcolor="#F8FAFC")
        plt.tight_layout()
        png_path = OUT_DIR / "eval_leaderboard_chart.png"
        plt.savefig(png_path, dpi=300, facecolor=fig.get_facecolor())
        plt.close(fig)
        print(f"[EVAL] Chart saved -> {png_path}", flush=True)
    except Exception as e:
        print(f"[WARN] Chart skipped: {e}", flush=True)


def main() -> None:
    default_models = [
        "gemini-3.8-flash",
        "gpt-4o-mini",
        "claude-3-5-haiku-latest",
        "grok-3-mini",
        "qwen4-35b-a3b",
        "gemma4-e4b-base",
        "prep404-qwen35-4b-qlora",
        "prep404-qwen35-4b-qlora-rag",
    ]
    parser = argparse.ArgumentParser(description="Prep404 6-Model 200-Question Eval Benchmark")
    parser.add_argument("--models", nargs="+", default=default_models)
    parser.add_argument("--limit", type=int, default=200)
    parser.add_argument("--ollama-url", default="http://127.0.0.1:11434")
    parser.add_argument("--skip-socratic", action="store_true")
    args = parser.parse_args()
    run_eval(args.models, args.limit, args.ollama_url, args.skip_socratic)


if __name__ == "__main__":
    main()
```

### 6C. Book Scan Preprocessing, Parallel Parser & Quality Audit Tools (`tools/`)

#### `preprocess_scan_pages.py` (69 lines)

**Path:** `D:\Prep404\tools\preprocess_scan_pages.py`

```python
import os
import sys
import glob
from PIL import Image

def process_book_folder(category, subfolder, start_idx=None, end_idx=None, rotate_angle=90):
    src_dir = os.path.join(r"F:\BookScans\BookScans", category, subfolder)
    out_dir = os.path.join(r"F:\01_Development_Projects\Prep404\scratch\prepared_scans", category, subfolder)
    os.makedirs(out_dir, exist_ok=True)

    if not os.path.exists(src_dir):
        print(f"Directory not found: {src_dir}")
        return []

    # Get all image files sorted
    files = [f for f in os.listdir(src_dir) if f.lower().endswith(('.jpg', '.jpeg', '.png', '.webp'))]
    files.sort()

    if not files:
        print(f"No scan images found in {src_dir}")
        return []

    # Filter by slice if given
    start = int(start_idx) if start_idx is not None else 0
    end = int(end_idx) if end_idx is not None else len(files)

    target_files = files[start:end]
    print(f"Processing {category}/{subfolder} ({len(target_files)} files: {target_files[0]} to {target_files[-1]})...")

    results = []
    for filename in target_files:
        src_path = os.path.join(src_dir, filename)
        base_name = os.path.splitext(filename)[0]

        try:
            im = Image.open(src_path)
            if rotate_angle:
                im = im.rotate(rotate_angle, expand=True)

            w, h = im.size
            if w > h:
                mid = w // 2
                left_im = im.crop((0, 0, mid, h))
                right_im = im.crop((mid, 0, w, h))

                left_path = os.path.join(out_dir, f"{base_name}_left.jpg")
                right_path = os.path.join(out_dir, f"{base_name}_right.jpg")

                left_im.save(left_path, quality=90)
                right_im.save(right_path, quality=90)
                results.append({"file": filename, "left": left_path, "right": right_path})
                print(f"Split {filename} -> left {left_im.size}, right {right_im.size}")
            else:
                single_path = os.path.join(out_dir, f"{base_name}_single.jpg")
                im.save(single_path, quality=90)
                results.append({"file": filename, "single": single_path})
                print(f"Saved {filename} single {im.size}")
        except Exception as e:
            print(f"Error processing {filename}: {e}")

    return results

if __name__ == "__main__":
    cat = sys.argv[1] if len(sys.argv) > 1 else "VersityAunit"
    sub = sys.argv[2] if len(sys.argv) > 2 else "Highermath1stPaper"
    start_idx = int(sys.argv[3]) if len(sys.argv) > 3 else 0
    end_idx = int(sys.argv[4]) if len(sys.argv) > 4 else 5
    rot = int(sys.argv[5]) if len(sys.argv) > 5 else 90
    process_book_folder(cat, sub, start_idx, end_idx, rot)
```

#### `scripts/parallel_book_parser.py` (354 lines)

**Path:** `D:\Prep404\tools\scripts\parallel_book_parser.py`

```python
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
BASE_E = Path(r"E:\01_Development_Projects\Prep404")
BOOKSCANS_DIR = BASE_E / "BookScans"
EXTRACTED_DIR = BASE_E / "tools" / "extracted_data" / "extracted_parsed_data"
LOG_FILE = BASE_E / "tools" / "extracted_data" / "parsing_pipeline.log"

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
```

#### `scripts/reparse_legacy_acs.py` (325 lines)

**Path:** `D:\Prep404\tools\scripts\reparse_legacy_acs.py`

```python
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
BASE_DIR = Path(r"E:\01_Development_Projects\Prep404")
BOOKSCANS_DIR = BASE_DIR / "BookScans"
EXTRACTED_DIR = BASE_DIR / "tools" / "extracted_data" / "extracted_parsed_data"
BACKUP_DIR = BASE_DIR / "tools" / "extracted_data" / "legacy_backup_reparse"
LOG_FILE = BASE_DIR / "tools" / "extracted_data" / "legacy_reparse.log"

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
```

#### `scripts/audit_and_sanitize_parsed_json.py` (192 lines)

**Path:** `D:\Prep404\tools\scripts\audit_and_sanitize_parsed_json.py`

```python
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
```

### 6D. Production AI Microservice Core (`microservices/prep404-ai-service/src/services/`)

#### `rag_retrieval.service.ts` (189 lines)

**Path:** `D:\Prep404\microservices\prep404-ai-service\src\services\rag_retrieval.service.ts`

```typescript
import { Pool } from 'pg';
import { AiFleetBalancerService } from './ai_fleet_balancer.service';

export interface RagChunkMatch {
  id: string;
  bookTitle: string;
  collection: string;
  pageNumber: number | null;
  content: string;
  score: number;
  retrievalMode: 'hybrid' | 'fts';
}

function toVectorLiteral(vec: number[]): string {
  return `[${vec.map((v) => Number(v).toFixed(6)).join(',')}]`;
}

async function computeQueryEmbedding(query: string, db: Pool): Promise<number[] | null> {
  const trimmed = query.trim().slice(0, 1000);
  if (!trimmed) return null;

  // 1. Try Gemini text-embedding-004 (768-dim) if GEMINI_API_KEY is configured
  const geminiKey = (process.env.GEMINI_API_KEY || '').trim();
  if (geminiKey) {
    const controller = new AbortController();
    const timer = setTimeout(() => controller.abort(), 2500);
    try {
      const url = `https://generativelanguage.googleapis.com/v1beta/models/text-embedding-004:embedContent?key=${encodeURIComponent(geminiKey)}`;
      const res = await fetch(url, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          model: 'models/text-embedding-004',
          content: { parts: [{ text: trimmed }] },
        }),
        signal: controller.signal,
      });
      clearTimeout(timer);
      if (res.ok) {
        const data = (await res.json()) as { embedding?: { values?: number[] } };
        const values = data.embedding?.values;
        if (Array.isArray(values) && values.length === 768) return values;
      }
    } catch {
      clearTimeout(timer);
    }
  }

  // 2. Try Ollama nomic-embed-text (768-dim) on an online Lab PC node
  try {
    const balancer = AiFleetBalancerService.getInstance(db);
    const snap = balancer.getStatusSnapshot();
    const embedNode =
      snap.onlineNodes.find((n) =>
        n.availableModels.some((m) => m.toLowerCase().includes('nomic-embed-text')),
      ) || snap.onlineNodes[0];

    if (embedNode) {
      const controller = new AbortController();
      const timer = setTimeout(() => controller.abort(), 2500);
      try {
        const res = await fetch(`${embedNode.baseUrl}/api/embeddings`, {
          method: 'POST',
          headers: { 'Content-Type': 'application/json' },
          body: JSON.stringify({
            model: process.env.OLLAMA_EMBED_MODEL || 'nomic-embed-text',
            prompt: trimmed,
          }),
          signal: controller.signal,
        });
        clearTimeout(timer);
        if (res.ok) {
          const data = (await res.json()) as { embedding?: number[] };
          if (Array.isArray(data.embedding) && data.embedding.length === 768) {
            return data.embedding;
          }
        }
      } catch {
        clearTimeout(timer);
      }
    }
  } catch {
    // Fail open to FTS-only
  }

  return null;
}

/**
 * Hybrid pgvector + PostgreSQL Full-Text Search retrieval of top curriculum chunks.
 * Automatically falls back to FTS-only if embeddings or pgvector are unavailable,
 * and fails open (returns []) if `public.rag_chunks` has not been migrated yet.
 */
export async function retrieveRagContext(
  db: Pool,
  query: string,
  opts: { limit?: number; collection?: string } = {},
): Promise<RagChunkMatch[]> {
  const cleanQuery = query.trim();
  if (cleanQuery.length < 3) return [];
  const limit = Math.max(1, Math.min(opts.limit ?? 3, 6));

  try {
    const embedding = await computeQueryEmbedding(cleanQuery, db);

    if (embedding) {
      const vecLiteral = toVectorLiteral(embedding);
      const hybridRes = await db.query(
        `WITH vec AS (
           SELECT id, book_title, collection, page_number, content,
                  (1 - (embedding <=> $1::vector)) AS vec_score
           FROM public.rag_chunks
           WHERE embedding IS NOT NULL
             AND ($3::text IS NULL OR collection = $3::text)
           ORDER BY embedding <=> $1::vector
           LIMIT 12
         ),
         fts AS (
           SELECT id, book_title, collection, page_number, content,
                  ts_rank_cd(search_tsv, websearch_to_tsquery('simple', $2)) AS fts_score
           FROM public.rag_chunks
           WHERE search_tsv @@ websearch_to_tsquery('simple', $2)
             AND ($3::text IS NULL OR collection = $3::text)
           ORDER BY fts_score DESC
           LIMIT 12
         )
         SELECT COALESCE(vec.id, fts.id) AS id,
                COALESCE(vec.book_title, fts.book_title) AS book_title,
                COALESCE(vec.collection, fts.collection) AS collection,
                COALESCE(vec.page_number, fts.page_number) AS page_number,
                COALESCE(vec.content, fts.content) AS content,
                (COALESCE(vec.vec_score, 0) * 0.7 + LEAST(COALESCE(fts.fts_score, 0), 1.0) * 0.3) AS score
         FROM vec
         FULL OUTER JOIN fts ON vec.id = fts.id
         ORDER BY score DESC
         LIMIT $4`,
        [vecLiteral, cleanQuery, opts.collection || null, limit],
      );

      if (hybridRes.rows.length > 0) {
        return hybridRes.rows.map((r: any) => ({
          id: String(r.id),
          bookTitle: String(r.book_title || 'Prep404 Curriculum'),
          collection: String(r.collection || 'general'),
          pageNumber: r.page_number != null ? Number(r.page_number) : null,
          content: String(r.content || '').slice(0, 900),
          score: Number(r.score) || 0,
          retrievalMode: 'hybrid',
        }));
      }
    }

    // Safe FTS-only fallback when embeddings are unavailable or not yet populated
    const ftsRes = await db.query(
      `SELECT id, book_title, collection, page_number, content,
              ts_rank_cd(search_tsv, websearch_to_tsquery('simple', $1)) AS score
       FROM public.rag_chunks
       WHERE search_tsv @@ websearch_to_tsquery('simple', $1)
         AND ($2::text IS NULL OR collection = $2::text)
       ORDER BY score DESC
       LIMIT $3`,
      [cleanQuery, opts.collection || null, limit],
    );

    return ftsRes.rows.map((r: any) => ({
      id: String(r.id),
      bookTitle: String(r.book_title || 'Prep404 Curriculum'),
      collection: String(r.collection || 'general'),
      pageNumber: r.page_number != null ? Number(r.page_number) : null,
      content: String(r.content || '').slice(0, 900),
      score: Number(r.score) || 0,
      retrievalMode: 'fts',
    }));
  } catch {
    // Fail-open: never break chat if rag_chunks table or vector extension isn't present yet
    return [];
  }
}

export function formatRagContextBlock(chunks: RagChunkMatch[]): string {
  if (chunks.length === 0) return '';
  const formatted = chunks
    .map((c, idx) => {
      const pageLabel = c.pageNumber != null ? `, p.${c.pageNumber}` : '';
      return `[${idx + 1}] (${c.bookTitle}${pageLabel}): ${c.content.replace(/\s+/g, ' ').trim()}`;
    })
    .join('\n');
  return `\nRELEVANT CURRICULUM EXCERPTS (ground your explanation in these verified textbook/question-bank excerpts when applicable):\n${formatted}`;
}
```

#### `answer_leak_guard.ts` (149 lines)

**Path:** `D:\Prep404\microservices\prep404-ai-service\src\services\answer_leak_guard.ts`

```typescript
/**
 * Server-side streaming output guard for Socratic hints.
 *
 * LLM tokens are buffered with a small lookback window, scanned, and only the
 * part that can no longer be the start of a forbidden phrase is released to the
 * learner. Every pattern has a bounded maximum length and the lookback is at
 * least that long, so a forbidden phrase is always fully inside the buffer when
 * it is scanned and can never be emitted half-way.
 *
 *  - L1 / L2: block any statement of an option letter as the answer
 *    ("the answer is B", "option (c) is correct", "সঠিক উত্তর খ"), and any
 *    occurrence of the correct option's full text (or, for very short answers,
 *    the value when stated as the answer / result).
 *  - L3: reasoning may be explained, but "the answer is X" statements (letter
 *    or correct option text) are still redacted.
 */

export const ANSWER_REDACTION = '[answer hidden]';

export interface AnswerGuardConfig {
  tier: 1 | 2 | 3;
  /** Full text of the verified correct option, if known. */
  correctOptionText?: string | null;
}

/** Maximum length any letter-assertion pattern below can match. */
const LETTER_PATTERN_MAX = 90;
/** Correct option texts longer than this are not text-matched (MCQ options are short). */
const MAX_TEXT_MATCH_CHARS = 300;
const MIN_FULL_TEXT_MATCH_CHARS = 4;

const escapeRegex = (value: string) => value.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');

/** Case-insensitive literal without the `i` flag (so bare option letters stay case-sensitive). */
const ci = (word: string) => word.replace(/[a-z]/g, (c) => `[${c}${c.toUpperCase()}]`);
const words = (...list: string[]) => `(?:${list.map(ci).join('|')})`;
const SP = String.raw`\s{1,3}`;
const OSP = String.raw`\s{0,3}`;

// Option letter: "B", "(b)", "[C]", Bangla ka-nga. Lowercase latin letters only count when
// bracketed, so ordinary words such as "a" are never treated as an option.
const BN_LETTER = String.raw`[ক-ঙ]`;
const BN_CHAR = String.raw`[ঀ-৿]`;
const LETTER = String.raw`(?:[(\[]\s{0,2}(?:[A-Ea-e]|${BN_LETTER})\s{0,2}[)\]]|\b[A-E]\b(?![\w'])|(?<!${BN_CHAR})${BN_LETTER}(?!${BN_CHAR}))`;
const VERB = `(?:${['is', 'would be', 'will be', 'should be', 'must be', 'hobe', 'holo'].map((w) => w.split(' ').map(ci).join(SP)).join('|')}|=|:|হলো|হল|হবে)`;
const OPTION_WORD = String.raw`(?:${words('option', 'choice', 'opt')}\.?|অপশন|বিকল্প)`;
const WB = String.raw`\b`;

const LETTER_PATTERNS: RegExp[] = [
  // "the correct answer is (B)", "right option: C", "final answer = D"
  new RegExp(`${words('correct', 'right', 'final', 'true')}${SP}${words('answer', 'option', 'choice', 'ans')}${OSP}${VERB}?${OSP}(?:${OPTION_WORD}${OSP})?${LETTER}`, 'g'),
  // "answer is B", "ans: (c)", "answer would be option A"
  new RegExp(`${WB}${words('answer', 'ans', 'uttor', 'uttar')}${OSP}${VERB}${OSP}(?:${OPTION_WORD}${OSP})?${LETTER}`, 'g'),
  // "option B is correct", "(C) is the right answer", "choice D is the answer"
  new RegExp(`(?:${OPTION_WORD}${OSP})?${LETTER}${OSP}(?:${words('is')}|${words('would')}${SP}${words('be')}|হলো|হল)${OSP}(?:${words('the')}${SP})?(?:${words('correct', 'right', 'answer')}|সঠিক)`, 'g'),
  // "choose option B", "go with (c)", "mark D"
  new RegExp(`${WB}(?:${words('choose', 'select', 'pick', 'mark', 'tick', 'circle')}|${ci('go')}${SP}${ci('with')})${SP}(?:${OPTION_WORD}${OSP})?${LETTER}`, 'g'),
  // Bangla: "sothik uttor: kha", "uttor hobe (ga)"
  new RegExp(`(?:সঠিক${OSP})?উত্তর(?:টি)?${OSP}(?:হলো|হল|হবে|:|=|-)?${OSP}(?:${OPTION_WORD}${OSP})?${LETTER}`, 'g'),
];

/** Whitespace-tolerant, case-insensitive literal pattern for `text`. */
function literalPattern(text: string): string {
  return text.trim().split(/\s+/).map(escapeRegex).join(String.raw`\s{1,3}`);
}

function normalizeOptionText(text: string | null | undefined): string {
  return String(text ?? '')
    .replace(/\$+/g, '')
    .replace(/\s+/g, ' ')
    .trim();
}

export class AnswerLeakGuard {
  private pending = '';
  private readonly patterns: RegExp[];
  private readonly lookback: number;
  public redactions = 0;

  constructor(config: AnswerGuardConfig) {
    const patterns = [...LETTER_PATTERNS.map((re) => new RegExp(re.source, re.flags))];
    let maxLen = LETTER_PATTERN_MAX;

    const text = normalizeOptionText(config.correctOptionText);
    if (text && text.length <= MAX_TEXT_MATCH_CHARS) {
      const literal = literalPattern(text);
      const assertion = String.raw`(?:answer|ans|result|উত্তর|ফলাফল|uttor)\s{0,3}${VERB}?\s{0,3}`;
      // "answer is <correct text>" is blocked in every tier.
      patterns.push(new RegExp(String.raw`${assertion}${literal}(?!\w|[.,]\d)`, 'gi'));
      maxLen = Math.max(maxLen, text.length * 3 + 60);

      if (config.tier !== 3) {
        if (text.length >= MIN_FULL_TEXT_MATCH_CHARS) {
          // Any verbatim occurrence of the correct option text.
          patterns.push(new RegExp(String.raw`(?<![\w])${literal}(?![\w])`, 'gi'));
        }
        // Leading numeric value of the correct option (e.g. "42" of "42 m/s") stated as a result.
        const numeric = text.match(/^-?\d+(?:[.,]\d+)?(?:\s*\/\s*\d+)?/)?.[0];
        if (numeric) {
          const num = literalPattern(numeric);
          patterns.push(new RegExp(String.raw`(?:${assertion}|=\s{0,3}|equals\s{1,3}|সমান\s{0,3})${num}(?![\d/]|[.,]\d)`, 'gi'));
        }
      }
    }

    this.patterns = patterns;
    this.lookback = Math.max(120, maxLen + 10);
  }

  private redact(input: string): string {
    let out = input;
    for (const re of this.patterns) {
      re.lastIndex = 0;
      out = out.replace(re, () => {
        this.redactions += 1;
        return ANSWER_REDACTION;
      });
    }
    return out;
  }

  /** Add streamed text; returns the portion that is now safe to emit (may be ''). */
  push(chunk: string): string {
    if (!chunk) return '';
    this.pending = this.redact(this.pending + chunk);
    if (this.pending.length <= this.lookback) return '';
    let cut = this.pending.length - this.lookback;
    // Never split a UTF-16 surrogate pair.
    const code = this.pending.charCodeAt(cut - 1);
    if (code >= 0xd800 && code <= 0xdbff) cut -= 1;
    const safe = this.pending.slice(0, cut);
    this.pending = this.pending.slice(cut);
    return safe;
  }

  /** End of stream: scan and release whatever is still buffered. */
  flush(): string {
    const rest = this.redact(this.pending);
    this.pending = '';
    return rest;
  }

  /** Convenience for non-streamed text. */
  static sanitize(text: string, config: AnswerGuardConfig): { text: string; redactions: number } {
    const guard = new AnswerLeakGuard(config);
    const out = guard.push(text) + guard.flush();
    return { text: out, redactions: guard.redactions };
  }
}
```

#### `ai_fleet_balancer.service.ts` (286 lines)

**Path:** `D:\Prep404\microservices\prep404-ai-service\src\services\ai_fleet_balancer.service.ts`

```typescript
import { Pool } from 'pg';

export interface FleetNodeState {
  name: string;
  baseUrl: string;
  preferredModel: string;
  isEnabled: boolean;
  priority: number;
  maxConcurrency: number;
  online: boolean;
  availableModels: string[];
  resolvedModel: string;
  inFlight: number;
  latencyMs: number;
  cooldownUntil: number;
  lastCheckedAt: string | null;
}

export class AiFleetBalancerService {
  private static instance: AiFleetBalancerService | null = null;
  private readonly db: Pool;
  private nodes: Map<string, FleetNodeState> = new Map();
  private probeTimer: NodeJS.Timeout | null = null;
  private isProbing = false;
  private initialized = false;

  private constructor(db: Pool) {
    this.db = db;
  }

  public static getInstance(db: Pool): AiFleetBalancerService {
    if (!AiFleetBalancerService.instance) {
      AiFleetBalancerService.instance = new AiFleetBalancerService(db);
    }
    return AiFleetBalancerService.instance;
  }

  public async initialize(): Promise<void> {
    if (this.initialized) return;
    this.initialized = true;
    await this.reloadNodesFromDb();
    await this.probeAllNodes();

    this.probeTimer = setInterval(() => {
      this.reloadNodesFromDb()
        .then(() => this.probeAllNodes())
        .catch(() => undefined);
    }, 30_000);
    if (typeof this.probeTimer.unref === 'function') {
      this.probeTimer.unref();
    }
  }

  public async reloadNodesFromDb(): Promise<void> {
    const nextMap = new Map<string, FleetNodeState>();

    // 1. Optional ENV override (comma-separated URLs)
    const envRaw = (process.env.AI_FLEET_NODES || '').trim();
    if (envRaw.length > 0) {
      const urls = envRaw.split(',').map((s) => s.trim().replace(/\/+$/, '')).filter(Boolean);
      for (const url of urls) {
        const name = url.replace(/^https?:\/\//i, '').split('.')[0] || url;
        const prev = this.nodes.get(name);
        nextMap.set(name, {
          name,
          baseUrl: url,
          preferredModel: process.env.AI_PREFERRED_MODEL || 'gemma4:12b',
          isEnabled: true,
          priority: 100,
          maxConcurrency: 2,
          online: prev?.online ?? false,
          availableModels: prev?.availableModels ?? [],
          resolvedModel: prev?.resolvedModel ?? (process.env.AI_PREFERRED_MODEL || 'gemma4:12b'),
          inFlight: prev?.inFlight ?? 0,
          latencyMs: prev?.latencyMs ?? 9999,
          cooldownUntil: prev?.cooldownUntil ?? 0,
          lastCheckedAt: prev?.lastCheckedAt ?? null,
        });
      }
    }

    // 2. Database fleet registry (public.ai_fleet_nodes)
    try {
      const res = await this.db.query(
        `SELECT name, base_url, preferred_model, is_enabled, priority, max_concurrency
         FROM public.ai_fleet_nodes
         WHERE is_enabled = true
         ORDER BY priority DESC, name ASC`,
      );
      for (const row of res.rows) {
        const name = String(row.name);
        const prev = this.nodes.get(name);
        if (nextMap.has(name)) continue;
        nextMap.set(name, {
          name,
          baseUrl: String(row.base_url).replace(/\/+$/, ''),
          preferredModel: String(row.preferred_model || 'gemma4:12b'),
          isEnabled: Boolean(row.is_enabled),
          priority: Number(row.priority) || 50,
          maxConcurrency: Math.max(1, Number(row.max_concurrency) || 2),
          online: prev?.online ?? false,
          availableModels: prev?.availableModels ?? [],
          resolvedModel: prev?.resolvedModel ?? String(row.preferred_model || 'gemma4:12b'),
          inFlight: prev?.inFlight ?? 0,
          latencyMs: prev?.latencyMs ?? 9999,
          cooldownUntil: prev?.cooldownUntil ?? 0,
          lastCheckedAt: prev?.lastCheckedAt ?? null,
        });
      }
    } catch (_) {
      // If DB table not ready yet, keep whatever nodes we already have
    }

    if (nextMap.size > 0) {
      this.nodes = nextMap;
    }
  }

  private resolveBestModel(preferred: string, models: string[]): string {
    if (models.length === 0) return preferred;
    const lowerPref = preferred.toLowerCase();
    const exact = models.find((m) => m.toLowerCase() === lowerPref);
    if (exact) return exact;

    const gemma4 = models.find((m) => m.toLowerCase().startsWith('gemma4'));
    if (gemma4) return gemma4;

    const gemmaAny = models.find((m) => m.toLowerCase().startsWith('gemma'));
    if (gemmaAny) return gemmaAny;

    const qwenText = models.find(
      (m) => m.toLowerCase().startsWith('qwen') && !m.toLowerCase().includes('vl'),
    );
    if (qwenText) return qwenText;

    return models[0];
  }

  public async probeAllNodes(): Promise<void> {
    if (this.isProbing) return;
    this.isProbing = true;
    try {
      const list = Array.from(this.nodes.values());
      const batchSize = 12;
      for (let i = 0; i < list.length; i += batchSize) {
        const batch = list.slice(i, i + batchSize);
        await Promise.all(batch.map((node) => this.probeSingleNode(node)));
      }
    } finally {
      this.isProbing = false;
    }
  }

  private async probeSingleNode(node: FleetNodeState): Promise<void> {
    const started = Date.now();
    const controller = new AbortController();
    const timer = setTimeout(() => controller.abort(), 3500);

    try {
      const res = await fetch(`${node.baseUrl}/api/tags`, {
        method: 'GET',
        signal: controller.signal,
        headers: { Accept: 'application/json' },
      });
      if (!res.ok) {
        node.online = false;
        node.lastCheckedAt = new Date().toISOString();
        return;
      }
      const data = (await res.json()) as { models?: Array<{ name?: string; model?: string }> };
      const models = (data.models || [])
        .map((m) => String(m.name || m.model || '').trim())
        .filter(Boolean);

      node.online = models.length > 0;
      node.availableModels = models;
      node.resolvedModel = this.resolveBestModel(node.preferredModel, models);
      node.latencyMs = Date.now() - started;
      node.lastCheckedAt = new Date().toISOString();

      // Persist health telemetry asynchronously
      this.db
        .query(
          `UPDATE public.ai_fleet_nodes
           SET last_status = $2,
               last_latency_ms = $3,
               available_models = $4::jsonb,
               last_checked_at = now()
           WHERE name = $1`,
          [node.name, node.online ? 'online' : 'empty', node.latencyMs, JSON.stringify(models)],
        )
        .catch(() => undefined);
    } catch (_) {
      const wasOnline = node.online;
      node.online = false;
      node.lastCheckedAt = new Date().toISOString();
      if (wasOnline) {
        this.db
          .query(
            `UPDATE public.ai_fleet_nodes
             SET last_status = 'offline', last_checked_at = now()
             WHERE name = $1`,
            [node.name],
          )
          .catch(() => undefined);
      }
    } finally {
      clearTimeout(timer);
    }
  }

  /**
   * Acquires the least-busy healthy Lab PC node.
   * If no node is currently marked online, triggers a quick refresh probe once.
   */
  public async acquireNode(excludeNames: Set<string> = new Set()): Promise<FleetNodeState | null> {
    await this.initialize();

    let candidates = this.getHealthyCandidates(excludeNames);
    if (candidates.length === 0) {
      await this.probeAllNodes();
      candidates = this.getHealthyCandidates(excludeNames);
    }
    if (candidates.length === 0) return null;

    // Sort by: (1) lowest active load ratio, (2) highest priority, (3) lowest latency
    candidates.sort((a, b) => {
      const loadA = a.inFlight / a.maxConcurrency;
      const loadB = b.inFlight / b.maxConcurrency;
      if (Math.abs(loadA - loadB) > 0.001) return loadA - loadB;
      if (a.priority !== b.priority) return b.priority - a.priority;
      return a.latencyMs - b.latencyMs;
    });

    const chosen = candidates[0];
    chosen.inFlight += 1;
    return chosen;
  }

  private getHealthyCandidates(excludeNames: Set<string>): FleetNodeState[] {
    const now = Date.now();
    return Array.from(this.nodes.values()).filter(
      (n) =>
        n.isEnabled &&
        n.online &&
        !excludeNames.has(n.name) &&
        n.cooldownUntil <= now,
    );
  }

  public releaseNode(name: string, result: { ok: boolean; latencyMs?: number }): void {
    const node = this.nodes.get(name);
    if (!node) return;
    node.inFlight = Math.max(0, node.inFlight - 1);
    if (result.ok) {
      if (typeof result.latencyMs === 'number') {
        node.latencyMs = Math.round(node.latencyMs * 0.6 + result.latencyMs * 0.4);
      }
      node.cooldownUntil = 0;
    } else {
      // Short circuit-breaker cooldown so traffic shifts to healthy PCs immediately
      node.cooldownUntil = Date.now() + 45_000;
    }
  }

  public getStatusSnapshot() {
    const all = Array.from(this.nodes.values());
    const online = all.filter((n) => n.online);
    return {
      totalConfigured: all.length,
      onlineCount: online.length,
      activeRequests: all.reduce((sum, n) => sum + n.inFlight, 0),
      onlineNodes: online.map((n) => ({
        name: n.name,
        baseUrl: n.baseUrl,
        resolvedModel: n.resolvedModel,
        availableModels: n.availableModels,
        inFlight: n.inFlight,
        maxConcurrency: n.maxConcurrency,
        latencyMs: n.latencyMs,
        priority: n.priority,
        lastCheckedAt: n.lastCheckedAt,
      })),
    };
  }
}
```

#### `cloud_llm_fallback.service.ts` (237 lines)

**Path:** `D:\Prep404\microservices\prep404-ai-service\src\services\cloud_llm_fallback.service.ts`

```typescript
export interface ChatMessage {
  role: 'system' | 'user' | 'assistant';
  content: string;
}

export interface CloudStreamOptions {
  temperature?: number;
  maxTokens?: number;
  timeoutMs?: number;
}

export interface CloudStreamResult {
  provider: 'gemini' | 'groq' | 'openai';
  model: string;
  fullText: string;
}

export function hasCloudFallbackConfigured(): boolean {
  return Boolean(
    (process.env.GEMINI_API_KEY || '').trim() ||
    (process.env.GROQ_API_KEY || '').trim() ||
    (process.env.OPENAI_API_KEY || '').trim(),
  );
}

async function streamGemini(
  messages: ChatMessage[],
  opts: CloudStreamOptions,
  onToken: (token: string) => void,
): Promise<CloudStreamResult | null> {
  const apiKey = (process.env.GEMINI_API_KEY || '').trim();
  if (!apiKey) return null;

  const model = (process.env.GEMINI_MODEL || 'gemini-2.5-flash').trim();
  const systemParts = messages
    .filter((m) => m.role === 'system')
    .map((m) => ({ text: m.content }));
  const contents = messages
    .filter((m) => m.role !== 'system')
    .map((m) => ({
      role: m.role === 'assistant' ? 'model' : 'user',
      parts: [{ text: m.content }],
    }));

  const controller = new AbortController();
  const timer = setTimeout(() => controller.abort(), opts.timeoutMs ?? 45_000);

  try {
    const url = `https://generativelanguage.googleapis.com/v1beta/models/${encodeURIComponent(model)}:streamGenerateContent?alt=sse&key=${encodeURIComponent(apiKey)}`;
    const body: Record<string, unknown> = {
      contents,
      generationConfig: {
        temperature: opts.temperature ?? 0.65,
        maxOutputTokens: opts.maxTokens ?? 900,
      },
    };
    if (systemParts.length > 0) {
      body.systemInstruction = { parts: systemParts };
    }

    const res = await fetch(url, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify(body),
      signal: controller.signal,
    });
    clearTimeout(timer);

    if (!res.ok || !res.body) return null;

    const reader = res.body.getReader();
    const decoder = new TextDecoder('utf-8');
    let buffer = '';
    let fullText = '';

    while (true) {
      const { done, value } = await reader.read();
      if (done) break;
      buffer += decoder.decode(value, { stream: true });

      const lines = buffer.split('\n');
      buffer = lines.pop() || '';

      for (const line of lines) {
        const trimmed = line.trim();
        if (!trimmed.startsWith('data:')) continue;
        const payload = trimmed.slice(5).trim();
        if (!payload || payload === '[DONE]') continue;
        try {
          const parsed = JSON.parse(payload) as {
            candidates?: Array<{ content?: { parts?: Array<{ text?: string }> } }>;
          };
          const parts = parsed.candidates?.[0]?.content?.parts || [];
          for (const p of parts) {
            if (typeof p.text === 'string' && p.text.length > 0) {
              fullText += p.text;
              onToken(p.text);
            }
          }
        } catch {
          // Ignore partial/malformed SSE lines
        }
      }
    }

    if (!fullText.trim()) return null;
    return { provider: 'gemini', model, fullText };
  } catch {
    clearTimeout(timer);
    return null;
  }
}

async function streamOpenAiCompatible(
  provider: 'groq' | 'openai',
  baseUrl: string,
  apiKey: string,
  model: string,
  messages: ChatMessage[],
  opts: CloudStreamOptions,
  onToken: (token: string) => void,
): Promise<CloudStreamResult | null> {
  if (!apiKey) return null;

  const controller = new AbortController();
  const timer = setTimeout(() => controller.abort(), opts.timeoutMs ?? 45_000);

  try {
    const res = await fetch(`${baseUrl.replace(/\/+$/, '')}/chat/completions`, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${apiKey}`,
      },
      body: JSON.stringify({
        model,
        messages,
        stream: true,
        temperature: opts.temperature ?? 0.65,
        max_tokens: opts.maxTokens ?? 900,
      }),
      signal: controller.signal,
    });
    clearTimeout(timer);

    if (!res.ok || !res.body) return null;

    const reader = res.body.getReader();
    const decoder = new TextDecoder('utf-8');
    let buffer = '';
    let fullText = '';

    while (true) {
      const { done, value } = await reader.read();
      if (done) break;
      buffer += decoder.decode(value, { stream: true });

      const lines = buffer.split('\n');
      buffer = lines.pop() || '';

      for (const line of lines) {
        const trimmed = line.trim();
        if (!trimmed.startsWith('data:')) continue;
        const payload = trimmed.slice(5).trim();
        if (!payload || payload === '[DONE]') continue;
        try {
          const parsed = JSON.parse(payload) as {
            choices?: Array<{ delta?: { content?: string } }>;
          };
          const token = parsed.choices?.[0]?.delta?.content;
          if (typeof token === 'string' && token.length > 0) {
            fullText += token;
            onToken(token);
          }
        } catch {
          // Ignore partial SSE lines
        }
      }
    }

    if (!fullText.trim()) return null;
    return { provider, model, fullText };
  } catch {
    clearTimeout(timer);
    return null;
  }
}

/**
 * Multi-provider cloud LLM streaming fallback:
 *   1. Gemini (`GEMINI_API_KEY`, default `gemini-2.5-flash`)
 *   2. Groq (`GROQ_API_KEY`, default `llama-3.3-70b-versatile`)
 *   3. OpenAI-compatible (`OPENAI_API_KEY`, default `gpt-4o-mini`)
 *
 * Returns null if no provider is configured or all fail.
 */
export async function streamCloudCompletion(
  messages: ChatMessage[],
  opts: CloudStreamOptions,
  onToken: (token: string) => void,
): Promise<CloudStreamResult | null> {
  const geminiRes = await streamGemini(messages, opts, onToken);
  if (geminiRes) return geminiRes;

  const groqKey = (process.env.GROQ_API_KEY || '').trim();
  if (groqKey) {
    const groqModel = (process.env.GROQ_MODEL || 'llama-3.3-70b-versatile').trim();
    const groqRes = await streamOpenAiCompatible(
      'groq',
      'https://api.groq.com/openai/v1',
      groqKey,
      groqModel,
      messages,
      opts,
      onToken,
    );
    if (groqRes) return groqRes;
  }

  const openaiKey = (process.env.OPENAI_API_KEY || '').trim();
  if (openaiKey) {
    const openaiBase = (process.env.OPENAI_BASE_URL || 'https://api.openai.com/v1').trim();
    const openaiModel = (process.env.OPENAI_MODEL || 'gpt-4o-mini').trim();
    const openaiRes = await streamOpenAiCompatible(
      'openai',
      openaiBase,
      openaiKey,
      openaiModel,
      messages,
      opts,
      onToken,
    );
    if (openaiRes) return openaiRes;
  }

  return null;
}
```

#### `ollama_options.ts` (13 lines)

**Path:** `D:\Prep404\microservices\prep404-ai-service\src\services\ollama_options.ts`

```typescript
/**
 * Ollama `keep_alive` for chat requests. Reads OLLAMA_KEEP_ALIVE and defaults
 * to -1 (keep the model resident indefinitely, avoiding cold-load latency on
 * Lab PCs). Numeric values are sent as numbers (seconds, or -1 / 0); duration
 * strings such as "30m" or "24h" are passed through unchanged.
 */
export function ollamaKeepAlive(): number | string {
  const raw = (process.env.OLLAMA_KEEP_ALIVE ?? '').trim();
  if (!raw) return -1;
  if (/^-?\d+$/.test(raw)) return Number.parseInt(raw, 10);
  if (/^\d+(?:\.\d+)?(?:ms|s|m|h)$/.test(raw)) return raw;
  return -1;
}
```

#### `pii_redaction.ts` (34 lines)

**Path:** `D:\Prep404\microservices\prep404-ai-service\src\services\pii_redaction.ts`

```typescript
/**
 * Contact-detail redaction applied to learner-provided text before it is
 * stored in moderation queues or sent to any LLM (local Ollama fleet or cloud
 * fallback). Covers email addresses and Bangladeshi mobile numbers
 * (01XXXXXXXXX, +8801XXXXXXXXX, 8801..., with spaces/dashes/brackets).
 */
const EMAIL_RE = /[\w.+-]+@[\w.-]+\.[A-Za-z]{2,}/g;
const BD_PHONE_RE = /(?:\+?880|0)?1[3-9](?:[\s()-]*\d){8}/g;

export function redactContactInfo(value: string): string {
  if (!value) return value;
  return value
    .replace(EMAIL_RE, '[email redacted]')
    .replace(BD_PHONE_RE, '[phone redacted]');
}

/**
 * Recursively redact every string inside a JSON-like value (e.g. a
 * client-supplied question context object). Depth-limited so hostile payloads
 * cannot cause deep recursion; anything deeper is dropped.
 */
export function redactContactInfoDeep<T>(value: T, depth = 0): T {
  if (depth > 6) return undefined as unknown as T;
  if (typeof value === 'string') return redactContactInfo(value) as unknown as T;
  if (Array.isArray(value)) return value.map((item) => redactContactInfoDeep(item, depth + 1)) as unknown as T;
  if (value && typeof value === 'object') {
    const out: Record<string, unknown> = {};
    for (const [key, item] of Object.entries(value as Record<string, unknown>)) {
      out[key] = redactContactInfoDeep(item, depth + 1);
    }
    return out as T;
  }
  return value;
}
```

