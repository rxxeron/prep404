import os
import json
import psycopg
import sys

if sys.stdout.encoding.lower() != 'utf-8':
    try: sys.stdout.reconfigure(encoding='utf-8')
    except Exception: pass

district_en_to_bn = {
    'BAGERHAT': 'বাগেরহাট', 'BANDARBAN': 'বান্দরবান', 'BARGUNA': 'বরগুনা', 'BARISAL': 'বরিশাল',
    'BHOLA': 'ভোলা', 'BOGRA': 'বগুড়া', 'BRAHMANBARIA': 'ব্রাহ্মণবাড়িয়া', 'CHANDPUR': 'চাঁদপুর',
    'CHITTAGONG': 'চট্টগ্রাম', 'CHUADANGA': 'চুয়াডাঙ্গা', 'COMILLA': 'কুমিল্লা', "COX'S BAZAR": "কক্সবাজার",
    'DHAKA': 'ঢাকা', 'DINAJPUR': 'দিনাজপুর', 'FARIDPUR': 'ফরিদপুর', 'FENI': 'ফেনী',
    'GAIBANDHA': 'গাইবান্ধা', 'GAZIPUR': 'গাজীপুর', 'GOPALGANJ': 'গোপালগঞ্জ', 'HABIGANJ': 'হবিগঞ্জ',
    'JAMALPUR': 'জামালপুর', 'JESSORE': 'যশোর', 'JHALOKATI': 'ঝালকাঠি', 'JHENAIDAH': 'ঝিনাইদহ',
    'JOYPURHAT': 'জয়পুরহাট', 'KHAGRACHHARI': 'খাগড়াছড়ি', 'KHULNA': 'খুলনা', 'KISHOREGANJ': 'কিশোরগঞ্জ',
    'KURIGRAM': 'কুড়িগ্রাম', 'KUSHTIA': 'কুষ্টিয়া', 'LAKSHMIPUR': 'লক্ষ্মীপুর', 'LALMONIRHAT': 'লালমনিরহাট',
    'MADARIPUR': 'মাদারীপুর', 'MAGURA': 'মাগুরা', 'MANIKGANJ': 'মানিকগঞ্জ', 'MEHERPUR': 'মেহেরপুর',
    'MOULVIBAZAR': 'মৌলভীবাজার', 'MUNSHIGANJ': 'মুন্সীগঞ্জ', 'MYMENSINGH': 'ময়মনসিংহ', 'NAOGAON': 'নওগাঁ',
    'NARAIL': 'নড়াইল', 'NARAYANGANJ': 'নারায়ণগঞ্জ', 'NARSINGDI': 'নরসিংদী', 'NATORE': 'নাটোর',
    'NAWABGANJ': 'চাঁপাইনবাবগঞ্জ', 'NETRAKONA': 'নেত্রকোণা', 'NILPHAMARI': 'নীলফামারী', 'NOAKHALI': 'নোয়াখালী',
    'PABNA': 'পাবনা', 'PANCHAGARH': 'পঞ্চগড়', 'PATUAKHALI': 'পটুয়াখালী', 'PIROJPUR': 'পিরোজপুর',
    'RAJBARI': 'রাজবাড়ী', 'RAJSHAHI': 'রাজশাহী', 'RANGAMATI': 'রাঙ্গামাটি', 'RANGPUR': 'রংপুর',
    'SATKHIRA': 'সাতক্ষীরা', 'SHARIATPUR': 'শরীয়তপুর', 'SHERPUR': 'শেরপুর', 'SIRAJGANJ': 'সিরাজগঞ্জ',
    'SUNAMGANJ': 'সুনামগঞ্জ', 'SYLHET': 'সিলেট', 'TANGAIL': 'টাঙ্গাইল', 'THAKURGAON': 'ঠাকুরগাঁও'
}

with open('eiin_full_database.json', 'r', encoding='utf-8') as f:
    blog_data = {r['eiin']: (r['district'], r['thana']) for r in json.load(f)}

CONN_STR = os.environ["DATABASE_URL"]

with psycopg.connect(CONN_STR) as conn:
    with conn.cursor() as cur:
        # Load districts map: name_bn -> id
        cur.execute("SELECT id, name_bn FROM districts WHERE name_bn != 'কোনোটিই নয়'")
        dist_map = {row[1]: row[0] for row in cur.fetchall()}

        # Load thanas map: (district_id, name_bn) -> id
        cur.execute("SELECT id, district_id, name_bn FROM thanas")
        thana_map = {(row[1], row[2]): row[0] for row in cur.fetchall()}

        # Find institutions currently attached to 'কোনোটিই নয়' thana
        cur.execute("""
            SELECT i.eiin, t.id 
            FROM institutions i 
            JOIN thanas t ON i.thana_id = t.id 
            JOIN districts d ON t.district_id = d.id 
            WHERE d.name_bn = 'কোনোটিই নয়'
        """)
        unassigned = cur.fetchall()
        print(f"Total unassigned in DB: {len(unassigned)}")

        updated = 0
        for eiin, old_thana_id in unassigned:
            if eiin in blog_data:
                dist_en, thana_name = blog_data[eiin]
                dist_bn = district_en_to_bn.get(dist_en.upper())
                if dist_bn and dist_bn in dist_map:
                    dist_id = dist_map[dist_bn]
                    # Find or create thana under this district
                    thana_key = (dist_id, thana_name)
                    if thana_key in thana_map:
                        target_thana_id = thana_map[thana_key]
                    else:
                        cur.execute(
                            "INSERT INTO thanas (district_id, name_bn, name_en) VALUES (%s, %s, %s) ON CONFLICT (district_id, name_bn) DO NOTHING RETURNING id",
                            (dist_id, thana_name, thana_name)
                        )
                        row = cur.fetchone()
                        if row:
                            target_thana_id = row[0]
                        else:
                            cur.execute("SELECT id FROM thanas WHERE district_id = %s AND name_bn = %s", (dist_id, thana_name))
                            target_thana_id = cur.fetchone()[0]
                        thana_map[thana_key] = target_thana_id

                    cur.execute("UPDATE institutions SET thana_id = %s WHERE eiin = %s", (target_thana_id, eiin))
                    updated += 1

        conn.commit()
        print(f"Successfully enriched and reassigned {updated} institutions to their actual districts & thanas!")
