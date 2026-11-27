import json
import os
import sys
import re

if sys.stdout.encoding.lower() != 'utf-8':
    try: sys.stdout.reconfigure(encoding='utf-8')
    except Exception: pass

import psycopg
from bijoy2unicode import converter

b2u = converter.Unicode()

bengali_unicode_re = re.compile(r'[\u0980-\u09FF]')
bijoy_markers_re = re.compile(r'[‡†‰‹›™šœª«¬®¯±²³µ¶·¸¹º»¼½¾¿]')

def is_bijoy(text):
    if not text:
        return False
    if bijoy_markers_re.search(text):
        return True
    if not bengali_unicode_re.search(text):
        for pattern in ['k‡jr', 'k¿jr', 'we`¨vjq', 'nvbx', 'gva¨wgK', 'D”P', '¯‹zj', 'cvb', 'c~e©', 'wbgœ']:
            if pattern in text:
                return True
    return False

def clean_bengali_name(raw_bn, en_name):
    if not raw_bn or not raw_bn.strip():
        return None
    bn = raw_bn.strip()
    if is_bijoy(bn):
        try:
            converted = b2u.convertBijoyToUnicode(bn)
            converted = converted.replace('>>', 'দ্ধ').replace('>', 'ধ').replace('¿', '').replace('zª', '')
            converted = ' '.join(converted.split()).strip()
            if bengali_unicode_re.search(converted):
                return converted
        except Exception:
            pass
    return ' '.join(bn.split()).strip()

CONN_STR = os.environ["DATABASE_URL"]

def main():
    print("[Pipeline] Connecting to Supabase PostgreSQL...")
    with psycopg.connect(CONN_STR, autocommit=True) as conn:
        with conn.cursor() as cur:
            schema_path = os.path.join(os.path.dirname(__file__), 'server', 'src', 'db', 'schema_institutions.sql')
            with open(schema_path, 'r', encoding='utf-8') as f:
                schema_sql = f.read()
            print("[Pipeline] Rebuilding clean UUID schema (dropping any old tables & views)...")
            cur.execute(schema_sql)
            print("[Pipeline] Schema, extensions, and views created successfully!")

    # Load official boundaries
    with open('official_govt_divisions.json', 'r', encoding='utf-8') as f:
        divisions_raw = json.load(f)
    with open('official_govt_districts.json', 'r', encoding='utf-8') as f:
        districts_raw = json.load(f)
    with open('official_govt_thanas.json', 'r', encoding='utf-8') as f:
        thanas_raw = json.load(f)
    with open('live_govt_institutions_all.json', 'r', encoding='utf-8') as f:
        institutions_raw = json.load(f)
    with open('eiin_full_database.json', 'r', encoding='utf-8') as f:
        blog_data = {r['eiin']: (r['district'], r['thana']) for r in json.load(f)}

    print(f"[Pipeline] Loaded: {len(divisions_raw)} divisions, {len(districts_raw)} districts, {len(thanas_raw)} thanas, {len(institutions_raw)} institutions.")

    with psycopg.connect(CONN_STR) as conn:
        with conn.cursor() as cur:
            # 1. Insert Divisions (8 clean divisions - no 'NONE')
            print("[Pipeline] Ingesting 8 divisions with English & Bangla...")
            div_govt_to_uuid = {}
            div_bn_to_uuid = {}
            for d in divisions_raw:
                cur.execute(
                    """
                    INSERT INTO divisions (name_en, name_bn, code) 
                    VALUES (%s, %s, %s) 
                    RETURNING id
                    """,
                    (d.get('divisionName'), d.get('divisionNameBn'), d.get('divisionCode'))
                )
                div_uuid = cur.fetchone()[0]
                div_govt_to_uuid[d['id']] = div_uuid
                div_bn_to_uuid[d.get('divisionNameBn')] = div_uuid
            conn.commit()

            # 2. Insert Districts (64 clean districts - no 'NONE')
            print("[Pipeline] Ingesting districts with English & Bangla...")
            dist_govt_to_uuid = {}
            dist_bn_to_uuid = {}
            dist_en_to_uuid = {}
            for d in districts_raw:
                div_id_govt = d.get('divisionId')
                div_uuid = div_govt_to_uuid.get(div_id_govt)
                if not div_uuid:
                    continue
                cur.execute(
                    """
                    INSERT INTO districts (division_id, name_en, name_bn, code)
                    VALUES (%s, %s, %s, %s)
                    ON CONFLICT (division_id, name_bn) DO UPDATE SET name_en = EXCLUDED.name_en
                    RETURNING id
                    """,
                    (div_uuid, d.get('districtName'), d.get('districtNameBn'), d.get('districtCode'))
                )
                dist_uuid = cur.fetchone()[0]
                dist_govt_to_uuid[d['id']] = dist_uuid
                dist_bn_to_uuid[d.get('districtNameBn')] = dist_uuid
                dist_en_to_uuid[d.get('districtName', '').upper()] = dist_uuid
            conn.commit()

            # 3. Insert Thanas (588 clean thanas - no 'NONE')
            print("[Pipeline] Ingesting thanas with English & Bangla...")
            thana_govt_to_uuid = {}
            thana_lookup = {}
            thana_en_lookup = {}
            for t in thanas_raw:
                dist_id_govt = t.get('districtId')
                dist_uuid = dist_govt_to_uuid.get(dist_id_govt)
                if not dist_uuid:
                    continue
                name_en = t.get('thanaName')
                name_bn = t.get('thanaNameBn')
                cur.execute(
                    """
                    INSERT INTO thanas (district_id, name_en, name_bn, code)
                    VALUES (%s, %s, %s, %s)
                    ON CONFLICT (district_id, name_bn) DO UPDATE SET name_en = EXCLUDED.name_en
                    RETURNING id
                    """,
                    (dist_uuid, name_en, name_bn, t.get('thanaCode'))
                )
                thana_uuid = cur.fetchone()[0]
                thana_govt_to_uuid[t['id']] = thana_uuid
                thana_lookup[(dist_uuid, name_bn)] = thana_uuid
                thana_en_lookup[(dist_uuid, name_en.upper())] = thana_uuid
            conn.commit()

            # 4. Prepare Institution records
            print("[Pipeline] Resolving administrative relationships & sanitizing Bengali Mojibake...")
            records = []
            unmatched = 0
            converted_bijoy_count = 0

            dist_alias = {
                'COX\'S BAZAR': 'COXS BAZAR', 'COX’S BAZAR': 'COXS BAZAR', 'COX S BAZAR': 'COXS BAZAR',
                'CHITTAGONG': 'CHATTOGRAM', 'COMILLA': 'CUMILLA', 'BOGRA': 'BOGURA',
                'JESSORE': 'JASHORE', 'BARISAL': 'BARISHAL', 'NAWABGANJ': 'CHAPAINAWABGANJ',
                'NORAIL': 'NARAIL', 'NAGON': 'NAOGAON', 'NAOGON': 'NAOGAON'
            }

            for r in institutions_raw:
                eiin = str(r.get('eiinNo', '')).strip()
                if not eiin or not eiin.isdigit():
                    continue

                dist_bn = r.get('districtName')
                thana_bn = r.get('thanaName')

                target_thana_uuid = None

                # Direct match via Bangla name if valid (not "কোনোটিই নয়")
                if dist_bn and dist_bn != 'কোনোটিই নয়' and dist_bn in dist_bn_to_uuid:
                    dist_uuid = dist_bn_to_uuid[dist_bn]
                    if thana_bn and thana_bn != 'নির্বাচন করুন' and (dist_uuid, thana_bn) in thana_lookup:
                        target_thana_uuid = thana_lookup[(dist_uuid, thana_bn)]
                    else:
                        for (d_id, t_name), t_uuid in thana_lookup.items():
                            if d_id == dist_uuid and ('সদর' in t_name or 'SADAR' in t_name.upper()):
                                target_thana_uuid = t_uuid
                                break
                        if not target_thana_uuid:
                            for (d_id, t_name), t_uuid in thana_lookup.items():
                                if d_id == dist_uuid:
                                    target_thana_uuid = t_uuid
                                    break

                # If still unresolved, recover from blog dataset
                if not target_thana_uuid and eiin in blog_data:
                    b_dist, b_thana = blog_data[eiin]
                    b_dist_clean = dist_alias.get(b_dist.upper(), b_dist.upper())
                    matched_dist_uuid = dist_en_to_uuid.get(b_dist_clean)
                    if not matched_dist_uuid:
                        for k, v in dist_en_to_uuid.items():
                            if b_dist_clean in k or k in b_dist_clean:
                                matched_dist_uuid = v
                                break
                    if matched_dist_uuid:
                        b_thana_clean = b_thana.upper().replace('THANA', '').strip()
                        for (d_id, t_en), t_uuid in thana_en_lookup.items():
                            if d_id == matched_dist_uuid and (b_thana_clean in t_en or t_en in b_thana_clean):
                                target_thana_uuid = t_uuid
                                break
                        if not target_thana_uuid:
                            for (d_id, t_name), t_uuid in thana_lookup.items():
                                if d_id == matched_dist_uuid:
                                    target_thana_uuid = t_uuid
                                    break

                if not target_thana_uuid:
                    unmatched += 1
                    continue

                # Flags
                tname = (r.get('instituteTypeName') or '').strip()
                is_both = 'স্কুল ও কলেজ' in tname or 'SCHOOL & COLLEGE' in tname.upper()
                is_college = is_both or 'কলেজ' in tname or 'COLLEGE' in tname.upper()
                is_school = is_both or 'স্কুল' in tname or 'SCHOOL' in tname.upper()
                is_madrasa = 'মাদ্রাসা' in tname or 'MADRASHA' in tname.upper()
                is_technical = 'কারিগরি' in tname or 'TECHNICAL' in tname.upper()

                name_en = (r.get('instituteName') or r.get('instituteNameBn') or 'UNNAMED').strip()
                
                # Sanitize Bangla Name (Bijoy ANSI -> Proper Unicode)
                raw_bn = r.get('instituteNameBn')
                if is_bijoy(raw_bn):
                    converted_bijoy_count += 1
                name_bn = clean_bengali_name(raw_bn, name_en)
                
                mobile = r.get('mobile') or None

                records.append((
                    eiin, name_en, name_bn, target_thana_uuid,
                    is_school, is_college, is_madrasa, is_technical, mobile
                ))

            print(f"[Pipeline] Successfully converted {converted_bijoy_count:,} Bijoy ANSI names into clean Unicode Bengali!")
            print(f"[Pipeline] Validated {len(records):,} institutions ready for insertion (Unresolvable: {unmatched}).")

            # 5. Batch insert institutions
            batch_size = 1000
            insert_sql = """
                INSERT INTO institutions (
                    eiin, name_en, name_bn, thana_id,
                    is_school, is_college, is_madrasa, is_technical, mobile_masked
                ) VALUES (%s, %s, %s, %s, %s, %s, %s, %s, %s)
                ON CONFLICT (eiin) DO UPDATE SET
                    name_en = EXCLUDED.name_en,
                    name_bn = EXCLUDED.name_bn,
                    thana_id = EXCLUDED.thana_id,
                    is_school = EXCLUDED.is_school,
                    is_college = EXCLUDED.is_college,
                    is_madrasa = EXCLUDED.is_madrasa,
                    is_technical = EXCLUDED.is_technical,
                    mobile_masked = EXCLUDED.mobile_masked,
                    updated_at = NOW();
            """

            for i in range(0, len(records), batch_size):
                batch = records[i:i + batch_size]
                cur.executemany(insert_sql, batch)
                conn.commit()
                sys.stdout.write(f"\r[Pipeline] Seeded {min(i + batch_size, len(records)):,} / {len(records):,} institutions...")
                sys.stdout.flush()

            print("\n\n=== Live Supabase Database Counts (Clean UUID Model) ===")
            cur.execute("""
                SELECT 
                    COUNT(*) AS total,
                    COUNT(*) FILTER (WHERE is_school = TRUE AND is_college = TRUE) AS school_and_college,
                    COUNT(*) FILTER (WHERE is_school = TRUE AND is_college = FALSE) AS school_only,
                    COUNT(*) FILTER (WHERE is_college = TRUE AND is_school = FALSE) AS college_only,
                    COUNT(*) FILTER (WHERE is_madrasa = TRUE) AS madrasa_only,
                    COUNT(*) FILTER (WHERE is_technical = TRUE) AS technical_only
                FROM institutions;
            """)
            counts = cur.fetchone()
            print(f"  Total Institutions       : {counts[0]:,}")
            print(f"  School and College (Both): {counts[1]:,}")
            print(f"  School Only              : {counts[2]:,}")
            print(f"  College Only             : {counts[3]:,}")
            print(f"  Madrasah                 : {counts[4]:,}")
            print(f"  Technical / Vocational   : {counts[5]:,}")

            # Verify the exact screenshot rows in the live database!
            print("\n=== Verification of User's Specific Screenshot Records in Database ===")
            target_eiins = ('102325', '102326', '102327', '102328', '102329', '102330', '102331')
            cur.execute("""
                SELECT 
                    i.eiin, i.name_en, i.name_bn, 
                    d.name_en AS dist_en, d.name_bn AS dist_bn,
                    t.name_en AS thana_en, t.name_bn AS thana_bn
                FROM institutions i
                JOIN thanas t ON i.thana_id = t.id
                JOIN districts d ON t.district_id = d.id
                WHERE i.eiin IN %s
                ORDER BY i.eiin
            """, (target_eiins,))
            for row in cur.fetchall():
                print(f"  EIIN {row[0]}: {row[1]}")
                print(f"       Bangla  : {row[2]}")
                print(f"       District: {row[3]} ({row[4]}) | Thana: {row[5]} ({row[6]})")

if __name__ == '__main__':
    main()
