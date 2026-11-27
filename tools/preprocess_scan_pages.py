import os
import sys
import glob
from PIL import Image

def process_book_folder(category, subfolder, start_idx=None, end_idx=None, rotate_angle=90):
    src_dir = os.path.join(r"F:\BookScans\BookScans", category, subfolder)
    out_dir = os.path.join(r"F:\01_Development_Projects\Prep404\scratch\prepared_scans", category, subfolder)
    os.makedirs(out_dir, exist_ok=True)

    if not os.path.exists(src_dir):
        print(f"Directory not found: {src_dir}")
        return []

    # Get all image files sorted
    files = [f for f in os.listdir(src_dir) if f.lower().endswith(('.jpg', '.jpeg', '.png', '.webp'))]
    files.sort()

    if not files:
        print(f"No scan images found in {src_dir}")
        return []

    # Filter by slice if given
    start = int(start_idx) if start_idx is not None else 0
    end = int(end_idx) if end_idx is not None else len(files)

    target_files = files[start:end]
    print(f"Processing {category}/{subfolder} ({len(target_files)} files: {target_files[0]} to {target_files[-1]})...")

    results = []
    for filename in target_files:
        src_path = os.path.join(src_dir, filename)
        base_name = os.path.splitext(filename)[0]

        try:
            im = Image.open(src_path)
            if rotate_angle:
                im = im.rotate(rotate_angle, expand=True)

            w, h = im.size
            if w > h:
                mid = w // 2
                left_im = im.crop((0, 0, mid, h))
                right_im = im.crop((mid, 0, w, h))

                left_path = os.path.join(out_dir, f"{base_name}_left.jpg")
                right_path = os.path.join(out_dir, f"{base_name}_right.jpg")

                left_im.save(left_path, quality=90)
                right_im.save(right_path, quality=90)
                results.append({"file": filename, "left": left_path, "right": right_path})
                print(f"Split {filename} -> left {left_im.size}, right {right_im.size}")
            else:
                single_path = os.path.join(out_dir, f"{base_name}_single.jpg")
                im.save(single_path, quality=90)
                results.append({"file": filename, "single": single_path})
                print(f"Saved {filename} single {im.size}")
        except Exception as e:
            print(f"Error processing {filename}: {e}")

    return results

if __name__ == "__main__":
    cat = sys.argv[1] if len(sys.argv) > 1 else "VersityAunit"
    sub = sys.argv[2] if len(sys.argv) > 2 else "Highermath1stPaper"
    start_idx = int(sys.argv[3]) if len(sys.argv) > 3 else 0
    end_idx = int(sys.argv[4]) if len(sys.argv) > 4 else 5
    rot = int(sys.argv[5]) if len(sys.argv) > 5 else 90
    process_book_folder(cat, sub, start_idx, end_idx, rot)
