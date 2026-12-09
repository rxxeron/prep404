# Prep404 — CloudCamp Submission Truth Audit & Fix Plan

**Audit date:** 9 Dec 2026 · **Fix deadline:** 11 Dec 2026 (the edit window closes 15 Dec BST; Congress Day is 26 Dec)
**Sources checked:** the 5 saved submission pages in `Cloudcamp Submission/` against the Flutter app (`lib/`), the 12 microservice submodules (`microservices/`), `tools/`, `remote_ai_service/`, `Prep404_Datasets/`, and the public links.
**Method:** I read the code. Nothing was run, except HTTP and DNS checks on the submitted links.

Verdicts: ✅ true · 🟡 partly true or overstated · ❌ not true today

---

## ★ Status update (9 Dec, evening): what has now been built (uncommitted)

| Claim | Before | Now | Proof |
|---|---|---|---|
| No credentials needed / guest | ❌ | ✅ code done | "Explore as Guest" → Supabase anonymous user via `POST /api/v1/auth/guest` (rate-limited), 24h expiry, upgrade screen. `guest_session_service.dart`, `guest.routes.ts`, migration `20261210_guest_mode.sql`. **Needs the Supabase toggle (see below).** |
| Socratic L1→L3 AI tutor, streamed | 🟡 (canned) | ✅ | The app calls `doubt-solver` over SSE (`ai_socratic_tutor.dart`, `socratic_tutor_sheet.dart`), with a source label on every hint. The offline fallback is honestly labelled. Bhaiya chat sends `mode: socratic` + tier. 19 unit tests pass. |
| Hints grounded / refuses to give the answer | ❌ | ✅ | Ground-truth block in the prompt; streaming answer-leak guard (`answer_leak_guard.ts`, EN/Bangla/Banglish); `is_correct` no longer leaked to the LLM. Tested. **Still don't claim "100% / zero hallucination"; say "grounded + answer-leak guard".** |
| AI hints reportable | ❌ | ✅ | `response_id` stored in Redis for 24h; reports by id, one per response. |
| Hint limit per user (SHA-256) | 🟡 | ✅ | Keyed by user id; JWT required (guests count). |
| PII redaction before LLMs | 🟡 | ✅ | `pii_redaction.ts`, applied to doubt-solver + mentor prompts, history and RAG query. ATTACK-CLASSES §1/§2 updated. |
| `KEEP_ALIVE=-1` | 🟡 | ✅ | `OLLAMA_KEEP_ALIVE` env, default -1. |
| Compete around your level | ❌ | ✅ | Elo (K=32), ±150 window widening by +100 every 5 s; `battle_ratings` migration; ranked 1v1 only. Test passes. |
| n8n: secret, rank reindex, FCM | 🟡 | ✅ | Secret check (401), leaderboard refresh endpoint `/internal/v1/leaderboard/exam/:id/refresh`. |
| Mistake Vault spaced repetition | 🟡 | ✅ (on-device) | Wrong answers become FSRS "Again" cards; "Due for review today" section + review session. FSRS-4.5 label fixed. Still not synced across devices. |
| Structured bank: subject → chapter → topic | 🟡 (hardcoded) | ✅ | New `GET /api/v1/curriculum/subjects/:id/chapters` with real counts; topic filter passed through; slug/UUID query bug fixed. |
| Deterministic UUIDs + KaTeX balance | 🟡 | ✅ | uuid5, `$`/brace checks, schema checks, fails on error. Full-data dry run: 4,724 errors (4,463 are duplicate ids in the BRACU aggregate files): **clean these data issues before claiming "validated corpus"**. |
| Projection-profile auto-rotation | 🟡 | ✅ | `tools/scan_orientation.py` (0/90/180/270 + ±10° deskew). Synthetic tests 100%; on real phone photos about 5–8% are likely 180° flips (documented). |
| Golden OCR benchmark | ❌ | 🟡 tooling only | `make_golden_candidates.py` + `eval_ocr_golden.py`. **Humans must verify about 30 pages**, then report the real accuracy number. |
| Grading bug (found during the work) | — | fixed | Client-side option shuffling relabelled A–D and broke server grading in practice and on the preloaded-question exam path. Shuffle removed there. |

**Verification run:** `tsc --noEmit` OK in ai, auth, battle and exam services. `npm test` passes in ai, battle and exam. n8n JSON parses. 44 pytest tests pass for the pipeline tools. All new Flutter tests pass. The full Flutter suite still has 34 failing tests. They all expect UI text or layout that no lane changed (profile-settings "Upgrade"/"Continue with Google", bottom-nav overflow, onboarding medium step, the academic-calculation and roadmap unit tests). At HEAD, 9 of those test files didn't even compile, so they had been hidden. **Not run against a live DB, Redis, Ollama or Supabase.**

**Still needs you (nobody can do these from the code):**
1. Supabase → Auth → enable **anonymous sign-ins**; raise the anonymous rate limit; optionally enable manual linking.
2. Run the migrations (`node microservices/prep404-infra/db/run_migrations.js`): guest mode, battle Elo, pgvector, notification RLS.
3. Set the env vars `LEADERBOARD_REFRESH_SECRET`, `N8N_WEBHOOK_SECRET`, and optionally `OLLAMA_KEEP_ALIVE` and `AI_DOUBT_SOLVER_REQUIRE_AUTH`. Re-import the n8n workflow.
4. Deploy: the web app at `app.prep404.rxxeron.iam.bd` (DNS + hosting); redeploy the landing page; a signed APK or Play listing; GitHub access for judges.
5. GPU: run `embed_rag_chunks.py` and the QLoRA run (Lane B4/B5). Have people verify the 30 golden pages.
6. **Commit and push** the main repo and each submodule.

---

## 0. Emergency: judges cannot open the demo (fix first)

| Submitted link | What happens today | Fix | Effort |
|---|---|---|---|
| `https://app.prep404.rxxeron.iam.bd` (the only "Demo/Live" link) | ❌ **The DNS name does not exist.** | Deploy `flutter build web` (Firebase Hosting, Cloudflare Pages or GH Pages), then add a CNAME for `app.prep404`. Point the build at the live API with `--dart-define API_HOST=...`. The app defaults to `127.0.0.1:4040` (`lib/core/config/app_config.dart:60-100`). | 3–4 h |
| `https://prep404.rxxeron.iam.bd` | ❌ GitHub Pages returns **404** and the **TLS certificate name is wrong**. The root workflow `.github/workflows/deploy-pages.yml` builds `./landing/out`, a folder that does not exist. | Redeploy from `microservices/prep404-landing` (it has `public/CNAME` and its own deploy workflow). In repo Settings → Pages, re-enter the custom domain and tick "Enforce HTTPS". | 1 h |
| Play Store `id=com.rxxxeron.prep404` | ❌ 404: the listing is not public. | Either publish an open-testing track, or replace the link with a signed APK on Drive. | 30 min (APK) |
| GitHub `rxxeron/prep404`, `prep404_server`, `prep404_admin` | ❌ All 404: private, or the names are wrong. The real repos are `prep404-admin`, `prep404-*-service` and so on. **There is no `prep404_server`.** | Make the repos public, or add judge access. Correct the URLs to the real submodule repos. | 30 min |
| "No credentials required" | ❌ Every logged-out user is sent to `/auth` (`lib/core/routing/app_router.dart:146`). The "Explore as Guest" string exists but is never used. | Short term: create a throw-away **judge demo account** and enter it in "Test credentials". Better: wire up a real guest mode (see A2). | 15 min / 4 h |

**Until these are fixed, every other claim is unverifiable to a judge.**

---

## 1. Claim-by-claim verdicts

### Product claims (Overview / Solution)

| Claim | Verdict | Reality |
|---|---|---|
| Mock tests with timer, scoring and −0.25 negative marking | ✅ | Real. Grading is server-side (`exam-service/src/services/exam_scoring.service.ts`). |
| Real-time 1v1 battle over WebSockets | ✅ | Real. Authenticated, rate-limited and has private rooms. In-memory state, so single instance only. |
| Answer keys stripped from client payloads | ✅ | Real (`public_exam.routes.ts`, `exam_session.routes.ts`). The printable OMR pack sends the key on purpose. |
| RLS, least-privilege DB role, append-only `staff_audit_logs` | ✅ | Real. |
| Admin Studio review queue (human-in-the-loop) | ✅ | Real. Next **16** (not 15). The "batch import" is a client-side loop. |
| BANBEIS institution search in onboarding | ✅ / 🟡 | The wiring is real. **39,223** does not match local data (32,068 or 40,243 records). Quote the live DB count. |
| Structured question bank (subject → chapter → topic) | 🟡 | Subjects and universities load live. **The chapter directory is hardcoded**, with made-up counts (`subject_chapter_directory_screen.dart:40-240`). The topic is ignored. |
| Tracks: Bangla/English Medium, SAT/GRE/GMAT/CAT, BCS/bank jobs | ❌ | Only 8 private-university admission tracks plus STEM/English topics exist. The others are roadmap. |
| AI Tutor: Socratic L1→L2→L3, streamed | 🟡 | The **server** endpoint is real (`ai-service .../ai.routes.ts:73`). The **Flutter app never calls it**: the practice tutor slices the stored hint text to look like streaming (`ai_socratic_tutor.dart:18-38`). The Bhaiya chat is a real LLM, but it never sends Socratic mode. |
| Mistake Vault with spaced repetition | 🟡 | The vault is real (server SQL), and FSRS maths exists. **The vault never uses FSRS.** No due-review queue reads FSRS, and FSRS state is stored only locally. |
| Human mentoring | ❌ | No feature. "Mentor" means the AI chat only. |
| Peer matching "around their own performance level" | ❌ | Matching is by university/program only. There is no rating or ELO. |
| Pre-verified hints, "100% accuracy, zero hallucination" | ❌ | The **primary** path is a live LLM (Ollama, then cloud). Authored hints are only the last fallback, and LLM hints can't be reported. |

### AI Detail Usage claims

| Claim | Verdict | Reality |
|---|---|---|
| 25,719 verified questions / 60 books / 3,345 pages | 🟡 | The repo's own audit says **27,576 active MCQs (29,545 rows)**, covering 8 private universities. 13 of the 60 sources are unparsed. There are 3,482 scan images. |
| 582 parsed batch JSON files | ❌ | There are actually **1,018** `batch_*.json` files (2,061 JSONs in total). |
| MCP servers built: `remote-gpu-mcp`, `bookscan-pipeline-mcp` | 🟡 | The code is real (`tools/mcp/*.py`). It is **untracked in git**, has no client config and no run logs. |
| `cluster_parallel_orchestrator.py`, supervisor over 9 GPU workers | 🟡 | It exists, but it is a round-robin thread pool. Its output folder `apps/mobile` does not exist. |
| Flutter → React Native / Expo SDK 52 transpilation, 40+ files, `tsc` gate | ❌ | **`apps/mobile` does not exist** anywhere, including git history. |
| QLoRA fine-tune (Gemma 2 9B / Qwen2.5-VL) on A4000 cluster | ❌ | The only training log (Gemma-4-E4B on an RTX 4060) crashed with OOM and no loss steps. There is no adapter or GGUF. The Modelfile points at a missing file. |
| L1/L2/L3 Socratic hint dataset of 25,719 items | ❌ | The SFT data is real (30k Q&A pairs) but has no tiered hints. |
| 100-page golden OCR benchmark | ❌ | Does not exist. |
| Audit script: deterministic UUIDs, KaTeX balance check | 🟡 | It uses random `uuid4` and does no `$` balance check. |
| OpenCV: blur, shadow removal, spread split, **projection-profile rotation** | 🟡 | The first three are real. Rotation is a fixed 90° turn. |
| Phone scanner over WiFi | ✅ | Real (`scanner_tools/*/server.py`). |
| pgvector hybrid RAG on questions | 🟡 | pgvector is on `rag_chunks` (275k textbook chunks) only, not on questions. The migration and script are untracked from 9 Dec, with **no evidence embeddings were generated**. Only the mentor chat uses RAG. |
| "Agentic multi-step retrieval" for the Mistake Vault | ❌ | Plain SQL. |
| Fastify 5 | ❌ | Fastify **4.29**. |
| Redis rate limits keyed by SHA-256 user ID | 🟡 | Report limits use the hashed user ID. **Hint limits use the hashed IP.** |
| Redis ZSET **national** leaderboard | 🟡 | ZSETs are per exam. The national board is Postgres. |
| PII redaction | 🟡 | Applies to stored reports only, **not to prompts sent to LLMs** (contradicts ATTACK-CLASSES §1). |
| n8n: submission → rank reindex → marksheet → FCM | 🟡 | One 4-node workflow (untracked). No rank reindex, no shared-secret check, off by default. FCM itself is real. |
| `OLLAMA_KEEP_ALIVE=-1`, persistent VRAM | 🟡 | Only a manual setup note. The code sends `keep_alive: '30m'`. |
| Phoenix mascot rigged via Blender MCP | ❌ | No Phoenix in the app; the assets are a panda (and the mascot is deliberately kept out of the UI). |
| Token savings "75%" / "40%" | ❌ | Never measured. |
| Spec-driven AI-DLC: `.agents/rules`, PRD, living spec, graphify | ✅ | Real (the PRD is at `tools/tasks/`, not `docs/`). |
| ATTACK-CLASSES threat model | ✅ / 🟡 | Mostly matches the code. §1 (redaction) and §2 (user-keyed limits) are overstated. |
| 34-node A4000 lab cluster | ⚪ | Can't be verified from the repo. Worker hostnames are hardcoded. Keep it only if you can show it live. |
| Checkbox lists (LLMLingua, Caveman, Codeburn, speculative decoding, Self-RAG, CRAG, HyDE, rerankers, Graph RAG, LangGraph, CrewAI, Hermes…) | ❌ | None of these appear in the code. Untick everything you can't point to. |

> Note on `docs/cloudcamp_submission_updates.md`: that guide calls the model names "Claude Fable 5.1 / Fable 5.2 / Opus 5.5" fabricated. Fable 5.2 and Opus 5.5 **are real current Claude models**. If you used them, keep them. Only remove model names you did not actually use.

---

## 2. Plan: make the lies true by 11 Dec

Ordered by **judge impact ÷ effort**. The team has 4 people, so items are split into parallel lanes. Times are rough estimates for one developer.

### Lane A — Demo access (Day 1, morning). Without this nothing else counts.
| # | Task | Makes true | Est. |
|---|---|---|---|
| A1 | Deploy the Flutter web build to `app.prep404.rxxeron.iam.bd` (DNS CNAME + hosting + API `dart-define`). Make sure the backend stack is reachable over HTTPS. | "Live demo" | 3–4 h |
| A2 | Wire up a **real guest mode**. Show the "Explore as Guest" button on the auth screen. The backend auth-service issues a short-lived guest JWT. The router allows guest access to practice, exams, battle-vs-bot and the tutor. **Fallback:** a judge demo account in the credentials field. | "No credentials required" | 4 h (15 min fallback) |
| A3 | Fix the landing site's GH Pages cert and 404. Upload a signed APK and replace the Play link. Make the repos public or grant access, and fix the repo URLs. | Links work | 2 h |
| A4 | **Commit and push all untracked work** in the main repo and submodules: `tools/mcp/`, `embed_rag_chunks.py`, `run_qlora_a4000.py`, the Modelfile, the pgvector + RLS migrations, `n8n/`, the RAG and cloud-fallback services. Check that no secrets are included. | Judges can see the code | 1 h |

### Lane B — The AI claims (Days 1–2). The biggest score items ("AI-Native Build 109/110").
| # | Task | Makes true | Est. |
|---|---|---|---|
| B1 | Point the Flutter practice tutor (`ai_socratic_tutor.dart`) at `POST /api/v1/ai/doubt-solver` over SSE, with L1/L2/L3 tier buttons. Keep the authored hint as an offline fallback. | "Socratic L1→L3 AI tutor, streamed" | 4–5 h |
| B2 | Make the Bhaiya chat send `mode: 'socratic'` when opened from a question. | Same | 1 h |
| B3 | Make the AI grounded and reportable. Inject the authored hint and solution into the prompt as ground truth. Add a server-side check that rejects output containing the correct option letter or text. Let LLM hints be reported (stop requiring a match with authored text). Then reword the claim to "grounded in verified solutions", dropping "100% / zero hallucination". | Honest "grounded hints" + "refuses to give answer" | 3 h |
| B4 | Run `embed_rag_chunks.py` over a curated subset (for example, 20–30k chunks from the books you actually cover) with `nomic-embed-text` on the GPU. Record the row count. Also add an `embedding` column on `questions` and embed the 27k active questions for "similar question" retrieval. | "pgvector hybrid RAG" | 4–6 h (mostly GPU time) |
| B5 | **Fine-tune (risky, start Day 1).** (1) Generate an L1/L2/L3 hint dataset for about 2–3k questions from the existing solutions, using a local Qwen with the JSON schema. (2) Run QLoRA on Qwen2.5-7B with `run_qlora_a4000.py` on **one A4000** (2–4 h). (3) Export the GGUF, fix the Modelfile `FROM`, and serve it on Ollama as `prep404-socratic`. Keep the loss log and `trainer_state.json` as proof. **If it isn't done by Day 2 noon, reword the claim to "dataset prepared, training in progress".** | "QLoRA fine-tuned Socratic tutor" | ~1.5 days elapsed |
| B6 | Build a golden OCR benchmark of **30 pages** (not 100): hand-verify their JSON and add `tools/eval_ocr_golden.py` to report field accuracy. Then claim "30-page golden set, X % accuracy" with the real number. | "Golden benchmark" | 5 h (split across 2 people) |

### Lane C — Learning-loop truth (Day 1–2)
| # | Task | Makes true | Est. |
|---|---|---|---|
| C1 | Make the Mistake Vault use FSRS. When a question is answered wrong, create an FSRS card for it. Add a **"Due for review today"** section to `mistake_vault_screen.dart` built from `FsrsStorageService.allStates`. Ratings update the card. Optionally sync cards to the server (`/api/v1/user/vault/fsrs`). | "Mistake Vault with spaced repetition" | 4–5 h |
| C2 | Replace the hardcoded chapter directory with server data. Use `fetchDirectoryMetadata`, or add a chapters endpoint, and pass `topicId` into the practice filter. | "Structured question bank" | 3–4 h |
| C3 | Skill-banded matchmaking. Store a simple Elo per user (from battle results). In `real_battle.gateway.ts`, match queue entries within ±200 Elo, widening after 10 s. | "Compete around your level" | 4 h |
| C4 | Fix the `negativeMarks` default inconsistency (0.5 vs 0.25) in `lib/core/models/question.dart:67`. | Correctness | 10 min |

### Lane D — Small backend truths (half a day in total)
| # | Task | Est. |
|---|---|---|
| D1 | Hint rate limit: key it by the hashed **user ID** when a JWT is present, falling back to IP. | 1 h |
| D2 | Run the PII-redaction function on **prompts** in `doubt-solver` and `ai_mentor` before they reach any LLM. | 1 h |
| D3 | n8n: check `x-prep404-webhook-secret` in the workflow. Add a "rank reindex" HTTP node calling the battle or exam leaderboard refresh. | 1–2 h |
| D4 | Audit script: use `uuid5(namespace, source+page+qno)` for deterministic UUIDs. Add a `$` delimiter balance check that fails the batch. | 1 h |
| D5 | Add projection-profile auto-rotation (0/90/180/270 by row-variance) to `bookscan_pipeline_mcp.py`. | 1–2 h |
| D6 | Set `keep_alive: -1` in the code (`ai.routes.ts:160`, `ai_mentor.routes.ts:470`) and as an env var in compose. | 15 min |
| D7 | Measure the token saving once: compare graphify-query context with full-file context on 5 tasks, and report the real %. | 2 h |

### Lane E — Cannot be made true by 11 Dec: **reword or remove** (Day 2 evening, in the edit window)
| Claim | Replace with |
|---|---|
| React Native / Expo transpilation into `apps/mobile` | Remove. If the transpile scripts are kept, call them a "transpilation experiment (scripts only)". The shipped app is Flutter. |
| Human mentoring | "AI mentor + human escalation via in-app support tickets and content reports" (both exist). Human mentors go on the roadmap. |
| GRE/GMAT/CAT/BCS/bank tracks, Bangla/English Medium banks | "Live today: 8 private-university admission tracks + STEM/English topics. Roadmap: …" (the text in `cloudcamp_submission_updates.md` Edit 1A is good). |
| Phoenix mascot / Blender MCP | Remove. |
| Optical OMR scanning | "Printable OMR pack with QR session linking and fast tap-entry grading". |
| "Agentic multi-step retrieval" for the Vault | "SQL-driven weak-topic analysis". |
| Fastify 5 / Next 15 | Fastify 4 / Next 16. |
| National Redis ZSET leaderboard | "Per-exam Redis ZSET leaderboards; national leaderboard in Postgres". |
| 582 batches / 25,719 Qs / 39,223 EIIN | 1,018 batches / 27,576 active MCQs / live DB EIIN count (run `SELECT count(*)`). |
| 34-node cluster, 320 GB VRAM | Keep **only** if you can show it (a screenshot of `remote_gpu_health_check` output). Otherwise use "up to 9 concurrent A4000 workers". |
| Unused checkboxes (LLMLingua, Caveman, Codeburn, Self-RAG, CRAG, HyDE, rerankers, LangGraph, CrewAI, Hermes, BMAD, Spec-Kit, …) | Untick them. |

---

## 3. Two-day schedule (4 people)

| | Rakibul (lead) | Refat | Naseh | Rifah |
|---|---|---|---|---|
| **10 Dec AM** | A1 web deploy + DNS | B5 step 1: generate hint dataset (GPU) | A3 links, APK, repos + A4 commits | C4, then C2 chapter directory |
| **10 Dec PM** | A2 guest mode | B5 step 2: start QLoRA run · B4 embeddings | B1 tutor → doubt-solver SSE | C1 FSRS Mistake Vault |
| **11 Dec AM** | B3 grounding + answer-leak guard | B5 step 3: GGUF + Ollama serve (or reword) | B2 + D1, D2, D6 | B6 golden set (30 pages) |
| **11 Dec PM** | End-to-end smoke test on the **public URL** as a judge would | D3, D4, D5 | C3 Elo matchmaking | D7 token measurement |
| **12–14 Dec** | Lane E rewrite of the submission text with the real numbers, then "Save Final Updates" before **15 Dec BST** | | | |

**Definition of done for each claim:** a judge with only the public links can see it working, *or* open the committed file that proves it, and every number in the text equals a number you can reproduce from the DB or files.
