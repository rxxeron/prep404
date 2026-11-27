import os
import json

dirs = {
    'AIUB': r'D:\Prep404\extracted_exam_data\AIUB\aiub_pyq.json',
    'AUST': r'D:\Prep404\extracted_exam_data\AUST\aust_pyq.json',
    'UIU': r'D:\Prep404\extracted_exam_data\UIU\uiu_pyq.json',
    'UAP': r'D:\Prep404\extracted_exam_data\UAP\uap_pyq.json',
    'NSU_BBA': r'D:\Prep404\extracted_exam_data\NSU_BBA\nsu_bba_pyq.json',
    'IUB': r'D:\Prep404\extracted_exam_data\IUB\iub_pyq.json',
    'EWU': r'D:\Prep404\extracted_exam_data\EWU\ewu_pyq.json',
}

keywords = ['figure', 'diagram', 'shown below', 'as shown', 'circuit', 'shaded', 'shown in the figure', 'given figure']

def search_questions(obj, uni, path=''):
    results = []
    if isinstance(obj, dict):
        if 'question_text' in obj or 'question' in obj:
            txt = (obj.get('question_text') or obj.get('question') or '')
            expl = (obj.get('explanation') or '')
            combined = (txt + ' ' + expl).lower()
            
            # exclude "paragraph"
            matched_kws = []
            for k in keywords:
                if k in combined:
                    matched_kws.append(k)
            
            # also check if "graph" is used not as "paragraph"
            words = combined.split()
            for w in words:
                clean_w = w.strip('.,():;?!"\'')
                if clean_w in ['graph', 'graphs']:
                    matched_kws.append('graph')
                    break
            
            if matched_kws:
                results.append({
                    'uni': uni,
                    'question_number': obj.get('question_number') or obj.get('id'),
                    'question_text': txt,
                    'explanation': expl,
                    'keywords': matched_kws,
                    'options': obj.get('options'),
                    'has_figure': 'figure' in obj
                })
        for k, v in obj.items():
            results.extend(search_questions(v, uni, f'{path}.{k}'))
    elif isinstance(obj, list):
        for idx, item in enumerate(obj):
            results.extend(search_questions(item, uni, f'{path}[{idx}]'))
    return results

all_results = []
for uni, file_path in dirs.items():
    if os.path.exists(file_path):
        with open(file_path, 'r', encoding='utf-8') as f:
            data = json.load(f)
        matches = search_questions(data, uni)
        all_results.extend(matches)

out_path = r'D:\Prep404\extracted_exam_data\diagram_candidates.json'
with open(out_path, 'w', encoding='utf-8') as f:
    json.dump(all_results, f, ensure_ascii=False, indent=2)

print(f"Found {len(all_results)} candidate questions with diagrams/figures/circuits.")
for r in all_results:
    fig_status = "[HAS_FIG]" if r['has_figure'] else "[NO_FIG]"
    print(f"{fig_status} [{r['uni']}] Q{r['question_number']} ({', '.join(r['keywords'])}): {r['question_text'][:80]}...")
