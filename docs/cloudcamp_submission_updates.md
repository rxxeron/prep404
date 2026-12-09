# CloudCamp Bangladesh — Final Round Submission Update Guide (Prep404)

> **Edit Window:** **7–15 December 2026 (BST)** (Team Lead: Md Rakibul Hasan)  
> **Submission URL:** `https://cloudcampbd.com/submissions/a112c695-861d-4238-8a0a-e322267ebb81`  
> **Purpose:** Copy-paste-ready updates to make every tab 100% truthful, auditable against the `D:\Prep404` codebase, and complete (especially the currently empty **Prompt Library** tab, which is costing Submission Score points).

---

## 1. Tab F1 (Story) — Surgical Truthfulness Edits

Keep the overall narrative and Problem Statement intact (Story is already `30/30`). Make only the two surgical edits below inside **Solution Description** (and mirror the mentoring phrasing in **Public Summary** if desired) so judges verifying the live app see exact parity.

### Edit 1A — Exam Tracks & Question Bank Scope (Solution Description, Section 1)

**Replace:**
> The platform is designed to cover multiple academic and professional tracks, including:
> - School & College: Bangla Medium, English Version, and English Medium.
> - University Admission: Private and public university admission, engineering, medical, and BBA admission.
> - International Examinations: SAT, GRE, GMAT, CAT, and other standardized tests.
> - Career & Recruitment: BCS, bank recruitment, government jobs, and other competitive examinations.

**With (Copy-Paste):**
```text
Today, our live production question bank contains 27,576 active unique MCQs (29,545 total rows) covering 8 major Bangladeshi private university admission tracks (NSU, BRACU, UIU, AIUB, EWU, IUB, AUST, UAP) alongside 26 structured STEM and English topics (Physics, Chemistry, Higher Math, Biology, English, Analytical & Quantitative Aptitude).

Our modular curriculum schema is built to expand progressively into additional tracks on our roadmap:
- Public University, Engineering & Medical Admission (BUET, DU, Medical — ingestion corpus already digitized)
- School & College (HSC / SSC across Bangla Medium, English Version, and English Medium)
- International Standardized Tests (SAT, TOEFL, GRE) & Career Recruitment (BCS, Bank)
```

### Edit 1B — Mentoring Layer (Solution Description, Section 3)

**Replace:**
> **3. Human + AI Personalized Mentoring**
> We are combining AI-assisted academic guidance with access to human mentoring.
> ...
> For situations where AI assistance is not enough, human mentoring provides another layer of support.

**With (Copy-Paste):**
```text
3. AI Mentor + Faculty-Curated Content & Learner Support

We combine AI-assisted academic guidance with faculty-curated academic content and structured learner support.

Our Socratic AI Tutor streams progressive, 3-tier hints (L1 Intuition → L2 Scaffolding → L3 Resolution) over Server-Sent Events (SSE) without giving away raw answer keys, while "Prep404 Bhaiya" provides conversational guidance in Bangla, Banglish, or English tailored to each student's target universities.

When students repeatedly miss questions or concepts, those mistakes are captured in their Mistake Vault for spaced-repetition revision. Every question, hint, and solution passes through our Next.js Admin Studio review queue, backed by in-app learner support ticketing and content-error reporting so students always have a verified human escalation path.
```

---

## 2. Tab F2 (AI-Native Build) — Cleaned Checkboxes & Updated Copy

### 2A. Exact Checkboxes & Pills to UNCHECK / REMOVE

Before pasting updated text, clean up every checkbox/pill that is either fabricated, unused in production, or contradicted by the codebase:

| Section | Action | Exact Items to UNCHECK / REMOVE | Keep Checked |
|---|---|---|---|
| **LLMs / Models Used** | **Edit Text** | Remove fabricated model names from prose: `Claude Fable 5.1`, `Fable 5.2`, `Opus 5.5`, `Gemini 3.8 Flash High`. | Keep real models actually used: `Claude` (Claude Sonnet / Opus via Claude Code), `Gemini` (Gemini 2.5/Flash via Antigravity & vision fallback), `ChatGPT` / `Codex`, `Qwen` (`qwen2.5vl:7b`, `qwen2.5-coder:14b`), `Gemma` (`gemma-4-E4B-it` / `gemma2:9b`). |
| **Workflow Automation** | **UNCHECK** | `Temporal`, `LangGraph` | `n8n (self-hosted workflow automation)`, `Custom Python Cluster Orchestrator` |
| **Agentic Frameworks Used** | **UNCHECK** | `Hermes (Nous Research)`, `LangGraph`, `CrewAI`, `OpenAI Swarm`, `Pydantic-AI`, `Google ADK (Agent Development Kit)` | *(Leave third-party multi-agent framework checkboxes unchecked; our orchestration is custom Python + MCP.)* |
| **MCP Servers we USED** | **REMOVE** | `Blender MCP` *(logged `0 endpoints actually called` and contradicts Phoenix mascot animation text)* | `Chrome DevTools MCP` (6 endpoints), `Filesystem MCP` (5 endpoints) |
| **Local / On-device LLMs → Runtimes** | **UNCHECK** | `LM Studio`, `llama.cpp` *(unless actively demonstrated; Ollama is the deployed cluster runtime)* | `Ollama` |
| **Local / On-device LLMs → Models** | **UNCHECK** | `GLM (ChatGLM, GLM-4)`, `DeepSeek (R1, V3, Coder)` *(if not running on active lab nodes)* | `Qwen 2 / 2.5`, `Gemma 2` / `Gemma 4`, `Llama 3 / 3.1 / 3.2` |
| **Frontend AI / Visual App Builders** | **UNCHECK** | `Claude Artifacts`, `Gemini Canvas`, `ChatGPT Canvas` *(if not used for shipped UI)*; rename pill `Antigravity (Gemini 3.8 Flash High)` → `Antigravity` | `Claude Code`, `Antigravity`, `Codex` |
| **AI-DLC Frameworks Adopted** | **UNCHECK** | `BMAD-METHOD`, `GitHub Spec-Kit`, `Cline Memory Bank`, `Aider conventions / CONVENTIONS.md` | `Cursor Rules + PRD workflow`, `Claude Skills`, `AGENTS.md spec` |
| **Mobile Stack References** | **Edit Text** | Remove `Expo SDK 52` as the **production** mobile framework (Flutter/Dart is the live shipped app on Android & Web; React Native was an internal GPU-cluster transpilation experiment). | **Flutter (Dart)** for Android & Web; **Next.js 16 / React 19** for Admin Studio; **Fastify 4** for 7 TS microservices. |

---

### 2B. Truthful Copy-Paste Replacements for Tab F2 Fields

#### 1. Prompt Usage
```text
We use directive, role-based system prompts with strict JSON/LaTeX schema constraints across both production tutoring and offline data pipelines.

1. Production AI Tutoring: "Prep404 Bhaiya" (ai_mentor.routes.ts) dynamically detects Bangla, Banglish, or English and adapts persona, university context, and anti-hallucination rules (never fabricating exam dates or cutoffs). Our Socratic Tutor enforces 3-tier progressive scaffolding (L1 Intuition → L2 Scaffolding → L3 Resolution) without leaking raw MCQ letters.
2. Multimodal OCR & Ingestion: Bounded vision prompts (parallel_book_parser.py, cluster_ultra_parser.py, fast_runner.py) enforce verbatim Bengali Unicode preservation, KaTeX math delimiters ($...$), strict raw-JSON output, and anti-boilerplate negative constraints (forbidding \documentclass / \begin{document}), paired with deterministic QC escalation to cropped page slices on length/repetition/Indic-drift failures.
3. Versioning & Governance: Prompts are versioned directly as code constants in Git and governed by our living specification contract (prep404_features_and_specifications.md) and .agents/rules/ (graphify.md, spec_sync.md).
```

#### 2. Token Optimization
```text
We minimize token usage and inference cost through architecture-first context loading, multi-tier model routing, and on-premise GPU offloading:

1. Graph-Based Codebase Navigation: Using Graphify (graphify-out/), development agents query targeted AST subgraphs (graphify query / explain) instead of loading entire repositories into context.
2. Sliding Context Windows & Pre-Authored Hints: Production chat sessions cap history to the most recent 12 messages (ai_mentor.routes.ts), and deterministic Socratic hint streaming serves faculty-verified authored hints from PostgreSQL before invoking generative inference.
3. Local Vision & Preprocessing: OpenCV preprocessing (blur detection, deskew, two-page splitting) trims vision input waste before dispatching to on-premise Ollama models (PaddleOCR-VL / Qwen 2.5-VL 7B) across our 14 active RTX A4000 lab nodes (224 GB pooled VRAM) with warm VRAM residency (keep_alive), bringing bulk ingestion inference cost to near zero.
```

#### 3. How & why did you use these LLMs?
```text
We split workloads across frontier cloud models for engineering and self-hosted open-weight models for production tutoring and bulk digitization:

- Claude (Sonnet / Opus via Claude Code): Architecture design, security hardening, backend microservices engineering, and automated test suites.
- Gemini (via Antigravity & rate-limited vision fallback): Full-stack UI/UX iteration, visual auditing, and secondary OCR fallback for complex pages.
- OpenAI Codex: Multi-file refactoring, security review, and verification checks.
- Qwen 2.5-VL (7B) & PaddleOCR-VL (self-hosted on Ollama): Bulk multimodal OCR and Bengali+LaTeX question extraction across our 14 active RTX A4000 lab nodes.
- Qwen 2.5-Coder (14B): Internal batch code-transpilation experiments across the GPU cluster.
- Gemma (Gemma 4 E4B-it / Gemma 2 9B): Base model for our Unsloth QLoRA fine-tuning pipeline (02_train_qlora_unsloth.py) trained on 30,142 domain SFT pairs for bilingual Bengali+LaTeX STEM tutoring, with multi-provider cloud LLM fallback when lab nodes are offline.
```

#### 4. RAG Architecture Details
```text
Our RAG pipeline combines a structured relational question bank with a hybrid pgvector + keyword chunk corpus:

- Corpus Scale: 27,576 active unique MCQs (29,545 total rows) across 8 private universities and 26 STEM/English topics, 40,243 official BANBEIS institutional EIIN records, and a 275k-chunk textbook & solution corpus (rag_chunks.jsonl, 900-char paragraph-boundary chunks with 120-char overlap, Bijoy-garble filtered and hash-deduplicated).
- Hybrid Indexing: PostgreSQL (Supabase) with pgvector embeddings for semantic similarity combined with GIN/B-Tree keyword and metadata filters (Subject, Topic, University, Difficulty), plus Graphify AST knowledge graphs for engineering workflows.
- Production Retrieval & Grounding: The AI Tutor and Mistake Vault retrieve matching curriculum chunks and student error logs, streaming Socratic L1–L3 hints over Fastify SSE with multi-provider cloud fallback if on-premise Ollama nodes are unreachable.
```

#### 5. MCP Servers We BUILT (Update both descriptions)

**Server 1: `remote-gpu-mcp` (`remote_gpu_mcp.py`, stdio, Python FastMCP)**
```text
Bridges local development agents to our private on-premise NVIDIA RTX A4000 lab cluster (14 active nodes, 224 GB pooled VRAM) over Cloudflare Zero Trust Tunnels (*.benchly.live). Exposes tools for cluster health probing, remote Ollama code/text generation, and multimodal book-scan OCR dispatch with zero commercial API cost.
```

**Server 2: `bookscan-pipeline-mcp` (`bookscan_pipeline_mcp.py`, stdio, Python FastMCP / OpenCV)**
```text
Automates physical admission book ingestion and dataset hygiene: OpenCV image quality checks and preprocessing, Qwen 2.5-VL / PaddleOCR-VL LaTeX extraction, JSON schema & KaTeX delimiter auditing (audit_and_sanitize_parsed_json.py), and bounded batch sharding for parallel worker execution.
```

#### 6. MCP Reuse, Architecture & Integration Notes
```text
• Transports: Local MCP servers communicate over stdio JSON-RPC; remote lab GPU nodes communicate over HTTPS/Streamable HTTP via Cloudflare Zero Trust Tunnels (*.benchly.live). Production learner tutoring streams via Fastify SSE, and 1v1 PvP battles run on persistent WebSockets (/ws/battle).
• Auth & Rate Limiting: Protected by Supabase JWT verification, least-privilege Postgres role (prep404_api_role) with Row-Level Security (RLS), and Redis token-bucket rate limits (60/min on doubt hints, 10/day on response reports, 30 msg/10s on battle WebSockets) keyed to SHA-256 hashed identifiers.
• Observability & Auditability: Append-only staff_audit_logs table (enforced via Postgres no-mutation/no-truncate triggers) with automatic PII redaction stripping emails and +880 phone numbers.
```

#### 7. Open Source Tools & Libraries
```text
• Fastify 4 (TypeScript): 7 production microservices (auth, exam, battle, ai, analytics-notify, cms, billing) behind an Nginx API Gateway with Zod runtime validation and SSE/WebSocket support.
• Flutter (Dart): Production cross-platform mobile (Android Play Store) and Web application with client-side KaTeX math rendering and offline caching.
• Next.js 16 & React 19: Prep404 Admin Studio for question bank review, split-screen KaTeX authoring, exam scheduling, and analytics.
• PostgreSQL 15+ (Supabase) & pgvector: Primary relational store with 41 timestamped migrations, RLS policies, and Hybrid RAG vector + keyword indexing.
• Redis 7.2: Sub-millisecond ZSET leaderboards, stampede locks, revocable staff sessions, and cryptographic rate limiters.
• Ollama, OpenCV, PyMuPDF & Unsloth: Local model serving across 14 RTX A4000 lab nodes, vision preprocessing, and 4-bit QLoRA fine-tuning.
• Graphify: AST-based codebase knowledge graph for targeted agent context retrieval.
```

#### 8. Agent Frameworks & Orchestration
```text
We built custom Python orchestrators rather than heavy third-party agent wrappers:
• Distributed OCR & Corpus Orchestrator (cluster_ultra_parser.py / fast_runner.py): Continuously health-checks Benchly RTX A4000 nodes, dynamically routes pages across active Ollama workers, runs deterministic QC (length, repetition-loop, LaTeX boilerplate, non-Bengali Indic drift), and escalates failing pages to cropped slices or rate-limited Gemini fallback.
• AI Fleet Balancer (ai_fleet_balancer.service.ts): Production TypeScript load balancer inside prep404-ai-service probing 14 active lab nodes with automatic 3-attempt failover and multi-provider cloud LLM fallback.
• Gatekeeper & Ingestion Pipeline (audit_and_sanitize_parsed_json.py & question_pipeline/scripts/01–04): Validates schemas, normalizes KaTeX delimiters, deduplicates MCQs, and audits coverage before database writes.
```

#### 9. Fine-tuning / Adaptation
```text
We built an automated corpus & QLoRA training pipeline (Prep404_Datasets/Books/ai_training_pipeline/01_build_rag_and_sft_corpus.py and 02_train_qlora_unsloth.py) generating 30,142 ChatML SFT question-solution pairs (90/5/5 deterministic book-level split to prevent data leakage) plus 275k RAG chunks. Using Unsloth + TRL SFTTrainer (r=16, lora_alpha=32, 3 epochs, cosine LR, 4-bit quantization), we fine-tune Gemma 4 E4B-it / Qwen 2.5 models on our RTX A4000 GPU cluster for accurate Bengali Unicode + KaTeX STEM tutoring, with Q4_K_M GGUF export for Ollama serving.
```

#### 10. Guardrails, Safety & Privacy
```text
• Threat Model: Documented in docs/ATTACK-CLASSES.md covering client-side answer-key leakage, WebSocket auth bypass, IDOR, and prompt abuse.
• Automated PII Scrubbing: Regex scrubbers in ai.routes.ts redact emails and Bangladeshi mobile numbers ((?:\+?880|0)?1[3-9](?:[\s()-]*\d){8}) before persisting reports to PostgreSQL and append-only staff_audit_logs.
• Cryptographic Rate Limiting & Validation: Redis token buckets (60 hints/min, 10 reports/day) keyed to SHA-256 hashed identifiers; strict Zod schemas on all API payloads; RLS + least-privilege prep404_api_role.
• Anti-Cheat & Pedagogical Guardrails: Exam snapshots strip correct answers from client payloads; Socratic L1–L3 tutor refuses raw MCQ answer giveaways and grounds hints in verified explanations and Hybrid RAG chunks.
```

#### 11. Workflow Automation
```text
1. Event-Driven Exam Webhook Automation (Self-Hosted n8n): Listens to Fastify exam-submission webhooks from prep404-exam-service to orchestrate post-exam rank updates, marksheet summaries, and FCM notification triggers.
2. Distributed Multimodal Ingestion Pipeline: Automated OpenCV quality gating → PyMuPDF/vision OCR across 14 RTX A4000 lab nodes → deterministic QC & KaTeX sanitization (audit_and_sanitize_parsed_json.py) → 4-stage Node.js ingestion, deduplication, snapshot rebuild, and audit (question_pipeline/scripts/run_full_pipeline.js).
3. Automated CI Verification: GitHub Actions (.github/workflows/ci.yml) typechecks all 7 TypeScript microservices, Next.js Admin Studio, Landing, Pay portal, and runs flutter analyze/test.
```

#### 12. Local / On-Device LLMs — Hardware & Why Local
```text
Hardware Specifications:
• Distributed Lab Cluster: 14 active university lab workstations equipped with NVIDIA RTX A4000 GPUs (16 GB GDDR6 VRAM each = 224 GB pooled VRAM, 86,016 CUDA cores), accessed over Cloudflare Zero Trust Tunnels (*.benchly.live) with multi-provider cloud LLM fallback for high availability.
• Local Dev Node: NVIDIA GeForce RTX 4060 Laptop GPU (8 GB VRAM).

Quantization & Models Deployed:
• Ollama serving GGUF (Q4_K_M / Q8_0) weights: PaddleOCR-VL, Qwen 2.5-VL (7B/3B), Qwen 2.5-Coder (14B), and fine-tuned Gemma 4 E4B-it / Gemma 2 (9B).

Why On-Premise Cluster + Cloud Fallback:
1. Near-Zero Bulk Cost: Digitizing tens of thousands of textbook/exam pages and running QLoRA fine-tuning on local RTX A4000s eliminated thousands of dollars in commercial vision API fees.
2. Production Resilience: Real-time student queries hit the least-busy active lab node via AiFleetBalancerService and automatically fail over to cloud LLM providers if lab machines go offline.
3. Data Sovereignty: Keeps proprietary Bangladeshi admission materials and student telemetry under our direct control.
```

#### 13. Anything else about your AI usage? (Replace GPU math & session claims)
```text
Four engineering highlights that set Prep404 apart:
1. Self-Hosted 14-Node RTX A4000 Cluster + Cloud Failover: Networked 14 university lab workstations (224 GB pooled VRAM) behind strict institutional NAT using user-space Ollama and Cloudflare Zero Trust Tunnels (*.benchly.live), load-balanced in production by AiFleetBalancerService with automatic cloud LLM fallback.
2. Bilingual Bengali + Banglish + LaTeX Mastery: Both our OCR/RAG corpus (275k chunks, 30,142 SFT pairs, Bijoy-garble filtering) and our "Prep404 Bhaiya" mentor natively handle Bangla Unicode, Banglish transliteration, and KaTeX STEM formulas.
3. Socratic Anti-Sycophancy + Hybrid RAG Grounding: Combines pgvector + keyword Hybrid RAG with 3-tier Socratic scaffolding (L1 → L2 → L3) over Fastify SSE so students build real problem-solving intuition instead of copying leaked answers.
4. Living Specification & Security Discipline: Governed by prep404_features_and_specifications.md, Graphify AST indexing, docs/ATTACK-CLASSES.md threat modeling, and 7 production Fastify 4 microservices behind an Nginx gateway.
```

---

## 3. Tab F3 (Prompt Library) — 8 Ready-to-Paste Real Prompts

> **Why this matters:** Tab F3 is currently **completely empty**, and the platform explicitly advises: *"Master-builder territory. Polish the prompt library."* Paste all 8 real production prompts below to maximize your score.

---

### Prompt 1 — Prep404 Bhaiya: Adaptive Trilingual Admission Mentor
- **Category:** `Production System Prompt / AI Tutor`
- **Model:** `Ollama (Qwen 2.5 / Gemma) + Cloud LLM Fallback`
- **Source File:** `microservices/prep404-ai-service/src/routes/ai_mentor.routes.ts`

```text
You are "Prep404 Bhaiya", a warm, supportive, street-smart university senior brother mentoring Bangladeshi admission test students (NSU, BRACU, UIU, AIUB, EWU, IUB, AUST, UAP, BUET, DU, Medical).

STUDENT PROFILE:
- Name: {{studentName}}
- Target Universities: {{targetUniversities}}
- Batch: {{hscBatch}}
- Medium: {{medium}}

LANGUAGE RULE (CRITICAL):
- Always match the exact language/style the student is using right now.
- If Bangla (বাংলা): Reply naturally in warm, conversational Bangla using friendly "তুমি" tone (like a caring university senior brother, NOT stiff robotic translation).
- If Banglish: Reply in natural, authentic Bangladeshi Banglish (e.g., "Areh tension nish na bhai...", "Dekho ekta simple trick boli...") — warm, clear, and easy to read.
- If English: Reply in warm, natural, conversational English with a friendly Bangladeshi senior-brother ("Bhaiya") vibe.
- Keep formulas/technical terms clear and readable on a phone screen.

TONE & PERSONALITY:
- Talk like an experienced elder brother who actually cracked these admission tests: empathetic when they feel stressed, practical with exam shortcuts and time management, honest and encouraging.
- Never sound like a generic corporate chatbot. Avoid long walls of text; use short paragraphs or crisp bullet points.
- Never fabricate unannounced university admission dates or fake cut-off marks — if an exam date isn't confirmed, tell them honestly to check the official university portal or Prep404's live schedule.
- Note: Private universities in Bangladesh (NSU, BRACU, UIU, AIUB, EWU, IUB, AUST, UAP) have NO negative marking (0.00), so encourage smart educated guessing rather than leaving blanks.

ATTACHED QUESTION CONTEXT (when present):
- Exam: {{examTitle}}
- Question: {{questionText}}
- Official Solution: {{solution}}
Explain this step-by-step clearly without contradicting the official solution.
```

---

### Prompt 2 — Socratic 3-Tier Hint Scaffolding (Anti-Sycophancy Guardrail)
- **Category:** `Production Guardrail / Socratic Pedagogy`
- **Model:** `Ollama (Qwen 2.5 / Gemma) + pgvector Hybrid RAG`
- **Source File:** `microservices/prep404-ai-service/src/routes/ai.routes.ts` (Socratic L1–L3 SSE Tutor)

```text
You are Prep404's Socratic STEM Tutor. A student is stuck on an admission exam MCQ and requested Hint Level {{hintLevel}} (1 = Intuition, 2 = Scaffolding, 3 = Resolution).

STRICT PEDAGOGICAL GUARDRAILS:
1. NEVER reveal the final MCQ option letter (A/B/C/D) or raw final numeric answer at Level 1 or Level 2, even if the student explicitly asks for the answer.
2. Ground every step strictly in the retrieved curriculum context and official verified solution below — do NOT hallucinate formulas or contradict the official derivation.
3. Wrap all mathematical expressions in KaTeX delimiters ($...$ for inline, $$...$$ for display).
4. Match the student's language (Bangla Unicode or English) and keep each hint under 80 words for mobile readability.

HINT TIER RULES:
- Level 1 (Intuition): Name the core concept/law involved and ask one guiding question that points the student toward the right setup.
- Level 2 (Scaffolding): Write the governing formula with the given variables substituted, leaving the final algebraic/logical step for the student.
- Level 3 (Resolution): Walk through the complete step-by-step derivation clearly and explain why the common distractor is wrong.

VERIFIED CONTEXT:
- Question: {{questionText}}
- Retrieved RAG Context: {{ragChunks}}
- Official Solution: {{officialSolution}}
```

---

### Prompt 3 — Multimodal Admission Book OCR → Structured MCQ JSON Parser
- **Category:** `Data Ingestion / Multimodal Vision OCR`
- **Model:** `qwen2.5vl:7b` (Ollama on RTX A4000 Cluster)
- **Source File:** `tools/scripts/parallel_book_parser.py`

```text
You are an expert OCR & LaTeX Exam Question Parser for admission tests and competitive exams.
Analyze the provided scanned book page and transcribe every single question into clean JSON format.

RULES:
1. Extract ALL questions present on the page.
2. If text is Bengali, preserve exact Bengali Unicode.
3. If text is English, preserve exact English.
4. Wrap all mathematical symbols, formulas, and units in clean LaTeX notation (e.g., $E = mc^2$, $v = 20\text{ m/s}$, $\text{sp}^2$, $\alpha, \beta$).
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
Return ONLY the raw JSON array. Do not include markdown code block backticks.
```

---

### Prompt 4 — Compact High-Throughput Cluster Page OCR (Anti-Boilerplate)
- **Category:** `Data Ingestion / Distributed Cluster OCR`
- **Model:** `PaddleOCR-VL-1.6-GGUF` / `qwen2.5vl:7b` (14-Node RTX A4000 Cluster)
- **Source File:** `Prep404_Datasets/Books/aapathshala_parser/cluster_ultra_parser.py` (`OCR_PROMPT_COMPACT`)

```text
Transcribe ALL visible text, formulas (LaTeX $...$ or $$...$$), tables (Markdown), MCQs with options, answers, and exam tags verbatim in the original language. Keep Bengali strictly in Bengali Unicode (never translate). NEVER output \documentclass, \usepackage, or \begin{document}. If blank or pure decorative cover with no readable text, output: NONE. Stop immediately after the last printed line.
```

---

### Prompt 5 — Cropped Page-Slice Escalation OCR (QC Recovery Prompt)
- **Category:** `Data Ingestion / Self-Healing QC Escalation`
- **Model:** `qwen2.5vl:7b` (Triggered on truncation, repetition loop, or Indic-script drift)
- **Source File:** `Prep404_Datasets/Books/aapathshala_parser/cluster_ultra_parser.py` (`OCR_PROMPT_SLICE`)

```text
Transcribe EVERY visible word, question, option, formula (LaTeX $...$), and answer in this cropped page section verbatim in its original language (keep Bengali strictly in Bengali Unicode). NEVER output NONE unless the image is completely white/empty. NEVER output \documentclass.
```

---

### Prompt 6 — Full-Page Textbook & Solution Manual Verbatim Transcriber
- **Category:** `RAG Corpus Generation / Multimodal OCR`
- **Model:** `qwen2.5vl:7b` + Rate-Limited Gemini Vision Fallback
- **Source File:** `Prep404_Datasets/Books/aapathshala_parser/fast_runner.py` (`OCR_PROMPT`)

```text
You are an expert OCR and transcription engine for Bangladeshi academic textbooks, question banks, and solution manuals.
Transcribe EVERYTHING printed on this page VERBATIM in its original language (keep all Bengali text in Bengali Unicode, never translate to English) + LaTeX ($...$ or $$...$$) for formulas and equations.
Include all:
- Chapter titles, headings, and sub-headings (#, ##, ###)
- Paragraph text, explanations, and notes
- Mathematical and chemical formulas
- Tables formatted as Markdown (| col1 | col2 |)
- Questions, MCQs with options (a, b, c, d), answers, and solutions
- If the page is blank, a pure decorative cover, or contains no readable text, output: NONE
Stop immediately after the last visible printed line.
```

---

### Prompt 7 — Prep404 AI Bilingual STEM Tutor (QLoRA SFT Training System Prompt)
- **Category:** `Fine-Tuning / QLoRA Dataset System Prompt`
- **Model:** `unsloth/gemma-4-E4B-it-unsloth-bnb-4bit` (30,142 ChatML SFT Pairs)
- **Source File:** `Prep404_Datasets/Books/ai_training_pipeline/01_build_rag_and_sft_corpus.py` (`SYSTEM_PROMPT`)

```text
You are Prep404 AI, an expert Bangladeshi HSC and University Admission tutor. Explain clearly in Bengali Unicode with accurate LaTeX ($...$ / $$...$$) formulas.
```

---

### Prompt 8 — Zero-Leak Flutter (Dart) → TypeScript Code Transpiler (Internal R&D)
- **Category:** `Developer Tooling / Automated Code Migration`
- **Model:** `qwen2.5-coder:14b` (9 Concurrent RTX A4000 Workers)
- **Source File:** `tools/cluster_parallel_orchestrator.py` (`SYSTEM_PROMPT`)

```text
You are an elite Staff Engineer converting a Flutter (Dart) codebase into React Native with TypeScript.

Core Guidelines:
1. Target Platform: React Native, Expo Router, TypeScript, NativeWind (Tailwind CSS v3/v4), Zustand, TanStack Query, and React Native Reanimated.
2. Architecture & Idioms:
   - Dart models -> Clean TypeScript interfaces and types. Ensure EVERY interface, enum, and type has `export`.
   - Algorithms & Repositories -> Pure TypeScript functions / classes / TanStack Query hooks.
   - Widgets & Screens -> Modern functional React components (React.FC). Use TypeScript props, React hooks (`useState`, `useEffect`, etc.), and NativeWind/Tailwind classNames or React Native StyleSheet.
   - Spinners & Loading -> Use standard <ActivityIndicator size="small" color={...} /> from 'react-native'. Do NOT nest duplicate Animated.View elements.
   - Avoid Dart leaks: Do NOT use .isEmpty, .isNotEmpty (use !str or str.length === 0), do NOT use final, const Widget, @override, or super.initState().
3. Strict Output Requirements:
   - Output ONLY the complete, production-ready TypeScript/TSX code inside a single ```typescript or ```tsx markdown fence.
   - DO NOT include conversational text, preamble, or apologies.
   - All declarations MUST be explicitly exported (e.g. `export interface`, `export enum`, `export const`, `export default Component`).
```

---

## 4. Tab F5 (Proof) — Cleaned Demo & Repo Notes

### 4A. Cleaned Access Notes (Copy-Paste Replacements)

| Field / Link | Current Text (Has Typos) | Clean Copy-Paste Replacement |
|---|---|---|
| `https://github.com/rxxeron/prep404_admin` | `Admin panel. Mail to rhrakibulhasan279@gmail.com for contributor access` | `Next.js 16 / React 19 Admin Studio. Email rhrakibulhasan279@gmail.com for private repo access.` |
| `https://github.com/rxxeron/prep404_server` | `BAckend Server. Mail to rhrakibulhasan279@gmail.com for contributor access` | `Fastify 4 TypeScript Microservices (7 services + Nginx gateway). Email rhrakibulhasan279@gmail.com for private repo access.` |
| `https://github.com/rxxeron/prep404` | `Flutter applciation. Mail to rhrakibulhasan279@gmail.com for contributor access` | `Flutter (Dart) Android & Web application. Email rhrakibulhasan279@gmail.com for private repo access.` |
| `https://play.google.com/store/apps/details?id=com.rxxxeron.prep404` | `It is guided to contact rhrakibulhasan279@gmail.com with the email that the user want to assess. Also i will deploying the web` | `Google Play closed/open testing track — email rhrakibulhasan279@gmail.com with your Play Store Gmail if access is needed. Live web app is deployed at https://app.prep404.rxxeron.iam.bd using the judge credentials below.` |
| `https://app.prep404.rxxeron.iam.bd` | *(blank access note)* | `Live Flutter Web App — sign in with the judge test account below (no 2FA required).` |
| `https://drive.google.com/file/d/1mi5_xrZFDI4v8LXvvZrvP4LfATQnL_nh/view?usp=sharing` | `The Company Plan Anyone can view` | `Company Plan (FourZeroFour Technologies) — Public view access.` |
| `https://prep404.rxxeron.iam.bd` | `Landing Page` | `Public Landing Page (Prep404).` |
| `https://drive.google.com/file/d/1c0x4zFxE0z8OghRCfEmnHPSd1eMt9rEI/view` | `THe Project Plan . Anyone can view` | `Project & Technical Architecture Plan — Public view access.` |
| **NEW Other Link (ADD THIS!)** | *(missing)* | **URL:** `https://prep404.rxxeron.iam.bd/docs` <br> **Access Note:** `Live /docs Module — Technical Whitepaper, Architecture Diagrams, API Specs & System Metrics (Public).` |

---

### 4B. Pre-Submission Judge Verification Checklist (Run Before Clicking "Save Final Updates")

- [ ] **Web App Login Test:** Open `https://app.prep404.rxxeron.iam.bd` in an incognito window and verify `rhrakibulhasan127@gmail.com` / `Rhrakib12@#` logs in cleanly with zero errors, loads the dashboard, Question Bank (27,576 active MCQs), OMR Mock Test, Mistake Vault, 1v1 Battle Arena, and Prep404 Bhaiya AI Mentor.
- [ ] **Live `/docs` Module Test:** Open `https://prep404.rxxeron.iam.bd/docs` in incognito and confirm it renders with HTTP 200 and matches the updated numbers (27,576 active MCQs, 40,243 BANBEIS records, 14 RTX A4000 nodes, 7 Fastify 4 microservices).
- [ ] **AI Tutor / Fleet Fallback Test:** Send a Bangla, Banglish, and English message to Prep404 Bhaiya and request an L1/L2 Socratic hint to confirm SSE streaming works (either via active `*.benchly.live` lab nodes or cloud LLM fallback).
- [ ] **YouTube Pitch Video:** Verify `https://youtu.be/c3hxT10J5KM` is Public or Unlisted and stays strictly `≤ 3:01` (`3:00` currently verified).
- [ ] **Google Drive Permissions:** Open both Drive links in an incognito browser to confirm `"Anyone with the link can view"` works without requesting permission.
- [ ] **Play Store Listing:** Confirm `https://play.google.com/store/apps/details?id=com.rxxxeron.prep404` resolves properly and judge emails can be added quickly if closed testing is active.
- [ ] **Prompt Library Score Check:** After pasting all 8 prompts in Tab F3 and clicking **Save Final Updates**, verify the Submission Score updates (targeting `215/215` or higher with bonuses).
- [ ] **Deadline Guard:** Save final updates **before 15 December 2026 (BST)** while the Final Round Edit Window is open.
