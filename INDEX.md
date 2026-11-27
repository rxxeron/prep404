# Prep404 Workspace Directory Index

> **Master Directory & Architecture Map (`F:\01_Development_Projects\Prep404`)**  
> Organized around the **Active Flutter Mobile App (Root)**, **10 Polyrepo Microservices (`microservices/`)**, **Supporting Data/Docs**, and **Archived Legacy Structures (`archive/`)**.

---

## 1. Active Flutter Application (Workspace Root)

The root directory is the **live, up-to-date Flutter 3 mobile & web app** (`rxxeron/prep404`).

| Folder / File | Purpose | Quick Run |
| :--- | :--- | :--- |
| **`lib/`** | Dart source: Auth, Onboarding, Dashboard/AppShell, Dynamic Exam Arena, Printable OMR & QR Scanner, Bhaiya AI Mentor Chat, 1v1 Battle, Mistake Vault, Roadmap | `flutter pub get && flutter run` |
| **`android/`**, **`web/`** | Android & Web platform builds, Firebase Messaging (`web/firebase-messaging-sw.js`) | `flutter build apk` / `flutter run -d chrome` |
| **`assets/`**, **`shaders/`** | Brand assets, Lottie animations (`assets/animations/`), GLSL fragment shaders (`aurora_mesh.frag`, `liquid_fluid.frag`) | Loaded via `pubspec.yaml` |
| **`test/`** | Unit & widget test suite (`test/unit/`, `test/widget/`, `test/core/`) | `flutter test` |

---

## 2. Polyrepo Microservices (`microservices/`)

Each folder inside `microservices/` is an **independent Git repository** ready for polyrepo deployment and orchestrated together behind the Nginx API Gateway on port `4040`.

| Repository | Port | Responsibility |
| :--- | :---: | :--- |
| **`microservices/prep404-gateway`** | `4040` | Nginx reverse proxy with Gzip compression, proxy buffering, and unbuffered WebSocket upgrade (`/ws/battle`) |
| **`microservices/prep404-auth-service`** | `4041` | Staff auth, learner onboarding, profile, account deletion, private-uni catalog, support requests |
| **`microservices/prep404-exam-service`** | `4042` | Exam feed (`/api/v1/exam/feed`), daily tests, live/public exams, printable OMR packs (`/api/v1/omr-packs`), question bank, mistake vault, practice map, admission roadmap |
| **`microservices/prep404-battle-service`** | `4043` | Real-time 1v1 WebSocket duels (`/ws/battle`), atomic Redis matchmaking, battle moderation, live & national leaderboards |
| **`microservices/prep404-ai-service`** | `4044` | AI doubt solver, Bhaiya AI Mentor chat sessions (`/api/v1/ai/chat/*`), AI Fleet Balancer, response reports, variant generator |
| **`microservices/prep404-analytics-notify-service`** | `4045` | Learning analytics consent/events, streaks, FCM push notifications, telemetry ingestion |
| **`microservices/prep404-cms-service`** | `4046` | Admin CMS, question/exam/blueprint management, academic catalog, dynamic exam categories, recurring scheduler & calendar |
| **`microservices/prep404-admin`** | `3001` | Standalone Next.js 15 Admin & Faculty Management Studio |
| **`microservices/prep404-landing`** | `3000` | Standalone Next.js 15 Landing Website |
| **`microservices/prep404-infra`** | — | Master `docker-compose.yml`, PostgreSQL schemas & migrations (`db/`), and `push_all_repos.ps1` GitHub publisher |

---

## 3. Supporting Data, Docs & Infrastructure

| Folder | Purpose |
| :--- | :--- |
| **`datasets_for_ai/`** & **`BookScans/`** | Centralized AI datasets, extracted JSON question batches, and 3,500+ raw book scans (`BookScans` junction) |
| **`docs/`** | Architecture docs, QA audit & improvement plan, interactive pitch decks (`docs/pitch/`), UI references (`docs/ui_inspiration/`) |
| **`Brand Identity/`** | Official Prep404 design tokens, logos, mascots, and visual guidelines |
| **`remote_ai_service/`** | Remote GPU Ollama / AI inference service configuration |
| **`tools/`** | Scraping, ingestion, verification, and maintenance scripts |
| **`supabase/`** | Supabase SQL schema snapshots (`supabase/migrations/001_prep404_schema.sql`) |
| **`pitch_video/`** | Video production & demo pipeline assets |
| **`graphify-out/`** | AST code knowledge graph (`graph.json`, `graph.html`, `GRAPH_REPORT.md`) |

---

## 4. Archived Legacy Structures (`archive/`)

Superseded files preserved cleanly (zero deletions) — see [`archive/ARCHIVE_README.md`](archive/ARCHIVE_README.md) for details:

- **`archive/legacy_monorepo/`** — Frozen `server/`, `admin/`, `landing/`, `docker-compose.yml`, `start_all.*`, `stop_all.*` (superseded by `microservices/`).
- **`archive/legacy_mobile_copies/`** — Older duplicate `flutter/` folder, `react/` (Expo) prototype, and `react-native/` prototype (superseded by root `lib/`).
- **`archive/workspace_misc/`** — Historical `scratch/`, `_review-before-deleting/`, and `Prep404_User_Inputs/` archives.

---

## 5. Key Root Reference Files

- **[`prep404_features_and_specifications.md`](prep404_features_and_specifications.md)** — Living single source of truth for all app & backend specifications.
- **[`README.md`](README.md)** — Developer onboarding, local startup, configuration, and common workflows.
- **[`archive/ARCHIVE_README.md`](archive/ARCHIVE_README.md)** — Map of archived legacy folders to their active replacements.
