# Prep404 — Complete Platform Feature Specification & System Architecture

> **Prep404** (Brand Motto: *"Failure Not Found"*) is an enterprise-grade competitive examination and university admission preparation platform engineered and operated by **FourZeroFour Technologies**, tailored specifically for Bangladeshi higher-education admission aspirants (Engineering, Medical, University General / GST, and Elite Private Universities) and global standardized test-takers.

> [!IMPORTANT]
> **MANDATORY ARCHITECTURE BOUNDARY — SUPABASE IS STRICTLY AUTH-ONLY:**
> **Supabase is NEVER used as a PostgreSQL database, PostgREST query layer, storage backend, or migration target.**
> - **Supabase Auth Only**: Used exclusively for **Google Sign-In** (`google_sign_in` / OAuth), **Email/Password Sign-Up with email verification**, password reset, JWT/JWKS verification, and `app_metadata.prep404_staff_role` claims.
> - **All PostgreSQL Data Lives on Self-Hosted AWS Lightsail PostgreSQL 18 (`rxxeron/prep404-backend`)**: Every database table, schema (`identity`, `content`, `assessment`, `battle`, `progress`, `ai`, `billing`, `community`), SQL migration (`db/migrations/*.sql`), and query runs against Prep404's self-hosted PostgreSQL 18 cluster on AWS Lightsail — **never** `*.supabase.co`, `pooler.supabase.com`, `supabase.from(...)`, or `supabase.rpc(...)`. All client apps (`prep404`, `admin`, `staff`, `mentor`, `pay`) talk strictly to `https://api.prep404.app/api/v2/*`.

---

## 1. **Executive Product Overview & Core Tenets**

Prep404 bridges the gap between traditional coaching centers, rote textbook drilling, and authentic physical admission exams. It operates as a unified monorepo housing three interconnected systems:

### **System Architecture & Core Directory Topology**

Under the main **`Prep404`** workspace folder, the platform is cleanly structured with **Flutter as the Sole Primary Mobile Application**:

1. **Flutter Mobile Application** ([`flutter/`](file:///e:/PREP404/flutter) • [GitHub](https://github.com/rxxeron/prep404)): **The Primary Production Target** built with **Flutter 3** and **Dart**. Delivers timed exams, OMR simulations, real-time 1v1 PvP battles, syllabus hiking trails, native Google/Facebook authentication, offline resilience, and the complete 7-library animation & GPU shader physics suite.
2. **React Native & Expo Application** ([`react/`](file:///e:/PREP404/react)): Secondary / auxiliary prototype codebase.
3. **Staff Management Studio / Admin Panel** ([`admin/`](file:///e:/PREP404/admin) • [GitHub](https://github.com/rxxeron/prep404_admin)): Built with **Next.js 15**, **React 19**, and **Tailwind 4**, providing split-screen LaTeX authoring, blueprint scheduling, moderation queues, learner support, and audit telemetry.
4. **High-Throughput Core v2 Backend (`rxxeron/prep404-backend` on AWS Lightsail)**: Built with **Fastify 5**, **TypeScript**, **Self-Hosted PostgreSQL 18 (AWS Lightsail)**, **Redis 8**, and **WebSockets (`ws`)**, enforcing server-authoritative scoring, anti-cheat, live rankings, and idempotent submissions. (**Supabase is strictly Auth-only** — never used for PostgreSQL.)
5. **Datasets & AI Pipeline Hub** ([`datasets_for_ai/`](file:///e:/PREP404/datasets_for_ai)): Centralized hub for admission question bank extraction and vision AI training:
   - **`book_scans/`**: 3,500+ raw high-resolution question bank scans across SAT, Physics, ACS, IBA, Engineering, and General Admission.
   - **`extracted_parsed_data/`**: 1,000+ atomic structured JSON question batches parsed and sanitized via Vision LLMs.
   - **`scanner_tools/`**: Cloudflare Worker and local SSL camera scanner backends for multi-device batch scanning.
   - **`scan_samples/`**: Isolated OCR verification slices, crops, and evaluation response records.

#### **Supporting Project Modules ("The Rest")**
- **`docs/`**: Master documentation center containing `audits/` (audit & security reviews), `guides/` (setup, checklists, and company profiles), `pitch/` (presentation decks & HTML interactives), and `ui_inspiration/`.
- **`landing/`**: Next.js marketing showcase and candidate onboarding web portal.
- **`Brand Identity/`**: Official brand guidelines, typography, color tokens, and vector mascot assets.
- **`pitch_video/`**: Scripted Remotion/browser video rendering pipeline.
- **`remote_ai_service/`**: GPU worker pool, Cloudflare Tunnel orchestration, and remote Ollama inference nodes.
- **`tools/`**: Ingestion scripts, banbeis scrapers, dataset compilation pipelines, and verification utilities.
- **`Prep404_User_Inputs/`**: Historical conversation logs and user prompt archives.
- **`scratch/`**: Temporary scratchpads and intermediate experimental files.

```mermaid
flowchart TD
    subgraph Clients["Prep404 Client Layer"]
        App["Learner Flutter App\n(prep404)"]
        Admin["Admin Staff Studio\n(prep404_admin)"]
        Landing["Landing & Showcase\n(prep404-landing-page)"]
        PublicExam["Public Candidate Room\n(/m/:slug Web Page)"]
    end

    subgraph Server["Prep404 API & Real-time Layer (prep404_server)"]
        API["Fastify REST Engine\n(Zod Validation / RBAC)"]
        BattleWS["1v1 PvP WebSocket Gateway\n(/ws/battle)"]
        Scoring["Server-Side Scoring &\nIdempotency Engine"]
    end

    subgraph Data["Persistence & Auth Boundary"]
        SupabaseAuth["Supabase Auth ONLY\n(Google & Email Auth / JWKS)"]
        Postgres["Self-Hosted PostgreSQL 18\n(AWS Lightsail · Schema-per-Service)"]
        Redis["Redis 8 In-Memory Engine\n(Streams / ZSET Leaderboards / Locks)"]
    end

    App -->|JWT / HTTPS /api/v2/*| API
    App -->|WebSockets /ws/v2/battle| BattleWS
    App -->|Auth Only (Zero DB Queries)| SupabaseAuth
    Admin -->|Staff JWT / REST| API
    PublicExam -->|Idempotent Submit| API
    Landing -->|Route to App / Docs| App

    API --> Postgres
    API --> Redis
    BattleWS --> Redis
    BattleWS --> Postgres
    API -->|JWT / JWKS Verify Only| SupabaseAuth
```

### **Core Design & Pedagogical Tenets**
- **Academic Seriousness Over Cheap Gamification**: Zero short-video feeds, reels, algorithmic doom-scrolling, or artificial distraction loops. Every minute spent in Prep404 directly increases problem-solving velocity and conceptual retention.
- **Physical Exam Fidelity & Authentic Marking Rules**: Real-world admission environments are reproduced through strict time gates, university-accurate marking rules (**0.00 / No Negative Marking** for all 8 Bangladeshi private universities — NSU, BRACU, UIU, AIUB, EWU, IUB, AUST, UAP; **-0.25** only for public/medical tracks where officially enforced), and authentic mathematical typesetting via **KaTeX**.
- **Zero Mock & Zero Fabricated Data**: Admission cycles use 100% officially verified `.edu`/`.ac.bd` dates (displaying **`TBA`** honestly when unannounced), scorecards show real attempt metrics without hardcoded cut-offs, and leaderboards render live server data only.
- **Zero Content Guesswork (Strict Content Hygiene)**: Timed MCQ routines strictly filter out non-MCQ descriptive or drawing items lacking option keys. Written and architectural drawing questions are isolated into specialized evaluation tracks.
- **Learner Autonomy & Zero Lock-In**: Academic curriculum, target unit, HSC batch, and dream institutions remain **100% editable** at all times from the Profile Hub without administrative lockouts.
- **Dual Visual Comfort**: Light theme provides an off-white `#F9FAFB` exam-script feel; dark mode delivers an eye-friendly `#111827` nocturnal slate engineered for late-night study marathons.

### **Unified Stack Orchestration & Self-Healing Dev Launchers**

The monorepo includes zero-config development orchestration scripts (`start_all.bat`, `start_all.ps1`, `stop_all.bat`, `stop_all.ps1`) engineered to operate identically on both `D:\Prep404` and `E:\01_Development_Projects\Prep404`:
- **Automated Dependency Verification & Healing**: Before service startup, the launcher inspects `server/`, `admin/`, `landing/`, and `flutter/`. If `node_modules`, compiled runtime entrypoints (`tsx/dist/cli.mjs`, `pg-protocol/dist/index.js`), or `.dart_tool/package_config.json` are absent or corrupted, it automatically runs `npm install` and `flutter pub get`.
- **Port Allocation**: Fastify API (`4040`), Admin Studio (`3001`), Landing Page (`3000`), and Redis (`6379`).
- **Health Gate**: Actively monitors `http://127.0.0.1:4040/health` and `http://127.0.0.1:3001` with retry backoff before printing the ready banner.

---

## 2. **Complete Learner App Features (`lib/features/`)**

The learner application is organized cleanly under a feature-first architecture supporting high responsiveness, offline caching, and instant interaction feedback.

### **2.1 Authentication & Identity Setup (`features/auth/` Primary Flutter App)**
- **Social OAuth (Feature-Flagged)**:
  - Direct **Google Sign-In** (`google_sign_in` + Supabase Web OAuth for `app.prep404.app`), active by default.
  - **Facebook Sign-In** (`signInWithFacebook()`), hidden behind `ENABLE_FACEBOOK_AUTH` (`false` by default until Facebook OAuth credentials are configured).
- **Segmented Sign In / Sign Up Mode Switcher**:
  - One-tap animated toggle between **Sign In** and **Sign Up** modes.
- **Manual Email & Password Authentication with 6-Digit Verification Code**:
  - **Sign Up Mode**: Candidate inputs Full Name, Student Email, Password, and Confirm Password (with visibility toggle). Registration dispatches an email confirmation with a **6-digit verification code**.
  - **Sign In Mode**: Candidate inputs Email and Password for direct authentication. If unconfirmed or 2FA required, prompts for the 6-digit verification code.
  - **6-Digit OTP Verification Screen (`OtpVerificationCard`)**: Clean digit entry box with 6-digit validation, auto-paste, change destination option, and instant token exchange.
- **Bangladeshi Mobile Phone (+880 SMS) Fallback (Feature-Flagged)**:
  - Hidden behind `ENABLE_PHONE_OTP_AUTH` (`false` by default until SMS OTP gateway billing is enabled); when enabled, toggles between Email/Password and Mobile SMS OTP (`+880` fixed prefix with 10-digit validation).
- **3-Stage Root Flow & Route Protection Engine (`RootFlowController`)**:
  - **Stage 1 (Entry Splash)**: `Prep404EntrySplash` displays the 60fps animated Prep404 squircle brand logo, warm glow, and status text.
  - **Stage 2 (Session Verification)**: Inspects Supabase PKCE session and local persistent cache. If unauthenticated, routes immediately to `/auth`.
  - **When a sign-in runs out (`SessionRenewal`)**: a request whose sign-in has already ended waits up to two seconds for a new one before it is sent; without a connection only the first requests wait. A request the server refuses with `401` is held while the sign-in is renewed, then sent once more, only within the same session: never after someone logged out and in again. Requests refused together share one renewal; 1v1 battle and Bhaiya's chat use it too. The learner is logged out only when it cannot be renewed; `/auth` then says "Your sign-in ended. Please sign in again." A phone without a connection keeps its sign-in and shows saved data.
  - **Switches in admin**: Each of the 12 switches turns a part off for learners. The server refuses what that part would begin (403 `feature_off`), and the page says that it is switched off for a short while (`FeatureGate`). What already runs goes on: an exam can be finished, a payment completed.
  - **Fonts first (web)**: The web app loads its main fonts before it draws the first page, for at most 2 seconds, so the page is not laid out again for each font.
  - **Slow connections**: A request may take 15 seconds before a page says it could not load (it was 4). No connection at all is still told at once.
  - **Saved data notice**: Home and Adaptive plan say "Couldn’t refresh just now. This is what we last loaded for you." when they show saved data. They no longer claim the learner is offline, because a refused or failed request looks the same.
  - **Stage 3 (Onboarding & Profile Gate)**: If authenticated but candidate hasn't configured target universities, BANBEIS institution, and academic batch (`!profile.isOnboarded`), routes immediately to `/onboarding`. Only fully onboarded candidates proceed to the main Dashboard.
- **Zero Synthetic Mock Data & True Identity Verification**: Every candidate session is cryptographically authenticated via Supabase PKCE OAuth, native Google Play Services Credential Manager, Facebook Sign-In, or verified 6-digit email confirmation codes. Synthetic guest bypasses, mock tokens, and hardcoded user records are strictly prohibited across all client and server runtimes.

---

### **2.2 Onboarding & Academic Profiling (`features/onboarding/`)**
A multi-step onboarding wizard tailors the user experience to the candidate's exact admission curriculum:

1. **Medium & Curriculum Selector**:
   - **Bangla Medium (HSC)**: National Curriculum & Textbook Board (NCTB) standard syllabus.
   - **English Version (NCTB)**: English translation of the national curriculum.
   - **English Medium (O/A Level)**: Cambridge Assessment International Education (CAIE) and Pearson Edexcel curricula.
   - **Madrasah Board (Alim)**: Islamic religious board curriculum.
2. **Target University & Unit Selector**:
   - **Engineering Units**: BUET, RUET, KUET, CUET, BUTEX, MIST.
   - **Medical & Dental**: Government and private medical colleges (BMDC syllabus).
   - **University General & GST**: Dhaka University (DU 'KA' Science, 'KHA' Arts, 'GA' Business), Jahangirnagar University (JU), Rajshahi University (RU), Chittagong University (CU), and GST General Cluster.
   - **Top-Tier Private Universities (Spring 2027 Verified Catalog)**: North South University (NSU), BRAC University (BRACU), Independent University Bangladesh (IUB), Ahsanullah University of Science and Technology (AUST), American International University-Bangladesh (AIUB), United International University (UIU), East West University (EWU), University of Asia Pacific (UAP). All university profiles feature verified real-world **Spring 2027** admission cycles, accurate faculty-to-program mappings (`academic_units` -> `programs`), and exact application fees (AUST ৳800, NSU ৳2,000, BRACU ৳1,750, EWU ৳1,500, IUB ৳1,500, UIU ৳1,000, AIUB ৳1,000, UAP ৳1,200), fully editable from the Staff Admin Panel.
   - **Universal Ascending Natural Sort Law ($A \to Z$, then $0 \to 9$)**: Every single selection dropdown, administrative geographic entity (Divisions, Districts, Thanas), curriculum batch (SSC passing years, HSC/A-Level batches), degree program, and university catalog is strictly ordered ascending using the universal `AppSorter` algorithm.
   - **Dynamic Network-First Repository Architecture & Live Refresh**: `InstitutionRepository` and `UniversityRepository` (`db_universities_v2027` versioned cache with `forceRefresh` support) query `https://api.prep404.app/api/v2/*` backed by **self-hosted AWS Lightsail PostgreSQL 18** (`content` schema) and auto-refresh when stepping into Target Universities (`UniversitySelectionStep`), with an on-screen refresh trigger and offline cache fallback resilience. (Zero direct Supabase PostgREST queries.)
3. **Academic Database & Institution Search**:
   - Searchable modal dropdown indexing **39,223 official BANBEIS institutions** and **225 English Medium schools**.
   - Searchable by institution name, official government **EIIN (Educational Institute Identification Number)**, or district/thana.
   - HSC batch designation (2024, 2025, 2026, or "Second Timer" candidate).
   - SSC and HSC GPA tracking with decimal precision up to 5.00.
4. **Local SQLite / Offline Draft Auto-Save Engine (`OfflineStorageService` & `OfflineDatabaseContracts`)**:
   - **Zero Progress Loss**: As students select curriculum medium, type candidate credentials, select administrative divisions/districts, fill academic history (SSC/HSC/O-Level/A-Level), and pick target universities, changes are continuously auto-saved locally into persistent offline storage.
   - **Seamless Draft Recovery**: If a candidate closes the app, kills the process, or loses battery halfway through onboarding, the app immediately rehydrates all previously entered fields and selections upon relaunch with zero re-entry required.
   - **Offline Database Contract (`offline_database.dart`)**: Comprehensive SQLite schemas covering `offline_onboarding_drafts`, `offline_cached_exams` (zero-internet exam packs), `offline_pending_submissions` (idempotent submission sync queue), `offline_cached_questions`, and `offline_mistakes`.
   - **Draft Lifecycle Cleanup**: Upon successful submission and registration completion, the local draft is securely purged.

---

### **2.3 Dashboard Command Center (`features/dashboard/`)**
The main landing screen serves as the daily operational base for candidates:

- **Personalized Student Journey Card**: Displays candidate greeting, target unit, active study streak, earned XP, and current league badge.
- **Admission Test Countdown Tickers**: Live countdown clocks displaying days, hours, and minutes remaining until major target exams (DU KA, BUET, Medical, NSU, BRACU).
- **Quick Action Navigation Hub**:
  - **Daily Live Exam** (Tangerine banner)
  - **Question Bank Hub** (Plum banner)
  - **Mistake Vault** (Crimson badge)
  - **Socratic AI Doubt Solver** (Emerald indicator)
- **Subject Mastery & Syllabus Progress Tracker**: Visual progress bars showing chapter completion and retention strength across Physics, Chemistry, Mathematics, Biology, English, and General Knowledge.
- **The Panda Companion** (`lib/features/companion/`): A 3D panda that lives in the "Your next step" card on Home, standing on the start button, and looks over the answer sheet after each practice answer.
  - **Mood**: Energy from 0 to 100, worked out on the device from `/api/v2/me/today` (streak, minutes studied, reviews due). Effort fills it, never marks. Low energy means sleepy, never ill or upset.
  - **Practice**: Smiles after a right answer; only its eyes show after a wrong one. It appears only when there is free space above the sheet, so it never covers a question or an answer. It is not shown while a question is being answered, in live exams or model tests, in Ask Bhaiya, or on payment pages.
  - **Session result**: Stands beside the score after every finished session, whatever the score. The session that meets the daily goal gets a flip or a cheer, once a day.
  - **Reviews finished**: Waves on the "You're all caught up" page. It loads only when that page is first opened.
  - **Morning, afternoon and night**: On Home it stands in front of a round sky that follows the clock of the learner's device. Morning (5 to 12): it has a cup of tea and sips it. Afternoon (12 to 18): it plays. Night (18 to 5): it puts on a nightcap, lies down on a mat and sleeps. A tap opens its room, as at any other time. What the learner chose to wear always wins over the tea and the nightcap. The hours are in `PandaTime`, what it does then is `times` in the content pack, and slower devices get the same as still pictures (`sky/<time>.webp`, `still/sleeping.webp`). Between midnight and 5 the greeting says "Good evening", not "Good morning".
  - **Study moments** (`PandaMoment`): On Home it says one thing in a speech bubble, each at most once a day: "You're back!" after 3 days or more without a streak (it runs in and hugs), "You are ready" in the hour before the daily test opens (only with a target university), and "It's late" from 23 to 4. After a practice session it does the goal flip, or else is relieved when the day's first session came after 20:00 and saved a streak of 2 or more, or yawns late at night, or is proud. It bows on the exam marksheet, whatever the score. The moves are `reactions` in the content pack; the public app-config key `panda.moments` changes the words or turns one off: `{"late_night": {"en": "…", "bn": "…"}, "exam_soon": false}`.
  - **Short games** (`PandaGame`): After a practice session with 5 or more answers, the result offers one game: *Catch* (tap the ball back, three misses), *Hide and seek* (find it behind three bushes, five rounds) or *Copy me* (repeat its moves, up to five rounds; two slips are forgiven). Each takes about a minute, and the next one waits for the next session. Not offered late at night, on devices too slow for the live panda, or with reduced motion. The best score stays on the device. The games are `panda/games.js` on the panda's page; the public app-config key `feature.panda_games` = `false` turns them off for everyone.
  - **Furniture and festival rooms**: *Rooms* also has furniture, one piece on the left, on the right and on the wall; it is saved with the look (`items.left`, `items.right`, `items.wall`), shows only in the panda's room and makes way for a game. A room with `get: {"by": "dates", "dates": [["2027-02-15", "2027-02-22"]]}` is open to everyone on those days in Dhaka time and shows two weeks ahead with its opening day; afterwards the panda is back in the study room. Christmas, Ekushey, independence and victory, Eid and Durga Puja are in the content pack. The Eid and Puja days are set a year at a time.
  - **Streaks**: Replaces the flame on the streak page. The best streak earns a school bag (3 days), side flip (7), backflip (14), graduation cap (30) and golden scarf (60). A new one is shown once, then when the panda is tapped. The list is `PandaReward` in the app and `get` in the content pack; keep them the same.
  - **Tour**: Up to four steps on Home (start button, daily goal, Practice, streak) for a new learner, once, with Skip always there. Anyone can open it from Settings, "Take the tour". The public app-config key `panda.tour` replaces it without a release: `{"id": "…", "everyone": false, "steps": [{"target": "start|goal|practice|streak", "en": "…", "bn": "…"}]}`. A new `id` shows it once more; empty `steps` turns it off.
  - **Its own room**: Opened by tapping the panda on Home, or "Your panda" in Settings. The live panda can be stroked, poked and spun. *Decorate* offers outfits (one in each place), *Rooms* the room themes and *Moves* its moves; a treat can be given. A tip tells one touch at a time: hold, double tap, flick up or down, spin, stroke and poke each get their own answer, defined in the content pack. The saved look is worn on Home too. It is kept in the account (`look` in `GET /api/v2/me/panda`, `PUT /api/v2/me/panda/look`), so every device shows it; the last one saved counts. The device keeps a copy for each learner apart, also after signing out, and sends a look chosen without a connection the next time Home or the room loads. What is offered comes from the content pack, so new things need no release; each needs a picture at `/thumb/<id>.webp`, and an outfit one layer per mood at `/still/<mood>/<id>.webp`, which dresses the still panda where the live one is too slow (`PandaStill`). Home shows that picture first and starts the live panda two seconds later; the panda's page asks for a process of its own (`Origin-Agent-Cluster`), because it shares the site with the app and would block it. Streak things are locked until the best streak reaches them and never lock again. *Events* are study tasks with one thing as the prize (`GET /api/v2/me/panda`: running events with progress, and what the learner owns). The server counts questions answered, days the daily goal was met and cards reviewed on the event's Dhaka days, gives the prize once, never takes it back, and still gives it up to 60 days after the end. Event things show while their event runs or once owned; gifts show only to who has them. Home has one line under today's goal about the event that ends first (what is left, or that a prize was won, until the room was opened); it opens the room and is not shown on a learner's first day. Staff (`exams` permission) list and save events (`GET /api/v2/management/panda/events`, `PUT /api/v2/management/panda/events/:id`) and give gifts to all, active or chosen learners (`POST /api/v2/management/panda/gifts`), which also puts a note in their inbox; there is no admin page for this yet.
  - **Where its files live**: `https://panda.prep404.app` (3D model, content packs, pictures and clips). They are not in this repository. Home embeds `companion.html` from there in a web view (Android, iOS) or a frame (web); override with `--dart-define=PANDA_BASE_URL`.
  - **Fallbacks**: A still picture shows until the live panda is ready, and stays if the device is too slow (remembered for a day), offline, or set to reduce motion. With no picture either, the card looks as it did before.
  - **Off switches**: "Show the panda" in Settings for one learner; the public app-config key `feature.panda` = `false` for everyone, without a release.

---

### **2.4 Gamified Admission Hiking Roadmap (`features/practice_map/`)**
Prep404 replaces boring question lists with an interactive, gamified journey inspired by trekking trails:

- **Mathematical Sinusoidal S-Curve**: Milestones flow along a rendered Bezier path representing progression from baseline concepts to summit admission readiness.
- **Three Node Interactive States**:
  - **Completed**: Filled brand Tangerine with emerald halo and completion checkmark.
  - **Active / Current**: Pulsing glow ring inviting the candidate to embark on the next drill.
  - **Locked**: Muted slate outline with padlock icon, enforcing sequential mastery.
- **Sprint Horizons**: Filterable by 30-day crash sprints, 60-day standard roadmaps, or 90-day comprehensive master tracks.
- **Multi-Pillar Topic Filtering**: Switch dynamically between Mathematics, Physics, Chemistry, Biology, English, and Analytical Problem Solving.
- **Summit Gate Checkpoint**: Unlocks grand composite model tests once all syllabus milestones are conquered.

---

### **2.5 Comprehensive Question Bank (`features/question_bank/`)**
- **Private universities path** (`features/redesign/presentation/widgets/path_chapters.dart`): above the subjects on the Practice page. 18 chapters of English and 27 of Mathematics, in the order private university tests are prepared for (`GET /api/v2/practice/paths/private-university`). A chapter starts 10 questions (`mode: path`): new ones first, those at the level of private tests before harder ones. It counts as normal practice. The card is hidden while the server has no such path.
- **Past papers and model tests to practise**: every admission test, model test and daily exam that has closed can be practised (`POST /api/v2/practice/sessions`, mode `paper`). The student gets all its questions in their order, with the answer and explanation after each one. It never changes a ranking.
  - **Where**: the university page (tabs Past papers and Model tests), the model test catalogue under "To practise", and the exam page, which lists the chosen university's papers and the daily exams of the last 30 days. Each shows the student's own score when they took it. The counts on the university cards include them.
  - **Printed sections**: a past paper shows the sections that were printed on it, one button each (`sections` in `GET /api/v2/exams/feed?view=past`, `section` in the practice request), and how much of it we have ("88 of 90 questions"). When our copy lacks the English or the maths part, it says so (`note`). Time and negative marks are not shown for these papers.
  - **One subject of a paper**: a paper without printed sections that has more than one subject has a button per subject with its number of questions (`subjects` in `GET /api/v2/exams/feed?view=past`, `subjectCode` in the practice request). It is a session of its own and is picked up again by itself. The private universities’ past papers are listed by semester and slot.
  - **Long papers**: any question can be skipped. A paper that is left half way opens again after the last answered question.
  - **Daily exams** have a different paper for everyone. A student practises their own, or gets a new one if they missed the day.
  - **On 24 December 2026** the server had 20 past admission tests and 49 model tests, all from private universities. There are none yet for BUET, DU, GST or Medical.
- **Chapter-Wise Syllabus Directory**: Questions organized strictly by NCTB / Cambridge chapters (e.g. Higher Math: Vectors, Calculus, Conics; Physics: Dynamics, Work-Energy-Power, Thermodynamics).
- **Architecture & Spatial Drill Partition**: Specialized visual and spatial reasoning questions for Architecture candidates (isolated to prevent English/General Math overlap).
- **Metadata Badges**: Every question displays official source university/year, chapter taxonomy, difficulty rating (Easy, Medium, Hard), and bookmark status.
- **BookScans Ingestion Registry & Provenance Tracking (`tools/datasets/bookscans_master_record_history.json` & `tools/ingest_and_categorize_all_sources.js`)**: Unified question bank pipeline consolidating **2,061 parsed JSON batch files** across 34 collections in `datasets_for_ai/extracted_parsed_data/` (including `ACS`, `Engineering_qn_Bank`, `VersityAunit`, `Physics_1st_ishaq`, `SAT`, `TOEFL`, `IBA_DU_NSU`, `extracted_english_healer_data`, `extracted_public_data`, `extracted_exam_data`, and `extracted_bracu_data`) into **32,812 total questions in live PostgreSQL** (**30,770 active validated drillable MCQs** with `0` invalid option sets and `0` untagged tracks, plus **2,042 isolated written/drawing items**), alongside **356 pre-materialized `exam_snapshots`** for the authentic 8 Private University (`BRACU`, `NSU`, `AIUB`, `AUST`, `EWU`, `IUB`, `UIU`, `UAP`) Past Exams (`uni_exam`), Official Model Tests (`model_test`), and Section Exams (`section_exam`); **18 books currently 100% complete in the Hall of Fame**:
  1. 🥇 Versity Higher Math 1st Paper: 768 Qs (Batches 001–034, pp. 001–069)
  2. 🥇 Engineering Higher Math 1st Paper: 742 Qs (Batches 001–041, pp. 001–082)
  3. 🥇 Engineering Chemistry 2nd Paper: 644 Qs (Batches 001–048, pp. 159–249)
  4. 🥇 Engineering Physics 2nd Paper: 640 Qs (Batches 001–028, pp. 001–056)
  5. 🥇 Versity Physics 2nd Paper: 591 Qs (Batches 001–021, pp. 001–043)
  6. 🥇 Engineering Chemistry 1st Paper: 588 Qs (Batches 001–027, pp. 105–158)
  7. 🥇 Versity Chemistry 1st Paper: 551 Qs (Batches 001–022, pp. 001–044)
  8. 🥇 **ACS Higher Math 1st Paper: 549 Qs (Batches 001–071, pp. 001–141) — 100% COMPLETED IN THIS SESSION!**
  9. 🥇 Versity Physics 1st Paper: 518 Qs (Batches 001–019, pp. 001–039)
  10. 🥇 Engineering Physics 1st Paper: 517 Qs (Batches 001–024, pp. 001–048)
  11. 🥇 Engineering Higher Math 2nd Paper: 514 Qs (Batches 001–033, pp. 001–068)
  12. 🥇 **IBA (DU) / NSU English: 439 Qs (Batches 001–028, pp. 001–082) — 100% COMPLETED IN THIS SESSION!**
  13. 🥇 Versity Biology 2nd Paper (Zoology): 400 Qs (Batches 001–017, pp. 001–034)
  14. 🥇 **ACS Higher Math 2nd Paper: 386 Qs (Batches 001–055, pp. 001–109) — 100% COMPLETED IN THIS SESSION!**
  15. 🥇 **Versity Chemistry 2nd Paper: 352 Qs (Batches 001–028, pp. 001–056) — 100% COMPLETED IN THIS SESSION!**
  16. 🥇 Versity Higher Math 2nd Paper: 284 Qs (Batches 001–024, pp. 001–049)
  17. 🥇 Versity Biology 1st Paper (Botany): 272 Qs (Batches 001–022, pp. 001–043)
  18. 🥇 **SAT Reading / Reading: 169 Qs (Batches 001–040, pp. 001–080) — 100% COMPLETED IN THIS SESSION!**
  Active pipelines in progress: TOEFL Grammar Review [138 pages actively transcribing on local GPU (qwen2.5vl:7b over Tailscale with 2 parallel workers)], Physics 1st Paper Chapters 3–10 [68 pages remaining], Physics Text Book Part 1 [12 pages remaining], SAT Math The College Panda [165 pages remaining], and IBA / NSU PYQ Real Qn [160 pages remaining]. Strict constraint enforced: **zero database seeding until explicit user command** (self-hosted PostgreSQL 18 untouched). Fully supports safe pause and resume states with zero process leakage.
- **Local Wi-Fi Book Scanner Utility ([`book_scanner/`](file:///D:/Prep404/book_scanner))**: In-browser dual HTTP/HTTPS camera server for real-time book page capture from mobile devices. Configured to save all new captures directly into the `Prep404/BookScans/` mother directory with automatic Laplacian sharpness checks and thread-safe page ordering (strictly git-ignored).
- **Parallel Subagent Parsing Pipeline**: Automated ingestion architecture deploying 10 domain-specialized vision subagents (Versity Chemistry 1st & 2nd, Versity Higher Math 2nd, Versity Biology 1st & 2nd, Engineering Physics 2nd / IBA English, Engineering Chemistry 2nd, Engineering Higher Math 2nd, ACS Higher Math 1st & 2nd) executing continuous parallel extraction cycles with zero live database writes until user verification and explicit go-ahead.
- **Books Library & Pipeline Synchronization (`tools/scripts/sync_books.ps1`)**: Complete secondary textbook & question bank repository (AAPathshala catalog, parsed chapter JSONs, figures, and Biology reference materials; 1,131 files, ~505 MB). Mirrored bi-directionally between `D:\Books` and `E:\Books`, linked directly into the project root via NTFS junctions (`Prep404\Books`), and strictly excluded from Git tracking and Flutter application bundles (`.gitignore`) to isolate raw heavy assets from application runtime binaries.

---

### **2.6 High-Fidelity Examination Engine & Dedicated Leaderboard (`features/exam/`)**
The exam runner is designed to build actual mental endurance and test temperament:

- **Direct Digital Exam Launch & Streamlined Controls**:
  - Exams launch directly into the clean **In-App Digital Mode** (vertical scrollable question sheet with single-row horizontal filter bar: `All | Answered | Left` and numbered jump-to-question palette).
  - *Note*: The legacy in-app software OMR bubble screen (`SoftwareOmrSheetView`) has been removed and replaced by **Printable OMR + Questions PDF Packs with QR Code Resolution** (`features/printable_omr/`):
    - **Database Tables**: `public.printable_omr_sets` (freezes `short_code` e.g. `P404-XXXXXX`, `question_snapshot`, `answer_key`, `negative_mark`, `scan_count`) and `public.printable_omr_attempts` (records offline paper answers, server-graded score, accuracy, and history) with full RLS.
    - **Backend API (`server/src/routes/printable_omr.routes.ts`)**: `POST /api/v1/omr-packs/generate`, `GET /api/v1/omr-packs/:code`, `POST /api/v1/omr-packs/:code/attempts`, `GET /api/v1/omr-packs/my-history`.
    - **A4 PDF Generator (`PrintableOmrPdfService`)**: Generates Page 1 official printable OMR bubble sheet with embedded vector QR code (`prep404://omr/P404-XXXXXX`) + Pages 2+ formatted question paper via `pdf` and `printing`.
    - **In-App QR Scanner & Offline Score Recorder (`QrOmrScannerScreen`, `OmrPackResultScreen`)**: Camera QR scanner (`mobile_scanner`) + manual `P404-XXXXXX` code entry immediately pulls up the matching answer key, full solutions, and tap-to-record offline score logger.
- **Mathematical Typesetting (`KaTeXQuestionView`)**: High-performance LaTeX formula rendering via `flutter_math_fork`. Seamlessly tokenizes and renders complex calculus ($\int_0^\pi \sin(x)dx$), chemical equations ($H_2SO_4 + 2NaOH \rightarrow Na_2SO_4 + 2H_2O$), and Bengali math stems without font corruption.
  - **Formulas stored without their marks** (`core/utils/formula_marks.dart`): about 1% of the bank came in as code, like `\int \frac{dx}{x} = ?`, `H_2SO_4`, `Ca^{2+}` or `e^(2x)`. The app finds the formula among the words and draws it: matrices get their rows and columns back, Bangla inside a fraction or over an arrow is written as words, `10<sup>-4</sup>` becomes 10⁻⁴. Code that a question is about (`printf`, `\n`, `<br>`) stays code. What can't be drawn is shown as readable text, never as LaTeX. One reader for practice, exams, answer scripts, hints, a mentor's messages and Bhaiya's replies. Formulas are 15% larger than the text around them (`core/widgets/inline_formula.dart`), and one that fills an option alone gets its full height.
  - **Answers printed in the question** (`core/utils/question_clean.dart`): the scanned books put the answer beside about 1.7% of the questions ("7 [Ans: b]", "উত্তর: গ", or an explanation behind the last option). The app takes that out when a question comes in; the explanation shown after answering stays whole.
- **Adaptive Figure Containers**: In-line high-resolution diagrams and circuit schematics with pan-and-zoom modal inspection.
- **Anti-Cheat, Resilience & Timing**:
  - Options are cryptographically randomized per candidate session.
  - Sticky floating **`ExamTimerPill`** showing real-time countdown; pulses crimson when under 5 minutes remain.
  - Answers are submitted via `ResilientApiClient` with an `Idempotency-Key`, automatic server-side `public.users` sync, and local SQLite fallback queuing (`OfflineStorageService.enqueuePendingSubmission`) on network drop.
- **Automated Marksheet & Scorecard (`ExamScoreCard`)**:
  - The score is the server's. Submitting returns `202` ("grading"), so the app reads `GET /api/v2/attempts/:id` until the attempt is graded (up to six reads with about 11 seconds of waiting between them) before it shows a score. If marking takes longer, the exam shows "Your answers are in": the accepted answers and their time are locked, and "See my result" asks again for the same submission; it never shows a zero in the meantime. When an earlier submission of the attempt is the one that counted, the scorecard says so and leaves out the time and the picks on this screen (its own answers appear once the exam closes). When the server did not take a submission, the student goes on editing with the countdown (same deadline) and integrity tracking running.
  - Penalties are each exam's own database value (`0.00` / **No Negative Marking** for all 8 Bangladeshi private universities; `-0.25` only where officially applicable).
  - **Answers stay locked until the exam closes**: the server sends right answers and explanations only after `closes_at`. Until then the score card and the script review say when they open, and no answer is marked wrong for want of a key. Without a rank from the server the card shows "—".
  - Real **Attempt Summary** (total marks, accuracy %, correct/wrong/skipped counts, subject-wise breakdown using actual negative-mark rules) and **Share Your Score Summary** (clipboard text share — no fabricated cut-offs or dead URLs).
  - Celebration Lottie trophy/burst (`PrepLottie.success`) and immediate access to step-by-step KaTeX explanations.
- **Dedicated Live Leaderboard Tab (`LeaderboardScreen` — Bottom Nav `Ranks` Tab)**:
  - Explicit 6th bottom navigation tab (`Home`, `Roadmap`, `Daily`, `Battle`, `Bank`, `Ranks`) featuring **University Today** and **National Overall** live rankings, active-first A–Z university filter bar, and pull-to-refresh against `/api/v1/daily-test/today`.
- **Ask Bhaiya, the AI study helper (`features/ai_mentor/`, server: `services/ai` in `prep404-backend`, model: `prep404-ai`)**:
  - **Where answers come from**: the server asks the main model server first, once more after a quick failure, and then the spare servers listed in the admin panel. Two questions at a time are answered and the others wait in line. `GET /api/v2/ai/fleet/status` only says whether answers are available.
  - **Who it is**: Bhaiya is an AI study helper made by Prep404. It never says it is a person, a senior or a student of a university, and it never names the model, provider or server behind it. "Who are you" is answered by the server itself, in the learner's language. Sentences that break this, or that talk about how formulas are typed, are taken out of a reply before the learner sees it.
  - **Entry and language**: the **Ask Bhaiya** button is on every main page. Replies follow the learner's language (**English**, **বাংলা** or **Banglish**), with Markdown and formulas (`PrepMarkdownMathView`). The header says "AI study helper", and the first page says it can be wrong.
  - **Search, desktop and keyboard**: Question Bank search accepts Bangla names (`core/utils/bangla_search.dart`) and adds card columns as the window widens. Profile and Support content is at most 760 wide. `KeyboardFocusRing` outlines the focused control during Tab navigation.
  - **Home on desktop**: Target university cards are at most 320 wide, so several fit beside the sidebar. The start page (`RootFlowController`) no longer shows the older single-page `MainDashboardScreen`; it shows the loading splash until the router opens Home in `AppShell`, which has the desktop sidebar.
  - **Page width on wide screens** (`core/widgets/page_width.dart`): pages outside the menu keep their content in the middle, at most 760 wide for text and lists, 960 for cards and 1080 for grids. On a phone nothing changes, and the mouse wheel also works over the empty sides. A new page with its own `Scaffold` wraps its body in `PageWidth`.
  - **Questions on one page** (`core/widgets/jump_list.dart`, `features/exam/presentation/widgets/question_navigator.dart`): practice sessions and past papers show all questions in one scrolling list; each can be answered in any order and shows its answer in place. "All questions" lists every number by subject with its state (right, wrong, answered, skipped, not yet); a number opens exactly that question and "3 left" opens the first one left in that subject. On a PC (1000 and wider) the list stands beside the questions. The exam page uses the same list. Finishing with blanks asks first. The starting test, milestone checks and reviews still show one question at a time, because each next question depends on the last answer.
  - **Questions in English**: every question that was written in Bangla is shown in English everywhere (practice, papers, exams, battles, reviews). The server holds the checked translation beside the original, so no screen has to do anything. "বাংলা" brings the question back as it was written. The Bangla subject, and English questions that ask for a Bangla meaning, stay as they are. Explanations are shown in English in the same way. Where the scan was too damaged for a safe translation, the text stays in Bangla.
  - **A question in the other language** (`core/widgets/translated_question.dart`, `POST /api/v2/ai/translations`): "বাংলা" or "English" beside a question translates it and its options, and "Original" brings it back. In practice, past papers, practice-mode exams and answer scripts; never in an exam that counts, and not for questions about English or Bangla itself. The server checks numbers, formulas, options and language before it gives a translation out, and keeps it for the next learner. Off when `aiBhaiya` is switched off.
    - The first translation of a question is made in the background (10 to 40 seconds, about a minute more when the model sleeps): the server answers `202 working` and the app asks again every 4 seconds, for up to 5 minutes. The learner goes on meanwhile, also to other questions, and it appears in its place.
    - The words decide which language a question is in (`core/utils/question_language.dart`), not a single letter. A question that is in both languages already, or has hardly any words, has no button.
  - **Bhaiya status & wake-up (v2)**: The chat header reads `available` from `GET /api/v2/ai/fleet/status`. Opening the chat loads `GET /api/v2/ai/conversations`, which also makes the backend wake the sleeping model server, so the first reply does not wait for a full cold start. Every turn tells the model which language the learner just wrote in.
  - **While the learner waits**: the reply comes as a live stream (`POST /api/v2/ai/conversations/:id/messages`, `text/event-stream`) that first says what is happening: how many questions are ahead, that Bhaiya is waking up, or that it is thinking. The limit is 150 seconds. The whole answer then shows at once. If the server is just restarting, the app tries again by itself; if the line breaks half way, it fetches the stored answer.
  - **When there is no answer**: the chat says so in plain words, never as a code, with "Try again" and "Ask a mentor". The question stays, is not stored twice, and does not count towards the daily limit.
  - **Hints**: one request brings three hints, shown one at a time. The learner can close the sheet and go on; the hints are there when they open it again.
  - **History**: chats and thumbs up or down are stored on the server, and the learner can delete a chat.

---

### **2.7 Real-Time 1v1 PvP Battle Arena (`features/battle/`)**
A live multiplayer arena where admission candidates duel each other in real-time under pressure:

```mermaid
stateDiagram-v2
    [*] --> Idle: Enter Battle Tab
    Idle --> WaitingInQueue: Tap Quick Match
    Idle --> RoomCreated: Create 6-Digit PIN
    WaitingInQueue --> ReadyCountdown: Match Found (WebSocket)
    RoomCreated --> ReadyCountdown: Opponent Joins Room
    ReadyCountdown --> QuestionActive: 3-Second Synchronized Start
    QuestionActive --> RoundSummary: 15-Second Timer Expires / Both Answer
    RoundSummary --> QuestionActive: Next Question (Rounds 1 to 5)
    RoundSummary --> Finished: Final Round Completed
    Finished --> Idle: Rematch or Exit
```

- **Room PIN Matchmaking & Custom Capacity (2 to 8 Players)**:
  - **Variable Room Sizes**: Host can configure room capacity between **2 and 8 players** (2-player 1v1 up to 8-player party clashes) before room creation.
  - **Live Participant Roster**: All contestants inside the room lobby observe live candidate entries in real-time, showing avatars, names, target track, host badge, and ready flags.
  - **Launch**: The room starts when it is full, or when the host taps **"Start Battle"** once at least 2 players have joined. The server has no ready flags or assembly timer.
- **Connection (`/ws/v2/battle`)**: The access token is sent as the WebSocket subprotocol `['prep404.bearer', token]`, because browsers cannot set headers on a WebSocket. Server error codes are shown as plain sentences.
- **Default Track**: The learner's own first target that has a battle format; otherwise an open battle.
- **Public Queue Matchmaking**: Live radar sweep pairing students of comparable league rank.
- **Server-Authoritative Round Timer**: 15 seconds per question with synchronized WebSocket round progression, live dual-avatar score HUD, and real admission questions sourced directly from the database.
- **Result Screen**: Final scores and rating-backed win, loss or draw. No XP is shown, because the server awards none.
- **Player Duel Match History & Analytics (`GET /api/v1/battle/history`)**:
  - **Database-Backed Historical Ledger**: Queries completed human PvP duels from `public.battle_rooms` joined with opponent profiles in `public.users`.
  - **Aggregated Performance Metrics**: Displays lifetime duel stats: Total Duels, Victories, Defeats, Draws, and Win Rate %.
  - **Match Card Breakdown**: Room code, target faculty/track, opponent details (name, college/institution), final score HUD comparison (`yourScore` vs `opponentScore`), outcome badge (`🏆 VICTORY`, `DEFEAT`, `DRAW`), and timestamp.
  - **Segmented Lobby Switcher**: Built-in tab control in `BattleIdleLobbyView` toggling smoothly between `[ ⚡ Duel Arena ]` and `[ 📜 Match History ]`.
  - **Post-Match History Access**: Direct "View Player Duel History" button inside `BattleFinishedView` for immediate review after completing or forfeiting a duel.
- **Opponent Moderation & Report System (`POST /api/v1/battle/reports`)**:
  - **Seamless Authentication**: Resilient credential verification resolving session tokens with fallback to cached JWTs (`CacheService`).
  - **Server-Side Reporting Ledger**: Zod-validated reporter, offender, room ID, reason (`cheating`, `abuse`, `name`, `other`), and moderation note logging to PostgreSQL.

---

### **2.7.1 Ranked Exam Attempts, Resume & Daily Slot**
- **Resume**: Starting an exam that is already running returns the same attempt with its saved answers and the server's remaining time. Once the attempt is used, the app says so and links to the result.
- **Autosave (`PUT /api/v2/attempts/:id/answers`)**: Answers are saved 2 seconds after the last change and when leaving the exam. While the exam is open, a failed save is retried. Leaving makes one last attempt; if that fails, the unsaved changes are lost.
- **Daily Slot**: 10:00 AM to 10:00 PM Dhaka time (UTC+6) whatever the device's time zone.

### **2.7.2 Profile Loading & Links**
- **Onboarding** opens only when `/api/v2/me` confirms `onboarded: false`. While the profile loads the app shows a loading screen; if it fails, a retry screen.
- **Refresh and shared links** return to the requested page after sign-in and profile load.

### **2.8 Analytics, Study Heatmap & Mistake Vault (`features/analytics/`)**
- **Test History Hub & Multi-Attempt Snapshot Retention**: Cloud-synchronized ledger of all completed exams with score trajectories, time-taken metrics, and date stamps. Each student attempt creates an isolated, timestamped submission record with an immutable **Questions & Options Snapshot** (`questions_snapshot` JSONB in `exam_submissions`). If a user attempts an exam multiple times, every attempt retains its own distinct snapshot without overwriting or desynchronizing previous attempts.
- **Segmented Analytical Reports & Individual Performance Metrics (`exam_history_screen.dart`)**:
  - **4 Comprehensive Analytic Scopes**:
    1. **Overall Report**: Aggregated cross-exam performance metrics and high-level progress.
    2. **Daily Live Exams**: Chronological day-by-day exam journal (`Daily Exam Report Journal`) grouping submissions by active day with daily score averages, passing status, and instant question script review shortcuts.
    3. **University Specific Performance Matrix**: Filterable and grouped by target varsity (`BRACU`, `EWU`, `NSU`, `IBA`, `DU`, `BUET`, `SUST`, `JU`, `BUP`, `CKRUET`), evaluating admission readiness (`High Readiness`, `Moderate`, `Needs Practice`), aggregate score progress bars, cutoff margins, and direct varsity mistake optimization links.
    4. **Question Banks & Practice Arena**: Dedicated practice report tracking untimed question bank volume, mistake counts, and zero-penalty learning efficiency.
  - **6 Core Individual Metric KPIs**:
    - **Exams Taken**: Total exams completed and questions attempted.
    - **Net Accuracy %**: Proportion of attempted questions answered correctly.
    - **Average Score %**: Overall percentile baseline against total possible marks.
    - **Negative Penalty**: Exact cumulative negative mark deductions and wrong responses count.
    - **Pass Rate %**: Proportion of model tests meeting or exceeding passing cutoffs (40%+).
    - **Answer Efficiency %**: Total correct over total questions attempted.
  - **Answer Efficiency Distribution Bar**: Visual proportion bar breaking down Correct (Emerald Green `#10B981`), Incorrect (Danger Red `#EF4444`), and Skipped (Slate Grey `#9CA3AF`) counts and percentages.
  - **Subject Competency Matrix**: Granular subject-wise accuracy and mastery across Physics, Chemistry, Quantitative & Mathematics, English Language & Reading, Biology, General Knowledge & Aptitude, and Business Studies & Finance.
- **Complete Script Review & Verified Solution Displays**: History lists `GET /api/v2/me/analytics/submissions` and opens a script from `GET /api/v2/attempts/:id`. It highlights the student's choice (green if right, red if wrong), marks the right option in green, shows the `"Correct Answer: (Option)"` pill and the explanation. While the exam is still open it shows the locked notice instead. Scripts saved on the device by older app versions with a false zero give way to the server's result.
- **Passage-Safe Shuffling & Fixed Question Ordering with Attempt Snapshotting**:
  - **Fixed Question Sequence**: Examination questions strictly retain their authored sequence (`eq.question_order ASC`), ensuring reading comprehension passages (`question_stimuli`) and consecutive question sets remain perfectly grouped.
  - **Smart Choice Scrambling & Frozen Snapshot**: Option letters (A, B, C, D) are randomized per attempt with server-side / client-side key re-mapping, while position-dependent options (*"All of the above"*, *"None of the above"*, *"Both A and B"*) remain protected in original order. The exact presentation order, user response, and solution key are frozen into the submission snapshot so future reviews always show exactly what the candidate saw and marked.
- **User-Specific Mistake & Skipped Vault (`GET /api/v2/me/vault/summary`, `GET /api/v2/me/vault`)**:
  - The progress service adds a question when a graded exam or practice session has it wrong or skipped, and takes it out when the student gets it right in a later graded session. The app never writes to the vault itself.
  - **Weak Topics**: topics with open questions, with their wrong and skipped counts and an "N to fix" badge. Names come from `GET /api/v2/curriculum/tree`.
  - **Practise New Questions**: opens a graded practice session (`POST /api/v2/practice/sessions`, mode `vault`, `newQuestions: true`) with a new question on the same topic for each of up to 15 missed ones: never a copy of a missed one, unseen first, then the same difficulty. A right answer clears the mistake it stands for; a wrong one keeps it open. A topic with nothing else to give returns the missed question itself. The vault reloads on return.
  - **Mistakes and Skipped lists**: question, right answer and explanation from `GET /api/v2/questions/review-cards`. Questions of an exam that is still open are left out of the counts, the lists, due reviews and the next step on Home, because nobody can practise them yet. A note says how many there are and when the first one comes back (`locked` in the server's answers). A failed load says so rather than showing an empty vault.
- **FSRS Spaced Repetition Integration**: Memory stability bars indicating retention decay:
  - **Fresh / Mastered (90–100%)**: Emerald Green `#10B981`
  - **Review Recommended (60–89%)**: Amber Orange `#F59E0B`
  - **Critical Decay Risk (< 60%)**: Crimson Red `#EF4444`
  - **Four FSRS Confidence Buttons**: `Again` (1-day reset), `Hard` (mild interval increase), `Good` (normal recall interval), `Easy` (long interval boost).
- **Study Streak (`study_streak_detail_screen.dart`, `/dashboard/streak-detail`)**:
  - **Source**: `GET /api/v2/me/progress` (current and longest streak, freezes, totals, last 7 days) and `GET /api/v2/me/progress/days` (the student's study days of the past year). Without the second one the screens show the last 7 days. Days are Dhaka days. A graded exam or practice session counts as study; a battle or card review alone does not. The in-memory copy is kept per signed-in student.
  - **Streak sheet (`StudyStreakModalContent`)**: the seven days ending today, with their dates, so a streak that began last week stays visible. It says whether today is done and how many freezes the student has.
  - **Month calendar (`StreakCalendar`)**: every study day marked, one month at a time, back to the first known day. Shown only when the study days are available; otherwise the page shows the last 7 days.
  - There is no XP multiplier: the server awards none, so none is shown.
  - **6-Metric Performance Scoreboard**:
    - **Current Streak**: Unbroken chain of study days, from the server. It shows 0 once a day was missed without a freeze.
    - **Highest Streak**: The server's longest streak.
    - **Lowest Streak**: Shortest completed streak cycle (from the known study days), without the streak still going; 0 when none is completed.
    - **Total Active Days**: Study days in the past year.
    - **Total Streak Cycles**: Separate streak runs in the known study days.
    - **Streak Freeze Shields**: How many the student has; each covers 1 missed day.
  - **Streaked Timeline & History Journal**: Chronological log of each continuous streak period showing start and end dates, days continued, questions solved, and freeze tags.
  - **Weekly Habit Activity Strip**: On the detail screen only: this week, Mon–Sun, from the same study days, with checkmarks and dynamic flame on current day.
  - **Consistency Milestone Ladder**: Tiered milestone badges (3-Day Spark, 7-Day Week Warrior, 14-Day Fortnight Habit, 30-Day Admission Titan, 60-Day Phoenix Ascended) with progress tracking.
- **Multi-Week Study Heatmap**: GitHub-style activity matrix logging daily question volume and consistency streaks.
- **Readiness Radial Gauge**: Real-time algorithmic gauge estimating candidate probability of clearing target admission cutoffs.

---

### **2.9 Socratic AI Tutor & Doubt Solver (`features/ai_tutor/`)**
- **Socratic Conceptual Guidance**: Rather than simply leaking raw answers, the AI tutor analyzes student mistakes and provides step-by-step Socratic hints to guide the candidate toward deducing the correct formula.
- **LaTeX Math Rendering**: Emits clean LaTeX formulas directly parsed by the mobile client's math engine.

---

### **2.10 The 7 Greek League Tiers & Gamification**
Gamification in Prep404 is strictly tied to solved admission problems (no passive login rewards):

| League Tier | XP Threshold | Tier Color | Meaning & Academic Standing |
| :--- | :--- | :--- | :--- |
| **ALPHA** | 1 – 1,000 XP | Neutral Grey (`#6B7280`) | Baseline syllabus orientation |
| **BETA** | 1,001 – 2,000 XP | Emerald Green (`#10B981`) | Consistent daily practice routine |
| **GAMMA** | 2,001 – 3,000 XP | Electric Blue (`#3B82F6`) | Verified subject accuracy |
| **THETA** | 3,001 – 4,000 XP | Royal Violet (`#8B5CF6`) | Deep mastery & regional contender |
| **LAMBDA** | 4,001 – 5,000 XP | Vivid Pink (`#EC4899`) | High speed and analytical tenacity |
| **SIGMA** | 5,001 – 8,000 XP | Amber Gold (`#F59E0B`) | Top 5% national admission bracket |
| **OMEGA** | 8,001 – 13,000+ XP | Crimson Fire (`#EF4444`) | Elite pinnacle admission contenders |

- **Weekly League Resets**: Resets Sunday midnight (GMT+6), promoting the top 20% to higher tiers and demoting the bottom 10% of inactive accounts.

---

### **2.11 Official Brand Identity & Design System**
- **Brand Identity & Core Tokens**:
  - **Warm Tangerine (`#F28C28`)**: Primary brand color, numerals '404', primary CTA buttons, active accents.
  - **Deep Plum (`#45204F`)**: Secondary brand personality, wordmark 'Prep', headings, dark elements.
  - **Soft Cream (`#FFF2DF`)**: Main canvas background, high-contrast readable paper feel (12.1:1 contrast ratio, WCAG AAA).
  - **Golden Orange (`#E8A04B`)**: Trophies, star ratings, leaderboard accents, gradient highlights.
  - **Soft Peach (`#F7D9B5`)**: Secondary surfaces, badge pills, subtle borders.
  - **Night Mode Palette**: Background `#160D1A`, Surface `#24142B`, Luminous Accent `#FF9D3B`.
  - **Form Geometry**: Clean minimal layouts, continuous-curvature squircles (corner radius 14-24px), single hero brand marks.
- **Official Confirmed Brandmark & Square Logo Suite (`Brand Identity/final_confirmed_logo/` & `assets/images/brand/`)**:
  - **Selected Master Mark**: Dynamic brush-script lettering with "Prep" in Deep Plum (`#45204F`), "404" in Warm Tangerine (`#F28C28`), underline swoosh, and flanking energy dashes.
  - **Official Tagline**: **"Failure Not Found"** (an academic play on HTTP 404, representing admission triumph). Integrated directly into the primary horizontal mark.
  - **Single Lockup Rule**: Screens (such as `AuthHeader` and `AboutUsScreen`) display a single, complete hero mark (`Prep404Logo`). Redundant squircle containers, stacked duplicate icon boxes, and duplicate tagline text widgets are strictly forbidden.
  - **Square Master Logo (1:1, 2048×2048)**:
    - `prep404_square_logo_cream.png` & `prep404_square_logo_cream.jpg`: Master 1:1 logo centered on Soft Cream (`#FFF2DF`).
    - `prep404_square_logo_transparent.png`: Master 1:1 logo on transparent RGBA canvas.
    - `prep404_square_logo_titlecase_cream.png` & `prep404_square_logo_titlecase_transparent.png`: Natural Title Case variant.
  - **Horizontal Wordmark Suite**:
    - `prep404_horizontal_cream.png` & `prep404_horizontal_transparent.png`: High-resolution wide lockup for navbars, document headers, and auth hero banners.
  - **App Launcher Icons**:
    - Configured across all Android mipmap densities (`mdpi`, `hdpi`, `xhdpi`, `xxhdpi`, `xxxhdpi`) and Web (`favicon.png`, `Icon-192`, `Icon-512`, maskable) from `prep404_square_logo_cream.jpg`.
  - **Fluid 60fps Entry Splash Animation (`Prep404EntrySplash` in `lib/core/widgets/prep404_entry_splash.dart`)**:
    - Smooth curved scale entrance (`0.88 -> 1.0` with `Curves.easeOutBack`), subtle luminous breathing pulse, branded Warm Tangerine linear progress bar, and Soft Cream backdrop.
    - Completely pure brand mark presentation: all obsolete mascots, placeholders, and vector SVG animations removed.
- **Acoustic Feedback**:
  - Correct answer: Uplifting major third chime (440Hz $\rightarrow$ 880Hz).
  - Incorrect answer: Soft, gentle low thud (no jarring failure buzzers).
- **Supportive Copywriting**: The mascot never mocks or penalizes a student on low marks. Copy emphasizes: *"ভুল থেকেই আসল শেখা শুরু! চলো সমাধানগুলো দেখে নিই।"*
- **Acoustic Feedback**:
  - Correct answer: Uplifting major third chime (440Hz $\rightarrow$ 880Hz).
  - Incorrect answer: Soft, gentle low thud (no jarring failure buzzers).
  - Exam completion: Harmonic fanfare.
  - Sub-5-minute warning: Soft 1-second pulse tick.

---

### **2.12 Profile Hub, Monetization & Subscription Management (`features/dashboard/presentation/screens/`)**
- **Profile Hub (`profile_settings_screen.dart`)**:
  - **Academic Profile Governance**: Complete editable control over Curriculum (Bangla/English Medium), HSC Batch, Target Universities & Programs, and Personal Student Info with zero administrative lockouts.
  - **Editing one part**: "Edit Targets" (Home, Profile, Account info) opens only the list of universities and programs, chosen ones first, with one Save button (`/onboarding?step=2`); saving sends the rest of the profile unchanged. Institution & Batch and Student & Contact Info open only that page (`?step=1`). "Edit All" and Curriculum still open the three-step setup, because changing the medium also changes the education details.
  - **Smart Push Notification Integration**: Inline banner prompting permission requests and routing to reminder preferences.
  - **Social Account Linking**: Authentication linking for Google, Facebook, and Apple accounts.
  - **Learning Analytics Privacy (On by Default)**: First-party activity analytics (app opens, onboarding, practice attempts, and exam submissions) are enabled by default for all candidates with transparent opt-out toggle (`_analyticsConsentEnabled = true`). Turning off deletes user event history on server; state is cached locally and synced to `/api/v1/user/analytics-consent`.
  - **Dedicated Monetization Gateways**: Distinct, decoupled menu items routing cleanly to `/profile/upgrade` (`UpgradeScreen`) and `/profile/subscription` (`SubscriptionScreen`) via declarative GoRouter routes with `Navigator.push` fallback.
  - **Dedicated Question Moderation Gateway**: Menu item routes to `/profile/reported-questions` (`ReportedQuestionsScreen`) replacing the legacy bottom sheet with a full-fledged report hub.
- **Reported Questions Hub (`reported_questions_screen.dart` - `/profile/reported-questions`)**:
  - **Segmented Filter Navigation**: Real-time category filter tabs (`All Reports`, `In Review` for open/in_review, `Resolved` for resolved/dismissed) with live count badges.
  - **Rich Report Ledger Cards**: Displays category badge with color-coded icons, status indicator (`⏳ Open`, `🔍 In Review`, `✓ Resolved`, `✕ Dismissed`), subject and topic tags (`Physics • Electrostatics`), quoted question stem snippet, learner's problem description, and timestamp.
  - **Staff Resolution Notes**: Verified moderator response box displaying resolution notes, reviewer identifier (`Academic Staff`), and resolution date for completed moderation actions.
  - **Modal Inspector Dialog**: Full-screen inspect dialog showing complete question text, feedback history, and staff resolution metadata.
  - **Resilient REST Backend (`GET /api/v2/...`, `POST /api/v2/...`)**: Authenticated Fastify endpoint joining questions, subjects, and topics in self-hosted PostgreSQL 18 with Supabase JWT verification (no Supabase PostgREST fallback).
  - **Actionable Empty State**: Informative onboarding state explaining how question reporting works across practice and model tests, with direct navigation to the Practice Arena.
- **Upgrade Hub (`upgrade_screen.dart` - `/profile/upgrade`)**:
  - **3-Tier Comprehensive Plan Matrix**:
    1. **Free Starter (`৳0`)**: 1 daily live model test, standard question bank access, general Greek league leaderboards.
    2. **Prep404 Pro Pass (`৳499/mo` or `৳1,499/season`)**: Unlimited daily and archived model tests, complete question banks with step-by-step KaTeX solutions, unlimited Socratic AI Tutor hints, real-time 1v1 PvP duels, and full Mistake Vault sync.
    3. **Varsity Elite Pass (`৳999/mo` or `৳2,499/season`)**: Everything in Pro Pass plus Private University specialized mocks (BRACU, EWU, NSU, IBA), priority 1-on-1 mentor doubt resolution, downloadable offline exam PDF scripts, and zero ads.
  - **Billing Period Switcher**: Interactive Monthly vs Season Pass toggle featuring an eye-catching **"SAVE 40%"** discount badge.
  - **Localized Checkout Modal**: One-tap payment modal supporting **bKash**, **Nagad**, and Visa/Mastercard, securely activating and persisting the selected tier locally via `CacheService`.
  - **Direct Subscription Link**: Embedded navigation link to inspect existing subscription and past receipts.
- **Subscription Management (`subscription_screen.dart` - `/profile/subscription`)**:
  - **Active Plan Summary Card**: Real-time display of currently subscribed tier (`ACTIVE`), auto-renewal renewal date, and billed cycle rate.
  - **Billing Ledger & Digital Invoices**: Chronological invoice history (`INV-2026-881`, `INV-2026-101`) detailing payment method, date, and amount, paired with an interactive digital receipt dialog.
  - **Lifecycle Management Controls**:
    - **Change / Upgrade Plan**: Instant shortcut redirecting to `UpgradeScreen`.
    - **Restore Purchases**: Synchronizes store receipts for cross-device plan restorations.
    - **Subscription Cancellation Flow**: Confirmation modal with retention warning (retains benefits until current period expiry) and automated cancellation processing.

---

## 3. **Complete Staff Admin Studio Features (`admin/`)**

The Staff Studio provides question creators, moderators, schedulers, and administrators with an operational control center:

```mermaid
flowchart LR
    subgraph Roles["5 Staff RBAC Roles"]
        R1[Setter]
        R2[Moderator]
        R3[Scheduler]
        R4[Support]
        R5[Super Admin]
    end

    subgraph Capabilities["Admin Studio Functional Modules"]
        M1[KaTeX Authoring Studio]
        M2[Question Pool & Search]
        M3[Two-Stage Moderation Queue]
        M4[Blueprint & Exam Scheduler]
        M5[Live Telemetry & Concurrency]
        M6[Support Ticket Desk & PII Scrub]
        M7[Append-Only Audit Ledger]
        M8[Dispute & Error Queues]
    end

    R1 --> M1
    R1 --> M2
    R2 --> M1
    R2 --> M2
    R2 --> M3
    R2 --> M8
    R3 --> M4
    R3 --> M5
    R4 --> M6
    R5 --> M1
    R5 --> M2
    R5 --> M3
    R5 --> M4
    R5 --> M5
    R5 --> M6
    R5 --> M7
    R5 --> M8
```

### **3.1 Portal-Based Access Control, Invitations & Legacy RBAC**
Strict least-privilege access enforced both on Next.js portal tabs (`admin.prep404.app`, `staff.prep404.app`, `mentor.prep404.app`) and Fastify v2 backend endpoints (`packages/platform/src/access.ts`):
- **Invitation-Only Portal Access (`POST /api/v2/management/staff`, `PUT /api/v2/management/staff/:userId`, `POST /api/v2/management/staff/:userId/invite`)**: Nobody signs up on the Staff or Mentor portal. A Super Admin enters an email in **Staff & Portal Access (`/staff`)**, chooses either **Full admin (Super Admin)** or specific portals (`admin`, `staff`, `mentor`) and tabs within each, and clicks **Add or invite**. Existing Prep404 accounts receive access immediately; emails without an account receive an invitation link opening `https://<portal>.prep404.app/set-password`. Pending invitations show an **Invitation pending** badge with **Send again** (rate-limited to once per minute) and **Cancel** (`active: false`).
- **Per-Portal Tab Selection**:
  - **Admin (`24` selectable tabs; `staff` and `roles` are Super Admin only)**: `overview`, `analytics`, `coverage`, `authoring`, `pool`, `review`, `ingestion`, `questionSets`, `universities`, `exams`, `telemetry`, `notifications`, `learners`, `mentoring`, `support`, `reports`, `aiReports`, `battleReports`, `applications`, `billing`, `audit`, `health`, `incidents`, `settings`.
  - **Staff (`8` tabs)**: `classes`, `setter`, `curriculum`, `blueprints`, `questionSets`, `exams`, `cohorts`, `stats`.
  - **Mentor (`5` tabs)**: `open`, `mine`, `answered`, `closed`, `all`.
- **Shared `/set-password` Flow (All 3 Portals)**: Handles `#access_token`/`#refresh_token` (`setSession`), `?token_hash&type=invite|recovery` (`verifyOtp`), and `?code` (`exchangeCodeForSession`), reports expired/used links with guidance to ask an admin for a new link, saves the password via `updateUser`, clears tokens from the address bar, and opens the portal.
- **Backward Compatibility (`access: null`)**: Older role-based accounts continue using their existing role defaults (`super_admin`, `admin`, `content_lead`, `question_setter`, `reviewer`, `support`, `finance`, `analyst` plus legacy aliases `setter`, `moderator`, `scheduler`) until edited in `/staff`, where their role's tabs are pre-ticked.

---

### **3.2 Workspace Navigation & The 19 Admin Tabs**

The Admin Console is structured around a pinned **Overview** command center and **4 operational workspaces**, replacing flat sidebar clutter with high-density grouping:

```mermaid
flowchart TD
    OC["Command Center: Overview (/)"]
    
    subgraph W1["1. Academics & Content"]
        T1["Authoring Studio (/authoring)"]
        T2["Question Pool (/pool)"]
        T3["Universities & Academics (/universities)"]
        T4["Coverage Matrix (/coverage)"]
    end
    
    subgraph W2["2. Exam Operations"]
        T5["Exams & Deploy (/exams)"]
        T6["Live Telemetry (/telemetry)"]
        T7["Notification Studio (/notifications)"]
    end
    
    subgraph W3["3. Learners & Moderation"]
        T8["Learner Directory (/learners)"]
        T9["Review Queue (/review)"]
        T10["Support Desk (/support)"]
        T11["Question Reports (/reports)"]
        T12["AI Reports (/ai-reports)"]
        T13["Battle Reports (/battle-reports)"]
    end
    
    subgraph W4["4. Platform & Governance"]
        T14["System Health (/health)"]
        T15["Incident Center (/incidents)"]
        T16["Item Analytics (/analytics)"]
        T17["Security Audit (/audit)"]
        T18["Staff Governance (/staff)"]
    end
```

| # | Workspace | Tab Identifier | Route | Core Functionality |
| :--- | :--- | :--- | :--- | :--- |
| 1 | **Command Center** | **Overview** | `/` | Real-time platform KPI dashboard, live active tests, daily active test-takers, database connection health. |
| 2 | **Academics & Content** | **Authoring Studio** | `/authoring` | Split-screen KaTeX formula editor, Bengali stem segmentation, diagram upload, 4-option builder, explanation composer. |
| 3 | **Academics & Content** | **Question Pool** | `/pool` | Searchable directory of questions with inline slide-over drawer inspection, subject/track filters, and KaTeX preview. |
| 4 | **Academics & Content** | **Universities & Academics** | `/universities` | Comprehensive academic matrix management with full Staff Admin CRUD control: Universities, Faculties/Academic Units (`academic_units`), Degree Programs (`programs`), Financial Fee Structures (`program_fee_structures`), Admission Test Patterns (`admission_test_patterns`), and Admission Cycles & Exam Slots (`admission_cycles`). |
| 5 | **Academics & Content** | **Coverage Matrix** | `/coverage` | Visual heatmap displaying syllabus coverage percentages across all boards and university units to identify content gaps. |
| 6 | **Exam Operations** | **Exams & Model Tests** | `/exams` | Creation, configuration, and publishing of timed exams, marking scheme (-0.25), and university association. |
| 7 | **Exam Operations** | **Telemetry** | `/telemetry` | Real-time candidate exam participation, drop-off rates, median time per question, active WebSocket connections. |
| 8 | **Exam Operations** | **Notification Studio** | `/notifications` | Push notification authoring, audience segment dispatching, delivery rate telemetry, and scheduled campaigns. |
| 9 | **Learners & Moderation**| **Learners Directory** | `/learners` | Candidate registry, academic batch filter, activity tracking, dispute history, and security lockouts. |
| 10| **Learners & Moderation**| **Review Queue** | `/review` | Two-stage approval workflow with slide-over drawer inspection, KaTeX preview, and structured feedback note capture. |
| 11| **Learners & Moderation**| **Learner Support** | `/support` | Ticket resolution desk; candidate account diagnosis with automated PII masking on personal contact information. |
| 12| **Learners & Moderation**| **Question Reports** | `/reports` | Queue of student-reported question typos or contested answer keys resolved via drawer resolution notes. |
| 13| **Learners & Moderation**| **AI Error Reports** | `/ai-reports` | Review queue inspecting Socratic AI hint queries that received negative feedback, with drawer moderation notes. |
| 14| **Learners & Moderation**| **Battle Reports** | `/battle-reports`| Disconnection, network timeout, or dispute log from real-time 1v1 PvP duels inspected via slide-over drawer. |
| 15| **Platform & Governance**| **Health & Uptime** | `/health` | Live diagnostic reporting on Fastify server status, PostgreSQL connection pool saturation, and Redis latency. |
| 16| **Platform & Governance**| **Incident Management** | `/incidents` | Live tracking of production anomalies, server restarts, exam replay fallbacks, and ops acknowledgment in drawer. |
| 17| **Platform & Governance**| **Analytics** | `/analytics` | Discrimination curves, difficulty index per question, option distraction efficiency, candidate score distributions. |
| 18| **Platform & Governance**| **Audit Log** | `/audit` | Append-only security ledger tracking all staff logins, role grants, exam modifications, and question status changes. |
| 19| **Platform & Governance**| **Staff Management** | `/staff` | Super Admin tool for granting per-portal/per-tab access (`admin`, `staff`, `mentor`) or full admin access by email, sending/resending/cancelling invitations, sending password reset links, resyncing access claims, and disabling accounts. |

---

### **3.3 Design System, Theming & Accessibility**
- **De-Slopped Tooling Architecture**: Styled after production consoles (Retool, Canvas) with clean data density, `tabular-nums` monospace metrics, and subtle glassmorphic surfaces.
- **Switchable Light / Dark Theming**: Dynamic theme switching with persistent `localStorage` preference and instant class-level DOM toggle (`light` / `dark`).
- **Glassmorphic Tokens (`globals.css`)**:
  - `.glass-surface`: `rgba(255,255,255,0.7)` / dark `rgba(15,23,42,0.65)` with `backdrop-filter: blur(16px)` and subtle border highlights.
  - `.glass-nav-header`: Sticky header blur (`backdrop-filter: blur(20px)`).
  - `.glass-nav-sidebar`: Frosted sidebar with subtle borders and role workspace tags.
- **WCAG AA Contrast & Interactive Affordances**:
  - 100% compliant contrast ratios (>= 4.5:1) verified via automated AST scan (`admin/test/accessibility-contrast.test.mjs`).
  - Strict 44px minimum touch targets (`min-h-11`) and visible keyboard focus rings (`focus-visible:ring-2 focus-visible:ring-[#FF7A36]`) verified on every interactive element (`admin/test/interactive-affordances.test.mjs`).

---

### **3.4 Slide-Over Inspector Drawer (`InspectorSheet`)**
- **Elimination of Blocking Browser Prompts**: Replaced legacy `window.prompt()` alerts with a responsive, accessible right-docked slide-over drawer (`components/inspector-sheet.tsx`).
- **Full KaTeX Math Preview**: Live mathematical typesetting for question stems, option choices, correct answer chips, and detailed solution explanations.
- **Structured Staff Note Entry**: Dedicated reviewer note textareas for rejection rationale, dispute resolution outcomes, tutor flag dismissals, and incident status updates.
- **Keyboard & Screen Reader Accessible**: Full `Escape` key dismissal, focus trap, and ARIA dialog semantics.

---

### **3.5 Public Candidate Web Room (`/m/:slug`)**
- A lightweight, high-performance web candidate view served at `http://<host>:4040/m/:slug`.
- Enables candidates clicking shared exam links on Facebook, WhatsApp, or Telegram to take model tests directly in their web browser without installing the native mobile app.
- Features KaTeX rendering, client countdown timers, negative marking, and direct submission into Redis live leaderboards.

---

## 4. **Core Server & Infrastructure Architecture (`server/`)**

The backend is built for high concurrency, zero data corruption, and robust anti-cheat guarantees.

### **4.1 Technology Stack & Modules**
- **Framework**: Fastify 4 (TypeScript with `strict: true`).
- **Database Engine**: **Self-Hosted PostgreSQL 18** on AWS Lightsail (`rxxeron/prep404-backend`), isolated by schema-per-service (`identity`, `content`, `assessment`, `battle`, `progress`, `ai`, `billing`, `community`). **Supabase MUST NOT be used as the PostgreSQL database.**
- **In-Memory Acceleration**: Redis (`ioredis`) managing live exam ZSETs, idempotency tokens, rate-limits, and session keys.
- **Real-Time WebSockets**: Dedicated `ws` WebSocket gateway for 1v1 battles with 8 KB payload guards and authentication verification.
- **Validation**: Schema validation on every incoming request powered by **Zod**.

---

### **4.2 Security & Anti-Cheat Guarantees**
- **Zero Client-Side Answer Keys**: Question answer keys and explanations are **never** transmitted to the client before or during an exam. The client receives only question IDs, stems, and shuffled options.
- **Server-Authoritative Scoring (`ExamScoringService`)**: All mark additions and -0.25 deductions are computed server-side inside atomic database transactions.
- **Idempotent Submissions (`ExamIdempotencyService`)**: Every submission requires an `Idempotency-Key` header with SHA-256 request payload hashing. Duplicate or replayed network requests return the cached result rather than recording multiple attempts.
- **One Ranked Attempt Enforcement**: Unique index on `(exam_id, user_id)` ensures only the candidate's first timed submission enters the official merit leaderboard. Subsequent submissions are logged as unranked practice attempts.
- **No Help in Exams That Count**: The hint button shows in practice only. While a ranked attempt runs, the AI tutor refuses chat messages (`409 exam_running`) until it is handed in or its time is over.
- **Trusted Questions First**: Every question carries a trust level: 0 nobody checked it, 1 the answer comes from the source and the text is clean, 2 a second person approved it or a second check agreed. Drawn exams use the highest level that has at least four times the questions a section needs; practice and battles put trusted questions first. Topic practice leaves out questions that the import only put under the first topic of a subject (`topic_sure = false`).
- **Names on Boards**: Exam and overall leaderboards need a sign-in and show other learners as "Nusrat J."; staff see full names.
- **Account Deletion**: `DELETE /api/v2/me` removes the profile, the sign-in at the auth provider, practice history, opened hints, printed sheets, chats and activity events. Exam results stay without a name, and payment records stay for the accounts. An active staff account must lose its role first.
- **Session Revocation & RBAC**: Staff JWTs are checked against Redis session keys; password changes or role modifications invalidate existing tokens immediately.
- **Postgres Advisory Locks**: Critical operations (such as ensuring at least one super-admin always exists) leverage `pg_advisory_xact_lock` to prevent concurrency race conditions.

---

### **4.3 Database Schema & Migrations (`server/src/db/`)**
The database is structured into cleanly partitioned relational tables:

- **Users & Profiles**: `users`, `user_profiles`, `academic_batches`, `institutions`, `districts`, `thanas`.
- **Question Management**: `questions`, `question_options`, `question_reviews`, `question_reports`, `question_explanations`.
- **Exam Framework**: `exams`, `exam_sections`, `exam_blueprints`, `exam_sessions`, `exam_submissions`, `exam_answers`.
- **Progress & Gamification**: `learner_stats`, `mistake_vault`, `study_streaks`, `leagues`, `xp_transactions`.
- **Real-Time Multiplayer**: `battle_rooms`, `battle_participants`, `battle_disputes`.
- **Staff & Security**: `staff_members`, `staff_audit_log`, `system_incidents`.

---

## 5. **Design System & Visual Token Reference**

| Token Category | Token Name | Light Context | Dark Context | Purpose |
| :--- | :--- | :--- | :--- | :--- |
| **Brand Primary** | `primary` / Tangerine | `#FF7A36` | `#FF7A36` | Signature primary CTAs, active indicators, highlights |
| **Brand Accent** | `deepPlum` | `#542747` | `#542747` | Contrast headers, hero badges, secondary containers |
| **Brand Surface** | `cream` | `#FFF3E6` | `#2A1624` | Primary tint containers, pill backgrounds |
| **Brand Sunshine**| `accentSunshine` | `#FFD166` | `#FFD166` | Streak indicators, warning stars, badge highlights |
| **Semantic Success**| `accentEmerald` | `#059669` | `#10B981` | Correct answers, completed nodes, score additions |
| **Semantic Error** | `dangerRed` | `#EF4444` | `#EF4444` | Incorrect answers, -0.25 negative marks, alerts |
| **Semantic Alert** | `accentAmber` | `#F59E0B` | `#F59E0B` | Time-running-out alert, incomplete tests |
| **Canvas** | `scaffoldBackground` | `#F9FAFB` | `#111827` | Main window background |
| **Surface** | `cardSurface` | `#FFFFFF` | `#1F2937` | Question cards, modal sheets, bottom bars |
| **Dividers** | `borderSubtle` | `#E5E7EB` | `#374151` | 1.2px borders, divider lines |

---

## 6. **Hardware & Cross-Platform Boundaries**

- **Mobile Handsets (< 600px)**: Fluid single-column layout with 16px horizontal gutter margins and safe-area padding for camera notches and navigation pills.
- **Tablets & Desktop Foldables (600px – 1024px)**: Constrained inside a centered container with `maxWidth: 540px` to maintain optimal reading line length for math equations and OMR sheets.
- **Large Desktop / Web Admin (> 1024px)**: Responsive multi-column layout supporting 50/50 split-screen LaTeX editors, data tables, and telemetry monitors.
- **Touch Target Accessibility**: Strict minimum **44x44px** touch target sizing across all interactive buttons, OMR bubbles, and navigation pills complying with WCAG AA accessibility standards.

---

## 7. **Environment Secrets & Authentication Architecture**

- **Dynamic Environment Loading (`.env`)**: Mobile client runtime configuration is loaded dynamically via `flutter_dotenv` from root `.env` (with fallback to compile-time `--dart-define`). Hardcoded credentials and secrets are prohibited in repository source files.
- **Native In-App Google Sign-In**: Authenticates natively via `google_sign_in` using Google Play Services bottom-sheet accounts chooser. Retrieves Google OAuth `idToken` and verifies via Supabase `signInWithIdToken()`.
- **Configured Client Credentials**:
  - `GOOGLE_CLIENT_ID` / `GOOGLE_WEB_CLIENT_ID`: `560610133772-03ij6u6cqo2pk1t2tbjvmpqrl79md609.apps.googleusercontent.com`
  - `AUTH_REDIRECT_URI`: `com.rxxxeron.prep404://login-callback`
  - `SUPABASE_URL` & `SUPABASE_ANON_KEY`: Injected from `.env` asset.
- **Dockerized Stack (`docker-compose.prod.yml` in `rxxeron/prep404-backend`)**: Self-hosted **PostgreSQL 18**, **Redis 8**, **nginx gateway**, **Caddy**, and the **8 Fastify domain services** run in isolated containers on AWS Lightsail (Supabase is strictly Auth/JWT/JWKS-only).
- **Session Lifecycle & Hard Logout Routing**: Calling `onLogOut` / `onResetProfile` / `onDeleteAccount` clears Supabase auth tokens, resets `userProfileProvider` state, and immediately routes the client back to root (`/`) to eliminate stale cached dashboard redirects.
- **Durable Profile Persistence & Re-auth Sync (`GET/PUT /api/v2/me*`)**: `UserProfile` maps to `identity.users` + `identity.profiles` in self-hosted AWS PostgreSQL 18 via the backend API (`ApiClient`). On login/re-auth, the client fetches `/api/v2/me` to restore existing learner profiles and bypass redundant onboarding setup screens; **direct Supabase PostgREST table reads/writes (`from(...)`, `rpc(...)`) are strictly prohibited**.
- **Clean Dashboard UI**: Removed legacy mascot/companion card (`PhoenixCompanionCard`) from private university and learner dashboards to keep candidate focus strictly on academic routines and curriculum metrics.

---

## 8. **High-Throughput Redis-Buffered Telemetry & Crash Reporting**

To support enterprise-grade observability without overwhelming PostgreSQL connection limits or write-ahead logging (WAL), Prep404 employs an in-memory Redis-buffered batch ingestion pipeline:

```mermaid
flowchart LR
    App["Flutter Client\n(Errors / Crashes / Events)"] -->|POST /telemetry/logs| API["Fastify Core Server"]
    ServerEvents["Server 5xx & Uncaught Exceptions"] --> API
    API -->|LPUSH| Redis["Redis Queue\n(logs:system:buffer)"]
    Redis -->|Worker Flush\n(500 items OR 30s)| PG["Self-Hosted PostgreSQL 18\n(AWS Lightsail)"]
```

- **Database Table (`public.app_system_logs`)**: Persists structured telemetry records with columns `id`, `occurred_at`, `level` (`debug`, `info`, `warn`, `error`, `fatal`, `crash`), `source` (`app`, `server`, `auth`, `exam`, `battle`, `network`, `system`), `user_id`, `event`, `message`, `error_stack`, `metadata`, and `created_at`.
- **Dual-Trigger Batch Worker (`TelemetryBatchService`)**:
  - Automatically pops up to 1,000 logs in single multi-row SQL transactions every **30 seconds** or when the buffer reaches **500 entries**.
  - **Fatal / Crash Bypass**: Logs with level `fatal` or `crash` bypass the time window and trigger an immediate database flush.
  - **Distributed Redis Lock**: Uses `SET logs:system:flush_lock 1 EX 20 NX` to prevent concurrent flush contention across cluster instances.
- **Server Auto-Instrumentation**: Fastify `onError` and `onResponse` hooks automatically capture uncaught server exceptions and 5xx API errors into the Redis buffer.
- **Client Crash Interceptors (`TelemetryService`)**:
  - Global `FlutterError.onError` captures widget and UI framework rendering errors.
  - `PlatformDispatcher.instance.onError` intercepts asynchronous platform-level crashes.
  - Candidate login and sign-out events are automatically logged into the pipeline.

---

## 9. **Examination Option Alignment, Canonical Snapshots & Review Fidelity**

- **Option Alignment & Client-Server Fidelity**: Question choices are loaded canonically from the exam blueprint without client-side reshuffling, ensuring user option selections ('A', 'B', 'C', 'D') always match server grading and database answer keys. Dynamic session scrambling, when enabled, is handled authoritatively by the backend with Redis-persisted session key mappings.
- **Authoritative Review Highlighting**: In exam script review screens (`ExamScriptReviewScreen`), each question resolves its correct option via `effectiveCorrectOptionId`, with fallback verification against the option's `isCorrect` flag. The correct option is reliably highlighted with an emerald border and checkmark, while incorrect selections display in red.
- **Responsive Explanation Banners**: Inline KaTeX explanation badges (`AI Explanation & Solution`) dynamically adapt with flexible labels to prevent clipping on mobile viewports.
- **Scrollable Scope Switchers**: The analytical report scope switcher tabs (`Overall Report`, `Daily Live Exams`, `University Specific`, `Question Banks`) and university sub-filters are horizontally scrollable with bouncing physics across all screen densities.

---

## 10. **Study Streak, Consistency Level & Live Database Synchronization**

- **Real-Time Cross-Screen Streak Synchronization**: Dashboard headers (`MainDashboardScreen`), study streak quick-modals (`StudyStreakModalContent`), and detailed streak timelines (`StudyStreakDetailScreen`) share an in-memory cached single source of truth via `ExamRepository.cachedStreak` and `ExamRepository.fetchUserStreakDetails()`. The local flame counter (`🔥`) and weekly habit strips dynamically reflect remote state with zero 0-vs-1 discrepancies or race conditions.
- **Weekly Habit Activity Consistency**: The detail screen shows this week (`Mon` through `Sun`); the quick modal shows the seven days ending today. Both mark only the study days the server reports. The detail strip displays an active glowing flame on the current day when practice is required to preserve the streak.
- **Consistency Level & Habit Reliability Index**: Computes learner study consistency based on weekly active day frequency and chain retention. Displays tiers:
  - **High Consistency (≥ 80%)**: Top-tier daily admission preparation habit.
  - **Moderate Consistency (50% – 79%)**: Solid study habit momentum.
  - **Developing Consistency (< 50%)**: Cadence-building phase.
- **Grammar & Metric Alignment**: All streak indicators strictly enforce proper English singular/plural formatting (`1 Day` vs `2 Days` / `0 Days`), and streak freeze status badges adapt dynamically between active protection and availability.
- **1v1 PvP Battle Arena Zero-Spoiler Guarantee (`battle_controller.dart`, `battle_active_duel_view.dart`)**:
  - `BattleState.copyWith` provides explicit `clearSelectedOptionId`, `clearOpponentSelectedOptionId`, and `clearCorrectOptionId` resets on every `ROUND_START` so previously selected options are strictly cleared when new questions load.
  - `KaTeXQuestionView` utilizes unique dynamic keys (`ValueKey('battle_q_${q.id}_round_${state.currentQuestionIndex}')`) forcing clean element reconstruction across rounds.
  - The correct answer is stripped from the question during the 15-second active round and is only revealed when `isRoundResult` triggers during the post-round summary.

---

## 11. **Comprehensive Notification & Telemetry Tracking Infrastructure**

- **Database-Driven Notification Architecture**:
  - `user_device_tokens`: Stores FCM device tokens mapped to user accounts, platform (`android`, `ios`, `web`), app version, and active status.
  - `user_inbox_notifications`: Authoritative in-app inbox table storing notification payloads (`title`, `body`, `image_url`, `event_type`, `action_type`, `target_route`, `external_url`, `actions`, `is_read`, `read_at`).
  - `notification_events`: Telemetry event log tracking delivery, impression, tap, dismiss, and custom action button interactions (`foreground`, `background`, `killed`).
- **REST & Telemetry API Endpoints**:
  - `POST /api/v1/user/device-token`: Register or refresh device push tokens.
  - `POST /api/v1/telemetry/notifications/event`: Ingest client interaction telemetry with zero latency bottlenecks.
  - `GET /api/v1/user/notifications`: Fetch paginated user notifications and dynamic unread badge counts.
  - `PATCH /api/v1/user/notifications/:id/read`: Mark single or bulk notifications as read.
  - `POST /api/v1/notifications/dispatch`: Core dispatch engine for system broadcasts, targeted campaign pushes, and study streak nudges.
- **Rich In-App Notification Center (`NotificationCenterScreen`)**:
  - Filterable by `All`, `Unread`, `Exams & Live`, and `Streaks & Alerts`.
  - Rich image attachment previews, dynamic category color badges, relative time stamps, and unread indicator pips.
  - Multi-action handler: deep-link routing (`AppRoutes.liveModelTest`, `AppRoutes.streakDetail`), external web links via `url_launcher`, and app open events.
  - Integrated into the `MainDashboardScreen` AppBar with a live unread counter badge.
- **In-App Notification Permission Prompt**:
  - High-converting bottom sheet modal (`FcmService.showPermissionPromptIfNeeded`) shown seamlessly on first launch to ensure Android 13+ and Web notification permissions are captured.
- **Admin Panel Push Notifications Studio (`admin/`)**:
  - Dedicated `/notifications` studio in Next.js Admin Studio (`NotificationStudio`).
  - Broadcast targeting selector: All Learners, University Cohort (BRAC, NSU, AIUB, AUST, EWU, UIU, DIU, UAP), or Single Candidate UUID.
  - **Confirmation before sending**: "Review & send" shows the audience and the exact message. Sending to everyone or to a university needs `SEND` typed; a single student needs one more click. A single-student message without a valid user ID, or a university message without a university, is refused and never falls back to everyone.
  - Live device preview mockup rendering simulated push banner on mobile.
  - Historical campaign table showing recipient count, open counts, and conversion telemetry.

- **Dynamic Question Setter & Live Exam Scheduler Workbench (`admin/` & `server/`)**:
  - **Collapsible Admin Navigation Rail (`admin/src/app/page.tsx`)**:
    - Smooth one-click collapsible navigation sidebar that toggles between a full 270px panel and a compact 74px icon rail.
    - Persists state across sessions using `localStorage` (`prep404_admin_sidebar_collapsed`).
    - Features centered iconography, hover tooltips, compact badge dots, and a responsive toggle button in both the sidebar and the sticky top navbar.
    - Expands dashboard workspace width from `max-w-[1600px]` to `max-w-[1920px]` when collapsed, maximizing horizontal real estate for split-screen question setting.
  - **Official University Exam Structure & Blueprint Reference Bar (`admin/src/components/exam-deploy-modal.tsx`)**:
    - Prominently displayed at the top of the Question Setter Workspace whenever a target university is selected.
    - Displays official university admission pattern name, code badge, format type (Centralized, Faculty-wide, Department-wise), total marks, duration, negative penalty, and viva requirements.
    - **Stream / Pattern Switcher**: Seamlessly toggle between university streams (e.g. Engineering/SEPS, Business/SBE, Life Sciences/Pharmacy, Architecture) with one click.
    - **1-Click "Apply Pattern Blueprint"**: Automatically synchronizes the exam's duration, total marks, negative marking penalty, and target question count with the official university pattern.
    - **Subject Quotas & Real-Time Setter Progress**: Lists each section's target marks/questions and topics, tracking setter additions in real time (`X / Y Qs Added`) with animated progress bars and `✓ Quota Met` completion badges.
    - **1-Click "Find Qs 🔍" Finder**: Clicking any section card in the blueprint instantly sets the Question Database filter to that subject.
    - **Official Admission Notes**: Highlights special institutional exam policies (e.g., calculator bans, drawing tests, departmental cutoffs).
  - **Structured Target Track Dropdown**: Replaced plain text input with a standardized `<select>` dropdown (`Engineering`, `Sciences`, `Business`, `Humanities`, `Pharmacy`, `Architecture`, `General`), auto-syncing with admission blueprints.
  - **Divided Screen Workspace (No Modal Pop-Up)**: Replaced popup dialogs with a full-width two-column split workbench:
    - **Left Column (Question Database)**: Complete database browser supporting the entire 11,800+ question catalog with real pagination (up to 200/page), live search across stems/formulas/IDs, subject/topic dynamic cascading filters, admission track filters, difficulty ratings, and quick actions ("Select All Visible", "Clear Selection"). Fixed PostgreSQL text-to-uuid query casting bugs to ensure real-life queries work reliably without type errors.
    - **Right Column (Question Setter Workspace)**: Exam metadata configuration (Title, Track, Target University, Duration, Total Marks, Negative Penalties, Live Windows), real-time exam paper metrics (marks per question, subject balance counters), and an ordered, numbered exam paper list (`#1`, `#2`, ...) with reordering controls (`▲`/`▼`) and deletion.
  - **Question Overlap & Upcoming Exam Inspector Sidebar**: Slide-over drawer providing instant provenance and conflict checks for any inspected question:
    - **Upcoming Exam Warning**: Highlights any scheduled or active future exams containing the question to prevent accidental question overlap.
    - **Past Exam Appearances**: Historical log of previous exams where the question was used.
    - **Fresh Question Indicator**: Visual green badge confirming questions with zero prior appearances.
  - **Full Setted Question Preview Pop-Up**: Clean focused modal allowing question setters to review the complete setted question (stem with KaTeX, all 4 option cards with the correct option highlighted, complete step-by-step mathematical explanation, and progressive Socratic hints).
  - **Scheduled Live Windows**: Set `starts_at` (live release time) and `ends_at` (window close time), or use presets (Immediate 7-Day Live, Tomorrow 24h Window, Private Draft).
  - **Exam Operations Modification**: Draft exam cards have an "Edit exam" button for title, duration, total marks, negative marking, exam window and questions (`PUT /api/v2/management/exams/:id`, drafts only; a scheduled exam changes through Reschedule). The server stores marks per question, so the editor converts the total and says when it does not divide evenly. University and track are fixed after creation. Saving stays off until the exam's current questions have loaded.
  - **Confirmed Platform Switches (`settings-circles-tab.tsx`)**: Turning maintenance on needs `MAINTENANCE` typed. Turning maintenance off and every feature switch need a confirmation. Writing the raw `maintenance` or `features` key needs `OVERWRITE` typed.
  - **Bulk Import Parsing (`admin/src/lib/bulk-import.ts`)**: Reads CSV, TSV and JSON with quoted commas, tabs and line breaks. A row with a missing or unknown answer, an empty or repeated option, or the wrong number of columns is refused with its line number; nothing is guessed. The admin must choose the subject and topic.
  - **Review Before Approval (`review-question-body.tsx`)**: The Quick Approve card shows the options, the correct one and the explanation. Approval there is off when options repeat, one is empty, or there is not exactly one correct option. The API also refuses a question whose options read the same (only spacing is ignored). The exam builder lists approved questions only.
  - **Coupon Dates**: A coupon must end after it starts and after now; the API answers 400 `invalid_window`. A refused coupon keeps the list on screen.
  - **Comprehensive Exam Results & Submissions**: Active exams list orders exams by submission count so exams with student attempts (e.g. BRACU, EWU) appear first; includes both live and practice mode attempts in merit order.

- **University Academics & Institutions Management Studio (`admin/` & `server/`)**:
  - **University Target List**: Live distribution view showing candidate target preferences across private universities (NSU, BRACU, EWU, AIUB, AUST, etc.).
  - **University Catalog & Exam Formats**: Full CRUD for universities (code, name, campus, system, website, portal, logo).
  - **Admission Test Patterns & Sections**: Configure exact faculty exam types, total marks, duration minutes, negative marking penalties, viva requirements, and subject section quotas (marks and question counts).
  - **Degree Programs**: Manage offered degrees (B.Sc., BBA, LL.B., B.Pharm), tracks, credit counts, and durations.
  - **Colleges & Schools Database**: Searchable database of NCTB and English Medium institutions with EIIN, school/college classification, and editing capabilities.

- **Learners Directory & Full History Dossier (`admin/` & `server/`)**:
  - Searchable learner directory with medium filters (Bangla Medium, English Version, English Medium), contact info, and activity counters.
  - **Dossier & History Drilldown**: Inspect complete candidate record including personal details, academic history (SSC, HSC, O/A Levels), all past exam attempts (scores, accuracy, time taken, live/practice flag), and practice topic mastery.

---

## 12. **High-Throughput Concurrency & Architecture Hardening (5k–10k Users)**

To support high-concurrency admission exam spikes (5,000–10,000 students submitting simultaneously) without database connection starvation or event loop blockages, the core backend has been hardened with the following architectural controls:

- **Configurable PostgreSQL Connection Pool (`server/src/server.ts`)**:
  - **Dynamic Pool Sizing**: Configurable via `DATABASE_POOL_MAX` (defaults to `25` in production, scalable to `50` behind PgBouncer transaction poolers on port `6543`).
  - **Resilient Connection Timeouts**: Elevated `DATABASE_CONNECTION_TIMEOUT_MS` from 5,000ms to `10000ms` to prevent 503 timeouts during mass submission bursts.
  - **Slow Query Guards**: `DATABASE_STATEMENT_TIMEOUT_MS=10000` terminates runaway, unindexed queries before they can exhaust database pool slots.
  - **Strict SSL Support**: Configurable via `DATABASE_SSL_CA` or `DATABASE_SSL_REJECT_UNAUTHORIZED=true` for production certificate validation.
- **Pipelined Redis Question Telemetry Batching (`server/src/redis/redis.service.ts`)**:
  - Replaced $O(N)$ sequential Redis round-trips during exam submissions with `recordQuestionTelemetryBatch`.
  - All option selection distribution tallies and expiration TTLs execute in a single pipelined atomic transaction per submission, delivering a **100x reduction in network I/O overhead** during live exam submission waves.
- **Distributed RealBattleGateway Event Pub/Sub (`server/src/battle/real_battle.gateway.ts`)**:
  - Injected `RedisService` into the real-time WebSocket duel engine.
  - Publishes `MATCH_FOUND` and `DUEL_FINISHED` events to Redis channels (`battle:${roomId}`) to enable multi-instance scaling and external match telemetry.
- **Content-Type Parser Robustness & Empty-Body Defense (`server/src/server.ts` & `admin/src/lib/api-client.ts`)**: Custom JSON parser registered in Fastify to handle empty bodies gracefully without throwing `FST_ERR_CTP_EMPTY_JSON_BODY`, coupled with standardized client header generation ensuring GET/DELETE requests omit `Content-Type: application/json` and only send `Accept: application/json` unless a payload body is explicitly dispatched.
- **Staff Role Matrix Policy Parity (`server/src/middleware/rbac.middleware.ts`)**:
  - Full role allow/deny enforcement across all 43 registered management endpoints with zero database write side-effects.

---

## 13. **Platform Micro-Interactions & UI Motion System (`lib/` & `admin/`)**

A high-responsiveness, physically intuitive micro-interaction motion system following the **Micro-interaction Skill** standards (100–200ms budget, GPU `transform`/`opacity` compositing, asymmetric cubic-bezier easings, and full reduced-motion accessibility):

- **Tactile Spring Touch Engine (`lib/core/widgets/prep_bounce_tap.dart`)**:
  - Reusable spring compression widget delivering a `0.96` scale factor with `100ms` forward and `140ms` reverse elastic bounce.
  - Coupled with `HapticFeedback.lightImpact()` for physical feedback on tap.
  - **"Animations Off" Guard**: Automatically bypasses animation curves and renders static gesture callbacks when `MediaQuery.disableAnimations` is active (respecting system-level and user battery/accessibility settings).
- **Morphing Submit Action Engine (`lib/core/widgets/prep_morph_submit_button.dart`)**:
  - **Single Continuous Shape Morph**: Interpolates fluidly between full-width pill (`260px` or full width), circular loading spinner (`52px`), and completion checkmark tick (`52px`) via `Curves.easeInOutCubic` (`320ms`).
  - **Adaptive Color Wash**: Transitions from brand Tangerine (`#FF7A36`) to Emerald (`#10B981`) upon successful exam submission or Crimson (`#EF4444`) on submission failure.
  - **Synchronized Haptics**: Triggers `HapticFeedback.mediumImpact()` on success tick and `HapticFeedback.heavyImpact()` on submission error.
- **70ms Staggered List Entrance System (`lib/core/widgets/prep_staggered_list.dart`)**:
  - Implements the **70ms staggered cascade rule** for question lists, exam catalogs, and leaderboard rows.
  - Smooth vertical slide offset (`22px` $\rightarrow$ `0px`) combined with fade opacity via `Curves.easeOutCubic` (`360ms`).
  - **Cascade Overflow Clamping**: Capped at `560ms` maximum initial delay, preventing deep list elements from suffering delayed rendering.
- **Damped Error Shake Recoil (`lib/core/widgets/prep_shake_error.dart`)**:
  - Implements natural horizontal recoil for invalid OTP tokens, incorrect authentication passwords, or rejected operations.
  - **Damped Sinusoidal Curve (`DampedSineCurve`)**: $x(t) = \sin(t \cdot 3.5 \cdot 2\pi) \cdot (1 - t)^{1.6}$, producing realistic decaying physical recoil with `HapticFeedback.mediumImpact()`.
  - Can be triggered imperatively via `GlobalKey<PrepShakeErrorState>` or reactively via integer `shakeTrigger`.
- **Physical Software OMR Sheet Simulation (`lib/features/exam/presentation/widgets/software_omr_sheet_view.dart`)**:
  - **Answer Identity**: One bubble per option (up to six, labelled A–F by position). A tap stores the **option's own id**, never the label, so answers save, score and restore the same way as in digital mode.
  - **Tactile Bubble Pop**: Wrapping option bubbles in `PrepBounceTap` (`0.88` scale compression) with synchronized `HapticFeedback.selectionClick()`.
  - **Fast Fill Sweep**: Background fill and radial gradient smoothly animate in `140ms` via `Curves.easeOutCubic`.
  - **Question Preview Triggers**: Question number preview chips feature a `0.94` bounce response.
- **Learner Navigation Shell Touchpoints (`lib/features/dashboard/presentation/screens/main_dashboard_screen.dart`)**:
  - Interactive top bar pills (Study Streak, Notification Center, Profile Avatar) updated with tactile bounce responses.
- **Admin Studio Micro-Interactions (`admin/src/app/globals.css`, `stat-card.tsx`, `inspector-sheet.tsx`)**:
  - **Atomic Interaction Tokens**: Utility classes `.btn-interactive` (120ms spring active scale `0.97`) and `.card-interactive` (elevation hover `-2px` with smooth shadow decay).
  - **Decelerated Inspector Drawer**: Slide-over panel uses `.animate-slide-in-right` with a 220ms `cubic-bezier(0.16, 1, 0.3, 1)` deceleration curve.
  - **Strict Accessibility Guard**: Enforces `@media (prefers-reduced-motion: reduce)` across all administrative components, suppressing transforms while preserving necessary opacity transitions.

---

## 14. **Advanced Animation, Fragment Shader & Physics Engine (`lib/core/animations/`)**

The mobile application embeds a multi-tier animation architecture combining hardware-accelerated shaders, vector runtimes, and physical sensor bindings:

- **Rive 0.14+ State-Machine Interactive Engine (`lib/core/animations/prep_rive.dart`)**:
  - **State Machine Binding**: Direct input handling (`RiveWidgetController`) for triggers, booleans, and numerical progress values.
  - **Interactive Onboarding & Mascot Companion**: Animated mascot with pointer and gesture tracking, eye tracking towards form fields, and celebration states.
  - **Graceful Fallback**: Vector fallback avatar when offline or loading (`_RiveDefaultFallback`).
- **CustomPainter + GLSL Fragment Shaders (`shaders/`, `lib/core/animations/prep_shaders.dart`)**:
  - **`shaders/aurora_mesh.frag`**: Ambient fluid multi-frequency wave background running natively on Impeller / Skia SPIR-V pipeline with smooth color gradients.
  - **`shaders/liquid_fluid.frag`**: Physics-based liquid wave progress filler for circular mastery gauges and exam timers.
  - **`PrepParticleBurst` (`CustomPainter`)**: 60fps kinetic particle explosion for exam victory, streak milestones, and correct answer celebrations with physical gravity, friction, and fade decay.
- **Lottie Vector Runtime (`lib/core/animations/prep_lottie.dart`)**:
  - Specialized factory constructors: `PrepLottie.loading()`, `PrepLottie.success()`, `PrepLottie.error()`, `PrepLottie.streak()`.
  - Built-in shimmer and iconography fallback guarantees zero render interruption if asset loading fails.
- **Declarative Motion & Stagger Suite**:
  - **`flutter_animate`**: Chainable entrance animations (`.fadeIn()`, `.slideY()`, `.shimmer()`, `.scale()`) across cards and hero elements.
  - **`flutter_staggered_animations`**: Smooth cascading list and grid animations for question banks and exam catalogs.
  - **`shimmer`**: High-fidelity skeleton shimmer loaders for offline/cache-miss states.
  - **`animations`**: Material Design container transforms and shared Z-axis page transitions.
- **Sensor-Driven 3D Parallax Tilt (`lib/core/animations/sensor_parallax_card.dart`)**:
  - Powered by **`sensors_plus`** accelerometer stream.
  - Computes continuous `x`/`y` device tilt angles clamped within safe limits.
  - Applies 3D perspective transforms (`Matrix4.identity()..setEntry(3, 2, 0.0015)..rotateX(..)..rotateY(..)`) with specular glare highlight overlay for hero cards.






---

### **Distributed AI GPU Compute Swarm (`remote_ai_service/`)**

- **Architecture Overview**:
  - Transforms any cluster of university lab PCs or remote workstations into a high-throughput, distributed AI GPU compute swarm.
  - **Unified Hybrid Mesh Architecture (v3.1.0)**: Merges individual dedicated tunnels per PC (`https://<hostname>.benchly.live`) with a central common swarm gateway (`https://labpc.benchly.live`).
  - Accessible remotely over persistent Cloudflare Tunnels with zero public IP or router port-forwarding requirements.
  - Dedicated Command Center UI hosted on Cloudflare Pages (`https://cluster-16h.pages.dev` / `https://cluster.benchly.live`).
- **Plug-and-Play FIFO Tunnel Token Queue (`tokens.txt`)**:
  - **Zero-Friction USB Deployment**: USB drive contains `tokens.txt` with pre-created Cloudflare Tunnel tokens (e.g. `https://pc01.benchly.live,eyJh...` or raw tokens).
  - **Atomic Pop & Remove**: When `Prep404-Node.exe` boots on any PC, it pops the top token, removes that line from `tokens.txt` on the USB, and writes an audit entry into `used_tokens.txt` with machine hostname and timestamp.
  - **Local Persistence**: Saves token and direct URL to `%LOCALAPPDATA%\Programs\RemoteAIService\my_tunnel_token.txt`. Subsequent reboots reuse the assigned token and never re-consume from USB.
  - **Automatic Dedicated Tunnel**: Launches `cloudflared.exe tunnel run --token <assigned_token>` mapped directly to `http://127.0.0.1:11434` (Ollama).
  - **Edge-to-Edge Smart Proxying**: Nodes advertise `"direct_url": "https://<hostname>.benchly.live"` in heartbeats. When requests arrive at `labpc.benchly.live/v1/chat/completions`, the Master Gateway proxies directly through Cloudflare Edge to the worker's dedicated URL, completely bypassing university LAN NAT, VM subnets, and Wi-Fi client isolation.
- **Zero Admin & Firewall-Proof Execution (`Prep404-Node.exe`)**:
  - **100% Outbound-Only Protocol**: Nodes do not bind or listen on any external network adapters, completely bypassing Windows Defender Firewall popups and eliminating any need for administrator permissions or UAC prompts.
  - **Single Standalone Native Binary**: Written in pure C# using standard `.NET Framework 4.0` libraries (`csc.exe`). Requires zero Python, pip packages, or third-party dependencies on worker machines.
  - **Automatic Ollama AI Engine Provisioning**: Automatically verifies `ollama.exe`; if absent, pulls and silently installs `OllamaSetup.exe` in user space (`%LOCALAPPDATA%\Programs\Ollama`) and enforces loopback isolation (`OLLAMA_HOST=127.0.0.1:11434`).
  - **Adaptive Model Provisioning**: Inspects local GPU VRAM dynamically. If models are absent, precaches offline blobs from USB or auto-pulls `qwen2.5-coder:14b` ($\ge$12GB VRAM) or `qwen2.5-coder:7b` ($<$12GB VRAM).
- **Dynamic Hardware Discovery (Role-Free Architecture)**:
  - Eliminates artificial static roles; nodes are treated as raw GPU compute nodes identified by real-time hardware metrics (GPU name, dedicated VRAM, temperature, GPU utilization %, and cached models).
  - Multi-tier dynamic routing resolves requests via exact model availability or selects the node with the highest unallocated VRAM.
- **Outbound Command Polling**:
  - Remote actions (model downloads, zero-trace privacy wipes, S3 sleep/shutdown) are dispatched via an outbound heartbeat queue, executing in user-space without inbound socket listeners.

---

### **React Native & Expo Mobile Architecture (`react/`)**

- **Overview & Identity**:
  - **Target Framework**: **Expo SDK 58+** on **React Native 0.88** and **React 19.3.0** with Hermes JS engine.
  - **Android Package**: **`com.rxxxeron.prep404`**
  - **iOS Bundle Identifier**: **`com.fourzerofour.prep404`**
  - **Deep Link Scheme**: `prep404://` (OAuth callback: `com.rxxxeron.prep404://login-callback`)
  - **Production Zero-Synthetic-Data Compliance**: 100% live streaming from Fastify v2 API Gateway (`https://api.prep404.app/api/v2/*`) and self-hosted AWS PostgreSQL 18. Zero hardcoded questions, zero mock candidates, zero synthetic arrays, and zero Supabase Postgres/PostgREST usage.

- **Production Hardened Modules (Zero Synthetic Data)**:
  - **Feature A: Authentication & Dynamic BANBEIS Onboarding**:
    - **Priority 1**: Google OAuth via `WebBrowser.openAuthSessionAsync` + `createSessionFromUrl` and 6-digit Email OTP sign-in.
    - **Priority 2**: Mobile number binding and phone verification (+880 BD 11-digit validation).
    - **Dynamic BANBEIS College Selector**: Live search across 40,243 verified Bangladeshi schools/colleges (`content.educational_institutions`) and 225 English Medium schools (`content.english_medium_institutions`) served from self-hosted AWS PostgreSQL 18 via `GET /api/v2/catalog/institutions`.
    - **Dynamic Academic Batches & Active Filtering**: Live batches streamed from self-hosted PostgreSQL 18 (`content` / `billing` schemas) via `/api/v2/catalog/batches` filtered strictly on `is_active = true`.
    - **Universal Ascending Sort Order (A - Z, 0 - 9)**: All lists, dropdowns, and catalogs across the application (Divisions, Districts, Batches, Boards, Universities, Disciplines, Groups, Institutions) are strictly sorted in Ascending order: alphabetical letters `A - Z` (case-insensitive) come first, followed by numeric `0 - 9` digits, using natural alphanumeric comparison (`AppSorter.compareAZ09`) enforced by backend SQL `ORDER BY` and client sorting (no `postgrest-dart`).
    - **Live Profile Synchronization**: Server-side profile persistence exclusively via `PUT /api/v2/me/profile` (`GET /api/v2/me` to restore) backed by self-hosted AWS PostgreSQL 18, with local cache fallback (zero direct Supabase DB calls).
  - **Feature B: Question Bank & Server-Authoritative Exam Engine**:
    - **Live Question Delivery**: `app/exam/[slug].tsx` purges all projectile motion mock questions and fetches authenticated live question sets from `/api/v1/exam/:id/questions` and `/api/v1/daily-test/today` with Math/KaTeX formulas, English reading passages, and context snippets.
    - **Server-Authoritative Anti-Cheat Scoring**: Submissions processed via `POST /api/v1/exam/:id/submit` with server-side option de-scrambling, instant ZSET national percentile ranking, XP awards, and automated streak incrementation.
    - **Daily Test Arena (`app/(tabs)/daily-test.tsx`)**: Live daily tests loaded from `/api/v1/daily-test/today?university=...`, real campus leaderboards from `/api/v1/exam/:id/leaderboard`, and national overall leaderboards from `/api/v1/leaderboard/overall`.
    - **Catalog & Breakdown (`app/exams/catalog.tsx` & `app/question-bank/university.tsx`)**: Dynamic exam listings from `/api/v1/exam/live` and university breakdown from `/api/v1/exam/university/:code/breakdown` (332+ exams for BRACU, NSU, AIUB, etc.).
  - **Feature C: Leaderboard & 1v1 Battle Arena (`app/battle/index.tsx`)**:
    - **Live WebSocket Duel Engine**: Native WebSocket client connecting directly to `ws://192.168.0.102:4040/ws/battle`.
    - **Token Authentication**: Instant handshake via `AUTHENTICATE` payload with Supabase bearer token.
    - **Matchmaking & Private Arenas**: Quick ranked matchmaking for target universities (`BRACU`, `NSU`, `AUST`, `IUB`, `AIUB`) and custom 4-digit room code assembly with host controls and ready states.
    - **Live Round Protocol**: Server-authoritative 15-second per-question rounds, synchronized KaTeX question delivery, real-time score accumulation (+50 pts + speed bonus), and automated XP allocation.
  - **Feature D: Analytics, Mistake Vault & Spaced Repetition**:
    - **Submissions Script History (`app/(tabs)/history.tsx` & `app/exams/history.tsx`)**: Submissions queried via authenticated backend REST endpoints backed by self-hosted AWS PostgreSQL 18 (`assessment.attempts`), joined with exam titles and negative marking rates.
    - **FSRS Mistake Vault (`app/exams/vault.tsx`)**: Dynamic weak topic deficit ranking and drill generation via `/api/v1/user/vault/summary` and `/api/v1/user/vault/topic-practice/:topicId`.

- **State, Styling & Performance Stack**:
  - **Navigation**: **Expo Router v58** with typed routes (`app/(tabs)`, `app/auth.tsx`, `app/onboarding.tsx`, `app/battle/index.tsx`, `app/dashboard/streak-detail.tsx`, `app/question-bank/*`).
  - **Styling**: **NativeWind (Tailwind CSS)** configured with Prep404 brand tokens (`warmTangerine: #F28C28`, `deepPlum: #45204F`, `darkPlumBg: #160D1A`, `darkSurface: #24142B`).
  - **Session Persistence**: Configured with `@react-native-async-storage/async-storage` for native cross-restart user session persistence.
  - **Server Cache**: **TanStack Query (React Query v5)** for API fetching, caching, mutation idempotency, and background refetching.
  - **Smooth Animations**: **React Native Reanimated v4** and **Gesture Handler** for spring touch feedback (`PrepBounceTap`), shake recoil on errors (`PrepShakeView`), and the animated Phoenix mascot hiking trail.
  - **High-Performance Lists**: Virtualized scrolling over 39,223 BANBEIS institutions and past question archives.

- **Complete 1:1 Flutter-to-React Native Parity (0 TypeScript Errors, Sub-200ms Bundler Rebuilds)**:
  - **All routes verified on disk**: Every route in `_layout.tsx` has an explicit default export React component.
  - **Expo SDK 58 Bundling verified**: Full Metro bundle compiles cleanly (`HTTP 200 OK` in 0.20s).
  - **Authentic Flutter UI & Layout Alignment**:
    - **Tab 0 (Home / Dashboard)**: Exact Flutter `MainDashboardScreen` + `PrivateUniDashboardScreen` layout: fire streak interactive counter pill (`🔥 12`), centered `Prep404Logo` (32px), notification bell with unread dot indicator, target university slider (`BRACU`, `NSU`, `AIUB`, `EWU`, `UIU`, `IUB`, `AUST`), 10 AM–10 PM Daily Test Arena Card with live countdown timer, university question pattern syllabus breakdown, and 1v1 PvP duel launcher.
    - **Tab 1 (Plan / Roadmap)**: Converted from `AdmissionHikingRoadmapScreen` with `RoadmapHudBar`, `RoadmapSummitGate`, `RoadmapMilestoneNode`, and `MilestonePathSvg` rendering SVG cubic Bezier curve mountain trails.
    - **Tab 2 (Question Bank)**: Converted from `QuestionBankDirectoryScreen` with subject chapter directories, university archives, and topic drill launchers.
    - **Tab 3 (Daily Test)**: Converted from `DailyExamArenaScreen` with university chips, today's model test card, and segmented campus vs national leaderboards (`UniversityLeaderboardView` and `NationalLeaderboardView`).
    - **Tab 4 (History)**: Converted from `ExamHistoryScreen` with submissions archive, score breakdown, mistake counters, and review scripts.
  - **Full Screen & Route Parity**:
    - **Root Stack**: `app/_layout.tsx` configuring safe area, query client, theme background, and stack transitions.
    - **Live Exam Suite**: `app/exam/[slug].tsx` (Live Test Runner with Digital OMR and timer auto-submit), `app/exam/review/[id].tsx` (Post-test question breakdown with KaTeX), `app/exams/catalog.tsx` (Model Test Catalog), `app/exams/history.tsx` (Submission script archives), `app/exams/vault.tsx` (FSRS-5 Mistake Vault).
    - **Practice & Duels**: `app/practice/index.tsx` (Dynamic Question Drills with Socratic Hint modal), `app/battle/index.tsx` (Real-time 1v1 PvP Duel Arena).
    - **Target University Arena**: `app/dashboard/private-uni.tsx` (University preference carousel, live today's exam card, blueprint sections).
    - **Unknown exam pattern:** a target card shows marks and minutes only when the server sent them for that university. With no pattern it shows neither (no 100 marks / 60 mins default).
    - **Account & Governance**: `app/profile/about-us.tsx` (Mission & version), `app/profile/community.tsx` (API-driven live community channels), `app/profile/reported-questions.tsx` (Faculty verdict tracker), `app/profile/upgrade.tsx` (Free vs Pro vs Elite comparison and checkout), `app/profile/subscription.tsx` (bKash/Nagad billing), `app/profile/support.tsx` (Priority ticket support), `app/profile/account-info.tsx` (Candidate GPA & Board).
  - **Widget & Design System Components**:
    - **State Views**: `PrepEmptyStateView`, `PrepLoadingStateView`, `PrepErrorStateView`, `PrepOfflineBanner`, `PrepSuccessRateBadge`, and `PrepSuccessRateCard` in `PrepStateViews.tsx`.
    - **Physics & Motion**: `PrepStaggeredItem` and `PrepStaggeredColumn` for 70ms cascade entrance animations; `MilestonePathSvg` rendering SVG cubic Bezier curves for the hiking mountain trail.
    - **Design Tokens**: Complete `Prep404Colors` palette matching Flutter tokens (`warmTangerine: #F28C28`, `deepPlum: #45204F`, `darkPlumBg: #160D1A`, `darkSurface: #24142B`).
  - **TypeScript Compilation & Zero-Leak Quality Gate**:
    - Full `npx tsc --noEmit` audit executed across all 101 mobile files in `apps/mobile/`, resolving all 217 syntax and property errors to **0 remaining compiler errors**.
    - Strict zero "chorcha" compliance verified (0 occurrences in code, comments, or filenames).
    - Android package name locked to **`com.rxxxeron.prep404`**.
  - **Verification**: 100% SHA-256 byte-for-byte parity across all 101 mobile files between `D:\Prep404` and `E:\01_Development_Projects\Prep404`.

---

## **Microservices & Polyrepo Architecture (`microservices/`)**

The Prep404 backend monolith (`server/`) and companion web apps (`admin/`, `landing/`) have been decomposed into **11 standalone Git repositories** under `microservices/` behind a single Nginx API Gateway on port `4040` (preserving 100% route compatibility for Flutter, React Native, and Admin clients, while ensuring the Flutter client operates as a **100% Gateway-driven thin reactive application with zero direct PostgREST table queries and zero hardcoded fallback catalogs**):

| Repository | Port | Responsibility |
| :--- | :---: | :--- |
| **`prep404-gateway`** | `4040` | **API Gateway (Nginx)** routing `/api/v1/*`, `/ws/battle`, `/qu/*`, `/m/*`, `/health`, and `/admin` to domain services. |
| **`prep404-auth-service`** | `4041` | **Identity, Onboarding, App Bootstrap, Catalog & Support** (`/api/v1/app/bootstrap`, `/api/v1/catalog/locations`, `/api/v1/catalog/institutions`, `/api/v1/catalog/batches`, `/api/v1/staff/auth/*`, `/api/v1/user/account`, `/api/v1/user/onboarding`, `/api/v1/user/profile`, `/api/v1/private-uni/*`, `/api/v1/support/*`). |
| **`prep404-exam-service`** | `4042` | **Exams, Question Bank, Practice & Server-Driven Roadmap** (`/api/v1/exam*`, `/api/v1/daily-test/*`, `/api/v1/public/exam/*`, `/api/v1/qu/*`, `/m/*`, `/api/v1/questions`, `/api/v1/curriculum/*`, `/api/v1/user/vault/*`, `/api/v1/user/question-reports`, `/api/v1/practice*`, `/api/v1/admission-plan/*`). |
| **`prep404-battle-service`** | `4043` | **Real-Time 1v1 Battle & Leaderboards** (`WS /ws/battle`, `/api/v1/battle/*`, `/api/v1/management/battle-reports*`, `/api/v1/exam/:id/leaderboard`, `/api/v1/leaderboard/*`). |
| **`prep404-ai-service`** | `4044` | **AI Tutor & Question Variant Generator** (`/api/v1/ai/*` with sanitized public `/api/v1/ai/fleet/status`, `/api/v1/management/ai/fleet/status`, `/api/v1/management/ai/generate-variants`). |
| **`prep404-analytics-notify-service`** | `4045` | **Analytics, Submissions History, Streaks, Notifications & Telemetry** (`/api/v1/user/analytics-submissions`, `/api/v1/user/analytics-*`, `/api/v1/user/streak*`, `/api/v1/user/device-token`, `/api/v1/user/notifications*`, `/api/v1/notifications/*`, `/api/v1/management/notifications/*`, `/api/v1/telemetry/*`). |
| **`prep404-cms-service`** | `4046` | **Admin CMS, Remote App Config, Academic & Blueprint Management** (`/api/v1/management/app-config*`, `/api/v1/management/*` staff, questions, exams, blueprints, academic catalog, learners, audit logs, health, incidents). |
| **`prep404-billing-service`** | `4047` | **Dynamic Subscriptions, Entitlements & Signature-Verified Webhooks** (`/api/v1/billing/plans`, `/api/v1/billing/my-subscription`, `/api/v1/billing/checkout`, `/api/v1/billing/cancel`, `/api/v1/billing/webhooks/:provider`, `/api/v1/management/billing/*`). |
| **`prep404-admin`** | `3001` | **Admin Studio (Next.js)** standalone repository. |
| **`prep404-landing`** | `3000` | **Landing Website** standalone repository. |
| **`prep404-infra`** | — | **Docker Compose Orchestration**, PostgreSQL migrations (`db/`), and `push_all_repos.ps1` GitHub polyrepo publisher. |

> **Note**: `server/` is superseded by `microservices/` as of 2026-11-23 (`server/LEGACY.md`).

---

## **Server-Driven Dynamic App Bootstrap, Billing & P0 Security Architecture (`20261124_dynamic_platform_config_and_billing.sql`)**

- **100% Gateway-Driven Thin Flutter Client**:
  - **Zero Direct PostgREST Table Queries**: `SupabaseService` in Flutter is restricted exclusively to Authentication (`PKCE`, Google/Facebook OAuth, Email/SMS OTP, and JWT session lifecycle). All data queries (`0` `.from(...)` or `.rpc(...)` calls in `lib/`) route through `ResilientApiClient` -> `prep404-gateway (:4040)`.
  - **Dynamic App Bootstrap (`GET /api/v1/app/bootstrap` & `AppBootstrapRepository`)**: Single Redis-cached (`app:bootstrap:v1`) payload delivering `platformSettings` (version gates, maintenance mode, checkout mode), `featureFlags`, `dashboardLayout` (dynamic section ordering and promotional banners), `aiStarterPrompts`, `universities` (with `themeGradientHex`, `accentColorHex`, `defaultDepartmentLabel`, `academicUnits`, `programs`, `admissionCycles`), `communityLinks`, `subscriptionPlans`, and `academicSubjects`.
  - **Server-Driven Roadmaps & Hiking Milestones (`roadmap_milestone_templates`)**: Purged over 2,600 lines of hardcoded fallback drill generators, static university catalogs, and synthetic enrollment strings from `AdmissionPlanService`, `UniversityRoadmapService`, `UniversityTarget`, and `CommunityLink`. `GET /api/v1/admission-plan/journey` and `/api/v1/admission-plan/patterns` join the learner's completed `exam_submissions` server-side and serve dynamic hiking nodes and real participant counts.
  - **Dynamic Billing Microservice (`prep404-billing-service :4047` & `BillingRepository`)**: Backed by `public.subscription_plans`, `public.user_subscriptions`, and `public.payment_transactions` with HMAC-SHA256 signature-verified bKash/Nagad webhooks (`POST /api/v1/billing/webhooks/:provider`) and zero hardcoded plans or fake local receipts in `UpgradeScreen` / `SubscriptionScreen`.
  - **P0 & P1 Launch Readiness Security Hardening**:
    - All `/api/v1/user/notifications*`, `/api/v1/user/device-token`, `/api/v1/user/streak*`, and `/api/v1/user/analytics-submissions` routes derive identity strictly from `verifySupabaseAccessToken` (never trusting client-supplied `userId`).
    - All notification broadcast/dispatch/history and internal AI fleet status routes enforce `requireStaffRole` RBAC and HTTPS domain allowlisting on `externalUrl`.
    - All 7 Fastify microservices default `trustProxy` to `false` unless `TRUST_PROXY` is explicitly configured and restrict localhost rate-limit allowlists to non-production environments.

---

## **Dynamic Exam Scheduling**

- **Database Schema (`20261123_dynamic_exam_scheduling.sql`)**:
  - **`public.exam_categories`**: Data-driven exam types (`slug`, `name`, `placement` in `home_hero` / `arena` / `catalog` / `hidden`, `is_ranked`, `max_attempts`, `sort_order`, `is_active`). Pre-seeded with `daily_live`, `model_test`, `uni_exam`, and `section_exam`.
  - **`public.exam_schedule_rules`**: Recurring `daily` or `weekly` (`days_of_week` 0–6) schedule definitions with `title_template` (`{date}`, `{university}`), timezone-aware (`Asia/Dhaka` default) `[window_start, window_end]` windows computed in Postgres via `AT TIME ZONE`, `question_count` / `section_quotas` JSONB, and `generate_days_ahead` (1–30).
  - **`public.exams` Links**: `schedule_rule_id` + `occurrence_date` with partial unique index `uq_exams_rule_occurrence` and live window index `idx_exams_live_window`. RLS enabled on both new tables with `prep404_api_role` grants.
- **Overlap & Concurrency Rule**: Multiple concurrent live exams are supported across categories and time slots; active schedule rules and generated occurrences reject **same `category_slug` + same `target_university_id` (`IS NOT DISTINCT FROM`) + overlapping `[starts_at, ends_at]` / `[window_start, window_end]`** (returning `409 Conflict` on rules and skipping with reason `overlap` on occurrence generation).
- **Versioned Cache Invalidation (`exam_cache.service.ts`)**: Redis key `exam:cache_version` prefixes all `daily_test:today:v<version>:<uni>` and `exam:feed:v<version>:<uni>:<hours>` keys. Admin writes in `prep404-cms-service` (`cancel`, `reschedule`, `publish`, `deploy-daily`, `PUT /exams/:slug`, `generate-exam`, `daily-test/set`, category upserts, and scheduler runs) call `invalidateExamCaches(...)` post-`COMMIT` to bump the version and clear snapshot/standings keys.
- **Student Endpoints (`prep404-exam-service`)**:
  - `GET /api/v1/exam/feed?university=CODE&upcomingHours=48`: Public live + upcoming exam feed grouped by `exam_categories` placement and sort order.
  - `GET /api/v1/daily-test/today?university=CODE`: Version-cached `daily_live` selector prioritizing soonest-ending active tests with legacy fallback chain.
- **CMS & Scheduler Endpoints (`prep404-cms-service`)**:
  - `GET/POST /api/v1/management/exam-categories`
  - `GET/POST /api/v1/management/exam-schedules`, `PUT /api/v1/management/exam-schedules/:id`, `POST /api/v1/management/exam-schedules/:id/pause`, `POST /api/v1/management/exam-schedules/:id/generate`
  - `GET /api/v1/management/exam-calendar?from=YYYY-MM-DD&to=YYYY-MM-DD&university=CODE` (max 62-day window)
  - **Background Scheduler Env Vars**: `EXAM_SCHEDULER_ENABLED` (default enabled; set `'false'` to disable) and `EXAM_SCHEDULER_INTERVAL_MS` (default `900000` ms / 15 min), coordinated via Redis distributed lock `exam_scheduler:run`.

---

## **Edge Compression & Concurrency Hardening**

- **Nginx Edge Gateway (`prep404-gateway/nginx.conf`)**:
  - Enabled **Gzip compression** (`gzip on`, `gzip_vary on`, `gzip_proxied any`, `gzip_comp_level 5`, `gzip_min_length 512`) across JSON, JS, CSS, text, XML, and SVG payloads.
  - Configured HTTP proxy buffering (`proxy_buffering on`, `proxy_buffer_size 16k`, `proxy_buffers 8 16k`) and `X-Content-Type-Options: nosniff`, with `proxy_buffering off` explicitly applied on `location = /ws/battle` for real-time WebSocket duels.
- **Atomic Redis Leaderboard & Matchmaking Lua Scripts (`prep404-exam-service`, `prep404-battle-service`)**:
  - **`submitExamScoreAndGetRank(...)`**: Single atomic Redis Lua `eval` using `ZADD ... NX` (strict first-write-wins preventing duplicate/retry overwrites), conditional `HSET` for display name, and `ZREVRANK` + `ZCARD` in one round-trip (with matching in-memory `NX` fallback); invalidates `daily_test:standings:<examId>`.
  - **`getTopExamRankers(...)`**: Atomic Lua `ZREVRANGE` + `HGET` fetch eliminating torn reads between scores and candidate display names.
  - **`enqueueForBattle(...)`**: Atomic Lua `RPOP` loop + `LRANGE` duplicate check + `LPUSH`, preventing self-matching and duplicate queue entries under concurrent matchmaking bursts.
- **Stampede Protection & Cold-Start Hydration (`prep404-battle-service`)**:
  - `GET /api/v1/exam/:id/leaderboard`: Excludes drafts, performs lock-guarded (`leaderboard:hydrate:<examId>`) Postgres cold-start backfill (top 200 ranked submissions) when Redis ZSET is empty, and emits `Cache-Control: public, max-age=5, stale-while-revalidate=15`.
  - `GET /api/v1/leaderboard/overall`: Caches national rankings in Redis (`leaderboard:overall:v1`, 60s TTL) with distributed stampede lock `leaderboard:overall:lock` and `Cache-Control: public, max-age=15, stale-while-revalidate=45`.

---

## **Bhaiya AI Mentor Chat, Printable OMR Backend & Clean Workspace Layout**

- **Bhaiya AI Mentor Chat Backend (`prep404-ai-service/src/routes/ai_mentor.routes.ts` & `services/ai_fleet_balancer.service.ts`)**:
  - Multi-node Ollama/AI fleet health probing and concurrency balancing (`AiFleetBalancerService`), Banglish/Bangla/English language detection, and routes: `GET /api/v1/ai/fleet/status`, `GET/POST/DELETE /api/v1/ai/chat/sessions`, `GET/POST /api/v1/ai/chat/sessions/:id/messages`, and `POST /api/v1/ai/chat/messages/:id/feedback` (migration `20261120_ai_mentor_chat.sql`).
- **Printable OMR Practice Packs Backend (`prep404-exam-service/src/routes/printable_omr.routes.ts`, routed via `/api/v1/omr-packs` in `prep404-gateway`)**:
  - Short-code OMR pack generation (`POST /api/v1/omr-packs/generate`), history (`GET /api/v1/omr-packs/my-history`), pack lookup (`GET /api/v1/omr-packs/:code`), and QR-scanned OMR grading (`POST /api/v1/omr-packs/:code/attempts`, migration `20261120_printable_omr_packs.sql`).
- **Academic Management & Admin Updates (`prep404-cms-service`, `prep404-admin`)**:
  - Updated `academic_management.routes.ts`, `university-academics-tab.tsx`, and `api-client.ts`, plus `fix_university_data.js` and `create_academic_batches_table.js` in `prep404-infra/db/`.
- **Clean Workspace & Archive Organization (`INDEX.md`, `README.md`, `archive/`, `question_pipeline/`)**:
  - **Root**: Active Flutter app (`lib/`, `android/`, `web/`, `assets/`, `shaders/`, `test/`), `microservices/` (11 polyrepo services), `question_pipeline/` (dedicated question bank & exam structure pipeline), and supporting pillars (`datasets_for_ai/`, `BookScans/`, `docs/`, `Brand Identity/`, `remote_ai_service/`, `tools/`, `supabase/`, `pitch_video/`).
  - **`archive/`**: Frozen legacy monolith (`archive/legacy_monorepo/`), older mobile prototypes (`archive/legacy_mobile_copies/`), and historical scratch/user inputs (`archive/workspace_misc/`) documented in `archive/ARCHIVE_README.md`.

---

## **Dedicated Question Pipeline & 8-University Admission Question Structures (`question_pipeline/`)**

- **Dedicated Pipeline Folder (`question_pipeline/`)**:
  - **`question_pipeline/README.md`**: Full architecture flow, 8-university admission structure reference tables, 14-collection JSON dataset inventory, and CLI runbook.
  - **`question_pipeline/config/university_exam_structures.json`**: Machine-readable specification of all **8 Target Private Universities (`AIUB`, `AUST`, `BRACU`, `EWU`, `IUB`, `NSU`, `UAP`, `UIU`)**, their faculty tracks, official section breakdowns, question counts, durations, marks, and active DB snapshot slugs.
  - **`question_pipeline/scripts/`**:
    - `01_ingest_and_categorize.js`: Universal recursive JSON parser across all **2,060 JSON datasets** in `datasets_for_ai/extracted_parsed_data/`, repairing legacy garbled stems (`ON CONFLICT (id) DO UPDATE`) and classifying questions across **7 academic subjects and 26 topics**.
    - `02_deduplicate_questions.js`: Union-Find zero-duplicate canonicalizer clustering exact stem duplicates and bilingual `stem_bn\nstem_en` overlaps, merging richest explanations and university tags, and remapping all 8 referencing foreign-key tables.
    - `03_rebuild_exam_snapshots.js`: Purges stale snapshots, standardizes active exam titles and URL slugs, and rebuilds all **`356` `public.exam_snapshots`** (`19` Past Exams `uni_exam`, `58` Official Model Tests `model_test`, `279` Section & Topic Drills `section_exam`).
    - `04_audit_question_bank.js`: Non-destructive live database health and university structure auditor generating `question_pipeline/reports/latest_audit_report.json`.
    - `run_full_pipeline.js`: Single-command end-to-end orchestrator (`01 -> 02 -> 03 -> 04`).
- **Verified Zero-Duplicate Canonical Question Bank (`public.questions`)**:
  - **Total Canonical Questions**: **`29,545`**
  - **Active Drillable MCQs (`is_active = true`)**: **`27,576`** (**`27,576` distinct normalized stems — `0` duplicates, `0` broken option sets**)
  - **Isolated Non-MCQ Written & Drawing Prompts (`is_active = false`)**: **`1,969`**
  - **8-University Coverage**:
    - **`AIUB`**: `4` Official Model Tests, `8` Section Drills, `189` unique tagged MCQs (`FST & FE` 50Q, `BBA & CIS` 50Q, `FASS` 45Q).
    - **`AUST`**: `2` Past Exams (`Fall 2022` 56Q, `Spring 2023` 19Q), `1` Official Model Test (`53Q`), `4` Section Drills, `127` unique tagged MCQs.
    - **`BRACU`**: `9` Past Exams (`Fall 2023`..`Summer 2025`), `41` Official Model Tests (`Model Test 01`..`40` + `CSE & Architecture Grand Model Test`), `190` Section Drills (`Sections A, C, D, E`), `2,267` unique tagged MCQs.
    - **`EWU`**: `2` Past Exams (`Summer 2025 FSE` 114Q, `FBS` 90Q), `2` Official Model Tests (`FSE` 115Q, `FBS` 79Q), `15` Section Drills, `719` unique tagged MCQs.
    - **`IUB`**: `1` Past Exam (`Summer 2025 Slot 2` 175Q), `2` Official Model Tests (`Full Model Test` 243Q, `SETS Engineering` 40Q), `17` Section Drills, `773` unique tagged MCQs.
    - **`NSU`**: `5` Past Exams (`Fall 2023`, `Spring 2024`, `Summer 2024`, `Spring 2025`, `Summer 2025`), `2` Official Model Tests (`SBE` 48Q, `SEPS` 48Q), `10` Section Drills, `573` unique tagged MCQs.
    - **`UAP`**: `4` Official Model Tests (`CSE` 40Q, `BBA` 36Q, `Law` 40Q, `Pharmacy` 25Q), `8` Section Drills, `153` unique tagged MCQs.
    - **`UIU`**: `2` Official Model Tests (`Engineering` 64Q, `Pharmacy` 15Q), `3` Section Drills, `79` unique tagged MCQs.

---

## **Production Deployment Hardening & AI Fleet Alignment (2026-11-26)**

- **Nginx Gateway (`prep404-gateway`)**: Parameterized `/admin` redirect via `${ADMIN_URL}` (`envsubst` template in `Dockerfile` and `nginx.conf`, defaulting to `http://localhost:3001` locally and configurable in production).
- **Admin Docker Build Args (`prep404-admin/Dockerfile`)**: Added `NEXT_PUBLIC_API_URL`, `NEXT_PUBLIC_SUPABASE_URL`, and `NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY` `ARG`/`ENV` declarations so Docker builds bake production public endpoints into the client bundle.
- **FCM Env Credential Support (`prep404-analytics-notify-service/src/services/notification.service.ts`)**: `initFirebase()` now accepts `FIREBASE_SERVICE_ACCOUNT_JSON` (raw or base64-encoded JSON) in addition to `FIREBASE_SERVICE_ACCOUNT_PATH` / `service-account.json`.
- **Production Billing Sandbox Guard (`prep404-billing-service/src/routes/billing.routes.ts`)**: In `NODE_ENV=production`, `checkoutMode: 'sandbox'` no longer auto-activates paid plans (`price_bdt > 0`) unless `ALLOW_SANDBOX_BILLING=true` is explicitly set; otherwise paid checkouts default to `manual_trxid` (`pending`) until webhook/staff verification.
- **Active Lab PC Fleet Alignment (`20261126_ai_fleet_active_labpcs.sql`)**: Keeps `labpc26` (`priority = 100`) and active Cloudflare Tunnel nodes (`labpc1`, `labpc2`, `labpc10`, `labpc11`, `labpc21`–`labpc25`, `labpc26`, `labpc27`, `labpc28`, `labpc30`, `labpc31`) enabled while disabling unprovisioned `labpc*` entries.
- **Production Compose & CI (Historical v1 Milestone — Superseded by Self-Hosted AWS Lightsail PostgreSQL 18 in `rxxeron/prep404-backend`)**: Previously used legacy Compose `.env.prod.example`; current production runs **self-hosted PostgreSQL 18**, Redis 8, nginx, Caddy, and all 8 Core v2 services on AWS Lightsail (**Supabase `DATABASE_URL` is strictly prohibited**).
- **Manual Payment Web Checkout & Staff Verification (`20261126_manual_payment_verification.sql`)**:
  - **Standalone Subdomain Checkout Portal (`microservices/prep404-pay/`, e.g. `https://pay.prep404.app`)**: Independent static-export Next.js portal outside `prep404-landing` and the Flutter app where students sign in with their Supabase account, switch between branded **bKash** and **Nagad** checkout cards with official numbers and exact steps (`manual_payment_accounts`), submit sender mobile + TrxID (`POST /api/v1/billing/checkout` with duplicate-TrxID guard), and tap `com.rxxxeron.prep404://billing-return` to return to the app.
  - **Flutter Redirect & Lifecycle Auto-Refresh (`AppConfig.payBaseUrl`, `UpgradeScreen`, `SubscriptionScreen`, `AndroidManifest.xml`, `app_router.dart`)**: `UpgradeScreen` redirects to `${PAY_BASE_URL}/?plan=...` in the external browser and both screens auto-refresh `fetchMySubscription()` when returning to the foreground or deep-linking to `billing-return`.
  - **Admin Verification Studio (`prep404-admin` `/billing` & `prep404-billing-service`)**: Added `BillingVerificationTab` and staff endpoints (`GET /api/v1/management/billing/transactions`, `POST .../verify`, `POST .../reject`, `GET/PUT /api/v1/management/billing/settings`) with immutable `staff_audit_logs` entries.






---

## **Student App Layout: Live Design + Redesign Fusion (2026-12-22)**

The default signed-in layout (`RedesignAppShell`) combines the original home page with the redesign's core journey.
- **Navigation**: six phone tabs, `Home`, `Practice`, `Plan`, `Universities`, `Live` (orange icon, filled only when open) and `History`. Review and Progress open from blocks on Home, Rankings from Practice ("More ways") and Progress; the sidebar (desktop, 900px and wider) lists them all. "Ask Bhaiya" stays one tap away.
  - **Desktop sidebar height**: only the links scroll. Ask Bhaiya, the theme switch, the bell and the profile stay at the bottom, always in view. Below 520 px of height the whole sidebar scrolls.
- **Blocks**: `RedesignBlock` tiles in a `RedesignBlockGrid` (two columns on a phone, up to four on wide screens, one when large text needs the width) replace list rows on Home, the question pattern, Practice and the plan. Topic tiles are coloured by mastery: green strong or mastered, amber learning, red weak, plain when new.
- **Universities**: the question bank page, with every university as a block and the subject and model test filters.
- **Starting test** (`/start-test`, `features/redesign/presentation/screens/start_test_screen.dart`): opens right after onboarding and from the Plan. One exam of the learner's universities, about 15 minutes, one question at a time; each subject starts with medium questions and gets harder or easier. No negative marking, no rank. Ends with a level per subject and the weak topics. Exams, length and levels come from the server (`GET /api/v2/start-test/options`, settings `learning.start_test` and `learning.plan`).
- **Adaptive plan**: shows milestones from `GET /api/v2/me/plan`, ordered by weakness times the marks a topic carries, each with a reason written by the server in English and Bangla. The order changes after every graded test. Without a plan it offers the starting test. A starting test that was paused half way is shown as "8 of 16 done", with a button to go on. Questions left blank after the last answered one were never reached and do not count against a learner; blanks before it do.
- **Milestone checks** (`features/redesign/presentation/screens/milestone_check_screen.dart`, `widgets/plan_stages.dart`): once staff approved the milestones of an exam, the Plan shows each one with its state (building up, ready, done, needs a review), what is still open, and the check it is at: check, skip ahead, recheck or bring it back. A check is timed, handed in as a whole or when the time is over, and shows right/asked per topic but never the answers.
- **Practice**: opens on every subject of the question bank as a block (chapters, topics, answered so far). A subject opens its papers, chapters and topics with a search; back leads to the subjects. *Mix your own set* picks topics from several subjects. Universities > Subject-wise shows the same subjects, and each opens the same chapters on its own page (`/question-bank/chapters?subject=physics`).
  - **Your exam** (`ExamChoice`, `AdmissionExamRepository`): a learner with target programs chooses the admission test, not the program: programs that share a test are one choice (`GET /api/v2/catalog/admission-exams?programs=…`). Practice then shows only that test's subjects, and *How the exam works* gives its sections, time, marks, rules and source. Figures nobody published are left out, open points are listed, and a program without a test is named. The choice and the last known rules are kept on the device; when the server has no rules, every subject is shown as before.
  - **Why you get it wrong** (`MistakeCauses`, `MistakeCheckRepository`, `/api/v2/ai/mistake-checks`): when a topic has three open wrong answers, the server gives them to the AI model with the options the learner chose. It names one cause, and that has to pass a test: from the reason alone, without the learner's choices, the model must work out which wrong options such a learner picks. The cause is shown only when that leads to at least two of the options really chosen. The card stands in Review and on the page after a practice: the AI is reading; what it found, with new questions to fix it; how many are fixed; or fixed. "This is not my problem" takes it away. When the AI finds no clear cause nothing is claimed. The **AI** tag (`AiTag`) says what the model did and stands only where it did the work.
  - **Real exam** (`RealExamScreen`, `RealExamRepository`, `/api/v2/mocks`): a full mock of the chosen test at any time: its sections, number of questions, marks and time, from questions the learner has not seen. The clock is the server's and goes on when the learner leaves; answers are saved after each tap and kept there, so the exam can be opened again. Where a test gives each section its own time (NSU), only the open section is shown and a closed one stays closed. No answers, hints or translation before it is handed in. Writing and drawing give a task to do on paper and get no marks. The result shows marks by section, then every answer with its explanation; mistakes go to Review. Numbers the university does not publish are said to be ours.
- **Adaptive plan** (`AdaptivePlanScreen`, `buildAdaptivePlan`): countdown to the nearest officially published exam date of the learner's targets (it says so when none is published), today's goal, and today's steps: due reviews, the server's next step, up to two weak topics and one new topic, with subjects of the target exams first. Below are the targets with their dates and the topic map. Data: `/api/v2/me/today`, `/api/v2/me/practice-map`, `/api/v2/curriculum/tree`. `/roadmap` leads here too; the classic layout keeps the old roadmap.
- **Home**: streak pill, logo, theme, notifications and profile initial; greeting by name; target university cards; next step with the daily goal; blocks for due reviews, Practice, Universities and Progress; exam countdown; today's test with its countdown; question pattern; 1v1 battle. If the next step cannot load, only its card offers a retry.
- **Shared content**: `DashboardHomeSections` draws the live content in both layouts, so server-controlled banners and section switches (`dashboardLayout`) apply to both.
- **Colours**: the redesign's page, card, border and text neutrals match `AppColors` in light and dark, so older and newer screens look the same.
- **Live data**: Today, Practice, Review and Progress read `/api/v2` and refresh after a session, review or goal change, and when the app returns after five minutes. Rated review cards update the other pages when the learner leaves the pile; pulling down on Practice or the plan also reloads the topic list. Exam countdowns use Bangladesh dates.
- **Way back**: the public config key `app.student_layout` = `classic` brings back the previous six-tab layout (`AppShell`) without a release. Start-up waits up to three seconds for this setting; if it arrives later it applies the next time the app opens.
- **Not yet available**: a forecast of upcoming reviews (needs backend data); the weekly chart counts questions, not minutes.

## **Figma Redesign — Phase 1 Core Journey & v2 Alignment (2026-12-12)**

- **Figma File Alignment (`XA28wf5fipJ8JyAtZnsteY`, page `Redesign — Claude`)**:
  - Updated `P09 Checkout`, `P10 Send money`, and `U02 Delete account` copy to match `prep404-core-v2` backend contracts (SSLCommerz online checkout + SMS auto-matched manual bKash/Nagad Send Money with 6–30 char TrxID validation + immediate deletion scheduling on `DELETE /api/v2/me`).
- **Design Tokens & Core Components (`lib/core/theme/redesign_tokens.dart`, `lib/core/widgets/redesign_components.dart`)**:
  - **Tokens**: Exact Figma palette (`#FF7A36` Primary Orange, **`#2A1424` Plum on Orange 6.6:1 button text**, `#542747` Plum Hero, `#0F766E` / `#EFFCF9` Teal Review, warm neutrals `#F7F5F2` / `#EFECE8` / `#E2DED8`), `Plus Jakarta Sans` + `DM Sans` + `Hind Siliguri` typography, radii (`12`, `20`, `999`), and `Redesign/Raised` shadow.
  - **Components**: `RedesignButton` (52px height, haptic tick, idempotent loading lock), `RedesignBanner` (`success`, `warning`, `offline`), `RedesignProgressBar` (`primary`, `review`, `brand`), `RedesignBottomNav` (4 tabs: **Today**, **Practice**, **Review**, **Progress**), and `RedesignAppBar`.
- **Core v2 Repository & Resilient PUT (`lib/core/repositories/v2_redesign_repository.dart`, `lib/core/network/resilient_api_client.dart`)**:
  - Added `ResilientApiClient.putWithFallback()` and `V2RedesignRepository` wired to `/api/v2/me/today`, `/api/v2/me/goal`, `/api/v2/me/review/due`, `/api/v2/me/review/:questionId`, and `/api/v2/me/progress` with offline cache fallback.
- **Redesigned Screens & 4-Tab Shell (`lib/features/redesign/presentation/screens/`, routes retired in `#52`)**:
  - **`RedesignAppShell`**: 4-tab navigation (`Today`, `Practice`, `Review`, `Progress`) + floating **Bhaiya FAB** (`#542747`) + `Goal` quick-picker modal (`R02`/`A05`).
  - **`TodayScreen` (`R03` / `A06` / `A07`)**: Official `Prep404Logo` header, offline banner, animated `PrepRive` streak flame pill, Plum Hero `YOUR NEXT STEP` card, `Today’s goal` progress card, and soft-teal `Review due` card.
  - **`ReviewScreen` (`R06` / `L08`)**: FSRS plain-language rating cards (`Forgot`, `Hard`, `Got it`, `Easy` with `nextInDays` previews) + `PrepRive` caught-up empty state.
  - **`ProgressScreen` (`R07` / `L10`)**: Learner stats first (streak, accuracy, answered, XP), followed by Weekly League card and `Profile & settings` entry.

- **Figma Redesign — Phase 2 (Welcome, Practice Feedback, Session Result, Paywall/Coupons/Checkout)**:
  - **`RedesignOptionTile`** (`lib/core/widgets/redesign_components.dart`): 56px min-height option tile with color + icon states (`normal`, `selected`, `correct`, `wrong`, `disabled`) and idempotent lock after answer check.
  - **`RedesignWelcomeScreen` (`R01`, `/redesign/welcome`)**: Official `Prep404Logo`, value-first headline, interactive BUET sample question preview, and guest-first `"Try 3 questions free"` CTA.
  - **`PracticeFeedbackScreen` & `SessionResultScreen` (`R04`/`L02–L04`, `R05`)**: Instant idempotent answer check with explanation banner, followed by `SessionResultScreen` (Sunshine `#FFD166` goal banner, `Accuracy`/`Time`/`To fix` stat cards, missed topics list, `PrepRive` trophy, and teal `"Fix N mistakes"` review button).
  - **`RedesignPaywallScreen`, `CouponBottomSheet`, & `RedesignCheckoutScreen` (`P02–P10`, `/redesign/paywall`)**: Plan selection (`Pro Season`, `Pro Monthly`), coupon sheet (`POST /api/v2/billing/coupons/check` supporting empty/checking/not found/expired/wrong plan/applied), and checkout (`POST /api/v2/billing/checkout` + `POST /api/v2/billing/payments/:id/manual`) with SSLCommerz & SMS auto-matched bKash/Nagad 6–30 char TrxID validation.
- **Figma Redesign — Phase 3 (Payment Status, Billing & History, Phone OTP/Reminder, Delete Account & Error Recovery)**:
  - **Core v2 Billing & Deletion APIs (`lib/core/network/resilient_api_client.dart`, `lib/core/repositories/v2_redesign_repository.dart`)**: Added `deleteWithFallback()`, `fetchBillingSummary()` (`GET /api/v2/billing/me`), `cancelSubscription()` (`POST /api/v2/billing/cancel`), and `deleteAccount()` (`DELETE /api/v2/me`).
  - **`RedesignPaymentStatusScreen` & `RedesignBillingHistoryScreen` (`P11–P14`, `/redesign/payment-status`, `/redesign/billing`)**: Confirming (`PrepRive` loading + TrxID reference), Pro Season Active (`PrepRive` celebration + unlocked perks), Payment Failed recovery, and Billing & History with plan card, receipt status badges, and cancel confirmation dialog.
  - **`RedesignPhoneOtpScreen` & `RedesignStudyReminderScreen` (`A02`, `A05`, `U03`, `/redesign/phone-otp`, `/redesign/reminder`)**: `+880` phone + 6-digit SMS OTP flow, daily target minutes & reminder time setup wired to `PUT /api/v2/me/goal`, and friendly notification permission pre-prompt (`U03`).
  - **`RedesignDeleteAccountScreen` & `RedesignLoadErrorView` (`U02`, `U04`, `/redesign/delete-account`)**: Immediate deletion scheduling notice matching `DELETE /api/v2/me` with `DELETE` confirmation guard, plus reusable offline-safe load error retry view.
- **Figma Redesign — Phase 4 (Practice Topics, Ask Bhaiya, Profile & Settings Shell Integration)**:
  - **`RedesignPracticeTopicsScreen` (`L01`, Practice tab in `RedesignAppShell`)**: Subject filter chips (`All`, `Physics`, `Math`, `Chemistry`, `English`), mastery progress bars, due-mistake badges, and 10-question drill launcher.
  - **`AskBhaiyaRedesignScreen` (`L09`, `/redesign/bhaiya`, Bhaiya FAB in `RedesignAppShell`)**: Official `Prep404Logo`, Socratic step-by-step tutor chat, and quick exam-shortcut prompts.
  - **`RedesignProfileSettingsScreen` (`U01`, `/redesign/profile`, Progress → Profile)**: Connects study reminders, Pro Season paywall, billing history, analytics/AI privacy switches, and immediate account deletion.
- **Figma Redesign — Phase 5 (Live Exam Sheet/Submit/Result & Full Weekly League)**:
  - **`RedesignLiveExamScreen` (`L05–L07`, `/redesign/live-exam`)**: Countdown timer pill, question navigator strip with answered/flagged indicators, `RedesignOptionTile` answers, submit confirmation sheet (`L06`), and plum hero result screen (`L07`) with `PrepRive` celebration, rank, and subject breakdown bars.
  - **`RedesignWeeklyLeagueScreen` (`L10`, `/redesign/league`)**: League tier header, promotion cutoff indicator, ranked learner rows highlighting the current learner, and privacy-first optional note.
- **Active Navigation (`AppRoutes`, updated in `#52`)**:
  - **Main 6-Tab Shell Only**: Authenticated, onboarded learners land in the full **6-tab `AppShell`** (`/dashboard/home`, `/dashboard/plan`, `/dashboard/bank`, `/dashboard/live`, `/dashboard/history`, `/dashboard/ranks`) across Mobile and PC Web. The `USE_REDESIGN_SHELL` flag and all `/redesign/*` routes have been removed (`rxxeron/prep404#52`), with any legacy `/redesign*` URL redirecting straight to `/dashboard`.
  - **Live Backend Wiring (`V2RedesignRepository`)**: Uses `/api/v2/*` endpoints (`POST /api/v2/ai/conversations` → `/messages`, `GET /api/v2/me/practice-map` reading `nodes`, `GET /api/v2/me/review/due` hydrated via `GET /api/v2/questions/review-cards`, `GET /api/v2/me/league` reading `league.standings`, and `POST /api/v2/attempts/:id/submit`).
- **Live App Parity & Stabilization (Dec 2026)**:
  - **Startup & Auth Unity**: Removed duplicate `ProviderScope` in `lib/main.dart`, initialized `CacheService` and `SupabaseService` before `runApp` (with auth state listener in `_Prep404AppBody`), and updated `profile_settings_screen.dart` social linking to use `Uri.base.origin` on Web.
  - **API v2 Route & Payload Fixes (`ApiClient`, `ExamRepository`, `PrintableOmrRepository`, `BattleController`, `BillingRepository`)**: Migrated `/user/analytics-consent` → `/me/analytics-consent`, `/user/analytics-events/app-open` → `/me/events/app-open`, `DELETE /user/account` → `DELETE /me`, `/user/question-reports` → `/me/question-reports` & `POST /question-reports`, `/practice/attempts` → `/practice/sessions` (`PUT .../items/1` + `POST .../submit`), `/ai/response-reports` → `/ai/messages/:id/report`, `/battle/university-programs` → `/battle/formats`, removed stale v1 `data['success'] == true` gates across `exams/feed`, `omr-packs`, `battle/history`, `admission_plan_service`, and `me/progress` streak parsing, and normalized manual checkout payloads (`provider: 'manual'`, `wallet`, `phone`).
  - **Mobile ↔ PC Parity & CI**: Added `AppConfig.appClientHeader` (`prep404-web-app` vs `prep404-mobile-app`), platform-aware desktop sidebar subtitles in `AppShell` and `RedesignAppShell`, and added `.github/workflows/android-build.yml` for release APK CI builds matching `web-deploy.yml`.


---

## **Prep404 v2 API Parity & Automated Deploy Pipelines (Dec 2026)**

- **Core v2 Public Catalog Parity (`microservices/prep404-core-v2/services/content/src/catalog.ts`)**:
  - Added `GET /api/v2/catalog/blueprints` (public active exam patterns with sections), `GET /api/v2/catalog/batches` (active HSC/admission batches), and `GET /api/v2/catalog/locations` (Bangladesh 8 divisions & 64 districts, filterable by `?division=`).
  - Covered by PGlite e2e test `microservices/prep404-core-v2/test/e2e-catalog-parity.test.ts`.
- **Flutter App v2 API Migration (`lib/`)**:
  - Updated `AppConfig` (`lib/core/config/app_config.dart`) defaults to `https://prep404.app`, `https://pay.prep404.app`, `https://api.prep404.app` (release) / `:4140` (local v2 gateway), `/api/v2`, and `/ws/v2/battle`.
  - Migrated `HumanMentorRepository`, `PrintableOmrRepository`, `StudyCirclesRepository`, `BillingRepository`, `AiMentorRepository`, `AppBootstrapRepository`, `V2RedesignRepository`, `ExamRepository`, `ApiClient`, `SupabaseService`, and `UniversityRoadmapService` from `/api/v1` to `/api/v2`.
- **Automated CI/CD Deploy Pipelines**:
  - Added Cloudflare Workers deploy workflows (`cloudflare/wrangler-action@v3`) across `prep404-admin`, `prep404-pay`, and `prep404-landing`.
  - Added `.github/workflows/core-v2-deploy.yml` for automated `tsc`, PGlite e2e tests, nginx gateway validation, and AWS Lightsail deployment on `main`.
- **Flutter Web Student Portal (`https://app.prep404.app`)**:
  - Deployed via Cloudflare Workers Static Assets ([`wrangler.jsonc`](wrangler.jsonc), `not_found_handling: "single-page-application"`, custom domain `app.prep404.app`) and automated in `.github/workflows/web-deploy.yml`.
  - Updated `AppConfig` (`lib/core/config/app_config.dart`) and `AnalyticsService` (`lib/core/services/analytics_service.dart`) so compile-time `--dart-define` values take precedence over bundled `.env` assets, and release builds ignore local emulator/legacy `.env` hosts (`10.0.2.2`, `127.0.0.1`, `localhost`, `/api/v1`, `.prep404.com`).
  - Updated `SupabaseService` (`lib/core/services/supabase_service.dart`) to pass `Uri.base.origin` for OAuth `redirectTo` on `kIsWeb`, coalesce concurrent `initialize()` / `ensureInitialized()` calls safely before Auth SDK requests, normalize v2 Postgres `/api/v2/catalog/locations` division/district payloads alongside [institution_repository.dart](lib/core/repositories/institution_repository.dart) and [academic_info_step.dart](lib/features/onboarding/presentation/widgets/academic_info_step.dart), and updated `loadDotEnvSafely()` (`lib/main.dart`) so an empty or absent `.env` stub in Web/CI builds never aborts `SupabaseService().initialize()`.
  - Added adaptive Desktop/Web responsive layout (`LayoutBuilder`, breakpoint `900px` in shells/auth/onboarding & `680px` multi-column grids inside tabs) across `AuthScreen`, `OnboardingFlowScreen`, `RedesignAppShell`, `AppShell`, `TodayScreen`, `RedesignPracticeTopicsScreen`, and `ProgressScreen` (Deep Plum `#2E1426` editorial split-panel & left navigation/step sidebars + Bento multi-column desktop workspace, while keeping native Android/iOS and mobile PWA `< 900px` identical to the mobile app), `Prep404Logo(onDark: ...)` light-text wordmark support, GoRouter `errorBuilder` 404 recovery screen (`lib/core/routing/app_router.dart`), and allowed `x-prep404-app-client` / `x-idempotency-key` in v2 gateway CORS headers (`microservices/prep404-core-v2/deploy/gateway.nginx.conf`).
  - Pointed `prep404-landing` (`APP_URL` / `"Start free"`) at `https://app.prep404.app`.
- **Separated Staff & Mentor Portals (`staff.prep404.app` & `mentor.prep404.app`)**:
  - `prep404-staff` (`rxxeron/prep404-staff`) provides dedicated Teacher classroom/assignment management and Question Setter authoring with official Prep404 branding (`prep404_square_logo_cream.png` & `prep404_horizontal_transparent.png`), decoupled from full admin controls.
  - `prep404-mentor` (`rxxeron/prep404-mentor`) provides the dedicated Mentor doubt inbox and live learner session workflow with official Prep404 branding.
- **Complete Profiles, Mentor Identity & Reconnect (`prep404-backend#46`, `prep404-mentor#7`, `lib/features/profile/`, `lib/features/human_mentor/`)**:
  - **Profile (`GET/PUT /api/v2/me/details`, `PUT /api/v2/me/avatar`, `0028_full_profiles.sql`)**: Picture, name, university, subjects, student ID, mobile, WhatsApp, email, date of birth and address. In the student app: Profile > My profile (`MyProfileScreen`). The picture is cropped to a 320 px square JPEG on the device before upload (150 KB limit).
  - **Staff and admin sites (`prep404-staff#12`, `prep404-admin#31`)**: Every staff member has **Your profile**, opened from the account card in the sidebar or the phone menu (`/profile` on admin), even with no modules granted. It is not a permission module and never counts as a granted section. Only edited fields are sent, fields are locked while saving, and the form belongs to the signed-in account. An approved teacher's name and institution are also saved to their teacher record.
  - **Privacy**: Learners see only a mentor's name, picture and university. Contact details, date of birth, student ID and address are encrypted at rest and shown only to their owner.
  - **Mentor identity**: The session list and thread show the mentor's picture, name and university, with an initial when there is no picture.
  - **Reconnect (`POST /api/v2/mentor/requests/:id/reconnect`)**: A learner can write in an ended session at any time to reopen it with the same mentor, or with any mentor if that one is no longer available. The normal limit on open sessions still applies.
- **Granular Staff Module Permissions & Extended Staff Portal (`rxxeron/prep404-backend`, `rxxeron/prep404-admin`, `rxxeron/prep404-staff`)**:
  - **Database & Auth (`0014_staff_permissions_and_blueprints.sql`)**: Added `identity.staff_members.permissions text[]`, Redis `staff:<id>` permission snapshot syncing, `requirePermission()` authorization guards, and `GET /api/v2/staff/me` plus enriched `content.admission_cycles` (`semester`, `requirements`, `question_types`), `content.blueprints` (`description`, `semester`, `requirements`, `question_types`), and `content.exams.curated_topic_ids`.
  - **Admin Permission Matrix (`admin.prep404.app`)**: `StaffDirectory` includes `PermissionPicker` checkbox overrides (`questions`, `blueprints`, `exams`, `stats`, `classrooms`, `learners`, `support`, `billing`, `audit`, `staff_admin`) on staff creation and editing.
  - **Dynamic Staff Workspace (`staff.prep404.app`)**: Reads `/api/v2/staff/me` on sign-in and exposes only permitted tabs (`Classes & Assignments`, `Question Setter Studio`, `University Blueprints` for upcoming exam dates/semesters/requirements/question types, `Exam Scheduler & Topics` for topic-curated exam creation & publishing, `Batches, Plans & Cohorts`, and `Platform Stats`).
- **Batches, Plans, Cohorts (Registration Open/Deadline) & Benefit Grants (`0015_batches_plans_cohorts.sql`, `prep404-backend`, `prep404-admin`, `prep404-staff`, `prep404-pay`)**:
  - **Schema & Entitlements Engine (`billing`)**: Added `billing.batches`, `billing.cohorts` (`registration_opens_at`, `registration_closes_at`, `starts_at`, `ends_at`, `max_seats`, `batch_code`, `plan_code`, `features`, `allow_free_self_enroll`, `auto_grant_on_plan`), `billing.cohort_memberships`, and `billing.plans` registration window columns (`batch_code`, `registration_opens_at`, `registration_closes_at`, `benefit_notes`). `entitlements()` unions active subscriptions and active cohort memberships, emitting `EntitlementChanged` across services on self-registration, plan checkout, staff assignment, cancellation, or revocation.
  - **APIs & UI**: Added `/api/v2/billing/batches`, `/api/v2/billing/cohorts`, `/api/v2/billing/cohorts/:code/register`, staff management routes under `/api/v2/management/billing/*`, and `POST /api/v2/management/learners/resolve` in `identity`, surfaced via `CohortsPlansPanel` (`admin.prep404.app`), `CohortsPlansTab` (`staff.prep404.app`), and open cohort/deadline cards on `pay.prep404.app`.
  - **Deploy Separation**: `rxxeron/prep404-backend` owns AWS Lightsail deployments via `ci-deploy.yml`; legacy monorepo `core-v2-deploy.yml` in `rxxeron/prep404` is disabled so frontend/app PRs never overwrite Lightsail.
- **Onboarding, Institution Catalog & Registration Confirmation Parity (`0016_institutions_universities_profile_parity.sql`, `prep404-backend`, `lib/`)**:
  - **Backend Seeding & Search (`services/content/src/seed.ts`, `catalog.ts`)**: Seeds all 8 target private universities (`NSU`, `BRACU`, `EWU`, `AUST`, `AIUB`, `UIU`, `UAP`, `IUB`) with units, programs, and upcoming cycles, plus 40,243 BANBEIS Bangladeshi schools/colleges/madrasahs (`content.educational_institutions`) and 225 English Medium schools/colleges (`content.english_medium_institutions`); `GET /api/v2/catalog/institutions` filters `?medium=hsc|english`, `?isCollege`, `?board`, `?q`, and `?limit`, and `GET /api/v2/app/bootstrap` includes active `universities`.
  - **Profile & Onboarding Confirmation (`services/identity/src/app.ts`, `api_client.dart`, `onboarding_controller.dart`, `user_profile.dart`)**: `PUT /api/v2/me/profile` and `GET /api/v2/me` accept and restore full Flutter `UserProfile` payloads (`profile_data` & `target_selections`) with resilient BD/Bangla-digit/international E.164 phone normalization and `null`-safe optional field parsing, Step 2 validates malformed entered mobile numbers early, and `ApiClient.submitOnboarding()` rejects `4xx` validation/auth failures while surfacing field-specific error messages to `OnboardingFlowScreen`. `SupabaseService`/`AuthScreen`/`OtpVerificationCard` pass `emailRedirectTo`, detect existing unconfirmed accounts, and expose resend/confirmed-link continuation actions.
- **Strict Supabase Auth-Only & Self-Hosted AWS PostgreSQL 18 Mandate (PRD & Agent Governance)**:
  - **Enforced Boundary**: Across all PRDs, specs, and `.agents/rules/supabase_auth_only.md` + `AGENTS.md` + `CLAUDE.md` (in both `rxxeron/prep404` and `rxxeron/prep404-backend`), **Supabase is strictly restricted to Authentication only** (Google Sign-In, Email/Password signup & email verification, password reset, and JWT/JWKS claims).
  - **Zero Supabase PostgreSQL Usage**: All persistent data lives exclusively in Prep404's **self-hosted PostgreSQL 18 cluster on AWS Lightsail** (`rxxeron/prep404-backend`); `.from(...)`, `.rpc(...)`, `*.supabase.co` database URLs, and Supabase PostgREST/Storage/RLS DB dependencies are strictly forbidden.
- **Single Backend Source (`rxxeron/prep404-backend`)**:
  - **Removed stale copies & retired v1 API submodules**: Deleted `microservices/prep404-core-v2/`, `.github/workflows/core-v2-deploy.yml`, `supabase/migrations/`, and unlinked the 10 retired v1 backend/infra submodules (`prep404-*-service`, `prep404-gateway`, `prep404-infra`) plus their CI matrix jobs from `rxxeron/prep404` (only active web portal submodules `prep404-admin`, `prep404-landing`, and `prep404-pay` remain alongside the Flutter app; all live API services live strictly in `rxxeron/prep404-backend`).
  - **Manual bKash/Nagad payer number**: Manual checkout on `pay.prep404.app` sends the payer's number (`phone`); the Flutter `PaywallCheckoutScreen` does not yet (no screen opens it today), so a manual checkout from it would be refused with `phone_required`. A payment settles automatically only when the receiving wallet's forwarded SMS matches TrxID, wallet, amount and sender number (`prep404-backend` `0018_billing_payer_phone.sql`).
- **Live Contract Verification Harness & Dedicated AI/ML Harness (`rxxeron/prep404`, `rxxeron/prep404-ai`)**:
  - **Live API & Frontend Contract Harness (`tools/harness/verify_live_contracts.mjs`, `.github/workflows/live-contract-harness.yml`)**: Zero-dependency Node 24 verifier running on PRs and every 6 hours to validate `api.prep404.app` health, CORS across all 5 active web origins, 5 live web portals (`app`, `prep404.app`, `pay`, `admin`, `db`), 15 public v2 endpoint schemas, 21 auth-gated route checks, and static drift guards against legacy `/api/v1/` or Supabase Postgres calls in `lib/`.
  - **Dedicated AI/ML Repository (`rxxeron/prep404-ai`)**: Hosts Prep404's fine-tuned **Gemma-4 E4B** Multi-LoRA inference server on **Modal.com Serverless L4** (`min_containers=0`, memory snapshots, adapters `v4_verified`, `chembio_v4`, `bhaiya`), wrapped by a 5-stage harness: PII redaction (`harness/pii.py`), deterministic persona/subject router (`harness/router.py`), Socratic answer-leak & KaTeX verifier (`harness/verifier.py`), structured JSON telemetry with rolling `error_rate` / `failure_rate` / `handover_rate` (`harness/telemetry.py`, `GET /metrics`), Syllabus Knowledge Graph & Graph RAG (`harness/graph_rag.py`), and human mentor handover escalation (`harness/handover.py`).
    - **Grounded Tutor Turn (`harness/library.py`, `harness/tutor.py`, `rxxeron/prep404-ai#2`; merged, not deployed yet)**: Learner chats first look up the pasted question in a read-only library, decide what is asked (hint, solution, explanation, similar question or plan), fetch only what that needs, answer, then check the reply for answer leaks, wrong sums, language and agreement with the key. A failed check gets one repair, then a safe hint. Mentor and staff calls are unchanged.
    - **Tutor Library**: One SQLite file (FTS5 keyword search plus `sqlite-vec` vectors) read from the Modal volume next to the model. It is a read-only copy for retrieval; **all live app data stays in the self-hosted PostgreSQL 18**.
    - **Tutor Guardrails, Tracing & Deploy Gate**: The answer key is in the prompt only on hint and solution turns, learners cannot write the prompt's own markers, and a reply that recites the instructions is withheld. Each request logs its intent, question and textbook passages. **A deploy needs a passed run of `evals/cases.json` for the exact prompts being deployed** (`python -m harness.gate`).
    - **Saved Hints (`services/ai`)**: A checked reply to the hint button is given to the next learner on the same question without calling the model. Kept in the service's memory (2,000 hints, one day), never in Redis; typed messages are never shared.
  - **AI Blueprint Generation, 7-Day No-Repeat, Mistake Personalization, Cross-Check & Embedded Observability (`rxxeron/prep404-backend#18-#20`, `rxxeron/prep404-admin#14-#15`, `rxxeron/prep404-questionbank-mcp`, `lib/core/repositories/ai_mentor_repository.dart`)**:
    - **University Blueprint Generation & 7-Day No-Repeat (`0021_ai_generation_and_personalization.sql`)**: Official marking distributions by subject for 12 universities (`BUET`, `DU_KA`, `MEDICAL`, `GST`, `NSU`, `BRACU`, `EWU`, `AUST`, `AIUB`, `UIU`, `IUB`, `UAP`) with SHA-256 normalized stem hashing blocking repeats within 7 days (`GET /api/v2/ai/blueprints`, `POST /api/v2/management/ai/generate-blueprint-questions`).
    - **Mistake-Driven Personalization & Handover**: Learners record mistakes (`POST /api/v2/ai/mistakes/record`), generate personalized non-repeating drills combining Mistake Vault + Graph RAG prerequisites (`POST /api/v2/ai/personalized-exam`), and escalate AI chats to human mentors/support with 1 tap (`POST /api/v2/ai/conversations/:id/handover`); `AiMentorRepository` fixed to use v2 `persona` (`tutor`/`bhaiya_mentor`), `{'body': ...}` payloads, and JSON+SSE reply parsing.
    - **Blind QA Cross-Check, Mentor AI Co-Pilot & Embedded Grafana**: `POST /api/v2/management/ai/crosscheck-question` and `POST /api/v2/management/ai/mentor-assist` surfaced in Admin Studio (`AiStudioPanel`), alongside embedded Prometheus + Grafana dashboards served under `https://api.prep404.app/grafana/` directly inside Admin Studio's System Health tab, plus the dedicated read-only 3rd MCP server `rxxeron/prep404-questionbank-mcp` over the 272,164-chunk Contextual RAG index.
- **Back-Office Console Rebuild (All 5 Phases), Full-Codebase Security/Parity Audit & Main-Route Consolidation (`prep404-admin#21-#26`, `prep404-staff#5-#7`, `prep404-mentor#3`, `prep404-backend#30-#32`, `prep404-pay-receiver#1`, `prep404#51-#52`)**:
  - **Shared `console-ui` & Separation of Concerns**: Synced `src/components/console-ui/` across `admin.prep404.app`, `staff.prep404.app`, and `mentor.prep404.app` with Light/Dark theme toggle, 248px deep-plum desktop sidebar, mobile `<1024px` bottom bar + `More` drawer, and WCAG AA contrast / 44px touch targets.
  - **Admin Console (`admin.prep404.app`)**: Added Figma `A01` **"Needs a person now"** unified action queue (`NeedsPersonPanel`), dual-control second-approver finance verification (`approve`, `reject`, `link_sms`, and `withdraw`), receiver phone key reset, Coupons (`/management/coupons`), Teacher & Mentor Applications (`/management/educators`), App Settings & Community Circles (`/management/app-config`, `/management/community/circles`), `payer_phone` search/display, preserved custom permissions across Supabase token refreshes, and removed duplicated content-authoring sidebar items (linking directly to `staff.prep404.app`).
  - **Staff & Mentor Consoles (`staff.prep404.app`, `mentor.prep404.app`)**: Added Recurring Exam Schedules & 14-Day Calendar, AI Question Variants (`/management/ai/generate-variants`), **Model Tests & Past Papers** + **Shared Passages** (`0024_question_sets_and_passages.sql`, `/management/question-sets`, `/management/passages`), and Mentor mobile full-screen thread view with history search.
  - **Staff Confirmations**: Archiving a class, cancelling an assignment, making a new join code and removing a student's cohort benefits ask first. Saving a batch, plan or cohort whose code already exists asks before replacing it; plans show the old and new price. A new question needs four different options and an explanation.
  - **Backend Security, Observability & Validation (`prep404-backend`)**: Locked down `POST /api/v2/ai/mentor-assist` and `POST /api/v2/ai/personalized-exam` (guests blocked + daily `usage_daily` quota), resolved exam slugs & UUIDs on `POST /api/v2/exams/:examId/attempts` (fixing Sentry `PREP404-BACKEND-4`), added Prometheus text-format `GET /metrics` on Nginx gateway (`prep404_gateway_up 1`), raised `client_max_body_size 2m` on `/api/v2/management/notifications/`, validated 11 `:id` route params, and added `0025_mentor_requests_index.sql`.
  - **Flutter Student App (`rxxeron/prep404`) & Android Pay Receiver (`rxxeron/prep404-pay-receiver`)**: Fixed v2 API parity across `V2RedesignRepository.askBhaiya`, `ExamRepository` (`201`/`202` + `attemptId`/`items`), `BillingRepository` (v2 `entitlements` with expiry check + plan metadata + `{ confirm: true }` cancel), and `MistakeVaultScreen`; removed all `/redesign/*` routes & `USE_REDESIGN_SHELL` flag so everything runs on the main 6-tab `/dashboard` shell; removed third-party `i.pravatar.cc` placeholders from `BattleController`; tightened manual bKash TrxID validation in `PaymentSmsParser.kt` to 8–12 characters.
- **Portal-Based Access, Invitations & `/set-password` (`prep404-backend#47`, `prep404-admin`, `prep404-staff`, `prep404-mentor`)**:
  - **Admin Studio (`admin.prep404.app`)**: Replaced the password/username/name staff creation form in `StaffDirectory` with email + **PortalAccessPicker** (Admin, Staff, Mentor tabs + **Full admin** switch) and **Add or invite** (`POST /api/v2/management/staff`); displays **Invitation pending** status with **Send again** (`POST /api/v2/management/staff/:userId/invite`) and **Cancel** (`PUT /api/v2/management/staff/:userId`, `active: false`); pre-ticks legacy role tabs when editing `access: null` accounts; enforces `access.admin` across sidebar, direct routes, and authoring/scheduling/review action buttons; maps `already_staff`, `account_deleted`, and `not_waiting` error codes to plain language.
  - **Staff & Mentor Portals (`staff.prep404.app`, `mentor.prep404.app`)**: Removed self-serve **Create account** sign-up from `StaffLogin` and `MentorLogin`; replaced `TeacherApplication` and `MentorApplication` forms with an **Ask your admin for access** screen; strictly scopes visible tabs to `access.staff` / `access.mentor` (falling back to existing behaviour when `access` is `null`); added `ensureStaffAccessInSync` (`src/lib/access-sync.ts`) to `prep404-mentor`.
  - **Set Password Route (`/set-password` on all 3 portals)**: Accepts `#access_token`+`#refresh_token` (`setSession`), `?token_hash&type=invite|recovery` (`verifyOtp`), and `?code` (`exchangeCodeForSession`), handles expired/used links clearly, saves the new password via `updateUser`, clears URL tokens, and opens the portal.
- **HSC Subject → Paper → Chapter-Wise Hierarchy Across All Apps & Portals (`prep404#70-#72`, `prep404-backend#51`, `prep404-staff#15`, `prep404-admin#34`)**:
  - **Student App (`app.prep404.app`)**: `CurriculumTopic` preserves `chapterId`, `chapterName`, `chapterNameBn`, `paper`, and `chapterNumber` from `GET /api/v2/curriculum/tree`; `TopicBlocks` on the **Practice** tab organizes topics by **HSC Subject → Paper (`All Papers` / `1st Paper` / `2nd Paper`) → Collapsible Chapter Cards → Topic Blocks** with 1-tap **Practice chapter** and a **Custom Practice** builder (multi-select up to 20 topics/chapters across subjects + `10` / `20` / `30` / `50` question count selector wired to `PracticeRequest.mixed` / `POST /api/v2/practice/sessions`).
  - **Backend (`prep404-backend#51`)**: `GET /api/v2/management/coverage` now returns `subject_name`, `chapter_id`, `chapter_name`, and `paper` ordered by paper and chapter `sort_order`.
  - **Staff Portal (`staff.prep404.app`, `prep404-staff#15`)**: Upgraded **Question Setter Studio** (`Subject → HSC Paper → Chapter → Topic`), **Classes & Assignments** (cascading Paper/Chapter/Topic + **"Entire chapter"** option for Topic Drills), and **Exam Scheduler & Topics** (`All Papers / 1st Paper / 2nd Paper` filter + Chapter cards with select-all checkboxes).
  - **Admin Portal (`admin.prep404.app`, `prep404-admin#34`)**: Upgraded `fetchCurriculum()` to preserve `chapterId`, `chapterName`, and `paper`, added cascading `HSC Paper` and `Chapter` filters to **Question Builder**, labeled **Bulk Import** topics with `Paper · Chapter · Topic`, and surfaced `Subject · Paper · Chapter` in **Topic Coverage Gaps**.
- **Adding to the Curriculum & Guided Exams (Staff Portal)**:
  - **Subjects, Chapters & Topics (`curriculum` tab, module `questions`)**: the full list of subjects, their chapters by HSC paper and topics, with question counts. **Staff add a subject, chapter or topic and rename one; nothing is deleted.** The form warns about a name that is already there and suggests the next chapter number. `GET /api/v2/management/curriculum` reads without a cache; `POST` and `PUT /api/v2/management/curriculum/{subjects,chapters,topics}` write to the audit log. By role alone only `content_lead`, `admin` and `super_admin` may write. The server's learner list is at most about 10 minutes old; an app that is already open keeps its list until a screen refreshes it or the app is opened again.
  - **Guided Exam Builder (`exams` tab)**: five kinds of exam: **model test** (a university's pattern, or subjects of the staff's choice), **paper-wise**, **subject-wise**, **chapter-wise** and **topic-wise**. Title, page address, category, number of questions, their share per part and the time are suggested and can be changed. No negative mark is assumed: an empty field means the university's own rule, or none.
  - **Papers in Parts**: `POST /api/v2/management/exams` takes `parts` (`title`, `topicIds`, `count`; at most 60 parts and 300 questions) and `level` (`mixed`, `easy`, `medium`, `hard`). A topic can be in one part only. Each part becomes a section and is spread evenly over its topics. **Questions of another exam that is not over yet (drafts too), questions that need a reading text and misread ones are left out** (index `questions_drawable`, migration `0069`). `POST /api/v2/management/exams/check` says beforehand if the address is taken, another exam of the category is open at that time, or a part has too few questions.
  - **Bulk Import (Admin)**: CSV, TSV and JSON questions are read by `src/lib/bulk-import.ts`. Quoted cells may hold commas and line breaks. **A row with a missing or unknown answer, an empty or repeated option, or extra columns is refused with its line number; nothing is guessed.** The subject and topic must be chosen, and any edit clears the preview until it is parsed again.
  - **Delete Requests (Student App)**: `ResilientApiClient.withoutBody()` removes the JSON content type from requests without a body, which the server refuses with a `400`. Used by `DELETE /api/v2/me`, `/ai/conversations/:id` and `/me/review/:questionId`. A chat stays listed when the server did not delete it. Account deletion is **scheduled** (`202`): the app says so and signs the learner out.
  - **Student App Polish (`prep404#70`, `#73`)**: Wired v2 `/api/v2/me/insights` (`weakestTopics`/`strongestTopics`) into "Where you stand", added `**bold**` rendering & PUA OCR glyph normalization (`\uF0B0`→`°`, `±`, `×`, `÷`, `−`, `=`), removed stray `+15m` badge on ranked OMR exams, floated AI/Human Mentor SnackBars above the Send button, filtered `"Deleted learner"` & re-indexed ranks contiguously, made the mobile **Ask Bhaiya** FAB a compact icon-only button, added a compute-efficient **Batched 3-Hint Ask Bhaiya Drawer** (`BatchedHintSheet` — uses DB hints with 0 AI calls or generates 3 progressive Socratic hints in 1 cached AI call) during both Practice sessions and Live/Practice Exams, and made the Admin floating **AccessBar** collapsible to a compact `Aa` icon button by default.
  - **Student App Waits & Exam Times**: The model test catalog shows only what `/api/v2/exams/feed` sends, and exams not open yet show their Dhaka start time. A 1v1 search ends after 60 seconds, a hint request after 20. Leaving an exam says whether the answers are saved.
  - **Learner Search**: `GET /api/v2/management/learners` takes `q`, an exact email, phone or learner ID (anything else answers 400 `bad_query`), and `curriculum`. There is no search by name, on purpose. The audit log stores which kind of search was made, never the searched value.
  - **Blocking a Learner**: `POST /api/v2/management/learners/:userId/status` with `status` (`active` or `suspended`) and a `reason` of 5 to 500 characters; needs the `learners` permission and is written to the audit log as `learner.block` or `learner.unblock`. Every service then answers 403 `account_suspended` (`blockChecked`, Redis key `blocked:<userId>`, rebuilt from `identity.users` when identity starts). If Redis cannot be read, learners keep working and blocks are not enforced. Staff accounts answer 409 `is_staff`. A blocked learner sees a full-screen message in the app with "Check again" and "Sign Out".
  - **Phone Alerts**: `deploy/lightsail/watch.sh` checks containers, disk space and backup age every 5 minutes; `.github/workflows/uptime.yml` checks the public addresses from outside every 10 minutes. Each sends one Telegram message per outage and one when it ends. Both need `ALERT_TELEGRAM_BOT_TOKEN` and `ALERT_TELEGRAM_CHAT_ID` (server `.env` and repository secrets).
  - **Database Backups**: `backup.sh` runs at 03:15 UTC, reads the dump back before keeping it, and keeps 14 days on the server. With `BACKUP_S3_*` set it also copies the dump to a private S3-compatible bucket and checks the size. Supabase storage is never used.
  - **Security Headers**: The web apps send `nosniff`, frame denial, a referrer policy, a permissions policy and HSTS through their `_headers` files.
  - **My Classes (`my_classes_screen.dart`, `/profile/classes`)**: A learner joins a class with the teacher's 8-character code (`POST /api/v2/classes/join`) after agreeing that the teacher sees their name and class results, sees the work set there (`GET /api/v2/classes`), starts a class practice, and can leave (`POST /api/v2/classes/:id/leave`).
  - **Notification Switches (`GET/PUT /api/v2/me/notification-settings`, `0032_notification_settings.sql`)**: `practiceReminders`, `streakAlerts`, `circularAlerts`, `examScheduleAlerts`, `contentUpdates` and `weeklySummary` belong to the account; no row means all are on, and `isSet` says whether the learner ever chose. The daily practice reminder follows its switch. The server sends no automatic message for the other five yet.
  - **Result Notification**: `/attempts/<id>` opens `/exams/history?attempt=<id>`, which opens that attempt.
  - **Ask Bhaiya Scope**: Bhaiya answers questions in every subject as well as planning, stress and exam strategy. Requests made by the hint button are not listed in past chats. When there is no reply the app says so and never shows a made-up one.
  - **Audit History**: Question reviews and coupon create or switch-off are audited too. `GET /api/v2/management/audit-log` also returns `actor_name` and `actor_role`; the admin portal shows who did what in plain words, with date and time.
  - **Mentor Sessions**: `GET /api/v2/management/mentor/requests?mine=true` without a status returns every session the mentor still holds, answered ones included. Items carry `own`: a mentor cannot take their own question. `stats.my_active` counts claimed and answered sessions.
  - **Portal Look**: The staff and mentor portals have one light look on every device, and their phone bar shows icons.
  - **Loading States**: A page that is loading shows its outline (`PrepPageSkeleton`, `PrepInlineSkeleton`), not a spinner on an empty screen, and announces "Loading" to screen readers. A button shows its own progress and cannot be pressed twice. Longer steps say what is happening.
- **Access by Ticked Tab (Backend, Admin Panel)**:
  - **One rule**: for people whose tabs were chosen one by one, every staff action that changes something needs a tab with a button for it (`ACTION_TABS` in the backend's `packages/platform/src/access.ts`). It comes on top of the module check and can only narrow access. Reading goes by the module, except logs and the change history. A test fails when a new action has no tabs.
  - **Questions**: only the admin panel's **Review Queue** tab approves, and **nobody approves a question they wrote**, except a super admin (`403 own_question`).
  - **Roles**: the 8 stored roles are `super_admin`, `admin`, `content_lead`, `question_setter`, `reviewer`, `support`, `finance` and `analyst`. They count only for people without chosen tabs. The admin panel's Roles page shows this list; the planned 14-role list and the old names `setter`, `moderator` and `scheduler` are gone.
- **Reading and cloze questions** (`widgets/passage_box.dart`): when the server sends the text a question is about (`passage`), practice and review show it above the question; it can be folded away.
