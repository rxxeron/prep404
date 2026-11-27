import json
import re
import sys

if sys.stdout.encoding.lower() != 'utf-8':
    try: sys.stdout.reconfigure(encoding='utf-8')
    except Exception: pass

with open('live_govt_institutions_all.json', 'r', encoding='utf-8') as f:
    data = json.load(f)

print(f"Total institutions: {len(data):,}")

bengali_unicode_re = re.compile(r'[\u0980-\u09FF]')
# Bijoy markers often include special ANSI symbols like ‡, †, ‰, ‹, ›, ™, š, œ, ª, «, ¬, ®, ¯, ±, ², ³, µ, ¶, ·, ¸, ¹, º, », ¼, ½, ¾, ¿
bijoy_markers_re = re.compile(r'[‡†‰‹›™šœª«¬®¯±²³µ¶·¸¹º»¼½¾¿]')

clean_unicode_count = 0
bijoy_count = 0
null_or_empty_count = 0
ascii_or_other_count = 0

sample_bijoy = []

for r in data:
    bn = r.get('instituteNameBn')
    if not bn or not bn.strip():
        null_or_empty_count += 1
        continue
    bn = bn.strip()
    has_bengali_unicode = bool(bengali_unicode_re.search(bn))
    has_bijoy_markers = bool(bijoy_markers_re.search(bn))
    
    if has_bijoy_markers:
        bijoy_count += 1
        if len(sample_bijoy) < 10:
            sample_bijoy.append((r.get('eiinNo'), r.get('instituteName'), bn))
    elif has_bengali_unicode:
        clean_unicode_count += 1
    else:
        # Non-unicode, but no high-ansi markers (could be pure ASCII like 'cvbcwU')
        # Check if it looks like Bijoy ASCII
        if any(w in bn.lower() for w in ['k‡jr', 'k¿jr', 'we`¨vjq', 'nvbx', 'gva¨wgK', 'D”P', '¯‹zj', 'cvb']):
            bijoy_count += 1
            if len(sample_bijoy) < 10:
                sample_bijoy.append((r.get('eiinNo'), r.get('instituteName'), bn))
        else:
            ascii_or_other_count += 1

print("\nBangla Name Quality Breakdown in Government Database:")
print(f"  Clean Unicode Bangla  : {clean_unicode_count:,} ({clean_unicode_count/len(data)*100:.1f}%)")
print(f"  Bijoy ANSI (Corrupted): {bijoy_count:,} ({bijoy_count/len(data)*100:.1f}%)")
print(f"  NULL or Empty         : {null_or_empty_count:,} ({null_or_empty_count/len(data)*100:.1f}%)")
print(f"  Other ASCII text      : {ascii_or_other_count:,} ({ascii_or_other_count/len(data)*100:.1f}%)")

print("\nSamples of Bijoy ANSI corrupted entries:")
for eiin, en, bn in sample_bijoy:
    print(f"  EIIN {eiin}: {en}")
    print(f"       Raw Bijoy: {bn}")
