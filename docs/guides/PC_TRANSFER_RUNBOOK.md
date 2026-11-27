# Prep404 — Complete PC Transfer, Merge & Verification Runbook

> **Scenario:** You created a **total ZIP** of Prep404 from **Source PC** (updated microservices architecture + updated Flutter client) and transferred it to **Target PC** (which currently has the older monolith version around GitHub commit `1e8d93e`).

---

## Phase 1: What to Check BEFORE Touching Anything (on Target PC)

Run these checks on the **Target PC** before extracting or overwriting anything:

### 1. Check the Old `Prep404` Folder for Unique Local Work
Inside your existing `Prep404` folder on the Target PC:
- Run `git status -s` — make sure there are no unique, unsaved code changes you still need to keep.
- Check if the Target PC has its own local `BookScans/` folder or custom `.env` keys that don't exist on the Source PC.
- Check if old Docker containers from the old `docker-compose.yml` are currently running:
  ```powershell
  cd <path-to-old-Prep404>
  docker compose ps
  ```
  If old Postgres (`5432`), Redis (`6379`), or `server` containers are running, stop them so ports don't collide later:
  ```powershell
  docker compose down
  ```

### 2. Check Prerequisites Installed on Target PC
Verify these tools are installed and on `PATH`:
- **Flutter SDK** (`flutter --version`) — Dart `>=3.3.0 <4.0.0` (required by `pubspec.yaml`)
- **Docker Desktop** (`docker --version` and `docker compose version`) — for running the `microservices/prep404-infra` stack
- **Node.js & npm** (`node -v`, `npm -v`) — needed if running `prep404-admin`, `prep404-landing`, `prep404-pay`, or DB migration scripts outside Docker
- **7-Zip** (recommended) or `tar.exe` — Windows Explorer's built-in zip extractor can fail on deep `node_modules/` paths (>260 characters)

### 3. Check Disk Space & Extraction Path
- Because it was a **total ZIP**, make sure you have **~10 GB free** on the target drive before extracting and cleaning caches.
- Extract to a **short path** near the drive root (e.g., `F:\01_Development_Projects\Prep404` or `D:\Projects\Prep404`) rather than deep inside `C:\Users\<name>\Desktop\...` to avoid Windows path-length errors.

---

## Phase 2: What to Merge vs. Replace vs. Delete

> **CRITICAL RULE:** Do **NOT** use Windows Explorer "Copy & Replace" into the old `Prep404` folder.  
> Windows Copy & Replace only **adds and overwrites** files—it does **not delete** old removed files (`server/`, root `docker-compose.yml`, deleted Flutter screens). Leftover old files will cause Dart compile errors.

### Exact Folder-by-Folder Decision Table

| Path / Item | What Changed Since `1e8d93e` | Action on Target PC |
|---|---|---|
| `server/`, root `docker-compose.yml`, root `SETUP_GUIDE.md` | **Deleted** (replaced by `microservices/` and `docs/guides/SETUP_GUIDE.md`) | **Must be deleted** from Target PC |
| Deleted `lib/` files (`language_selector_screen.dart`, `analytics_dashboard_screen.dart`, old dashboard/map widgets) | **Deleted / refactored** | **Must be deleted** from Target PC |
| `lib/`, `pubspec.yaml`, `pubspec.lock`, `android/`, `web/`, `assets/`, `shaders/`, `test/` | **Majorly updated & expanded** | **Take 100% from ZIP** |
| `microservices/` (all 12 folders) | **Brand new** (replaces `server/`) | **Take 100% from ZIP** |
| `supabase/migrations/`, `docs/`, `question_pipeline/`, `zero-to-launch/`, `.planning/`, `.github/`, `.gitignore`, `prep404_features_and_specifications.md` | **New / updated** | **Take 100% from ZIP** |
| `.env`, `google-services.json`, `prep404fcm-firebase-adminsdk-*.json` | **New / updated** (ignored by Git) | **Take from ZIP**, then verify endpoints |
| `microservices/prep404-admin/.env.local`, `prep404-auth-service/.env`, `prep404-billing-service/.env`, `prep404-pay/.env.local` | **New** (ignored by Git) | **Take from ZIP**, then verify endpoints |
| `.dart_tool/`, `.flutter-plugins-dependencies`, `build/` | Contains **Source PC hardcoded paths** | **Delete & regenerate** on Target PC (`flutter clean && flutter pub get`) |
| `microservices/*/.next/` and `microservices/*/node_modules/` | Windows build caches from Source PC | **Keep only if working; delete & `npm install`** if path/native errors occur (Docker ignores these and builds fresh) |
| `BookScans/` | Directory symlink/junction on Source PC | **Verify**: if empty/broken after unzip, copy or relink from Target/Source PC's real `BookScans` folder |
| `.git/` | Source PC's `.git` (commit `1e8d93e` + uncommitted changes) | **Take from ZIP** if you want the exact same Git state |

---

## Phase 3: How to Merge Safely (Choose One Method)

### Method 1: Clean Folder Swap (Recommended — Fastest & Safest)
1. Rename your existing folder on the Target PC:
   ```powershell
   Rename-Item "C:\path\to\Prep404" "Prep404-old"
   ```
2. Extract the transferred ZIP (using 7-Zip or `tar.exe`) into a clean `Prep404` folder at the exact same location.
3. If `Prep404-old` had anything unique you still want (such as a local `BookScans` folder or custom local `.env` values), copy **only those specific items** from `Prep404-old` into `Prep404`.
4. Keep `Prep404-old` until Phase 5 verification passes, then delete it.

### Method 2: In-Place Mirror Merge (`robocopy /MIR`)
Use this if you want to update the existing folder path directly while guaranteeing old removed files (`server/`, deleted `lib/` files) are removed:
1. Extract the transferred ZIP to a staging folder, e.g., `D:\Temp\Prep404_New`.
2. Mirror it onto the existing `Prep404` folder (add `BookScans` to `/XD` if the Target PC already has its own local `BookScans` you want to keep):
   ```powershell
   robocopy "D:\Temp\Prep404_New" "C:\path\to\Prep404" /MIR /R:1 /W:1 /XD BookScans
   ```
   *(Review `robocopy` output: `*EXTRA File` / `*EXTRA Dir` lines show old monolith files being cleaned up.)*
3. Delete `D:\Temp\Prep404_New` after verification.

---

## Phase 4: What to Do Right After Merging (Target PC Setup)

Run all commands below inside your new `Prep404` root folder.

### Step 1: Clean Source-PC Flutter Paths & Re-verify Code
`.dart_tool/` and `.flutter-plugins-dependencies` from the Source PC point to the Source PC's filesystem and must be regenerated:
```powershell
flutter clean
flutter pub get
flutter analyze
```
**Expected result:** `flutter pub get` succeeds with no missing path errors, and `flutter analyze` completes without missing-import errors from old deleted files.

### Step 2: Check & Adjust `.env` Files for the Target PC
1. **Root `.env`** (used by Flutter):
   - Verify `SUPABASE_URL`, `SUPABASE_ANON_KEY`, `GOOGLE_CLIENT_ID`, `GOOGLE_WEB_CLIENT_ID`.
   - Verify backend endpoints match how you run on the Target PC:
     - Android Emulator → `API_HOST=http://10.0.2.2:4040`, `API_BASE_URL=http://10.0.2.2:4040/api/v1`, `WS_BATTLE_URL=ws://10.0.2.2:4040/ws/battle`
     - Windows Desktop / Web on same PC → `http://localhost:4040`
     - Physical phone on Wi-Fi → `http://<TARGET_PC_LAN_IP>:4040`
2. **Infra `.env`** (`microservices/prep404-infra/.env`):
   - Create it if missing:
     ```powershell
     cd microservices\prep404-infra
     copy .env.example .env
     ```
   - Fill `SUPABASE_URL`, `SUPABASE_ANON_KEY`, `GEMINI_API_KEY`, and `OLLAMA_BASE_URL` (default `http://host.docker.internal:11434` if Ollama runs locally on the Target PC, or your Tailscale/remote GPU URL).
3. **Service-specific `.env`s** — verify these transferred properly:
   - `microservices/prep404-admin/.env.local`
   - `microservices/prep404-auth-service/.env`
   - `microservices/prep404-billing-service/.env`
   - `microservices/prep404-pay/.env.local`

### Step 3: Start the Microservices Stack via Docker Compose
```powershell
cd microservices\prep404-infra
docker compose up --build -d
```
Check container status:
```powershell
docker compose ps
```
**Expected running services & ports:**
- `prep404_gateway` → `4040`
- `prep404_auth_service` → `4041`
- `prep404_exam_service` → `4042`
- `prep404_battle_service` → `4043`
- `prep404_ai_service` → `4044`
- `prep404_analytics_notify_service` → `4045`
- `prep404_cms_service` → `4046`
- `prep404_billing_service` → `4047`
- `prep404_admin` → `3001`
- `prep404_postgres` → `127.0.0.1:5432` (auto-initializes `db/schema.sql` on first fresh volume)
- `prep404_redis` → `127.0.0.1:6379`

*(If using an existing/external Postgres or Supabase DB and you need to check/apply SQL migrations, inspect `microservices/prep404-infra/db/run_migrations.js --status`.)*

### Step 4: If Running Any Node/Next.js App Outside Docker
If you run `prep404-admin`, `prep404-landing`, or `prep404-pay` directly via `npm run dev` on Windows and hit module/cache errors from Source PC paths:
```powershell
cd microservices\prep404-admin   # (or prep404-landing / prep404-pay)
Remove-Item .next -Recurse -Force -ErrorAction SilentlyContinue
# If native/symlink errors occur in node_modules:
# Remove-Item node_modules -Recurse -Force; npm install
npm run dev
```

---

## Phase 5: Final Verification Checklist

Tick off every item on the Target PC before deleting `Prep404-old` or the ZIP:

- [ ] Old monolith files (`server/`, root `docker-compose.yml`) are gone
- [ ] `flutter clean && flutter pub get && flutter analyze` runs cleanly
- [ ] Root `.env`, `google-services.json`, and `prep404fcm-firebase-adminsdk-*.json` exist at the root
- [ ] `docker compose ps` in `microservices/prep404-infra` shows all services + `postgres` + `redis` up/healthy
- [ ] Gateway responds at `http://localhost:4040` and Admin Studio loads at `http://localhost:3001`
- [ ] Flutter app launches (`flutter run`) and connects to the API gateway
- [ ] `BookScans/` is valid (not a broken shortcut) if you use book scanning on this PC

---

## Phase 6: Syncing Both PCs via Git & Submodules Going Forward

Prep404 now uses a **Master Umbrella Repo + 12 Connected Microservice Submodules**:
- **Master repo:** `https://github.com/rxxeron/prep404.git` (Flutter client, `supabase/`, `docs/`, `.gitmodules`)
- **12 connected private submodules** under `microservices/prep404-*` (secrets uploaded to GitHub Repo Secrets; local `.env` files stay ignored and private on each PC).

### First-Time Alignment on the Other PC (After Your Total ZIP Transfer)
Once the master repo is pushed from this PC, run this on the **other PC** to link its Git tracking with GitHub without overwriting your local `.env` files:
```powershell
git fetch origin
git reset --mixed origin/main
git submodule sync --recursive
git submodule update --init --recursive
```

### Fresh Clone on Any New PC
```powershell
git clone --recursive https://github.com/rxxeron/prep404.git
```

### Daily Sync Workflow Between Both PCs
- **Pulling updates (master + all microservices):**
  ```powershell
  git pull --recurse-submodules
  git submodule update --init --recursive
  ```
- **When you edit inside a microservice (e.g., `microservices/prep404-auth-service`):**
  1. Commit & push inside that microservice folder (`git add -A && git commit -m "..." && git push`).
  2. Commit & push the updated submodule pointer in the root `Prep404` repo (`git add microservices/prep404-auth-service && git commit -m "chore: bump auth-service submodule" && git push`).
