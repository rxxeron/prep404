import json
import csv
import re
import sys

if sys.stdout.encoding.lower() != 'utf-8':
    try:
        sys.stdout.reconfigure(encoding='utf-8')
    except Exception:
        pass

with open('eiin_full_database.json', 'r', encoding='utf-8') as f:
    records = json.load(f)

explicit_both = re.compile(
    r'(?:school\s*(?:and|&|\+|o)\s*colle?a?ge|colle?a?ge\s*(?:and|&|\+|o)\s*school|school\s+colle?a?ge|high\s+school\s+colle?a?ge|\(school\s*&?\s*colle?a?ge\))',
    re.I
)

school_keywords = re.compile(r'\b(?:school|shcool|scool|schol|schiool|dchool|high\s+school|junior\s+school|academy|vidyalaya|bidd?alaya|niketan)\b', re.I)
college_keywords = re.compile(r'\b(?:colle?a?ge|colg|clg|collge|colege|colllege|degree|degre|mahavidyalaya|mohabiddalay)\b', re.I)

def classify_institution(name):
    n = name.strip()
    if explicit_both.search(n):
        return 'School and College'
    if school_keywords.search(n) and college_keywords.search(n):
        return 'School and College'
    if college_keywords.search(n) or re.search(r'\b(?:alim|fazil|kamil|polytechnic|hsc|intermediate)\b', n, re.I):
        return 'College'
    if school_keywords.search(n) or re.search(r'\b(?:high|junior|primary|secondary|dakhil|dhakil|dhakhil|dakhl|cadet|kindergarten|k\.g|kg|ssc|vocational)\b', n, re.I):
        return 'School'
    return 'School'

schools = []
colleges = []
both = []
master = []

for r in records:
    cat = classify_institution(r['institution'])
    row = {
        'District': r['district'],
        'Thana': r['thana'],
        'Institution Name': r['institution'],
        'EIIN': r['eiin'],
        'Category': cat
    }
    master.append(row)
    if cat == 'School and College':
        both.append(row)
    elif cat == 'College':
        colleges.append(row)
    else:
        schools.append(row)

print("Classification Summary:")
print(f"  Total Institutions       : {len(master):,}")
print(f"  Schools Only             : {len(schools):,}")
print(f"  Colleges Only            : {len(colleges):,}")
print(f"  School and College (Both): {len(both):,}")

# Write CSV helpers
def save_csv(filename, data, include_category=True):
    with open(filename, 'w', encoding='utf-8', newline='') as f:
        writer = csv.writer(f)
        fields = ['District', 'Thana', 'Institution Name', 'EIIN']
        if include_category:
            fields.append('Category')
        writer.writerow(fields)
        for r in data:
            row = [r['District'], r['Thana'], r['Institution Name'], r['EIIN']]
            if include_category:
                row.append(r['Category'])
            writer.writerow(row)

def save_json(filename, data):
    with open(filename, 'w', encoding='utf-8') as f:
        json.dump(data, f, ensure_ascii=False, indent=2)

save_csv('schools_list.csv', schools, include_category=False)
save_json('schools_list.json', schools)

save_csv('colleges_list.csv', colleges, include_category=False)
save_json('colleges_list.json', colleges)

save_csv('school_and_college_list.csv', both, include_category=False)
save_json('school_and_college_list.json', both)

save_csv('master_institutions_classified.csv', master, include_category=True)
save_json('master_institutions_classified.json', master)

print("\nFiles generated successfully:")
print("  1. schools_list.csv & .json")
print("  2. colleges_list.csv & .json")
print("  3. school_and_college_list.csv & .json")
print("  4. master_institutions_classified.csv & .json")
