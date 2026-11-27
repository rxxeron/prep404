import json

def verify():
    with open(r'D:\Prep404\extracted_exam_data\AIUB\aiub_pyq.json', 'r', encoding='utf-8') as f:
        data = json.load(f)

    print("JSON successfully parsed.")
    print("Institution:", data["institution"])
    print("Tests count:", len(data["tests"]))
    print("Total questions in summary:", data["summary"]["total_questions_extracted"])
    print("Subject breakdown:", data["summary"]["questions_by_subject"])

    all_valid = True
    total_q = 0

    for t in data["tests"]:
        t_title = t["title"]
        print(f"\n--- {t_title} ---")
        print("Source pages:", t["source_pages"])
        print("Essay prompts:", len(t.get("essay_or_descriptive_prompts", [])))
        for s in t["sections"]:
            print(f"  Section: {s['section_name']} ({len(s['questions'])} questions)")
            for q in s["questions"]:
                total_q += 1
                q_num = q["question_number"]
                if not q.get("question_text"):
                    print(f"Error: Question {q_num} has empty text")
                    all_valid = False
                opts = q.get("options", {})
                if len(opts) < 4:
                    print(f"Error: Question {q_num} has fewer than 4 options ({len(opts)})")
                    all_valid = False
                ca = q.get("correct_answer")
                if not ca:
                    print(f"Error: Question {q_num} has no correct_answer")
                    all_valid = False
                if not q.get("explanation"):
                    print(f"Error: Question {q_num} has empty explanation")
                    all_valid = False

    print("\nTotal questions processed:", total_q)
    if all_valid and total_q == 200:
        print(">>> INTEGRITY VERIFICATION PASSED: PERFECT 200/200 COMPLETE QUESTIONS! <<<")
    else:
        print(">>> INTEGRITY VERIFICATION FAILED <<<")

if __name__ == "__main__":
    verify()
