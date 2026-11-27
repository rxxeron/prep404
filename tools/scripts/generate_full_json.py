import json
import os
import sys

from build_nsu_part1 import data
from data_summer_2025 import summer_2025
from data_spring_2025 import spring_2025

data["exams"] = [
    summer_2025,
    spring_2025
]

out_dir = r"D:\Prep404\extracted_exam_data\NSU_BBA"
os.makedirs(out_dir, exist_ok=True)
out_file = os.path.join(out_dir, "nsu_bba_part1.json")

with open(out_file, "w", encoding="utf-8") as f:
    json.dump(data, f, indent=2, ensure_ascii=False)

print(f"Successfully generated {out_file}!")
print(f"File size: {os.path.getsize(out_file):,} bytes")

# Validation checks:
with open(out_file, "r", encoding="utf-8") as f:
    loaded = json.load(f)

print("--- Validation Report ---")
print("Top-level keys:", list(loaded.keys()))
print("Admission structure sections:", len(loaded["admission_test_structure"]["sections"]))
print("Previous essay prompt sessions:", len(loaded["previous_exam_essay_prompts"]))
print("Sample test sections:", len(loaded["sample_test"]["sections"]))
sample_q_count = sum(len(s.get("questions", [])) + len(s.get("prompts", [])) for s in loaded["sample_test"]["sections"])
print(f"Sample test total questions/prompts: {sample_q_count}")

total_exam_questions = 0
for exam in loaded["exams"]:
    print(f"\nExam: {exam['exam_name']}")
    for sec in exam["sections"]:
        q_count = len(sec.get("questions", []))
        p_count = len(sec.get("prompts", []))
        print(f"  {sec['section_name']}: {q_count} questions, {p_count} prompts")
        total_exam_questions += q_count + p_count

print(f"\nTotal questions & prompts across exams: {total_exam_questions}")
