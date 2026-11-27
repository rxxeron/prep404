# Roadmap: Prep404 Competitive Exam Platform

## Phase Overview

- [x] **Phase 00: Competitive Target Deconstruction & Reverse Engineering**
  - Dissect Prep404 (`com.prep404.main`) Hermes bundle, routes, and anti-cheat.
  - Dissect Live MCQ (`com.livemcq.livemcq`) Dart AOT binary, Athena analytics, and assets.
  - Extract network schemas, endpoints, and register calling conventions.

- [x] **Phase 01: Core Architecture, Database, Redis & Real-Time Engine** (Completed)
  - Deliver production PostgreSQL schema (users, questions, exams, submissions, leagues).
  - Implement Redis 7.2 layer (Sorted Sets leaderboard, Pub/Sub matchmaking, session lock).
  - Implement real-time WebSocket battle server (1v1, 2v2 Squads, 15-second round timers).
  - Full UI Design System contract and screen navigation flow architecture.

- [x] **Phase 02: Flutter UI & High-Performance Client Implementation** (Completed)
  - S-Curve Practice Map roadmap with bezier paths, stars, and FSRS spaced repetition alert badges.
  - Native KaTeX question viewer with formula parsing and choice states.
  - Live PvP Battle interface with synchronized opponent scorecards and round timers.
  - Socratic AI Doubt Solver bottom sheet with progressive hint streaming.
  - Athena Intelligence dashboard with animated radial readiness gauge and 52-week heatmap.
  - Integrated 4-tab shell with Material 3 navigation.

- [ ] **Phase 03: Offline Sync, MFS Payments & Production Hardening**
  - Offline question bank caching with SQLite/Isar and conflict-free sync.
  - bKash & Nagad automated checkout webhook processors.
  - Security, screen capture watermarking, and tamper detection.

- [~] **Phase 04: Admin Operations, Analytics & Tracking**
  - See [Admin Panel, Metrics, and Tracking Plan](./ADMIN-PLAN.md) for scope and task status.
  - Replace fabricated admin KPIs with database-backed metrics. (Complete.)
  - Deliver an operational overview, curriculum-backed authoring, searchable/paginated questions, authenticated exam results, and atomic exam creation. (Initial increment complete.)
  - Build content review, exam operations, learner outcomes, support workflows, AI oversight, and auditability in tracked increments.
