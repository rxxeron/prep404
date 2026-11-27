import os
import psycopg

CONN_STR = os.environ["DATABASE_URL"]

def main():
    print('[Migration] Adding O Level and A Level columns to users table in Supabase...')
    with psycopg.connect(CONN_STR, autocommit=True) as conn:
        with conn.cursor() as cur:
            cur.execute("""
                ALTER TABLE users
                    ADD COLUMN IF NOT EXISTS o_level_board VARCHAR(50),
                    ADD COLUMN IF NOT EXISTS o_level_year VARCHAR(10),
                    ADD COLUMN IF NOT EXISTS o_level_subjects_count INTEGER,
                    ADD COLUMN IF NOT EXISTS o_level_grades VARCHAR(100),
                    ADD COLUMN IF NOT EXISTS o_level_gpa_equiv VARCHAR(20),
                    ADD COLUMN IF NOT EXISTS o_level_school VARCHAR(255),
                    ADD COLUMN IF NOT EXISTS o_level_institution_id UUID REFERENCES english_medium_institutions(id) ON DELETE SET NULL,
                    ADD COLUMN IF NOT EXISTS a_level_board VARCHAR(50),
                    ADD COLUMN IF NOT EXISTS a_level_batch VARCHAR(30),
                    ADD COLUMN IF NOT EXISTS a_level_status VARCHAR(20),
                    ADD COLUMN IF NOT EXISTS a_level_subjects_count INTEGER,
                    ADD COLUMN IF NOT EXISTS a_level_grades VARCHAR(100),
                    ADD COLUMN IF NOT EXISTS a_level_gpa_equiv VARCHAR(20),
                    ADD COLUMN IF NOT EXISTS a_level_college VARCHAR(255),
                    ADD COLUMN IF NOT EXISTS a_level_institution_id UUID REFERENCES english_medium_institutions(id) ON DELETE SET NULL;
            """)
            print('[Migration] Columns successfully created!')

            cur.execute("""
                SELECT column_name, data_type 
                FROM information_schema.columns 
                WHERE table_name = 'users' AND (column_name LIKE 'o_level%' OR column_name LIKE 'a_level%')
                ORDER BY ordinal_position;
            """)
            print('[Verification] Active O & A Level columns on users table:')
            for col, dtype in cur.fetchall():
                print(f'  ✓ {col}: {dtype}')

if __name__ == '__main__':
    main()
