import re
from urllib.parse import unquote

with open('page.html', 'r', encoding='utf-8') as f:
    page_html = f.read()

# The page has a numbered list in the post body
post_body_m = re.search(r'class=[\"\']post-body[\"\'][^>]*>(.*?)<div style=[\"\']clear: both;[\"\']', page_html, re.S)
content = post_body_m.group(1) if post_body_m else page_html

links = re.findall(r'<a\s+[^>]*href=[\"\']([^\"\']+)[\"\'][^>]*>(.*?)</a>', content, re.I | re.S)
districts = []
for href, text in links:
    clean_text = re.sub(r'<[^>]+>', '', text).strip()
    # Check if numbered like "1. BAGERHAT"
    m = re.match(r'^(\d+)\.\s*(.*)', clean_text)
    if m:
        num = int(m.group(1))
        name = m.group(2).strip()
        label = href.split('/label/')[-1] if '/label/' in href else ''
        districts.append((num, name, unquote(label), href))

print(f"Total numbered districts found on page: {len(districts)}")
for num, name, label, href in districts:
    print(f"{num:2d}. {name:20s} (Label: {label})")
