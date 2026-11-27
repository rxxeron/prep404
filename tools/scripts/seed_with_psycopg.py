import json
import os
import sys
import time

if sys.stdout.encoding.lower() != 'utf-8':
    try: sys.stdout.reconfigure(encoding='utf-8')
    except Exception: pass

import psycopg

CONN_STR = os.environ["DATABASE_URL"]

def run_migration():
    print("[Psycopg] Connecting to Supabase PostgreSQL...")
    with psycopg.connect(CONN_STR, autocommit=True) as conn:
        with conn.cursor() as cur:
            print("[Psycopg] Applying schema_institutions.sql...")
            schema_path = os.path.join(os.path.dirname(__file__), 'server', 'src', 'db', 'schema_institutions.sql')
            with open(schema_path, 'r', encoding='utf-8') as f:
                schema_sql = f.read()
            cur.execute(schema_sql)
            print("[Psycopg] Schema and indexes created successfully!")

    print("[Psycopg] Loading live government dataset...")
    data_path = os.path.join(os.path.dirname(__file__), 'live_govt_institutions_all.json')
    with open(data_path, 'r', encoding='utf-8') as f:
        raw_data = json.load(f)
    print(f"[Psycopg] Loaded {len(raw_data):,} records from {data_path}")

    with psycopg.connect(CONN_STR) as conn:
        with conn.cursor() as cur:
            # 1. Ingest Divisions
            print("[Psycopg] Ingesting divisions...")
            unique_divisions = sorted(list({r.get('divisionName') for r in raw_data if r.get('divisionName')}))
            for div in unique_divisions:
                cur.execute(
                    "INSERT INTO divisions (name_bn) VALUES (%s) ON CONFLICT (name_bn) DO NOTHING",
                    (div,)
                )
            conn.commit()

            cur.execute("SELECT id, name_bn FROM divisions")
            div_map = {row[1]: row[0] for row in cur.fetchall()}

            # 2. Ingest Districts
            print("[Psycopg] Ingesting districts...")
            district_pairs = set()
            for r in raw_data:
                div = r.get('divisionName')
                dist = r.get('districtName')
                if div and dist and div in div_map:
                    district_pairs.add((div_map[div], dist))

            for div_id, dist_bn in district_pairs:
                cur.execute(
                    "INSERT INTO districts (division_id, name_bn) VALUES (%s, %s) ON CONFLICT (division_id, name_bn) DO NOTHING",
                    (div_id, dist_bn)
                )
            conn.commit()

            cur.execute("SELECT id, division_id, name_bn FROM districts")
            dist_map = {(row[1], row[2]): row[0] for row in cur.fetchall()}

            # 3. Ingest Thanas
            print("[Psycopg] Ingesting thanas...")
            thana_pairs = set()
            for r in raw_data:
                div = r.get('divisionName')
                dist = r.get('districtName')
                thana = r.get('thanaName')
                if div and dist and thana:
                    div_id = div_map.get(div)
                    dist_id = dist_map.get((div_id, dist))
                    if dist_id:
                        thana_pairs.add((dist_id, thana))

            for dist_id, thana_bn in thana_pairs:
                cur.execute(
                    "INSERT INTO thanas (district_id, name_bn) VALUES (%s, %s) ON CONFLICT (district_id, name_bn) DO NOTHING",
                    (dist_id, thana_bn)
                )
            conn.commit()

            cur.execute("SELECT id, district_id, name_bn FROM thanas")
            thana_map = {(row[1], row[2]): row[0] for row in cur.fetchall()}

            # 4. Ingest Institutions via Fast Batch UPSERT
            print(f"[Psycopg] Ingesting {len(raw_data):,} institutions with boolean flags...")
            batch_size = 1000
            total_records = len(raw_data)
            inserted = 0

            records_to_insert = []
            for r in raw_data:
                eiin = str(r.get('eiinNo', '')).strip()
                if not eiin or not eiin.isdigit():
                    continue

                div = r.get('divisionName')
                dist = r.get('districtName')
                thana = r.get('thanaName')
                div_id = div_map.get(div)
                dist_id = dist_map.get((div_id, dist))
                thana_id = thana_map.get((dist_id, thana))
                if not thana_id:
                    continue

                tname = (r.get('instituteTypeName') or '').strip()
                is_both = 'স্কুল ও কলেজ' in tname or 'SCHOOL & COLLEGE' in tname.upper()
                is_college = is_both or 'কলেজ' in tname or 'COLLEGE' in tname.upper()
                is_school = is_both or 'স্কুল' in tname or 'SCHOOL' in tname.upper()
                is_madrasa = 'মাদ্রাসা' in tname or 'MADRASHA' in tname.upper()
                is_technical = 'কারিগরি' in tname or 'TECHNICAL' in tname.upper()

                name_en = r.get('instituteName') or r.get('instituteNameBn') or 'UNNAMED'
                name_bn = r.get('instituteNameBn') or None
                mobile = r.get('mobile') or None

                records_to_insert.append((
                    eiin, name_en, name_bn, thana_id,
                    is_school, is_college, is_madrasa, is_technical, mobile
                ))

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

            for i in range(0, len(records_to_insert), batch_size):
                batch = records_to_insert[i:i + batch_size]
                cur.executemany(insert_sql, batch)
                conn.commit()
                inserted += len(batch)
                sys.stdout.write(f"\r[Psycopg] Seeded {inserted:,} / {len(records_to_insert):,} institutions...")
                sys.stdout.flush()

            print("\n[Psycopg] Seeding completed! Verifying live database counts...")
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
            print("\n=== Live Supabase Database Counts ===")
            print(f"  Total Institutions       : {counts[0]:,}")
            print(f"  School and College (Both): {counts[1]:,}")
            print(f"  School Only              : {counts[2]:,}")
            print(f"  College Only             : {counts[3]:,}")
            print(f"  Madrasah                 : {counts[4]:,}")
            print(f"  Technical / Vocational   : {counts[5]:,}")

            # Verify view
            cur.execute("SELECT eiin, name_en, name_bn, display_category, district_name_bn, thana_name_bn FROM view_institutions_expanded LIMIT 5")
            print("\n=== Sample Rows from view_institutions_expanded ===")
            for row in cur.fetchall():
                print(f"  EIIN: {row[0]} | {row[1]} ({row[2]}) | Type: {row[3]} | {row[4]} -> {row[5]}")

if __name__ == '__main__':
    run_migration()
