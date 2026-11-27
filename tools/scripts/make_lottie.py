import json
import base64
import os
from PIL import Image

tight_png_path = r'D:\Prep404\mascot_exports\mascot_standalone_tight.png'
im = Image.open(tight_png_path)
w_orig, h_orig = im.size

# Resize slightly for optimal Lottie asset size (e.g. max 600px width for fast web/mobile rendering)
scale_lottie = 500.0 / float(max(w_orig, h_orig))
w_lottie = int(w_orig * scale_lottie)
h_lottie = int(h_orig * scale_lottie)
im_resized = im.resize((w_lottie, h_lottie), Image.Resampling.LANCZOS)

import io
buf = io.BytesIO()
im_resized.save(buf, format="PNG", optimize=True)
b64_data = base64.b64encode(buf.getvalue()).decode('utf-8')
data_uri = f"data:image/png;base64,{b64_data}"

fps = 30
duration_frames = 120 # 4 second loop

# Lottie Structure
lottie_anim = {
    "v": "5.7.4",
    "fr": fps,
    "ip": 0,
    "op": duration_frames,
    "w": 800,
    "h": 800,
    "nm": "Prep404 Mascot Pathfinder Promotion",
    "ddd": 0,
    "assets": [
        {
            "id": "mascot_img",
            "w": w_lottie,
            "h": h_lottie,
            "u": "",
            "p": data_uri,
            "e": 1
        }
    ],
    "layers": [
        # Compass Glow Pulse Layer (Shape circle behind compass hand)
        {
            "ddd": 0,
            "ind": 1,
            "ty": 4, # shape layer
            "nm": "Compass Energy Aura",
            "sr": 1,
            "ks": {
                "o": {
                    "a": 1,
                    "k": [
                        {"t": 0, "s": [40]},
                        {"t": 30, "s": [90]},
                        {"t": 60, "s": [40]},
                        {"t": 90, "s": [90]},
                        {"t": 120, "s": [40]}
                    ]
                },
                "r": {"a": 0, "k": 0},
                "p": {
                    "a": 1,
                    "k": [
                        {"t": 0, "s": [460, 480, 0]},
                        {"t": 60, "s": [460, 465, 0]},
                        {"t": 120, "s": [460, 480, 0]}
                    ]
                },
                "a": {"a": 0, "k": [0, 0, 0]},
                "s": {
                    "a": 1,
                    "k": [
                        {"t": 0, "s": [80, 80, 100]},
                        {"t": 30, "s": [130, 130, 100]},
                        {"t": 60, "s": [80, 80, 100]},
                        {"t": 90, "s": [130, 130, 100]},
                        {"t": 120, "s": [80, 80, 100]}
                    ]
                }
            },
            "ao": 0,
            "shapes": [
                {
                    "ty": "gr",
                    "it": [
                        {
                            "ty": "el",
                            "nm": "Circle",
                            "p": {"a": 0, "k": [0, 0]},
                            "s": {"a": 0, "k": [120, 120]}
                        },
                        {
                            "ty": "fl",
                            "nm": "Cyan Glow",
                            "c": {"a": 0, "k": [0.0, 0.82, 0.83, 1]},
                            "o": {"a": 0, "k": 60}
                        },
                        {
                            "ty": "tr",
                            "p": {"a": 0, "k": [0, 0]},
                            "a": {"a": 0, "k": [0, 0]},
                            "s": {"a": 0, "k": [100, 100]},
                            "r": {"a": 0, "k": 0},
                            "o": {"a": 0, "k": 100}
                        }
                    ]
                }
            ],
            "ip": 0,
            "op": duration_frames,
            "st": 0,
            "bm": 0
        },
        # Mascot Image Layer with Floating Keyframes
        {
            "ddd": 0,
            "ind": 2,
            "ty": 2, # image layer
            "nm": "Pathfinder Phoenix Mascot",
            "refId": "mascot_img",
            "sr": 1,
            "ks": {
                "o": {"a": 0, "k": 100},
                "r": {
                    "a": 1,
                    "k": [
                        {"t": 0, "s": [-1.5]},
                        {"t": 60, "s": [1.5]},
                        {"t": 120, "s": [-1.5]}
                    ]
                },
                "p": {
                    "a": 1,
                    "k": [
                        {"t": 0, "s": [400, 420, 0]},
                        {"t": 60, "s": [400, 395, 0]},
                        {"t": 120, "s": [400, 420, 0]}
                    ]
                },
                "a": {"a": 0, "k": [w_lottie / 2.0, h_lottie / 2.0, 0]},
                "s": {
                    "a": 1,
                    "k": [
                        {"t": 0, "s": [100, 100, 100]},
                        {"t": 60, "s": [102, 98, 100]},
                        {"t": 120, "s": [100, 100, 100]}
                    ]
                }
            },
            "ao": 0,
            "ip": 0,
            "op": duration_frames,
            "st": 0,
            "bm": 0
        }
    ]
}

out_lottie = r'D:\Prep404\mascot_exports\mascot_promo_lottie.json'
with open(out_lottie, 'w', encoding='utf-8') as f:
    json.dump(lottie_anim, f)

print(f"Lottie JSON created: {out_lottie} ({os.path.getsize(out_lottie)} bytes)")

# Copy to downloads
import shutil
shutil.copy2(out_lottie, r'C:\Users\User\Downloads\mascot_promo_lottie.json')
