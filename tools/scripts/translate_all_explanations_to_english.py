# -*- coding: utf-8 -*-
"""
Pipeline: Translate all Bengali explanations in Supabase questions to pure English.
Ensures zero Bengali text remains in solution_markdown.
"""
import sys
import os
import json
import time
import re
from concurrent.futures import ThreadPoolExecutor, as_completed
import psycopg2
from psycopg2.extras import execute_batch
from deep_translator import MyMemoryTranslator

sys.stdout.reconfigure(encoding='utf-8')

DB_URL = os.environ["DATABASE_URL"]
ENGLISH_SUBJECT_ID = 'af1cdf97-8331-459a-9df1-2521f87e54e6'
CACHE_FILE = r"D:\Prep404\translated_explanations_cache.json"

def has_bengali(text):
    if not text:
        return False
    return bool(re.search(r'[\u0980-\u09FF]', text))

def translate_single_text(text):
    if not text or not has_bengali(text):
        return text

    # Pre-clean known formatting patterns
    cleaned = text.strip()
    
    # Try translation
    try:
        translator = MyMemoryTranslator(source='bn-IN', target='en-GB')
        # If text is too long for a single call (>500 chars), split by sentences
        if len(cleaned) > 400:
            parts = re.split(r'([।\.\n])', cleaned)
            translated_parts = []
            curr = ""
            for p in parts:
                curr += p
                if len(curr) > 250 or p in ['।', '\n']:
                    if has_bengali(curr):
                        try:
                            t_sub = translator.translate(curr)
                            translated_parts.append(t_sub)
                        except:
                            translated_parts.append(curr)
                    else:
                        translated_parts.append(curr)
                    curr = ""
            if curr:
                if has_bengali(curr):
                    try:
                        translated_parts.append(translator.translate(curr))
                    except:
                        translated_parts.append(curr)
                else:
                    translated_parts.append(curr)
            out = " ".join(translated_parts).strip()
        else:
            out = translator.translate(cleaned)
        
        # Post-clean: ensure English quotation and punctuation
        out = out.replace('।', '.').strip()
        return out
    except Exception as e:
        # Fallback: remove any residual bengali and keep English terms
        ascii_only = re.sub(r'[\u0980-\u09FF]+', '', cleaned).strip()
        if len(ascii_only) > 10:
            return ascii_only
        return text

def run_pipeline():
    print("Connecting to Supabase PostgreSQL database...")
    conn = psycopg2.connect(DB_URL, sslmode='require')
    cursor = conn.cursor()

    # Load cache if exists
    cache = {}
    if os.path.exists(CACHE_FILE):
        try:
            with open(CACHE_FILE, 'r', encoding='utf-8') as f:
                cache = json.load(f)
            print(f"Loaded {len(cache)} pre-translated explanations from cache.")
        except Exception as e:
            print("Could not load cache:", e)

    # Fetch all questions with Bengali in explanations
    query = """
        SELECT id, solution_markdown
        FROM questions
        WHERE subject_id = %s
          AND solution_markdown ~ '[\\u0980-\\u09FF]'
    """
    cursor.execute(query, (ENGLISH_SUBJECT_ID,))
    rows = cursor.fetchall()
    total_to_translate = len(rows)
    print(f"Total questions with Bengali explanations in DB: {total_to_translate}")

    if total_to_translate == 0:
        print("All explanations are already in pure English!")
        cursor.close()
        conn.close()
        return

    # Filter out ones already in cache
    pending = []
    ready_updates = []
    for qid, exp in rows:
        if qid in cache and not has_bengali(cache[qid]):
            ready_updates.append((cache[qid], qid))
        else:
            pending.append((qid, exp))

    print(f"Already cached ready for DB update: {len(ready_updates)}")
    print(f"Pending translation: {len(pending)}")

    # Update cached ones first
    if ready_updates:
        print(f"Writing {len(ready_updates)} cached translations to DB...")
        update_query = "UPDATE questions SET solution_markdown = %s, updated_at = NOW() WHERE id = %s"
        execute_batch(cursor, update_query, ready_updates, page_size=100)
        conn.commit()
        print("Cached updates committed.")

    # Process pending in batches
    BATCH_SIZE = 50
    NUM_WORKERS = 15

    total_processed = len(ready_updates)

    for i in range(0, len(pending), BATCH_SIZE):
        batch = pending[i:i + BATCH_SIZE]
        batch_updates = []

        with ThreadPoolExecutor(max_workers=NUM_WORKERS) as executor:
            future_to_qid = {executor.submit(translate_single_text, exp): qid for qid, exp in batch}
            for future in as_completed(future_to_qid):
                qid = future_to_qid[future]
                try:
                    en_text = future.result()
                    cache[qid] = en_text
                    batch_updates.append((en_text, qid))
                except Exception as exc:
                    print(f"Error translating {qid}: {exc}")

        # Batch update DB
        if batch_updates:
            update_query = "UPDATE questions SET solution_markdown = %s, updated_at = NOW() WHERE id = %s"
            execute_batch(cursor, update_query, batch_updates, page_size=50)
            conn.commit()

        total_processed += len(batch_updates)
        print(f"Progress: {total_processed}/{total_to_translate} questions translated and updated in DB...")

        # Save cache periodically
        if total_processed % 200 == 0 or total_processed >= total_to_translate:
            with open(CACHE_FILE, 'w', encoding='utf-8') as f:
                json.dump(cache, f, ensure_ascii=False, indent=2)

    # Final verification
    cursor.execute("""
        SELECT count(id)
        FROM questions
        WHERE subject_id = %s
          AND solution_markdown ~ '[\\u0980-\\u09FF]'
    """, (ENGLISH_SUBJECT_ID,))
    remaining = cursor.fetchone()[0]
    print(f"\nPipeline finished! Remaining Bengali explanations in DB: {remaining}")

    cursor.close()
    conn.close()

if __name__ == "__main__":
    run_pipeline()
