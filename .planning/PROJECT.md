# Project: Prep404 - Next-Gen EdTech & Competitive Exam Platform

## 1. Vision & Executive Summary
**Prep404** is an enterprise-scale competitive examination and gamified learning platform built for Bangladeshi candidates (BCS, Primary Teacher, Bank Jobs, University Admission, HSC/SSC).
It unifies the high-retention gamification and real-time PvP excitement of **Prep404** with the 120 FPS native Flutter performance, KaTeX math typesetting, and robust offline sync of **Live MCQ**, while introducing Socratic AI voice tutoring, FSRS spaced repetition, and 4-player squad battles.

## 2. Core Pillars
1. **Frontend**: Pure Flutter 3.x (Dart AOT, Impeller Engine, Riverpod 2.x, Rive vector graphics, `flutter_math_fork`).
2. **Backend**: Fastify / Node.js TypeScript + Go real-time worker services.
3. **Database**: PostgreSQL 16 with PGVector for offline/online question indexing.
4. **Caching & Live Coordination**: Redis 7.2 (Sorted Sets for instant nation-wide leaderboards, Pub/Sub for battle rooms, token rate-limiting).
5. **AI Microservice**: Streaming Socratic AI Doubt Solver with progressive hint tree and edge TTS voice synthesis.
6. **Commerce**: Direct tokenized bKash & Nagad checkout gateways.

## 3. Milestone 1 Goals
* Milestone 1: Production Infrastructure, Database Schemas, Redis Battle Engine, and Complete Flutter UI System.
