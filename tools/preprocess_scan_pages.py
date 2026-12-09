import os
import sys
from collections import Counter
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from scan_orientation import OrientationResult, apply_orientation, detect_orientation  # noqa: E402

# Pages whose 0/180 cue is weaker than this fall back to the book-level majority
# orientation (all pages of one book are normally photographed the same way).
LOW_FLIP_CONFIDENCE = 0.1


def _decide_orientations(paths, rotate_angle):
    """Return {path: OrientationResult}. ``rotate_angle`` 'auto' => detect per page
    with a book-level majority fallback for low-confidence pages; an int => fixed
    CCW rotation (legacy behaviour, e.g. 90)."""
    decisions = {}
    if rotate_angle != "auto":
        fixed = int(rotate_angle) % 360
        for p in paths:
            decisions[p] = OrientationResult(coarse_angle=fixed - fixed % 90, skew_angle=0.0,
                                             total_angle=float(fixed), coarse_confidence=1.0,
                                             flip_confidence=1.0, scores={"mode": "fixed"})
        return decisions

    for p in paths:
        with Image.open(p) as im:
            im.draft("L", (1600, 1600))
            decisions[p] = detect_orientation(im.convert("L"))

    votes = Counter(r.coarse_angle for r in decisions.values() if r.flip_confidence >= LOW_FLIP_CONFIDENCE)
    if votes:
        majority = votes.most_common(1)[0][0]
        for p, r in decisions.items():
            # Only override the 0/180 part; keep the page's own axis (0/90) decision and skew.
            if r.flip_confidence < LOW_FLIP_CONFIDENCE and (r.coarse_angle - majority) % 180 == 0:
                r.scores["book_majority_override"] = r.coarse_angle != majority
                r.coarse_angle = majority
                r.total_angle = round(majority + r.skew_angle, 2)
    return decisions


def process_book_folder(category, subfolder, start_idx=None, end_idx=None, rotate_angle="auto"):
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

    src_paths = [os.path.join(src_dir, f) for f in target_files]
    decisions = _decide_orientations(src_paths, rotate_angle)

    results = []
    for filename, src_path in zip(target_files, src_paths):
        base_name = os.path.splitext(filename)[0]

        try:
            im = Image.open(src_path)
            orient = decisions[src_path]
            if rotate_angle == "auto":
                im = apply_orientation(im, orient)
            elif orient.total_angle:
                im = im.rotate(orient.total_angle, expand=True)
            orientation_info = orient.to_dict()

            w, h = im.size
            if w > h:
                mid = w // 2
                left_im = im.crop((0, 0, mid, h))
                right_im = im.crop((mid, 0, w, h))

                left_path = os.path.join(out_dir, f"{base_name}_left.jpg")
                right_path = os.path.join(out_dir, f"{base_name}_right.jpg")

                left_im.save(left_path, quality=90)
                right_im.save(right_path, quality=90)
                results.append({"file": filename, "left": left_path, "right": right_path,
                                "orientation": orientation_info})
                print(f"Split {filename} (rot {orient.total_angle}) -> left {left_im.size}, right {right_im.size}")
            else:
                single_path = os.path.join(out_dir, f"{base_name}_single.jpg")
                im.save(single_path, quality=90)
                results.append({"file": filename, "single": single_path, "orientation": orientation_info})
                print(f"Saved {filename} (rot {orient.total_angle}) single {im.size}")
        except Exception as e:
            print(f"Error processing {filename}: {e}")

    return results

if __name__ == "__main__":
    cat = sys.argv[1] if len(sys.argv) > 1 else "VersityAunit"
    sub = sys.argv[2] if len(sys.argv) > 2 else "Highermath1stPaper"
    start_idx = int(sys.argv[3]) if len(sys.argv) > 3 else 0
    end_idx = int(sys.argv[4]) if len(sys.argv) > 4 else 5
    # 5th arg: "auto" (default; projection-profile auto-rotation + deskew) or a fixed CCW angle like 90
    rot = sys.argv[5] if len(sys.argv) > 5 else "auto"
    if rot != "auto":
        rot = int(rot)
    process_book_folder(cat, sub, start_idx, end_idx, rot)
