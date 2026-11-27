import os
import shutil
import numpy as np
from PIL import Image
import scipy.ndimage as ndimage

# Input image
src_path = r'C:\Users\User\Downloads\656c7ceb-8fab-4ff8-9537-8bf9d0833227.jpg'
orig_im = Image.open(src_path).convert('RGB')
arr = np.array(orig_im, dtype=np.float32)
H, W, _ = arr.shape
print(f"Processing input image: {W} x {H}")

# Output directories
out_dir = r'D:\Prep404\mascot_exports'
dl_dir  = r'C:\Users\User\Downloads'
os.makedirs(out_dir, exist_ok=True)

# Colors
bg_sampled = np.median(arr[:100, :100], axis=(0, 1))
hex_bg = np.array([14.0, 20.0, 32.0], dtype=np.float32) # #0E1420 from prompt
print("Sampled background:", bg_sampled)

sx = W / 1200.0
sy = H / 896.0

# Difference map
diff = np.linalg.norm(arr - bg_sampled, axis=2)
mask18 = diff > 18.0
lbl, num_features = ndimage.label(mask18)
objs = ndimage.find_objects(lbl)

# Build masks
text_mask = np.zeros((H, W), dtype=bool)
phoenix_raw = np.zeros((H, W), dtype=bool)
swirls_raw = np.zeros((H, W), dtype=bool)

for i, sl in enumerate(objs):
    if sl is None: continue
    ys, xs = sl
    lbl_id = i + 1
    area = np.sum(lbl == lbl_id)
    
    x1, x2 = xs.start / sx, xs.stop / sx
    y1, y2 = ys.start / sy, ys.stop / sy
    
    # 1. Text elements to remove
    if (x1 >= 745 and y1 >= 260 and y2 <= 345) or \
       (x1 >= 600 and y1 >= 518 and y2 <= 565) or \
       (x1 >= 605 and y1 >= 340 and y2 <= 520 and (area > 500*sx*sy or x2 > 760)):
        text_mask[lbl == lbl_id] = True
        continue
        
    # 2. Everything else is visual foreground
    swirls_raw[lbl == lbl_id] = True
    
    # 3. Phoenix character elements
    if (x1 >= 540 and x2 <= 630 and y1 >= 230 and y2 <= 275) or \
       (x1 >= 650 and x2 <= 735 and y1 >= 230 and y2 <= 350):
        continue
    if (x1 <= 250 and y1 >= 410 and y2 <= 590):
        continue
    if (y1 >= 565 and x1 >= 560) or (y1 >= 615 and x1 >= 735) or (x1 <= 355 and y1 >= 630 and y2 >= 750 and area < 10000):
        continue
    if x2 > 605 and y1 >= 565:
        continue
    if 155 <= x1 and x2 <= 665 and 150 <= y1 and y2 <= 730:
        phoenix_raw[lbl == lbl_id] = True

# Close and fill holes for Phoenix character
structure = ndimage.generate_binary_structure(2, 2)
phoenix_closed = ndimage.binary_closing(phoenix_raw, structure=structure, iterations=int(round(4*sx)))
phoenix_filled = ndimage.binary_fill_holes(phoenix_closed)

# 1. ALPHA MASK FOR PHOENIX STANDALONE
dil_bound_p = ndimage.binary_dilation(phoenix_filled, iterations=int(round(2.5*sx)))
alpha_phoenix = np.zeros((H, W), dtype=np.float32)
alpha_phoenix[phoenix_filled] = 1.0
bound_zone_p = dil_bound_p & (~phoenix_filled)
alpha_phoenix[bound_zone_p] = np.clip((diff[bound_zone_p] - 6.0) / (18.0 - 6.0), 0.0, 1.0)

# 2. ALPHA MASK FOR PHOENIX + SWIRLS
alpha_with_swirls = np.zeros((H, W), dtype=np.float32)
alpha_with_swirls[phoenix_filled] = 1.0
dil_bound_s = ndimage.binary_dilation(swirls_raw, iterations=int(round(2.5*sx)))
bound_zone_s = dil_bound_s & (~phoenix_filled)
alpha_with_swirls[bound_zone_s] = np.clip((diff[bound_zone_s] - 6.0) / (18.0 - 6.0), 0.0, 1.0)

# Function to save RGBA png and RGB jpg
def export_assets(alpha_map, name_prefix):
    # RGBA image
    rgba_arr = np.zeros((H, W, 4), dtype=np.uint8)
    # RGB color
    rgba_arr[..., :3] = np.clip(arr, 0, 255).astype(np.uint8)
    rgba_arr[..., 3] = (alpha_map * 255.0).astype(np.uint8)
    
    img_rgba = Image.fromarray(rgba_arr, 'RGBA')
    
    # JPG on solid #0E1420 background
    jpg_arr = np.zeros((H, W, 3), dtype=np.float32)
    # Background fill
    for c in range(3):
        jpg_arr[..., c] = hex_bg[c] * (1.0 - alpha_map) + arr[..., c] * alpha_map
    img_jpg = Image.fromarray(np.clip(jpg_arr, 0, 255).astype(np.uint8), 'RGB')
    
    # Save native resolution full-canvas
    full_png_path = os.path.join(out_dir, f"{name_prefix}.png")
    full_jpg_path = os.path.join(out_dir, f"{name_prefix}.jpg")
    img_rgba.save(full_png_path, "PNG", optimize=True)
    img_jpg.save(full_jpg_path, "JPEG", quality=98)
    print(f"Saved: {full_png_path} ({img_rgba.size})")
    print(f"Saved: {full_jpg_path} ({img_jpg.size})")
    
    # Save 1200x896 version
    rgba_1200 = img_rgba.resize((1200, 896), Image.Resampling.LANCZOS)
    jpg_1200  = img_jpg.resize((1200, 896), Image.Resampling.LANCZOS)
    p_1200 = os.path.join(out_dir, f"{name_prefix}_1200x896.png")
    j_1200 = os.path.join(out_dir, f"{name_prefix}_1200x896.jpg")
    rgba_1200.save(p_1200, "PNG", optimize=True)
    jpg_1200.save(j_1200, "JPEG", quality=98)
    print(f"Saved: {p_1200} (1200x896)")
    
    # Tight crop with padding
    pts_y, pts_x = np.where(alpha_map > 0.05)
    pad = int(round(30 * sx))
    min_x = max(0, pts_x.min() - pad)
    max_x = min(W, pts_x.max() + pad)
    min_y = max(0, pts_y.min() - pad)
    max_y = min(H, pts_y.max() + pad)
    
    crop_rgba = img_rgba.crop((min_x, min_y, max_x, max_y))
    crop_jpg  = img_jpg.crop((min_x, min_y, max_x, max_y))
    
    crop_png_path = os.path.join(out_dir, f"{name_prefix}_tight.png")
    crop_jpg_path = os.path.join(out_dir, f"{name_prefix}_tight.jpg")
    crop_rgba.save(crop_png_path, "PNG", optimize=True)
    crop_jpg.save(crop_jpg_path, "JPEG", quality=98)
    print(f"Saved: {crop_png_path} ({crop_rgba.size})")
    print(f"Saved: {crop_jpg_path} ({crop_jpg.size})")
    
    # Copy main files to Downloads directory
    shutil.copy2(full_png_path, os.path.join(dl_dir, f"{name_prefix}.png"))
    shutil.copy2(full_jpg_path, os.path.join(dl_dir, f"{name_prefix}.jpg"))
    shutil.copy2(crop_png_path, os.path.join(dl_dir, f"{name_prefix}_tight.png"))
    shutil.copy2(crop_jpg_path, os.path.join(dl_dir, f"{name_prefix}_tight.jpg"))

print("\n--- Exporting Standalone Mascot (No Swirls, No Text) ---")
export_assets(alpha_phoenix, "mascot_standalone")

print("\n--- Exporting Mascot + Stardust Swirls (No Text) ---")
export_assets(alpha_with_swirls, "mascot_with_swirls")

print("\nAll assets successfully generated and exported!")
