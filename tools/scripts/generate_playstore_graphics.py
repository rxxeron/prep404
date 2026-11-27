import os
import math
from PIL import Image, ImageDraw, ImageFont

ASSET_DIR = "playstore_assets"
os.makedirs(os.path.join(ASSET_DIR, "screenshots"), exist_ok=True)

# -------------------------------------------------------------
# 1. GENERATE APP ICON (512 x 512 px)
# -------------------------------------------------------------
def generate_app_icon():
    w, h = 512, 512
    img = Image.new("RGBA", (w, h), (15, 23, 42, 255)) # Dark slate background #0F172A
    draw = ImageDraw.Draw(img)

    # Background gradient
    c1 = (37, 99, 235)   # #2563EB Sapphire Blue
    c2 = (139, 92, 246)  # #8B5CF6 Socratic Violet
    
    # Draw rounded squircle / card inside icon (inset by 48px)
    pad = 40
    bw = w - 2 * pad
    bh = h - 2 * pad
    
    # Gradient badge
    badge = Image.new("RGBA", (bw, bh), (0, 0, 0, 0))
    bdraw = ImageDraw.Draw(badge)
    for y in range(bh):
        ratio = y / bh
        r = int(c1[0] * (1 - ratio) + c2[0] * ratio)
        g = int(c1[1] * (1 - ratio) + c2[1] * ratio)
        b = int(c1[2] * (1 - ratio) + c2[2] * ratio)
        bdraw.line([(0, y), (bw, y)], fill=(r, g, b, 255))
        
    # Mask rounded rectangle
    mask = Image.new("L", (bw, bh), 0)
    m舖draw = ImageDraw.Draw(mask)
    m舖draw.rounded_rectangle([(0, 0), (bw, bh)], radius=96, fill=255)
    badge.putalpha(mask)

    img.paste(badge, (pad, pad), badge)
    
    # Draw typography
    try:
        font_prep = ImageFont.truetype(r"C:\Windows\Fonts\segoeuib.ttf", 46)
        font_404 = ImageFont.truetype(r"C:\Windows\Fonts\segoeuib.ttf", 152)
    except:
        font_prep = ImageFont.load_default()
        font_404 = ImageFont.load_default()

    draw = ImageDraw.Draw(img)
    
    # "PREP" text
    prep_text = "PREP"
    bbox_p = draw.textbbox((0, 0), prep_text, font=font_prep)
    pw = bbox_p[2] - bbox_p[0]
    draw.text(((w - pw) / 2, 120), prep_text, fill=(224, 231, 255, 240), font=font_prep)

    # "404" text
    text_404 = "404"
    bbox = draw.textbbox((0, 0), text_404, font=font_404)
    tw = bbox[2] - bbox[0]
    th = bbox[3] - bbox[1]
    
    # Draw text with subtle shadow
    draw.text(((w - tw) / 2 + 2, 185 + 4), text_404, fill=(15, 23, 42, 100), font=font_404)
    draw.text(((w - tw) / 2, 185), text_404, fill=(255, 255, 255, 255), font=font_404)

    # Convert to RGB (Google Play requirement for store icon: PNG 32-bit or 24-bit no transparency preferred)
    out_path = os.path.join(ASSET_DIR, "app_icon_512.png")
    img.convert("RGB").save(out_path, "PNG", optimize=True)
    print(f"Generated App Icon: {out_path} ({img.size})")

# -------------------------------------------------------------
# 2. GENERATE FEATURE GRAPHIC (1024 x 500 px)
# -------------------------------------------------------------
def generate_feature_graphic():
    w, h = 1024, 500
    img = Image.new("RGB", (w, h), (15, 23, 42)) # #0F172A
    draw = ImageDraw.Draw(img)

    # Background horizontal/diagonal gradient
    c1 = (15, 23, 42)    # Dark Slate
    c2 = (30, 58, 138)   # Deep Blue
    c3 = (88, 28, 135)   # Deep Violet
    
    for x in range(w):
        rx = x / w
        r = int(c1[0] * (1 - rx) + (c2[0] * 0.6 + c3[0] * 0.4) * rx)
        g = int(c1[1] * (1 - rx) + (c2[1] * 0.6 + c3[1] * 0.4) * rx)
        b = int(c1[2] * (1 - rx) + (c2[2] * 0.6 + c3[2] * 0.4) * rx)
        draw.line([(x, 0), (x, h)], fill=(r, g, b))

    # Add radiant circles for modern glow
    glow = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    gdraw = ImageDraw.Draw(glow)
    gdraw.ellipse([(650, -50), (1050, 350)], fill=(37, 99, 235, 45))
    gdraw.ellipse([(750, 150), (1150, 550)], fill=(139, 92, 246, 50))
    img.paste(glow.convert("RGB"), (0, 0), glow)

    # Add 404 App Badge on the right
    badge_size = 280
    badge = Image.new("RGBA", (badge_size, badge_size), (0, 0, 0, 0))
    bdraw = ImageDraw.Draw(badge)
    
    # Badge gradient
    for y in range(badge_size):
        r = int(37 * (1 - y/badge_size) + 139 * (y/badge_size))
        g = int(99 * (1 - y/badge_size) + 92 * (y/badge_size))
        b = int(235 * (1 - y/badge_size) + 246 * (y/badge_size))
        bdraw.line([(0, y), (badge_size, y)], fill=(r, g, b, 255))
        
    bmask = Image.new("L", (badge_size, badge_size), 0)
    ImageDraw.Draw(bmask).rounded_rectangle([(0, 0), (badge_size, badge_size)], radius=56, fill=255)
    badge.putalpha(bmask)
    
    try:
        font_badge_p = ImageFont.truetype(r"C:\Windows\Fonts\segoeuib.ttf", 32)
        font_badge_404 = ImageFont.truetype(r"C:\Windows\Fonts\segoeuib.ttf", 100)
    except:
        font_badge_p = ImageFont.load_default()
        font_badge_404 = ImageFont.load_default()
        
    bdraw.text((badge_size/2 - 40, 48), "PREP", fill=(224, 231, 255, 230), font=font_badge_p)
    bbox_b = bdraw.textbbox((0, 0), "404", font=font_badge_404)
    btw = bbox_b[2] - bbox_b[0]
    bdraw.text(((badge_size - btw)/2, 90), "404", fill=(255, 255, 255, 255), font=font_badge_404)

    img.paste(badge, (680, 110), badge)

    # Left text typography
    draw = ImageDraw.Draw(img)
    try:
        font_title = ImageFont.truetype(r"C:\Windows\Fonts\segoeuib.ttf", 64)
        font_subtitle = ImageFont.truetype(r"C:\Windows\Fonts\segoeui.ttf", 26)
        font_features = ImageFont.truetype(r"C:\Windows\Fonts\seguisb.ttf", 20)
        font_tag = ImageFont.truetype(r"C:\Windows\Fonts\segoeuib.ttf", 16)
    except:
        font_title = font_subtitle = font_features = font_tag = ImageFont.load_default()

    # Brand Title
    draw.text((70, 85), "PREP404", fill=(255, 255, 255), font=font_title)
    
    # Subtitle
    draw.text((72, 165), "Next-Gen Admission Preparation Platform", fill=(191, 219, 254), font=font_subtitle)
    draw.text((72, 205), "Private University Admission in Bangladesh", fill=(148, 163, 184), font=font_subtitle)

    # Feature checklist pills
    features = [
        "Daily Model Tests & OMR Scoring",
        "Socratic AI Concept Explanations",
        "1v1 Real-Time PvP Exam Battles",
        "NSU • BRACU • AIUB • IUB • AUST • UIU"
    ]
    
    fy = 270
    for feat in features:
        # small bullet dot
        draw.rounded_rectangle([(72, fy + 6), (82, fy + 16)], radius=3, fill=(59, 130, 246))
        draw.text((95, fy), feat, fill=(241, 245, 249), font=font_features)
        fy += 40

    out_path = os.path.join(ASSET_DIR, "feature_graphic_1024x500.png")
    img.save(out_path, "PNG", optimize=True)
    print(f"Generated Feature Graphic: {out_path} ({img.size})")

# -------------------------------------------------------------
# 3. PREPARE PHONE SCREENSHOTS (1080 x 2400 px)
# -------------------------------------------------------------
def prepare_screenshots():
    screenshot_sources = [
        ("theme_07_dashboard_home_white.png", "01_Dashboard_Home.png"),
        ("theme_18_socratic_ai_white.png", "02_Socratic_AI_Tutor.png"),
        ("theme_22_omr_white.png", "03_Live_Model_Test_OMR.png"),
        ("theme_11_tab3_battle_white.png", "04_PvP_Battle_Arena.png"),
        ("theme_27_marksheet_white.png", "05_Marksheet_Analytics.png"),
        ("theme_03_auth_light.png", "06_Authentication_Screen.png"),
    ]

    target_w, target_h = 1080, 2400

    for src_name, out_name in screenshot_sources:
        if not os.path.exists(src_name):
            print(f"Warning: {src_name} not found, skipping.")
            continue
        
        im = Image.open(src_name).convert("RGB")
        resized = im.resize((target_w, target_h), Image.Resampling.LANCZOS)
        
        out_path = os.path.join(ASSET_DIR, "screenshots", out_name)
        resized.save(out_path, "PNG", optimize=True)
        print(f"Prepared Screenshot: {out_path} ({resized.size})")

if __name__ == "__main__":
    generate_app_icon()
    generate_feature_graphic()
    prepare_screenshots()
