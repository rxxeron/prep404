import json
import os

test_numbers = [26, 27, 28, 29, 30, 31]
model_tests = []
total_questions = 0
section_counts = {
    "section_a_english_language": 0,
    "section_b_english_composition": 0,
    "section_c_mathematics": 0,
    "section_d_higher_math_physics": 0,
    "section_e_biology_chemistry": 0,
    "section_f_drawing": 0
}

for num in test_numbers:
    path = rf"D:\Prep404\extracted_bracu_data\tests\model_test_{num}.json"
    with open(path, "r", encoding="utf-8") as f:
        t_data = json.load(f)
    model_tests.append(t_data)
    
    sec = t_data["sections"]
    
    # Section A
    sec_a_q = len(sec["section_a"]["cloze_test"]["questions"]) + \
              len(sec["section_a"]["grammar_and_vocabulary"]["questions"]) + \
              len(sec["section_a"]["reading_comprehension"]["questions"])
    section_counts["section_a_english_language"] += sec_a_q
    
    # Section B
    sec_b_q = len(sec["section_b"]["topics"])
    section_counts["section_b_english_composition"] += sec_b_q
    
    # Section C
    sec_c_q = len(sec["section_c"]["questions"])
    section_counts["section_c_mathematics"] += sec_c_q
    
    # Section D
    sec_d_q = len(sec["section_d"]["questions"])
    section_counts["section_d_higher_math_physics"] += sec_d_q
    
    # Section E
    sec_e_q = len(sec["section_e"]["questions"])
    section_counts["section_e_biology_chemistry"] += sec_e_q
    
    # Section F
    sec_f_q = len(sec["section_f"]["questions"])
    section_counts["section_f_drawing"] += sec_f_q
    
    test_total = sec_a_q + sec_b_q + sec_c_q + sec_d_q + sec_e_q + sec_f_q
    total_questions += test_total
    print(f"Model Test {num}: {test_total} questions/prompts (A:{sec_a_q}, B:{sec_b_q}, C:{sec_c_q}, D:{sec_d_q}, E:{sec_e_q}, F:{sec_f_q})")

print("-" * 50)
print(f"Total Model Tests: {len(model_tests)}")
print(f"Total Questions & Prompts: {total_questions}")
print("Section Breakdown:", section_counts)

batch_05_data = {
    "batch_id": 5,
    "batch_name": "batch_05",
    "project": "BRAC University Admission Model Test & Past Paper Extraction",
    "edition": "7th Edition, June 2025",
    "start_file": "page_201.jpg",
    "end_file": "page_250.jpg",
    "image_count": 50,
    "scope": "Model Tests 26 to 31 (complete tests with questions, answer keys, and step-by-step solutions)",
    "summary": {
        "model_tests_count": len(model_tests),
        "total_questions_and_prompts": total_questions,
        "section_breakdown": section_counts
    },
    "model_tests": model_tests
}

batch_output_path = r"D:\Prep404\extracted_bracu_data\batches\batch_05.json"
with open(batch_output_path, "w", encoding="utf-8") as f:
    json.dump(batch_05_data, f, indent=2, ensure_ascii=False)

print(f"Successfully generated {batch_output_path} ({os.path.getsize(batch_output_path)} bytes)")
