# Prep404 — Commit Diff, ZIP Transfer & PC Merge Guide

**Baseline on GitHub (`origin/main`):** Commit `1e8d93e` (*old monolith layout*)  
**Target State (This PC):** Microservices architecture + updated Flutter app, Supabase migrations, Admin/Pay/Landing apps, and tooling.

---

## 1. What Changed Since the Last GitHub Commit (`1e8d93e`)

At commit `1e8d93e`, the repository only contained:
- `.gitignore`, `.planning/`, `SETUP_GUIDE.md`, `docker-compose.yml`, `lib/`, `pubspec.yaml`, `server/`, `web/`.

Since `1e8d93e`, the project changed in **five major areas**:

### A. Old Backend Monolith Removed → Replaced by `microservices/`
**Deleted from root (archived under `archive/legacy_monorepo/`):**
- `server/` (`package.json`, `tsconfig.json`, `src/server.ts`, `src/battle/battle.gateway.ts`, `src/redis/redis.service.ts`, `src/db/*`)
- Root `docker-compose.yml` and root `SETUP_GUIDE.md` (moved/updated to `docs/guides/SETUP_GUIDE.md` and `microservices/prep404-infra/`)

**New `microservices/` directory (12 projects):**

| Folder | Role | Port |
|---|---|---|
| `microservices/prep404-gateway` | Nginx API Gateway (single entry point) | `4040` |
| `microservices/prep404-auth-service` | Auth, onboarding & support | `4041` |
| `microservices/prep404-exam-service` | Exam, question bank & practice | `4042` |
| `microservices/prep404-battle-service` | Real-time 1v1 PvP battle & leaderboard | `4043` |
| `microservices/prep404-ai-service` | AI Socratic tutor & variant generator | `4044` |
| `microservices/prep404-analytics-notify-service` | Analytics, streaks & notifications | `4045` |
| `microservices/prep404-cms-service` | Admin CMS & blueprints | `4046` |
| `microservices/prep404-billing-service` | Billing & webhooks | `4047` |
| `microservices/prep404-admin` | Next.js Admin Studio | `3001` |
| `microservices/prep404-landing` | Next.js Landing Site | `3000` |
| `microservices/prep404-pay` | Payment web app | — |
| `microservices/prep404-infra` | `docker-compose.yml`, `docker-compose.prod.yml`, `db/` schemas/seeds/migrations, `push_all_repos.ps1` | — |

> **Important Note on Nested `.git` Folders:**  
> 10 of the 12 folders inside `microservices/` (all except `prep404-billing-service` and `prep404-pay`) currently have their own local `.git` folder with no GitHub remote configured. If you later push the root repo to GitHub as one monorepo, remove those nested `.git` folders first; otherwise Git will upload empty submodule pointers instead of the code.

---

### B. Flutter App Overhaul (`lib/`, `android/`, `assets/`, `shaders/`, `pubspec.yaml`, `web/`)
- **Dependencies (`pubspec.yaml`):** Added `go_router`, `flutter_riverpod`, `supabase_flutter`, `firebase_core`, `firebase_messaging`, `google_sign_in`, `flutter_dotenv`, `rive`, `lottie`, `flutter_animate`, `shimmer`, `animations`, `sensors_plus`, `pdf`, `printing`, `mobile_scanner`, plus custom fragment shaders (`shaders/aurora_mesh.frag`, `shaders/liquid_fluid.frag`) and `assets/`.
- **Deleted old Flutter files (must NOT remain on the other PC):**
  - `lib/core/localization/language_selector_screen.dart`
  - `lib/features/analytics/presentation/screens/analytics_dashboard_screen.dart`
  - `lib/features/dashboard/presentation/widgets/countdown_banner.dart`
  - `lib/features/dashboard/presentation/widgets/custom_prep_curriculum.dart`
  - `lib/features/dashboard/presentation/widgets/target_uni_card.dart`
  - `lib/features/practice_map/presentation/widgets/practice_map_canvas.dart`
- **Modified Flutter files:** `lib/main.dart`, `lib/core/algorithms/fsrs.dart`, `lib/core/localization/app_strings.dart`, `lib/core/models/*`, `lib/core/services/{api_client,cache_service,supabase_service}.dart`, `lib/features/ai_tutor/`, `lib/features/analytics/`, `lib/features/auth/`, `lib/features/battle/`, `lib/features/dashboard/`, `lib/features/exam/`, `lib/features/onboarding/`.
- **New Flutter modules:**
  - `lib/core/`: `animations/`, `config/`, `errors/`, `network/`, `providers/`, `repositories/`, `routing/`, `theme/`, `utils/`, `widgets/`, `firebase_options.dart`, `offline_database.dart`, `offline_storage_service.dart`, `fcm_service.dart`, `telemetry_service.dart`, `university_roadmap_service.dart`, `admission_plan_service.dart`
  - `lib/features/`: `ai_mentor/`, `practice/`, `printable_omr/`, `question_bank/`, expanded `exam/` (OMR sheet, daily arena, leaderboards), expanded `analytics/` (`exam_history_screen.dart`, `exam_script_review_screen.dart`, `mistake_vault_screen.dart`), and new `practice_map/` widgets.
- **Platform & Tests:** New `android/` config, `test/`, updated `web/` (`firebase-messaging-sw.js`, icons, `index.html`, `manifest.json`).

---

### C. Database, Pipelines, Docs & Tooling
- `supabase/migrations/` (`001_prep404_schema.sql`, `20261124_dynamic_platform_config_and_billing.sql`)
- `microservices/prep404-infra/db/` (PostgreSQL schema, RLS, seeds, and migration scripts)
- `docs/` (`HANDOVER_README.md`, `DESIGN.md`, `openapi.json`, `guides/SETUP_GUIDE.md`, etc.) and root `prep404_features_and_specifications.md`
- `question_pipeline/`, `remote_ai_service/`, `zero-to-launch/`, `.env.example`, `.github/`

---

## 2. Before Zipping: Why You Should NOT Zip Everything Blindly

The full `Prep404` folder on this PC is **~8.5+ GB**, mostly from regenerable caches, installers, old archives, and book scans:

| Folder | Approx. Size | Needed in ZIP? |
|---|---|---|
| `tools/` | 2,180 MB | No (datasets/APKs/scripts; copy separately if needed) |
| `remote_ai_service/` | 1,843 MB | No (`OllamaSetup.exe`, `cloudflared.exe`) |
| `microservices/` | 1,611 MB | **Yes, WITHOUT `node_modules/` & `.next/`** (only a few MB of source!) |
| `BookScans/` | 1,547 MB | No (symlinked scan images; copy separately if needed) |
| `archive/` | 698 MB | No (old backups of monolith/apps) |
| `.git/` | 375 MB | Optional (see Step 2 below) |
| `graphify-out/` | 175 MB | No (auto-generated knowledge graph) |
| `datasets_for_ai/` | 115 MB | No (training/scan datasets; copy separately if needed) |
| `lib/`, `assets/`, `android/`, `docs/`, `supabase/`, `web/`, configs | ~50 MB | **Yes** |

---

## 3. Step-by-Step: Create a Clean ZIP on This PC (Source PC)

Run this PowerShell script from the parent folder (or anywhere) to stage a **clean, fast ZIP** (~50–100 MB instead of 8.5 GB) that still **includes your `.env` and Firebase secret files** (which GitHub would skip):

```powershell
$Source  = "F:\01_Development_Projects\Prep404"
$Stage   = "$env:TEMP\Prep404_Sync_Stage"
$ZipPath = "$env:USERPROFILE\Desktop\Prep404_Update.zip"

if (Test-Path $Stage) { Remove-Item $Stage -Recurse -Force }
if (Test-Path $ZipPath) { Remove-Item $ZipPath -Force }

# Copy everything needed while skipping GBs of caches, installers, archives & nested .git
robocopy $Source $Stage /E /R:1 /W:1 `
  /XD node_modules .next .dart_tool build .git BookScans tools remote_ai_service archive graphify-out datasets_for_ai __pycache__ .wrangler

# Use built-in Windows tar.exe so root dotfiles (.env, .gitignore, .github) are included
tar.exe -a -cf $ZipPath -C $Stage .
Remove-Item $Stage -Recurse -Force

Write-Host "Created clean ZIP at: $ZipPath" -ForegroundColor Green
```

### Secret & Environment Files Included Automatically in That ZIP
Verify these are present (they are excluded by `.gitignore`, so transferring via ZIP saves you from recreating them):
- Root: `.env`, `google-services.json`, `prep404fcm-firebase-adminsdk-fbsvc-77be9f4359.json`
- Microservices:
  - `microservices/prep404-admin/.env.local`
  - `microservices/prep404-auth-service/.env`
  - `microservices/prep404-billing-service/.env`
  - `microservices/prep404-pay/.env.local`

*(If you also want `pitch_video/` or `Brand Identity/` skipped to make the ZIP tiny, add them to `/XD` above.)*

---

## 4. Step-by-Step: Merge on the Other PC (Target PC)

> **WARNING — Do NOT just drag-and-drop "Copy & Replace" into your old `Prep404` folder!**  
> A normal Windows folder merge only **adds and overwrites** files—it will **not delete** the old removed files (`server/`, old `lib/` widgets like `language_selector_screen.dart` and `analytics_dashboard_screen.dart`). Leaving those behind will cause Dart/Flutter compile errors and confusion.

Choose **one** of these two safe merge methods on the other PC:

### Method A: Safe Mirror Merge (Recommended if you want to keep the existing folder path & any local files outside the code)
1. **Back up the old folder first** (or copy it once to `Prep404-backup`), and note if the other PC has any unique `.env` values or local edits you want to keep.
2. Extract `Prep404_Update.zip` to a temporary folder, e.g., `C:\Temp\Prep404_New`.
3. Run `robocopy` with `/MIR` (mirror). This updates modified files, adds new folders (`microservices/`, `supabase/`, etc.), **and deletes old removed files** (`server/`, deleted `lib/` files), while `/XD` leaves `.git` and any local `BookScans` untouched:
   ```powershell
   $NewZipFolder = "C:\Temp\Prep404_New"
   $TargetRepo   = "C:\path\to\your\Prep404"   # <-- Change to actual path on other PC

   robocopy $NewZipFolder $TargetRepo /MIR /R:1 /W:1 `
     /XD .git node_modules .next .dart_tool build BookScans tools remote_ai_service archive graphify-out datasets_for_ai
   ```
4. Delete `C:\Temp\Prep404_New` after verification.

### Method B: Clean Folder Swap (Simplest & Zero Leftovers)
1. On the other PC, rename your old folder from `Prep404` → `Prep404-old`.
2. Extract `Prep404_Update.zip` directly to `Prep404`.
3. If `Prep404-old` had anything unique you still want (like its `.git` folder, `BookScans`, or custom `.env` tweaks), copy only those specific items into `Prep404`.

---

## 5. Post-Merge Setup & Verification on the Other PC

After merging the folders on the other PC, reinstall dependencies and start services:

### 1. Flutter Client
```powershell
cd C:\path\to\your\Prep404
flutter clean
flutter pub get
flutter analyze
```
Check `.env` on the other PC:
- Android Emulator uses `API_HOST=http://10.0.2.2:4040`
- Windows / Web / Physical device on LAN uses `http://localhost:4040` or your PC's LAN IP.

### 2. Microservices Backend (Docker Compose — Easiest)
```powershell
cd microservices\prep404-infra
copy .env.example .env   # If not already present; fill in Supabase/Gemini keys if needed
docker compose up --build -d
```
Verify gateway & services are up:
- API Gateway: `http://localhost:4040`
- Admin Studio: `http://localhost:3001`
- Postgres: `127.0.0.1:5432` | Redis: `127.0.0.1:6379`

*(If running any Next.js/Node service directly without Docker, run `npm install` inside that specific `microservices/prep404-*` folder first.)*

---

## 6. How to Keep Both PCs in Sync via GitHub Going Forward

If you used **Method A** or copied `.git` from `Prep404-old`:
- **On this (Source) PC**, once you are ready to make GitHub match your current state:
  1. Remove nested `.git` inside `microservices/*` (if keeping a single monorepo).
  2. Review [.gitignore](file:///f:/01_Development_Projects/Prep404/.gitignore) (ignore `archive/`, `datasets_for_ai/`, `tools/datasets/` if you don't want huge data on GitHub).
  3. Run `git add -A && git commit -m "feat: microservices migration" && git push origin main`.
- **On the Other PC:**
  - If you already merged via ZIP, run `git fetch origin && git reset --mixed origin/main` (this aligns the other PC's Git history pointer with GitHub without overwriting your `.env` files). From then on, normal `git pull` / `git push` works seamlessly on both machines.
