# Prep404 • Database Architecture & Complete Setup Guide

This guide details the complete database schema, Redis configuration, environment variables, and step-by-step instructions to run the **Prep404** platform (Backend Engine + Flutter Client).

---

## 1. Database Architecture & ER Design

The database is built on **PostgreSQL 15+** with relational integrity, JSONB semi-structured capability, and full GIN indexing.

### Entity Relationship Architecture

```mermaid
erDiagram
    USERS ||--o{ EXAM_SUBMISSIONS : submits
    USERS ||--o{ USER_PRACTICE_PROGRESS : retains
    USERS }o--|| LEAGUES : ranks_in
    PRIVATE_UNIVERSITIES ||--o{ UNIVERSITY_DISCIPLINES : offers
    PRIVATE_UNIVERSITIES ||--o{ EXAMS : schedules
    SUBJECTS ||--o{ TOPICS : contains
    TOPICS ||--o{ QUESTIONS : organizes
    EXAMS ||--|{ EXAM_QUESTIONS : contains
    QUESTIONS ||--|{ EXAM_QUESTIONS : included_in
    USERS ||--o{ BATTLE_ROOMS : competes_in

    USERS {
        uuid id PK
        varchar phone UK
        varchar full_name
        varchar medium "bangla | english"
        varchar english_curriculum "cambridge | edexcel"
        varchar academic_batch "HSC '24 | A-Level '24"
        varchar institution_name
        jsonb target_universities "['NSU', 'BRACU', 'IUB']"
        jsonb target_disciplines "Faculty map"
        int total_xp
        varchar current_league "ALPHA..OMEGA"
        int streak_days
    }

    PRIVATE_UNIVERSITIES {
        varchar id PK "nsu, brac, iub, aust, uiu"
        varchar code UK "NSU, BRACU, IUB"
        varchar full_name
        date exam_date "Late November 2026"
    }

    UNIVERSITY_DISCIPLINES {
        varchar id PK "nsu_cse, brac_bba"
        varchar university_id FK
        varchar name
        varchar category "engineering, business, pharmacy"
        jsonb exam_sections "['Math', 'English', 'Essay']"
    }

    QUESTIONS {
        uuid id PK
        varchar topic_id FK
        text question_text "LaTeX KaTeX enabled"
        boolean has_math
        jsonb options "Array of choices"
        varchar correct_option "A, B, C, D"
        text explanation
        jsonb hints "Socratic progressive steps"
        text_array target_universities "['NSU', 'BRACU']"
        text_array target_categories "['engineering']"
    }

    EXAM_SUBMISSIONS {
        uuid id PK
        uuid exam_id FK
        uuid user_id FK
        jsonb answers "Question -> Choice"
        float score "Negative marking adjusted"
        int time_taken_seconds
        int rank
    }

    USER_PRACTICE_PROGRESS {
        uuid user_id PK,FK
        varchar topic_id PK,FK
        int mastery_level "0..3 stars"
        float fsrs_stability "Memory in days"
        float fsrs_difficulty "Scale 1..10"
        timestamp due_date "Next review"
    }
```

---

## 2. Redis 7.2 High-Throughput Memory Architecture

Redis powers four high-concurrency real-time subsystems:

| Redis Feature | Data Structure | Key Pattern | Purpose & Benchmark |
| :--- | :--- | :--- | :--- |
| **Live Exam Leaderboard** | **Sorted Set (`ZSET`)** | `leaderboard:exam:{examId}` | Sub-millisecond rank retrieval among 100k+ candidates. Composite score: `score + (1 - time/100000)`. |
| **Single-Device Session Lock** | **String with TTL** | `session:active:{userId}` | Prevents credential sharing. Revokes previous session via Pub/Sub upon new login. |
| **Battle Matchmaking** | **List (`FIFO`)** | `queue:battle:{track}:{mode}` | Sub-second player pairing (`LPUSH` / `RPOP`). |
| **OTP Rate Limiter** | **String with TTL** | `ratelimit:otp:{phone}` | Sliding-window limiter: Max 3 OTP requests per 5-minute window. |

---

## 3. Environment Variables Configuration

Copy `server/.env.example` to `server/.env`:

```bash
cd server
copy .env.example .env
```

### Environment Variable Reference

```ini
# Server Port & Host
PORT=4040
HOST=0.0.0.0
NODE_ENV=development

# PostgreSQL Connection
DATABASE_URL=postgres://postgres:postgrespassword@localhost:5432/prep404

# Redis 7.2 Connection
REDIS_URL=redis://localhost:6379

# JWT Secret for Session Authentication
JWT_SECRET=prep404_super_secure_jwt_secret_key_change_me_in_production_2026

# OTP SMS Provider ('mock' for local dev: OTP is always 404404)
SMS_PROVIDER=mock
```

---

## 4. Step-by-Step Setup Instructions

### Option A: 1-Command Startup with Docker Compose (Recommended)

Make sure **Docker Desktop** is running, then in the project root:

```powershell
# In D:\Prep404
docker compose up -d
```

This automatically boots:
1. **PostgreSQL 15** on port `5432` and automatically runs [`schema.sql`](file:///D:/Prep404/server/src/db/schema.sql) & [`seeds.sql`](file:///D:/Prep404/server/src/db/seeds.sql).
2. **Redis 7.2** on port `6379` with disk persistence.
3. **Adminer Database Web UI** on `http://localhost:8080` (System: PostgreSQL, Server: `postgres`, User: `postgres`, Password: `postgrespassword`, DB: `prep404`).

---

### Option B: Native Installation (Without Docker)

#### 1. PostgreSQL 15+
1. Install PostgreSQL on your machine from [postgresql.org](https://www.postgresql.org/download/).
2. Create database and load schema:
```powershell
psql -U postgres -c "CREATE DATABASE prep404;"
psql -U postgres -d prep404 -f D:\Prep404\server\src\db\schema.sql
psql -U postgres -d prep404 -f D:\Prep404\server\src\db\seeds.sql
```

#### 2. Redis 7.2
1. Install Redis on Windows via WSL2 (`sudo apt install redis-server && sudo service redis-server start`) or native Windows port.
2. Confirm Redis is responding:
```powershell
redis-cli ping
# Response: PONG
```

---

## 5. Running the Backend Server

```powershell
cd D:\Prep404\server

# 1. Install dependencies (if not done)
npm install

# 2. Build TypeScript
npm run build

# 3. Start development server with hot-reload
npm run dev

# Or start compiled production server:
npm start
```

You will see:
```text
[Prep404 Server] Running on http://0.0.0.0:4040
[Prep404 Socket.IO] Live Battle Engine listening on path /socket.io/
[Redis] Connected to cluster successfully
```

---

## 6. Running the Flutter Client

Ensure your Flutter environment is ready (`flutter --version`).

```powershell
cd D:\Prep404

# 1. Fetch Flutter dependencies
flutter pub get

# 2. Run on connected Android Emulator or Physical Device
flutter run

# Or run in Chrome browser for testing:
flutter run -d chrome
```

---

## 7. End-to-End Flow Verification

Once the app opens:
1. **Medium Selection**: Choose **Bangla Medium** or **English Medium** (toggle Cambridge / Edexcel).
2. **Academic Profile**: Enter Name, Batch (`HSC '24` / `A-Level '24`), and College (`Notre Dame College` / `Mastermind`).
3. **Targeted Universities**:
   - Check **NSU** -> Select **CSE** & **BBA**.
   - Check **BRACU** -> Select **CSE**.
   - Check **IUB** -> Select **CSE**.
4. **Click "প্রস্তুতি শুরু করুন"**:
   - Lands on the **Private University Admission Dashboard**.
   - Inspect the **November Urgency Countdown Ticker** ("Days Left").
   - Inspect discipline-specific modules (**Quantitative Math**, **Higher Math Calculus**, **Critical Reading**).
5. **Launch Tests & Battles**:
   - Switch to **অনুশীলন ম্যাপ** to see Duolingo S-curve roadmap with FSRS spaced repetition alert badges.
   - Switch to **লাইভ ব্যাটেল** to start a 15-second real-time multiplayer PvP round.
   - Switch to **অ্যাথেনা ইনডেক্স** to view the predictive readiness gauge (e.g. 76.8% admission probability) and the 52-week activity heatmap.
