import json
import glob
import os

with open(r'D:\Prep404\extracted_public_data\manifest.json', 'r', encoding='utf-8') as f:
    data = json.load(f)

gst_jobs = [j for j in data['jobs'] if 'GST_PYQ' in j['job_id']]
done_jobs = [j for j in gst_jobs if j['status'] == 'DONE']
print(f"Total GST jobs in manifest: {len(gst_jobs)}")
print(f"Done GST jobs: {len(done_jobs)}")
total_q = sum(j.get('questions_count', 0) for j in done_jobs)
print(f"Total questions recorded in manifest: {total_q}")

for j in sorted(gst_jobs, key=lambda x: x['job_id']):
    print(f"{j['job_id']}: {j['status']} ({j.get('questions_count', 0)} Qs)")

# Also inspect questions breakdown by subject and year across all batches
batch_files = glob.glob(r'D:\Prep404\extracted_public_data\batches\GST_PYQ_page_*.json')
print(f"\nFound {len(batch_files)} batch JSON files.")

all_questions = []
for bf in sorted(batch_files):
    with open(bf, 'r', encoding='utf-8') as f:
        qs = json.load(f)
        all_questions.extend(qs)

print(f"Total questions across JSON files: {len(all_questions)}")

by_session = {}
by_subject = {}
for q in all_questions:
    sess = q.get('academic_session', 'Unknown')
    subj = q.get('subject', 'Unknown')
    by_session[sess] = by_session.get(sess, 0) + 1
    by_subject[subj] = by_subject.get(subj, 0) + 1

print("\nQuestions by Academic Session:")
for k, v in sorted(by_session.items()):
    print(f"  {k}: {v}")

print("\nQuestions by Subject:")
for k, v in sorted(by_subject.items()):
    print(f"  {k}: {v}")
