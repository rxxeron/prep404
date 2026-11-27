---
title: Admin Panel De-Slop Design Decisions
date: 2026-11-04
context: Socratic exploration of admin console redesign from AI slop to real-world operations tooling
---

# Admin Panel De-Slop Design Decisions

## Context
Staff feedback indicated that the initial Next.js management studio felt like "AI slop" — exhibiting symptoms common to quick LLM prototypes:
- Cyberpunk dark palette with neon orange glows and oversaturated badges.
- Flat list of 18 uncategorized sidebar items without structural hierarchy.
- Low data density with excessive empty padding and tiny unreadable text (`text-[10px]`).
- Reliance on primitive browser `window.prompt()` modals for critical moderation actions.

## Decisions

### 1. Architectural & Visual Inspiration
- Modeled after **Retool** (data-dense, high-utility internal tools) and **Canvas** (academic and exam governance).
- Modernized with a tasteful **frosted glassmorphism** treatment (`backdrop-blur-xl`, translucent surface layers, crisp 1px borders) rather than opaque flat cards or neon gradients.

### 2. Switchable Theming
- Implemented switchable Light and Dark modes.
- Light mode: Professional off-white/slate foundation (`#F8FAFC`), crisp tabular borders, clear contrast.
- Dark mode: Deep neutral slate foundation (`#020617` / `#0F172A`), completely eliminating cartoonish neon glow effects.

### 3. Four Core Workspaces
The 18 loose navigation items are grouped into 4 distinct functional departments:
1. **Academics & Curriculum**: Question Studio, Question Bank, Universities & Schools, Coverage.
2. **Exam Operations**: Exam Schedule/Ops, Telemetry & Merit Lists, Push Notifications, OMR Print.
3. **Learners & Moderation**: Learners Directory, Review Queue, Support Desk, Reports.
4. **Platform & Governance**: Staff Access, Audit Log, System Health, Incidents, Learning Analytics.

### 4. Slide-Over Inspector Drawer (Sheet UI)
- All item inspections (questions, student profiles, support cases) and moderation actions (approving, rejecting, resolving) transition to a right-docked slide-over drawer.
- Eliminates browser popups and preserves staff filter and scroll state across reviews.
