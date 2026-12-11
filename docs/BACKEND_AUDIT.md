# Prep404 Backend Audit & Completion Roadmap

_Date: 2026-12-11 · Scope: Flutter app ↔ 12 microservice submodules_

## 1. What exists

| Layer | Services | Stack |
|---|---|---|
| APIs (7) | auth, exam, battle, ai, analytics-notify, cms, billing | Fastify 4 · TypeScript · `pg` (Supabase Postgres) · `ioredis` · zod |
| Edge (2) | gateway (nginx :4040), infra (docker-compose, `db/` scripts, n8n) | nginx · Docker Compose · Cloudflare Tunnel |
| Web (3) | admin, landing, pay | Next.js 16 · React 19 |

Every API service already has: `/health`, Supabase JWT verification, `@fastify/cors`, `@fastify/rate-limit`, `@fastify/helmet`, `.env.example`. Root CI (`.github/workflows/ci.yml`) typechecks and tests each service.

## 2. App ↔ server contract

The app calls **56 API paths**. All but one are served.

| Status | Endpoint | Notes |
|---|---|---|
| ✅ Fixed | `POST /api/v1/user/vault/mistakes` | App posted practice/offline mistakes here; no service served it, so they were silently lost. Added to exam-service (verified user only, max 200 UUIDs, ignores unknown ids). |
| ✅ Fixed | `GET /api/v1/user/vault/summary` | Accepted `?userId=` / `x-user-id` when no token was sent → anyone could read another learner's mistake vault. Now requires the verified session user. |

~60 server routes are not called by the app; almost all are `/management/*` (admin), `/staff/auth/*`, `/public/exam/*` (web) and `/internal/*`. That is expected.

## 3. Gaps to a complete application

### P0: before real users pay
1. **Payments are manual.** billing-service supports `manual_trxid` (student sends bKash/Nagad and types the TrxID), `sandbox`, and a `live_gateway` mode with no provider wired. Integrate SSLCommerz or bKash Checkout (tokenized) with server-side IPN/webhook verification; keep manual TrxID as fallback with admin approval queue.
2. **Thin tests.** 6 test files across 7 services (auth, billing, analytics-notify have none). Add route tests for auth, submission scoring, billing state changes and streak math, the code paths where bugs cost money or trust.
3. **No backups/restore drill.** Production DB is Supabase; confirm PITR is on (paid tier) or schedule `pg_dump` to object storage, and test a restore once.
4. **AGP version blocks `flutter build`.** Android Gradle Plugin 9.1.0 < Flutter's minimum 9.1.1; bump in `android/settings.gradle`.

### P1: reliability & operations
5. **Healthchecks in compose.** Only 1 of 11 services has a `healthcheck:`; add them so `depends_on: condition: service_healthy` and auto-restart work. Add `mem_limit` and `logging` (json-file rotation) per service.
6. **Observability.** No error tracking or metrics. Add Sentry (app + services) and a `/metrics` endpoint or Grafana Cloud free tier; alert on 5xx rate and gateway latency.
7. **AI depends on one remote GPU box** (Ollama via cloudflared). Add a hosted-model fallback in ai-service with a timeout + circuit breaker, and a per-user daily quota.
8. **Fastify 4 → 5.** All 7 services are on `^4.26.2`. Migrate billing first (smallest, 4 routes), then the rest.
9. **Migrations are scattered.** `prep404-infra/db/` mixes ~40 one-off scripts with `migrations/`; `supabase/migrations/` has 2 files. Pick one migration tool (e.g. Supabase CLI) and one folder; archive the one-off scripts.

### P2: product completeness (engagement v2)
10. **Server-side study reminder.** analytics-notify-service has device tokens + `firebase-admin`: add a daily job that pushes students who haven't studied by their reminder time (complements the on-device reminder).
11. **Weekly Recap endpoint** (`GET /user/recap/weekly`): questions solved, accuracy delta, rank delta, best topic.
12. **Friends/College leagues:** `league_memberships` table + weekly promotion job in battle/exam leaderboard code.
13. **Achievements:** `achievements` + `user_achievements` tables, awarded on submission/streak events.
14. **Shared backend package:** `pg`/`ioredis`/auth/error helpers are duplicated in all 7 services; extract `@prep404/server-kit`.

## 4. Recommended order

| Week | Work |
|---|---|
| 1 | P0.1 payments gateway · P0.4 AGP bump · P0.3 backups |
| 2 | P0.2 tests for auth/exam/billing · P1.5 healthchecks + limits |
| 3 | P1.6 Sentry + alerts · P1.7 AI fallback |
| 4 | P2.10 server reminder · P2.11 weekly recap API |
| 5+ | Fastify 5, migrations cleanup, leagues, achievements, server-kit |
