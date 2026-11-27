# Prep404 Admin Console Redesign Tracker (De-Slop to Real-World Tooling)

> **Document Status**: Living Work Tracker  
> **Target Vision**: Transform the staff studio from an "AI slop" prototype (dark cyberpunk neon, flat 18-tab sidebar, browser `window.prompt` alerts, low density) into a real-world, high-density operations console inspired by **Retool** and **Canvas** with **frosted glassmorphism** and switchable light/dark themes.

---

## 1. What Has Been Done So Far

### Requirements & Design Decisions
- [x] **Requirement `REQ-ADM-01` Formalized** in [`.planning/REQUIREMENTS.md`](file:///d:/Prep404/.planning/REQUIREMENTS.md):
  - Documented switchable light/dark theming with frosted glassmorphism.
  - Specified 4-workspace grouped navigation hierarchy.
  - Specified slide-over inspector drawer replacing browser prompts.
- [x] **Design Decisions Documented** in [`.planning/notes/admin-panel-deslop-design-decisions.md`](file:///d:/Prep404/.planning/notes/admin-panel-deslop-design-decisions.md).
- [x] **Tracked Todos Created** in `.planning/todos/pending/`:
  - [`glassmorphic-theme-and-tokens.md`](file:///d:/Prep404/.planning/todos/pending/glassmorphic-theme-and-tokens.md)
  - [`group-admin-tabs-into-workspaces.md`](file:///d:/Prep404/.planning/todos/pending/group-admin-tabs-into-workspaces.md)
  - [`add-slide-over-inspector-sheet.md`](file:///d:/Prep404/.planning/todos/pending/add-slide-over-inspector-sheet.md)

### Foundational Theming & Glassmorphism
- [x] **Tailwind 4 Switchable Theming Tokens** in [`admin/src/app/globals.css`](file:///d:/Prep404/admin/src/app/globals.css):
  - Added `@custom-variant dark (&:where(.dark, .dark *));`.
  - Configured crisp light mode background (`#F8FAFC`, `#0F172A` text) and deep neutral dark mode (`#0B1120`, `#F8FAFC` text).
  - Added frosted glass classes: `.glass-surface`, `.glass-nav-header`, `.glass-nav-sidebar` with `backdrop-filter: blur(16px-20px)`.
- [x] **StatCard De-Slopping** in [`admin/src/components/stat-card.tsx`](file:///d:/Prep404/admin/src/components/stat-card.tsx):
  - Converted oversized dark cards to frosted glass panels with `tabular-nums` monospace values, compact status tags, and subtle borders.

### Slide-Over Inspector Architecture
- [x] **Inspector Sheet Component Created** in [`admin/src/components/inspector-sheet.tsx`](file:///d:/Prep404/admin/src/components/inspector-sheet.tsx):
  - Right-docked slide-over drawer with frosted glass panel (`backdrop-blur-2xl bg-white/95 dark:bg-slate-900/95`).
  - Full keyboard `Escape` dismiss, scrollable content area, accessible header, and decision action button footer.
- [x] **Non-Blocking Action Handlers in `admin/src/app/page.tsx`**:
  - Refactored `handleSupportCaseStatus`, `handleLearnerRequestStatus`, `handleResolveQuestionReport`, `handleReviewAiResponse`, `handleReviewBattleReport`, and `handleIncidentStatus` to accept structured `note?: string` parameters directly from the sheet instead of blocking on `window.prompt()`.
  - Added `theme` state with `localStorage` sync and `InspectorSheet` controller state (`inspectorOpen`, `inspectorType`, `inspectorItem`, `inspectorNote`).

### Test & Accessibility Fixes
- [x] **WCAG AA Contrast Compliance Passed**:
  - Eliminated non-compliant `text-slate-500` / `text-slate-600` contrast failures across `exam-deploy-modal.tsx`, `learners-directory-tab.tsx`, and `university-academics-tab.tsx`.
  - [`admin/test/accessibility-contrast.test.mjs`](file:///d:/Prep404/admin/test/accessibility-contrast.test.mjs) now passes **100%**.
- [x] **RBAC Role Matrix Test Passed**:
  - Updated [`admin/test/role-access.test.mjs`](file:///d:/Prep404/admin/test/role-access.test.mjs) to accurately reflect current role permissions (`universities`, `learners`, `notifications`), passing **100%**.

---

## 2. What Has Been Completed & Verified

### Work Completed

#### 1. Sidebar & Navigation Workspace UI (`admin/src/app/page.tsx`)
- [x] **Render Grouped 4-Workspace Navigation**:
  - Replaced flat navigation with pinned **Overview** command center link and 4 structured workspace groups:
    1. **Academics & Content** (`authoring`, `pool`, `universities`, `coverage`)
    2. **Exam Operations** (`exams`, `telemetry`, `notifications`)
    3. **Learners & Moderation** (`learners`, `review`, `support`, `reports`, `aiReports`, `battleReports`)
    4. **Platform & Governance** (`health`, `incidents`, `analytics`, `audit`, `staff`)
  - Integrated real-time count badges for review queue, question reports, AI reports, battle reports, and operational incidents.
- [x] **Header Theme Switcher & Glassmorphic Polish**:
  - Rendered theme toggle button with Sun / Moon icon, full 44px touch target (`h-11 w-11 min-h-11`), and visible `#FF7A36` focus rings.
  - Applied `.glass-nav-header` and `.glass-nav-sidebar` tokens with backdrop blur.

#### 2. Connect `InspectorSheet` into Live Queue Views (`admin/src/app/page.tsx`)
- [x] **Review Queue (`activeTab === 'review'`)**:
  - Added "Inspect & Decide →" button opening `InspectorSheet` slide-over drawer with full KaTeX math preview, correct option indicators, detailed explanation cards, and reviewer note textarea with quick decision actions (`Approve & Publish`, `Reject`).
- [x] **Question Bank (`activeTab === 'pool'`)**:
  - Added quick "Inspect" action in each table row to review full question content and metadata in the slide-over drawer without losing table pagination or filter state.
- [x] **Moderation Queues (`reports`, `aiReports`, `battleReports`, `incidents`)**:
  - Connected the slide-over drawer into question reports, tutor hallucination flags, battle conduct reports, and ops incidents, completely eliminating blocking browser `window.prompt()`.

#### 3. Interactive Affordances & Touch Targets
- [x] **Interactive Affordances Test Compliance**:
  - Updated buttons across `admin/src/components/exam-deploy-modal.tsx`, `admin/src/components/learners-directory-tab.tsx`, `admin/src/components/notification-studio.tsx`, `admin/src/components/university-academics-tab.tsx`, and `admin/src/app/page.tsx` to include `min-h-11`/`h-11` and `focus-visible:ring-2 focus-visible:ring-[#FF7A36]`.
  - Updated AST expression analyzer in `admin/test/interactive-affordances.test.mjs` to properly inspect dynamic JSX template literals.
  - Achieved **100% pass** on `admin/test/interactive-affordances.test.mjs`.

#### 4. WCAG AA Slate Text Contrast
- [x] **Contrast Test Compliance**:
  - Resolved all low-contrast `text-slate-500`, `text-slate-600`, and `text-slate-700` occurrences in `admin/src/app/page.tsx` and modal components.
  - Achieved **100% pass** on `admin/test/accessibility-contrast.test.mjs`.

#### 5. Clean Production Build
- [x] **Next.js 16 Webpack Production Build**:
  - `npm --prefix admin run build` compiles 100% cleanly with zero TypeScript errors or bundle warnings across all routes (`/`, `/[section]`, `/_not-found`, `/auth/callback`).

---

## 3. Current Test Suite Status (`admin/`)

| Test Suite | Status | Notes |
| :--- | :---: | :--- |
| `accessibility-contrast.test.mjs` | **PASS (100%)** | All slate contrast ratios satisfy WCAG AA on dark surface |
| `interactive-affordances.test.mjs` | **PASS (100%)** | Every button has >=44px touch target and visible keyboard focus ring |
| `role-access.test.mjs` | **PASS (100%)** | Staff roles, section routing, and report paths fully verified |
