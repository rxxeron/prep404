import os

keywords = ['আপনার নির্বাচিত', 'মিডিয়াম ও প্রতিষ্ঠান', 'অনুশীলন ও প্রস্তুতি', 'প্রশ্নব্যাংক', 'স্বাগতম', 'Sara']
for root, dirs, files in os.walk('.'):
    if any(p in root for p in ['node_modules', '.git', 'build', '.dart_tool', '.gradle']):
        continue
    for file in files:
        path = os.path.join(root, file)
        try:
            with open(path, 'r', encoding='utf-8', errors='ignore') as f:
                content = f.read()
                for kw in keywords:
                    if kw in content:
                        print(f'Found "{kw}" in {path}')
                        break
        except Exception:
            pass
print("Done searching.")
