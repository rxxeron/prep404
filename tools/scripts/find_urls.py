import urllib.request
import ssl
import re

ctx = ssl.create_default_context()
ctx.check_hostname = False
ctx.verify_mode = ssl.CERT_NONE

req = urllib.request.Request('https://institute-search.ieims.banbeis.gov.bd/assets/index-DhSzCpDX.js', headers={'User-Agent': 'Mozilla/5.0'})
with urllib.request.urlopen(req, timeout=15, context=ctx) as resp:
    js = resp.read().decode('utf-8', errors='ignore')

# Find occurrences of url:
urls = re.findall(r'url:\s*[`\'"]([^`\'"]+)[`\'"]', js)
print("Found URLs in JS:")
for u in set(urls):
    print(" ", u)
