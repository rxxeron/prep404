# Prep404 — Flutter to React + TypeScript + Expo Master Conversion Checklist
> **Target Platform: Expo SDK 52+ • Expo Router • TypeScript • NativeWind (Tailwind 4) • Zustand • TanStack Query**  
> *Audit Scope: 98 Files in `lib/` + `pubspec.yaml`*

---

## Architecture Overview

```
                                      PREP404 EXPO MONOREPO
┌──────────────────────────────────────────────────────────────────────────────────────────────────┐
│  apps/mobile/                                                                                    │
│  ├── app/                           <-- File-based routing (Expo Router)                         │
│  │   ├── _layout.tsx                <-- Root providers (QueryClient, Auth, Theme, i18n)         │
│  │   ├── (tabs)/                    <-- 5 Main Tabs (PrepBottomNavBar)                        │
│  │   │   ├── _layout.tsx            <-- Tab Bar container                                       │
│  │   │   ├── index.tsx              <-- Tab 0: Home / PrivateUniDashboard                       │
│  │   │   ├── roadmap.tsx            <-- Tab 1: Plan / AdmissionHikingRoadmap                    │
│  │   │   ├── question-bank.tsx      <-- Tab 2: Question Bank / Prep404                          │
│  │   │   ├── daily-test.tsx         <-- Tab 3: Daily Test / DailyExamArena                      │
│  │   │   └── analytics.tsx          <-- Tab 4: History / ExamHistory & MistakeVault             │
│  │   ├── battle/                    <-- 1v1 PvP Battle Arena                                    │
│  │   ├── exam/                      <-- Live Exam Runner & Script Review                         │
│  │   ├── auth.tsx                   <-- Phone OTP & Social Sign-In                              │
│  │   ├── onboarding.tsx             <-- Multi-step Academic Profiling & BANBEIS Search          │
│  │   └── profile/                   <-- Settings, Support, Subscription, Reports                │
│  │                                                                                               │
│  ├── src/                                                                                        │
│  │   ├── core/                      <-- Algorithms (FSRS), Network, Storage, Theme, i18n        │
│  │   ├── components/                <-- Reusable UI (KaTeX, OMR Sheet, BounceTap, Skeleton)     │
│  │   ├── features/                  <-- Feature-specific hooks, components & state stores       │
│  │   └── types/                     <-- TypeScript types & OpenAPI generated DTOs               │
│  │                                                                                               │
│  └── eas.json                       <-- Dual-Track CI/CD (EAS Update OTA + EAS Build Store)     │
└──────────────────────────────────────────────────────────────────────────────────────────────────┘
```

---

## Phase 0: Project Setup & Package Manifest

- [x] **0.1** Initialize Expo project with TypeScript template (`apps/mobile` directory initialized with `package.json`, `tsconfig.json`)
- [x] **0.2** Install Core Dependencies configured in `apps/mobile/package.json`:
  - Navigation: `expo-router`, `react-native-safe-area-context`, `react-native-screens`
  - State & Data: `zustand`, `@tanstack/react-query`, `zod`, `axios`
  - Styling: `nativewind@^4.0`, `tailwindcss@^3.4`
  - Animation & Gestures: `react-native-reanimated`, `react-native-gesture-handler`, `react-native-svg`
  - High-Speed Lists: `@shopify/flash-list`
  - Native Storage & Device: `react-native-mmkv`, `expo-secure-store`, `expo-haptics`, `expo-linking`, `expo-image`
  - Auth & Backend: `@supabase/supabase-js`, `@react-native-google-signin/google-signin`
  - Notifications: `expo-notifications`
  - Math & Typesetting: `react-native-math-view` or lightweight KaTeX SVG generator
- [x] **0.3** Configure `app.json` / `app.config.ts`:
  - Scheme: `prep404`
  - Android package: `com.rxxxeron.prep404`
  - iOS bundle identifier: `com.fourzerofour.prep404`
  - Plugins: `expo-router`, `expo-notifications`, `@react-native-google-signin/google-signin`
  - EAS Update channel: `production`
- [x] **0.4** Configure `tailwind.config.js` with Prep404 Brand Tokens (`warmTangerine: #F28C28`, `deepPlum: #45204F`, `softCream: #FFF2DF`, `goldenOrange: #E8A04B`, `darkPlumBg: #160D1A`, `darkSurface: #24142B`)

---

## Phase 1: Core Architecture & Services (`lib/core/`)

### A. Algorithms
- [x] **`lib/core/algorithms/fsrs.dart`** ➡️ `src/core/algorithms/fsrs.ts`
  - Converted `FSRSRating`, `FSRSCardState`, retrievability decay formula `R(t) = (1 + 19 * t / (81 * S)) ^ -0.5`, and 17 tuned weights `w` to pure TypeScript functions.

### B. Configuration & Environment
- [x] **`lib/core/config/app_config.dart`** ➡️ `src/core/config/env.ts`
  - Parse and validate `process.env.EXPO_PUBLIC_API_URL`, `EXPO_PUBLIC_SUPABASE_URL`, `EXPO_PUBLIC_SUPABASE_ANON_KEY`, `EXPO_PUBLIC_WS_BATTLE_URL` using a Zod schema. Eliminate hardcoded IP addresses.

### C. Errors & Logging
- [x] **`lib/core/errors/app_failure.dart`** ➡️ `src/core/errors/AppFailure.ts`
  - Implement discriminated union: `type AppFailure = NetworkFailure | ServerFailure | CacheFailure | AuthFailure`.
- [ ] **`lib/core/errors/app_logger.dart`** ➡️ `src/core/errors/logger.ts`
  - Standard logger wrapping `console.log` with `__DEV__` guard.

### D. Localization
- [ ] **`lib/core/localization/app_strings.dart`** ➡️ `src/core/localization/`
  - Extract the 27KB of inline strings into clean JSON files: `src/core/localization/en.json` and `src/core/localization/bn.json`.
  - Create `useAppTranslation()` hook with automatic locale persistence via MMKV.

### E. Models
- [x] **`lib/core/models/community_link.dart`** ➡️ `src/types/community.ts`
- [x] **`lib/core/models/exam_models.dart`** ➡️ `src/types/exam.ts` (`DailyExamDetails`, `StartedExamSession`, `ExamSubmissionResult`)
- [ ] **`lib/core/models/generated_contracts.dart`** ➡️ `src/types/generated/contracts.ts` (Auto-generated from OpenAPI spec)
- [x] **`lib/core/models/league.dart`** ➡️ `src/types/league.ts` (7 Greek tiers: Alpha to Omega, XP thresholds & badge assets)
- [x] **`lib/core/models/notification_model.dart`** ➡️ `src/types/notification.ts`
- [x] **`lib/core/models/question.dart`** ➡️ `src/types/question.ts` + `src/core/utils/shuffleOptions.ts` (Includes relational answer detection for "All of the above")
- [x] **`lib/core/models/university_target.dart`** ➡️ `src/types/university.ts` (Curriculums, Disciplines, Private Varsity configs)
- [x] **`lib/core/models/user_profile.dart`** ➡️ `src/types/userProfile.ts` (Zod schema and TypeScript interface)

### F. Network & State Stores
- [ ] **`lib/core/network/resilient_api_client.dart`** + **`lib/core/services/api_client.dart`** ➡️ `src/core/network/apiClient.ts`
  - Unified Axios instance with auto-retry, auth header injection, and NetInfo offline listener.
- [ ] **`lib/core/providers/app_providers.dart`** ➡️ `src/core/stores/`
  - `useAuthStore.ts` (Zustand: JWT token, session status, login, logout)
  - `useProfileStore.ts` (Zustand: UserProfile, academic targets, updateProfile)
  - `useThemeStore.ts` (Zustand: 'light' | 'dark', MMKV persisted)
  - `useLanguageStore.ts` (Zustand: 'en' | 'bn', MMKV persisted)

### G. Repositories
- [x] **`lib/core/repositories/exam_repository.dart`** ➡️ `src/core/services/examService.ts`
  - TanStack Query hooks: `useDailyExam()`, `useLiveModelTests()`, `useLeaderboard()`, `useSubmitExamMutation()`.
- [x] **`lib/core/repositories/institution_repository.dart`** ➡️ `src/core/services/institutionService.ts`
  - TanStack Query hooks: `useDivisions()`, `useDistricts()`, `useSearchInstitutions(query, eiin)`.
- [x] **`lib/core/repositories/university_repository.dart`** ➡️ `src/core/services/universityService.ts`
  - TanStack Query hooks: `usePrivateUniversities()`, `useAdmissionCycles()`.

### H. Core Services
- [x] **`lib/core/services/cache_service.dart`** ➡️ `src/core/services/storage.ts`
  - High-performance synchronous key-value caching using `react-native-mmkv` + `expo-secure-store`.
- [x] **`lib/core/services/supabase_service.dart`** ➡️ `src/core/services/supabase.ts`
  - Initialized `@supabase/supabase-js` client with MMKV auth session persistence.
- [ ] **`lib/core/services/fcm_service.dart`** ➡️ `src/core/services/notifications.ts`
  - Foreground & background push notifications using `expo-notifications`.
- [x] **`lib/core/services/telemetry_service.dart`** ➡️ `src/core/services/telemetry.ts`
  - Batch error reporting to `/telemetry/logs` + React Error Boundary integration.
- [x] **`lib/core/services/admission_plan_service.dart`** ➡️ `src/core/services/admissionPlanService.ts`
  - API query hook `useAdmissionJourney(uniKey, track, horizonDays)`.
- [x] **`lib/core/services/university_roadmap_service.dart`** ➡️ `src/core/services/roadmapService.ts`
  - Dynamic roadmap data query with active university synchronizer.
- [x] **`lib/core/services/question_report_service.dart`** ➡️ `src/core/services/questionReportService.ts`

### I. Common Components & Design System (`lib/core/widgets/`)
- [x] **`lib/core/widgets/prep_bounce_tap.dart`** ➡️ `src/components/common/PrepBounceTap.tsx` (Reanimated spring press + `expo-haptics`)
- [x] **`lib/core/widgets/prep_morph_submit_button.dart`** ➡️ `src/components/common/PrepMorphButton.tsx` (Pill -> Spinner -> Checkmark transition)
- [x] **`lib/core/widgets/prep_shake_error.dart`** ➡️ `src/components/common/PrepShakeView.tsx` (Horizontal error recoil)
- [x] **`lib/core/widgets/prep_skeleton.dart`** ➡️ `src/components/common/PrepSkeleton.tsx` (NativeWind pulse / Shimmer)
- [ ] **`lib/core/widgets/prep_staggered_list.dart`** ➡️ Replaced with Reanimated `entering={FadeInDown.delay(index * 60)}`
- [ ] **`lib/core/widgets/prep_state_views.dart`** ➡️ `src/components/states/` (`EmptyState.tsx`, `ErrorState.tsx`, `LoadingState.tsx`, `OfflineBanner.tsx`)
- [x] **`lib/core/widgets/prep404_logo.dart`** ➡️ `src/components/common/Prep404Logo.tsx`
- [x] **`lib/core/widgets/university_logo.dart`** ➡️ `src/components/common/UniversityLogo.tsx` (`expo-image` with cached fallback badges)
- [ ] **`lib/core/widgets/app_language_menu_button.dart`** ➡️ `src/components/common/LanguagePicker.tsx`
- [ ] **`lib/core/theme/animated_bubble_background.dart`** ➡️ `src/components/common/AnimatedBubbleBackground.tsx` (Reanimated sinusoidal float)

---

## Phase 2: Feature-by-Feature Conversion Checklist

### Feature 1: Authentication & Identity (`lib/features/auth/`)
- [x] **`auth_screen.dart`** ➡️ `app/auth.tsx`
  - Login / Register tabs, phone number input, Google Sign-in button, Guest Mode trigger.
- [x] **`auth_header.dart`** ➡️ `src/features/auth/components/AuthHeader.tsx`
- [x] **`otp_verification_card.dart`** ➡️ `src/features/auth/components/OtpVerificationCard.tsx`
  - 4-digit PIN box, 60s countdown timer, auto-paste clipboard detector, shake on error.
- [x] **`social_sign_in_buttons.dart`** ➡️ `src/features/auth/components/SocialSignInButtons.tsx`

---

### Feature 2: Onboarding & Academic Profiling (`lib/features/onboarding/`)
- [x] **`onboarding_flow_screen.dart`** + **`onboarding_controller.dart`** ➡️ `app/onboarding.tsx` + `useOnboardingStore.ts`
  - Multi-step wizard with back/forward animations and progress bar.
- [x] **`medium_selector_step.dart`** ➡️ `src/features/onboarding/components/MediumSelectorStep.tsx`
  - Bangla Medium, English Version, English Medium (CAIE/Edexcel), Madrasah Board.
- [x] **`university_selection_step.dart`** ➡️ `src/features/onboarding/components/UniversitySelectionStep.tsx`
  - Engineering, Medical, University General / GST, and Private University multi-selector.
- [x] **`academic_info_step.dart`** ➡️ `src/features/onboarding/components/AcademicInfoStep.tsx`
  - SSC/HSC passing years, GPA inputs, and board pickers.
- [x] **`searchable_institution_dropdown.dart`** ➡️ `src/features/onboarding/components/SearchableInstitutionModal.tsx`
  - Modal with debounced search indexing 39,223 BANBEIS institutions and EIIN numbers.

---

### Feature 3: Main Dashboard Shell & Home Tab (`lib/features/dashboard/`)
- [x] **`main_dashboard_screen.dart`** ➡️ `app/(tabs)/_layout.tsx`
  - Bottom Tab bar host with Top App Bar (Streak fire button, Logo, Notification bell, Profile avatar).
- [x] **`prep_bottom_nav_bar.dart`** ➡️ `src/features/dashboard/components/PrepBottomNavBar.tsx`
  - 5-tab custom navigation bar with active indicators and haptic feedback.
- [x] **`private_uni_dashboard_screen.dart`** ➡️ `app/(tabs)/index.tsx`
  - Target University Dashboard home view.
- [x] **`dashboard_university_carousel.dart`** ➡️ `src/features/dashboard/components/DashboardUniversityCarousel.tsx`
  - Horizontal target university switcher with countdown badges.
- [x] **`dashboard_today_test_card.dart`** ➡️ `src/features/dashboard/components/DashboardTodayTestCard.tsx`
  - Live test card with enrolled counter and live slot countdown ("Opens in HH:MM:SS").
- [x] **`dashboard_section_pattern_list.dart`** ➡️ `src/features/dashboard/components/DashboardSectionPatternList.tsx`
  - Section mark distribution cards (Higher Math, Physics, English).
- [ ] **`profile_settings_screen.dart`** ➡️ `app/profile/index.tsx`
- [ ] **`account_info_screen.dart`** ➡️ `app/profile/account-info.tsx`
- [ ] **`notification_center_screen.dart`** ➡️ `app/dashboard/notifications.tsx`
- [ ] **`notification_settings_screen.dart`** ➡️ `app/profile/notifications.tsx`
- [ ] **`learner_support_screen.dart`** ➡️ `app/profile/support.tsx`
- [ ] **`reported_questions_screen.dart`** ➡️ `app/profile/reported-questions.tsx`
- [ ] **`subscription_screen.dart`** ➡️ `app/profile/subscription.tsx`
- [ ] **`upgrade_screen.dart`** ➡️ `app/profile/upgrade.tsx`
- [ ] **`about_us_screen.dart`** ➡️ `app/profile/about-us.tsx`
- [ ] **`community_links_screen.dart`** ➡️ `app/profile/community.tsx`
- [ ] **`profile_dialogs.dart`** ➡️ `src/features/dashboard/components/ProfileDialogs.tsx`

---

### Feature 4: Plan — The Adaptive Hiking Roadmap (`lib/features/practice_map/`)
- [x] **`admission_hiking_roadmap_screen.dart`** ➡️ `app/(tabs)/roadmap.tsx`
  - 30/60/90-day horizon selector, preparation pillar filter tabs (All, Math, Physics, Chem, Bio, English).
- [x] **`roadmap_hud_bar.dart`** ➡️ `src/features/practice_map/components/RoadmapHudBar.tsx`
  - Altitude meter, progress %, active university badge, and quick stats.
- [ ] **`milestone_path_painter.dart`** ➡️ **REPLACED WITH DYNAMIC SVG TRAIL & MASCOT**
  - Path rendered via `react-native-svg` `<Path d={calculatedSvgPath} />`.
  - Phoenix Mascot animated along the path using `react-native-reanimated` spring physics.
  - Per-student adaptive branching: dynamically injects 3-node **Restorative Loops** for weak topics.
- [x] **`roadmap_milestone_node.dart`** ➡️ `src/features/practice_map/components/RoadmapMilestoneNode.tsx`
  - Completed (Tangerine with stars), Active (pulsing halo), Locked (cloud-covered).
- [x] **`milestone_details_sheet.dart`** ➡️ `src/features/practice_map/components/MilestoneDetailsSheet.tsx`
  - Bottom sheet showing chapter syllabus breakdown and "Start 10-Question Drill" CTA.
- [x] **`roadmap_summit_gate.dart`** ➡️ `src/features/practice_map/components/RoadmapSummitGate.tsx`
  - Unlocked composite mock test gate when chapter prerequisites are cleared.
- [ ] **`horizon_picker_sheet.dart`** ➡️ `src/features/practice_map/components/HorizonPickerSheet.tsx`
- [ ] **`university_track_picker_sheet.dart`** ➡️ `src/features/practice_map/components/UniversityTrackPickerSheet.tsx`

---

### Feature 5: Question Bank — Prep404 Hub (`lib/features/question_bank/`)
- [x] **`question_bank_screen.dart`** ➡️ `app/(tabs)/question-bank.tsx`
  - Segmented switcher: [Syllabus Chapters | Varsity Past Papers].
- [x] **`subject_chapter_directory_screen.dart`** ➡️ `app/question-bank/chapters.tsx`
  - Chapter cards with question counts and difficulty distribution.
- [x] **`university_detail_question_bank_screen.dart`** ➡️ `app/question-bank/university.tsx`
  - Filterable by admission year (e.g. BUET 2023, DU 2022) with virtualized scrolling (`FlashList`).

---

### Feature 6: Daily Test & Live Exam Runner (`lib/features/exam/`)
- [x] **`daily_exam_arena_screen.dart`** ➡️ `app/(tabs)/daily-test.tsx`
  - 10 AM–10 PM live slot card, university filter chips, national & varsity leaderboards.
- [x] **`model_test_catalog_screen.dart`** ➡️ `app/exams/catalog.tsx`
- [x] **`live_model_test_screen.dart`** ➡️ `app/exam/[slug].tsx`
  - Exam runner engine with anti-cheat session ID, auto-submit on timer expiry, dual-mode (Tactile OMR vs Paper Feed), and answer tracking.
- [x] **`katex_question_view.dart`** ➡️ `src/components/common/KaTeXQuestionView.tsx`
  - High-performance math formula renderer supporting Bengali stems and chemistry equations.
- [x] **`software_omr_sheet_view.dart`** ➡️ `src/features/exam/components/SoftwareOmrSheetView.tsx`
  - 4-bubble circular matrix (A, B, C, D) with 44x44px touch targets and instant selection feedback.
- [x] **`exam_timer_pill.dart`** ➡️ `src/features/exam/components/ExamTimerPill.tsx`
  - Sticky countdown timer that pulses crimson when under 5 minutes remain.
- [x] **`exam_score_card.dart`** ➡️ `src/features/exam/components/ExamScoreCard.tsx`
  - Result marksheet with exact -0.25 negative marking deduction, accuracy %, and estimated rank.
- [ ] **`exam_mode_selection_view.dart`** ➡️ `src/features/exam/components/ExamModeModal.tsx`
  - Toggle between Zen Focus Mode, Continuous Paper Feed, and Software OMR Sheet.
- [ ] **`exam_bottom_action_bar.dart`** ➡️ `src/features/exam/components/ExamBottomBar.tsx`
- [ ] **`exam_dialogs.dart`** ➡️ `src/features/exam/components/ExamDialogs.tsx` (Exit confirmation, submit prompt)
- [x] **`national_leaderboard_view.dart`** ➡️ `src/features/exam/components/NationalLeaderboardView.tsx`
- [x] **`university_leaderboard_view.dart`** ➡️ `src/features/exam/components/UniversityLeaderboardView.tsx`
- [ ] **`past_exams_view.dart`** ➡️ `src/features/exam/components/PastExamsView.tsx`
- [ ] **`daily_exam_live_card.dart`** ➡️ `src/features/exam/components/DailyExamLiveCard.tsx`
- [ ] **`daily_exam_university_filter.dart`** ➡️ `src/features/exam/components/DailyExamFilter.tsx`
- [ ] **`question_report_button.dart`** ➡️ `src/features/exam/components/QuestionReportButton.tsx`

---

### Feature 7: Analytics, Study Streak & Mistake Vault (`lib/features/analytics/`)
- [x] **`exam_history_screen.dart`** ➡️ `app/(tabs)/analytics.tsx`
  - Performance overview tab and historical submissions journal.
- [x] **`exam_script_review_screen.dart`** ➡️ `app/exam/review/[id].tsx`
  - Full question script review using persisted attempt snapshots (`questions_snapshot`).
- [x] **`mistake_vault_screen.dart`** ➡️ `app/exams/vault.tsx`
  - Weak topics ranked by deficit impact score (`wrong * 2 + skipped`), incorrect questions, and skipped questions.
- [x] **`study_streak_detail_screen.dart`** ➡️ `app/dashboard/streak-detail.tsx`
  - Monthly interactive streak calendar, freeze protection count, and longest streak badges.
- [x] **`readiness_gauge.dart`** ➡️ `src/features/analytics/components/ReadinessGauge.tsx`
  - Radial admission probability gauge rendered via `react-native-svg` or Skia.
- [x] **`study_heatmap.dart`** ➡️ `src/features/analytics/components/StudyHeatmap.tsx`
  - GitHub-style 52-week activity contribution grid.
- [ ] **`exam_history_components.dart`** ➡️ `src/features/analytics/components/ExamHistoryCards.tsx`

---

### Feature 8: 1v1 Real-Time PvP Battle Arena (`lib/features/battle/`)
- [x] **`battle_controller.dart`** ➡️ `src/features/battle/stores/useBattleStore.ts`
  - WebSocket connection manager for `/ws/battle`, room PIN matchmaking, round timers, and score synchronization.
- [x] **`battle_arena_view.dart`** ➡️ `app/battle/index.tsx`
  - Root switcher between Lobby, Active Duel, and Finished Podium.
- [ ] **`battle_idle_lobby_view.dart`** ➡️ `src/features/battle/components/BattleIdleLobby.tsx`
  - 6-digit PIN room creation, player capacity picker (2–8 players), and radar matchmaking animation.
- [x] **`battle_active_duel_view.dart`** ➡️ `src/features/battle/components/BattleActiveDuel.tsx`
  - Dual-avatar health/score HUD, 15-second round countdown bar, and synchronous question display.
- [x] **`battle_finished_view.dart`** ➡️ `src/features/battle/components/BattleFinishedView.tsx`
  - Winner podium, confetti explosion, XP gain, and rematch CTA.

---

### Feature 9: Socratic AI Doubt Solver & Practice (`lib/features/ai_tutor/`, `lib/features/practice/`)
- [x] **`ai_socratic_tutor.dart`** ➡️ `src/features/ai_tutor/services/socraticTutorService.ts`
  - Progressive hint delivery (`hint1`, `hint2`) and step-by-step verified explanations.
- [ ] **`dynamic_practice_view.dart`** ➡️ `src/features/practice/components/DynamicPracticeView.tsx`
  - Untimed, zero-penalty practice session with instant KaTeX solutions.

---

## Phase 3: Dual-Track Deployment & EAS Configuration

- [ ] **Configure `eas.json`**:
  ```json
  {
    "cli": { "version": ">= 12.0.0" },
    "build": {
      "development": { "developmentClient": true, "distribution": "internal" },
      "preview": { "distribution": "internal" },
      "production": { "channel": "production", "autoIncrement": true }
    },
    "update": {
      "production": { "channel": "production" }
    }
  }
  ```
- [ ] **Verify Instant Over-the-Air (OTA) Channel**:
  - Run `eas update --channel production --message "Hotfix: Fix negative marking round-off"`
  - Verify that mobile devices download the new bundle within 15–30 seconds without Google Play / App Store review.
- [ ] **Verify Store Build Pipeline**:
  - Run `eas build --platform android --profile production` to produce signed `.aab` for Google Play.
  - Run `eas build --platform ios --profile production` to produce signed `.ipa` for TestFlight / App Store.

---

## Verification & Parity Audit Matrix

| Module | Flutter Source File Count | React + Expo Target Components | Status |
| :--- | :--- | :--- | :--- |
| **Core Architecture** | 43 files | `src/core/` (Stores, Types, Network, i18n, Theme) | ⬜ Pending |
| **Auth & Onboarding** | 10 files | `app/auth.tsx`, `app/onboarding.tsx` + components | ⬜ Pending |
| **Dashboard & Profile** | 18 files | `app/(tabs)/index.tsx`, `app/profile/*` | ⬜ Pending |
| **Hiking Map (Animated)** | 8 files | `app/(tabs)/roadmap.tsx` + Dynamic SVG Mascot Trail | ⬜ Pending |
| **Question Bank** | 3 files | `app/(tabs)/question-bank.tsx` + FlashList | ⬜ Pending |
| **Exam Engine & OMR** | 16 files | `app/(tabs)/daily-test.tsx`, `app/exam/[slug].tsx` | ⬜ Pending |
| **Analytics & Vault** | 8 files | `app/(tabs)/analytics.tsx`, `app/exams/vault.tsx` | ⬜ Pending |
| **1v1 Battle Arena** | 5 files | `app/battle/index.tsx` + WebSocket Zustand Store | ⬜ Pending |
| **AI Tutor & Practice** | 2 files | `src/features/ai_tutor/`, `src/features/practice/` | ⬜ Pending |
| **TOTAL** | **98 files** | **Unified TypeScript Monorepo** | **0 / 98 Mapped** |
