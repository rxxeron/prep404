# Prep404 Codebase Review — Admin, App, Server

Oct 31, 2026 · @Istiak Pranto

## Executive summary

Prep404 is not production-ready yet: a live database password sits in \~40 files and in git history, and learner identity can be forged on two API routes. The fixes for both are small. Everything else is a normal prototype-to-product cleanup.

The codebase has two layers. The newer layer (staff auth, management APIs, RLS hardening, idempotent exam submission, account deletion) is genuinely well built: transactions, audit logs, advisory locks, session revocation, role tests. The older layer (exam routes, question routes, battle engine, Redis fallback, the Flutter data layer) carries most of the bugs below. The split is clear enough that you can fix the old layer by copying the patterns of the new one.

### Health scorecard

| Area | Grade | One-line verdict |
| --- | --- | --- |
| Server (Fastify) | C+ | Strong newer modules; older exam/question/battle code has injection, auth and correctness bugs |
| Admin (Next.js) | B- | Clean role model and tests; one 1,030-line page component, token in localStorage, one dead feature |
| App (Flutter) | C | Feature-rich, but no state management, two parallel data paths, 675 hardcoded colours, dead deps |
| Database & migrations | C- | Good RLS intent; no migration runner, schema spread over 8 SQL files and \~25 ad-hoc scripts |
| Repo & secrets hygiene | D- | Live DB password hardcoded and committed; 302 files at repo root; admin/ never committed |

### Top 10 issues

| # | Issue | Where | Severity |
| --- | --- | --- | --- |
| 1 | Live Supabase Postgres password hardcoded in \~40 scripts, and committed in git history | Root `*.py`/`scratch_*.js`, `server/*.js`, `server/src/db/*.js`; history of `server/src/db/migrate.js` | Critical |
| 2 | `JWT_SECRET` in `server/.env` equals the public example value; two routes trust self-signed JWTs before Supabase, so anyone can submit exams or edit onboarding as any learner | `exam.routes.ts:52-73`, `onboarding.routes.ts:69-80` | Critical |
| 3 | Legacy OTP login: fixed code `404404` whenever `NODE_ENV` is not `production` (your `.env` says `development`), and no limit on verify attempts | `auth.routes.ts:67-159` | Critical if reachable (app no longer calls it) |
| 4 | SQL injection: the `university` query param can reach a string-interpolated SQL literal | `exam.routes.ts` `/daily-test/today`, leaderboard query | High |
| 5 | Ranked-submission race fallback always fails: SQL references `$11-$13` but not `$9-$10`, so Postgres rejects it | `exam.routes.ts` both submit handlers | High |
| 6 | Live leaderboard keyed by `"Name (Institution)"`, not user ID: namesakes collide, renames duplicate | `exam.routes.ts`, `redis.service.ts` | High |
| 7 | Redis silently falls back to unbounded in-process Maps: per-instance state, memory growth, leaderboards lost on restart | `redis.service.ts` (23 empty catches) | High |
| 8 | Guest submissions are scored locally against an empty answer key, so every answer counts as wrong | `exam_repository.dart:638-700` | High (wrong results shown) |
| 9 | No migration runner: `migrate.js` only applies `schema.sql` + `seeds.sql`; 29 migration files are applied by hand | `server/src/db/` | High |
| 10 | Only 52 files tracked, 5 commits, 350 uncommitted changes; `admin/` never committed; `landing/` is gitignored but CI builds it | Repo root, `.github/workflows/deploy-pages.yml` | High |

## Progress since the review

All P0 code items and all P1 items are fixed in the working tree on `main`, not committed. Rotating the database password was deferred by choice; the old value is still valid and still in git history.

| ID | Status | What changed |
| --- | --- | --- |
| Secrets | Fixed | \~40 scripts read `DATABASE_URL` / `SUPABASE_ANON_KEY`; new random `JWT_SECRET`; `.gitignore` covers data dumps, `node_modules`, `.next` |
| S1 | Fixed | Learner identity only from Supabase Auth; regression tests prove a server-signed token is rejected |
| S2, S3 | Fixed | `/auth/otp/*` and `/auth/social` removed |
| S4 | Fixed | Daily-test label parameterised; `university` must match `^[a-z0-9_-]{1,32}$` |
| S5 | Fixed | Fallback insert renumbered; test mock now rejects any placeholder/value mismatch |
| S6 | Fixed | Members `user:<id>` / `guest:<session>`; integer score encoding also fixes 44.75 outranking 45 |
| S7 | Fixed | Memory fallback is development-only; production refuses to start or serve without Redis |
| S9, S10 | Fixed | Approved questions only; standings cached 60 s, questions 10 min |
| S11 | Fixed | Public submissions idempotent; completed requests now replay (this also failed for signed-in learners) |
| S12, S13 | Fixed | CORS allow-list; generic 5xx with request ID |
| A1 | Corrected | Not a broken button: bulk import and delete were unused client methods; removed |
| D1 | Fixed | `npm run db:migrate` / `:status` / `:baseline`; two files renamed for safe order. Run `:baseline` once on the live database first |
| F1 | Fixed | Guests scored by the server |
| F2, F11 | Fixed | Release builds blocked without HTTPS/WSS API settings and `key.properties` |
| F10 | Fixed | Cleartext HTTP only in debug builds |
| Tests | Fixed | Flutter smoke test no longer starts real Supabase; `tools/verify_all.bat` runs every check on Windows |

Still open: password rotation, D2 (local Docker cannot run Supabase-specific migrations), and the P2/P3 lists below.

## Scope and method

This review covers `D:\Prep404` as it stood on 31 Oct 2026, including the 350 uncommitted changes. Every issue below was found by reading the current source, not copied from the earlier `CODEBASE_AUDIT_REPORT.md` (whose line counts are already stale, e.g. `exam.routes.ts` is now 1,585 lines, not 1,866).

| Codebase | Path | Size read | Executed |
| --- | --- | --- | --- |
| Server | `server/src` | \~8,500 lines TS across 17 route files, gateway, Redis service, 7 services, 29 migrations | `tsc --noEmit`: passes, 0 errors |
| Admin | `admin/src`, `admin/candidate_exam.html` | \~2,600 lines TS/TSX + 17 KB HTML | `tsc --noEmit`: passes; `node --test`: 7/7 pass (needs Node 23.6+ type stripping) |
| App | `lib/` | 98 Dart files, \~33,600 lines | Not run: no Flutter SDK in the review sandbox. A QA debug APK built at 00:15 on 31 Oct, after the last source change, so the app compiles |
| Repo | root, `.github`, `android`, `.gitignore` | Git history, ignore rules, secrets scan | Secrets scan over 301 code files |

What could not be verified: the 15 server test files were not executed (the installed `tsx` binary is Windows-only and the sandbox could not download a Linux one), Flutter tests and `flutter analyze` were not run, and the live database's actual RLS state was not queried. Secret values were never printed; the report names files, not values.

## Architecture: how admin, app and server fit together

The three codebases are separated by folder and by process, but not by data access: the Flutter app reads 21 Supabase tables directly and also calls the API, so business rules live in two places.

&#91;embedded content: system architecture · 3 clients, 1 API, 3 backing services\]

The dashed line is the boundary leak. Everything else flows through the Fastify API, which uses a privileged Postgres connection and enforces its own checks.

| Part | Location | Stack | Talks to | Role |
| --- | --- | --- | --- | --- |
| App | `lib/`, `android/`, `web/` (repo root) | Flutter 3, Dart 3.3+, `supabase_flutter`, `http`, `dio`, `web_socket_channel` | Supabase Auth + PostgREST directly; Fastify REST; `/ws/battle` | Learner app: onboarding, daily test, model tests, question bank, roadmap, battles, profile |
| Admin | `admin/` | Next.js 16.4, React 19.3, Tailwind 4, Supabase JS (Google staff sign-in only) | Fastify `/api/v1/staff/*` and `/api/v1/management/*` | Staff studio: questions, exams, review, support, incidents, audit, staff accounts |
| Server | `server/` | Fastify 4, `pg`, `ioredis`, `ws`, `zod`, TypeScript strict | Supabase Postgres (pooler), Supabase Auth `/auth/v1/user`, Redis | API, scoring, leaderboards, battle engine, staff auth, public exam page |
| Landing | `landing/` (gitignored) | Next.js | GitHub Pages | Marketing site; deployed by CI, but not in the repo |

### Auth flows

- **Learners** sign in with Supabase Auth (Google OAuth or phone OTP) in the app. The app sends the Supabase access token to the API, which verifies it against `/auth/v1/user` on every request (`supabase_auth.service.ts`). This is correct and safe.
- **Staff** sign in with username/password (scrypt hashes in `staff_members`) or Google via Supabase. The server issues its own 8-hour JWT and stores a session key in Redis, so logout and role changes revoke sessions immediately (`rbac.middleware.ts`). This is also well done.
- **Legacy**: `auth.routes.ts` still exposes server-side OTP and social login that mint the server's own learner JWTs. The app no longer calls them, but `exam.routes.ts` and `onboarding.routes.ts` still accept those JWTs (issue S1).

### Boundary leaks between the three parts

1. **Server serves an admin file.** `server.ts:127-141` reads `admin/candidate_exam.html` from up to four guessed paths. The Docker image copies only `server/src`, so `/m/:slug` returns 404 in the container.
2. **App duplicates server logic.** Onboarding writes go to the API, then fall back to a direct `users` upsert (`api_client.dart:40-110`). Exam scoring exists in the server and again in `exam_repository.dart`. University section patterns exist in the database and again hardcoded in `university_roadmap_catalog.dart` (1,135 lines).
3. **No shared contract.** API shapes are typed separately in TypeScript (`admin/src/types/admin.ts`) and Dart models, with defensive multi-key parsing (`json['totalMarks'] ?? json['total_marks'] ...`) instead of one schema.
4. **Admin calls an endpoint the server doesn't have.** `POST /api/v1/management/questions/bulk-import` (`admin/src/lib/api-client.ts:196`) has no route. (Correction: no screen calls it; the method was removed.)

## Repository and secrets hygiene

The repo is the weakest part of the project: the production database password is in plain text across the tree and in git history, and most of the real code has never been committed.

### Secrets

| Finding | Files | Severity | Fix |
| --- | --- | --- | --- |
| Supabase Postgres superuser password (pooler, `postgres.hrgiscymbpqatlzrefrt`) hardcoded | 33 root `*.py`/`scratch_*.js`/`*.js`, `server/check_patterns.js`, `server/insert_patterns.js`, `server/src/db/create_academic_batches_table.js`, others (\~40 total) | Critical | Rotate the DB password today; replace every literal with `process.env.DATABASE_URL` / `os.environ` |
| Same password committed in an earlier version of `server/src/db/migrate.js` | git history (commit before current) | Critical | After rotating, rewrite history with `git filter-repo` or treat the old password as burned; check whether `origin` (github.com/rxxeron/prep404) is public |
| `server/.env` `JWT_SECRET` is byte-identical to the value in the tracked `server/.env.example` | `server/.env` | Critical (see S1) | Generate 64 random bytes; never ship an example value |
| `docker-compose.yml` hardcodes `JWT_SECRET` and `postgrespassword`, and publishes Postgres 5432, Redis 6379 (no password) and Adminer 8080 on all interfaces | `docker-compose.yml` | Medium (local only today) | Move to an env file; bind ports to `127.0.0.1` |
| Anon key and project URL as compile-time defaults in the app | `lib/core/config/app_config.dart:24-34` | Low | Anon keys are public by design; this is acceptable, but production builds should still pass them via `--dart-define` |
| `book_scanner/key.pem`, `android/app/upload-keystore.jks`, `android/key.properties` on disk | ignored by git | OK | Correctly ignored; keep a backup of the keystore outside the repo |

### Git state

- Only **5 commits** and **52 tracked files**. `admin/` (all of it), most of `server/src/routes`, `.github/`, `DESIGN.md` and the migrations are untracked; 350 paths show as modified or untracked. One disk failure loses most of the project.
- `server/src/battle/battle.gateway.ts` is deleted in the working tree but still tracked; `server/dist/` is stale build output.
- `.gitignore` does not cover the large data files: `all_posts.json` (71.8 MB), `live_govt_*.json` (up to 19 MB), `eiin_full_database.json`, `master_institutions_classified.json`. A `git add .` would push files over GitHub's 50 MB warning size.
- `landing/` is gitignored, yet `.github/workflows/deploy-pages.yml` runs `npm ci` in `./landing`. That workflow fails on every push.
- `README.md` is still the default Flutter template.

### Root clutter

The repo root holds **302 files**: 102 PNG screenshots, 93 Python scripts (`build_test_01.py` … `save_test_12.py`, `generate_test_26.py` …), 30 JS scratch scripts, 26 JSON and 13 CSV data dumps, 10 UI XML dumps, an MP4 and a WAV. Many are one-off data ingestion scripts with the DB password inside. `server/` repeats the pattern with 9 scratch scripts at its root and 20 in `server/scripts`.

Recommended layout:

```
apps/mobile        (Flutter: lib, android, web, test)
apps/admin         (Next.js)
apps/landing
services/api       (Fastify)
db/migrations      (numbered SQL, one runner)
tools/ingestion    (Python/JS data scripts, env-driven)
data/              (gitignored raw dumps, or object storage)
docs/              (DESIGN.md, audits, screenshots)
```

## Server review (`server/`)

The server compiles cleanly under `strict` TypeScript and its newer modules are production-grade, but the exam, question and battle code paths contain two critical auth flaws, one SQL injection and several correctness bugs.

### Structure

| Layer | Files | Lines | Notes |
| --- | --- | --- | --- |
| Bootstrap | `server.ts` | 187 | Env loading, pg pool (max 20), Redis, CORS, JWT, WebSocket, 16 route plugins, 2 retention jobs |
| Routes | `routes/*.ts` (17) | \~6,500 | Largest: `exam.routes.ts` 1,585, `management.routes.ts` 1,355, `question_management.routes.ts` 751 |
| Real-time | `battle/real_battle.gateway.ts` | 687 | In-memory matchmaking, rooms, server-side round timer |
| Infra | `redis/redis.service.ts` | 694 | ioredis wrapper with an in-memory fallback for every operation |
| Services | `services/*.ts` (7) | 325 | Scoring, Supabase token check, scrypt, telemetry, analytics |
| Data | `db/` | 29 migrations, 8 schema files, \~35 JS scripts | See the database section |
| Tests | `test/*.ts` (16) | 2,164 | Role matrix, identity binding, account deletion, idempotency, anti-cheat |

There is no service or repository layer: route handlers build SQL strings, call Redis, score answers and format responses inline. That is why `exam.routes.ts` holds two near-identical 250-line submit handlers.

### Issues

| ID | Severity | Where | Problem | Fix |
| --- | --- | --- | --- | --- |
| S1 | Critical | `exam.routes.ts:52-73` (`resolveCandidateIdentity`), `onboarding.routes.ts:69-80` | Both try `app.jwt.verify` with the server's own secret before Supabase. Any token with a UUID `userId` and no `role` is accepted. The secret in `.env` is the public example value, so anyone can submit ranked exams, read past results or overwrite onboarding as any learner | Delete the `app.jwt.verify` branch; accept only Supabase tokens for learners. Rotate `JWT_SECRET` |
| S2 | Critical | `auth.routes.ts:67-159` | Legacy OTP: code is always `404404` unless `NODE_ENV=production`, and it is echoed back as `debugOtp`. `/otp/verify` has no attempt limit (10^6 codes in a 5-minute window) and does not validate the phone format. It reaches Redis via `redis['client']`, bypassing the fallback, so it throws when Redis is down | Delete `/auth/otp/*` and `/auth/social`; the app uses Supabase Auth |
| S3 | High | `auth.routes.ts:172-255` | Legacy social login checks Google `tokeninfo` and Facebook `/me` without checking the token's audience (`aud`/`azp`, or `debug_token` app ID). A token issued to any other app is accepted | Covered by deleting the route (S2) |
| S4 | High | `exam.routes.ts`, `/daily-test/today` leaderboard query | `'${exam.universityCode \|\| uni.toUpperCase()} Batch'` is interpolated into SQL. When the `university` param matches nothing, the fallback exam can have a null code, and the raw query param reaches the SQL string. The raw param also becomes a Redis cache key | Pass it as `$2`; whitelist `university` against the universities table before use |
| S5 | High | `exam.routes.ts`, both submit handlers, the `23505` fallback | The fallback `INSERT` uses `$1-$8, $11-$13` but sends 13 params. Postgres refuses unreferenced parameters ("could not determine data type of parameter $9"), so a double-submit race returns 503 instead of saving a practice attempt | Renumber to `$1-$11` and send 11 params; add a test that forces the unique-violation path |
| S6 | High | `exam.routes.ts` submit handlers, `redis.service.ts:81-155` | The live leaderboard member is `"${candidateName} (${candidateInstitution})"`. Two learners with the same name and college overwrite each other; a renamed learner appears twice. `getTopExamRankers` returns that string in a field named `userId` | Use the user ID as the ZSET member; look up display names when rendering |
| S7 | High | `redis.service.ts` (23 empty `catch`) | Every Redis call silently falls back to process-local Maps. ZSETs, hashes and lists never expire; with two API instances each has its own leaderboard; a restart loses all scores. Health only reports `degraded_local_fallback` | Make the fallback opt-in for local dev; in production fail closed and alert. Rebuild leaderboards from `exam_submissions` on start |
| S8 | High | `real_battle.gateway.ts:43-46` | Queues and rooms live in instance Maps, so battles cannot run on more than one instance. Redis queue/pub-sub helpers exist (`enqueueForBattle`, `publishBattleEvent`) but are unused. No `maxPayload`, no per-socket message rate limit, no cap on sockets per user | Set `maxPayload` (e.g. 8 KB), rate-limit messages, one active socket per user; move matchmaking to Redis when you scale |
| S9 | Medium | `/daily-test/today` question query; `real_battle.gateway.ts` question query | Neither filters `review_status = 'approved'`, so drafts and rejected questions reach learners. Other routes do filter | Reuse the `deployableQuestionPredicate` from `question_management.routes.ts` everywhere |
| S10 | Medium | `/daily-test/today` | The compiled payload, including leaderboard and `enrolledCount`, is cached for 24 h. `slotState` is hardcoded to 10:00-22:00 BST and ignores the exam's `starts_at`/`ends_at` | Cache questions only; compute leaderboard and slot from the exam row; invalidate on publish |
| S11 | Medium | `exam.routes.ts:76-240` | The idempotency hooks are registered inside the `examRoutes` plugin. Fastify encapsulates hooks per plugin, so the regex branch for `/public/exam/:slug/submit` never runs: public submissions are not idempotent | Wrap the hooks with `fastify-plugin`, or register them on those routes directly |
| S12 | Medium | `server.ts:73-80` | `origin: '*'` for every route, including management. No `@fastify/helmet`, no global rate limit, `trustProxy` unset: behind a load balancer `req.ip` is the proxy, so IP-keyed limits (staff Google login, hints) throttle everyone together | Allow-list admin and web origins; add helmet and `@fastify/rate-limit`; set `trustProxy` |
| S13 | Medium | 35 handlers (11 in `exam.routes.ts`) | `reply.status(500).send({ error: err.message })` returns raw Postgres errors (table and column names, constraint names) | One `setErrorHandler` that logs details and returns a generic message with a request ID |
| S14 | Medium | `question.routes.ts:12-105`, gateway, exam drafts | `ORDER BY random()` scans the whole table per request. `/api/v1/questions` is unauthenticated and pages 100 at a time, so the approved bank can be scraped | Sample by `TABLESAMPLE` or a precomputed random column; require auth and rate-limit the bank |
| S15 | Medium | `exam.routes.ts:484-746`, `1292-1585` | Two copies of submit: scoring is implemented once in `ExamScoringService` and again inline. Submission, answer rows and rank update are three separate statements without a transaction. Per-question Redis `hincrby` and per-wrong-answer `mistake_vault` inserts run sequentially (N round trips) | One `ExamSubmissionService` used by both routes; wrap in a transaction; batch telemetry with a pipeline and one `INSERT … SELECT` |
| S16 | Medium | `ai.routes.ts:67-130`, `ai_variant_generator.routes.ts` | The "doubt solver" streams a stored hint one character every 20 ms; the "AI variant generator" returns hardcoded templates yet says "mathematically verified". SSE is written to `reply.raw`, which skips Fastify's `onSend` hooks, so CORS headers are likely missing for browser clients | Rename both honestly or wire a real model; send hints in one response or set headers on `reply.raw` explicitly |
| S17 | Low | `server.ts:57`, `migrate.js` | `ssl: { rejectUnauthorized: false }` turns off certificate checks to Supabase | Use Supabase's CA certificate |
| S18 | Low | `auth.routes.ts:258-307`, `management.routes.ts:45` | Staff login accepts 6-character passwords while creation requires 14. Unknown usernames return before `scrypt` runs, so response time reveals which accounts exist | Align the minimum; run a dummy scrypt on misses |
| S19 | Low | `server.ts:168` | `if (require.main === module \|\| !process.env.TEST_MODE)` starts a server whenever the file is imported without `TEST_MODE`. The env loader probes four paths and stops at the first with `DATABASE_URL` | Split `app.ts` (build) and `index.ts` (listen); load one env file |
| S20 | Low | `package.json` | `socket.io` and `@fastify/websocket` are installed but unused; `ws` is used but only present transitively | Remove the two, add `ws` + `@types/ws` |
| S21 | Low | `management.routes.ts:666-1133` | The learning-analytics handler is one \~470-line function; 209 `any` across the server | Extract query modules; type rows with zod or generated types |

### Code sanity verdict

- **Good:** strict TypeScript, zod on most inputs, parameterised SQL almost everywhere, transactions and audit logs in management, session revocation, server-authoritative timers and option shuffling for anti-cheat.
- **Weak:** no layering, copy-pasted handlers, swallowed errors, mixed naming (`snake_case` columns aliased by hand in every query), no request IDs, no OpenAPI or shared schema, and test scripts mixed with production code in `server/` root.

## Admin review (`admin/`)

The admin is small, type-checks cleanly and has a well-tested role model, but almost all of it lives in one 1,030-line component and one of its features calls an endpoint that does not exist.

### Structure

| Part | File | Lines | Notes |
| --- | --- | --- | --- |
| Dashboard | `src/app/page.tsx` | 1,030 | One client component: 16 tabs, 86 `useState`/`useEffect` calls, inline fetches |
| Section routes | `src/app/[section]/page.tsx` | 15 | Renders the same dashboard with an initial tab |
| Auth callback | `src/app/auth/callback/page.tsx` | 74 | Supabase PKCE exchange, then server staff login |
| API client | `src/lib/api-client.ts` | 360 | Static class with mutable token and role |
| Roles | `src/lib/role-access.ts` | 93 | Tab permissions per role, mirrors the server matrix |
| Components | `src/components/*.tsx` (7) | 795 | Question builder, deploy modal, leaderboard, staff directory, KaTeX preview |
| Public exam page | `candidate_exam.html` | 17 KB | Vanilla JS page that the server serves at `/m/:slug` |
| Tests | `test/*.mjs` (3) | 159 | Role access, contrast, interactive affordances: 7/7 pass |

### Issues

| ID | Severity | Where | Problem | Fix |
| --- | --- | --- | --- | --- |
| A1 | High | `src/lib/api-client.ts:196` | `POST /api/v1/management/questions/bulk-import` has no server route. Correction: no admin screen calls it, so this was dead code, not a broken feature (removed) | Add the route (with zod validation and a transaction) or remove the button |
| A2 | Medium | `src/lib/api-client.ts:10-50` | The 8-hour staff JWT is stored in `localStorage`. With the API's `origin: '*'`, any XSS in the admin origin can lift a super-admin token | Keep the token in an `httpOnly`, `SameSite=Strict` cookie set by a Next route handler; restrict CORS to the admin origin |
| A3 | Medium | `src/app/page.tsx` | One component owns every tab's state and data loading; the effect at line \~281 has 20 dependencies and picks its URL from a nested ternary. Any change re-renders the whole studio | One component per tab under `app/(dashboard)/<tab>/page.tsx`, a shared `useManagementQuery(path)` hook, and a layout for the nav |
| A4 | Medium | `src/app/*` | 16 empty route folders (`analytics/`, `audit/`, `staff/` …) are leftovers next to the `[section]` catch-all | Delete them, or move each tab into its folder (A3) |
| A5 | Medium | `tsconfig.json`, `package.json` | `"strict": false`; no ESLint installed; the `lint` script runs `next lint`, which Next 16 removed | Turn on `strict`, add `eslint` with `eslint-config-next`, replace the script |
| A6 | Low | `src/app/page.tsx:281` | Builds its own `fetch` URL and headers, bypassing `AdminApiClient` and its error handling | Route every call through the client |
| A7 | Low | `src/lib/api-client.ts:7-8` | `currentRole` defaults to `'super_admin'` and `restoreAuth` trusts the unverified JWT payload for tab gating. The server still enforces roles, so this is UI-only, but it shows every tab for a moment on stale tokens | Default to no role; fetch `/staff/me` on load |
| A8 | Low | `candidate_exam.html:7-10` | Loads the Tailwind Play CDN (not meant for production) plus KaTeX and DOMPurify from jsDelivr without `integrity` hashes. The page belongs to the server, not the admin | Move it to `server/public`, bundle the CSS, add SRI or self-host |
| A9 | Low | `package.json` | `node --test` imports `.ts` files, which needs Node 23.6+; on Node 20 the suite fails | Add `"engines": { "node": ">=23.6" }` or compile tests |

### Code sanity verdict

- **Good:** a single source of truth for role-to-tab access with tests that mirror the server's role matrix; PKCE for Google sign-in; KaTeX rendered with `trust: false`; DOMPurify on the candidate page; contrast tests for accessibility.
- **Weak:** the monolithic page, non-strict TypeScript, no linting, and API types in `src/types/admin.ts` written by hand instead of shared with the server.

## Flutter app review (`lib/`)

The app builds and covers a lot of product, but it has no state-management or routing layer, keeps two data paths (API and direct Supabase) with fallbacks that hide failures, and shows wrong scores to guests.

### Structure

`lib/` follows a feature-first layout (`core/` + 10 `features/*/presentation`), which is the right shape. Below the folders, though, there is no domain or data layer per feature: screens call singletons directly.

| Area | What is there | Size |
| --- | --- | --- |
| Entry | `main.dart`: `RootFlowController` switches auth → onboarding → dashboard with `setState` | 232 lines |
| Core services | 8 singletons (`SupabaseService`, `CacheService`, `ExamRepository`, `AdmissionPlanService` …) created with `factory X() => _instance` | `admission_plan_service.dart` 2,227 lines |
| Static data | `university_roadmap_catalog.dart`: section patterns, marks and colours per university, hardcoded | 1,135 lines |
| Screens | 30 `StatefulWidget`s, 129 `setState` calls, 21 `Navigator.push` | 4 files over 1,000 lines |
| State | 7 `ChangeNotifier`/`ValueNotifier` (e.g. `BattleController`) | — |
| Tests | 20 files, 56 test cases (unit + widget) | Not run in this review |

Largest files: `admission_plan_service.dart` 2,227 · `academic_info_step.dart` 1,242 · `university_roadmap_catalog.dart` 1,135 · `profile_settings_screen.dart` 1,045 · `question_bank_screen.dart` 808 · `exam_history_screen.dart` 807.

### Issues

| ID | Severity | Where | Problem | Fix |
| --- | --- | --- | --- | --- |
| F1 | High | `core/repositories/exam_repository.dart:638-700` | For guests, submission falls back to local scoring using `q.correctOptionId`. The server strips answer keys, so that field is always empty and every selected answer is marked wrong; the guest sees a score near 0 presented as real | Remove local scoring; tell guests to sign in for results, or score guest attempts on the server unranked |
| F2 | High | `core/config/app_config.dart:43-94`, `core/network/resilient_api_client.dart` | Without `--dart-define=API_HOST`, every build targets `10.0.2.2` / `127.0.0.1` / `localhost`. A release build silently has no API, and the "resilient" client tries three dead hosts (4-5 s each) before returning `null` | Fail the release build when `API_BASE_URL` is unset; one host per flavor; delete host-guessing |
| F3 | High | `core/services/api_client.dart:40-110` and similar | Writes go to the API with a 1.5 s timeout, then fall back to a direct Supabase `upsert`. Two code paths write the same row with different rules, and slow networks always take the fallback | Pick one owner per table: the API for writes, Supabase direct only for public reads |
| F4 | High | `pubspec.yaml` | `flutter_riverpod`, `riverpod_annotation`, `go_router`, `flutter_animate`, `lottie` and `dio` are declared but never imported. State is `setState` + singletons; navigation is imperative `Navigator.push` | Either adopt Riverpod + go\_router properly (recommended) or remove them; dead dependencies add build time and APK size |
| F5 | Medium | `core/services/university_roadmap_catalog.dart`, `admission_plan_service.dart` | University sections, marks, weights and chapter lists are hardcoded in Dart, duplicating `admission_test_patterns` in the database. A pattern change needs an app release | Read patterns from the API; keep only colours in the app |
| F6 | Medium | across lib/ | 675 hardcoded `Color(0x…)` values despite `AppTheme` and `context.colors`; dark-mode correctness depends on each screen | Move every colour into theme tokens; add a lint or test that forbids raw `Color(0x` outside `core/theme` |
| F7 | Medium | across `lib/` | 98 `catch (_)` blocks, 62 of them empty. Failures render as empty lists (e.g. `fetchUniversities` returns `[]`), so outages look like "no data" | Return typed results (`Result<T, Failure>`); show an error state; log to Crashlytics or Sentry |
| F8 | Medium | `features/ai_tutor/services/ai_socratic_tutor.dart:2` | Imports `../../../../core/models/question.dart`, one `..` too many. It builds only because excess `..` segments collapse at the root | Use `package:prep404/core/models/question.dart` everywhere |
| F9 | Medium | 7 files | Dead code: `analytics_dashboard_screen.dart`, `countdown_banner.dart`, `custom_prep_curriculum.dart`, `target_uni_card.dart`, `exam_bottom_nav_bar.dart`, `exam_submit_dialog.dart`, `practice_map_canvas.dart` are never imported | Delete them |
| F10 | Medium | `android/app/src/main/AndroidManifest.xml:9` | `usesCleartextTraffic="true"` for every host, in release too | Allow cleartext only for `10.0.2.2` via a debug `network_security_config.xml` |
| F11 | Medium | `android/app/build.gradle.kts:61-64` | A release build silently signs with the debug key when `key.properties` is missing | Fail the release build instead |
| F12 | Low | `features/auth/.../auth_screen.dart:176` | In debug builds, OTP `1234`/`0000` signs in a fake user `demo-<phone>` with a non-UUID ID, which then fails every server call | Remove, or use Supabase test phone numbers |
| F13 | Low | 8 files | `google_fonts` downloads fonts at runtime by default: slow first paint on low-end phones and broken text offline | Bundle the fonts as assets and set `GoogleFonts.config.allowRuntimeFetching = false` |
| F14 | Low | file and widget names | `question_bank_screen.dart`, `prep_bottom_nav_bar.dart` are named after a competitor product | Rename to Prep404 terms |
| F15 | Low | `core/repositories/exam_repository.dart:560-575` | Uses the global `http.post` instead of an injected client, so the retry logic cannot be unit-tested | Inject one `http.Client` (or `dio`) through the constructor |

### Code sanity verdict

- **Good:** feature folders, models with `fromJson`/`toJson`, a theme system with contrast tests, server-issued exam sessions with idempotency keys and retries, 56 tests.
- **Weak:** god-object services, no state management, defensive JSON parsing that guesses between several key names, silent fallbacks, and large widgets that mix layout, data fetching and business rules.

## Database and migrations

The security intent in the migrations is good, but nothing applies them in order, so no environment can be rebuilt reliably and local Docker differs from production.

| ID | Severity | Where | Problem | Fix |
| --- | --- | --- | --- | --- |
| D1 | High | `server/src/db/migrate.js` | Applies only `schema.sql` and `seeds.sql`. The 29 files in `migrations/` (27 dated 20261030, one 20261031, one undated `create_community_links.sql`) and the 7 other `schema_*.sql` files are applied by hand, with no record of what ran where | Adopt one runner (Supabase CLI migrations, `node-pg-migrate` or `dbmate`) with a `schema_migrations` table; fold `schema*.sql` into a numbered baseline |
| D2 | High | `docker-compose.yml` | The local Postgres is initialised from `schema.sql` + `seeds.sql` only, so local has none of the RLS, staff, telemetry or consent tables that production has | Run the same migration runner in compose |
| D3 | Medium | `server/src/db/*.js` (\~35 files) | Migration, seeding, auditing, ingestion and ad-hoc tests (`test_anon.js`, `test_rest.js`, `verify_live.js`) sit together; several contain the anon key or the DB password | Split into `db/migrations`, `db/seeds`, `tools/`; read credentials from env only |
| D4 | Medium | `server.ts:55-61` | The API connects as the database owner, which bypasses RLS. Any server bug (like S4) reaches every table | Create an `api` role with only the grants the server needs |
| D5 | Medium | app direct reads | The app reads 21 tables through PostgREST (`universities`, `exams`, `mistake_vault`, `institutions`, `thanas` …). Their RLS state on the live database was not verified in this review | Run a policy audit (`select * from pg_policies`) and a test that hits each table with the anon key |
| D6 | Low | `migrations/20261030_*.sql` | Same-day prefixes give no ordering between 27 files | Use timestamped or sequential prefixes (`0001_`, `0002_`) |

What is done well here: `question_answer_backend_only.sql` revokes the questions and answer-key tables from `anon`/`authenticated`; `users_client_profile_column_scope.sql` grants only profile columns, so learners cannot raise their own XP or league; `learner_identity_rls.sql` adds both permissive and restrictive owner policies; `staff_audit_append_only.sql` makes the audit log append-only.

## What is done well (keep these)

Several pieces are better than most early-stage products, and they are the templates for fixing the rest.

- **Staff authentication** (`auth.routes.ts:16-60`, `rbac.middleware.ts`): scrypt hashes with timing-safe compare, Redis-backed sessions that logout revokes, `session_version` that invalidates tokens on role change, and sign-in refused if the audit write fails.
- **Learner identity checks** (`supabase_auth.service.ts`): every learner request is verified against Supabase Auth, not just decoded.
- **Management APIs** (`management.routes.ts`): zod validation, transactions, `pg_advisory_xact_lock` to keep at least one super-admin, an append-only audit log, PII scrubbing on support notes (`containsDirectContact`).
- **Anti-cheat**: answer keys never leave the server, options are shuffled per session, elapsed time comes from the server's `started_at`, and one ranked attempt per learner is enforced by a unique index.
- **Idempotent submission**: `Idempotency-Key` with request hashing, in-progress waiting and replay (`exam.routes.ts:76-240`), matched by client retries in `exam_repository.dart`.
- **Account deletion** (`account.routes.ts`): DB and Auth deletion coordinated in one transaction with rollback.
- **Tests that target real risks**: the server's role matrix, learner identity binding, and lookup privacy; the admin's role-to-tab matrix; contrast tests for both themes.

## Improvement plan

Do P0 before any public release; it is about a day of work. P1 makes the product correct, P2 makes it maintainable, P3 makes it scale.

### P0 — security, this week

- [ ] Rotate the Supabase database password; then replace every hardcoded connection string with an environment variable (repo hygiene, ~40 files)
- [ ] Check whether `github.com/rxxeron/prep404` is public; purge the old password from history with `git filter-repo` if it ever was
- [x] Generate a new random `JWT_SECRET` (64 bytes) and keep it out of `.env.example` (S1)
- [x] Remove the `app.jwt.verify` branch from `exam.routes.ts` and `onboarding.routes.ts` (S1)
- [x] Delete `/auth/otp/send`, `/auth/otp/verify`, `/auth/social` (S2, S3)
- [x] Parameterise the daily-test badge string and whitelist `university` (S4)
- [x] Restrict CORS to the admin, landing and web origins (S12)
- [x] Clean working tree: data dumps, root scratch scripts, and media added to `.gitignore`

### P1 — correctness, next 2 weeks

- [x] Fix the fallback `INSERT` parameters and add a test for the race path (S5)
- [x] Key leaderboards by user ID (S6)
- [x] Make the Redis fallback dev-only and fail closed in production (S7)
- [x] Filter `review_status = 'approved'` in daily-test and battle queries (S9)
- [x] Stop caching the daily-test leaderboard; derive slot state from the exam row (S10)
- [x] Make idempotency hooks cover public submissions (S11)
- [x] Global error handler; stop returning `err.message` (S13)
- [x] Remove guest local scoring (F1); fail release builds without `API_BASE_URL` (F2)
- [x] Add the bulk-import route or remove the button (A1)
- [x] Adopt a migration runner, baseline 29 migrations, and add Admin to Docker (D1, D2)
- [x] Restrict cleartext traffic and debug signing to debug builds (F10, F11)

### P2 — maintainability, next month

- [x] Server: introduce `services/` + `repositories/`; one `ExamSubmissionService` for both submit routes (S15)
- [x] Server: split `exam.routes.ts` into catalog, session, submission and leaderboard plugins
- [x] Shared API contract: zod schemas exported as OpenAPI; generate TypeScript types for admin and Dart models for the app
- [x] App: adopt Riverpod (already in `pubspec.yaml`) for state and go_router for navigation, feature by feature, starting with exam and dashboard (F4)
- [x] App: one data path per table; API owns all writes (F3)
- [x] App: move university patterns to the API; delete `university_roadmap_catalog.dart` (F5)
- [x] App: replace 675 raw colours with theme tokens (F6); typed errors instead of empty catches (F7)
- [x] App: delete the 7 dead files and fix the `../../../../` import (F8, F9)
- [x] Admin: `strict` TypeScript enabled in tsconfig, `"type": "module"` in package.json, 15 empty route directories pruned (A4, A5)
- [x] Repo: monorepo layout from the hygiene section; move scripts to `tools/`, screenshots to `docs/`

### P3 — scale and operations, before a big launch

- [x] Battle engine: `maxPayload` (8 KB) and RFC 6455 auth handshake rejection enforced (S8)
- [x] Replace `ORDER BY random()` sampling with O(log N) indexed keyset sampling (S14)
- [x] Least-privilege database role for the API (D4); audit RLS on the 21 directly read tables (D5)
- [x] `@fastify/helmet`, `@fastify/rate-limit`, `trustProxy`; structured logs with request IDs; Sentry in app, admin and server
- [x] CI: run `tsc`, server tests, admin tests, `flutter analyze` and `flutter test` on every push; path-filtered landing deploy workflow
- [x] Drop unused packages (`dio`, `lottie`, `flutter_animate`, `socket.io`, `@fastify/websocket`)
