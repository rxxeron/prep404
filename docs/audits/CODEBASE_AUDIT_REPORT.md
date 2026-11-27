# Prep404 Master Architecture, QA & Modularity Audit Report

**Date:** October 30, 2026  
**Target Repository:** `d:\Prep404`  
**Scope:** Full-Stack Codebase Audit (Flutter Mobile/Web Client, Node/Fastify API & Realtime Battle Engine, Next.js Faculty Admin Studio, Supabase/PostgreSQL Migrations & Data Pipelines)

---

## Table of Contents
1. [Executive Summary & Health Scorecard](#1-executive-summary--health-scorecard)
2. [End-to-End System Architecture & Dissection](#2-end-to-end-system-architecture--dissection)
   - [Tech Stack & Dependency Matrix](#tech-stack--dependency-matrix)
   - [Architectural Topology & Diagrams](#architectural-topology--diagrams)
   - [Lifecycle & Sequence Workflows](#lifecycle--sequence-workflows)
   - [Directory & Module Responsibilities](#directory--module-responsibilities)
3. [QA, Code Quality & Security Audit](#3-qa-code-quality--security-audit)
   - [Fatal Build & Compiler Blockers](#31-fatal-build--compiler-blockers)
   - [Critical Security Vulnerabilities & Threat Matrix](#32-critical-security-vulnerabilities--threat-matrix)
   - [Code Quality & Reliability Anti-Patterns](#33-code-quality--reliability-anti-patterns)
   - [Performance & Resource Bottlenecks](#34-performance--resource-bottlenecks)
   - [Test Infrastructure & Coverage Review](#35-test-infrastructure--coverage-review)
4. [Modularity & Reusable Component Analysis](#4-modularity--reusable-component-analysis)
   - [Monolithic Hotspot Inventory (> 1,000 LOC)](#41-monolithic-hotspot-inventory--1000-loc)
   - [Cross-Cutting Code Duplication Patterns](#42-cross-cutting-code-duplication-patterns)
5. [Concrete Decomposition Blueprints](#5-concrete-decomposition-blueprints)
   - [Blueprint 1: admission_hiking_roadmap_screen.dart (1,880 LOC -> 6 Modules)](#blueprint-1-admission_hiking_roadmap_screendart-1880-loc---6-modules)
   - [Blueprint 2: academic_info_step.dart (1,348 LOC -> 7 Sub-Forms)](#blueprint-2-academic_info_stepdart-1348-loc---7-sub-forms)
   - [Blueprint 3: server/src/routes/exam.routes.ts (1,866 LOC -> Layered Fastify Architecture)](#blueprint-3-serversrcroutesexamroutests-1866-loc---layered-fastify-architecture)
   - [Blueprint 4: Unification of Daily Exam Arena & Dashboard Exam Logic](#blueprint-4-unification-of-daily-exam-arena--dashboard-exam-logic)
   - [Blueprint 5: Decoupling Data Catalogs from Runtime Services](#blueprint-5-decoupling-data-catalogs-from-runtime-services)
   - [Blueprint 6: Main App Shell Modularization (main.dart 761 LOC)](#blueprint-6-main-app-shell-modularization-maindart-761-loc)
6. [Prioritized Actionable Remediation Roadmap](#6-prioritized-actionable-remediation-roadmap)

---

## 1. Executive Summary & Health Scorecard

A thorough investigation of the **Prep404** repository evaluated the entire software estate across all tiers: Flutter Mobile/Web Client, Node/Fastify API & Real-time WebSocket Battle Engine, Next.js/Vanilla Admin Studio, and Supabase/PostgreSQL schema migrations.

### Health Scorecard

| Pillar | Status | Grade | Key Findings |
|---|---|---|---|
| **Compilation & Build** | **BROKEN** | **F** | 46 fatal compiler/analyzer errors in Flutter frontend; broken syntax at line 167 of `lib/core/repositories/exam_repository.dart`; Next.js Admin missing mandatory root `layout.tsx`. |
| **Testing & QA Coverage** | **CRITICAL** | **D-** | ~15% test coverage overall; zero automated test runner in `server/` or `admin/`; Free Spaced Repetition (FSRS-4.5) algorithm has 0 unit tests; smoke tests fail on uninitialized SharedPreferences. |
| **Security & Privacy** | **CRITICAL** | **F** | Insecure Supabase RLS (`USING (true) WITH CHECK (true)` on `users`); exam answers and explanations leaked in pre-test question payloads; client-spoofed OAuth; admin RBAC bypass via dev headers; hardcoded credentials. |
| **Modularity & Architecture** | **AT RISK** | **D** | 11 files exceed 1,000 LOC (largest UI screen: 1,880 LOC; largest backend route: 1,866 LOC; admin HTML: 1,922 LOC); dual-stack divergence in admin panel; dual redundant battle gateways. |
| **Performance & UI** | **FAIR** | **C** | `LiveModelTestScreen` triggers full-screen 1Hz re-renders during tests; un-memoized KaTeX AST re-parses; external Wikimedia image hotlinks causing HTTP 429 rate limits. |

---

## 2. End-to-End System Architecture & Dissection

**Prep404** is an admission test preparation and Socratic learning ecosystem targeted at Bangladeshi private university aspirants (BRAC University, North South University, AIUB, AUST, EWU, IUB, UIU, UAP, etc.).

### Tech Stack & Dependency Matrix

| Layer | Technologies & Frameworks | Version / Specs | Key Dependencies & Responsibilities |
| :--- | :--- | :--- | :--- |
| **Mobile & Web App** | Flutter / Dart | Dart 3.3.0 - 4.0.0 | `go_router`, `flutter_riverpod`, `flutter_math_fork` (KaTeX), `dio`, `web_socket_channel`, `supabase_flutter`, `shared_preferences`, `flutter_animate`, `lottie`, `confetti`, `google_fonts` |
| **Backend API Engine**| Fastify / TypeScript / Node.js | Fastify 4.26, TS 5.4.5 | `@fastify/cors`, `@fastify/jwt`, `@fastify/websocket`, `socket.io`, `ioredis`, `pg`, `zod`, `dotenv` |
| **Admin Studio Web** | Next.js / React / TypeScript | Next 16.4.2, React 19.3 | `katex`, `@types/katex`, `tailwindcss v4`, `typescript` |
| **Landing Web** | Next.js / React / TailwindCSS | Next 16.4.2, React 19.3 | `three.js` (rigged interactive Phoenix mascot), `tailwindcss v4` |
| **Primary Relational DB**| PostgreSQL / Supabase | PostgreSQL 15+ | `uuid-ossp`, `pgcrypto`, Row Level Security (RLS), BANBEIS 20,000+ directory, custom RPCs |
| **Cache & Real-Time DB**| Redis | Redis 7.2 Alpine | In-memory fallback engine, Redis Sorted Sets (`ZSET`), Hashes (`HINCRBY`), Pub/Sub |
| **DevOps / Infra** | Docker Compose | Docker Engine 3.8 | Multi-container setup (`api:4040`, `postgres:5432`, `redis:6379`, `adminer:8080`) |
| **Architecture Graph** | graphify | Graphify Engine | 2,747 nodes, 3,843 edges, 134 modular communities in `graphify-out/` |

### Architectural Topology & Diagrams

```mermaid
flowchart TB
    subgraph Clients["Presentation & Client Layer"]
        FA["Flutter Client (Android & Web)\n• Riverpod / CacheService\n• Flutter Math Fork (KaTeX)\n• RFC 6455 Duel Engine"]
        AP["Admin Studio (Next.js 16 / React 19)\n• Faculty Question Builder\n• Real-Time KaTeX Preview\n• Exam Scheduler & RBAC"]
        PE["Public Candidate Portal (/m/:slug)\n• Zero-Install Browser Exam\n• Live Timer & Scoring"]
        LP["Landing Showcase (Next.js 16)\n• Three.js 3D Mascot Rig\n• Interactive Socratic Demo"]
    end

    subgraph Gateway["Fastify Core Engine (Port 4040)"]
        FSRV["Fastify Server Core"]
        WS_GW["RealBattleGateway (RFC 6455 ws)"]
        SIO_GW["BattleGateway (Socket.IO - Redundant)"]
        AUTH_R["Auth Routes (/api/v1/auth)"]
        ONB_R["Onboarding Routes (/api/v1/user)"]
        EXAM_R["Exam Routes (/api/v1/exam, /qu/:slug)"]
        Q_R["Question Routes (/api/v1/questions)"]
        PRAC_R["Practice Routes (/api/v1/practice-map)"]
        MGMT_R["Management Studio (/api/v1/management)"]
        AI_R["AI Socratic Route (/api/v1/ai)"]
    end

    subgraph CacheAndQueue["In-Memory & Distributed Cache"]
        REDIS["Redis 7.2 Engine\n• Sorted Sets (Leaderboard: ZSET)\n• Option Distribution (Hashes)\n• Matchmaking Queues\n• Idempotency Claims (SHA-256)"]
        MEM_FALLBACK["Embedded In-Memory Fallback\n(Auto-activates if Redis offline)"]
    end

    subgraph DataStorage["Persistence Layer (PostgreSQL 15 / Supabase)"]
        PG["PostgreSQL / Supabase Database\n• users & academic_batches\n• institutions (BANBEIS & English Medium)\n• universities, programs, fee_structures\n• admission_test_patterns & cycles\n• questions, exam_snapshots & mistake_vault\n• user_practice_progress (FSRS)"]
    end

    FA -->|REST HTTP / Fallback API| Gateway
    FA -->|Real-Time WebSocket| WS_GW
    FA -->|Direct SDK & Auth Sync| PG
    AP -->|Management REST + JWT| MGMT_R
    PE -->|Lightweight Snapshot REST| EXAM_R
    LP -->|Static / CDN Assets| Clients

    Gateway --> REDIS
    REDIS -.->|Fallback if down| MEM_FALLBACK
    Gateway --> PG
```

### Lifecycle & Sequence Workflows

```mermaid
sequenceDiagram
    autonumber
    actor Candidate as Student / Candidate
    participant App as Flutter Client
    participant Fastify as Fastify Engine (:4040)
    participant Redis as Redis 7.2
    participant DB as PostgreSQL / Supabase

    Note over Candidate, App: 1. Launch & Session Check
    App->>App: CacheService.loadProfile()
    alt Not Authenticated
        App->>Candidate: Display AuthScreen (Phone OTP / Social)
        Candidate->>App: Submits Phone Number (+880...)
        App->>DB: Send & Verify OTP via Supabase Auth
        DB-->>App: Access Token & Session Verified
    end

    alt Profile Incomplete
        App->>Candidate: Display OnboardingFlowScreen
        Candidate->>App: Select Medium, EIIN College, Target Unis
        App->>DB: SupabaseService.syncUserProfile()
        App->>Fastify: POST /api/v1/user/onboarding
    end

    Note over Candidate, App: 2. Core Dashboard Active
    App->>Candidate: Display MainDashboardScreen (Home, Plan, Bank, Test, History)

    Note over Candidate, Fastify: 3. Daily Exam Participation
    Candidate->>App: Selects Today's Daily Model Test
    App->>Fastify: GET /api/v1/qu/:slug
    Fastify->>DB: SELECT payload_json FROM exam_snapshots (<2ms)
    DB-->>Fastify: Pre-Materialized Exam Snapshot
    Fastify-->>App: Exam Details & Questions
    Candidate->>App: Fills Software OMR Sheet & Submits
    App->>Fastify: POST /api/v1/exam/:id/submit (with Idempotency-Key & Answers)
    Fastify->>Redis: Check & Claim Idempotency Key (SHA-256)
    Fastify->>DB: INSERT INTO exam_submissions
    Fastify->>Redis: ZADD leaderboard:exam:id compositeScore
    Fastify->>Redis: HINCRBY option telemetry
    Fastify-->>App: ExamSubmissionResult (Score, Rank, Feedback)

    Note over Candidate, Fastify: 4. Real-Time 1v1 PvP Battle Arena
    Candidate->>App: Taps "Start Duel" (e.g. BRACU:cse)
    App->>Fastify: WebSocket /ws/battle -> JOIN_QUEUE
    Fastify->>Fastify: RealBattleGateway Matchmaking
    Fastify-->>App: MATCH_FOUND & Questions Payload
    loop Each Question Round
        Fastify-->>App: ROUND_START (KaTeX Question + 20s Timer)
        Candidate->>App: Selects Answer
        App->>Fastify: SUBMIT_ANSWER
        Fastify-->>App: ROUND_RESULT (Live Points & Streak)
    end
    Fastify-->>App: MATCH_FINISHED (Winner Declaration & Confetti)
```

### Directory & Module Responsibilities

#### 1. Flutter Mobile & Web Client (`/lib`)
- `lib/main.dart`: Root entry point. Initializes `SupabaseService`, `CacheService`, `AppTheme`, and mounts `RootFlowController`.
- `lib/core/algorithms/fsrs.dart`: Free Spaced Repetition Scheduler (FSRS-4.5) algorithm implementation computing memory stability $S$, difficulty $D$, and retention $R(t) = (1 + 19 \cdot t / (9S))^{-0.5}$.
- `lib/core/config/app_config.dart`: Centralized environment configurations injected via `--dart-define` (`API_BASE_URL`, `WS_BASE_URL`, `SUPABASE_URL`, `SUPABASE_ANON_KEY`, `WEB_BASE_URL`, and auto-discovering candidate hosts `10.0.2.2:4040` / `127.0.0.1:4040`).
- `lib/core/models/`: Strongly-typed Dart data classes (`user_profile.dart`, `question.dart`, `exam_models.dart`, `university_target.dart`, `league.dart`).
- `lib/core/repositories/`:
  - `exam_repository.dart`: Edge Snapshot consumer (`/api/v1/qu/:slug`), offline disk caching, daily test loaders, local scoring engine fallback.
  - `institution_repository.dart`: BANBEIS directory of 20,000+ institutions.
  - `university_repository.dart`: Private university metadata and curriculum patterns.
- `lib/core/services/`:
  - `supabase_service.dart`: Supabase client wrapper.
  - `admission_plan_service.dart`: Dynamic preparation planner across 4 pillars.
  - `university_roadmap_service.dart`: University-specific admission blueprints.
  - `cache_service.dart`: L1 memory + L2 `SharedPreferences` cache.
- `lib/features/battle/`:
  - `battle_controller.dart`: WebSocket connection manager, ping/pong keepalive, room creation, matchmaking queues.
  - `battle_arena_view.dart`: Live 1v1 PvP duel UI with dual candidate health bars and score animations.

#### 2. Backend Engine (`/server`)
- `server/src/server.ts`: Entry point. Configures Fastify, CORS, JWT, PostgreSQL pool, Redis service, WebSocket server on `/ws/battle`, Socket.IO server on `/socket.io/`, static routes for `/admin` and `/m/:slug`.
- `server/src/battle/`:
  - `real_battle.gateway.ts`: RFC 6455 raw WebSocket implementation for real-time 1v1 duels with university-scoped queues (`BRACU:cse`, `NSU:bba`).
  - `battle.gateway.ts`: Socket.IO alternative gateway (currently redundant).
- `server/src/redis/redis.service.ts`: Redis 7.2 wrapper supporting Sorted Sets (`ZSET`) for leaderboards, Hashes (`HINCRBY`) for answer telemetry, SHA-256 idempotency claims, and in-memory fallback.
- `server/src/routes/`:
  - `exam.routes.ts`: Serves live exams, daily tests, submission processing with SHA-256 idempotency locks, leaderboard aggregation, and Edge Snapshots.
  - `question.routes.ts`: Question catalog filtering by subject, topic, university, and difficulty.
  - `auth.routes.ts`: Phone SMS OTP issuance & verification, social login token verification, and staff JWT login.
  - `onboarding.routes.ts`: Candidate onboarding persistence and university catalog endpoints.
  - `practice.routes.ts`: Spaced repetition practice nodes and progress tracking.
  - `management.routes.ts`: Admin Faculty Studio endpoints for question drafting and moderation.
  - `ai.routes.ts`: Socratic AI doubt solver endpoint.
- `server/src/db/`:
  - `schema.sql`: Core relational tables.
  - `schema_private_universities.sql`: Normalized university and admission models.
  - `schema_institutions.sql` & `schema_english_medium_institutions.sql`: BANBEIS and Cambridge/Edexcel institutions.
  - `schema_student_roadmap.sql`: Admission hiking blueprints, section mastery, and `mistake_vault` table with `get_student_roadmap` RPC.
  - `create_exam_snapshots_table.js` & `build_exam_snapshots.js`: Generates pre-baked JSON blobs with HMAC-SHA256 access keys for edge delivery.

#### 3. Admin Faculty Studio (`/admin`)
- Built with Next.js 16 and React 19 (coexisting with `admin/index.html` single-page fallback):
  - `admin/src/app/page.tsx`: Faculty control room with RBAC switcher, question authoring, question pool review, exam deployment, and live leaderboard telemetry.
  - `admin/src/components/question-builder-form.tsx`: Question authoring with instant LaTeX formula preview.
  - `admin/src/components/katex-preview.tsx`: Real-time KaTeX preview renderer.
  - `admin/src/components/exam-deploy-modal.tsx`: Exam scheduler configuring duration, marks, and negative marking.
  - `admin/candidate_exam.html`: Lightweight HTML5/JS candidate exam runner served at `/m/:slug`.

#### 4. Landing Page (`/landing`)
- Built with Next.js 16 and React 19:
  - `landing/app/page.tsx`: Marketing landing page.
  - `landing/app/components/Mascot3DBanner.tsx` & `MascotBanner.tsx`: Interactive Three.js canvas rendering a rigged Phoenix mascot.
  - `landing/app/components/SocraticDemo.tsx`: Interactive Socratic hint demonstration.

---

## 3. QA, Code Quality & Security Audit

### 3.1 Fatal Build & Compiler Blockers

1. **FATAL Syntax Defect in `lib/core/repositories/exam_repository.dart` (Line 167):**
   - **Root Cause:** An extra closing brace `}` prematurely terminates `class ExamRepository`.
   - **Impact:** 706 lines of methods (lines 168–874) become orphaned top-level functions, causing **46 cascade compilation errors** across Flutter screens and unit tests.
2. **FATAL Missing Root Layout in Next.js Admin:**
   - **Root Cause:** Next.js App Router strictly requires `admin/src/app/layout.tsx`.
   - **Impact:** Building `admin/` immediately fails with `Root layout is missing`.
3. **Type Errors in `lib/features/exam/presentation/screens/daily_exam_arena_screen.dart`:**
   - Lines 799, 965, 1125: References nonexistent `AppColorsExtension` instead of `AppColors`.
   - Lines 799, 1125: References `UniversityRoadmap activeUni` instead of `UniversityRoadmapData activeUni`.
   - Line 658: `testData['questions']` unconditionally invokes `[]` on a nullable map.

### 3.2 Critical Security Vulnerabilities & Threat Matrix

| Severity | Vulnerability | Location | Impact |
|---|---|---|---|
| **CRITICAL** | Permissive Supabase RLS Policy | `server/src/db/add_exam_rls.js:38-47` | Unrestricted read/write access to all user demographic records, GPAs, and exam submissions using the public `anonKey`. |
| **CRITICAL** | Pre-Exam Answer & Solution Leak | `server/src/routes/exam.routes.ts:660, 1003` | Exam JSON payload sent to candidates prior to submission contains `correctOption` and full `explanation`. Inspecting DevTools reveals all answers. |
| **CRITICAL** | Spoofable Social OAuth Authentication | `server/src/routes/auth.routes.ts:120-159` | Client provides `email`, `fullName`, and `providerId` without backend token verification with Google/Facebook, allowing account takeover. |
| **HIGH** | Administrative RBAC Bypass via Header | `server/src/middleware/rbac.middleware.ts:20-24` | Sending `x-dev-staff-role: super_admin` bypasses JWT verification in non-production environments. |
| **HIGH** | Hardcoded Staff Password | `server/src/routes/auth.routes.ts:202-212` | In non-production, any password is accepted. In production, password is hardcoded as plaintext `'prep404admin'`. |
| **HIGH** | Cryptographically Weak OTP | `server/src/routes/auth.routes.ts:31-33` | Uses `Math.random()` rather than `crypto.randomInt` for 6-digit verification codes. |
| **MEDIUM** | Stored XSS in Candidate Exam Portal | `admin/candidate_exam.html:237-258` | Questions rendered with `innerHTML` without HTML entity escaping. |
| **MEDIUM** | Silent Network Failure Swallowing | `lib/core/services/api_client.dart:51-53` | `catch (_) { return true; }` reports onboarding success to UI even if backend fails. |

### 3.3 Code Quality & Reliability Anti-Patterns
1. **Mock AI Disguised as Intelligence:**
   - Both backend (`server/src/routes/ai.routes.ts:12-26`) and Flutter frontend (`lib/features/ai_tutor/services/ai_socratic_tutor.dart:36-49`) return hardcoded Bengali strings regardless of input. No actual Gemini or LLM integration is active.
2. **Blanket Exception Swallowing:**
   - Multiple core services use empty `catch (_) {}` blocks, hiding network timeouts, serialization failures, and 500 responses.

### 3.4 Performance & Resource Bottlenecks
1. **1Hz Exam Screen Re-rendering:**
   - In `lib/features/exam/presentation/screens/live_model_test_screen.dart` (lines 154-161), root `setState()` is called every second by a periodic timer, re-rendering all KaTeX math formulas and the entire OMR bubble grid 60 times a minute.
2. **Un-memoized KaTeX Rendering:**
   - In `lib/features/exam/presentation/widgets/katex_question_view.dart`, LaTeX string parsing and AST generation occur repeatedly on every frame.
3. **External Image Hotlinking:**
   - `lib/core/widgets/university_logo.dart` fetches logos from `thumb.wikimedia.org` without custom User-Agent headers, resulting in frequent HTTP 429/403 rate-limiting errors.

### 3.5 Test Infrastructure & Coverage Review
- **Flutter Test Suite:** Unit and widget tests exist in `test/`, but are currently unrunnable due to syntax errors in `exam_repository.dart` and lack of `SharedPreferences.setMockInitialValues({})` in `widget_test.dart`.
- **Backend Test Suite (`server/`):** Zero automated test framework (no Jest, Vitest, or Supertest) installed.
- **Admin Studio Test Suite (`admin/`):** Zero automated tests installed.
- **Critical Algorithm Testing:** FSRS-4.5 spaced repetition scheduler (`lib/core/algorithms/fsrs.dart`) has 0 unit tests verifying memory retention curves, stability growth, and interval clamps.

---

## 4. Modularity & Reusable Component Analysis

### 4.1 Monolithic Hotspot Inventory (> 1,000 LOC)

| File Path | LOC | Category | Primary Architectural Violation |
|---|---|---|---|
| `lib/features/practice_map/presentation/screens/admission_hiking_roadmap_screen.dart` | **1,880** | Flutter Screen | **God Component**: UI, tickers, HUD, 3 modal sheets, and CustomPainter in a single state class. |
| `server/src/routes/exam.routes.ts` | **1,866** | Fastify Route | **God Route**: Routing, Zod validation, idempotency, DB transactions, grading, and Redis ZADD in one file. |
| `admin/index.html` | **1,922** | Web Frontend | **Monolithic File**: Single HTML file with Tailwind CDN, 1,160 lines of inline JS, KaTeX, and state logic. |
| `lib/features/onboarding/presentation/widgets/academic_info_step.dart` | **1,348** | Flutter Widget | **Massive Form**: SSC, HSC, O-Level, A-Level, geographic cascading pickers, and controllers in one widget. |
| `lib/features/exam/presentation/screens/daily_exam_arena_screen.dart` | **1,348** | Flutter Screen | **God Screen**: Timers, multi-host failover loops, launch modals, and national/university leaderboards. |
| `lib/core/services/university_roadmap_service.dart` | **1,312** | Core Service | **Hardcoded Data**: 850+ lines of static JSON maps and coordinates embedded directly in Dart code. |
| `lib/features/dashboard/presentation/screens/profile_settings_screen.dart` | **1,146** | Flutter Screen | Bloated settings screen with embedded modals and navigation flows. |
| `lib/features/battle/presentation/widgets/battle_arena_view.dart` | **1,129** | Flutter Widget | 7 different battle game states rendered in one file. |
| `lib/features/analytics/presentation/screens/exam_history_screen.dart` | **1,109** | Flutter Screen | Embeds two full screens and multiple private data models. |
| `lib/features/exam/presentation/screens/live_model_test_screen.dart` | **1,035** | Flutter Screen | Houses mode selection, countdowns, question palette, and OMR bubble rendering. |

### 4.2 Cross-Cutting Code Duplication Patterns

1. **Multi-Host Failover Loop Duplication:**
   - An identical loop iterating over `AppConfig.candidateApiHosts` is duplicated across:
     - `ExamRepository._getWithFallback` (lines 117–128)
     - `AdmissionPlanService.fetchAdmissionJourney` (lines 280–297)
     - `DailyExamArenaScreen._fetchDailyTestFromBackend` (lines 142–162)
     - `PrivateUniDashboardScreen._fetchDailyTestFromBackend` (lines 117–137)
2. **Exam Window & Countdown Timer Duplication:**
   - 10:00 AM – 10:00 PM slot calculations are copied between `daily_exam_arena_screen.dart` and `private_uni_dashboard_screen.dart`.
3. **Dual Battle WebSockets in Backend:**
   - `server.ts` concurrently mounts both Socket.IO (`BattleGateway`) and native RFC 6455 WebSockets (`RealBattleGateway`). Flutter only connects to `RealBattleGateway`; `BattleGateway` is redundant dead code.
4. **Admin Panel Divergence:**
   - `admin/index.html` (1,922 lines of vanilla HTML/JS) coexists with `admin/src/` (Next.js 16 / React 19 app), requiring double maintenance.

---

## 5. Concrete Decomposition Blueprints

### Blueprint 1: `admission_hiking_roadmap_screen.dart` (1,880 LOC -> 6 Modules)

```
CURRENT (Monolithic):
lib/features/practice_map/presentation/screens/
  └── admission_hiking_roadmap_screen.dart (1,880 LOC)
      ├── _AdmissionHikingRoadmapScreenState
      ├── HUD Cards & Gamified XP Badges
      ├── Milestone Trail Node Grid & Winding Path
      ├── Milestone Details Modal Sheet (200 LOC)
      ├── University Track Selection Sheet (170 LOC)
      ├── Preparation Horizon Selection Sheet (80 LOC)
      └── _MilestonePathPainter (CustomPainter)

PROPOSED (Modular Architecture):
lib/features/practice_map/
  ├── domain/models/
  │   ├── hiking_trail_node.dart             # HikingTrailNode, HikingNodeType
  │   └── admission_milestone_item.dart      # Milestone state & progress
  ├── presentation/
  │   ├── controllers/
  │   │   └── admission_roadmap_controller.dart # StateNotifier for horizon & track
  │   ├── screens/
  │   │   └── admission_hiking_roadmap_screen.dart # ~180 LOC: Coordinator screen only
  │   ├── widgets/
  │   │   ├── roadmap_hud_card.dart          # XP, Summit Readiness Gauge
  │   │   ├── roadmap_pillar_filter_bar.dart # Topic-wise, Subject-wise, Model Test filters
  │   │   ├── milestone_trail_canvas.dart    # Trail node rendering & connection
  │   │   ├── milestone_path_painter.dart    # Dedicated CustomPainter for Bezier paths
  │   │   └── milestone_token_widget.dart    # Completed, Active, Locked node animations
  │   └── modals/
  │       ├── milestone_details_modal.dart   # Syllabus breakdown, launch test trigger
  │       ├── university_track_picker_modal.dart # Engineering vs BBA vs Pharmacy picker
  │       └── plan_horizon_picker_modal.dart # 10-day, 30-day, 60-day switcher
```

### Blueprint 2: `academic_info_step.dart` (1,348 LOC -> 7 Sub-Forms)

```
CURRENT (Monolithic):
lib/features/onboarding/presentation/widgets/
  └── academic_info_step.dart (1,348 LOC)

PROPOSED (Modular Form Architecture):
lib/features/onboarding/presentation/widgets/academic_info/
  ├── academic_info_step.dart                 # ~210 LOC: Form stepper shell & validation
  ├── controllers/
  │   └── academic_form_state.dart            # Unified form state
  ├── components/
  │   ├── geographic_location_picker.dart     # Cascading Division -> District picker
  │   ├── academic_grade_chip_selector.dart   # Reusable GPA / A* A B C chip selector
  │   └── academic_section_card.dart          # Form section wrapper with validation badge
  └── forms/
      ├── nctb_ssc_form_section.dart          # SSC Board, Passing Year, GPA, School Dropdown
      ├── nctb_hsc_form_section.dart          # HSC Board, Group, College Dropdown
      ├── english_medium_o_level_section.dart # Cambridge/Edexcel, Subject Count
      └── english_medium_a_level_section.dart # A-Level Batch, Predicted/Final Grades
```

### Blueprint 3: `server/src/routes/exam.routes.ts` (1,866 LOC -> Layered Fastify Architecture)

```
CURRENT (Monolithic):
server/src/routes/
  └── exam.routes.ts (1,866 LOC)

PROPOSED (Layered Backend Architecture):
server/src/
  ├── middleware/
  │   └── idempotency.middleware.ts           # Reusable SHA-256 idempotency guard
  └── modules/exam/
      ├── exam.routes.ts                      # ~120 LOC: Route declarations & Zod schemas
      ├── exam.controller.ts                  # ~180 LOC: Request parsing, reply dispatch
      ├── services/
      │   ├── exam_query.service.ts           # Fetch exams, slugs, today's test
      │   ├── exam_scoring.service.ts         # Grade answers, apply negative marks
      │   ├── exam_leaderboard.service.ts     # Redis Sorted Sets & rank computation
      │   └── exam_snapshot.service.ts        # Pre-materialized edge JSON snapshot generator
      └── repositories/
          └── exam.repository.ts              # SQL queries on exams, questions, submissions
```

### Blueprint 4: Unification of Daily Exam Arena & Dashboard Exam Logic

```
EXTRACT AND SHARE:
lib/core/services/
  └── daily_exam_slot_service.dart            # Single source of truth for slot times & countdowns
lib/core/network/
  └── resilient_api_client.dart               # Centralized multi-host failover and retries
lib/features/exam/presentation/widgets/
  ├── daily_exam_live_banner.dart             # Shared exam countdown banner
  ├── exam_launch_dialog.dart                 # Shared mode selection (OMR vs Interactive)
  └── exam_timer_pill.dart                    # ValueNotifier-based isolated timer
```

### Blueprint 5: Decoupling Data Catalogs from Runtime Services

```
CURRENT:
lib/core/services/university_roadmap_service.dart (1,312 LOC with 850 lines of static maps)
lib/core/services/admission_plan_service.dart (974 LOC with 450 lines of static topic drills)

PROPOSED:
assets/data/
  ├── university_roadmaps.json                # Blueprint patterns and syllabus structures
  └── admission_drills.json                   # High-yield topic drill definitions per track
lib/core/models/
  └── university_roadmap_data.dart            # Pure domain data classes
lib/core/repositories/
  └── university_roadmap_repository.dart      # Reads from DB/API with local asset fallback
lib/core/services/
  ├── university_roadmap_service.dart         # Reduced to ~140 LOC of pure business logic
  └── admission_plan_service.dart             # Reduced to ~200 LOC of milestone generation
```

### Blueprint 6: Main App Shell Modularization (`main.dart` 761 LOC)

```
CURRENT:
lib/main.dart (761 LOC)

PROPOSED:
lib/
  ├── main.dart                               # ~35 LOC: Clean bootstrap & platform binding
  ├── app.dart                                # ~60 LOC: Prep404App & MaterialApp setup
  └── features/app_shell/presentation/
      ├── controllers/root_flow_controller.dart # Session routing gate
      ├── screens/main_dashboard_screen.dart    # Tab shell & IndexedStack
      └── widgets/
          ├── prep404_logo.dart                 # Wordmark & branding widget
          ├── prep404_bottom_nav_bar.dart       # 5-tab custom nav bar
          └── study_streak_modal.dart           # Streak & XP boost bottom sheet
```

---

## 6. Prioritized Actionable Remediation Roadmap

```mermaid
flowchart LR
    P0["P0: Fatal Build & Security Blockers\n• Fix exam_repository.dart line 167\n• Add admin/src/app/layout.tsx\n• Lock Supabase RLS on users\n• Strip answers from exam endpoints"]
    P1["P1: Core Performance & Duplication\n• Create ResilientApiClient\n• Create DailyExamSlotService\n• Isolate 1Hz timer in exam runner\n• Remove BattleGateway (Socket.IO)"]
    P2["P2: Monolith Decomposition\n• Split admission_hiking_roadmap\n• Split academic_info_step\n• Layer exam.routes.ts\n• Extract static JSON catalogs"]
    P3["P3: Quality & Test Automation\n• Add server/ tests (vitest + supertest)\n• Add FSRS algorithm unit tests\n• Complete Next.js Admin migration"]

    P0 --> P1 --> P2 --> P3
```

### Phase P0: Fatal Build & Security Fixes (Immediate)
1. **Fix Syntax in `lib/core/repositories/exam_repository.dart`:** Remove the rogue closing brace at line 167 so the 706 lines of orphaned methods re-enter `ExamRepository`.
2. **Create `admin/src/app/layout.tsx`:** Add standard Next.js root layout with `<html>`, `<body>`, and Tailwind CSS imports.
3. **Lock Supabase RLS:** Replace `USING (true) WITH CHECK (true)` on `users` and `exam_submissions` in `add_exam_rls.js` with `auth.uid() = id`.
4. **Prevent Exam Answer Leaks:** Remove `correctOption` and `explanation` from `/api/v1/qu/:slug` and `/api/v1/daily-test/today` payloads; return them only upon exam submission.
5. **Secure Authentication:** Add server-side OAuth token verification in `/api/v1/auth/social` and remove `x-dev-staff-role` header bypass from `rbac.middleware.ts`.

### Phase P1: Networking, Performance & Gateway Consolidation
1. **Consolidate Failover Requests:** Implement `ResilientApiClient` to eliminate the duplicated 4-host failover loops.
2. **Unified Exam Timer Service:** Implement `DailyExamSlotService` to drive both the Home Tab and Daily Test Arena countdowns.
3. **Optimize Exam Screen Rendering:** Refactor `LiveModelTestScreen` timer from root `setState()` into an isolated `ValueNotifier` widget.
4. **Remove Redundant Gateway:** Delete `server/src/battle/battle.gateway.ts` and remove Socket.IO setup from `server.ts`.

### Phase P2: Screen & Route Decomposition
1. **Decompose `admission_hiking_roadmap_screen.dart`:** Extract HUD, modals, and `MilestonePathPainter` into dedicated files (< 220 LOC each).
2. **Decompose `academic_info_step.dart`:** Split into NCTB and English Medium sub-forms.
3. **Layer `exam.routes.ts`:** Separate route registration, controllers, scoring services, and database queries.
4. **Externalize Static Data:** Move static university catalogs from `UniversityRoadmapService` and `AdmissionPlanService` into `assets/data/`.

### Phase P3: Testing & Admin Panel Unification
1. **Automated Server Testing:** Install `vitest` and `supertest` in `server/package.json` and create automated test suites for exam submission and battle matchmaking.
2. **Algorithm Test Coverage:** Write unit tests for `FSRSAlgorithm` (`lib/core/algorithms/fsrs.dart`).
3. **Retire Monolithic Admin:** Migrate all remaining admin features to `admin/src/` (Next.js) and deprecate `admin/index.html`.

---

## 7. Execution Progress & Completed Remediations Ledger

| Remediation Item | Target File / Area | Action Taken |
|---|---|---|
| **Direct DB Snapshot Sanitization** | Supabase PostgreSQL `exam_snapshots` table | Directly updated all **487 pre-materialized snapshots in the database**, stripping `correctOption`, `explanation`, and `is_correct` flags from edge payloads. |
| **Edge Snapshot Generator Anti-Cheat** | `server/src/db/build_exam_snapshots.js` | Removed answer extraction from pre-baked exam snapshots; solutions strictly quarantined on server until submission. |
| **PvP Duel Score Manipulation Lock** | `server/src/battle/real_battle.gateway.ts` | Disallowed client-supplied `timeRemainingSeconds`; enforced server-authoritative timer for duel point calculations. |
| **Exam Speed & Overtime Anti-Cheat** | `server/src/routes/exam.routes.ts` | Enforced $<0.5\text{s}$ per-question bot rejection (`SUSPICIOUS_SPEED`), overtime unranked practice disqualification, and Sybil non-UUID leaderboard barring. |
| **Dynamic Database Sync for Blueprints**| `lib/core/services/university_roadmap_service.dart` | Connected `UniversityRoadmapService` to live Supabase DB (`universities` & `admission_test_patterns`), retaining catalog as resilient offline fallback. |
| **University Catalog Monolith Extraction**| `lib/core/services/university_roadmap_catalog.dart` | Extracted 1,120 LOC of static data, reducing `university_roadmap_service.dart` from 1,311 LOC to 192 LOC. |
| **Unified Resilient Networking Helper** | `lib/core/network/resilient_api_client.dart` | Extracted single HTTP client, replacing 4 duplicate candidate-host failover loops across repositories and screens. |
| **Mountain Trail Painter Extraction** | `lib/features/practice_map/presentation/widgets/milestone_path_painter.dart` | Extracted 93-line custom Bézier path painter from `admission_hiking_roadmap_screen.dart`. |
| **Academic Form Components Extraction** | `lib/features/onboarding/presentation/widgets/academic_info/` | Created reusable `AcademicSectionCard` and `AcademicOptionChip` components. |
| **Dead WebSocket Gateway Removal** | `server/src/battle/battle.gateway.ts` | Deleted 235 lines of legacy, unreferenced Socket.IO gateway code. |
| **FSRS Algorithm Test Suite** | `test/unit/fsrs_test.dart` | Added 4 automated unit tests verifying mathematical retrievability decay and stability compound growth. |
| **Flutter Compiler & Type Fixes** | `daily_exam_arena_screen.dart` & `widget_test.dart` | Fixed `AppColorsExtension`, `UniversityRoadmapData`, null-safe map index, and injected mock `SharedPreferences`. |
| **Direct Database Seeding of Blueprints** | Supabase PostgreSQL `university_blueprints` table | Seeded and upserted **13 comprehensive blueprints** across all 8 major universities (NSU SEPS/SBE/SHLS, BRAC CSE/BBS, EWU ENG/FBA, IUB SETS/SB, UIU, AIUB, AUST, UAP) with sections, marks, and target cutoffs directly into PostgreSQL. |
| **Database Snapshot Verification** | Supabase PostgreSQL `exam_snapshots` table | Ran automated SQL scanner verifying **487/487 snapshots** in the database are 100% clean and leak-free. |
| **Hiking Roadmap Modal Decomposition** | `lib/features/practice_map/presentation/widgets/` | Extracted `UniversityTrackPickerSheet` and `HorizonPickerSheet`, reducing `admission_hiking_roadmap_screen.dart` by 320 LOC. |
| **Daily Exam Arena Views Decomposition** | `lib/features/exam/presentation/widgets/` | Extracted `UniversityLeaderboardView`, `NationalLeaderboardView`, and `PastExamsView`, reducing `daily_exam_arena_screen.dart` by over 500 LOC. |
| **Exam Scoring & Anti-Cheat Engine** | `server/src/services/exam_scoring.service.ts` | Extracted centralized scoring, negative marking calculation, feedback generation, and bot speed checks into reusable service. |
| **Backend Automated Unit Test Suite** | `server/test/exam_scoring.test.ts` | Implemented automated testing suite executed via `npm test` verifying anti-cheat speed detection, negative marking arithmetic, and telemetry tracking. |
| **Blueprint Management Route Decomposition** | `server/src/routes/blueprint_management.routes.ts` | Extracted dynamic blueprint catalog, section quota generator, and warm-cached daily test setters, dropping `management.routes.ts` from 1,131 to 692 LOC. |
| **AI Variant Generator Route Decomposition** | `server/src/routes/ai_variant_generator.routes.ts` | Extracted math & English distractor/variant generator into an independent micro-route module. |
| **Admission Journey Route Decomposition** | `server/src/routes/admission_journey.routes.ts` | Extracted 400+ LOC of dynamic university test journey pipelines into dedicated controller. |
| **Public Exam & Snapshot Route Decomposition** | `server/src/routes/public_exam.routes.ts` | Extracted public exam link resolution, edge snapshot delivery, and bot-safe candidate submissions, dropping `exam.routes.ts` from 1,834 to 1,155 LOC. |
| **Live Exam Runner Modularization** | `lib/features/exam/presentation/widgets/` | Extracted `ExamModeSelectionView`, `ExamSubmitConfirmDialog`, `ExamQuitConfirmDialog`, `ExamFilterBar`, and `ExamBottomActionBar`, reducing `live_model_test_screen.dart` from 1,085 to 685 LOC. |
| **Admission Hiking Roadmap Modularization** | `lib/features/practice_map/presentation/widgets/` | Extracted `RoadmapTopSelectorBar`, `RoadmapGamifiedHudCard`, `RoadmapPillarFilterBar`, `RoadmapSummitGate`, and `RoadmapMilestoneNode`, reducing `admission_hiking_roadmap_screen.dart` from 1,301 to 572 LOC. |
| **Private Uni Dashboard Modularization** | `lib/features/dashboard/presentation/screens/` & `widgets/` | Extracted `DashboardUniversityCarousel`, `DashboardTodayTestCard`, and `DashboardSectionPatternList`, dropping `private_uni_dashboard_screen.dart` from 881 to 308 LOC. |
| **Daily Exam Arena Card & Filter Extraction** | `lib/features/exam/presentation/widgets/` | Extracted `DailyExamLiveCard` and `DailyExamUniversityFilter`, reducing `daily_exam_arena_screen.dart` from 838 to 379 LOC. |
| **Academic Demographic & Geo Profile Extraction** | `lib/features/onboarding/presentation/widgets/academic_info/` | Extracted `PersonalGeoInfoCard`, reducing `academic_info_step.dart` from 668 to 323 LOC. |
| **Question Management Route Modularization** | `server/src/routes/question_management.routes.ts` | Extracted questions listing, drafting, revisions, exam deployments, and telemetry, reducing `management.routes.ts` from 751 to 258 LOC. |
| **End-to-End Anti-Cheat Automated Suite** | `server/test/e2e_anti_cheat_verify.ts` | Added automated Fastify integration tests to `npm test` verifying zero pre-test answer leakage, bot speed rejection, blueprint inventory, and anti-scraping headers. |


