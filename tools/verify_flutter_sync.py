import os
import hashlib

dir_d = r'D:\Prep404'
dir_e = r'E:\01_Development_Projects\Prep404'

targets = [
    'lib',
    'test',
    'assets',
    'android/app/src',
    'web',
    'pubspec.yaml',
    'pubspec.lock',
    'analysis_options.yaml',
]

def hash_file(path):
    h = hashlib.sha256()
    with open(path, 'rb') as f:
        while chunk := f.read(65536):
            h.update(chunk)
    return h.hexdigest()

print('=== FLUTTER APP DUAL-DRIVE SYNC VERIFICATION ===')

for target in targets:
    pd = os.path.join(dir_d, target)
    pe = os.path.join(dir_e, target)

    if os.path.isfile(pd):
        hd = hash_file(pd)
        he = hash_file(pe) if os.path.exists(pe) else None
        match = (hd == he)
        result = "MATCH (100% Synced)" if match else "MISMATCH"
        print(f"[FILE] {target:24s} | {result}")
    else:
        files_d = {}
        for r, _, fls in os.walk(pd, followlinks=False):
            for f in fls:
                fp = os.path.join(r, f)
                files_d[os.path.relpath(fp, pd)] = fp

        files_e = {}
        for r, _, fls in os.walk(pe, followlinks=False):
            for f in fls:
                fp = os.path.join(r, f)
                files_e[os.path.relpath(fp, pe)] = fp

        only_d = set(files_d.keys()) - set(files_e.keys())
        only_e = set(files_e.keys()) - set(files_d.keys())
        common = set(files_d.keys()) & set(files_e.keys())

        diffs = []
        for rel in common:
            if hash_file(files_d[rel]) != hash_file(files_e[rel]):
                diffs.append(rel)

        is_synced = len(only_d) == 0 and len(only_e) == 0 and len(diffs) == 0
        result = "MATCH (100% Synced)" if is_synced else "MISMATCH"
        print(f"[DIR]  {target:24s} | Files: {len(common):3d} | D-only: {len(only_d)} | E-only: {len(only_e)} | Diffs: {len(diffs)} | -> {result}")
