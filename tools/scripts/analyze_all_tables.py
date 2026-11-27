import json
import re
from html.parser import HTMLParser

with open('all_posts.json', 'r', encoding='utf-8') as f:
    posts = json.load(f)

print(f"Total posts: {len(posts)}")

headers_freq = {}
posts_with_tables = 0
posts_without_tables = []

def clean_text(html_fragment):
    # remove tags
    text = re.sub(r'<[^>]+>', ' ', html_fragment)
    # decode entities
    text = text.replace('&nbsp;', ' ').replace('&amp;', '&').replace('&#39;', "'")
    return ' '.join(text.split())

for i, p in enumerate(posts):
    title = p.get('title', {}).get('$t', '')
    content = p.get('content', {}).get('$t', '')
    tables = re.findall(r'<table.*?>(.*?)</table>', content, re.S | re.I)
    if not tables:
        posts_without_tables.append((i, title))
        continue
    posts_with_tables += 1
    for t in tables:
        rows = re.findall(r'<tr.*?>(.*?)</tr>', t, re.S | re.I)
        if rows:
            # check first row
            cols = re.findall(r'<t[dh].*?>(.*?)</t[dh]>', rows[0], re.S | re.I)
            header = tuple(clean_text(c).upper() for c in cols if clean_text(c))
            if header:
                headers_freq[header] = headers_freq.get(header, 0) + 1

print(f"Posts with tables: {posts_with_tables}")
print(f"Posts without tables: {len(posts_without_tables)}")
print("\nMost common table header formats:")
for h, count in sorted(headers_freq.items(), key=lambda x: x[1], reverse=True)[:25]:
    print(f"  Count {count}: {h}")

print("\nSample posts without tables:")
for i, title in posts_without_tables[:10]:
    print(f"  [{i}] {title}")
