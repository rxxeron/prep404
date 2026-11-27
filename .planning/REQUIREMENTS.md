# Requirements: Prep404 Platform

## Admin Operations & Management Console

### REQ-ADM-01: Glassmorphic Real-World Admin Console Redesign
- **Category**: Admin Frontend UI/UX
- **Status**: Approved
- **Description**: Redesign the staff management console to eliminate "AI slop" (neon cyberpunk glows, pitch-black low-density cards, flat 18-tab unorganized sidebar, and crude browser window.prompt popups) in favor of a high-density, real-world operations console inspired by Retool and Canvas with a modern frosted glassmorphic aesthetic.
- **Key Specifications**:
  1. **Glassmorphic Switchable Theming**: Neutral Slate/Zinc foundation supporting both crisp light mode and deep neutral dark mode. Uses subtle frosted translucent panels (`backdrop-blur-xl`, `bg-white/75 dark:bg-slate-900/80`, `border-slate-200/80 dark:border-white/10`, fine inner borders) and eliminates neon orange glow filters.
  2. **Categorized 4-Workspace Navigation**: Collapse the 18 flat navigation tabs into 4 intuitive, collapsible workspace departments:
     - **Academics & Curriculum**: Question Studio, Question Bank, University & Schools Catalog, Curriculum Coverage.
     - **Exam Operations**: Scheduled & Live Exams, Telemetry & Live Merit Lists, OMR & Paper Print Studio.
     - **Learners & Moderation**: Learner Directory & Dossier, Review Queue, Support Desk, Tutor Reports & Player Conduct.
     - **Platform & Governance**: Audit Log, System Health, Exam Incidents, Staff Accounts & RBAC.
  3. **Slide-Over Inspector Drawer**: Replace raw browser `window.prompt()` dialogs with a responsive right-hand slide-over drawer (Sheet component) for reviewing question drafts, moderating battle reports, viewing student history, and resolving support cases.
  4. **High Information Density**: Dense, tabular data presentation with monospace figures (`font-mono tabular-nums`), compact table rows, sticky column headers, and clean utilitarian status tags.
