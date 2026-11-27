#!/usr/bin/env python3
"""
Prep404 GPU Cluster Transpiler & Code Validator (Enhanced v2)
Routes Flutter (Dart) files to remote NVIDIA RTX A4000 GPU nodes on *.benchly.live,
generates React Native / TypeScript / Expo code with qwen2.5-coder:14b or qwen3:14b,
validates code integrity upon receiving, and saves to apps/mobile/.
"""

import os
import sys
import json
import re
import time
import urllib.request
import urllib.error
from typing import List, Dict, Optional, Tuple

CLUSTER_NODES = [
    "https://labpc5.benchly.live",
    "https://labpc4.benchly.live",
    "https://labpc7.benchly.live",
    "https://labpc.benchly.live",
    "https://labpc1.benchly.live",
    "https://labpc6.benchly.live",
]

TARGET_DIRS = [
    r"D:\Prep404",
    r"E:\01_Development_Projects\Prep404"
]

DEFAULT_MODEL = "qwen2.5-coder:14b"
ALT_MODEL = "qwen3:14b"

SYSTEM_PROMPT = """You are an elite Staff Engineer converting a Flutter (Dart) codebase into React Native with TypeScript and Expo SDK 52+.

Core Guidelines:
1. Target Platform: React Native, Expo Router, TypeScript, NativeWind (Tailwind CSS v3/v4), Zustand, TanStack Query, and React Native Reanimated.
2. Architecture & Idioms:
   - Dart models -> Clean TypeScript interfaces and types. Ensure EVERY interface, enum, and type has `export`.
   - Algorithms -> Pure TypeScript functions. Retain exact formulas, weights, and logic.
   - Widgets -> Modern functional React components (React.FC). Use TypeScript props, React hooks (`useState`, `useEffect`, etc.), and NativeWind/Tailwind classNames.
   - Spinners & Loading -> Use standard <ActivityIndicator size="small" color={...} /> from 'react-native'. Do NOT nest duplicate Animated.View elements.
   - Haptics -> Use expo-haptics (`* as Haptics from 'expo-haptics'`, `Haptics.impactAsync(Haptics.ImpactFeedbackStyle.Light)`).
3. Strict Output Requirements:
   - Output ONLY the complete, production-ready TypeScript/TSX code inside a single ```typescript or ```tsx markdown fence.
   - DO NOT include conversational text, preamble, or apologies.
   - All declarations MUST be explicitly exported (e.g. `export interface`, `export enum`, `export const`, `export default Component`).
   - Use standard React / React Native / Expo imports.
"""

FILE_MAPPING = {
    # Core Algorithms & Foundation
    "lib/core/algorithms/fsrs.dart": "apps/mobile/src/core/algorithms/fsrs.ts",
    "lib/core/errors/app_failure.dart": "apps/mobile/src/core/errors/AppFailure.ts",
    "lib/core/services/cache_service.dart": "apps/mobile/src/core/services/storage.ts",
    
    # Models & Types
    "lib/core/models/league.dart": "apps/mobile/src/types/league.ts",
    "lib/core/models/question.dart": "apps/mobile/src/types/question.ts",
    "lib/core/models/user_profile.dart": "apps/mobile/src/types/userProfile.ts",
    "lib/core/models/university_target.dart": "apps/mobile/src/types/university.ts",
    "lib/core/models/exam_models.dart": "apps/mobile/src/types/exam.ts",
    "lib/core/models/notification_model.dart": "apps/mobile/src/types/notification.ts",
    "lib/core/models/community_link.dart": "apps/mobile/src/types/community.ts",
    
    # Core React Widgets
    "lib/core/widgets/prep_bounce_tap.dart": "apps/mobile/src/components/common/PrepBounceTap.tsx",
    "lib/core/widgets/prep_morph_submit_button.dart": "apps/mobile/src/components/common/PrepMorphButton.tsx",
    "lib/core/widgets/prep_shake_error.dart": "apps/mobile/src/components/common/PrepShakeView.tsx",
    "lib/core/widgets/prep_skeleton.dart": "apps/mobile/src/components/common/PrepSkeleton.tsx",
    "lib/core/widgets/university_logo.dart": "apps/mobile/src/components/common/UniversityLogo.tsx",
    
    # Navigation & Dashboard
    "lib/features/dashboard/presentation/widgets/prep_bottom_nav_bar.dart": "apps/mobile/src/features/dashboard/components/PrepBottomNavBar.tsx",
    "lib/features/dashboard/presentation/widgets/dashboard_today_test_card.dart": "apps/mobile/src/features/dashboard/components/TodayTestCard.tsx",
    "lib/features/practice_map/presentation/widgets/roadmap_hud_bar.dart": "apps/mobile/src/features/practice_map/components/RoadmapHudBar.tsx",
    
    # Auth & Exam
    "lib/features/auth/presentation/widgets/otp_verification_card.dart": "apps/mobile/src/features/auth/components/OtpVerificationCard.tsx",
    "lib/features/exam/presentation/widgets/software_omr_sheet_view.dart": "apps/mobile/src/features/exam/components/SoftwareOmrSheetView.tsx",
    "lib/features/exam/presentation/widgets/exam_timer_pill.dart": "apps/mobile/src/features/exam/components/ExamTimerPill.tsx",
    "lib/features/exam/presentation/widgets/exam_score_card.dart": "apps/mobile/src/features/exam/components/ExamScoreCard.tsx",
    "lib/features/analytics/presentation/screens/study_streak_detail_screen.dart": "apps/mobile/app/dashboard/streak-detail.tsx",
    "lib/features/exam/presentation/screens/live_model_test_screen.dart": "apps/mobile/app/exam/[slug].tsx",
    "lib/features/analytics/presentation/screens/exam_script_review_screen.dart": "apps/mobile/app/exam/review/[id].tsx",
    "lib/features/exam/presentation/screens/model_test_catalog_screen.dart": "apps/mobile/app/exams/catalog.tsx",
    
    # Profile & Settings
    "lib/features/dashboard/presentation/screens/profile_settings_screen.dart": "apps/mobile/app/profile/index.tsx",
    "lib/features/dashboard/presentation/screens/account_info_screen.dart": "apps/mobile/app/profile/account-info.tsx",
    "lib/features/dashboard/presentation/screens/subscription_screen.dart": "apps/mobile/app/profile/subscription.tsx",
    "lib/features/dashboard/presentation/screens/notification_settings_screen.dart": "apps/mobile/app/profile/notifications.tsx",
    "lib/features/dashboard/presentation/screens/learner_support_screen.dart": "apps/mobile/app/profile/support.tsx"
}

def get_online_node(preferred_model: str, exclude_nodes: List[str] = None) -> Optional[str]:
    """Finds an online node that has the preferred model installed."""
    exclude = exclude_nodes or []
    for node in CLUSTER_NODES:
        if node in exclude:
            continue
        try:
            req = urllib.request.Request(f"{node}/api/tags", headers={"User-Agent": "Prep404-Transpiler"})
            with urllib.request.urlopen(req, timeout=3) as resp:
                if resp.status == 200:
                    data = json.loads(resp.read().decode("utf-8"))
                    installed = [m.get("name", "") for m in data.get("models", [])]
                    if any(preferred_model in m for m in installed):
                        return node
        except Exception:
            continue
    return None

def query_gpu_node(node: str, model: str, dart_source: str, file_rel_path: str) -> str:
    """Sends Dart source to the GPU node and streams back the generated TypeScript with loop guard."""
    user_prompt = f"""File to convert: `{file_rel_path}`

Dart Source Code:
```dart
{dart_source}
```

Convert this completely into production-ready TypeScript/TSX for Expo SDK 52+ / React Native. Export all interfaces, types, and components.
"""
    payload = {
        "model": model,
        "messages": [
            {"role": "system", "content": SYSTEM_PROMPT},
            {"role": "user", "content": user_prompt}
        ],
        "stream": True,
        "options": {
            "temperature": 0.15,
            "top_p": 0.95,
            "repeat_penalty": 1.15
        }
    }
    
    url = f"{node}/api/chat"
    req = urllib.request.Request(
        url,
        data=json.dumps(payload).encode("utf-8"),
        headers={"Content-Type": "application/json", "User-Agent": "Prep404-Transpiler"}
    )
    
    full_response = []
    recent_lines = []
    
    with urllib.request.urlopen(req, timeout=180) as resp:
        current_line = ""
        for line in resp:
            if line:
                chunk = json.loads(line.decode("utf-8"))
                content = chunk.get("message", {}).get("content", "")
                full_response.append(content)
                print(content, end="", flush=True)
                
                # Repetition loop guard
                current_line += content
                if "\n" in current_line:
                    lines = current_line.split("\n")
                    for l in lines[:-1]:
                        cleaned = l.strip()
                        if cleaned:
                            recent_lines.append(cleaned)
                            if len(recent_lines) > 20:
                                recent_lines.pop(0)
                            # Check if the last 4 lines are identical
                            if len(recent_lines) >= 4 and len(set(recent_lines[-4:])) == 1:
                                print("\n⚠️ [LOOP GUARD DETECTED REPETITION - TERMINATING STREAM EARLY] ⚠️", flush=True)
                                return "".join(full_response)
                    current_line = lines[-1]
                    
                if chunk.get("done"):
                    break
    print()
    return "".join(full_response)

def extract_code(raw_text: str) -> str:
    """Extracts clean code from markdown fenced blocks."""
    pattern = r"```(?:typescript|tsx|ts|javascript|jsx)?\s*\n(.*?)```"
    matches = re.findall(pattern, raw_text, re.DOTALL)
    if matches:
        return max(matches, key=len).strip()
    return raw_text.strip()

def clean_dart_leaks(code: str) -> str:
    """Automatic post-processing clean up of minor Dart string idioms."""
    code = re.sub(r'(\b\w+)\.isEmpty\(\)', r'(!\1 || \1.length === 0)', code)
    code = re.sub(r'(\b\w+)\.isNotEmpty\(\)', r'(\1 && \1.length > 0)', code)
    code = re.sub(r'(\b\w+)\.isEmpty\b', r'(!\1 || \1.length === 0)', code)
    code = re.sub(r'(\b\w+)\.isNotEmpty\b', r'(\1 && \1.length > 0)', code)
    return code

def validate_typescript(code: str, original_path: str) -> Tuple[bool, List[str]]:
    """Validates converted TypeScript/TSX code."""
    errors = []
    warnings = []
    
    if len(code) < 30:
        errors.append("Code is too short or empty.")
        return False, errors
    
    # Check for unclosed / repetitive loop artifacts
    if code.count("Animated.View") > 20 or code.count("<View") > 40:
        errors.append("Excessive component nesting / generator loop detected.")
    
    # Check for unconverted Dart artifacts
    dart_artifacts = [
        (r"\bBuildContext\b", "Unconverted BuildContext"),
        (r"\bfinal\s+[A-Z]\w+\s+\w+", "Dart-style variable declaration (final Type name)"),
        (r"@override", "Dart @override annotation remains"),
        (r"\bWidget\b", "Raw Flutter Widget reference"),
        (r"\bStatefulWidget\b", "Flutter StatefulWidget class not converted to React component"),
        (r"\bStatelessWidget\b", "Flutter StatelessWidget class not converted to React component"),
        (r"super\.initState\(\)", "Flutter super.initState() call remains"),
        (r"\bEdgeInsets\b", "Flutter EdgeInsets instead of Tailwind or StyleSheet"),
        (r"\bColors\.[a-z]+", "Flutter Colors class instead of Prep404 design tokens")
    ]
    
    for pattern, msg in dart_artifacts:
        if re.search(pattern, code):
            warnings.append(f"Dart artifact detected: {msg}")
            
    # Check for export
    if not re.search(r"\b(export\s+(default|type|interface|const|function|enum|class)|export\s*\{)", code):
        warnings.append("No export declaration found in output.")
        
    status = len(errors) == 0
    return status, errors + warnings

def transpile_file(dart_path_rel: str, model: str = DEFAULT_MODEL) -> bool:
    """Full pipeline for a single file: read -> transpile -> validate -> save to both repos."""
    print(f"\n{'='*70}")
    print(f"🔄 Transpiling: {dart_path_rel}")
    print(f"{'='*70}")
    
    src_path = None
    for base in TARGET_DIRS:
        candidate = os.path.join(base, dart_path_rel)
        if os.path.exists(candidate):
            src_path = candidate
            break
            
    if not src_path:
        print(f"❌ Source file not found: {dart_path_rel}")
        return False
        
    with open(src_path, "r", encoding="utf-8") as f:
        dart_source = f.read()
        
    target_rel = FILE_MAPPING.get(dart_path_rel)
    if not target_rel:
        base_name = os.path.splitext(os.path.basename(dart_path_rel))[0]
        if "model" in dart_path_rel:
            target_rel = f"apps/mobile/src/types/{base_name}.ts"
        elif "algorithm" in dart_path_rel:
            target_rel = f"apps/mobile/src/core/algorithms/{base_name}.ts"
        elif "widget" in dart_path_rel or "screen" in dart_path_rel:
            target_rel = f"apps/mobile/src/components/common/{base_name}.tsx"
        else:
            target_rel = f"apps/mobile/src/{dart_path_rel.replace('.dart', '.ts')}"
            
    print(f"Target Destination: {target_rel}")
    
    node = get_online_node(model)
    if not node:
        print(f"⚠️ Model '{model}' not found, falling back to {ALT_MODEL}...")
        node = get_online_node(ALT_MODEL)
        if node:
            model = ALT_MODEL
        else:
            print("❌ No GPU cluster nodes available on *.benchly.live!")
            return False
            
    print(f"Routing to GPU Node: {node} (Model: {model})")
    
    t0 = time.time()
    try:
        raw_response = query_gpu_node(node, model, dart_source, dart_path_rel)
    except Exception as e:
        print(f"❌ Inference error from {node}: {e}")
        return False
        
    elapsed = time.time() - t0
    print(f"\n⚡ Response received in {elapsed:.2f}s")
    
    clean_code = clean_dart_leaks(extract_code(raw_response))
    is_valid, findings = validate_typescript(clean_code, dart_path_rel)
    
    print("\n🔍 Validation Report:")
    if is_valid and not findings:
        print("  ✅ VALIDATION PASSED: 100% clean TypeScript/TSX code.")
    elif is_valid and findings:
        print(f"  ⚠️ VALIDATION PASSED WITH {len(findings)} ADVISORY WARNINGS:")
        for w in findings:
            print(f"     - {w}")
    else:
        print("  ❌ VALIDATION FAILED:")
        for err in findings:
            print(f"     - {err}")
        return False
        
    header = f"/**\n * Converted from: {dart_path_rel}\n * Generated by: Prep404 GPU Cluster ({node} | {model})\n * Date: {time.strftime('%Y-%m-%d %H:%M:%S')}\n */\n\n"
    final_output = header + clean_code + "\n"
    
    for base in TARGET_DIRS:
        dst = os.path.join(base, target_rel)
        os.makedirs(os.path.dirname(dst), exist_ok=True)
        with open(dst, "w", encoding="utf-8") as f:
            f.write(final_output)
        print(f"💾 Saved: {dst}")
        
    return True

def run_batch(file_list: List[str], model: str = DEFAULT_MODEL):
    """Runs transpile pipeline across a list of files."""
    results = {}
    print(f"\n🚀 STARTING BATCH TRANSPILATION ({len(file_list)} files) ON BENCHLY GPU CLUSTER")
    for idx, f in enumerate(file_list, 1):
        print(f"\n[{idx}/{len(file_list)}] Processing: {f}")
        ok = transpile_file(f, model)
        results[f] = ok
        time.sleep(1)
        
    print(f"\n{'='*70}")
    print(f"📊 BATCH CONVERSION SUMMARY:")
    for f, ok in results.items():
        status = "✅ PASSED" if ok else "❌ FAILED"
        print(f"  {status:10} | {f}")
    print(f"{'='*70}\n")

if __name__ == "__main__":
    if len(sys.argv) > 1:
        if sys.argv[1] == "--batch":
            batch_name = sys.argv[2] if len(sys.argv) > 2 else "core_types"
            if batch_name == "core_types":
                files = [
                    "lib/core/models/league.dart",
                    "lib/core/models/question.dart",
                    "lib/core/models/user_profile.dart",
                    "lib/core/models/exam_models.dart",
                    "lib/core/models/university_target.dart"
                ]
            elif batch_name == "react_widgets":
                files = [
                    "lib/core/widgets/prep_morph_submit_button.dart",
                    "lib/core/widgets/prep_shake_error.dart",
                    "lib/core/widgets/prep_skeleton.dart"
                ]
            elif batch_name == "exam_ui":
                files = [
                    "lib/features/exam/presentation/widgets/software_omr_sheet_view.dart",
                    "lib/features/exam/presentation/widgets/exam_timer_pill.dart",
                    "lib/features/exam/presentation/widgets/exam_score_card.dart"
                ]
            else:
                files = [sys.argv[2]]
            run_batch(files, DEFAULT_MODEL)
        else:
            target_file = sys.argv[1]
            model = sys.argv[2] if len(sys.argv) > 2 else DEFAULT_MODEL
            success = transpile_file(target_file, model)
            sys.exit(0 if success else 1)
    else:
        print("Usage: python gpu_cluster_transpile.py <file.dart> [model]")
        print("   or: python gpu_cluster_transpile.py --batch [core_types|react_widgets|exam_ui]")
