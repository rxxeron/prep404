# Prep404 Threat Model & Attack Classes (`ATTACK-CLASSES.md`)

This document catalogs the concrete attack classes against Prep404's 7-service Fastify backend, PostgreSQL/Supabase database, Redis layer, WebSocket PvP battle gateway, and AI inference fleet, mapped directly to code-verified mitigations in the repository.

---

## 1. PII Leakage to LLM Backends & Logs
- **Threat**: Learners pasting personal emails or Bangladeshi mobile numbers (`+8801...` / `01[3-9]...`) into AI doubt-solver attempts, AI mentor chat, or AI response reports, leaking PII into local (Lab PC Ollama) or cloud (Gemini / Groq / OpenAI-compatible) model prompts, telemetry, or moderation queues.
- **Mitigation**:
  - A shared redaction utility, `microservices/prep404-ai-service/src/services/pii_redaction.ts` (`redactContactInfo` / `redactContactInfoDeep`), replaces email addresses and Bangladeshi phone numbers (`(?:\+?880|0)?1[3-9](?:[\s()-]*\d){8}`) with `[email redacted]` / `[phone redacted]`.
  - It is applied **before any LLM call**: the doubt-solver `studentAttempt` (`src/routes/ai.routes.ts`), and in AI mentor chat (`src/routes/ai_mentor.routes.ts`) the new message, the 12-message history window, the client-supplied `questionContext` / session context payload (recursively), and the RAG retrieval query that is embedded. The learner's original wording is kept only in their own chat history row.
  - Report text written to `ai_response_reports` is redacted with the same utility; for LLM responses the server-held copy is used, not client-supplied text.
  - LLM option payloads are reduced to letter + text (no `is_correct` flags), and hint output passes a server-side answer-leak guard (`src/services/answer_leak_guard.ts`) that blocks the correct option letter/text for L1/L2 and "the answer is X" statements for L3.
  - Telemetry (`ai_tutor_usage_daily`) stores only daily counters, never prompts or answers; rate-limit and report identifiers are SHA-256 hashes rather than raw user ids, tokens, IPs or emails. Cached responses for reporting (Redis, 24h TTL) store only the hashed learner id.

## 2. Rate-Limit Bypass, Abuse & Credential Stuffing
- **Threat**: Automated brute-forcing of staff credentials, AI hint quota exhaustion (including by rotating IPs or sharing one NAT/campus IP), or report spamming across concurrent requests (race-condition bypass on non-atomic counters).
- **Mitigation**:
  - Atomic Redis rate limiting (`checkRateLimit`, Lua `INCR` + `EXPIRE`) in each microservice's `src/redis/redis.service.ts`.
  - **AI hints are keyed by learner, not IP**: `/api/v1/ai/doubt-solver` requires a valid Supabase session (anonymous guest users included) unless `AI_DOUBT_SOLVER_REQUIRE_AUTH=false`, and limits 60 requests/minute keyed by `SHA-256("user:" + verified user id)`; only the unauthenticated opt-out falls back to `SHA-256("ip:" + client IP)`. Rotating IPs no longer resets a learner's quota, and learners behind one campus NAT no longer share one.
  - **Report abuse**: `/api/v1/ai/response-reports` requires a verified Supabase session, allows 10 reports/day per hashed user, and accepts either an authored hint (exact text match) or a `response_id` issued by the doubt-solver. A `response_id` is only reportable within 24h, only by the learner it was delivered to (hashed-user match), only for the same question, and only once (Redis `SET NX` claim).
  - Staff login (`/api/v1/staff/auth/login` and `/api/v1/staff/auth/google` in `microservices/prep404-auth-service/src/routes/auth.routes.ts`) enforces strict 8 attempts / 15-minute Redis rate limits and constant-time password verification (`burnStaffPasswordCheck`) to prevent user-enumeration timing attacks.
  - Legacy unverified OTP and social-token endpoints were removed (`auth.routes.ts`).

## 3. Exam Cheating, Answer-Key Exfiltration & Replay
- **Threat**: Clients inspecting API responses for `correct_option`, replaying submissions to inflate scores/ranks, or submitting impossible completion times.
- **Mitigation**:
  - **Answer-key stripping**: Public and dynamic exam payloads strip `correct_option` and answer explanations before sending snapshots to clients (`microservices/prep404-infra/db/migrations/20261030_question_answer_backend_only.sql`, `20261030_exam_snapshot_backend_only.sql`).
  - **Server-authoritative scoring & de-scrambling**: Dynamic exam sessions scramble option order per session, store the mapping server-side in Redis, and score strictly on the server in `microservices/prep404-exam-service/src/routes/exam_session.routes.ts`.
  - **Idempotency & single-attempt enforcement**: `exam_submissions` enforces unique partial indexes on `idempotency_key` and `(exam_id, user_id) WHERE is_practice = false` (`schema.sql`).

## 4. Direct Database / PostgREST Privilege Escalation
- **Threat**: Compromised or malicious client using the public Supabase `anon` key or a valid learner JWT to read other learners' submissions, device tokens, or mutate exam answers/subscriptions directly via PostgREST.
- **Mitigation**:
  - **Row-Level Security (RLS)**: Enabled across all learner-owned tables with both `PERMISSIVE` and `RESTRICTIVE` owner policies (`(SELECT auth.uid()) = user_id`) in `20261030_learner_identity_rls.sql`, `20261124_dynamic_platform_config_and_billing.sql`, and `20261209_notification_rls.sql`.
  - **Backend-only tables**: `exam_submission_answers`, `practice_attempts`, `exam_session_telemetry`, `learner_analytics_events`, `ai_tutor_usage_daily`, `battle_rooms`, `battle_reports`, `learner_support_requests`, and `notification_events` revoke all `PUBLIC`/`anon`/`authenticated` privileges.
  - **Least-privilege DB role**: `prep404_api_role` (`20261031_least_privilege_api_role.sql`) grants only DML (`SELECT, INSERT, UPDATE, DELETE`) and revokes `CREATE` on `public` (no DDL/DROP).

## 5. Staff Audit Log Tampering & Session Persistence
- **Threat**: A compromised staff account deleting or editing `staff_audit_logs` to cover tracks, or continuing to use a stolen JWT after account suspension/password reset.
- **Mitigation**:
  - **Append-only audit log**: Database triggers `staff_audit_logs_no_mutation` and `staff_audit_logs_no_truncate` execute `public.reject_staff_audit_mutation()` (`20261030_staff_audit_append_only.sql`), blocking any `UPDATE`, `DELETE`, or `TRUNCATE`.
  - **Revocable staff sessions**: Every staff JWT carries a `sessionId` verified against Redis (`staff:session:<sha256>`) and a `sessionVersion` checked against `public.staff_members` in `requireStaffRole()` (`src/middleware/rbac.middleware.ts`).

## 6. Unauthenticated Diagnostics & Telemetry Abuse
- **Threat**: Unauthenticated callers querying internal Redis queue depths or triggering forced PostgreSQL batch flushes to cause write amplification / DoS.
- **Mitigation**:
  - `GET /api/v1/telemetry/status` requires authenticated staff RBAC (`super_admin`, `moderator`, `scheduler`, `support`) and `POST /api/v1/telemetry/flush` is restricted to `super_admin` (`microservices/prep404-analytics-notify-service/src/routes/telemetry.routes.ts`).

## 7. WebSocket Flooding & Multi-Session Spoofing (PvP Arena)
- **Threat**: Unauthenticated WebSocket connections holding open sockets, message-flooding battle rooms, or joining multiple concurrent sessions under one learner ID.
- **Mitigation**:
  - `microservices/prep404-battle-service/src/battle/real_battle.gateway.ts` enforces a 10-second `AUTHENTICATE` timeout with Supabase JWT verification, a per-socket message budget of `30 messages / 10 seconds` (closing with `4008`), and automatic replacement of any prior active socket for the same `userId` (`4009`).

## 8. Billing Spoofing & Webhook Forgery
- **Threat**: Learners auto-activating paid plans via sandbox checkout in production, reusing a valid bKash/Nagad `TrxID` across accounts, or forging payment webhooks.
- **Mitigation**:
  - `microservices/prep404-billing-service/src/routes/billing.routes.ts` forces `manual_trxid` mode in `NODE_ENV=production` unless `ALLOW_SANDBOX_BILLING=true`, rejects duplicate `provider_trx_id` submissions (`409 Conflict`), and verifies `/api/v1/billing/webhooks/:provider` using HMAC-SHA256 with `crypto.timingSafeEqual`.

## 9. Push Notification Open Redirect / Phishing
- **Threat**: Malicious or misconfigured push notification `externalUrl` redirecting learners to credential-harvesting domains.
- **Mitigation**:
  - `microservices/prep404-analytics-notify-service/src/routes/notification.routes.ts` validates all staff-dispatched `externalUrl` values against a strict HTTPS host allowlist (`prep404.com`, `www.prep404.com`, `fourzerofour.tech`, `www.fourzerofour.tech`).
