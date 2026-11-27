import urllib.request
import json
import time

try:
    with open('all_posts.json', 'r', encoding='utf-8') as f:
        all_entries = json.load(f)
except Exception:
    all_entries = []

seen_ids = {e.get('id', {}).get('$t') for e in all_entries if e.get('id', {}).get('$t')}
print(f"Already have {len(all_entries)} entries ({len(seen_ids)} unique).")

total_results = 378
start_index = len(all_entries) + 1
max_results = 150

while start_index <= total_results:
    url = f"https://eiinbd.blogspot.com/feeds/posts/default?alt=json&start-index={start_index}&max-results={max_results}"
    print(f"Fetching {url}...")
    req = urllib.request.Request(url, headers={'User-Agent': 'Mozilla/5.0'})
    success = False
    for attempt in range(5):
        try:
            with urllib.request.urlopen(req, timeout=15) as resp:
                data = json.loads(resp.read().decode('utf-8'))
                entries = data.get('feed', {}).get('entry', [])
                total_results = int(data.get('feed', {}).get('openSearch$totalResults', {}).get('$t', total_results))
                if not entries:
                    print("No more entries returned.")
                    break
                for entry in entries:
                    eid = entry.get('id', {}).get('$t')
                    if eid not in seen_ids:
                        seen_ids.add(eid)
                        all_entries.append(entry)
                print(f"Fetched {len(entries)} entries. Total collected: {len(all_entries)} / {total_results}")
                start_index += len(entries)
                success = True
                break
        except Exception as e:
            print(f"Attempt {attempt + 1} failed: {e}. Retrying in 2 seconds...")
            time.sleep(2)
    if not success:
        print("Failed to fetch after 5 attempts. Stopping.")
        break
    time.sleep(0.5)

with open('all_posts.json', 'w', encoding='utf-8') as f:
    json.dump(all_entries, f, ensure_ascii=False, indent=2)

print(f"Final count: {len(all_entries)} entries saved in all_posts.json")
