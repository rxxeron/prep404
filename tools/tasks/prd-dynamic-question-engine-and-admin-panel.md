# PRD: Dynamic Question Setting Engine & Admin Management Studio

## 1. Introduction / Overview

In private university admission preparation (NSU, BRACU, IUB, AUST, UIU), static question sets cause rapid answer memorization, cheating in online mock tests, and stagnant learning outcomes. If every student receives the exact same questions with options in identical order ($A, B, C, D$), practice tests fail to measure genuine competency and add zero long-term educational value.

This project delivers an end-to-end **Dynamic Question Setting Engine** and a **Web-Based Admin Studio** (`/admin`), integrated with the Fastify backend (`prep404-backend`), **Self-Hosted AWS Lightsail PostgreSQL 18** database (**Supabase is Auth-only — never used for PostgreSQL**), Redis real-time telemetry, and the Flutter student mobile application (`/lib`). 

The system enables faculty administrators to author KaTeX-rendered questions, generate AI-powered question variants, assemble dynamic exams from rule-based blueprints (with option shuffling and randomized question pooling), deploy timed university mock tests with 1 click, and evaluate student attempts server-side with anti-cheat verification.

---

## 2. Goals

- **Eliminate Static Rote Memorization:** Ensure every exam attempt delivers dynamically selected questions and cryptographically randomized option orders per student.
- **Faculty Authoring Studio:** Provide a Next.js 16 web dashboard with side-by-side KaTeX rendering, university blueprint mapping, and bulk upload capability.
- **AI Question Variant Generator:** Allow faculty setters to clone existing past-paper questions into fresh, mathematically equivalent variants with 1 click.
- **University Blueprint Engine:** Configure exam rules per university and faculty (e.g., NSU SEPS: 50% Quantitative, 30% English, 20% GK; negative marking: $-0.25$).
- **Server-Side Anti-Cheat & Evaluation:** Grade all mock tests on the server with university-specific negative marking, dynamic percentile calculation, and automatic logging of failed questions to the student's `mistake_vault`.
- **Seamless Flutter Integration:** Connect the mobile app's Exam Arena and Question Bank directly to the dynamic exam APIs.

---

## 3. User Stories

### US-001: Next.js Admin Studio Foundation & Authentication
**Description:** As an administrator or faculty member, I want to log into the web admin dashboard with role-based access control (RBAC) so that I can securely manage questions and exams.

**Acceptance Criteria:**
- [ ] Admin dashboard located at `admin/` runs on Next.js 16 with React 19 and Tailwind CSS v4.
- [ ] Login screen authenticates staff users against **Supabase Auth ONLY** (`app_metadata.prep404_staff_role`), verified against `identity.staff_members` in self-hosted AWS PostgreSQL 18 (with Redis `staff:<userId>` permissions snapshot; roles: `super_admin`, `admin`, `content_lead`, `question_setter`, `reviewer`, `support`, `finance`, `analyst`).
- [ ] Role switcher / session indicator displays current staff role and active permissions.
- [ ] Unauthorized routes redirect to `/login` with an error message.
- [ ] Typecheck/lint passes (`pnpm build` or `npm run build` succeeds).
- [ ] Verify in browser using dev-browser skill.

---

### US-002: KaTeX Question Authoring Studio with Live Dual-Pane Preview
**Description:** As a faculty question setter, I want a dual-pane editor that previews LaTeX mathematical formulas and Bengali typography in real time so that I can draft error-free questions with options, hints, and explanations.

**Acceptance Criteria:**
- [ ] Left pane provides inputs for: Subject, Topic/Chapter, Target Universities (multi-select), Difficulty Rating ($0.5$ to $2.5$), Question Body, 4-5 Options, Correct Option selector, Step-by-step Explanation, and 2 Progressive Hints.
- [ ] Right pane renders live KaTeX expressions for both inline math (`$...$`) and display blocks (`$$...$$`) without page reload.
- [ ] Supports Bengali text interspersed with LaTeX (e.g., "যদি $x^2 + 5x + 6 = 0$ হয়, তবে মূলদ্বয় কত?").
- [ ] "Save Draft" and "Submit for Review" actions persist questions via backend `/api/v2/management/questions` into **self-hosted PostgreSQL 18** (`content.questions`), never Supabase PostgREST.
- [ ] Form validates that at least one correct option is designated and explanation is provided before saving.
- [ ] Typecheck/lint passes.
- [ ] Verify in browser using dev-browser skill.

---

### US-003: AI-Powered Question Variant Generator
**Description:** As a faculty setter, I want an AI generator tool in the admin panel that creates 3 to 5 unique question variants from an existing question or topic syllabus so that we can rapidly expand the question pool without repeating identical problems.

**Acceptance Criteria:**
- [ ] "Generate Variants" button appears on any question row in the admin catalog.
- [ ] Modal allows selecting target difficulty, number of variants (1-5), and university tone (e.g., "NSU style", "BRACU style").
- [ ] Server endpoint (`POST /api/v1/management/ai/generate-variants`) invokes LLM with structured JSON output enforcing: unique stem, modified numerical values, correct option, 3 plausible distractors, and step-by-step KaTeX solution.
- [ ] Faculty can review, edit, approve, or discard each generated variant individually before inserting into the database.
- [ ] Typecheck/lint passes.
- [ ] Verify in browser using dev-browser skill.

---

### US-004: Bulk Question Importer (CSV / JSON / LaTeX)
**Description:** As an administrator, I want to upload batch question files (CSV, JSON, or formatted text) with auto-validation so that hundreds of past paper questions can be onboarded in minutes.

**Acceptance Criteria:**
- [ ] Admin panel includes a drag-and-drop file upload zone supporting `.json` and `.csv`.
- [ ] Client parses and pre-validates schema: checks required fields (`subjectId`, `stem`, `options`, `correctOption`), LaTeX delimiter balance, and option count.
- [ ] Displays validation preview table with green badges for valid rows and red error callouts for broken rows.
- [ ] "Confirm & Ingest" button executes batch insertion via Fastify endpoint `POST /api/v1/management/questions/bulk`.
- [ ] Ingestion report displays total inserted, skipped duplicates, and error logs.
- [ ] Typecheck/lint passes.
- [ ] Verify in browser using dev-browser skill.

---

### US-005: University Blueprint & Dynamic Paper Generator Engine
**Description:** As an exam scheduler, I want to define university exam blueprints with section quotas and let the engine dynamically assemble unique papers from the question pool so that tests are never identical.

**Acceptance Criteria:**
- [ ] Blueprint configuration interface allows setting:
  - University (NSU, BRACU, IUB, AUST, UIU) and Faculty (Engineering, Business, Health Sciences).
  - Sections with specific question counts (e.g., Math: 20, English: 20, GK: 10).
  - Difficulty distribution target (e.g., 30% Easy, 50% Medium, 20% Hard).
  - Time limit, total marks, and negative marking penalty (e.g., $-0.25$ per wrong answer).
- [ ] Backend generation service selects questions matching the blueprint criteria using random sampling weighted by difficulty.
- [ ] System prevents re-selecting questions a student has already answered in the last 7 days if the test is a personalized daily mock.
- [ ] Typecheck/lint passes.
- [ ] Verify in browser using dev-browser skill.

---

### US-006: 1-Click Exam Deployer & Live Redis Telemetry
**Description:** As an administrator, I want to deploy a scheduled or instant exam with 1 click and monitor student participation and scores in real time.

**Acceptance Criteria:**
- [ ] Deploy modal allows scheduling exam window (`start_time`, `end_time`), access tier (free vs premium), and target university.
- [ ] "Deploy Now" action activates exam via backend `/api/v2/management/*` in **self-hosted PostgreSQL 18** (`content.exams`) and primes Redis cache (`exam:{id}:metadata` and `exam:{id}:questions`).
- [ ] Live telemetry dashboard shows: Active examinees count, submissions per minute, average score, and real-time top 10 leaderboard.
- [ ] "End Exam" button immediately closes submission window and publishes final percentile rankings.
- [ ] Typecheck/lint passes.
- [ ] Verify in browser using dev-browser skill.

---

### US-007: Server-Side Anti-Cheat & Dynamic Question Delivery API
**Description:** As a developer, I want the backend API to deliver questions with stripped answer keys and randomized option orders, and grade submissions securely on the server so that cheating is impossible.

**Acceptance Criteria:**
- [ ] `GET /api/v1/exams/:id/start`: Returns question payload with question IDs, stems, and options, but **never exposes correct options or explanations**.
- [ ] Option orders ($A, B, C, D$) are randomized per student using a deterministic session seed, with the permutation stored in Redis (`session:{userId}:{examId}:option_map`).
- [ ] `POST /api/v1/exams/:id/submit`:
  - Validates submission is within the allowed time limit (plus 30-second network grace period).
  - Un-shuffles student choices against the original answer keys.
  - Calculates total score, correct count, incorrect count, and negative marks based on university blueprint rules.
  - Updates student section progress in `student_section_progress`.
  - Automatically logs every missed question to `mistake_vault` with initial FSRS repetition state.
  - Stores result in `exam_submissions` and updates Redis leaderboard sorted set (`zadd`).
- [ ] Typecheck/lint passes.

---

### US-008: Flutter Client Dynamic Exam Runner Integration
**Description:** As a student preparing for university admission, I want the Flutter app to take me through the dynamic exam with authentic timer countdown, randomized choices, and instant ranked scorecard so that I get a realistic admission test experience.

**Acceptance Criteria:**
- [ ] Flutter `LiveModelTestScreen` fetches dynamic payload from `GET /api/v1/exams/:id/start`.
- [ ] Displays randomized options with smooth single-choice radio selection.
- [ ] Sticky question navigation grid showing Answered, Flagged, and Unanswered count.
- [ ] Submits payload to `POST /api/v1/exams/:id/submit` on timer expiration or user tap.
- [ ] Displays detailed post-exam scorecard: Total Score, University Cutoff Comparison, Section-wise Breakdown, Percentile, and Leaderboard Rank.
- [ ] Review Mode displays KaTeX step-by-step explanations for each question after test submission.
- [ ] Typecheck/lint passes (`flutter analyze` has 0 errors).
- [ ] Verified on Android emulator.

---

## 4. Functional Requirements

- **FR-1:** The admin panel MUST provide a dual-pane question builder with real-time KaTeX rendering for math symbols (`\frac`, `\sqrt`, `\int`, `\matrix`, `\vec`).
- **FR-2:** The admin panel MUST support tagging each question with: University code (`NSU`, `BRACU`, `IUB`, `AUST`, `UIU`), Faculty/Program (`Engineering`, `BBA`, `Pharmacy`), Subject ID, Topic ID, Difficulty rating ($0.5$ to $2.5$), and Year/Source.
- **FR-3:** When an admin clicks "Generate AI Variants", the backend MUST query the AI model and produce at least 3 distinct question clones with validated distractors and explanations within 10 seconds.
- **FR-4:** The bulk importer MUST accept CSV and JSON payloads up to 10MB, display a visual preview of syntax errors or broken LaTeX delimiters, and allow selective row rejection.
- **FR-5:** The blueprint generator MUST support university-specific formulas:
  - **NSU:** 100 questions, 120 mins, sections: Quant, Verbal, GK. Negative marking: $-0.25$.
  - **BRACU:** 80 questions, 100 mins, sections: English (Grammar/Reading), Math, Physics/Higher Math. Negative marking: None.
  - **IUB:** 100 questions, 90 mins, sections: English, Math, General Aptitude. Negative marking: $-0.25$.
  - **AUST:** 100 questions, 120 mins, strictly Higher Math, Physics, Chemistry, English. Negative marking: $-0.25$.
- **FR-6:** The server MUST shuffle options ($A, B, C, D$) per student attempt and maintain the mapping in Redis for secure server-side grading.
- **FR-7:** The question delivery endpoint MUST never return `correct_option` or `solution_markdown` to the client before the exam is submitted.
- **FR-8:** On submission, the backend MUST automatically log any incorrectly answered question into the `mistake_vault` table for FSRS spaced repetition.
- **FR-9:** The admin panel MUST display live Redis telemetry showing active concurrent examinees, submission rate, and live leaderboard rankings with instant refresh.
- **FR-10:** The 1-click exam deployer MUST support scheduling tests for future dates or publishing instant live model tests immediately to the Flutter app.

---

## 5. Non-Goals (Out of Scope)

- **Subjective / Essay Grading:** No automated or manual grading of long written essays or English compositions in this phase (focus is strictly on multiple-choice questions with single-option or numerical input).
- **Physical Paper Printing:** No PDF generation for offline print distribution (physical tests are supported via paper OMR sheet scanning only).
- **Video Proctoring:** No live webcam video streaming or eye-tracking proctoring (anti-cheat is handled via server-side option scrambling, timed lockouts, and submission timestamp verification).
- **Payment Gateway Processing inside Admin:** Staff and faculty permissions do not manage bKash/Nagad merchant credentials inside this studio (handled via existing billing module).

---

## 6. Design Considerations

- **Visual Style:** Dark-mode first (`#030712` slate/indigo palette) matching the existing `admin/index.html` and Prep404 branding.
- **Typography:** KaTeX math expressions highlighted in soft blue (`#60a5fa`) with high contrast against dark backgrounds; Bengali rendered with `Hind Siliguri` font.
- **Component Reuse:** Leverage existing components in [`admin/src/components`](file:///d:/Prep404/admin/src/components):
  - [`question-builder-form.tsx`](file:///d:/Prep404/admin/src/components/question-builder-form.tsx)
  - [`katex-preview.tsx`](file:///d:/Prep404/admin/src/components/katex-preview.tsx)
  - [`exam-deploy-modal.tsx`](file:///d:/Prep404/admin/src/components/exam-deploy-modal.tsx)
  - [`live-leaderboard-table.tsx`](file:///d:/Prep404/admin/src/components/live-leaderboard-table.tsx)
  - [`stat-card.tsx`](file:///d:/Prep404/admin/src/components/stat-card.tsx)
- **Responsive Layout:** Optimized for desktop faculty authoring ($1280\text{px}+$ dual pane) with collapsible navigation for tablet use.

---

## 7. Technical Considerations

- **Frontend Tech Stack:** Next.js 16 (App Router), React 19, Tailwind CSS v4, KaTeX 0.16.10, Lucide icons.
- **Backend Tech Stack:** Fastify (TypeScript), **Self-Hosted PostgreSQL 18 on AWS Lightsail** (never Supabase Postgres), Redis 8 (caching, live telemetry, and sorted sets). **Supabase is strictly Auth-only** (Google Sign-In, Email/Password signup & verification, JWT/JWKS).
- **Database Tables:**
  - `questions`: Stem, options (JSONB), solution, difficulty, subject_id, topic_id, target_universities (text array).
  - `university_blueprints`: University code, faculty code, section weights, duration, negative mark weight, cutoff.
  - `exams`: Title, blueprint_id, schedule_start, schedule_end, access_tier, is_active.
  - `exam_questions`: Mapping of exam to selected questions with section tags.
  - `exam_submissions`: Student ID, exam ID, score, section breakdown, raw answers, submitted_at.
  - `mistake_vault`: Student ID, question ID, last review, FSRS interval, repetitions.
- **Security & Access Control:**
  - Server-side service-role isolation (`svc_<name>` PostgreSQL roles per schema) & API Gateway auth guards (`https://api.prep404.app/api/v2/*`): Students can only read active exams and their own submissions through Fastify routes (zero Supabase PostgREST or client-side DB queries).
  - Staff RBAC: Only `super_admin` and `faculty_setter` can insert/edit questions; only `scheduler` or `super_admin` can deploy exams.

---

## 8. Success Metrics

- **Zero Duplicate Memorization:** Over 80% of daily mock questions are uniquely assembled or option-scrambled per student session.
- **Faculty Authoring Efficiency:** Question setters can author, preview, and tag a LaTeX question in under 90 seconds.
- **AI Variant Speed:** AI generates 3 validated question variants with step-by-step KaTeX explanations in under 8 seconds.
- **Bulk Onboarding Throughput:** Ability to ingest 500 questions from CSV/JSON in under 15 seconds with zero server crashes.
- **Real-Time Evaluation Latency:** Server grades and ranks a 100-question exam submission within 250 milliseconds.
- **Zero App Regressions:** Flutter test runner and `flutter analyze` maintain 0 errors across all screens.

---

## 9. Open Questions

1. Should the AI Question Variant Generator use Gemini 2.5 Pro via the existing backend API key, or support bring-your-own-key for faculty?
2. Should question option counts strictly adhere to 4 options ($A, B, C, D$) or allow 5 options ($A, B, C, D, E$) for specific IBA/business university formats?
3. Should students be permitted to re-attempt an assembled model test with fresh randomized questions immediately, or after a mandatory 24-hour cool-down period?
