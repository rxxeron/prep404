import json
import os
import sys
import re
import csv
import pdfplumber
import psycopg

if sys.stdout.encoding.lower() != 'utf-8':
    try:
        sys.stdout.reconfigure(encoding='utf-8')
    except Exception:
        pass

CONN_STR = os.environ["DATABASE_URL"]
PDF_PATH = os.path.join(os.path.dirname(__file__), "british_council_partner_schools.pdf")
SCHEMA_PATH = os.path.join(os.path.dirname(__file__), "server", "src", "db", "schema_english_medium_institutions.sql")

def clean_url(url):
    if not url:
        return None
    url = re.sub(r'\s+', '', url.strip())
    return url if url else None

def clean_email(email):
    if not email:
        return None
    email = email.strip().strip(';').strip(',')
    email = re.sub(r'\s*,\s*', ', ', email)
    return email if email else None

def clean_board(board):
    b = ' '.join(board.split()).strip()
    if b.lower() == 'cambridge internationall':
        return 'Cambridge International'
    return b

def determine_type(name):
    nl = name.lower()
    if 'school & college' in nl or 'school and college' in nl or 'school& college' in nl:
        return 'School & College', True, True
    elif 'college' in nl:
        return 'College', True, False
    elif 'grammar' in nl:
        return 'Grammar School', False, True
    elif 'academy' in nl:
        return 'Academy', False, True
    elif 'tutorial' in nl:
        return 'Tutorial', False, True
    elif 'kinderland' in nl or 'kindergarten' in nl or 'junior school' in nl:
        return 'Junior School', False, True
    elif 'institute' in nl:
        return 'Institute', False, True
    else:
        return 'School', False, True

def norm_name(name):
    n = name.lower()
    n = re.sub(r'[\(\),]', ' ', n)
    n = re.sub(r'\b(senior|junior|section|branch|campus|school)\b', '', n)
    return ' '.join(n.split())

def extract_pdf_records():
    print(f"[Extractor] Parsing {PDF_PATH} via pdfplumber...")
    entries = []
    with pdfplumber.open(PDF_PATH) as pdf:
        for page_idx in range(1, 17):  # pages 2 through 17
            p = pdf.pages[page_idx]
            h_candidates = [round(l['top'], 1) for l in p.lines if l['width'] > 200]
            v_candidates = [round(l['x0'], 1) for l in p.lines if l['height'] > 200]
            if p.rects:
                for r in p.rects:
                    if r['width'] > 400 and r['height'] > 100:
                        h_candidates.extend([round(r['top'], 1), round(r['bottom'], 1)])
                        v_candidates.extend([round(r['x0'], 1), round(r['x1'], 1)])
            h_lines = sorted(list(set(h_candidates)))
            v_lines = sorted(list(set(v_candidates)))
            
            tbl = p.extract_table({
                'vertical_strategy': 'explicit',
                'explicit_vertical_lines': v_lines,
                'horizontal_strategy': 'explicit',
                'explicit_horizontal_lines': h_lines,
            })
            if not tbl:
                continue
            for r in tbl[1:]:
                cleaned_row = [' '.join(cell.split()) if cell else '' for cell in r]
                entries.append({
                    "district": cleaned_row[0],
                    "area": cleaned_row[1],
                    "name": cleaned_row[2],
                    "website": clean_url(cleaned_row[3]),
                    "email": clean_email(cleaned_row[4]),
                    "board": clean_board(cleaned_row[5]),
                    "source": "British Council Partner Schools Directory"
                })
    print(f"[Extractor] Successfully extracted {len(entries)} partner schools from British Council PDF.")
    return entries

# Additional premier verified English Medium institutions in Bangladesh
ADDITIONAL_INSTITUTIONS = [
    {
        "district": "Dhaka", "area": "Uttara",
        "name": "Scholastica, Senior Campus Uttara",
        "website": "https://scholasticabd.com/", "email": "admissions@scholasticabd.com",
        "board": "Dual (Cambridge & Edexcel)", "source": "Cambridge & Pearson Direct Centre"
    },
    {
        "district": "Dhaka", "area": "Mirpur",
        "name": "Scholastica, Senior Campus Mirpur",
        "website": "https://scholasticabd.com/", "email": "admissions@scholasticabd.com",
        "board": "Dual (Cambridge & Edexcel)", "source": "Cambridge & Pearson Direct Centre"
    },
    {
        "district": "Dhaka", "area": "Dhanmondi",
        "name": "Scholastica, Junior Campus Dhanmondi",
        "website": "https://scholasticabd.com/", "email": "admissions@scholasticabd.com",
        "board": "Cambridge International", "source": "Cambridge Direct Centre"
    },
    {
        "district": "Dhaka", "area": "Gulshan",
        "name": "Scholastica, Junior Campus Gulshan",
        "website": "https://scholasticabd.com/", "email": "admissions@scholasticabd.com",
        "board": "Cambridge International", "source": "Cambridge Direct Centre"
    },
    {
        "district": "Dhaka", "area": "Uttara",
        "name": "Sunbeams School, Senior Section Uttara",
        "website": "https://sunbeams.edu.bd/", "email": "info@sunbeams.edu.bd",
        "board": "Cambridge International", "source": "Cambridge Direct Centre"
    },
    {
        "district": "Dhaka", "area": "Dhanmondi",
        "name": "Sunbeams School, Junior Section Dhanmondi",
        "website": "https://sunbeams.edu.bd/", "email": "info@sunbeams.edu.bd",
        "board": "Cambridge International", "source": "Cambridge Direct Centre"
    },
    {
        "district": "Dhaka", "area": "Bashundhara",
        "name": "International School Dhaka (ISD)",
        "website": "https://isdbd.org/", "email": "info@isdbd.org",
        "board": "International Baccalaureate (IB)", "source": "IB World School"
    },
    {
        "district": "Dhaka", "area": "Baridhara",
        "name": "American International School Dhaka (AISD)",
        "website": "https://www.aisdhaka.org/", "email": "admissions@aisdhaka.org",
        "board": "International Baccalaureate (IB)", "source": "US State Dept & IB World School"
    },
    {
        "district": "Dhaka", "area": "Uttara",
        "name": "The Aga Khan School, Dhaka (Aga Khan Academy)",
        "website": "https://agakhanschools.org/bangladesh/aksd", "email": "aksd@aks.org",
        "board": "Dual (Cambridge & IB)", "source": "Aga Khan Development Network"
    },
    {
        "district": "Dhaka", "area": "Uttara",
        "name": "DPS STS School Dhaka (Senior Section)",
        "website": "https://dpsstsdhaka.org/", "email": "info@dpsstsdhaka.org",
        "board": "Cambridge International", "source": "Cambridge Direct Centre"
    },
    {
        "district": "Dhaka", "area": "Uttara",
        "name": "DPS STS School Dhaka (Junior Section)",
        "website": "https://dpsstsdhaka.org/", "email": "info@dpsstsdhaka.org",
        "board": "Cambridge International", "source": "Cambridge Direct Centre"
    },
    {
        "district": "Dhaka", "area": "Satarkul",
        "name": "Glenrich International School (Satarkul)",
        "website": "https://glenrich.edu.bd/", "email": "info@glenrich.edu.bd",
        "board": "Cambridge International", "source": "STS Group International School"
    },
    {
        "district": "Dhaka", "area": "Uttara",
        "name": "Glenrich International School (Uttara)",
        "website": "https://glenrich.edu.bd/", "email": "info.uttara@glenrich.edu.bd",
        "board": "Cambridge International", "source": "STS Group International School"
    },
    {
        "district": "Dhaka", "area": "Satarkul",
        "name": "Sir John Wilson School",
        "website": "https://sjwschool.org/", "email": "info@sjwschool.org",
        "board": "Cambridge International", "source": "United Group / Cambridge Centre"
    },
    {
        "district": "Dhaka", "area": "Uttara",
        "name": "South Breeze School (Senior Section Uttara)",
        "website": "https://southbreezeschoolbd.com/", "email": "southbreeze.uttara@gmail.com",
        "board": "Cambridge International", "source": "Cambridge Direct Centre"
    },
    {
        "district": "Dhaka", "area": "Dhanmondi",
        "name": "South Breeze School (Junior Section Dhanmondi)",
        "website": "https://southbreezeschoolbd.com/", "email": "info@southbreezeschoolbd.com",
        "board": "Cambridge International", "source": "Cambridge Direct Centre"
    },
    {
        "district": "Dhaka", "area": "Mohakhali",
        "name": "Bangladesh International School and College (BISC) Mohakhali",
        "website": "https://bisc.edu.bd/", "email": "info@bisc.edu.bd",
        "board": "Pearson Edexcel", "source": "Bangladesh Army Cantonment Board"
    },
    {
        "district": "Dhaka", "area": "Cantonment",
        "name": "Bangladesh International School and College (BISC) Nirjhor",
        "website": "https://biscnirjhor.edu.bd/", "email": "info@biscnirjhor.edu.bd",
        "board": "Pearson Edexcel", "source": "Bangladesh Army Cantonment Board"
    },
    {
        "district": "Dhaka", "area": "Mirpur",
        "name": "Methodist English Medium School (MEMS)",
        "website": "https://mems.edu.bd/", "email": "info@mems.edu.bd",
        "board": "Dual (Cambridge & Edexcel)", "source": "Cambridge Direct Centre"
    },
    {
        "district": "Dhaka", "area": "Mohammadpur",
        "name": "St. Francis Xavier's Green Herald International School",
        "website": "https://greenherald.edu.bd/", "email": "info@greenherald.edu.bd",
        "board": "Cambridge International", "source": "Catholic Archdiocese of Dhaka"
    },
    {
        "district": "Dhaka", "area": "Uttara",
        "name": "Bangladesh International Tutorial (BIT) Senior School Uttara",
        "website": "https://bit.edu.bd/", "email": "info@bit.edu.bd",
        "board": "Dual (Cambridge & Edexcel)", "source": "Cambridge (BD071) & Edexcel Centre"
    },
    {
        "district": "Dhaka", "area": "Gulshan",
        "name": "Bangladesh International Tutorial (BIT) Gulshan Campus",
        "website": "https://bit.edu.bd/", "email": "gulshan@bit.edu.bd",
        "board": "Cambridge International", "source": "Cambridge (BD071) Centre"
    },
    {
        "district": "Dhaka", "area": "Baridhara",
        "name": "Bangladesh International Tutorial (BIT) Baridhara Campus",
        "website": "https://bit.edu.bd/", "email": "baridhara@bit.edu.bd",
        "board": "Cambridge International", "source": "Cambridge (BD071) Centre"
    },
    {
        "district": "Dhaka", "area": "Cantonment",
        "name": "BAF Shaheen English Medium College (SEMC)",
        "website": "https://bafsemc.edu.bd/", "email": "semc@baf.mil.bd",
        "board": "Cambridge International", "source": "Bangladesh Air Force / Cambridge (BD042)"
    },
    {
        "district": "Dhaka", "area": "Farmgate",
        "name": "BACHA English Medium School",
        "website": "https://bachaschool.edu.bd/", "email": "info@bachaschool.edu.bd",
        "board": "Cambridge International", "source": "Cambridge (BD043) Centre"
    },
    {
        "district": "Dhaka", "area": "Dhanmondi",
        "name": "Summerfield International School",
        "website": "https://summerfield.edu.bd/", "email": "info@summerfield.edu.bd",
        "board": "Dual (Cambridge & Edexcel)", "source": "Direct Centre"
    },
    {
        "district": "Dhaka", "area": "Dhanmondi",
        "name": "Tiny Tots & Summerfield",
        "website": "https://summerfield.edu.bd/", "email": "tinytots@summerfield.edu.bd",
        "board": "Pearson Edexcel", "source": "Direct Centre"
    },
    {
        "district": "Dhaka", "area": "Khilkhet",
        "name": "Australian International School Dhaka (AusIS)",
        "website": "https://ausisdhaka.net/", "email": "info@ausisdhaka.net",
        "board": "Western Australian & Cambridge", "source": "Australian Curriculum Authority"
    },
    {
        "district": "Dhaka", "area": "Uttara",
        "name": "International Hope School Bangladesh (IHSB) Main Campus",
        "website": "https://ihsb.edu.bd/", "email": "info@ihsb.edu.bd",
        "board": "Cambridge International", "source": "Cambridge Direct Centre"
    },
    {
        "district": "Dhaka", "area": "Gulshan",
        "name": "International Hope School Bangladesh (IHSB) Gulshan Campus",
        "website": "https://ihsb.edu.bd/", "email": "gulshan@ihsb.edu.bd",
        "board": "Cambridge International", "source": "Cambridge Direct Centre"
    },
    {
        "district": "Bogura", "area": "Bogura Sadar",
        "name": "International Hope School Bangladesh (IHSB) Bogura Branch",
        "website": "https://ihsb.edu.bd/", "email": "bogra@ihsb.edu.bd",
        "board": "Cambridge International", "source": "Cambridge Direct Centre"
    },
    {
        "district": "Chattogram", "area": "Bayzid",
        "name": "Cantonment English School and College (CESC)",
        "website": "https://cesc.edu.bd/", "email": "info@cesc.edu.bd",
        "board": "Dual (Cambridge & Edexcel)", "source": "Bangladesh Army Cantonment Board"
    },
    {
        "district": "Chattogram", "area": "Nasirabad",
        "name": "William Carey Academy",
        "website": "https://wcachittagong.org/", "email": "info@wcachittagong.org",
        "board": "American International Curriculum", "source": "International Mission"
    },
    {
        "district": "Chattogram", "area": "Chatteswari",
        "name": "AUW Laboratory School",
        "website": "https://asian-university.org/", "email": "labschool@auw.edu.bd",
        "board": "Cambridge International", "source": "Asian University for Women"
    },
    {
        "district": "Chattogram", "area": "Muradpur",
        "name": "International Hope School Bangladesh (IHSB) Chattogram",
        "website": "https://ihsb.edu.bd/", "email": "chittagong@ihsb.edu.bd",
        "board": "Cambridge International", "source": "Cambridge Direct Centre"
    },
    {
        "district": "Sylhet", "area": "Subidbazar",
        "name": "Bless International School",
        "website": "https://blessbd.com/", "email": "info@blessbd.com",
        "board": "Pearson Edexcel", "source": "Direct Centre"
    },
    {
        "district": "Sylhet", "area": "Lamabazar",
        "name": "Grace International School (Sylhet Campus)",
        "website": "https://grace.edu.bd/", "email": "sylhet@grace.edu.bd",
        "board": "Dual (Cambridge & Edexcel)", "source": "Direct Centre"
    },
    {
        "district": "Rajshahi", "area": "Chandrima",
        "name": "Paramount School and College",
        "website": "https://paramount.edu.bd/", "email": "info@paramount.edu.bd",
        "board": "Cambridge International", "source": "Cambridge (BD104) Centre"
    },
    {
        "district": "Rajshahi", "area": "Sipai Para",
        "name": "Foresight English Medium School",
        "website": "https://foresighteducation.org/", "email": "info@foresighteducation.org",
        "board": "Cambridge International", "source": "Direct Centre"
    },
    {
        "district": "Rajshahi", "area": "Ghoramara",
        "name": "British Bengali School",
        "website": "https://britishbengalischool.edu.bd/", "email": "info@britishbengalischool.edu.bd",
        "board": "Cambridge International", "source": "Direct Centre"
    },
    {
        "district": "Khulna", "area": "Boyra",
        "name": "International Grammar School Khulna (IGSK)",
        "website": "https://igskbd.com/", "email": "info@igskbd.com",
        "board": "Cambridge International", "source": "Cambridge Direct Centre"
    },
    {
        "district": "Khulna", "area": "Sonadanga",
        "name": "South Herald English School & College (SHESC)",
        "website": "https://southherald.edu.bd/", "email": "info@southherald.edu.bd",
        "board": "Cambridge International", "source": "Direct Centre"
    },
    {
        "district": "Khulna", "area": "Sonadanga",
        "name": "Morning Bell English Medium School",
        "website": "https://morningbellkhulna.com/", "email": "info@morningbellkhulna.com",
        "board": "Cambridge International", "source": "Direct Centre"
    },
    {
        "district": "Khulna", "area": "Boyra",
        "name": "Tulip English School",
        "website": "https://tulipenglishschool.edu.bd/", "email": "info@tulipenglishschool.edu.bd",
        "board": "Pearson Edexcel", "source": "Direct Centre"
    },
    {
        "district": "Bogura", "area": "Jahangirabad Cantonment",
        "name": "Millennium Scholastic School and College",
        "website": "https://msscbogra.edu.bd/", "email": "info@msscbogra.edu.bd",
        "board": "Cambridge International", "source": "Bangladesh Army Cantonment Board"
    },
    {
        "district": "Mymensingh", "area": "Mymensingh Sadar",
        "name": "John Amos International School",
        "website": "https://johnamosbd.com/", "email": "info@johnamosbd.com",
        "board": "Cambridge International", "source": "Cambridge Direct Centre"
    },
    {
        "district": "Mymensingh", "area": "Notun Bazar",
        "name": "Mymensingh International School (MIS)",
        "website": "https://mismyn.edu.bd/", "email": "info@mismyn.edu.bd",
        "board": "Cambridge International", "source": "Direct Centre"
    },
    {
        "district": "Barishal", "area": "Barishal Sadar",
        "name": "Dr. M. A. Rahim International School",
        "website": "https://dris-2024.com/", "email": "info@dris-2024.com",
        "board": "Cambridge International", "source": "Direct Centre"
    },
    {
        "district": "Cumilla", "area": "Comilla Cantonment",
        "name": "Mainamati English School & College (MESC)",
        "website": "https://mesc.edu.bd/", "email": "info@mesc.edu.bd",
        "board": "Cambridge International", "source": "Bangladesh Army Cantonment Board"
    },
    {
        "district": "Mymensingh", "area": "Mymensingh Sadar",
        "name": "Wisdom International School & College",
        "website": "https://wisdomint.edu.bd/", "email": "info@wisdomint.edu.bd",
        "board": "Cambridge International", "source": "Direct Centre"
    },
    {
        "district": "Dhaka", "area": "Banani",
        "name": "Greenwood International School",
        "website": "https://greenwoodbd.com/", "email": "info@greenwoodbd.com",
        "board": "Pearson Edexcel", "source": "Direct Centre"
    },
    {
        "district": "Dhaka", "area": "Uttara",
        "name": "Cardiff International School Dhaka (Uttara Campus)",
        "website": "https://cisdbd.net/", "email": "uttara@cisdbd.net",
        "board": "Pearson Edexcel", "source": "Direct Centre"
    },
    {
        "district": "Dhaka", "area": "Uttara",
        "name": "Averroes International School (Uttara Campus)",
        "website": "https://aisd.edu.bd/", "email": "info.uttara@aisd.edu.bd",
        "board": "Pearson Edexcel", "source": "Direct Centre"
    },
    {
        "district": "Dhaka", "area": "Mirpur",
        "name": "Averroes International School (Mirpur Campus)",
        "website": "https://aisd.edu.bd/", "email": "info.mirpur@aisd.edu.bd",
        "board": "Pearson Edexcel", "source": "Direct Centre"
    },
    {
        "district": "Dhaka", "area": "Mirpur",
        "name": "European Standard School (ESS) (Mirpur Campus)",
        "website": "https://ess.edu.bd/", "email": "ess.mirpur@gmail.com",
        "board": "Cambridge International", "source": "Cambridge Direct Centre"
    },
    {
        "district": "Dhaka", "area": "Uttara",
        "name": "European Standard School (ESS) (Uttara Campus)",
        "website": "https://ess.edu.bd/", "email": "ess.uttara@gmail.com",
        "board": "Cambridge International", "source": "Cambridge Direct Centre"
    },
    {
        "district": "Dhaka", "area": "Uttara",
        "name": "Mastermind English Medium School (Uttara Campus)",
        "website": "https://uttara.mastermindschool.org/", "email": "uttara@mastermindschool.org",
        "board": "Dual (Cambridge & Edexcel)", "source": "Cambridge & Edexcel Centre"
    },
    {
        "district": "Dhaka", "area": "Uttara",
        "name": "Oxford International School (Uttara Campus)",
        "website": "https://ois.edu.bd/", "email": "uttara@ois.edu.bd",
        "board": "Cambridge International", "source": "Cambridge Centre"
    },
    {
        "district": "Dhaka", "area": "Banasree",
        "name": "Oxford International School (Banasree Campus)",
        "website": "https://ois.edu.bd/", "email": "banasree@ois.edu.bd",
        "board": "Cambridge International", "source": "Cambridge Centre"
    },
    {
        "district": "Dhaka", "area": "Gandaria",
        "name": "Oxford International School (Old Dhaka Campus)",
        "website": "https://ois.edu.bd/", "email": "olddhaka@ois.edu.bd",
        "board": "Cambridge International", "source": "Cambridge Centre"
    },
    {
        "district": "Dhaka", "area": "Gulshan",
        "name": "Green Dale International School (Junior Section)",
        "website": "https://greendale.edu.bd/", "email": "gdis@optimaxbd.net",
        "board": "Cambridge International", "source": "Cambridge (BD100) Centre"
    },
    {
        "district": "Dhaka", "area": "Uttara",
        "name": "Sea Breeze International School (Uttara Campus)",
        "website": "https://www.facebook.com/02SIS/", "email": "seabreeze_school@yahoo.com",
        "board": "Pearson Edexcel", "source": "Direct Centre"
    },
    {
        "district": "Dhaka", "area": "Uttara",
        "name": "Ebenezer International School (Uttara Campus)",
        "website": "https://ebenezerisbd.com/", "email": "eisdhaka@gmail.com",
        "board": "Dual (Cambridge & Edexcel)", "source": "Direct Centre"
    },
    {
        "district": "Dhaka", "area": "Dhanmondi",
        "name": "Sunnydale School (Senior Section)",
        "website": "https://sunnydale.edu.bd/", "email": "studentaffairs@sunnydale.edu.bd",
        "board": "Cambridge International", "source": "Cambridge Direct Centre"
    }
]

def main():
    # 1. Extract from British Council PDF
    bc_records = extract_pdf_records()

    # 2. Combine with Additional Institutions & Smart Normalization Deduplication
    seen = {}
    for r in bc_records:
        k = (norm_name(r['name']), r['district'].lower().strip(), r['area'].lower().strip())
        seen[k] = r

    added_count = 0
    for r in ADDITIONAL_INSTITUTIONS:
        k = (norm_name(r['name']), r['district'].lower().strip(), r['area'].lower().strip())
        if k not in seen:
            seen[k] = r
            added_count += 1
        else:
            if 'dual' in r['board'].lower() or 'ib' in r['board'].lower():
                seen[k]['board'] = r['board']
            if r.get('source'):
                seen[k]['source'] = r['source']

    all_raw = list(seen.values())
    print(f"[Merger] Total institutions after expansion & deduplication: {len(all_raw)} (+{added_count} premier additions)")

    print("[Database] Connecting to Supabase PostgreSQL...")
    with psycopg.connect(CONN_STR, autocommit=True) as conn:
        with conn.cursor() as cur:
            # 3. Apply Schema
            print(f"[Database] Executing {SCHEMA_PATH}...")
            with open(SCHEMA_PATH, 'r', encoding='utf-8') as f:
                schema_sql = f.read()
            cur.execute(schema_sql)
            print("[Database] Clean 'english_medium_institutions' table and views created.")

            # 4. Fetch District & Thana Maps
            cur.execute("SELECT id, name_en, division_id FROM districts;")
            db_districts = {r[1].upper(): (r[0], r[2]) for r in cur.fetchall()}

            cur.execute("SELECT id, name_en, district_id FROM thanas;")
            db_thanas = {}
            for tid, tname, did in cur.fetchall():
                db_thanas[(did, tname.upper())] = tid

            dist_alias = {
                'CHATTOGRAM': 'CHATTOGRAM',
                'CHITTAGONG': 'CHATTOGRAM',
                'DHAKA': 'DHAKA',
                'DINAJPUR': 'DINAJPUR',
                'KHULNA': 'KHULNA',
                'NARAYANGANJ': 'NARAYANGANJ',
                'NARSINGDI': 'NARSINGDI',
                'RAJSHAHI': 'RAJSHAHI',
                'RANGPUR': 'RANGPUR',
                'SIRAJGONJ': 'SIRAJGANJ',
                'SIRAJGANJ': 'SIRAJGANJ',
                'SYLHET': 'SYLHET',
                'BOGURA': 'BOGURA',
                'BOGRA': 'BOGURA',
                'MYMENSINGH': 'MYMENSINGH',
                'BARISHAL': 'BARISHAL',
                'BARISAL': 'BARISHAL',
                'CUMILLA': 'CUMILLA',
                'COMILLA': 'CUMILLA',
            }

            area_to_thana = {
                'BANANI': 'BANANI',
                'GULSHAN': 'GULSHAN',
                'DHANMONDI': 'DHANMONDI',
                'UTTARA': 'UTTARA',
                'MIRPUR': 'MIRPUR',
                'MOHAMMADPUR': 'MOHAMMADPUR',
                'LALMATIA': 'MOHAMMADPUR',
                'BARIDHARA DOHS': 'CANTONMENT',
                'BASHUNDHARA': 'VATARA',
                'BARIDHARA': 'GULSHAN',
                'DEMRA': 'DEMRA',
                'JATRABARI': 'JATRABARI',
                'HAZARIBAGH': 'HAZARIBAGH',
                'KADAMTOLI': 'KADAMTALI',
                'KAKRAIL': 'RAMNA',
                'KALABAGAN': 'KALABAGAN',
                'MALIBAGH': 'RAMNA',
                'MOHAKHALI': 'TEJGAON',
                'CANTONMENT': 'CANTONMENT',
                'KHILGAON': 'KHILGAON',
                'WARI': 'WARI',
                'SHANTINAGAR': 'PALTAN',
                'PALTAN': 'PALTAN',
                'OLD DHAKA': 'KOTWALI',
                'MAHUTTULI': 'KOTWALI',
                'SUTRAPUR': 'SUTRAPUR',
                'TEJGAON': 'TEJGAON',
                'MOTIJHEEL': 'MOTIJHEEL',
                'BADDA': 'BADDA',
                'SATARKUL': 'BADDA',
                'KAFRUL': 'KAFRUL',
                'PALLABI': 'PALLABI',
                'SAVAR': 'SAVAR',
                'SONADANGA': 'SONADANGA',
                'KOTWALI': 'KOTWALI',
                'PANCHLAISH': 'PANCHLAISH',
                'KHULSHI': 'KHULSHI',
                'DOUBLE MOORING': 'DOUBLE MOORING',
                'BAYZID': 'PANCHLAISH',
                'BOYRA': 'KHALISHPUR',
                'GANDARIA': 'GANDARIA',
                'FARMGATE': 'TEJGAON',
                'KHILKHET': 'KHILKHET',
            }

            processed = []
            insert_tuples = []

            for row in all_raw:
                name = row["name"]
                dist = row["district"]
                area = row["area"]
                web = row["website"]
                email = row["email"]
                board = row["board"]
                source = row.get("source", "British Council Partner Schools Directory")

                itype, is_col, is_sch = determine_type(name)
                is_cambridge = 'cambridge' in board.lower()
                is_edexcel = 'edexcel' in board.lower()
                is_ib = 'ib' in board.lower() or 'baccalaureate' in board.lower()

                dist_clean = dist_alias.get(dist.upper(), dist.upper())
                dist_id, div_id = db_districts.get(dist_clean, (None, None))

                area_up = area.upper()
                target_thana = area_to_thana.get(area_up, area_up)
                thana_id = db_thanas.get((dist_id, target_thana))
                if not thana_id and dist_id:
                    for (tdid, tname), tid in db_thanas.items():
                        if tdid == dist_id and (tname in area_up or area_up in tname):
                            thana_id = tid
                            break

                record = {
                    "name": name,
                    "district": dist,
                    "district_id": str(dist_id) if dist_id else None,
                    "division_id": str(div_id) if div_id else None,
                    "area": area,
                    "thana_id": str(thana_id) if thana_id else None,
                    "institution_type": itype,
                    "is_college": is_col,
                    "is_school": is_sch,
                    "board_type": board,
                    "is_cambridge": is_cambridge,
                    "is_edexcel": is_edexcel,
                    "is_ib": is_ib,
                    "website": web,
                    "email": email,
                    "source": source
                }
                processed.append(record)
                insert_tuples.append((
                    name, dist, dist_id, div_id, area, thana_id,
                    itype, is_col, is_sch, board, is_cambridge, is_edexcel,
                    is_ib, web, email, source
                ))

            # 5. Insert into Supabase
            print(f"[Database] Inserting {len(insert_tuples)} English Medium institutions...")
            insert_query = """
                INSERT INTO english_medium_institutions (
                    name, district, district_id, division_id, area, thana_id,
                    institution_type, is_college, is_school, board_type,
                    is_cambridge, is_edexcel, is_ib, website, email, source
                ) VALUES (
                    %s, %s, %s, %s, %s, %s,
                    %s, %s, %s, %s,
                    %s, %s, %s, %s, %s, %s
                );
            """
            cur.executemany(insert_query, insert_tuples)
            print("[Database] Successfully inserted all institutions into english_medium_institutions!")

            # 6. Verify in DB
            cur.execute("SELECT count(*) FROM english_medium_institutions;")
            total_count = cur.fetchone()[0]
            cur.execute("SELECT count(*) FROM english_medium_colleges;")
            college_count = cur.fetchone()[0]
            cur.execute("SELECT count(*) FROM institutions;")
            bangla_count = cur.fetchone()[0]

            print(f"[Verification] Bangla Medium / NCTB Table ('institutions'): {bangla_count} records")
            print(f"[Verification] English Medium Table ('english_medium_institutions'): {total_count} records")
            print(f"[Verification] English Medium Colleges View ('english_medium_colleges'): {college_count} records")

    # 7. Export Datasets
    print("[Export] Writing JSON and CSV files...")
    with open('english_medium_institutions.json', 'w', encoding='utf-8') as f:
        json.dump(processed, f, indent=2, ensure_ascii=False)

    colleges_only = [p for p in processed if p['is_college']]
    with open('english_medium_colleges.json', 'w', encoding='utf-8') as f:
        json.dump(colleges_only, f, indent=2, ensure_ascii=False)

    # CSV for all institutions
    fieldnames = [
        "name", "district", "area", "institution_type", "is_college", "is_school",
        "board_type", "is_cambridge", "is_edexcel", "is_ib", "website", "email",
        "source", "district_id", "division_id", "thana_id"
    ]
    with open('english_medium_institutions.csv', 'w', encoding='utf-8', newline='') as f:
        writer = csv.DictWriter(f, fieldnames=fieldnames)
        writer.writeheader()
        writer.writerows(processed)

    # CSV for colleges only
    with open('english_medium_colleges.csv', 'w', encoding='utf-8', newline='') as f:
        writer = csv.DictWriter(f, fieldnames=fieldnames)
        writer.writeheader()
        writer.writerows(colleges_only)

    print("✓ english_medium_institutions.json created")
    print("✓ english_medium_institutions.csv created")
    print("✓ english_medium_colleges.json created")
    print("✓ english_medium_colleges.csv created")
    print("\n[Done] Pipeline executed with zero errors!")

if __name__ == '__main__':
    main()
