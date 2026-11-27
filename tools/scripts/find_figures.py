import json, os, re

paths = {
    'AIUB': r'D:\Prep404\extracted_exam_data\AIUB\aiub_pyq.json',
    'AUST': r'D:\Prep404\extracted_exam_data\AUST\aust_pyq.json',
    'UIU': r'D:\Prep404\extracted_exam_data\UIU\uiu_pyq.json',
    'UAP': r'D:\Prep404\extracted_exam_data\UAP\uap_pyq.json',
    'NSU BBA': r'D:\Prep404\extracted_exam_data\NSU_BBA\nsu_bba_pyq.json',
    'IUB': r'D:\Prep404\extracted_exam_data\IUB\iub_pyq.json',
    'EWU': r'D:\Prep404\extracted_exam_data\EWU\ewu_pyq.json'
}

pattern = re.compile(r'\b(figure|diagram|shown below|in the circle|in the triangle|adjacent figure|graph below|circuit|চিত্র|চিত্রে|পাশের চিত্রে|নিচের চিত্রে)\b', re.IGNORECASE)

figure_questions = {}

def scan_questions(obj, uni, exam_name='', pages=None):
    if isinstance(obj, dict):
        curr_pages = obj.get('source_pages') or obj.get('source_images') or obj.get('pages') or pages
        if 'question_number' in obj or 'question_no' in obj:
            q_text = obj.get('question_text', '') or obj.get('text', '')
            expl = obj.get('explanation', '')
            q_num = obj.get('question_number', obj.get('question_no'))
            if pattern.search(q_text) or pattern.search(expl):
                figure_questions.setdefault(uni, []).append({
                    'exam': exam_name,
                    'q_num': q_num,
                    'text': q_text,
                    'explanation': expl[:150],
                    'pages': curr_pages
                })
        else:
            curr_exam = obj.get('exam_title') or obj.get('title') or obj.get('exam_name') or exam_name
            for k, v in obj.items():
                scan_questions(v, uni, curr_exam, curr_pages)
    elif isinstance(obj, list):
        for item in obj:
            scan_questions(item, uni, exam_name, pages)

for uni, path in paths.items():
    with open(path, 'r', encoding='utf-8') as f:
        d = json.load(f)
    scan_questions(d, uni)

total_fig_qs = sum(len(v) for v in figure_questions.values())
print(f'Total questions referencing figures: {total_fig_qs}')
with open(r'D:\Prep404\extracted_exam_data\figure_questions_catalog.json', 'w', encoding='utf-8') as f:
    json.dump(figure_questions, f, ensure_ascii=False, indent=2)
print('\nSaved catalog to D:\\Prep404\\extracted_exam_data\\figure_questions_catalog.json')

for uni, q_list in figure_questions.items():
    print(f'\n=== {uni}: {len(q_list)} figure questions ===')
    for q in q_list:
        clean_text = ' '.join(q['text'].split()).encode('ascii', 'ignore').decode('ascii')
        e_name = str(q['exam']).encode('ascii', 'ignore').decode('ascii')
        print(f"  Q{q['q_num']} ({e_name}): {clean_text[:75]}")
