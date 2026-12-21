# Phase 01: Core Architecture, Database, Redis & Real-Time Engine Specification

## 1. Objective
Establish the foundational production backend, database persistence, Redis real-time caching, WebSocket battle engine, and complete application flow architecture.

---

## 2. Technical Requirements

### 2.1. Self-Hosted PostgreSQL Persistence Layer (AWS Lightsail — Zero Supabase DB)
* **Strict Rule**: All tables and schemas live on Prep404's **self-hosted PostgreSQL 18** cluster (`rxxeron/prep404-backend`). **Supabase is strictly Auth-only** and must NEVER be used for PostgreSQL databases, PostgREST, storage, or migrations.
* **Requirement**: Multi-tenant schema-per-service relational model supporting high-throughput exam submissions, 100k+ question banks with KaTeX and taxonomy tags, and historical attempt analytics.
* **Tables**:
  * `users`: Authentication, profile, institutional affiliation, XP, league tier.
  * `leagues`: 7 Greek tiers (Alpha to Omega) with weekly promotion/relegation thresholds.
  * `subjects` & `topics`: Hierarchical syllabus curriculum (BCS, Primary, Admission, Bank).
  * `questions`: KaTeX LaTeX questions, options, difficulty rating, explanation, Socratic hints.
  * `exams`: Scheduled live exams, model tests, routine quizzes, speed sprints.
  * `exam_submissions`: Candidate answers, scores, negative marks, completion duration.
  * `battle_rooms`: Real-time PvP records, participants, winners, XP rewards.

### 2.2. Redis 7.2 In-Memory Coordination Layer
* **Requirement**: Sub-millisecond latency for live leaderboards, battle room orchestration, and session locks.
* **Key Architecture**:
  * **Leaderboard**: Redis Sorted Sets (`ZSET`). Keys: `leaderboard:global:<exam_id>`, `leaderboard:league:<tier_name>`. Uses `ZADD` with candidate scores and `ZREVRANGE` for instant top-100 pagination.
  * **Matchmaking Queue**: Redis Lists & Sets (`LPUSH`, `RPOPLPUSH`, `SADD`). Keys: `queue:battle:<track>:1v1`, `queue:battle:<track>:squad`.
  * **Active Session Lock**: String with TTL (`SET <user_id>:session <device_id> EX 86400 NX`). Prevents concurrent logins across multiple devices.
  * **Rate Limiting**: Sliding window counter via Redis hash for OTP attempts (`otp:rate:<phone>`).

### 2.3. Real-Time WebSocket Battle Gateway
* **Requirement**: Bidirectional socket handling synchronized 15-second round timers, real-time score updates, and disconnections.
* **Protocol**: Socket.IO / Engine.IO v4 over WebSocket.
* **Heartbeat & Reconnection**: 25-second ping interval, 5-second disconnect grace period before auto-forfeit.

---

## 3. Success & Verification Criteria
1. Full SQL migration executable without errors in PostgreSQL 15+.
2. Redis service manages leaderboard insertions and queries in under 5ms.
3. WebSocket server accepts connections, matches two players, executes question rounds, and terminates cleanly.
4. UI Specification details every state, screen transition, and design token.
