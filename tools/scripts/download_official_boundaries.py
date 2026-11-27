import urllib.request
import ssl
import json
import sys

if sys.stdout.encoding.lower() != 'utf-8':
    try: sys.stdout.reconfigure(encoding='utf-8')
    except Exception: pass

ctx = ssl.create_default_context()
ctx.check_hostname = False
ctx.verify_mode = ssl.CERT_NONE

for ep in ['division', 'district', 'thana']:
    url = f'https://apigw.ieims.banbeis.gov.bd/eatl-config-service/api/v1/{ep}/all'
    req = urllib.request.Request(url, headers={'User-Agent': 'Mozilla/5.0'})
    with urllib.request.urlopen(req, timeout=15, context=ctx) as resp:
        raw = json.loads(resp.read().decode('utf-8')).get('data', [])
        # Filter out NONE
        clean = [
            item for item in raw 
            if item.get(f'{ep}Name') != 'NONE' 
            and item.get(f'{ep}NameBn') != 'কোনোটিই নয়'
        ]
        filename = f'official_govt_{ep}s.json'
        with open(filename, 'w', encoding='utf-8') as f:
            json.dump(clean, f, ensure_ascii=False, indent=2)
        print(f"Saved {len(clean)} valid records to {filename}")
