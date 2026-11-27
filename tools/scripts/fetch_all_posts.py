import urllib.request
import json
import time

all_entries = []
start_index = 1
max_results = 150

while True:
    url = f"https://eiinbd.blogspot.com/feeds/posts/default?alt=json&start-index={start_index}&max-results={max_results}"
    print(f"Fetching {url}...")
    req = urllib.request.Request(url, headers={'User-Agent': 'Mozilla/5.0'})
    try:
        with urllib.request.urlopen(req) as resp:
            data = json.loads(resp.read().decode('utf-8'))
            entries = data.get('feed', {}).get('entry', [])
            total_results = int(data.get('feed', {}).get('openSearch$totalResults', {}).get('$t', 0))
            if not entries:
                break
            all_entries.extend(entries)
            print(f"Fetched {len(entries)} entries, total so far: {len(all_entries)} / {total_results}")
            start_index += len(entries)
            if len(all_entries) >= total_results:
                break
            time.sleep(0.5)
    except Exception as e:
        print("Error fetching feed:", e)
        break

with open('all_posts.json', 'w', encoding='utf-8') as f:
    json.dump(all_entries, f, ensure_ascii=False, indent=2)

print(f"Done! Saved {len(all_entries)} entries to all_posts.json")
