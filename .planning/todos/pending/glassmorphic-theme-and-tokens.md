---
title: Implement Glassmorphic Switchable Enterprise Theme
date: 2026-11-04
priority: high
category: admin-ui
---

# Implement Glassmorphic Switchable Enterprise Theme

## Objective
Modernize the admin styling in `admin/src/app/globals.css` and layout components from the dark neon "AI slop" look into a high-density, professional Retool/Canvas-style glassmorphic console with switchable light and dark modes.

## Requirements
1. **Switchable Theming (Light & Dark)**:
   - Light Mode: Clean Slate neutral tones (`bg-slate-50/80`, card surfaces `bg-white/80`, borders `border-slate-200/80`, text `text-slate-900`, muted text `text-slate-500`).
   - Dark Mode: Deep neutral slate tones (`bg-slate-950/80`, card surfaces `bg-slate-900/80`, borders `border-white/10`, text `text-slate-100`, muted text `text-slate-400`).
   - Header toggle button with instant persistence in `localStorage` and system theme detection.
2. **Glassmorphic Surface Design**:
   - Subtle frosted glass panels with `backdrop-blur-xl` and translucent background fills (`bg-white/70 dark:bg-slate-900/70`).
   - Crisp 1px borders with specular reflection highlights (`border border-slate-200/80 dark:border-white/10`).
   - Subdued, professional accent colors (e.g. clean indigo/slate primary, emerald for live/success, amber for pending review, rose for critical incidents) — removing the oversaturated neon orange glow effects.
3. **High Information Density**:
   - Compact table rows (`py-2.5 px-4` instead of `py-5`), crisp font scaling, monospace tabular figures (`font-mono tabular-nums`).
   - Standardized input fields, select menus, and action buttons with consistent heights (`h-9` or `h-10`) and clean focus rings.
