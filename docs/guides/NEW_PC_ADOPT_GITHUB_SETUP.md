# Prep404 — Other PC Adoption Guide (Pull-Only from GitHub, Do NOT Push)

> **Purpose:** Give this document to the **other PC** (or an AI coding agent on the other PC) so it adopts the **exact same GitHub Master + 12 Microservice Submodules setup** already pushed from the primary PC.
>
> **CRITICAL SAFETY RULE FOR THE OTHER PC:**  
> - **DO NOT run `git push`**, `git push --force`, `gh repo create`, or `push_all_repos.ps1` on the other PC during setup.  
> - Everything is **already pushed to GitHub** from the primary PC (`rxxeron/prep404` + all 12 private `rxxeron/prep404-*` repos).  
> - The other PC must **ONLY pull/clone from GitHub** and restore local `.env` / Firebase secret files.

---

## Target State (What the Other PC Must End Up With)
- **Master repo:** `https://github.com/rxxeron/prep404.git` on branch `main` tracking `origin/main`
- **12 connected private submodules** under `microservices/` (each on branch `main` tracking `origin/main`):
  - `prep404-gateway`, `prep404-auth-service`, `prep404-exam-service`, `prep404-battle-service`, `prep404-ai-service`, `prep404-analytics-notify-service`, `prep404-cms-service`, `prep404-billing-service`, `prep404-admin`, `prep404-landing`, `prep404-pay`, `prep404-infra`
- **Preserved local-only files** (not in Git):
  - Root: `.env`, `google-services.json`, `prep404fcm-firebase-adminsdk-*.json`
  - Services: `microservices/prep404-admin/.env.local`, `microservices/prep404-auth-service/.env`, `microservices/prep404-billing-service/.env`, `microservices/prep404-pay/.env.local` (and `microservices/prep404-infra/.env` if present)
  - Optional heavy local folders if needed on that PC: `BookScans/`, `datasets_for_ai/`, `tools/datasets/`, `remote_ai_service/`

---

## Step 1: Authenticate GitHub CLI on the Other PC
All 12 microservice submodules are **private**, so Git on the other PC must be authenticated as `rxxeron` before cloning/updating submodules:

```powershell
gh auth status
```
If not signed in as `rxxeron`, run:
```powershell
gh auth login
# Select: GitHub.com -> HTTPS -> Login with a web browser
```
Also ensure Git uses `gh` credentials if needed:
```powershell
gh auth setup-git
```

---

## Step 2: Adopt the Exact GitHub Setup (Without Pushing Anything)

> **Why a clean clone + secret restore is safest:**  
> If the other PC has an older `Prep404` folder or a ZIP copied *before* submodules were linked, in-place `git pull` / `git submodule update` can collide with old `server/` files, unrelated commit history, or pre-existing non-empty `microservices/*` folders. A fresh recursive clone guarantees an exact 1:1 match with zero leftover files.

Run this PowerShell block from the **parent directory** of your `Prep404` folder (for example, `F:\01_Development_Projects`):

```powershell
$ParentDir = "F:\01_Development_Projects"   # <-- Adjust to your parent folder on the other PC
$RepoDir   = Join-Path $ParentDir "Prep404"
$OldDir    = Join-Path $ParentDir "Prep404-old"

# 1. Stop any old Docker containers if running
if (Test-Path "$RepoDir\microservices\prep404-infra\docker-compose.yml") {
  Push-Location "$RepoDir\microservices\prep404-infra"; docker compose down; Pop-Location
} elseif (Test-Path "$RepoDir\docker-compose.yml") {
  Push-Location $RepoDir; docker compose down; Pop-Location
}

# 2. Rename existing folder (ZIP or old setup) to Prep404-old so nothing is lost
if (Test-Path $OldDir) { Remove-Item $OldDir -Recurse -Force }
if (Test-Path $RepoDir) { Rename-Item $RepoDir "Prep404-old" }

# 3. Fresh recursive clone from GitHub (PULL-ONLY)
Set-Location $ParentDir
git clone --recursive https://github.com/rxxeron/prep404.git Prep404
if ($LASTEXITCODE -ne 0) { throw "Clone failed. Check gh auth login / permissions." }

# 4. Put every microservice submodule onto branch 'main' tracking origin/main
Set-Location $RepoDir
git submodule foreach "git checkout main"
```

---

## Step 3: Restore Local `.env`, Firebase Secrets & Optional Local Data
Copy your ignored secrets (and any heavy local-only folders you transferred in the ZIP) from `Prep404-old` into the fresh `Prep404` folder:

```powershell
$RepoDir = "F:\01_Development_Projects\Prep404"
$OldDir  = "F:\01_Development_Projects\Prep404-old"

# 1. Root secrets
foreach ($f in @(".env", "google-services.json")) {
  if (Test-Path "$OldDir\$f") { Copy-Item "$OldDir\$f" "$RepoDir\$f" -Force }
}
Get-ChildItem $OldDir -Filter "*firebase-adminsdk*.json" -File -ErrorAction SilentlyContinue | ForEach-Object {
  Copy-Item $_.FullName (Join-Path $RepoDir $_.Name) -Force
}

# 2. Microservice .env files
$svcEnvs = @(
  "microservices\prep404-admin\.env.local",
  "microservices\prep404-auth-service\.env",
  "microservices\prep404-billing-service\.env",
  "microservices\prep404-pay\.env.local",
  "microservices\prep404-infra\.env",
  "microservices\prep404-infra\.env.prod"
)
foreach ($rel in $svcEnvs) {
  if (Test-Path "$OldDir\$rel") { Copy-Item "$OldDir\$rel" "$RepoDir\$rel" -Force }
}

# 3. Optional local-only folders from ZIP (uncomment any you need on this PC)
# foreach ($dir in @("BookScans", "datasets_for_ai", "tools\datasets", "remote_ai_service")) {
#   if (Test-Path "$OldDir\$dir") { robocopy "$OldDir\$dir" "$RepoDir\$dir" /E /R:1 /W:1 }
# }
```

---

## Step 4: Regenerate Dependencies & Start Services

1. **Flutter app:**
   ```powershell
   cd $RepoDir
   flutter clean
   flutter pub get
   flutter analyze
   ```
   *(Verify `.env` `API_HOST` / `API_BASE_URL` matches `http://10.0.2.2:4040` for Android Emulator or `http://localhost:4040` for Windows/Web.)*

2. **Microservices stack (Docker Compose):**
   ```powershell
   cd "$RepoDir\microservices\prep404-infra"
   if (-not (Test-Path ".env")) { Copy-Item ".env.example" ".env" }
   docker compose up --build -d
   docker compose ps
   ```

---

## Step 5: Verify Exact Sync (Zero Unpushed Changes)
Run this check on the other PC to confirm it matches GitHub 1:1 and has nothing waiting to push:

```powershell
cd $RepoDir
git status -sb
git submodule status
git submodule foreach "git status -sb"
```

**Expected output:**
- Root: `## main...origin/main` (clean, no ahead/behind)
- Every submodule: leading space + commit SHA + `(heads/main)`, and `## main...origin/main`
- Once verified, you can safely delete `Prep404-old`.

---

## Rules for Future Syncs on Either PC
- **Always pull everything together:**
  ```powershell
  git pull --recurse-submodules
  git submodule update --init --recursive
  git submodule foreach "git checkout main"
  ```
- **Only push from a PC where you intentionally made new edits.** If you edit inside `microservices/<service>`, commit & push inside that service first, then commit & push the updated submodule pointer in the root `Prep404` repo.
