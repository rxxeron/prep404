import urllib.request
import ssl
import json
import math
import time
import os
import csv
import sys
from concurrent.futures import ThreadPoolExecutor, as_completed

if sys.stdout.encoding.lower() != 'utf-8':
    try: sys.stdout.reconfigure(encoding='utf-8')
    except Exception: pass

ctx = ssl.create_default_context()
ctx.check_hostname = False
ctx.verify_mode = ssl.CERT_NONE

CACHE_FILE = 'live_govt_pages_cache.json'

def get_initial_meta():
    url = 'https://apigw.ieims.banbeis.gov.bd/eatl-config-service/api/v1/institute/public/list?page=1&size=50'
    req = urllib.request.Request(url, headers={
        'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64)',
        'Accept': 'application/json',
        'Origin': 'https://institute-search.ieims.banbeis.gov.bd',
        'Referer': 'https://institute-search.ieims.banbeis.gov.bd/'
    })
    with urllib.request.urlopen(req, timeout=15, context=ctx) as resp:
        data = json.loads(resp.read().decode('utf-8'))
        total = data.get('meta', {}).get('total', 40243)
        return total, data.get('data', [])

def fetch_single_page(page):
    url = f'https://apigw.ieims.banbeis.gov.bd/eatl-config-service/api/v1/institute/public/list?page={page}&size=50'
    req = urllib.request.Request(url, headers={
        'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64)',
        'Accept': 'application/json',
        'Origin': 'https://institute-search.ieims.banbeis.gov.bd',
        'Referer': 'https://institute-search.ieims.banbeis.gov.bd/'
    })
    for attempt in range(5):
        try:
            with urllib.request.urlopen(req, timeout=15, context=ctx) as resp:
                data = json.loads(resp.read().decode('utf-8'))
                return page, data.get('data', []), None
        except Exception as e:
            time.sleep(1 + attempt)
    return page, [], "Failed after 5 attempts"

def main():
    total, page1_data = get_initial_meta()
    total_pages = math.ceil(total / 50)
    print(f"Total live records reported by Govt: {total:,} across {total_pages} pages (50/page)")

    # Load cache if exists
    pages_data = {}
    if os.path.exists(CACHE_FILE):
        try:
            with open(CACHE_FILE, 'r', encoding='utf-8') as f:
                pages_data = json.load(f)
            print(f"Loaded {len(pages_data)} pages from cache.")
        except Exception:
            pages_data = {}

    pages_data['1'] = page1_data

    missing_pages = [p for p in range(1, total_pages + 1) if str(p) not in pages_data]
    print(f"Need to fetch {len(missing_pages)} pages...")

    if missing_pages:
        batch_size = 50
        workers = 8
        for b_start in range(0, len(missing_pages), batch_size):
            batch = missing_pages[b_start:b_start + batch_size]
            with ThreadPoolExecutor(max_workers=workers) as executor:
                futures = {executor.submit(fetch_single_page, p): p for p in batch}
                for fut in as_completed(futures):
                    p = futures[fut]
                    page, items, err = fut.result()
                    if items:
                        pages_data[str(page)] = items
                    else:
                        print(f"Warning: Page {page} returned 0 items: {err}")

            print(f"Progress: {len(pages_data)} / {total_pages} pages ({len(pages_data)/total_pages*100:.1f}%)")
            # Save intermediate cache
            with open(CACHE_FILE, 'w', encoding='utf-8') as f:
                json.dump(pages_data, f, ensure_ascii=False)
            time.sleep(0.5)

    # Compile all records
    all_records = []
    seen_eiin = set()
    for p in range(1, total_pages + 1):
        for item in pages_data.get(str(p), []):
            eiin = str(item.get('eiinNo', '')).strip()
            if eiin and eiin not in seen_eiin:
                seen_eiin.add(eiin)
                all_records.append(item)

    print(f"\nAll pages collected! Total unique live institutions: {len(all_records):,}")

    with open('live_govt_institutions_all.json', 'w', encoding='utf-8') as f:
        json.dump(all_records, f, ensure_ascii=False, indent=2)

    # Classify according to official government instituteTypeName
    # Types: স্কুল, কলেজ, স্কুল ও কলেজ, মাদ্রাসা, কারিগরি প্রতিষ্ঠান, ইত্যাদি
    schools = []
    colleges = []
    both = []
    madrashas = []
    technical = []
    others = []

    for r in all_records:
        tname = (r.get('instituteTypeName') or '').strip()
        row = {
            'EIIN': r.get('eiinNo', ''),
            'Institution Name (English)': r.get('instituteName', ''),
            'Institution Name (Bangla)': r.get('instituteNameBn', ''),
            'Official Category': tname,
            'Division': r.get('divisionName', ''),
            'District': r.get('districtName', ''),
            'Thana': r.get('thanaName', '')
        }
        if 'স্কুল ও কলেজ' in tname or 'SCHOOL & COLLEGE' in tname.upper():
            both.append(row)
        elif 'কলেজ' in tname or 'COLLEGE' in tname.upper():
            colleges.append(row)
        elif 'স্কুল' in tname or 'SCHOOL' in tname.upper():
            schools.append(row)
        elif 'মাদ্রাসা' in tname or 'MADRASHA' in tname.upper():
            madrashas.append(row)
        elif 'কারিগরি' in tname or 'TECHNICAL' in tname.upper():
            technical.append(row)
        else:
            others.append(row)

    print("\nOfficial Government Breakdown:")
    print(f"  1. School and College (স্কুল ও কলেজ) : {len(both):,}")
    print(f"  2. Colleges (কলেজ)                  : {len(colleges):,}")
    print(f"  3. Schools (স্কুল)                   : {len(schools):,}")
    print(f"  4. Madrasahs (মাদ্রাসা)              : {len(madrashas):,}")
    print(f"  5. Technical (কারিগরি প্রতিষ্ঠান)    : {len(technical):,}")
    print(f"  6. Universities / Other              : {len(others):,}")

    def save_list_csv(filename, data):
        with open(filename, 'w', encoding='utf-8', newline='') as f:
            writer = csv.DictWriter(f, fieldnames=[
                'EIIN', 'Institution Name (English)', 'Institution Name (Bangla)',
                'Official Category', 'Division', 'District', 'Thana'
            ])
            writer.writeheader()
            writer.writerows(data)

    def save_list_json(filename, data):
        with open(filename, 'w', encoding='utf-8') as f:
            json.dump(data, f, ensure_ascii=False, indent=2)

    save_list_csv('live_govt_school_and_colleges.csv', both)
    save_list_json('live_govt_school_and_colleges.json', both)

    save_list_csv('live_govt_colleges.csv', colleges)
    save_list_json('live_govt_colleges.json', colleges)

    save_list_csv('live_govt_schools.csv', schools)
    save_list_json('live_govt_schools.json', schools)

    save_list_csv('live_govt_madrasahs.csv', madrashas)
    save_list_json('live_govt_madrasahs.json', madrashas)

    save_list_csv('live_govt_technical.csv', technical)
    save_list_json('live_govt_technical.json', technical)

    all_classified = both + colleges + schools + madrashas + technical + others
    save_list_csv('live_govt_master_all.csv', all_classified)
    save_list_json('live_govt_master_all.json', all_classified)

    print("\nAll files successfully written to disk!")

if __name__ == '__main__':
    main()
