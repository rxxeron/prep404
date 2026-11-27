---
title: Add Slide-Over Inspector Sheet
date: 2026-11-04
priority: high
category: admin-ui
---

# Add Slide-Over Inspector Sheet

## Objective
Eliminate all crude browser `window.prompt()` modals in `admin/src/app/page.tsx` (e.g., question rejection reasons, incident resolution notes, battle report dismissal notes) and replace them with a responsive, modern slide-over inspector drawer (Sheet UI) with frosted glass styling.

## Target Workflows
1. **Question Review Inspection**:
   - Selecting any row in the Review Queue opens the right-hand drawer displaying full KaTeX-rendered equations, choices, explanations, curriculum tags, and an in-drawer textarea for reviewer notes.
   - Action buttons: "Approve Question" (emerald) and "Reject with Feedback" (rose) rendered directly inside the sheet footer.
2. **Support Case & Incident Resolution**:
   - Slide-out panel displaying complete case metadata, audit timeline, and rich note capture.
3. **Learner Quick Dossier**:
   - Clicking a candidate in the Learners Directory or Leaderboard opens a summary sheet without forcing a full-page context switch.

## Design Specs
- Position: Fixed right-docked panel (`w-full max-w-xl`), slide-in animation (`translate-x-0`).
- Surface: Glassmorphic translucent surface (`bg-white/90 dark:bg-slate-900/90 backdrop-blur-2xl border-l border-slate-200/80 dark:border-white/10`).
- Backdrop: Subtle dimming backdrop (`bg-black/30 backdrop-blur-sm`).
- Accessibility: Escape key dismiss, focus trapping, and `aria-modal="true"`.
