# Prep404 Agent Instructions

This repository houses the Prep404 Flutter application (`lib/`) and coordinates the Prep404 platform specifications (`prep404_features_and_specifications.md`) and `.agents/rules/`.

## Mandatory Non-Negotiable Rules

### 1. Supabase Is Strictly Auth-Only (NEVER Use Supabase for PostgreSQL)
- **Supabase is ONLY used for Authentication**: Google Sign-In (`google_sign_in` / OAuth), Email/Password sign-up with email verification, password reset, session refresh/sign-out, and JWT issuance (`app_metadata.prep404_staff_role`).
- **NEVER use Supabase for PostgreSQL**:
  - Do **not** call `.from(...)`, `.rpc(...)`, `.storage`, or Postgres Realtime on any Supabase client in `lib/` or any portal (`prep404-admin`, `prep404-staff`, `prep404-mentor`, `prep404-pay`).
  - Do **not** point `DATABASE_URL`, migrations, seeds, or queries to `*.supabase.co` / `*.pooler.supabase.com`.
  - All PostgreSQL tables, schemas, migrations, and queries live strictly in Prep404's **self-hosted PostgreSQL 18 on AWS Lightsail** (`rxxeron/prep404-backend`), accessed exclusively via `https://api.prep404.app/api/v2/*` (and `/ws/v2/battle`).
- Full rule: [`.agents/rules/supabase_auth_only.md`](.agents/rules/supabase_auth_only.md).

### 2. Specification Sync
- Whenever any feature, route, model, or architecture changes, update [`prep404_features_and_specifications.md`](prep404_features_and_specifications.md) per [`.agents/rules/spec_sync.md`](.agents/rules/spec_sync.md).

### 3. Knowledge Graph
- When `graphify-out/graph.json` exists, query via `graphify` first and run `graphify update .` after code changes per [`.agents/rules/graphify.md`](.agents/rules/graphify.md).
