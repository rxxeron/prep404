import json

with open('all_posts.json', 'r', encoding='utf-8') as f:
    posts = json.load(f)

from build_full_list import get_post_district

for idx, p in enumerate(posts):
    title = p.get('title', {}).get('$t', '')
    cats = [c.get('term') for c in p.get('category', [])]
    d = get_post_district(title, cats)
    if d == 'UNKNOWN':
        content = p.get('content', {}).get('$t', '')
        if '<table' in content:
            print(f"[{idx}] Title: {title} | Cats: {cats}")
