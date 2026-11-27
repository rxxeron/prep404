---
title: Group 18 Admin Tabs into 4 Workspaces
date: 2026-11-04
priority: high
category: admin-ui
---

# Group 18 Admin Tabs into 4 Workspaces

## Objective
Replace the flat, overwhelming 18-tab sidebar in `admin/src/app/page.tsx` with a clean, structured workspace navigation hierarchy inspired by Retool and Canvas.

## Target Structure
1. **Academics & Curriculum**
   - Question Studio (`authoring`)
   - Question Bank (`pool`)
   - Universities & Schools (`universities`)
   - Content Coverage (`coverage`)
2. **Exam Operations**
   - Exam Operations & Schedule (`exams`)
   - Exam Results & Telemetry (`telemetry`)
   - Push Notifications & Alerts (`notifications`)
3. **Learners & Moderation**
   - Learners Directory & History (`learners`)
   - Question Review Queue (`review`) — *with live pending count badge*
   - Learner Support Cases (`support`) — *with open case count badge*
   - Question Feedback Reports (`reports`)
   - AI Tutor Response Reports (`aiReports`)
   - Player Battle Conduct Reports (`battleReports`)
4. **Platform & Governance**
   - Staff Access & Roles (`staff`)
   - Audit Log (`audit`)
   - System Health (`health`)
   - Exam Incidents Log (`incidents`)
   - Learning Analytics (`analytics`)

## Implementation Requirements
- Support collapsible sections with persistent state in `localStorage`.
- Maintain full URL routing and deep links (`adminPathForTab`).
- Include active state indicators, hover styles, and live count badges for pending review queues.
