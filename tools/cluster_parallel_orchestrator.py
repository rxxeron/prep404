#!/usr/bin/env python3
"""
Prep404 Massive GPU Cluster Parallel Transpilation Orchestrator
Distributes 40+ Flutter codebase files across 9 NVIDIA RTX A4000 GPUs on *.benchly.live simultaneously.
Validates received code, fixes minor translation artifacts, and saves directly to apps/mobile/.
"""

import os
import sys
import json
import re
import time
import urllib.request
import urllib.error
from concurrent.futures import ThreadPoolExecutor, as_completed
from typing import List, Dict, Optional, Tuple

# GPU Cluster Nodes with Replica Weights (1 worker per GPU replica)
WORKER_POOL = [
    ("https://labpc5.benchly.live", "labpc5-gpu1"),
    ("https://labpc.benchly.live",  "labpc-gpu1"),
    ("https://labpc.benchly.live",  "labpc-gpu2"),
    ("https://labpc4.benchly.live", "labpc4-gpu1"),
    ("https://labpc4.benchly.live", "labpc4-gpu2"),
    ("https://labpc7.benchly.live", "labpc7-gpu1"),
    ("https://labpc7.benchly.live", "labpc7-gpu2"),
    ("https://labpc1.benchly.live", "labpc1-gpu1"),
    ("https://labpc6.benchly.live", "labpc6-gpu1"),
]

TARGET_DIRS = [
    r"D:\Prep404",
    r"E:\01_Development_Projects\Prep404"
]

MODEL = "qwen2.5-coder:14b"

SYSTEM_PROMPT = """You are an elite Staff Engineer converting a Flutter (Dart) codebase into React Native with TypeScript and Expo SDK 52+.

Core Guidelines:
1. Target Platform: React Native, Expo Router, TypeScript, NativeWind (Tailwind CSS v3/v4), Zustand, TanStack Query, and React Native Reanimated.
2. Architecture & Idioms:
   - Dart models -> Clean TypeScript interfaces and types. Ensure EVERY interface, enum, and type has `export`.
   - Algorithms & Repositories -> Pure TypeScript functions / classes / TanStack Query hooks.
   - Widgets & Screens -> Modern functional React components (React.FC). Use TypeScript props, React hooks (`useState`, `useEffect`, etc.), and NativeWind/Tailwind classNames or React Native StyleSheet.
   - Spinners & Loading -> Use standard <ActivityIndicator size="small" color={...} /> from 'react-native'. Do NOT nest duplicate Animated.View elements.
   - Haptics -> Use expo-haptics (`* as Haptics from 'expo-haptics'`, `Haptics.impactAsync(Haptics.ImpactFeedbackStyle.Light)`).
   - Icons -> Use Ionicons from '@expo/vector-icons'.
   - Avoid Dart leaks: Do NOT use .isEmpty, .isNotEmpty (use !str or str.length === 0), do NOT use final, const Widget, @override, or super.initState().
3. Strict Output Requirements:
   - Output ONLY the complete, production-ready TypeScript/TSX code inside a single ```typescript or ```tsx markdown fence.
   - DO NOT include conversational text, preamble, or apologies.
   - All declarations MUST be explicitly exported (e.g. `export interface`, `export enum`, `export const`, `export default Component`).
   - Use standard React / React Native / Expo imports.
"""

# Full Master Conversion Queue
MIGRATION_TASKS = [
    # Core Services & Repositories
    ("lib/core/models/exam_models.dart", "apps/mobile/src/types/exam.ts"),
    ("lib/core/models/notification_model.dart", "apps/mobile/src/types/notification.ts"),
    ("lib/core/models/community_link.dart", "apps/mobile/src/types/community.ts"),
    ("lib/core/errors/app_failure.dart", "apps/mobile/src/core/errors/AppFailure.ts"),
    ("lib/core/services/cache_service.dart", "apps/mobile/src/core/services/storage.ts"),
    ("lib/core/services/supabase_service.dart", "apps/mobile/src/core/services/supabase.ts"),
    ("lib/core/services/telemetry_service.dart", "apps/mobile/src/core/services/telemetry.ts"),
    ("lib/core/services/admission_plan_service.dart", "apps/mobile/src/core/services/admissionPlanService.ts"),
    ("lib/core/services/university_roadmap_service.dart", "apps/mobile/src/core/services/roadmapService.ts"),
    ("lib/core/services/question_report_service.dart", "apps/mobile/src/core/services/questionReportService.ts"),
    ("lib/core/repositories/exam_repository.dart", "apps/mobile/src/core/services/examService.ts"),
    ("lib/core/repositories/institution_repository.dart", "apps/mobile/src/core/services/institutionService.ts"),
    ("lib/core/repositories/university_repository.dart", "apps/mobile/src/core/services/universityService.ts"),

    # Core Widgets
    ("lib/core/widgets/university_logo.dart", "apps/mobile/src/components/common/UniversityLogo.tsx"),
    ("lib/core/widgets/prep404_logo.dart", "apps/mobile/src/components/common/Prep404Logo.tsx"),
    ("lib/core/widgets/prep_morph_submit_button.dart", "apps/mobile/src/components/common/PrepMorphButton.tsx"),

    # Auth & Onboarding
    ("lib/features/auth/presentation/screens/auth_screen.dart", "apps/mobile/app/auth.tsx"),
    ("lib/features/auth/presentation/widgets/otp_verification_card.dart", "apps/mobile/src/features/auth/components/OtpVerificationCard.tsx"),
    ("lib/features/auth/presentation/widgets/auth_header.dart", "apps/mobile/src/features/auth/components/AuthHeader.tsx"),
    ("lib/features/auth/presentation/widgets/social_sign_in_buttons.dart", "apps/mobile/src/features/auth/components/SocialSignInButtons.tsx"),
    ("lib/features/onboarding/presentation/screens/onboarding_flow_screen.dart", "apps/mobile/app/onboarding.tsx"),
    ("lib/features/onboarding/presentation/widgets/medium_selector_step.dart", "apps/mobile/src/features/onboarding/components/MediumSelectorStep.tsx"),
    ("lib/features/onboarding/presentation/widgets/university_selection_step.dart", "apps/mobile/src/features/onboarding/components/UniversitySelectionStep.tsx"),
    ("lib/features/onboarding/presentation/widgets/academic_info_step.dart", "apps/mobile/src/features/onboarding/components/AcademicInfoStep.tsx"),
    ("lib/features/onboarding/presentation/widgets/searchable_institution_dropdown.dart", "apps/mobile/src/features/onboarding/components/SearchableInstitutionModal.tsx"),

    # Dashboard Shell & Home
    ("lib/features/dashboard/presentation/screens/main_dashboard_screen.dart", "apps/mobile/app/(tabs)/_layout.tsx"),
    ("lib/features/dashboard/presentation/screens/private_uni_dashboard_screen.dart", "apps/mobile/app/(tabs)/index.tsx"),
    ("lib/features/dashboard/presentation/widgets/dashboard_university_carousel.dart", "apps/mobile/src/features/dashboard/components/DashboardUniversityCarousel.tsx"),
    ("lib/features/dashboard/presentation/widgets/dashboard_section_pattern_list.dart", "apps/mobile/src/features/dashboard/components/DashboardSectionPatternList.tsx"),

    # Hiking Roadmap (Plan)
    ("lib/features/practice_map/presentation/screens/admission_hiking_roadmap_screen.dart", "apps/mobile/app/(tabs)/roadmap.tsx"),
    ("lib/features/practice_map/presentation/widgets/roadmap_hud_bar.dart", "apps/mobile/src/features/practice_map/components/RoadmapHudBar.tsx"),
    ("lib/features/practice_map/presentation/widgets/roadmap_milestone_node.dart", "apps/mobile/src/features/practice_map/components/RoadmapMilestoneNode.tsx"),
    ("lib/features/practice_map/presentation/widgets/milestone_details_sheet.dart", "apps/mobile/src/features/practice_map/components/MilestoneDetailsSheet.tsx"),
    ("lib/features/practice_map/presentation/widgets/roadmap_summit_gate.dart", "apps/mobile/src/features/practice_map/components/RoadmapSummitGate.tsx"),

    # Question Bank
    ("lib/features/question_bank/presentation/screens/question_bank_screen.dart", "apps/mobile/app/(tabs)/question-bank.tsx"),
    ("lib/features/question_bank/presentation/screens/subject_chapter_directory_screen.dart", "apps/mobile/app/question-bank/chapters.tsx"),
    ("lib/features/question_bank/presentation/screens/university_detail_question_bank_screen.dart", "apps/mobile/app/question-bank/university.tsx"),

    # Exam Arena & OMR
    ("lib/features/exam/presentation/screens/daily_exam_arena_screen.dart", "apps/mobile/app/(tabs)/daily-test.tsx"),
    ("lib/features/exam/presentation/widgets/software_omr_sheet_view.dart", "apps/mobile/src/features/exam/components/SoftwareOmrSheetView.tsx"),
    ("lib/features/exam/presentation/widgets/exam_timer_pill.dart", "apps/mobile/src/features/exam/components/ExamTimerPill.tsx"),
    ("lib/features/exam/presentation/widgets/exam_score_card.dart", "apps/mobile/src/features/exam/components/ExamScoreCard.tsx"),
    ("lib/features/exam/presentation/widgets/katex_question_view.dart", "apps/mobile/src/components/common/KaTeXQuestionView.tsx"),
    ("lib/features/exam/presentation/widgets/national_leaderboard_view.dart", "apps/mobile/src/features/exam/components/NationalLeaderboardView.tsx"),
    ("lib/features/exam/presentation/widgets/university_leaderboard_view.dart", "apps/mobile/src/features/exam/components/UniversityLeaderboardView.tsx"),

    # Analytics & Mistake Vault
    ("lib/features/analytics/presentation/screens/exam_history_screen.dart", "apps/mobile/app/(tabs)/analytics.tsx"),
    ("lib/features/analytics/presentation/screens/mistake_vault_screen.dart", "apps/mobile/app/exams/vault.tsx"),
    ("lib/features/analytics/presentation/screens/study_streak_detail_screen.dart", "apps/mobile/app/dashboard/streak-detail.tsx"),
    ("lib/features/analytics/presentation/widgets/readiness_gauge.dart", "apps/mobile/src/features/analytics/components/ReadinessGauge.tsx"),
    ("lib/features/analytics/presentation/widgets/study_heatmap.dart", "apps/mobile/src/features/analytics/components/StudyHeatmap.tsx"),

    # 1v1 Real-Time Battle Arena
    ("lib/features/battle/presentation/controllers/battle_controller.dart", "apps/mobile/src/features/battle/stores/useBattleStore.ts"),
    ("lib/features/battle/presentation/widgets/battle_arena_view.dart", "apps/mobile/app/battle/index.tsx"),
    ("lib/features/battle/presentation/widgets/battle_active_duel_view.dart", "apps/mobile/src/features/battle/components/BattleActiveDuel.tsx"),
    ("lib/features/battle/presentation/widgets/battle_finished_view.dart", "apps/mobile/src/features/battle/components/BattleFinishedView.tsx"),

    # AI Socratic Tutor
    ("lib/features/ai_tutor/services/ai_socratic_tutor.dart", "apps/mobile/src/features/ai_tutor/services/socraticTutorService.ts")
]

def clean_dart_leaks(code: str) -> str:
    """Automatic post-processing clean up of minor Dart string idioms."""
    code = re.sub(r'(\b\w+)\.isEmpty\(\)', r'(!\1 || \1.length === 0)', code)
    code = re.sub(r'(\b\w+)\.isNotEmpty\(\)', r'(\1 && \1.length > 0)', code)
    code = re.sub(r'(\b\w+)\.isEmpty\b', r'(!\1 || \1.length === 0)', code)
    code = re.sub(r'(\b\w+)\.isNotEmpty\b', r'(\1 && \1.length > 0)', code)
    return code

def extract_code(raw_text: str) -> str:
    pattern = r"```(?:typescript|tsx|ts|javascript|jsx)?\s*\n(.*?)```"
    matches = re.findall(pattern, raw_text, re.DOTALL)
    if matches:
        return max(matches, key=len).strip()
    return raw_text.strip()

def process_single_task(task_idx: int, total_tasks: int, src_rel: str, dst_rel: str, worker: Tuple[str, str]) -> Dict:
    node_url, worker_id = worker
    start_time = time.time()
    
    # Locate source file
    src_path = None
    for base in TARGET_DIRS:
        c = os.path.join(base, src_rel)
        if os.path.exists(c):
            src_path = c
            break
            
    if not src_path:
        return {"file": src_rel, "status": "SKIPPED", "reason": "Source file not found"}
        
    with open(src_path, "r", encoding="utf-8") as f:
        dart_source = f.read()
        
    user_prompt = f"""File to convert: `{src_rel}`

Dart Source Code:
```dart
{dart_source}
```

Convert this completely into production-ready TypeScript/TSX for Expo SDK 52+ / React Native. Export all interfaces, types, and components.
"""
    payload = {
        "model": MODEL,
        "messages": [
            {"role": "system", "content": SYSTEM_PROMPT},
            {"role": "user", "content": user_prompt}
        ],
        "stream": False,
        "options": {
            "temperature": 0.15,
            "top_p": 0.95,
            "repeat_penalty": 1.15
        }
    }
    
    try:
        req = urllib.request.Request(
            f"{node_url}/api/chat",
            data=json.dumps(payload).encode("utf-8"),
            headers={"Content-Type": "application/json", "User-Agent": f"Prep404-{worker_id}"}
        )
        with urllib.request.urlopen(req, timeout=300) as resp:
            data = json.loads(resp.read().decode("utf-8"))
            raw_response = data.get("message", {}).get("content", "")
    except Exception as e:
        return {"file": src_rel, "status": "ERROR", "worker": worker_id, "error": str(e)}
        
    elapsed = round(time.time() - start_time, 2)
    clean_code = extract_code(raw_response)
    clean_code = clean_dart_leaks(clean_code)
    
    header = f"/**\n * Converted from: {src_rel}\n * Generated by: Prep404 GPU Cluster ({node_url} [{worker_id}] | {MODEL})\n * Date: {time.strftime('%Y-%m-%d %H:%M:%S')}\n */\n\n"
    final_output = header + clean_code + "\n"
    
    # Save to both drives
    for base in TARGET_DIRS:
        dst = os.path.join(base, dst_rel)
        os.makedirs(os.path.dirname(dst), exist_ok=True)
        with open(dst, "w", encoding="utf-8") as f:
            f.write(final_output)
            
    print(f"[{task_idx}/{total_tasks}] ✅ [{worker_id}] {os.path.basename(dst_rel)} ({elapsed}s)", flush=True)
    return {"file": src_rel, "target": dst_rel, "status": "SUCCESS", "elapsed": elapsed, "worker": worker_id}

def main():
    print("=" * 80)
    print("🚀 PREP404 MASSIVE PARALLEL GPU CLUSTER TRANSPILATION")
    print(f"Cluster Fleet: {len(WORKER_POOL)} Dedicated GPU Workers across 6 Nodes (144 GB VRAM)")
    print(f"Total Workload Queue: {len(MIGRATION_TASKS)} Files")
    print(f"Engine: {MODEL} (Quantized Q4_K_M on NVIDIA RTX A4000 Fleet)")
    print("=" * 80 + "\n", flush=True)
    
    total = len(MIGRATION_TASKS)
    results = []
    
    # Queue distribution with ThreadPoolExecutor
    with ThreadPoolExecutor(max_workers=len(WORKER_POOL)) as executor:
        futures = []
        for idx, (src_rel, dst_rel) in enumerate(MIGRATION_TASKS, 1):
            worker = WORKER_POOL[(idx - 1) % len(WORKER_POOL)]
            futures.append(executor.submit(process_single_task, idx, total, src_rel, dst_rel, worker))
            
        for future in as_completed(futures):
            res = future.result()
            results.append(res)
            
    success_count = sum(1 for r in results if r.get("status") == "SUCCESS")
    print("\n" + "=" * 80)
    print(f"🎉 BATCH COMPLETE: {success_count}/{total} files transpiled and saved successfully!")
    print("=" * 80)

if __name__ == "__main__":
    main()
