# Prep404 Comprehensive Engineering Master Audit & State of the Platform
**Generated:** October 2026  
**Audited Systems:** Flutter Mobile App (`/lib`), Fastify Server Engine (`/server`), Web Admin Studio (`/admin`), PostgreSQL Database (Supabase), Redis 7.2 Cache & Telemetry, Ingestion Pipelines (`/extracted_exam_data`), Landing Page (`/landing`).

---

## Executive Summary & Core Verdict

Prep404 is an ambitious, high-retention competitive examination and university admission platform built for Bangladeshi candidates (targeting NSU, BRACU, IUB, AUST, AIUB, UIU, EWU, UAP, Medical, and Engineering). 

The platform possesses an extraordinary foundation:
- **4,420 verified questions** in PostgreSQL across 7 core academic disciplines.
- **39,223 Bangladeshi educational institutions** (BANBEIS) and 225 English Medium schools (Cambridge & Edexcel) preloaded.
- A high-performance Flutter mobile application featuring native KaTeX math typesetting (`flutter_math_fork`), an S-curve admission hiking roadmap, and rich gamification (7 Greek league tiers, Duolingo-style streaks, OMR sheet simulation).
- A Fastify TypeScript backend paired with Redis 7.2 for sub-millisecond session caching and Socket.IO real-time PvP battles.
- A functional 1,921-line dual-pane KaTeX web management studio (`admin/index.html`) served directly by Fastify.
- A Next.js 16 landing page with interactive 3D mascot rigs (`three.min.js`).

**However, there is a substantial gap between what is promised in the PRD/Roadmap and what is currently operational.** Several flagship features are orphaned in code, critical database insert queries crash silently due to schema column mismatches, a severe anti-cheat vulnerability exposes answer keys in cleartext before test submission, and the Socratic AI tutor relies on hardcoded static strings.

This audit provides an exhaustive deconstruction of every subsystem, classifies every flaw, and provides the step-by-step master improvement blueprint to deliver on the "generous promise."

---

## Table of Contents
1. Detailed Architecture Diagram
2. Mobile Application Audit (`/lib`)
3. Backend Server & Real-Time Engine Audit (`/server`)
4. Web Admin Studio & Candidate Experience Audit (`/admin`)
5. Database Schema & Data Integrity Audit (Supabase & Redis)
6. Content, Syllabus & Diagram Inspection (`/extracted_exam_data`)
7. Landing Page & Visual Brand Assets (`/landing`)
8. Critical Security & Anti-Cheat Audit
9. Test Suite & Quality Assurance Findings
10. The Generous Improvement Roadmap (Phases & Technical Specifications)

---

## 1. Detailed Architecture Diagram

```mermaid
flowchart TD
    subgraph Client["Flutter Mobile Client (iOS / Android / Web)"]
        Tab0["Tab 0: PrivateUniDashboardScreen"]
        Tab1["Tab 1: AdmissionHikingRoadmapScreen"]
        Tab2["Tab 2: QuestionBankScreen"]
        Tab3["Tab 3: DailyExamArenaScreen"]
        Tab4["Tab 4: ExamHistoryScreen"]
        Orphan1["Orphaned: BattleArenaView (PvP 1v1)"]
        Orphan2["Orphaned: AnalyticsDashboardScreen (Athena)"]
        KaTeX["Native KaTeX Renderer (flutter_math_fork)"]
        FSRS["FSRS Spaced Repetition Engine"]
    end

    subgraph Backend["Fastify Core Server Engine (Port 4040)"]
        API["Fastify HTTP REST Router"]
        SocketIO["Socket.IO BattleGateway (/socket.io/)"]
        AuthRoute["auth.routes.ts (OTP & Session)"]
        ExamRoute["exam.routes.ts (Exam Delivery & Submission)"]
        MgmtRoute["management.routes.ts (Faculty Studio & Blueprints)"]
        AIRoute["ai.routes.ts (Socratic Doubt Solver)"]
        StaticAdmin["Static File Server (GET /admin, GET /m/:slug)"]
    end

    subgraph AdminApp["Admin Management Portals"]
        AdminHtml["admin/index.html (Functional SPA, 1921 lines)"]
        CandidateExam["admin/candidate_exam.html (Web Exam View)"]
        NextAdmin["admin/src/app/page.tsx (Incomplete Next.js 16 app - Uninstalled)"]
    end

    subgraph DataLayer["Persistence & In-Memory Layer"]
        Supabase[("PostgreSQL 15+ (Supabase AWS ap-southeast-1)
        • 4,420 questions
        • 39,223 institutions
        • 8 universities, 99 programs")]
        Redis[("Redis 7.2 In-Memory Store
        • Leaderboard Sorted Sets (ZADD)
        • Matchmaking Queues
        • Session Locks & OTP Rate Limits")]
    end

    Client -->|REST API / Supabase Client| API
    Client -->|WebSocket| SocketIO
    API --> Supabase
    API --> Redis
    SocketIO --> Redis
    AdminHtml -->|REST API / Management| MgmtRoute
    CandidateExam -->|REST API / Candidate| ExamRoute
```

---

## 2. Mobile Application Audit (`/lib`)

### 2.1 Navigation & Screen Orchestration
- **Root Controller (`lib/main.dart`)**:
  - Orchestrates 4 stages: `LanguageSelectorScreen` -> `AuthScreen` -> `OnboardingFlowScreen` -> `MainDashboardScreen`.
  - Uses `IndexedStack` to maintain 5 bottom navigation tabs:
    - Tab 0: Home (`PrivateUniDashboardScreen`)
    - Tab 1: Plan (`AdmissionHikingRoadmapScreen`)
    - Tab 2: Question Bank (`QuestionBankScreen`)
    - Tab 3: Daily Test (`DailyExamArenaScreen`)
    - Tab 4: History (`ExamHistoryScreen`)
- **Orphaned Screen #1: `BattleArenaView` (`lib/features/battle/presentation/widgets/battle_arena_view.dart`)**:
  - A fully coded, high-octane 1v1 PvP quiz arena complete with matchmaking pulse animation, 15-second round countdown timer, live synchronized score HUD, and victory celebration screens.
  - **Flaw**: `_battleController` is initialized and disposed in `main.dart`, but `BattleArenaView` is **never rendered**. When the student taps "Battle" on the home dashboard, `onStartBattle` simply switches `_currentTabIndex = 3` (Daily Test). The PvP arena is unreachable.
- **Orphaned Screen #2: `AnalyticsDashboardScreen` (`lib/features/analytics/presentation/screens/analytics_dashboard_screen.dart`)**:
  - Implements the "Athena Intelligence" system with animated radial admission readiness gauge (`ReadinessGauge`), 52-week study streak heatmap (`StudyHeatmap`), radar competency scores, and league percentile cards.
  - **Flaw**: Tab 4 renders `ExamHistoryScreen`. `AnalyticsDashboardScreen` is never referenced anywhere in navigation.

### 2.2 Layout & Widget Bugs
- **RenderFlex Overflow in `UniversityLogo` (`lib/core/widgets/university_logo.dart:200`)**:
  - `Column` inside `case 'brac'` overflows by `3.9 pixels` on the bottom when `size = 32`.
  - **Root Cause**: The container applies `padding: EdgeInsets.all(size * 0.08)`. Inside, an `Icon` (size `32 * 0.28 = 8.96`) and `Text` (line height ~18px) exceed the available vertical constraint of `26.88px`.
  - **Impact**: Yellow-and-black striped assertion banner on debug builds; widget tests crash.
- **Infinite Animation Loop in `AdmissionHikingRoadmapScreen` (`lib/features/practice_map/presentation/screens/admission_hiking_roadmap_screen.dart:26`)**:
  - `_pulseController = AnimationController(...)..repeat(reverse: true);` runs infinitely.
  - Because `MainDashboardScreen` embeds it inside an `IndexedStack`, the controller stays active continuously.
  - **Impact**: In Flutter widget testing, calling `tester.pumpAndSettle()` times out because the ticker never idles. This caused the widget test `test/widget/practice_flow_test.dart` to fail. On real mobile devices, it draws unnecessary battery power while the user is on other tabs.

### 2.3 Socratic AI Tutor Disconnect (`lib/features/ai_tutor/services/ai_socratic_tutor.dart`)
- `apiBaseUrl` is hardcoded to `'https://bot.prep404.net'` (a competitor domain).
- `streamSocraticExplanation()` yields hardcoded mock tokens for the formula $x + \frac{1}{x} = 3$ regardless of the question being practiced.
- The mobile app never connects to the server's AI endpoint or an LLM provider.

### 2.4 Localization Gaps (`lib/core/localization/app_strings.dart`)
- `app_strings.dart` defines thorough bilingual strings for authentication and onboarding.
- However, 85% of dashboard widgets, question bank headers, and exam runner controls hardcode Bengali strings directly (e.g., `'শুভ সকাল'`, `'তোমার টার্গেট ভার্সিটিসমূহ'`, `'পরীক্ষা দাও'`). Switching the language to English leaves the core experience half-translated.

### 2.5 Hardcoded Past Paper Routing (`lib/features/question_bank/presentation/screens/university_detail_question_bank_screen.dart:241`)
- When tapping any university past paper (e.g., "BRAC Spring 2024", "NSU Fall 2023"), the screen navigates with `slug: 'past_paper_${widget.universityKey}'`.
- In `ExamRepository.fetchExamBySlug()`, if `slug` is not a 32-character UUID, it issues: `supaClient.from('exams').select('*').eq('is_active', true).limit(1)`.
- **Result**: Every past paper for every university loads the exact same first arbitrary row from the `exams` table.

---

## 3. Backend Server & Real-Time Engine Audit (`/server`)

### 3.1 Technology Stack & Runtime
- Built on **Fastify 4.26**, **TypeScript 5.4**, **Socket.IO 4.7**, **PostgreSQL (`pg` 8.11)**, and **ioredis 5.4**.
- Fastify starts cleanly on `http://0.0.0.0:4040` with modular route registration: `authRoutes`, `onboardingRoutes`, `questionRoutes`, `examRoutes`, `managementRoutes`, `practiceRoutes`, `aiRoutes`.
- Direct static file serving for `GET /admin` (`admin/index.html`) and `GET /m/:slug` (`admin/candidate_exam.html`).

### 3.2 CRITICAL SECURITY FLAW: Answer Key Leakage in Delivery API
- **Location**: `server/src/routes/exam.routes.ts` (lines 49-98, `GET /api/v1/exam/:id/questions`).
- **The Bug**:
  ```typescript
  const formatted = res.rows.map((row) => {
    const rawOptions = Array.isArray(row.options) ? row.options : [];
    let correctOption = 'A';
    const options = rawOptions.map((opt: any, idx: number) => {
      const key = opt.key_original || String.fromCharCode(65 + idx);
      if (opt.is_correct) correctOption = key;
      return { id: key, text: opt.text || '' };
    });

    return {
      id: row.id,
      questionText: row.questionText,
      hasMath: row.hasMath,
      options,
      correctOption, // <--- CRITICAL LEAK: ANSWER KEY RETURNED TO CLIENT
      explanation: row.explanation, // <--- CRITICAL LEAK: FULL SOLUTION RETURNED
      difficultyRating: parseFloat(row.difficultyRating || '1.0'),
    };
  });
  ```
- **Severity**: **Critical (P0)**. Any student with Chrome DevTools, Charles Proxy, or network inspection can read all correct answers before attempting a single question.
- **Violation**: Violates PRD US-007 and FR-7.

### 3.3 Silent Database Failure in User Creation (`server/src/routes/auth.routes.ts:73`)
- **The Bug**:
  ```typescript
  const insert = await db.query(
    `INSERT INTO users (phone, name, current_league_id, xp, streak_days) 
     VALUES ($1, $2, 'alpha', 0, 1) RETURNING *`,
    [phone, `Candidate_${phone.slice(-4)}`]
  );
  ```
- **Root Cause**: The columns in PostgreSQL table `users` are `full_name` (not `name`), `current_league` (not `current_league_id`), and `total_xp` (not `xp`).
- **Consequence**: The query throws a PostgreSQL column error on every OTP login attempt. Lines 80-82 catch the error silently:
  ```typescript
  catch (_) {
    user = { id: `usr_${phone.slice(-4)}`, phone, name: ... };
  }
  ```
  The user is given a mock memory object, and **no user record is ever written to PostgreSQL**. This explains why `SELECT count(*) FROM users;` in Supabase returned `0`.

### 3.4 Battle Gateway Static Questions (`server/src/battle/battle.gateway.ts:139`)
- In `createRoom()`, questions are pulled from a hardcoded array of 3 sample questions (`q1`, `q2`, `q3`).
- The real database pool of 4,420 questions is completely bypassed.
- Interface typo: `odId: string;` instead of `userId: string;`.

### 3.5 Dummy Socratic AI Route (`server/src/routes/ai.routes.ts:12`)
- The endpoint `POST /api/v1/ai/doubt-solver` streams 3 hardcoded static Bengali sentences with a 20ms delay loop.
- It ignores the `questionId`, student choice, subject, and syllabus, and does not connect to any LLM API.

### 3.6 RBAC Middleware Bypass Risk (`server/src/middleware/rbac.middleware.ts:20`)
- If `NODE_ENV !== 'production'`, passing the header `x-dev-staff-role: super_admin` completely bypasses JWT verification.
- In production, because `admin/index.html` has no staff login screen to obtain a real signed JWT, the admin dashboard will fail with 401 Unauthorized as soon as `NODE_ENV=production` is set.

---

## 4. Web Admin Studio & Candidate Experience Audit (`/admin`)

### 4.1 Split-Brain Admin Implementations
1. **`admin/index.html` (1,921 lines)**:
   - A complete, self-contained single-page dashboard written in Tailwind CSS + KaTeX.
   - Served directly by Fastify at `http://localhost:4040/admin`.
   - Features 6 functional tabs:
     1. KaTeX Split-Screen Studio (live dual-pane formula preview).
     2. Dynamic Blueprint & Test Engine (section quotas for NSU, BRACU, IUB, AUST).
     3. Question Bank Pool (search, filter, pagination).
     4. Bulk Question Importer (drag-and-drop JSON/CSV validator).
     5. Active Model Tests (1-click deployer with social share snippets).
     6. Live Merit Leaderboard & Redis Telemetry.
2. **`admin/src/app/page.tsx` + `admin/package.json`**:
   - A Next.js 16 App Router scaffolding.
   - **Broken**: `node_modules` does not exist in `admin/`. Running `npm run build` fails immediately with `'next' is not recognized`.
   - The Fastify backend does not serve or use this Next.js app; it serves `admin/index.html`.

### 4.2 Candidate Web Exam Portal (`admin/candidate_exam.html`)
- Served at `http://localhost:4040/m/:slug`.
- Provides an authentic web-based examination room for candidates who click shared links on WhatsApp or Facebook.
- Renders KaTeX math expressions, calculates scores with negative marking, and updates live Redis leaderboards.

### 4.3 Missing Admin Features
- No real login screen or credential authentication (staff role is selected via a client-side dropdown).
- No image upload capability for questions requiring geometry or physics diagrams.
- No candidate management or ban/flagging interface.

---

## 5. Database Schema & Data Integrity Audit (Supabase & Redis)

### 5.1 Supabase PostgreSQL Live State
A direct inspection of the live Supabase instance (`aws-0-ap-southeast-1.pooler.supabase.com`) revealed:

| Table Name | Live Row Count | Schema Notes |
|:---|:---:|:---|
| `questions` | **4,420** | Uses `stem_primary`, `options` (JSONB with `is_correct`), `solution_markdown`. |
| `institutions` | **39,223** | Official BANBEIS database with EIIN codes and division/district mappings. |
| `english_medium_institutions` | **225** | Cambridge & Edexcel schools and colleges in Bangladesh. |
| `programs` | **99** | Undergraduate degree programs across target universities. |
| `universities` | **8** | NSU, BRACU, IUB, AUST, AIUB, UIU, EWU, UAP. |
| `academic_subjects` | **7** | Higher Math, English, Physics, Chemistry, Biology, Quant, Bangla. |
| `academic_topics` | **26** | Chapters and syllabus subtopics. |
| `exams` | **8** | Scheduled and active model tests. |
| `exam_questions` | **300** | Question mappings to exams. |
| `university_blueprints` | **3** | Blueprints for NSU, BRACU, IUB (AUST, EWU, UIU, AIUB missing). |
| `users` | **0** | Empty due to column naming mismatch in backend insert query! |
| `mistake_vault` | **0** | Empty; auto-logging on exam submission not yet connected. |

### 5.2 Schema Drift (Two Incompatible Schema Definitions)
- **Legacy Draft (`server/src/db/schema.sql`)**: Defined `subjects`, `topics`, `question_text`, `correct_option`, `explanation`.
- **Production Supabase**: Uses `academic_subjects`, `academic_topics`, `questions` with `stem_primary`, `options` (JSONB `key_original`), `solution_markdown`.
- **Action Required**: Retires `schema.sql` and unifies around the live Supabase schema definitions.

### 5.3 Redis 7.2 Cache & Telemetry
- Configured for:
  - `otp:{phone}`: 5-minute expiry OTP keys with 3-attempt rate limits.
  - `session:{userId}`: Single-device login lock.
  - `exam:{examId}:leaderboard`: Sorted Set (`ZADD`) storing candidate scores for instant $O(\log N)$ rank calculation.
  - `daily_test:today:{uni}`: Warmed snapshot JSON avoiding cold database queries during peak exam windows (10 AM - 10 PM).

---

## 6. Content, Syllabus & Diagram Inspection (`/extracted_exam_data`)

### 6.1 Extracted Datasets
- Subdirectories: `AIUB/`, `AUST/`, `EWU/`, `IUB/`, `NSU_BBA/`, `UAP/`, `UIU/`, `Anything/`, `structured_universities/`.
- 4,420 questions were synthesized and deduplicated using SHA-256 content hashes.

### 6.2 The Diagram Gap (`figure_questions_catalog.json`)
- 100+ questions in the dataset reference physical diagrams:
  - *"Calculate the distance r2 to balance the lever system shown in the figure below..."* (UAP Civil)
  - *"In the right triangle figure with $\angle B = 90^\circ$..."* (NSU BBA)
  - *"Find the number of triangles in the given figure..."* (UAP Law)
- **Current Limitation**: These questions list local page crop files (e.g., `page_012.jpg`, `page_043.jpg`). Neither the Flutter `KatexQuestionView` nor the web `candidate_exam.html` has an image rendering block for questions that contain attached diagrams.

---

## 7. Landing Page & Visual Brand Assets (`/landing`)

### 7.1 Build Status
- Next.js 16 App Router using Turbopack.
- Build test: **Passed with 0 errors**.
- Generated routes: `/`, `/_not-found`, `/banner`, `/privacy`.

### 7.2 Visual Identity & Mascot
- High-quality 3D interactive mascot implemented with Three.js (`landing/app/components/Mascot3DBanner.tsx`).
- Mascot rig parts and textures cleanly organized in `landing/public/rig_parts/`.
- Play Store graphic generators available in root (`generate_playstore_graphics.py`).

---

## 8. Critical Security & Anti-Cheat Audit

1. **Cleartext Answer Key Transmission (P0)**:
   - Addressed in Section 3.2. Correct options must be stripped from candidate delivery endpoints.
2. **Missing Anti-Cheat Option Permutation (P1)**:
   - Questions currently deliver options in fixed order ($A, B, C, D$).
   - The engine must scramble option orders per student attempt, persist the permutation map in Redis (`exam:{examId}:user:{userId}:scramble`), and evaluate choices server-side by mapping user responses back to canonical keys.
3. **Unauthenticated Admin Access in Production (P1)**:
   - When deployed to production, the `x-dev-staff-role` header bypass will fail, locking staff out unless real JWT authentication is implemented.
4. **Credential Exposure (P2)**:
   - PostgreSQL connection strings containing plain-text passwords appear in root utility scripts (`check_tables.js`, `seed_all_universities.py`). All scripts must strictly draw credentials from environment variables.

---

## 9. Test Suite & Quality Assurance Findings

1. **Flutter Static Analysis (`flutter analyze`)**:
   - **Result**: Passed with **0 warnings and 0 errors**.
2. **Flutter Test Suite (`flutter test`)**:
   - **Result**: 23 passed, **1 failed**.
   - **Failing Test**: `test/widget/practice_flow_test.dart` ("Tapping streak icon displays student gamified streak modal").
   - **Root Causes**:
     1. `RenderFlex overflowed by 3.9 pixels` at `university_logo.dart:200` (BRAC logo emblem).
     2. `pumpAndSettle timed out` caused by the unpaused `AnimationController.repeat()` in `AdmissionHikingRoadmapScreen` inside `IndexedStack`.
3. **Backend Server Build (`cd server; npm run build`)**:
   - **Result**: Passed with **0 TypeScript errors**.
4. **Admin Build (`cd admin; npm run build`)**:
   - **Result**: Failed (Next.js dependencies not installed; server uses `admin/index.html`).
5. **Landing Page Build (`cd landing; npm run build`)**:
   - **Result**: Passed with **0 errors**.

---

## 10. The Generous Improvement Roadmap

To fulfill the platform's generous promise and create a truly transformative edtech product, we specify the following 6-phase engineering plan:

```mermaid
flowchart LR
    P1["Phase 1: Security & Anti-Cheat Hardening"] --> P2["Phase 2: Database & Auth Alignment"]
    P2 --> P3["Phase 3: Client Widget & Test Fixes"]
    P3 --> P4["Phase 4: Mount Orphaned Features (PvP & Athena)"]
    P4 --> P5["Phase 5: Real Gemini AI Socratic Tutor"]
    P5 --> P6["Phase 6: Offline Cache & Diagram Rendering"]
```

### Phase 1: Security & Anti-Cheat Hardening (P0)
1. **Sanitize Question Delivery Endpoint**:
   - Update `GET /api/v1/exam/:id/questions` (and create `GET /api/v1/exams/:id/start`).
   - Strip `correctOption`, `is_correct`, and `explanation` from the payload sent to examinees.
2. **Implement Deterministic Option Scrambling**:
   - For each examinee session, generate a pseudorandom permutation of options:
     e.g., Student 1 receives $[C, A, D, B]$; Student 2 receives $[B, D, A, C]$.
   - Store the mapping in Redis: `session:{userId}:{examId}:scramble`.
   - On submission, map student answers back to canonical keys before grading.
3. **Server-Side Grading & Verification**:
   - Compute total score, correct count, wrong count, and university negative marking penalty strictly on the server.
   - Automatically log failed questions to the `mistake_vault` table with initial FSRS stability parameters.

### Phase 2: Database Schema & Authentication Alignment (P0)
1. **Fix User Persistence in `auth.routes.ts`**:
   - Update the SQL query to match Supabase columns:
     ```sql
     INSERT INTO users (id, phone, full_name, current_league, total_xp, streak_days)
     VALUES (gen_random_uuid(), $1, $2, 'ALPHA', 0, 1)
     ON CONFLICT (phone) DO UPDATE SET last_login_at = NOW()
     RETURNING *;
     ```
2. **Align Onboarding UUID Handling**:
   - Ensure the Flutter client generates standard UUID v4 strings for temporary guest profiles (`Uuid().v4()`), avoiding PostgreSQL UUID parse errors.
3. **Populate Remaining University Blueprints**:
   - Add blueprints for AUST, EWU, UIU, AIUB, and UAP to `university_blueprints` table.

### Phase 3: Client Widget & Test Suite Fixes (P1)
1. **Fix `UniversityLogo` RenderFlex Overflow**:
   - In `lib/core/widgets/university_logo.dart`, wrap the logo Column in a `FittedBox` or set `mainAxisSize: MainAxisSize.min` and reduce vertical padding on size 32 emblems.
2. **Pause Repeating Animations During Testing / Offstage**:
   - In `AdmissionHikingRoadmapScreen`, pause `_pulseController` when the widget is not visible or provide a test environment flag to prevent `pumpAndSettle()` timeouts.
3. **Fix Past Paper Exam Slug Routing**:
   - In `UniversityDetailQuestionBankScreen`, route past paper taps to explicit exam IDs or query past papers by university code and year rather than passing a generic non-UUID slug.

### Phase 4: Mount Orphaned Flagship Features (P1)
1. **Mount PvP 1v1 Battle Arena**:
   - Connect the home dashboard "Start Battle" CTA to launch `BattleArenaView`.
   - Update `server/src/battle/battle.gateway.ts` to query real questions from PostgreSQL based on the battle track instead of the 3 static sample questions.
2. **Mount Athena Intelligence Analytics**:
   - Integrate `AnalyticsDashboardScreen` into the main application navigation (either as a dedicated action on the Home dashboard or integrated into the History tab).
   - Wire the radial readiness gauge and study heatmap to live exam submission history.

### Phase 5: Real Gemini-Powered Socratic AI Tutor (P2)
1. **Upgrade `server/src/routes/ai.routes.ts`**:
   - Connect to Google Gemini 1.5 Flash using the official `@google/genai` SDK.
   - Design a pedagogical Socratic prompt:
     - Input: Question stem, formula, student chosen (incorrect) option, and full solution.
     - Output: Progressive guiding questions that encourage conceptual derivation without revealing the final answer.
2. **Connect Flutter Client**:
   - Update `SocraticAiTutorService` in Flutter to stream SSE tokens directly from `POST /api/v1/ai/doubt-solver`.

### Phase 6: Diagram Question Rendering & Offline Sync (P2)
1. **Diagram Question Support**:
   - Add an `imageUrl` property to `Question` model and update `KatexQuestionView` to render network images when a question stem references a diagram.
2. **Offline-First SQLite Architecture**:
   - Implement local SQLite/Isar database in Flutter to cache downloaded question banks and queue completed exam attempts for background synchronization when offline.

---
*End of Prep404 Engineering Master Audit.*
