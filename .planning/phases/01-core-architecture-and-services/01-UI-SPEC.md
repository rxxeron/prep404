# Phase 01: Complete UI & Design System Specification (Prep404)

## 1. Visual Design Tokens & Palette

### 1.1. Color System
* **Brand Primary**: `#2563EB` (Vibrant Indigo - authority, trust, focus)
* **Brand Secondary**: `#10B981` (Emerald Green - success, mastery, streak)
* **Battle Accent**: `#EF4444` (Crimson Flame - PvP intensity, time countdown)
* **AI / Socratic Accent**: `#8B5CF6` (Royal Violet - wisdom, artificial intelligence, insight)
* **Star / Gold Accent**: `#F59E0B` (Amber Gold - stars, reward chests, podium medals)
* **Surface Background**:
  * Light Mode: `#F9FAFB` (Crisp cool neutral)
  * Dark Mode: `#0F172A` (Deep Slate)
* **Surface Card**:
  * Light Mode: `#FFFFFF` (Pure white with 1px border `#E5E7EB`)
  * Dark Mode: `#1E293B` (Elevated slate with border `#334155`)

### 1.2. Typography (Bengali & Latin Fusion)
* **Primary Bangla Display & Body**: `Anek Bangla` (Geometric, clean, modern Bengali legibility)
* **Math & Scientific Formula**: `KaTeX Fonts` (AMS, Math, Caligraphic, Fraktur)
* **Latin Headings & Numbers**: `Inter` / `Roboto` (Optimized for digital screens)

---

## 2. Core User Flows & Screen Architectures

### Flow 1: Onboarding & Authentication
```
[Splash & Brand Animation]
         │
         ▼
[Phone Number Input Screen] ──(Auto-detect carrier)──► [/auth/check]
         │
         ▼
[6-Digit OTP Verification] ──(Auto-SMS Retriever)──► [/auth/otp]
         │
         ▼
[Profile & Track Customization Screen]
  ├── Select Track: [BCS | Primary Teacher | University Admission | Bank Job]
  ├── Select Institution: [Searchable Bangladesh School/College Database]
  └── Select Starting Target Exam Date
         │
         ▼
[Welcome to ALPHA Tier Modal] (XP: 100 bonus, streak initiated)
         │
         ▼
[Main Dashboard]
```

---

### Flow 2: Practice Map & Syllabus Roadmap (Duolingo-Style)
```
[Practice Map Screen]
  ├── Header: Active League Badge (e.g. GAMMA) | Daily Streak Flame | Total Coins
  ├── Track Selector: (e.g. বাংলা ব্যাকরণ ▾)
  │
  ├── [Interactive S-Curve Canvas]
  │     ├── Node 1: ধ্বনি ও বর্ণ (Mastered - 3 Stars, Gold Border)
  │     ├── Connector Line: Solid Green Curvy Bezier
  │     ├── Node 2: ণ-ত্ব ও ষ-ত্ব বিধান (Completed - 2 Stars, Emerald Border)
  │     ├── Connector Line: Pulsing Blue Curvy Bezier
  │     ├── Node 3: সন্ধি ও প্রত্যয় (Active - Pulsing Outer Ring, Play Icon)
  │     ├── Node 4: বোনাস চেস্ট (Locked Chest Icon)
  │     └── Node 5: উপসর্গ ও অনুসর্গ (Locked Grey Padlock)
  │
  └── Bottom Navigation Bar: [অনুশীলন | লাইভ ব্যাটেল | ডাউট সলভার | লিডারবোর্ড | প্রোফাইল]
```

---

### Flow 3: Live Examination Hall (Strict Timed Exam)
```
[Exam Entry Modal] ──(Network Check + Screen Capture Prevention)──►
         │
         ▼
[Live Examination Screen]
  ├── Top Navigation:
  │     ├── Countdown Timer (HH:MM:SS) with color shift to Red under 5 mins
  │     ├── Question Palette Toggle (Grid of answered, unanswered, flagged)
  │     └── Submit Test Button
  │
  ├── Main Question Area:
  │     ├── Question Number & Marks Indicator (+1.0 / -0.5)
  │     ├── KaTeX Math / Scientific Formula Render Canvas
  │     └── 4 Selectable Choice Tiles with instant tactile feedback
  │
  ├── Bottom Action Bar:
  │     ├── [Flag for Review] Toggle Button
  │     ├── [Previous Question] Button
  │     └── [Next Question] Button
  │
  └── [Submission Confirmation Sheet]:
        └── Summary: 182 Answered, 12 Flagged, 6 Unanswered
```

---

### Flow 4: Real-Time PvP Battle Arena (1v1 & Squad)
```
[Battle Lobby Screen]
  ├── Match Mode Selection: [1v1 Quick Duel | 2v2 Study Squad | 4-Player Royale]
  ├── Track Selector: [BCS Math | General Knowledge | English Literature]
  └── [ম্যাচ খুঁজুন] (Search Match) Button
         │
         ▼
[Radar Matchmaking Animation Screen] (Searching opponent across Bangladesh)
         │
         ▼
[Versus Face-Off Screen]
  ├── Player A Profile & League Badge vs. Player B Profile & League Badge
  └── 3-Second Countdown: 3... 2... 1... START!
         │
         ▼
[Battle Blitz Round (5 Questions x 15 Seconds each)]
  ├── Split Scoreboard: Player A Score (Blue) | Timer (Red) | Player B Score (Red)
  ├── Live Opponent Status Indicator: (Thinking... / Answered!)
  └── 15-Second Progress Bar draining smoothly at 60 FPS
         │
         ▼
[Victory Podium / Defeat Screen]
  ├── Confetti Explosion (for Winner)
  ├── XP Gained: +50 XP (Winner) / +15 XP (Runner-up)
  ├── League Promotion Tracker Bar
  └── Action Buttons: [আবার খেলুন (Rematch)] | [সমাধান দেখুন (Review)] | [হোমে যান (Home)]
```

---

### Flow 5: Socratic AI Doubt Solver & Voice Tutor
```
[Question Card] ──(Click 'এআই টিউটর')──►
         │
         ▼
[Socratic AI Bottom Sheet Drawer]
  ├── Header: Socratic Mode Toggle (Hint Mode vs. Full Solution)
  ├── Question Preview with Formula Highlighting
  │
  ├── [Hint 1 Card]:
  │     ├── Text: "এখানে $x + 1/x = 3$ দেওয়া আছে। বর্গ করার সূত্রটি স্মরণ করুন..."
  │     └── Audio Button: [প্লে করুন 🔊] (Edge TTS Bangla Voice)
  │
  ├── [Want Another Hint? Button]:
  │     └── Unlocks [Hint 2 Card]: "$(a+b)^2 = a^2 + 2ab + b^2$ সূত্রে $2ab$ এর মান কত?"
  │
  └── [Reveal Full Step-by-Step Solution Button]:
        └── Animated Accordion expanding with KaTeX derivation.
```
