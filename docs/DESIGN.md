# Prep404 UI/UX Rulebook & Design System

> **Official Living UI/UX Specification and Master Change Ledger for Prep404**  
> *This document is the exhaustive single source of truth for all UI/UX architecture, visual tokens, interaction patterns, mascot guidelines, gamification mechanics, responsive layouts, audio UX, component guidelines, and historical design modifications. Every UI change or upgrade must be registered in this rulebook.*

---

## 1. Product Philosophy & Design Tenets

Prep404 is engineered specifically for serious Bangladeshi university admission candidates (Engineering, Medical, University General/GST, and Top-Tier Private Universities). Candidates prepare under high-stakes, time-sensitive, and cognitively demanding conditions.

1. **Academic Seriousness Over Cheap Gamification**:
   - No algorithmic short video feeds (reels/shorts), endless doom-scrolling, or fake social dopamine loops.
   - Every minute spent in Prep404 directly improves problem-solving speed, retention, and syllabus mastery.
2. **Authentic Physical Exam Fidelity**:
   - Exam interfaces simulate physical admission conditions: authentic 4-bubble OMR sheets, precise negative marking (-0.25), real exam countdowns, and mathematical typesetting via KaTeX.
3. **Strict Content Hygiene & UI Alignment**:
   - Automated MCQ drills and OMR sheets **must never** present non-MCQ descriptive, essay, or drawing questions without valid option keys. Written and drawing drills belong exclusively in specialized evaluation flows.
4. **Student Autonomy & Complete Editability**:
   - Any selection made during Onboarding (curriculum, target unit, HSC batch, college/school, dream university) must remain 100% editable at any time from the Profile Hub. No locked profiles.
5. **Speed & Distraction-Free Calm**:
   - Light theme feels crisp like an official exam script (pure off-white `#F9FAFB` + subtle outlines). Dark theme provides a nocturnal slate (`#111827`) with high-contrast text for late-night study sessions.

---

## 2. Design Tokens & Color Palette

All colors are centralized in [`lib/core/theme/app_theme.dart`](file:///d:/Prep404/lib/core/theme/app_theme.dart). UI components must access colors via `context.colors` or `Theme.of(context).colorScheme`. Hardcoded color literals inside screen widgets are strictly prohibited.

### 2.1 Brand Identity Palette
| Token Name | Hex Code | Light Context | Dark Context | Usage |
| :--- | :--- | :--- | :--- | :--- |
| `primary` (Tangerine) | `#FF7A36` | Signature Brand Primary | Signature Brand Primary | Primary CTA buttons, active tabs, highlights |
| `deepPlum` | `#542747` | Contrast header, badges | Contrast container | Secondary accents, hero card backgrounds |
| `cream` | `#FFF3E6` | Primary tint container | Deep Plum tint | Subtle badge fills, highlight container wash |
| `accentSunshine` | `#FFD166` | Secondary accent | Secondary accent | Badges, streak counters, warning accents |

### 2.2 Functional & Feedback Colors
| Token Name | Hex Code | Purpose |
| :--- | :--- | :--- |
| `accentEmerald` / Success | `#059669` / `#10B981` | Correct answers, completed milestones, score gains |
| `dangerRed` / Error | `#EF4444` | Incorrect answers, negative marks, destructive actions |
| `accentAmber` / Warning | `#F59E0B` | Incomplete tests, time-running-out alert, warnings |

### 2.3 Canvas & Structural Neutrals
| Element | Light Mode (`Brightness.light`) | Dark Mode (`Brightness.dark`) |
| :--- | :--- | :--- |
| **Scaffold Background** | `#F9FAFB` (Clean Off-White) | `#111827` (Deep Charcoal Slate) |
| **Card / Surface** | `#FFFFFF` (Pure White) | `#1F2937` (Muted Slate Surface) |
| **Surface Elevated** | `#F3F4F6` (Soft Grey) | `#374151` (Medium Slate) |
| **Border / Divider** | `#E5E7EB` (Subtle 1.2px) | `#374151` (High-contrast 1.2px) |
| **Border Subtle** | `#F3F4F6` | `#2D3748` |
| **Input Fill** | `#F9FAFB` | `#111827` |
| **Text Primary** | `#111827` (Deep Charcoal) | `#F9FAFB` (Off-White) |
| **Text Secondary** | `#4B5563` (Neutral Grey) | `#D1D5DB` (Light Neutral) |
| **Text Muted** | `#6B7280` (Caption Grey) | `#9CA3AF` (Muted Slate) |

---

## 3. Typography & Mathematical Typesetting

### 3.1 Type Hierarchy
- **Header 1 (Screen Titles)**: 20–22px, Bold (`FontWeight.w700`), `textPrimary`.
- **Header 2 (Card / Section Titles)**: 16–18px, Semi-Bold (`FontWeight.w600`), `textPrimary`.
- **Body Regular**: 14–15px, Normal (`FontWeight.w400`), height 1.45, `textPrimary` or `textSecondary`.
- **Caption / Metadata**: 12–13px, Medium (`FontWeight.w500`), `textMuted`.
- **Numerals & Metrics**: Bold or Semi-bold with tabular lining for countdowns, timers, and question indices.

### 3.2 KaTeX / LaTeX Formula Rules
- Questions and explanations containing mathematical/chemical expressions must use [`KaTeXQuestionView`](file:///d:/Prep404/lib/features/exam/presentation/widgets/katex_question_view.dart) powered by `flutter_math_fork`.
- Inline math syntax: `\(...\)` or `$...$`. Block math: `$$...$$`.
- Formula fonts must cleanly render chemical symbols ($H_2SO_4$), physics vectors ($\vec{F} = m\vec{a}$), and calculus integrals without horizontal overflow.
- **Bengali Math Stem Segmentation**: Stems containing mixed Bengali and LaTeX must be tokenized so Bengali script renders via system fonts while mathematical tokens render via KaTeX, preventing font corruption or parser crashes.
- **Attached Figures & Diagrams**: Questions referencing diagrams (e.g. geometry figures, circuit diagrams) render an adaptive figure container above or below the stem with pan-to-zoom capabilities.

---

## 4. Navigation Architecture & Global Shell

### 4.1 Root Navigation Flow
The root application flow (`RootFlowController` in [`lib/main.dart`](file:///d:/Prep404/lib/main.dart)) evaluates state cleanly in 3 stages:
1. **Stage 1: Authentication (`AuthScreen`)**:
   - If no valid auth token is present in `CacheService`, candidate lands on `AuthScreen`.
   - Mobile OTP or Social Sign-in (Google, Apple, Guest mode).
2. **Stage 2: Onboarding (`OnboardingFlowScreen`)**:
   - If authenticated but no profile exists, launches 3-step setup.
   - Pre-fills previous data if returning.
3. **Stage 3: Main Dashboard Shell (`MainDashboardScreen`)**:
   - Indexed stack of 5 core navigation tabs with top app bar housing notifications, theme toggle (`ThemeToggleIconButton`), and Profile Settings.

### 4.2 Bottom Navigation Bar
- Height: 64px, surface background with top 1.2px subtle border and soft elevation.
- Custom pill indicator with light haptic feedback (`HapticFeedback.lightImpact()`).
- Active pill background: `colors.primaryLight` (`#FFF3E6` in light mode, `#542747` in dark mode).
- Active icon/text: `colors.tangerine` (`#FF7A36`). Inactive: `#6B7280`.
- **The 5 Pillars**:
  1. **Home (`PrivateUniDashboardScreen`)**: Target countdown, daily study routine, personalized journey card, quick actions.
  2. **Plan (`AdmissionHikingRoadmapScreen`)**: S-curve visual admission roadmap with locked/unlocked milestone checkpoints.
  3. **Question Bank (`QuestionBankScreen`)**: Varsity past papers (BUET, DU, Medical, NSU, BRACU, etc.) and Chapter-wise directory.
  4. **Daily Test (`DailyExamArenaScreen`)**: Timed daily live exam, model tests, and practice drills.
  5. **History (`ExamHistoryScreen`)**: Chronological exam attempts, score cards, accuracy metrics, and mistake review vault.

---

## 5. Screen & Feature UI Specifications

### 5.1 Authentication (`lib/features/auth/presentation/screens/auth_screen.dart`)
- **Header**: High-resolution Prep404 brand mark, motivating tagline, and language indicator.
- **Phone Input**: Fixed Bangladeshi prefix `+880`, 10-digit input formatting, auto-validation.
- **OTP Verification Card**: 6-digit PIN input with auto-advance, clipboard paste detection, and a 60-second resend countdown timer.
- **Social Sign-In**: Clean white/dark buttons for Google, Apple ID, and Instant Guest access.

### 5.2 Onboarding Flow (`lib/features/onboarding/presentation/screens/onboarding_flow_screen.dart`)
- **Step 1: Medium Selector (`MediumSelectorStep`)**:
  - Options: Bangla Medium (HSC), English Version (NCTB), English Medium (Cambridge / Edexcel O & A Level), Madrasah.
  - Interactive radio cards with subtitle context and Tangerine border highlight when selected.
- **Step 2: Target Universities & Tracks (`UniversitySelectionStep`)**:
  - Categorized chips: Engineering, Medical, University General (DU 'KA'/'KHA', GST), Private Universities (NSU, BRACU, IUB, AUST, AIUB, UIU, EWU, UAP).
  - Multi-select university grid with official badge logos and target countdown tags.
- **Step 3: Academic Background (`AcademicInfoStep`)**:
  - Searchable institution dropdown (`SearchableInstitutionDropdown`) querying **39,223 BANBEIS institutions** and 225 English Medium schools by name, EIIN, or district.
  - HSC batch selector (2024, 2025, 2026, Second Timer).
  - SSC and HSC GPA inputs with validation (up to 5.00).

### 5.3 Profile Settings Hub (`lib/features/dashboard/presentation/screens/profile_settings_screen.dart`)
- Accessible via the Profile Avatar button in the top AppBar of `MainDashboardScreen`.
- Allows instant editing and updating of:
  - Medium / Curriculum
  - Target Unit Track
  - Selected Target Universities
  - HSC Batch
  - Educational Institution (with live BANBEIS search)
  - Division & District
- On Save: Persists updates to `CacheService`, syncs with `UserProfile`, and instantly updates dashboard countdowns and syllabus trackers without requiring an app restart.

### 5.4 Dashboard Command Center (`lib/features/dashboard/presentation/screens/private_uni_dashboard_screen.dart`)
- **Student Journey Card (`StudentJourneyCard`)**: Personalized greeting, candidate target unit, study streak counter, and total XP badges.
- **Countdown Banner (`CountdownBanner`)**: Real-time daily countdown ticker to DU 'KA', BUET, Medical, and target university admission tests.
- **Quick Actions Grid (`DashboardQuickActions`)**:
  - *Daily Live Exam* (Tangerine)
  - *Question Bank Hub* (Plum)
  - *Mistake Vault* (Crimson)
  - *Socratic AI Doubt Solver* (Emerald)
- **Prep Curriculum Tracker (`CustomPrepCurriculum`)**: Weekly completion progress, subject breakdown, and chapter mastery bars.

### 5.5 Question Bank & Syllabus (`lib/features/question_bank/presentation/screens/`)
- **Varsity Detail Bank (`UniversityDetailQuestionBankScreen`)**: Year-by-year past papers with question counts, time limits, and negative marking flags.
- **Subject Chapter Directory (`SubjectChapterDirectoryScreen`)**:
  - Rigorous syllabus partitioning: Higher Math, Physics, Chemistry, Biology, English, Bangla, and Drawing & Narration (Architecture).
  - Fixed architecture routing: Drawing & Narration is strictly reserved for visual/spatial content (no English grammar leakage).
  - Difficulty badges (Easy, Medium, Hard) and bookmark indicators.

### 5.6 Examination Engine & OMR Simulation (`lib/features/exam/presentation/`)
- **Exam Modes**:
  1. *Zen Focus Mode*: Single question per screen with bottom navigation dots and quick jump palette.
  2. *Vertical Scroll Mode*: Continuous question feed simulating a physical paper exam.
  3. *Software OMR Simulation (`SoftwareOmrSheetView`)*: 4 circular bubbles per row (A, B, C, D) with minimum 44x44px touch targets and +15m buffer time.
- **Timer Pill (`ExamTimerPill`)**: Sticky floating pill showing elapsed/remaining time; pulses red when $< 5$ minutes remain.
- **Submission Confirmation (`ExamSubmitDialog`)**: Transparent modal breaking down answered, unanswered, and flagged questions.
- **Score Card (`ExamScoreCard`)**:
  - Final score with exact -0.25 negative mark deduction.
  - Accuracy meter, correct count, incorrect count, skipped count.
  - Merit rank estimate and percentile ranking.
  - "Review Solutions" CTA leading to detailed KaTeX explanations.
- **Content Filtering**: Questions without options or designated as non-MCQ descriptive/drawing prompts are strictly stripped from automated MCQ exam runners.

### 5.7 Analytics & History (`lib/features/analytics/presentation/screens/`)
- **Exam History (`ExamHistoryScreen`)**: Chronological log of past tests, scores, date stamps, and quick-review actions. Includes two tabs: "Test History" and "Mistake Vault".
- **Readiness Gauge (`ReadinessGauge`)**: Radial gauge displaying calculated admission readiness based on syllabus coverage and question accuracy.
- **Study Heatmap (`StudyHeatmap`)**: Multi-week study streak contribution map showing daily drill activity.

---

## 6. Deep Component Specifications

### 6.1 University Logo & Branding (`lib/core/widgets/university_logo.dart`)
- **Rendering Modes**: Circular badge (`isCircle: true`) or rounded square (`BorderRadius.circular(size * 0.22)`).
- **Official Monogram Dictionary**: Official vector monograms for `nsu`, `brac`/`bracu`, `ewu`, `aust`, `aiub`, `uiu`, `uap`, `iub`.
- **RenderFlex Constraint Rule**: When rendered at `size: 32` inside tight app bars or cards, icon/text elements are constrained to prevent bottom overflow.
- **Fallback Vector Badge**: If network image fails or is unavailable, renders a stylized vector badge with primary university brand colors.

### 6.2 S-Curve Admission Hiking Path (`lib/features/practice_map/`)
- **Mathematical S-Curve**: Node coordinates follow a dynamic sinusoidal trajectory representing the candidate's journey from baseline to peak exam readiness.
- **Node States**:
  - `Completed`: Solid Tangerine with checkmark icon and emerald halo.
  - `Active`: Pulsing glow ring (`AnimationController` with 1600ms period, safely idled in widget tests).
  - `Locked`: Slate outline with lock icon, preventing skipping ahead of foundational chapters.
- **Horizon & Pillar Filtering**: 30-day, 60-day, and 90-day time horizons with multi-pillar filtering (Math, Physics, Chemistry, English, Problem Solving).

### 6.3 1v1 Real-Time PvP Quiz Arena (`lib/features/battle/`)
- **State Machine**:
  - `idle`: University and program track picker, direct room code entry or quick matchmaking CTA.
  - `waitingInQueue`: Animated radar sweep searching for candidate peers.
  - `roomCreated`: Shareable 6-digit challenge PIN for WhatsApp/Messenger duels.
  - `readyCountdown`: 3-second synchronized countdown with audio/haptic cue.
  - `questionActive`: 15-second round countdown timer, dual-avatar live score HUD, option selection with instant feedback.
  - `roundSummary`: Round winner display with point differentials.
  - `finished`: Celebratory victory/defeat podium, rating change, XP rewards, and rematch button.
- **Question Pool**: Sourced 100% from PostgreSQL database questions filtered by chosen university track (no hardcoded dummy questions).

---

## 7. Motion, Haptics & Accessibility Standards

### 7.1 Micro-Interactions & Haptic Feedback
- **Tab Selection**: `HapticFeedback.lightImpact()` on every bottom bar switch.
- **Answer Selection (OMR Bubble)**: `HapticFeedback.selectionClick()` on bubble tap.
- **Exam Actions (Start / Submit)**: `HapticFeedback.mediumImpact()`.
- **Validation Errors**: `HapticFeedback.heavyImpact()`.

### 7.2 Animation Durations & Curves
- **Tab / Button Transition**: 200ms, `Curves.easeOutCubic`.
- **Modal / Bottom Sheet Presentation**: 350ms, `Curves.easeOutBack`.
- **Roadmap Node Pulsing**: 1600ms, `Curves.easeInOut` (disabled during test runs via `!isTesting`).

### 7.3 Accessibility & Contrast Standards
- Light mode text tokens (`#111827`, `#4B5563`) exceed WCAG AA minimum contrast ratio (4.5:1) against the `#F9FAFB` canvas.
- Dark mode text tokens (`#F9FAFB`, `#D1D5DB`) exceed 7:1 against the `#111827` background.
- Minimum interactive touch target: **44x44px** across all tappable widgets.

---

## 8. Web Admin Studio & Candidate Web Experience (`/admin`)

### 8.1 KaTeX Split-Screen Studio (`admin/index.html`)
- Dual-pane live formula editor: Left pane handles raw LaTeX input and Bengali stems, right pane renders live KaTeX output.
- Dynamic blueprint quota builder: Configures section question quotas for NSU, BRACU, IUB, AUST.
- Drag-and-drop question importer with validation and duplicate detection via SHA-256 hashes.

### 8.2 Candidate Web Exam View (`admin/candidate_exam.html`)
- Served directly at `http://localhost:4040/m/:slug` for candidates clicking shared links on social media.
- Provides a clean browser-based exam room rendering KaTeX math, tracking time, applying negative marking, and submitting results directly to Redis live leaderboards.

---

## 9. The Phoenix Scholar Mascot Design System

Prep404 features an official brand mascot: **The Phoenix Scholar** — representing resurrection, academic tenacity, and the relentless rise of admission candidates.

### 9.1 Mascot Visual Asset Catalog (`assets/images/`)
| Asset Name | Visual State | Context & Usage |
| :--- | :--- | :--- |
| `mascot_wave.png` | Cheerful greeting, waving hand | App splash, Welcome dialog, Onboarding completion |
| `mascot_study.png` | Focused with reading glasses, pencil in claw | Question Bank practice, Model test start, Exam room header |
| `mascot_stand.png` | Confident neutral posture, graduation cap | Dashboard header, Profile screen, Syllabus checklist |
| `mascot_wink.png` | Playful wink with thumbs-up | Daily streak achievements, League promotion, Perfect score |
| `phoenix_mascot_hero.png` | Cinematic soaring pose | Landing page hero, Grand merit podium, National ranking |

### 9.2 Emotional Expression Guidelines
- The mascot must **never** appear mocking, punitive, or panicked when a student gets low marks.
- On low scores: The mascot displays supportive empathy (`mascot_study.png`) with copy: *"ভুল থেকেই আসল শেখা শুরু! চলো সমাধানগুলো দেখে নিই।"*
- On high scores or streak milestones: Mascot celebrates with golden sparkle particles (`mascot_wink.png`).

---

## 10. Gamification & The 7 Greek League Tiers

Gamification in Prep404 is strictly skill-linked and codified in [`lib/core/models/league.dart`](file:///d:/Prep404/lib/core/models/league.dart). Candidates earn XP exclusively by solving verified admission problems.

### 10.1 League Tier Hierarchy
| League Tier | XP Threshold | Tier Hex Color | Academic Meaning |
| :--- | :--- | :--- | :--- |
| **ALPHA** | 1 – 1,000 XP | `#6B7280` (Neutral Grey) | Baseline foundation and syllabus orientation |
| **BETA** | 1,001 – 2,000 XP | `#10B981` (Emerald Green) | Consistent daily practice and rhythm |
| **GAMMA** | 2,001 – 3,000 XP | `#3B82F6` (Electric Blue) | Advanced learner with verified problem accuracy |
| **THETA** | 3,001 – 4,000 XP | `#8B5CF6` (Royal Violet) | Deep subject mastery; regional leaderboard contender |
| **LAMBDA** | 4,001 – 5,000 XP | `#EC4899` (Vivid Pink) | High tenacity; masters both speed and analytical depth |
| **SIGMA** | 5,001 – 8,000 XP | `#F59E0B` (Amber Gold) | Elite candidates in the top 5% national percentile |
| **OMEGA** | 8,001 – 13,000+ XP | `#EF4444` (Crimson Fire) | The Pinnacle Tier; exemplary admission contenders |

### 10.2 League UI Card Standards
- Every league tier has a dedicated gradient badge, stylized Greek glyph, and progress bar indicating distance to the next promotion threshold.
- League boards reset weekly (Sunday midnight GMT+6), promoting the top 20% and relegating the bottom 10% of inactive candidates.

---

## 11. Responsive Layout, Breakpoints & Screen Boundaries

Prep404 runs on smartphones, foldable devices, tablets, and desktop browsers.

### 11.1 Layout Constraints & Max-Width Containers
- **Mobile Handsets (< 600px)**: Full-width fluid layout with 16px horizontal gutter margins.
- **Tablets & Desktop Foldables (600px – 1024px)**: Content is framed inside a centered column constrained to `BoxConstraints(maxWidth: 540)`. Prevents form inputs, OMR sheets, and math stems from stretching unnaturally.
- **Large Desktop / Web Admin (> 1024px)**: Multi-column split views (e.g. KaTeX Split-Screen editor: 50% code input, 50% live rendered formula).

### 11.2 Safe Area & System Insets
- Screens must cleanly accommodate iOS home indicator bars, Android 3-button navigation, and camera hole-punch notches using `SafeArea(top: true, bottom: true)`.
- Floating elements (`ExamTimerPill`, bottom action CTAs) use dynamic padding computed from `MediaQuery.of(context).padding.bottom`.

---

## 12. Empty, Loading, and Error States

A serious educational app must provide dignified and helpful feedback during edge states.

### 12.1 Loading States
- **Skeleton Loaders**: Content surfaces (question cards, varsity lists) show shimmer placeholders rather than blocking circular progress spinners whenever possible.
- **Exam Asset Pre-warming**: When launching an exam, preloads KaTeX font glyphs and figures during a 1.5-second pre-test transition.

### 12.2 Empty States
- **Question Bank Search**: When a filter yields zero results, displays a clean illustration with copy: *"কোনো প্রশ্ন পাওয়া যায়নি — সার্চ ফিল্টার পরিবর্তন করে দেখুন"*.
- **Mistake Vault**: If the student has zero wrong answers logged: *"কোনো ভুল প্রশ্ন নেই! চমৎকার প্রস্তুতি চলছে।"*

### 12.3 Offline & Network Recovery
- When offline: A sticky top banner indicates: *"অফলাইন মোড — ক্যাশ করা প্রশ্ন থেকে অনুশীলন চলছে।"*
- Exam submissions during network dropout are stored in `CacheService` and auto-synchronized upon connection restoration.

---

## 13. FSRS Spaced Repetition Memory Interface

Prep404 incorporates the Free Spaced Repetition Scheduler (FSRS) to prevent memory decay of difficult concepts.

### 13.1 Retention Decay Indicator
- Each practiced topic features a memory stability bar:
  - **Fresh / Mastered (90–100%)**: Emerald `#10B981`
  - **Review Recommended (60–89%)**: Amber `#F59E0B`
  - **Critical / Decay Risk (< 60%)**: Crimson `#EF4444`

### 13.2 Review Response Controls
During mistake drills, 4 standardized confidence buttons appear:
1. `Again` (Crimson) — Complete memory blank; resets interval to 1 day.
2. `Hard` (Amber) — Solved with struggle; moderate interval increase.
3. `Good` (Blue) — Solved with normal recall; standard interval.
4. `Easy` (Emerald) — Instant recall; long interval multiplier.

---

## 14. Audio & Sound UX Guidelines

Audio cues provide subtle, non-intrusive feedback during high-focus sessions. Candidates can toggle sound effects on or off in Settings.

- **Timer Pulse (< 5 mins)**: Soft low-frequency tick at 1-second intervals.
- **Correct Answer**: Crisp, uplifting high chime (440Hz -> 880Hz major third).
- **Wrong Answer**: Gentle dull thud (no harsh shrill buzzers that induce panic).
- **Exam Completion**: Warm harmonic chime followed by celebratory merit fanfare.
- **1v1 Battle Buzzer**: Energetic 140Hz alert sound at round transitions.

---

## 15. Bilingual Copywriting & Academic Tone of Voice

Prep404 maintains an academic, respectful, and motivating tone across English and Bengali interfaces.

- **Bengali Tone**: Formal sadhu/cholit mix appropriate for Bangladeshi textbooks (NCTB style). Terminology like *"ভর্তি পরীক্ষা"*, *"নেগেটিভ মার্কিং"*, *"সঠিক উত্তর"*, *"প্রশ্নব্যাংক"*, *"মেধা তালিকা"*.
- **English Tone**: Clear, precise, and professional, mirroring official admission bulletins from BUET, DU, and IBA.
- **Anti-Distraction Rule**: Avoid internet slang, cringe memes, or juvenile clickbait copy.

---

## 16. Master UI/UX Change Ledger

Every UI/UX upgrade, bugfix, component removal, or redesign must be documented in this ledger:

| Date | Screen / Component | Change Type | Description | Rationale |
| :--- | :--- | :--- | :--- | :--- |
| **2026-10-28** | `DESIGN.md` | **Added** | Created comprehensive UI/UX rulebook, token reference, and master change ledger. | Establish permanent single source of truth for all Prep404 interface standards and history. |
| **2026-10-28** | `AdmissionShortsCarousel` | **Removed** | Completely removed fake 5-week video shorts carousel and deleted file. | Eliminated distracting, non-functional competitor clone that undermined academic seriousness. |
| **2026-10-28** | `ProfileSettingsScreen` | **Added** | Built dedicated Admission & Academic Profile Hub with full save and sync capabilities. | Allowed candidates to freely edit curriculum, version, target unit, HSC batch, and institution anytime. |
| **2026-10-28** | `OnboardingController` | **Modified** | Added pre-fill hooks from `CacheService` to hydrate previously chosen values. | Prevented loss of candidate preferences when revisiting onboarding or profile screens. |
| **2026-10-28** | `SubjectChapterDirectoryScreen` | **Fixed** | Repaired Architecture & Drawing syllabus mapping; removed English/Grammar leakage into Drawing. | Preserved academic fidelity by keeping Drawing & Narration syllabus strictly for visual/spatial content. |
| **2026-10-28** | `DailyExamDetails.fromJson` | **Fixed** | Added strict filtering to exclude non-MCQ descriptive and essay prompts from automated MCQ drills. | Prevented unanswerable written questions with empty options from appearing in timed MCQ and OMR sessions. |
| **2026-10-28** | `KaTeXQuestionView` | **Fixed** | Added null/empty stem fallback and segmented Bengali text from LaTeX math expressions. | Eliminated blank question cards and prevented LaTeX parser crashes on mixed Bengali-English stems. |
| **2026-10-28** | `RootFlowController` (`main.dart`) | **Modified** | Removed mandatory preliminary language selection screen; unified direct login to dashboard flow. | Streamlined startup time and removed redundant friction on app launch. |
| **2026-10-28** | `PrivateUniDashboardScreen` | **Modified** | Corrected Athena banner subtitle and removed hardcoded placeholder competitor clones. | Maintained honest, accurate messaging aligned with real platform capabilities. |
| **2026-10-28** | `QuestionBankScreen` | **Fixed** | Corrected subject slug parameter passing during navigation to chapter directory. | Prevented navigation crashes when tapping specific subjects in the Question Bank. |
| **2026-10-25** | `AppTheme` | **Modified** | Unified dual-mode palette with Tangerine (`#FF7A36`), Clean White (`#F9FAFB`), and Deep Plum (`#542747`). | Established signature Prep404 visual identity with high readability and eye-comfort dark mode. |
| **2026-10-29** | Main dashboard & brand assets | **Modified** | Added official brand pack and themed mascot animation; updated dashboard target cards, links, and primary CTA to Tangerine/Plum/Sunshine. | Brings high-visibility dashboard interactions into Prep404's existing palette while preserving semantic correctness/error colors. |
| **2026-10-29** | App-wide theme, transitions & loading | **Modified** | Applied the Prep404 palette to shared controls and feature screens; added responsive skeletons, interruptible tab/page transitions, reduced-motion handling, and immediate local selection/bookmark feedback. | Keeps navigation, onboarding, practice, question bank, exams, analytics, profile, and dark mode visually consistent and responsive. |
| **2026-10-25** | `SoftwareOmrSheetView` | **Added** | Built authentic 4-bubble OMR sheet simulation with interactive bubble coloring. | Delivered authentic admission test simulation for mobile candidates. |
| **2026-10-25** | `SearchableInstitutionDropdown` | **Added** | Integrated searchable modal dialog supporting 39,223 BANBEIS institutions and 225 English medium schools. | Enabled accurate candidate school/college selection without manual typing errors. |
| **2026-10-25** | `UniversityLogo` | **Fixed** | Resolved RenderFlex overflow of 3.9px at `size: 32` inside `UniversityLogo` for BRAC monogram. | Ensured zero layout overflow assertions on all device densities and sizes. |
| **2026-10-25** | `AdmissionHikingRoadmapScreen`| **Fixed** | Gated `_pulseController` infinite ticker to non-test environments (`!isTesting`). | Fixed widget test timeouts caused by non-idling ticker during `pumpAndSettle()`. |
| **2026-10-25** | `BattleArenaView` | **Modified** | Connected PvP arena to live database questions and replaced hardcoded dummy questions (`q1`, `q2`, `q3`). | Ensured 1v1 PvP quiz battles test authentic admission syllabus content. |
| **2026-10-24** | `MainBottomNavBar` | **Added** | Designed 5-pillar bottom navigation with custom animated indicator pills and haptic feedback. | Provided clear, accessible navigation across Home, Plan, Question Bank, Daily Test, and History. |
| **2026-10-24** | `ExamTimerPill` | **Added** | Designed floating countdown timer pill with pulsing visual alert for $< 5$ minutes remaining. | Increased candidate awareness during timed practice and live exams. |
| **2026-10-23** | `AuthScreen` | **Redesigned**| Converted legacy dark cyber-blue login into clean Prep404-standard dual-mode UI with OTP card. | Modernized auth flow with mobile phone validation, 6-digit OTP, and social sign-in. |
| **2026-10-23** | `ExamHistoryScreen` | **Added** | Implemented 2-tab exam history tracker with local script caching and full KaTeX solution reviews. | Enabled candidates to review past attempts and practice their specific mistakes. |
