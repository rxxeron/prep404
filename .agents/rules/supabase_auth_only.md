---
trigger: always_on
description: Strictly restrict Supabase to Authentication only; NEVER use Supabase for PostgreSQL, PostgREST, storage, or database migrations.
---

## Strict Architecture Rule: Supabase Is Auth-Only (Self-Hosted AWS PostgreSQL 18 Only)

Supabase MUST be used **exclusively for Authentication / Identity JWTs** (Google Sign-In OAuth/`idToken`, Email/Password sign-up & email verification, password reset, and `app_metadata` staff role claims).

### Strictly Forbidden
1. **NEVER use Supabase as the PostgreSQL database** in any app, service, script, migration, or tool.
2. **NEVER** point `DATABASE_URL`, connection poolers, SQL migrations, or seed scripts to `*.supabase.co` or `*.pooler.supabase.com`.
3. **NEVER** write or propose client/server code that calls `supabase.from(...)`, `supabase.rpc(...)`, `supabase.storage`, or Supabase Realtime Postgres listeners for application data (`lib/`, `prep404-admin`, `prep404-staff`, `prep404-mentor`, `prep404-pay`, `prep404-backend`).
4. **NEVER** rely on Supabase PostgREST or Supabase Dashboard RLS policies as the backend data access layer.
5. **NEVER** use Supabase MCP database tools (`execute_sql`, `apply_migration`, `list_tables`, etc.) against a Supabase Postgres database for Prep404 features.

### Required Architecture
1. **All PostgreSQL data lives in Prep404's self-hosted PostgreSQL 18 cluster on AWS Lightsail** (`rxxeron/prep404-backend`, managed via `db/migrations/*.sql` across schemas `identity`, `content`, `assessment`, `battle`, `progress`, `ai`, `billing`, `community`).
2. **All data reads and writes** from Flutter (`prep404`) and web portals (`prep404-admin`, `prep404-staff`, `prep404-mentor`, `prep404-pay`, `prep404-landing`) MUST go through the Fastify v2 API Gateway (`https://api.prep404.app/api/v2/*` / `/ws/v2/battle`), passing the Supabase Auth Bearer JWT for verification via JWKS/JWT secret.
3. **Only Auth calls** (`signInWithIdToken`, `signInWithOAuth`, `signUp`, `signInWithPassword`, `verifyOtp`, `resetPasswordForEmail`, `refreshSession`, `signOut`, and backend `auth/v1/admin/users` staff claims / `/_db_auth/*` Google OAuth) may touch Supabase.
