# Prep404 Launch Readiness: Fix Plan

_Assessed: 2026-11-23_

## Verdict

**Not ready for a public launch yet.** The core is in good shape: the server typechecks, all 17 server test suites pass, RLS and least-privilege checks pass, and production config fails closed on a missing `JWT_SECRET` or a down Redis. But a few unauthenticated endpoints and a rate-limit bypass are exploitable on day one. Fixing P0 takes about a day. After that, a free soft launch is reasonable.

| Area | Status |
|---|---|
| Server & Microservices typecheck (`tsc --noEmit` across all 7 services) | ✅ Pass |
| Server tests (`npm test`, 17 suites) | ✅ Pass |
| RLS / least-privilege DB audit (`20261124_dynamic_platform_config_and_billing.sql`) | ✅ Pass |
| Secrets in git (`.env`, service-account JSON, keystore) | ✅ Not tracked |
| Android release signing / cleartext only in debug | ✅ OK |
| Flutter 100% Gateway-driven (`0` direct PostgREST `.from()` / `.rpc()` calls in `lib/`) | ✅ Pass |
| Notification & streak endpoint auth (`P0-1`, `P0-2`) | ✅ **Fixed** (`verifySupabaseAccessToken` + `requireStaffRole` + domain allowlist) |
| Rate limiting & `trustProxy` hardening (`P0-3`) | ✅ **Fixed** (`trustProxy` defaults to `false`; prod `allowList: []`) |
| Internal AI fleet status hidden (`P0-4`) | ✅ **Fixed** (sanitized public `/api/v1/ai/fleet/status`; full status requires `super_admin`) |
| Payments & dynamic subscriptions (`P2-1` — `prep404-billing-service :4047`) | ✅ **Implemented** (`/api/v1/billing/*` + HMAC-SHA256 signature-verified bKash/Nagad webhooks) |

---

## P0: Launch blockers (must fix before any public user)

### P0-1. Lock down notification endpoints
**File:** `server/src/routes/notification.routes.ts`

None of these routes check who is calling:

| Route | Risk today | Fix |
|---|---|---|
| `POST /api/v1/management/notifications/broadcast` | Anyone can push a notification to **every user** | `preHandler: requireStaffRole(['super_admin', 'scheduler'])` |
| `GET /api/v1/management/notifications/history` | Anyone can read the campaign history | `preHandler: requireStaffRole([...])` |
| `POST /api/v1/notifications/dispatch` | Anyone can push to any user, including `web_link` phishing URLs | Staff-only, or internal-only behind a shared secret. Restrict `externalUrl` to an allowlist of prep404 domains |
| `POST /api/v1/user/device-token` | An attacker can bind their device to someone else's account and receive their notifications | Take `userId` from `resolveCandidateIdentity(req)` and drop it from the body schema |
| `GET /api/v1/user/notifications?userId=` | Anyone can read any user's inbox | Take `userId` from the verified identity. Return 401 if none |
| `PATCH /api/v1/user/notifications/:id/read` | Anyone can change any user's inbox | Same as above |
| `POST /api/v1/telemetry/notifications/event` | Spoofed analytics | Ignore the `userId` sent by the client and use the verified identity (or null) |

**Done when:**
- Every route above returns 401/403 without a valid token.
- A token for user A can't read or modify user B's data.
- A new test `test/notification_auth.test.ts` covers this and is added to `npm test`.

### P0-2. Lock down streak endpoints
**File:** `server/src/routes/streak.routes.ts`

`GET /api/v1/user/streak` and the record-activity `POST` use the `userId` sent by the client, so anyone can read or inflate anyone's streak, which breaks leaderboard integrity.

**Fix:**
- Resolve the user with `resolveCandidateIdentity(req)`.
- Remove `userId` from the query and body.
- Ideally, stop letting clients post `questionsCount`/`examsCount` at all and record streak activity on the server when a practice or exam submission succeeds.

**Done when:**
- Unauthenticated calls return 401.
- Client-supplied counts can't raise a streak.
- A test covers both.

### P0-3. Fix the rate-limit bypass and proxy trust
**File:** `server/src/server.ts`

- When `TRUST_PROXY` is unset, `trustProxy` defaults to `true`. Combined with `allowList: ['127.0.0.1', '::1']`, anyone can send `X-Forwarded-For: 127.0.0.1` and skip rate limiting completely.

**Fix:**
- If `TRUST_PROXY` is unset, default to `false`.
- In production, set `TRUST_PROXY` to the exact number of hops (e.g. `1` behind one load balancer).
- Apply the localhost `allowList` only when `NODE_ENV !== 'production'`.
- Add stricter per-route limits on OTP/auth, AI chat, support, and OMR generation.

**Done when:** a test sending a spoofed `X-Forwarded-For: 127.0.0.1` with `NODE_ENV=production` still gets a 429.

### P0-4. Hide internal AI fleet status
**File:** `server/src/routes/ai_mentor.routes.ts` (`GET /api/v1/ai/fleet/status`)

This route is public and exposes your internal AI fleet details.

**Fix:** restrict it to staff with `requireStaffRole(['super_admin'])`, or remove it.

### P0-5. Audit every remaining route for auth
The routes that showed **no** auth hooks in a grep were: `admission_journey`, `exam_catalog`, `leaderboard`, `notification`, `streak`, `ai_mentor` (partial), `printable_omr` (partial).

**Fix:** go through every `POST/PUT/PATCH/DELETE`, and every `GET` that returns user data, and confirm each is either:
- intentionally public (catalog or university data, with no user data), or
- guarded by `resolveCandidateIdentity` / `requireStaffRole`.

Extend `test/learner_identity_binding.test.ts` (it already checks unauthenticated routes) to cover the full list.

---

## P1: Fix before or right after soft launch

| # | Item | Where | Fix |
|---|---|---|---|
| P1-1 | DB TLS verification off for Supabase (`rejectUnauthorized: false`) | `server/src/server.ts` `getSslConfig` | Set `DATABASE_SSL_CA` in prod; make strict verification the default in production |
| P1-2 | Production SMS/OTP must not be `mock` (fixed OTP `404404`) | server env | Add a startup check: throw if `NODE_ENV=production` and `SMS_PROVIDER=mock` |
| P1-3 | Root repo has about 10k uncommitted lines across 48 files, including deleted screens; `server/` is both a nested repo and tracked by the root repo | repo | Commit and tag the release (`v1.0.0`). Decide on one owner for `server/` (submodule or untrack it from the root) |
| P1-4 | `docker-compose.yml` exposes Adminer (8080), Postgres (5432) and Redis (6379) with a default password | `docker-compose.yml` | Keep it local-only. Make a production compose or deploy config with no Adminer, no public DB/Redis ports, and a Redis password |
| P1-5 | Swagger/OpenAPI spec is public (`/api/v1/openapi.json`) | `server/src/server.ts` | Hide it in production or put it behind staff auth |
| P1-6 | Supabase anon key hardcoded in `docker-compose.yml` | `docker-compose.yml` | It's a publishable key, so it's OK to expose, but move it to env for easier rotation |
| P1-7 | Flutter analyze/test results not yet confirmed | repo root | Run `flutter analyze` and `flutter test`; fix errors; record results in the table above |
| P1-8 | 40 TODO/mock/placeholder markers in `lib/` | `lib/` | Review them and remove any user-visible placeholder content or fake data |

---

## P2: Needed for a paid or scaled launch

| # | Item | Notes |
|---|---|---|
| P2-1 | bKash & Nagad checkout + webhooks | Roadmap Phase 03. There's no payment code on the server yet. Needs signature-verified webhooks, idempotency, and reconciliation |
| P2-2 | Offline sync (SQLite/Isar) | Roadmap Phase 03 |
| P2-3 | Screen-capture watermarking / tamper detection | Roadmap Phase 03, for ranked exams |
| P2-4 | Load test the battle WebSocket and leaderboard | Target the 5–10k concurrent users mentioned in `.env.example` |
| P2-5 | Monitoring & alerting | Telemetry buffer exists. Add uptime checks on `/health`, error-rate alerts, and DB/Redis dashboards |
| P2-6 | Backups & restore drill | Confirm Postgres PITR/backups and do one test restore |
| P2-7 | Store readiness | Privacy policy URL, data-safety form, account deletion link (endpoint exists), and screenshots. Bump `pubspec.yaml` version from `1.0.0+1` per release |

---

## Suggested order

1. **Day 1:** P0-1 → P0-5, with tests. Run `npm test`.
2. **Day 2:** P1-1, P1-2, P1-5 (production guards) and P1-7 (Flutter checks). Prepare the production deploy config (P1-4). Commit and tag (P1-3).
3. **Soft launch (free):** small cohort, monitoring on (P2-5), backups verified (P2-6).
4. **Before charging money:** P2-1 payments, then P2-4 load test before any marketing push.

## Pre-launch checklist

- [ ] All P0 items merged with tests
- [ ] `npm test` green
- [ ] `flutter analyze` clean, `flutter test` green
- [ ] Production env: `NODE_ENV=production`, `JWT_SECRET` (64+ hex chars), `TRUST_PROXY` set, `CORS_ALLOWED_ORIGINS` set, `SMS_PROVIDER` ≠ mock, `DATABASE_SSL_CA` set, Redis with password
- [ ] No Adminer and no public DB/Redis ports in production
- [ ] Release tagged in git
- [ ] Backups verified, `/health` monitored
- [ ] Release APK/AAB signed with the upload keystore and smoke-tested on a real device
