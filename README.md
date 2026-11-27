# Prep404 • Failure Not Found

Competitive admission preparation platform tailored for Bangladeshi university entrance aspirants (Engineering, Medical, DU / GST General, and Elite Private Universities).

---

## 1. Repository Layout

This workspace contains:
1. **Active Flutter Learner App** at the repository root (`lib/`, `android/`, `web/`, `assets/`, `shaders/`, `test/`, `pubspec.yaml`).
2. **10 Standalone Polyrepo Microservices** under `microservices/` (`prep404-gateway` on `:4040` routing across 6 domain Fastify services, `prep404-admin` on `:3001`, `prep404-landing` on `:3000`, and `prep404-infra`).
3. **Supporting Assets & Tools**: `datasets_for_ai/`, `BookScans/`, `docs/`, `Brand Identity/`, `remote_ai_service/`, `tools/`, `supabase/`, `pitch_video/`.
4. **Archived Legacy Code**: `archive/` (`legacy_monorepo/`, `legacy_mobile_copies/`, `workspace_misc/`).

See [`INDEX.md`](INDEX.md) for the complete directory map and [`prep404_features_and_specifications.md`](prep404_features_and_specifications.md) for the full feature specification.

---

## 2. Quick Start

### Microservices Backend + Admin + Infra (`microservices/prep404-infra`)
```powershell
cd microservices\prep404-infra
copy .env.example .env
docker compose up --build -d
```
All backend HTTP REST (`/api/v1/*`, `/qu/*`, `/m/*`) and WebSocket (`/ws/battle`) requests route through **`prep404-gateway` (`http://localhost:4040`)**.

| Service | Port | Directory |
| :--- | :---: | :--- |
| API Gateway (Nginx + Gzip) | `4040` | `microservices/prep404-gateway` |
| Auth, Onboarding & Support | `4041` | `microservices/prep404-auth-service` |
| Exam, OMR Packs, Practice & Roadmap | `4042` | `microservices/prep404-exam-service` |
| Real-Time 1v1 Battle & Leaderboards | `4043` | `microservices/prep404-battle-service` |
| AI Doubt Solver & Bhaiya Mentor Chat | `4044` | `microservices/prep404-ai-service` |
| Analytics, Streaks & FCM Notifications | `4045` | `microservices/prep404-analytics-notify-service` |
| Admin CMS, Dynamic Scheduler & Calendar | `4046` | `microservices/prep404-cms-service` |
| Admin Studio (Next.js) | `3001` | `microservices/prep404-admin` |
| Landing Website (Next.js) | `3000` | `microservices/prep404-landing` |

### Flutter Mobile & Web App (Root)
```bash
flutter pub get
flutter run
```
Pass runtime configuration via `--dart-define`: `API_HOST` or `API_BASE_URL` (`http://10.0.2.2:4040` on Android emulator), `WS_BATTLE_URL`, `SUPABASE_URL`, `SUPABASE_ANON_KEY`, `WEB_BASE_URL`, `AUTH_REDIRECT_URI`.

### Database Migrations (`microservices/prep404-infra/db`)
```bash
cd microservices/prep404-infra
DATABASE_URL=postgres://postgres:postgrespassword@localhost:5432/prep404 node db/run_migrations.js --status
DATABASE_URL=postgres://postgres:postgrespassword@localhost:5432/prep404 node db/run_migrations.js
```

### Push Standalone Polyrepos to GitHub
```powershell
.\microservices\prep404-infra\push_all_repos.ps1 -GithubOwner rxxeron -CreateWithGhCli -Private
```

---

## 3. Where to Do What

### Flutter App (`lib/`)
| Area | Location |
| :--- | :--- |
| App entry & auth state routing | `lib/main.dart`, `lib/core/routing/app_router.dart` |
| API client & Supabase | `lib/core/services/api_client.dart`, `lib/core/services/supabase_service.dart` |
| Theme, palettes, shaders, Lottie/Rive | `lib/core/theme/`, `lib/core/animations/`, `shaders/` |
| Bhaiya AI Mentor chat | `lib/features/ai_mentor/`, `lib/core/repositories/ai_mentor_repository.dart` |
| Printable OMR PDF & QR scanner | `lib/features/printable_omr/`, `lib/core/repositories/printable_omr_repository.dart` |
| Live exams, Daily Arena & Leaderboards | `lib/features/exam/` |
| Admission hiking roadmap & practice | `lib/features/practice_map/`, `lib/features/practice/` |

### Microservices Backend (`microservices/`)
| Feature | Service |
| :--- | :--- |
| Exam feed (`GET /api/v1/exam/feed`) & Daily Test | `prep404-exam-service/src/routes/exam_feed.routes.ts`, `daily_test.routes.ts` |
| Exam sessions, scoring & idempotency | `prep404-exam-service/src/routes/exam_session.routes.ts`, `services/exam_submission.service.ts` |
| Printable OMR packs (`/api/v1/omr-packs/*`) | `prep404-exam-service/src/routes/printable_omr.routes.ts` |
| Live/overall leaderboards & Redis Lua atomic rank | `prep404-battle-service/src/routes/leaderboard.routes.ts`, `redis/redis.service.ts` |
| 1v1 WebSocket duel engine | `prep404-battle-service/src/battle/real_battle.gateway.ts` |
| Bhaiya AI Mentor chat & AI Fleet Balancer | `prep404-ai-service/src/routes/ai_mentor.routes.ts`, `services/ai_fleet_balancer.service.ts` |
| Dynamic categories, recurring schedules & calendar | `prep404-cms-service/src/routes/exam_schedule.routes.ts`, `services/exam_scheduler.service.ts` |
| Versioned exam cache invalidation | `exam_cache.service.ts` (`prep404-exam-service` & `prep404-cms-service`) |

---

## 4. Legacy Notice

All files under `archive/` (including the former root `server/`, `admin/`, `landing/`, `flutter/`, `react/`, and `react-native/` directories) are **frozen archives**. Do not add new code inside `archive/`.
