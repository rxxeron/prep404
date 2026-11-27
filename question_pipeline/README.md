# Prep404 Question Engine & Dataset Pipeline (`question_pipeline/`)

This directory is the **dedicated single home** for Prep404's question bank ingestion, zero-duplicate canonicalization, 8-university admission structure specifications, and pre-materialized exam snapshot generation.

---

## 1. Directory Layout

```text
question_pipeline/
├── README.md                                   # Complete documentation & 8-university question structure reference
├── config/
│   └── university_exam_structures.json         # Machine-readable 8-University exam & section structure specification
├── scripts/
│   ├── 01_ingest_and_categorize.js             # Recursive parser for all 2,060 JSON datasets + legacy stem repair
│   ├── 02_deduplicate_questions.js             # Union-Find zero-duplicate canonicalizer & 8-table FK migrator
│   ├── 03_rebuild_exam_snapshots.js            # Standardized exam title/slug formatter & exam_snapshots builder
│   ├── 04_audit_question_bank.js               # Live DB & dataset health check + JSON report generator
│   └── run_full_pipeline.js                    # Single-command orchestrator (runs 01 -> 02 -> 03 -> 04)
└── reports/
    └── latest_audit_report.json                # Auto-generated live DB & university structure audit snapshot
```

### Related Dataset Folders in Workspace
- **Scanned Source Pages (`3,482` `.jpg` images + `56` `pages.json` manifests)**: [`BookScans/`](../BookScans) (junction to [`datasets_for_ai/book_scans/`](../datasets_for_ai/book_scans))
- **Extracted Parsed JSON Datasets (`2,060` JSON files across 14 collections)**: [`datasets_for_ai/extracted_parsed_data/`](../datasets_for_ai/extracted_parsed_data)

---

## 2. Pipeline Architecture & Data Flow

```mermaid
flowchart LR
  A["BookScans/\n(3,482 .jpg pages\n56 pages.json manifests)"] --> B["datasets_for_ai/\nextracted_parsed_data/\n(2,060 JSON files)"]
  B --> C["01_ingest_and_categorize.js\n• Universal recursive parser\n• Repairs garbled legacy stems\n• 7-Subject / 26-Topic classifier"]
  C --> D["02_deduplicate_questions.js\n• Union-Find stem deduplicator\n• Merges richest explanations\n• Remaps 8 FK tables"]
  D --> E["public.questions\n(29,545 canonical rows:\n27,576 unique active MCQs\n1,969 isolated written/drawing)"]
  E --> F["03_rebuild_exam_snapshots.js\n• Standardizes 350 exam titles\n• Rebuilds 356 exam_snapshots\n• Generates SHA-256 payload_hash"]
  F --> G["prep404-exam-service (:4042)\n& Thin Flutter Client"]
```

---

## 3. Master Overview: 8 Private Universities in Live Database

| Code | University Name | Past Exams (`uni_exam`) | Official Model Tests (`model_test`) | Section Drills (`section_exam`) | Unique Tagged MCQs |
| :--- | :--- | :---: | :---: | :---: | :---: |
| **`AIUB`** | American International University-Bangladesh | 0 *(Model-based PYQ)* | **4** | **8** | **189** |
| **`AUST`** | Ahsanullah University of Science and Technology | **2** | **1** | **4** | **127** |
| **`BRACU`** | BRAC University | **9** | **41** | **190** | **2,267** |
| **`EWU`** | East West University | **2** | **2** | **15** | **719** |
| **`IUB`** | Independent University, Bangladesh | **1** | **2** | **17** | **773** |
| **`NSU`** | North South University | **5** | **2** | **10** | **573** |
| **`UAP`** | University of Asia Pacific | 0 *(Model-based PYQ)* | **4** | **8** | **153** |
| **`UIU`** | United International University | 0 *(Model-based PYQ)* | **2** | **3** | **79** |
| **Total (8 Unis)** | **University-Specific Sets** | **19** | **58** | **255** | **4,880** *(+ 22,696 General Topic Pool = **27,576**)* |

---

## 4. Official Admission Question Structures by University (All 8 Universities)

| University | Track / Faculty | Official Section Breakdown & Question Structure | Total MCQs | Duration | Marks | Active DB Exams (`uni_exam` & `model_test`) |
| :--- | :--- | :--- | :---: | :---: | :---: | :--- |
| **`AIUB`** | **FST & FE** (`CSE, EEE, IPE, CoE, Arch`) | • **Section B — Verbal (English)**: `25` MCQs (Grammar, Vocab, Reading)<br>• **Section C — Quantitative (Higher Math & Physics)**: `25` MCQs<br>*(+ Written Essay & Arch Freehand Drawing)* | **50 MCQs** *(46–50 in DB)* | **60–100m** | **50–100** | • `AIUB FST & FE Official Model Test` (`46 Q`)<br>• `AIUB FST Official Model Test` (`50 Q`) |
| **`AIUB`** | **BBA & CIS** (`Business`) | • **Verbal (English)**: `25` MCQs<br>• **Quantitative (General Math)**: `25` MCQs | **50 MCQs** | **60m** | **50** | • `AIUB BBA & CIS Official Model Test` (`50 Q`) |
| **`AIUB`** | **FASS** (`Arts & Social Sciences`) | • **Section C — Verbal (English)**: `30–35` MCQs<br>• **Section D — Quantitative (General Math)**: `10–15` MCQs | **45 MCQs** | **60m** | **50** | • `AIUB FASS Official Model Test` (`45 Q`) |
| **`AUST`** | **Engineering & Architecture** (`CSE, EEE, CE, ME, TE, IPE, Arch`) | • **Higher Mathematics**: `20` MCQs<br>• **Physics**: `18` MCQs<br>• **Chemistry**: `18` MCQs<br>• **English**: `5` MCQs *(Model Test)* | **53–56 MCQs** *(19 Q in Spring 2023 Math set)* | **65–120m** | **56–100** | • `AUST Past Exam (Fall 2022)` (`56 Q`: Math 20, Phy 18, Chem 18)<br>• `AUST Past Exam (Spring 2023)` (`19 Q`: Higher Math)<br>• `AUST Engineering Official Model Test` (`53 Q`) |
| **`BRACU`** | **All Tracks** (`Engineering, CS, BBA, Economics, Pharmacy, Bio, Arch`) | • **Section A — English Language**: `15–20` MCQs (Grammar, Reading, Cloze)<br>• **Section B — English Composition**: *(2 Written Essays — isolated)*<br>• **Section C — General Mathematics**: `15` MCQs (Arithmetic, Algebra, Geometry)<br>• **Section D — Higher Math & Physics** *(CSE/EEE/APE)*: `10` MCQs (`5` Math + `5` Physics)<br>• **Section E — Biology & Chemistry** *(Pharmacy/Biotech/Microbio)*: `10` MCQs (`5` Bio + `5` Chem)<br>• **Section F — Drawing** *(B.Arch only — isolated)* | **50–55 MCQs** *(All 4 MCQ sections combined; 35–45 Q for single-track past slots)* | **65–70m** | **50–55** | • **9 Past Exams**:<br>  - `Fall 2023 (Slot 1 & 2)` (`35 Q` each)<br>  - `Spring 2024 (Slot 1 & 2)` (`35 Q` each)<br>  - `Summer 2024 (Slot 1: 55 Q, Slot 2: 25 Q)`<br>  - `Fall 2024` (`45 Q`), `Spring 2025` (`45 Q`), `Summer 2025` (`55 Q`)<br>• **41 Official Model Tests**:<br>  - `BRACU Official Model Test 01`..`40` (`50–55 Q` each)<br>  - `BRACU CSE & Architecture Grand Model Test` (`45 Q`) |
| **`EWU`** | **FSE** (`Engineering: CSE, EEE, ICE, CE, GEB, Pharmacy`) | • **English Language & Comprehension**: `40` MCQs<br>• **General & Higher Mathematics**: `35–40` MCQs<br>• **Physics & Chemistry**: `35–40` MCQs | **114–115 MCQs** | **140m** | **115** | • `EWU Past Exam (Summer 2025 · FSE Engineering)` (`114 Q`)<br>• `EWU FSE Official Model Test` (`115 Q`) |
| **`EWU`** | **FBS & FLASS** (`BBA, Economics, English, Law`) | • **English Language & Reading Comprehension**: `50` MCQs<br>• **General Mathematics / Analytical**: `29–40` MCQs | **79–90 MCQs** | **95–110m** | **79–90** | • `EWU Past Exam (Summer 2025 · FBS Business)` (`90 Q`)<br>• `EWU FBS Official Model Test` (`79 Q`) |
| **`IUB`** | **All Schools / SETS** (`Engineering, BBA, Pharmacy, Env, Liberal Arts`) | • **English Grammar, Vocabulary & Reading Comprehension**: `75–100` MCQs<br>• **Quantitative Aptitude (General Math)**: `50–80` MCQs<br>• **Science & Higher Math (SETS / Pharmacy)**: `40–65` MCQs | **175–243 MCQs** *(Multi-section booklets; `40 Q` in SETS test)* | **60–295m** | **40–245** | • `IUB Past Exam (Summer 2025 · Slot 2)` (`175 Q`)<br>• `IUB Official Full Model Test` (`243 Q`)<br>• `IUB School of Engineering & Technology Model Test` (`40 Q`) |
| **`NSU`** | **SBE, SEPS, SHLS, SHSS** (`BBA, CSE, EEE, Pharmacy, Arch, Humanities`) | • **Section 1 — English Grammar & Vocabulary**: `20–40` MCQs (25m)<br>• **Section 2 — Quantitative Aptitude (Math)**: `25–50` MCQs (55m)<br>• **Section 3 — Reading Comprehension**: `10–20` MCQs (20m)<br>*(+ Essay Writing 20m; B.Arch Drawing 30m)* | **48–90 MCQs** | **60–110m** | **50–90** | • **5 Past Exams**:<br>  - `Fall 2023` (`50 Q`), `Spring 2024` (`50 Q`)<br>  - `Summer 2024` (`90 Q`), `Spring 2025` (`90 Q`), `Summer 2025` (`90 Q`)<br>• **2 Official Model Tests**:<br>  - `NSU SBE (Business & Economics) Official Model Test` (`48 Q`)<br>  - `NSU SEPS (Engineering & Computing) Official Model Test` (`48 Q`) |
| **`UAP`** | **CSE / BBA / Pharmacy / Law** | • **CSE Track**: English (`10 Q`) + Higher Math (`15 Q`) + Physics (`15 Q`) = `40` MCQs<br>• **BBA Track**: English (`20 Q`) + General Math (`16 Q`) = `36` MCQs<br>• **Pharmacy Track**: English + Chemistry + Biology = `25` MCQs<br>• **Law & Human Rights**: English (`25 Q`) + GK/Analytical (`15 Q`) = `40` MCQs | **25–40 MCQs** | **30–50m** | **25–40** | • `UAP CSE Official Model Test` (`40 Q`)<br>• `UAP BBA Official Model Test` (`36 Q`)<br>• `UAP Law & Human Rights Official Model Test` (`40 Q`)<br>• `UAP Pharmacy Official Model Test` (`25 Q`) |
| **`UIU`** | **SoSE (`Engineering`) & Pharmacy** | • **Engineering (`SoSE` / `SoBE`)**: English (`25 Q`) + Quantitative & Analytical Math (`25 Q`) + Higher Math/Physics (`14 Q`) = `64` MCQs<br>• **B.Pharm (`Pharmacy`)**: Chemistry + Biology + English = `15` MCQs | **15–64 MCQs** | **20–80m** | **15–65** | • `UIU Engineering Official Model Test` (`64 Q`)<br>• `UIU Pharmacy Official Model Test` (`15 Q`) |

---

## 5. Source JSON Datasets Inventory (`2,060` Files in `datasets_for_ai/extracted_parsed_data/`)

| Collection Folder | JSON Files | Raw Valid MCQs | Description & Source BookScans Mapping |
| :--- | :---: | :---: | :--- |
| **`ACS/`** | 125 | 670 | Higher Math 1st & 2nd Paper admission question bank (`BookScans/ACS`) |
| **`Engineering_qn_Bank/`** | 202 | 2,104 | Engineering Admission Question Bank — Math, Physics, Chemistry (`BookScans/Engineering qn Bank`) |
| **`VersityAunit/`** | 187 | 3,602 | University A-Unit — Biology, Chemistry, Higher Math, Physics 1st & 2nd Paper (`BookScans/VersityAunit`) |
| **`Physics_1st_ishaq/`** | 102 | 100 | Dr. Shahjahan Tapan / Amir Hossain Ishaq Physics 1st Paper Exercise MCQs (`BookScans/Physics 1st(ishaq)`) |
| **`Physics_1st_Paper/`** | 68 | 64 | Physics 1st Paper Chapters 3–10 Topic MCQs (`BookScans/Physics 1st Paper`) |
| **`Physics_Text_Book/`** | 12 | 12 | Physics Textbook Part 1 MCQs (`BookScans/Physics Text Book`) |
| **`IBA_DU_NSU/`** | 28 | 397 | IBA (DU), BUP BBA & NSU Analytical, English, Math & Past Questions (`BookScans/IBA(DU)NSU`) |
| **`SAT/` & `SAT_Math/`** | 205 | 320 | SAT Reading Comprehension & The College Panda SAT Math (`BookScans/SAT Reading`, `BookScans/SAT Math`) |
| **`Toefl/`** | 80 | 211 | Cliffs TOEFL Grammar Review & Structure Exercises (`BookScans/Toefl`) |
| **`extracted_english_healer_data/`** | 109 | 8,334 | English Healer Topic Chapters, Cloze, Vocab & Grammar Master Sets (`BookScans/EnglishHealer`) |
| **`extracted_public_data/`** | 788 | 8,728 | GST, BUTEX, SUST, BUP BBA, IBA DU & Versity A-Unit Bilingual Batches (`BookScans/GST`, `Butex`, `Sust`) |
| **`extracted_bracu_data/`** | 129 | 2,545 unique | BRACU 40 Official Model Tests + 9 Past Exam Slots (`BookScans/General/BracUniversityModelTest`) |
| **`extracted_exam_data/`** | 25 | 3,386 | AIUB, AUST, EWU, IUB, NSU, UAP, UIU Official Model Tests & Past Papers (`BookScans/AIUB..UIU`) |

---

## 6. CLI Commands

Run the entire pipeline end-to-end (Ingest → Deduplicate → Rebuild Snapshots → Audit Report):
```powershell
node question_pipeline/scripts/run_full_pipeline.js
```

Or run individual stages:
```powershell
# Stage 1: Parse all 2,060 JSON files, repair stems, and classify into 7 subjects & 26 topics
node question_pipeline/scripts/01_ingest_and_categorize.js

# Stage 2: Eliminate duplicate stems/bilingual overlaps and migrate FK references
node question_pipeline/scripts/02_deduplicate_questions.js

# Stage 3: Standardize exam titles/slugs and rebuild all 356 exam_snapshots
node question_pipeline/scripts/03_rebuild_exam_snapshots.js

# Stage 4: Run non-destructive health audit and write question_pipeline/reports/latest_audit_report.json
node question_pipeline/scripts/04_audit_question_bank.js
```
