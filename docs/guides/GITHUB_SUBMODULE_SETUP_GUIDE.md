# Prep404 — GitHub Master & Microservice Submodules Setup Guide

This guide documents the **live GitHub repository architecture** for Prep404 and explains how to adopt, clone, pull, and push across multiple PCs.

---

## 1. Repository Architecture Overview

Prep404 uses **1 Master Umbrella Repository** connected to **12 Private Microservice Submodules** via [.gitmodules](file:///f:/01_Development_Projects/Prep404/.gitmodules).

### A. Master Repository (`rxxeron/prep404` — Public, branch `main`)
URL: `https://github.com/rxxeron/prep404.git`  
Contains:
- **Flutter client:** `lib/`, `android/`, `web/`, `assets/`, `shaders/`, `test/`, `pubspec.yaml`, `pubspec.lock`
- **Database & docs:** `supabase/migrations/`, `docs/`, `.planning/`, `prep404_features_and_specifications.md`, `README.md`, `INDEX.md`
- **Pipelines & scripts:** `question_pipeline/`, `tools/` scripts, `Brand Identity/`, `public/`, `.github/`, `.agents/`, `zero-to-launch/`
- **Submodule pointers:** [.gitmodules](file:///f:/01_Development_Projects/Prep404/.gitmodules)

### B. 12 Connected Private Microservice Submodules (`microservices/*`)

| Local Path | GitHub Repository | Purpose / Port |
|---|---|---|
| `microservices/prep404-gateway` | `rxxeron/prep404-gateway` | Nginx API Gateway (`:4040`) |
| `microservices/prep404-auth-service` | `rxxeron/prep404-auth-service` | Auth, onboarding & support (`:4041`) |
| `microservices/prep404-exam-service` | `rxxeron/prep404-exam-service` | Exam, question bank & practice (`:4042`) |
| `microservices/prep404-battle-service` | `rxxeron/prep404-battle-service` | Real-time 1v1 PvP battle & leaderboard (`:4043`) |
| `microservices/prep404-ai-service` | `rxxeron/prep404-ai-service` | AI Socratic tutor & variant generator (`:4044`) |
| `microservices/prep404-analytics-notify-service` | `rxxeron/prep404-analytics-notify-service` | Analytics, streaks & notifications (`:4045`) |
| `microservices/prep404-cms-service` | `rxxeron/prep404-cms-service` | Admin CMS & blueprints (`:4046`) |
| `microservices/prep404-billing-service` | `rxxeron/prep404-billing-service` | Billing & webhooks (`:4047`) |
| `microservices/prep404-admin` | `rxxeron/prep404-admin` | Next.js Admin Studio (`:3001`) |
| `microservices/prep404-landing` | `rxxeron/prep404-landing` | Next.js Landing Site (`:3000`) |
| `microservices/prep404-pay` | `rxxeron/prep404-pay` | Payment web app |
| `microservices/prep404-infra` | `rxxeron/prep404-infra` | Docker Compose, `db/` migrations/seeds, `push_all_repos.ps1` |

> **Legacy repos note:** Older GitHub repos `rxxeron/prep404_server`, `rxxeron/prep404_admin`, and `rxxeron/prep404-landing-page` are obsolete and **not** connected to this setup.

### C. What Stays Outside Git (Protected by `.gitignore`)
- **Secrets & `.env` files** (stored encrypted in GitHub Repo Secrets for CI/CD, kept per PC on disk):
  - Root: `.env`, `google-services.json`, `prep404fcm-firebase-adminsdk-fbsvc-77be9f4359.json`
  - Services: `prep404-admin/.env.local`, `prep404-auth-service/.env`, `prep404-billing-service/.env`, `prep404-pay/.env.local` (plus `prep404-infra/.env` / `.env.prod`)
- **Heavy local data & archives:** `BookScans/`, `datasets_for_ai/`, `tools/datasets/`, `tools/extracted_data/`, `archive/`, `pitch_video/*.mp4`, `remote_ai_service/` binaries/tokens/scripts
- **Caches & build outputs:** `node_modules/`, `.next/`, `.dart_tool/`, `build/`, `graphify-out/`, `.wrangler/`

---

## 2. Adopting This Setup on Your Other PC (Already Transferred via ZIP)

Because you already transferred the full project folder via ZIP, follow these steps on the other PC to connect it cleanly to GitHub **without** overwriting your local `.env` or secret files:

1. **Authenticate GitHub on the other PC** (required because the 12 microservice submodules are **private**):
   ```powershell
   gh auth login
   # Choose GitHub.com -> HTTPS -> Login with browser (account: rxxeron)
   ```
2. **Align the master repo & submodules with GitHub:**
   ```powershell
   cd <path-to-Prep404>
   git fetch origin
   git reset --mixed origin/main
   git branch --set-upstream-to=origin/main main
   git submodule sync --recursive
   git submodule update --init --recursive
   ```
3. **Ensure each submodule is on branch `main` (not detached HEAD):**
   ```powershell
   git submodule foreach "git checkout main"
   ```
4. **Verify everything is clean and synced:**
   ```powershell
   git status -sb
   git submodule status
   ```
   - `git status -sb` should show `## main...origin/main` with no unwanted modifications.
   - `git submodule status` should list all 12 paths with a leading space (no `+` or `-`).
5. **Regenerate machine-specific Flutter caches:**
   ```powershell
   flutter clean
   flutter pub get
   ```

---

## 3. Setting Up on a Brand-New PC (Fresh Clone, No ZIP)

1. **Sign in to GitHub CLI** (needed for the 12 private submodules):
   ```powershell
   gh auth login
   ```
2. **Clone master repo + all 12 submodules in one command:**
   ```powershell
   git clone --recursive https://github.com/rxxeron/prep404.git Prep404
   cd Prep404
   git submodule foreach "git checkout main"
   ```
   *(If you forgot `--recursive` during clone, run `git submodule update --init --recursive`.)*
3. **Restore `.env` and secret files:**
   > **Important:** GitHub Repository Secrets are write-only/encrypted (GitHub will not let you download secret values back via `gh`). Copy your `.env` and Firebase JSON files from your primary PC or password vault, or recreate them from each `.env.example`:
   - Root: `.env` (from `.env.example`), `google-services.json`, `prep404fcm-firebase-adminsdk-fbsvc-77be9f4359.json`
   - `microservices/prep404-admin/.env.local` (from `.env.local.example`)
   - `microservices/prep404-auth-service/.env` (from `.env.example`)
   - `microservices/prep404-billing-service/.env` (from `.env.example`)
   - `microservices/prep404-pay/.env.local` (from `.env.example`)
   - `microservices/prep404-infra/.env` (from `.env.example`)
4. **Install dependencies & start services:**
   ```powershell
   flutter pub get
   cd microservices\prep404-infra
   docker compose up --build -d
   ```

---

## 4. Daily Git Workflow (Avoiding Submodule Pitfalls)

### Pulling Updates Across Master + All 12 Microservices
Always pull with `--recurse-submodules`:
```powershell
git pull --recurse-submodules
git submodule update --init --recursive
git submodule foreach "git checkout main"
```

### Making & Pushing Changes
- **Case 1: You only edited Flutter (`lib/`), `docs/`, `supabase/`, etc. (root repo):**
  ```powershell
  git add -A
  git commit -m "feat: your change"
  git push origin main
  ```
- **Case 2: You edited inside a microservice (example: `microservices/prep404-auth-service`):**
  1. **Commit & push inside the microservice first:**
     ```powershell
     cd microservices\prep404-auth-service
     git checkout main
     git add -A
     git commit -m "feat(auth): your change"
     git push origin main
     ```
  2. **Update the pointer in the master repo:**
     ```powershell
     cd ..\..
     git add microservices\prep404-auth-service
     git commit -m "chore: update prep404-auth-service pointer"
     git push origin main
     ```

### Updating GitHub Repository Secrets
Whenever you change an `.env` key on your PC and want CI/CD on GitHub to have the new value:
```powershell
# Example for a service:
gh secret set -f microservices\prep404-auth-service\.env -R rxxeron/prep404-auth-service

# Example for prep404-pay (also uses Actions vars in deploy.yml):
gh secret set -f microservices\prep404-pay\.env.local -R rxxeron/prep404-pay
gh variable set NEXT_PUBLIC_API_URL --body "https://api.prep404.com" -R rxxeron/prep404-pay
```
