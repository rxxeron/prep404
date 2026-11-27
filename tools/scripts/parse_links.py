import re
from html.parser import HTMLParser

with open('page.html', 'r', encoding='utf-8') as f:
    html = f.read()

class LinkParser(HTMLParser):
    def __init__(self):
        super().__init__()
        self.links = []
        self.current_href = None
        self.current_text = []

    def handle_starttag(self, tag, attrs):
        if tag == 'a':
            attrs_dict = dict(attrs)
            self.current_href = attrs_dict.get('href')
            self.current_text = []

    def handle_endtag(self, tag):
        if tag == 'a' and self.current_href:
            text = ''.join(self.current_text).strip()
            self.links.append((text, self.current_href))
            self.current_href = None
            self.current_text = []

    def handle_data(self, data):
        if self.current_href is not None:
            self.current_text.append(data)

parser = LinkParser()
parser.feed(html)

print(f"Total links parsed: {len(parser.links)}")
for text, href in parser.links[:100]:
    if text:
        print(f"{text} -> {href}")
