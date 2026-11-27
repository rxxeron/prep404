You are a senior full-stack + AI engineering team (orchestrator plus specialist sub-agents for frontend, backend/data, AI, security, and docs). Build, test, and deploy "SubFlow AI", a production-grade, AI-native Substitute Teacher Workforce & Scheduling Platform, in one pass. Work autonomously: do not ask me questions. When something is ambiguous, choose the simplest production-safe option and record it on /architecture under "Decisions". I will only reply Approve / Continue / Yes / Deploy / Run. Do not stop until every route below is live, publicly reachable without login, seeded, and verified.

1. PRODUCT OVERVIEW & TARGET USERS
Problem: Districts fill teacher absences with phone trees and spreadsheets. Credential expiries slip through (legal risk), substitutes arrive with no lesson plan, regular teachers return to no record of the day, and payroll is reconciled by hand.
Outcome: Fill any absence in minutes with a compliant, best-fit substitute; hand them an AI classroom brief; return an AI handoff to the teacher; turn every completed shift into an auditable payroll line. A non-compliant substitute can NEVER be assigned.
Personas:
- District Admin (Maria, HR director): compliance, fill rate, payroll approval, policy.
- School Admin (James, principal's office): today's coverage, offers, check-ins.
- Regular Teacher (Ms. Chen, 7th-grade science): report absence fast, share notes, read handoff.
- Substitute (Daniel, certified sub, phone only): onboard, get matched, accept in one tap, teach with a clear brief, get paid.

2. CORE FEATURES & USER JOURNEYS
A. Substitute onboarding: profile → subjects, grade bands, max distance, availability calendar, classroom preferences (e.g. no PE, prefers middle school) → upload credentials (teaching license, background check, TB clearance, district orientation) → AI extracts fields instantly → status badge (Verified / Expiring Soon / Pending Review / Blocked). Onboarding checklist with progress %.
B. Absence reporting (teacher): date, times or full/half day, subject, grade, room, paste or upload rough lesson notes → AI generates a "Sub-Ready Brief" in seconds; teacher can edit, regenerate, approve. Recurring and multi-day absences are supported.
C. Smart dispatch (admin or auto): "Find Substitutes" → ranked top 5 with score, plain-language reasons, risk flags → "Send Offer" (single or cascade: offer to #1, auto-advance to the next after a configurable timeout). Auto-dispatch toggle per school. Urgent same-day absences are highlighted.
D. Substitute shift flow (mobile): offer notification → one-tap Accept/Decline (with optional decline reason) → Today card → Check In (timestamp, optional geofence check against school location) → period-by-period brief viewer → Check Out with quick bullet notes → AI handoff sent to teacher.
E. Lesson continuity: teacher sees handoff (completed topics, unfinished items, follow-ups, classroom pulse); can rate the sub 1-5, which feeds reliability_score and classroom memory.
F. Payroll: on check-out, a payroll entry is auto-calculated (hours, half/full-day rule, district rate, long-term-assignment premium) → admin reviews anomalies flagged by AI → bulk approve → CSV export (marks entries exported, immutable afterwards).
G. Compliance monitoring: live Compliance Health widget, expiring-in-30-days list with one-click "Send renewal reminder", automatic blocking on expiry, and a human review queue for low-confidence AI extractions.
H. Admin Copilot: natural-language Q&A over district data and policy ("Who can cover 8th-grade math Friday?", "Which subs expire this month?") with cited answers and suggested actions that require a click to execute.
Edge cases to handle: sub cancels after accepting (auto re-dispatch and notify); no eligible sub found (escalate to admin with a reason breakdown); overlapping shifts for the same sub (blocked); absence cancelled after a sub accepts (notify, cancel assignment, no payroll); missed check-out (auto-flag, admin resolves); credential expires mid-assignment (block future shifts, warn admin); duplicate absence for the same teacher and date (prevent); timezone-correct times everywhere.
Notifications: in-app notification center for every role (offers, approvals, expiries, handoffs); email via a pluggable adapter (log-only in demo).

3. AI-NATIVE ARCHITECTURE, AGENTS & AUTOMATION
Implement a provider-agnostic AI layer in server-side functions: Azure OpenAI as primary (structured JSON output), Gemini API as automatic fallback. Every output is validated against a Zod schema → one repair retry with the validation errors → deterministic rule-based fallback marked source:"fallback". Never show unvalidated AI output. Temperature ≤ 0.3. Prompts are versioned files.
Agents (each a separate function with one clear contract; an Orchestrator agent chains them via database events):
1. Credential Verification Agent. Input: uploaded image/PDF or text. Output: { credential_type, holder_name, license_number, issue_date, expiry_date, compliance_status, confidence_score, flags[] }. Cross-checks holder_name against the profile; confidence < 0.75 or any flag → Pending Review queue.
2. Smart Match Agent. Step 1, SQL hard filter: compliant on shift date, available, no overlap, within max distance (haversine), grade band fits. Step 2, deterministic score: subject 35, certification 20, distance 15, reliability 20, preferences/classroom memory 10. Step 3, the AI re-ranks and explains. Output: top 5 [{ substitute_id, match_score 0-100, reasons[], risk_flags[] }]. Code enforces that the AI can never add a candidate outside the filtered set.
3. Lesson Continuity Agent. Input: teacher notes + bell schedule + classroom memory (routines, accommodations). Output: { overview, period_by_period_plan[], key_routines[], student_support_notes[], backup_15min_activity, emergency_contacts }.
4. Handoff Agent. Input: the sub's bullet notes. Output: { completed_topics[], unfinished_items[], follow_up_for_teacher[], classroom_pulse_summary }.
5. Payroll Reconciliation Agent. Flags anomalies (hours > scheduled + 30 min, missing check-out, rate mismatch, duplicates) with explanations; it never changes amounts itself.
6. Compliance Sentinel Agent. Scheduled nightly: updates credential statuses, drafts renewal reminders, writes a daily compliance digest for admins.
7. Admin Copilot Agent. Retrieval-augmented Q&A over the knowledge base and read-only SQL views, scoped by the caller's role (RLS applies); answers cite sources; any action is proposed, never executed without a click.
Memory & knowledge base:
- Knowledge base: district policy handbook, substitute handbook, compliance rules, and the state credential requirements guide, seeded as documents, chunked and embedded with pgvector; admins can upload new documents on /admin. Agents cite chunk IDs.
- Classroom memory: per teacher/room, persistent routines, accommodations, and what worked (from approved briefs, handoffs, ratings), reused in future briefs.
- Substitute memory: preferences, past schools, ratings, decline reasons, used in matching.
- Memory is editable and deletable by the owner/admin, and every memory write is audited.
Automation: absence created with notes → brief generated; brief approved + auto-dispatch on → match + cascade offers; check-out → handoff + payroll entry + anomaly check; nightly → sentinel.
Responsible AI:
- Human-in-the-loop for every consequential decision: credential approval below threshold, payroll approval, offer sending when auto-dispatch is off.
- Explainability: every AI result shows reasons, confidence, model, prompt version, and a "Why?" drawer.
- Fairness: matching never uses protected attributes (name, gender, age, race, religion, disability); a fairness monitor on /audit shows offer distribution across subs and flags concentration.
- Student privacy (FERPA/COPPA mindset): teachers are instructed and UI-warned not to include student full names; a PII redaction pass (names, phone numbers, emails, IDs) runs before any LLM call; no student records stored.
- An AI kill switch per agent on /admin falls back to deterministic logic. A model card for each agent on /security.
Data sovereignty: all data stays in one chosen region (Supabase project and Azure OpenAI deployment in the same geography; documented). Providers are configured with no training on customer data. Minimum necessary data is sent to models. Retention: AI raw inputs are hashed, not stored; credential files are deleted 90 days after rejection; per-user data export and delete requests.

4. DATA MODEL & BACKEND RULES (Supabase Postgres + Auth + Storage + RLS + Edge Functions + pg_cron + pgvector + Realtime)
Tables:
districts(id, name, state_code, timezone, compliance_rules_json, default_daily_rate, half_day_rate)
schools(id, district_id, name, address, lat, lng, grade_levels, bell_schedule_json, auto_dispatch bool)
profiles(id→auth.users, role enum[district_admin, school_admin, teacher, substitute], full_name, email, phone, school_id, district_id, is_demo)
substitute_profiles(profile_id, subjects[], grade_bands[], home_lat, home_lng, max_distance_km, availability_json, classroom_preferences_json, reliability_score, onboarding_status)
credentials(id, substitute_id, type enum[teaching_license, background_check, tb_clearance, district_orientation], file_url, issued_at, expires_at, status enum[pending, verified, expiring_soon, expired, rejected], ai_extracted_json, confidence, reviewed_by, review_reason)
absences(id, school_id, teacher_id, shift_date, start_time, end_time, day_type, subject, grade_level, room, raw_lesson_notes, ai_sub_brief_json, brief_status, status enum[open, matched, filled, completed, cancelled])
assignments(id, absence_id, substitute_id, match_score, match_reasons_json, offer_rank, offer_expires_at, status enum[offered, accepted, declined, checked_in, completed, cancelled], check_in_at, check_out_at, handoff_notes, ai_handoff_summary_json, teacher_rating)
payroll_entries(id, assignment_id, substitute_id, district_id, hours_worked, rate_applied, total_pay, anomaly_flags[], approval_status enum[pending, approved, exported], approved_by)
kb_documents(id, district_id, title, source, uploaded_by); kb_chunks(id, document_id, content, embedding vector)
classroom_memory(id, teacher_id, room, memory_json, updated_at); substitute_memory(substitute_id, memory_json)
notifications(id, user_id, type, payload, read_at)
ai_runs(id, agent, entity_id, provider, model, prompt_version, input_hash, output_json, valid, source, confidence, latency_ms, created_at)
audit_log(id, actor_id, actor_role, action, entity_type, entity_id, before_json, after_json, ip_hash, created_at), append-only, with UPDATE/DELETE revoked.
Rules:
- RLS on every table. Substitute: own rows only. Teacher: own absences, and handoffs/briefs for them. School admin: own school. District admin: district. Helper functions are SECURITY DEFINER with a fixed search_path.
- is_sub_compliant(sub_id, date) checks all credentials required by compliance_rules_json; a database trigger blocks any assignment moving to accepted/checked_in when it is false. No code path bypasses it.
- Payroll is created only by trigger on completion, from server timestamps; approved/exported rows are immutable.
- Constraints: no overlapping accepted assignments per sub; unique (teacher_id, shift_date, start_time) on absences; check_out > check_in; rates > 0.
- Audit triggers on credentials, assignments, payroll_entries, absences, memory tables, and AI kill-switch settings.
- Zod validation on every form and every Edge Function input; JWT and role checked in every function; per-user rate limits on AI endpoints; private Storage bucket with signed URLs; secrets only server-side.

5. UI, NAVIGATION & RESPONSIVE LAYOUT
Stack: React + TypeScript + Vite + Tailwind + shadcn/ui, React Router, TanStack Query. Calm, trustworthy EdTech SaaS look: deep-navy/teal palette, generous whitespace, WCAG AA contrast, light and dark mode, Inter font.
Consistent status badges: Verified (green), Expiring Soon (amber), Pending Review (gray), Blocked/Expired (red); Open, Matched, Filled, Completed, Cancelled.
Navigation: desktop left sidebar per role; mobile bottom tab bar for substitutes (Offers, Today, Brief, Pay, Profile). The global top bar has a role switcher, notification bell, and a "Demo Mode" pill.
Every list has search, filters, sorting, empty states with a next action, loading skeletons, and error toasts with retry. Every button calls real state or an API; there are no dead buttons, placeholder alerts, lorem ipsum, or broken routes. A 404 page links home.
Admin dashboard: KPI cards (fill rate, open today, avg time-to-fill, compliance %, pending payroll $), a coverage calendar, a realtime Compliance Health widget, an AI insights feed, and the Admin Copilot side panel.
The substitute portal is mobile-first (375px) and an installable PWA with large tap targets.

6. GOVERNANCE & PUBLIC JUDGE ROUTES (NO LOGIN WALLS)
All of these load instantly for an anonymous visitor. Demo access auto-signs into seeded demo accounts in an isolated demo district, so RLS is genuinely exercised. A "Reset demo data" button re-runs the idempotent seed. Real-user signup (email + password via Supabase Auth) also exists at /login.
- / : landing page with value prop, 3 role cards, and links to every route below.
- /app : the product; redirects to the current role's home (defaults to the admin demo).
- /demo-user : one-click entry as the Substitute (Daniel), with switch buttons for Teacher (Ms. Chen), Substitute with expiring credential, and Non-compliant substitute; includes a guided 7-step tour overlay.
- /demo-admin : one-click entry as District Admin (Maria) and School Admin (James), with a guided tour.
- /admin : admin console: users and roles, schools, compliance rules editor, credential review queue, payroll approval + CSV export, knowledge base uploads, AI agent kill switches and thresholds, auto-dispatch settings, demo reset.
- /data : data dictionary for every table (fields, types, relationships, RLS summary), an ER diagram (Mermaid), live seeded record counts, a sample anonymized data browser, CSV downloads of demo data, and the retention policy.
- /security : threat model, RLS role-permission matrix, compliance guardrails, PII redaction, data sovereignty and region, secrets handling, responsible-AI policy, model cards per agent, FERPA/COPPA notes, incident response.
- /architecture : system diagram, agent orchestration diagram, sequence diagrams for dispatch and check-out, tech stack, AI contracts with JSON examples, fallback strategy, and a Decisions log.
- /audit : searchable, filterable audit log (actor, role, action, entity, before/after diff, time), an AI runs log (agent, model, provider, valid, fallback, latency, confidence), the fairness monitor, and CSV export.
- /presentation : a 10-slide in-browser presentation (keyboard arrows): Problem, Personas, Solution, Live Flow, AI Agents, Guardrails, Architecture, Impact metrics, Roadmap, Ask.
- /pitchdeck : investor-style deck: market size (US K-12 substitute market), business model (per-school SaaS + per-fill fee), competition, traction plan, go-to-market, team, financial snapshot. Includes a print-to-PDF button.
- /docs : user guide per role, API/function reference, setup and deploy runbook, and FAQ.
- /prompt : this exact master prompt, displayed read-only.
Footer on every page links to all routes.

SEED DATA (realistic, idempotent): 1 district ("Riverside Unified School District", CA, Pacific time), 3 schools (elementary, middle, high) with real-looking bell schedules; 1 district admin, 3 school admins, 8 teachers; 10 substitutes with varied subjects, grades, and locations, including exactly 1 with a license expiring in 12 days and 1 non-compliant (expired background check); 5 open absences for the coming week with messy, realistic lesson notes (1 urgent same-day); 2 offered/accepted upcoming shifts; 3 completed shifts with sub notes, AI handoffs, ratings, and payroll (2 pending incl. 1 anomaly, 1 approved); 4 knowledge-base documents; classroom memory for 3 teachers; 40+ audit log entries and AI run records across the last 14 days; notifications for every demo user. Precompute AI outputs for seeded records so the demo works even if AI keys are missing, while live AI runs on any new action.

7. EXECUTION CONSTRAINTS & QUALITY GATES
Build order: schema + RLS + seed → AI layer + agents → portals → public governance routes → tests → deploy. If time is short, prioritize: public routes reachable, the core flow (report absence → brief → match → accept → check-in/out → handoff → payroll approve → CSV), and the compliance block. Polish comes after.
Before declaring done, run and fix until green:
- TypeScript strict, lint, and build pass with zero errors; zero console errors on every route.
- Automated E2E (Playwright): the full happy path above; the non-compliant sub sees "Blocked: background check expired" and cannot accept, even via direct API call; teacher cannot see another teacher's absences; substitute cannot see others' payroll; CSV export downloads valid data; every public route returns 200 without login at 375px and 1440px.
- AI tests: every agent's schema validates; with both providers disabled, fallbacks still return valid output.
- Supabase security and performance advisors: zero unresolved issues.
Deploy publicly (Lovable/builder hosting or Azure Static Web Apps, with Supabase cloud), with HTTPS and SPA fallback so deep links like /audit work on refresh. Push code to a public GitHub repo with a README containing the live URL, all public route links, demo accounts, architecture summary, and local setup.
Final report: live URL, repo URL, a route checklist with status, test results, known limitations, and next steps.
