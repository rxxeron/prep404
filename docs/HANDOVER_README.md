# Prep404 — React & TypeScript Architecture & Migration Blueprint
> **1:1 Direct Codebase Mapping from Flutter (`lib/`) to React & TypeScript**  
> *Target Stack: React Native + Expo (or React + Capacitor) • Fastify Backend • Next.js Admin*

---

## 1. Reality Check: The Exact Existing Prep404 Architecture

Prep404 is an admission preparation app for Bangladeshi candidates (Engineering, Medical, University General/GST, and Private Universities).

The core mobile application shell is built on **5 primary tabs** managed by `PrepBottomNavBar` in [`main_dashboard_screen.dart`](file:///f:/01_Development_Projects/Prep404/lib/features/dashboard/presentation/screens/main_dashboard_screen.dart), backed by explicit auxiliary routes in [`app_router.dart`](file:///f:/01_Development_Projects/Prep404/lib/core/routing/app_router.dart):

```
                                  MAIN DASHBOARD SHELL (PrepBottomNavBar)
       ┌───────────────────┬───────────────────┬────────────────────┬───────────────────┬───────────────────┐
       ▼                   ▼                   ▼                    ▼                   ▼                   ▼
    [TAB 0]             [TAB 1]             [TAB 2]              [TAB 3]             [TAB 4]            [AUXILIARY]
  🏠 HOME             🗺️ PLAN             📚 QUESTION BANK     📝 DAILY TEST       📜 HISTORY         ⚔️ BATTLE
PrivateUniDashboard  AdmissionHiking     Prep404QuestionBank   DailyExamArena      ExamHistory        BattleArenaView
- Uni Carousel       - Roadmap HUD Bar   - Subject Directory   - 10 AM-10 PM Slot  - Multi-Attempt    - 2-8 Player PIN
- Today Test Card    - 30/60/90 Horizon  - Varsity Archives    - Live Leaderboards   Snapshots        - 15s Round Blitz
- Countdown Ticker   - Pillar Filters    - Chapter Drills      - Model Catalogs    - Mistake Vault    - Dual Score HUD
- BANBEIS Profile    - Milestone Trail                         - Exam Runner       - Weak Topics
```

---

## 2. Screen-by-Screen Flutter to React & TypeScript Mapping

### **Tab 0: Home — Target University Dashboard**
* **Existing Flutter Code:** [`private_uni_dashboard_screen.dart`](file:///f:/01_Development_Projects/Prep404/lib/features/dashboard/presentation/screens/private_uni_dashboard_screen.dart), `dashboard_university_carousel.dart`, `dashboard_today_test_card.dart`.
* **Current Features:**
  * Top App Bar: Active Streak Fire Button (opens `StudyStreakModalContent`), Logo, Notification Bell with unread counter badge, User Profile Avatar.
  * Target University Carousel: Horizontal selector for target institutions (DU, BUET, Medical, BRAC, NSU, IBA, etc.).
  * Real-Time Slot Ticker: Calculates live admission window ("Opens in 04:12:30" or "Closes in 02:45:10" for the 10 AM - 10 PM daily slot).
  * Today's Live Test Card: Displays test title, total questions (25/50), duration, marks, negative marking penalty (`-0.25`), enrolled candidates count, and single-tap launch.
* **React + TypeScript Replacement:**
  * Component: `<HomeDashboardScreen />`
  * Hook: `useActiveUniversity()` + `useDailyExamSlot(activeUniKey)`
  * State: Zustand store syncing with `GET /api/v1/exam/daily-slot?university=:key`.

---

### **Tab 1: Plan — Admission Hiking Roadmap (The Animation Upgrade)**
* **Existing Flutter Code:** [`admission_hiking_roadmap_screen.dart`](file:///f:/01_Development_Projects/Prep404/lib/features/practice_map/presentation/screens/admission_hiking_roadmap_screen.dart), [`milestone_path_painter.dart`](file:///f:/01_Development_Projects/Prep404/lib/features/practice_map/presentation/widgets/milestone_path_painter.dart), `roadmap_milestone_node.dart`, `roadmap_summit_gate.dart`.
* **Current Limitations in Flutter:**
  * Uses a static `CustomPainter` drawing hardcoded cubic Bezier curves (`p0.dx, midY, p1.dx, p1.dy`).
  * All students with the same target varsity see the exact same rigid node sequence.
  * Touch detection is clunky; adding walking character animations or dynamic branching requires deep ticker controllers and math.
* **The React + TypeScript Upgrade (Exactly what you asked for):**
  1. **Dynamic SVG Trail with Animated Mascot:**
     * The trail is rendered via SVG `<path d={bezierCurveString} />`.
     * The Phoenix mascot follows the path smoothly using CSS `offset-path` or Framer Motion:
       ```tsx
       <motion.div
         style={{ offsetPath: `path("${trailSvgPath}")` }}
         animate={{ offsetDistance: `${(completedIndex / totalNodes) * 100}%` }}
         transition={{ type: "spring", stiffness: 45, damping: 12 }}
       >
         <PhoenixMascotAvatar isWalking={isAdvancing} />
       </motion.div>
       ```
  2. **Adaptive Per-Student Branching:**
     * The roadmap query passes the candidate's ID: `GET /api/v1/roadmap?university=buet&studentId=:id`.
     * If the student consistently fails *Vectors* or *Organic Chemistry* in daily tests or practice, the backend injects an adaptive 3-node **Restorative Loop** into their path.
     * High-performing candidates see fast-track summit shortcuts. Every student's journey visibly reflects their actual mastery.
  3. **Milestone Node Micro-Interactions:**
     * Tapping a node triggers a tactile spring bounce and opens `<MilestoneDetailsSheet />` showing chapter weightage, syllabus scope, and "Start 10-Question Drill".
     * Completing a node triggers a particle burst (`@tsparticles/react`) and unlocks the path to the next node.

---

### **Tab 2: Question Bank — Prep404 Hub**
* **Existing Flutter Code:** [`question_bank_screen.dart`](file:///f:/01_Development_Projects/Prep404/lib/features/question_bank/presentation/screens/question_bank_screen.dart), `subject_chapter_directory_screen.dart`, `university_detail_question_bank_screen.dart`.
* **Current Features:**
  * Two main tracks: **Subject/Chapter Directory** (NCTB Physics, Chemistry, Math, Biology, English) and **University Past Papers** (BUET, DU, Medical, Private Varsities).
  * 25,719+ scanned and categorized entrance exam questions.
* **React + TypeScript Replacement:**
  * Component: `<QuestionBankScreen />` with tab switcher `[Syllabus Chapters | Varsity Past Papers]`.
  * Virtualized list via `@tanstack/react-virtual` (or `@shopify/flash-list` in React Native) for zero lag when scrolling 500+ past year questions.

---

### **Tab 3: Daily Test — 10 AM to 10 PM Competitive Arena**
* **Existing Flutter Code:** [`daily_exam_arena_screen.dart`](file:///f:/01_Development_Projects/Prep404/lib/features/exam/presentation/screens/daily_exam_arena_screen.dart), `national_leaderboard_view.dart`, `university_leaderboard_view.dart`, `model_test_catalog_screen.dart`.
* **Current Features:**
  * Filter pills for active target universities (Engineering, Medical, DU KA, Private).
  * Real-time slot status with live countdown.
  * Segmented tabs: **Today's Live Test**, **National Leaderboard** (top percentiles, merit scores), and **Past Daily Exams**.
* **Exam Runner Screen:** [`live_model_test_screen.dart`](file:///f:/01_Development_Projects/Prep404/lib/features/exam/presentation/screens/live_model_test_screen.dart)
  * **Zen Focus Mode**: 1 question per screen with palette jump bar.
  * **Continuous Feed**: Paper-like scrollable question list.
  * **Software OMR Sheet (`software_omr_sheet_view.dart`)**: 4-bubble circular matrix (A, B, C, D) with 44x44px touch targets.
  * **KaTeX Formula Rendering (`katex_question_view.dart`)**: Complex math formulas ($\int$, fractions, chemical equations).
* **React + TypeScript Replacement:**
  * Replaces 1,200 lines of Flutter widget code with clean, modular React components:
    * `<DailyExamArena />`
    * `<LiveModelTestRunner />`
    * `<SoftwareOmrSheet />` (4-bubble grid with native touch handling)
    * `<KaTeXPreview />` (already battle-tested in `admin/src/components/katex-preview.tsx`!)

---

### **Tab 4: History — Exam History & Mistake Vault**
* **Existing Flutter Code:** [`exam_history_screen.dart`](file:///f:/01_Development_Projects/Prep404/lib/features/analytics/presentation/screens/exam_history_screen.dart), [`mistake_vault_screen.dart`](file:///f:/01_Development_Projects/Prep404/lib/features/analytics/presentation/screens/mistake_vault_screen.dart), `exam_script_review_screen.dart`.
* **Current Features:**
  * 4 analytical scopes: Overall Report, Daily Live Exams Journal, Varsity Specific Performance Matrix, and Question Bank Practice.
  * Immutable attempt snapshot retention (`questions_snapshot` JSONB).
  * Mistake Vault: Aggregates all missed (`outcome = 'wrong'`) and skipped questions, ranked by Deficit Impact Score (`wrongCount * 2 + skippedCount`).
  * Script Review: Step-by-step verified solution displays with student's marked answer vs. correct answer.
* **React + TypeScript Replacement:**
  * Component: `<ExamHistoryScreen />` and `<MistakeVaultScreen />`
  * Direct rendering of `questions_snapshot` using the shared `<KaTeXPreview />` component.

---

### **Auxiliary Feature: Real-Time 1v1 PvP Battle Arena**
* **Existing Flutter Code:** [`battle_arena_view.dart`](file:///f:/01_Development_Projects/Prep404/lib/features/battle/presentation/widgets/battle_arena_view.dart), `battle_controller.dart`.
* **Current Features:**
  * 6-digit room PIN matchmaking or public queue.
  * Room capacity: 2 to 8 players.
  * Synchronized WebSocket round progression (`/ws/battle`).
  * 15-second per question countdown timer, live dual-avatar score HUD, podium rewards.
* **React + TypeScript Replacement:**
  * Encapsulated in a single lightweight hook: `useBattleSocket(roomId)`.
  * Fastify server already broadcasts typed WebSocket payloads; React consumes them directly with zero serialization glue.

---

## 3. The Dual-Track Deployment Architecture

You asked: *"for major update i will go throught app stores but for minor uopdates or silly bugs i should provide immediate update"*.

Here is how this is set up:

```
                           Prep404 React Native (Expo)
                                       │
                 ┌─────────────────────┴─────────────────────┐
                 │                                           │
         [MINOR UPDATES & BUGS]                      [MAJOR RELEASES]
      - Typo in question or answer key            - New native camera scanner
      - KaTeX formula symbol fix                  - Biometric login addition
      - OMR bubble alignment tweak                - Yearly major rebranding
      - Hiking map animation polish               - Native bridge changes
                 │                                           │
                 ▼                                           ▼
       EXPO EAS UPDATE (OTA)                       APP STORE & PLAY STORE
      Command: `eas update`                       Command: `eas build`
      Live in: 15–30 seconds                      Live in: 24–72 hours review
      App Store Review: BYPASSED                  App Store Review: REQUIRED
```

* **Apple Guideline 3.3.2 & Google Play Policy:** Both stores explicitly allow dynamic JavaScript/asset bundle updates over-the-air, provided the fundamental nature of the app (an exam prep platform) does not change.

---

## 4. Shared Monorepo Structure (Eliminating Hardcoded Values)

Currently, your colors, strings, and types are hardcoded in multiple places. In the unified React monorepo:

```
Prep404/
├── packages/
│   ├── shared-types/             <-- Zod schemas shared by Server, Admin & Mobile
│   │   ├── exam.ts               <-- Exam, Submission, Question, Option, Snapshot
│   │   ├── roadmap.ts            <-- HikingNode, TrailBranch, TargetUniversity
│   │   └── battle.ts             <-- WebSocket events, RoomState, ScoreHUD
│   │
│   ├── ui-tokens/                <-- Single source of truth for design tokens
│   │   ├── colors.ts             <-- Tangerine (#F28C28), Deep Plum (#45204F), Cream (#FFF2DF)
│   │   └── typography.ts         <-- Anek Bangla, Noto Sans Bengali font scales
│   │
├── apps/
│   ├── mobile/                   <-- React + TypeScript (Expo / React Native)
│   │   ├── app/                  <-- (tabs)/home, plan, question-bank, daily-test, history
│   │   └── components/           <-- HikingRoadmap, OmrSheet, KaTeXView, BattleArena
│   │
│   ├── server/                   <-- Fastify 5 + TypeScript + Redis + Postgres (EXISTING)
│   ├── admin/                    <-- Next.js 15 + React 19 Staff Studio (EXISTING)
│   └── landing/                  <-- Next.js 15 Web Portal (EXISTING)
```

---

## 5. Summary of Why This Directly Solves Your Frustrations

1. **No More Hardcoded Values:** Every color, string, and API contract is imported from `@prep404/ui-tokens` and `@prep404/shared-types`.
2. **Truly Animated, Adaptive Hiking Map:** You replace a rigid 94-line Flutter canvas painter with a reactive SVG trail where the Phoenix mascot walks smoothly and each student gets a personalized path based on their real test mistakes.
3. **Instant Bug Fixes:** You no longer wait 3 days for Google Play review when a live test has a minor glitch; you push an OTA update in 30 seconds.
4. **Clean, Maintainable Code:** No more 12-level-deep Flutter widget trees. Everything is flat, modular React components driven by standard TypeScript hooks.
