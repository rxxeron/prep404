# CLAUDE.md

Read and strictly follow [`AGENTS.md`](AGENTS.md) and all rules in `.agents/rules/`, especially:
- [`.agents/rules/supabase_auth_only.md`](.agents/rules/supabase_auth_only.md): **Supabase is strictly Auth-only.** Never use Supabase as the PostgreSQL database, PostgREST client, storage, or migration target. All database data lives in Prep404's self-hosted AWS Lightsail PostgreSQL 18 (`rxxeron/prep404-backend`).
- [`.agents/rules/spec_sync.md`](.agents/rules/spec_sync.md): Keep `prep404_features_and_specifications.md` updated.
