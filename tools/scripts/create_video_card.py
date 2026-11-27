import os
import math
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter

def create_video_title_card_16x9():
    W, H = 1920, 1080
    
    # 1. Base Gradient Canvas (Deep Cosmic Slate/Navy)
    # Create smooth vertical + radial gradient
    y_coords = np.linspace(0, 1, H)[:, None]
    x_coords = np.linspace(0, 1, W)[None, :]
    
    # Base dark gradient: Top deep indigo-slate (13, 20, 36) to bottom midnight navy (7, 10, 19)
    r = (13 * (1 - y_coords) + 7 * y_coords).repeat(W, axis=1)
    g = (20 * (1 - y_coords) + 10 * y_coords).repeat(W, axis=1)
    b = (36 * (1 - y_coords) + 20 * y_coords).repeat(W, axis=1)
    
    bg_arr = np.dstack([r, g, b]).astype(np.uint8)
    base_img = Image.fromarray(bg_arr, 'RGB')
    
    # 2. Add Ambient Glow Pools (Golden warmth around mascot on right, cool cyan on left)
    glow_layer = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    glow_draw = ImageDraw.Draw(glow_layer)
    
    # Right gold glow (mascot pedestal glow)
    # x=1420, y=560
    glow_draw.ellipse([1420 - 450, 560 - 450, 1420 + 450, 560 + 450], fill=(253, 184, 39, 45))
    glow_draw.ellipse([1420 - 280, 560 - 280, 1420 + 280, 560 + 280], fill=(255, 140, 0, 55))
    glow_draw.ellipse([1420 - 150, 560 - 150, 1420 + 150, 560 + 150], fill=(255, 200, 50, 75))
    
    # Left cyan accent glow (subtle tech aura behind typography)
    # x=450, y=480
    glow_draw.ellipse([450 - 420, 480 - 320, 450 + 420, 480 + 320], fill=(0, 210, 211, 28))
    glow_draw.ellipse([450 - 200, 480 - 180, 450 + 200, 480 + 180], fill=(0, 180, 216, 40))
    
    # Blur the glows for smooth volumetric feel
    glow_layer = glow_layer.filter(ImageFilter.GaussianBlur(120))
    base_img = Image.alpha_composite(base_img.convert('RGBA'), glow_layer)
    
    # 3. Micro Star Dust / Subtle Grid Particles
    np.random.seed(404)
    dust_layer = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    dust_draw = ImageDraw.Draw(dust_layer)
    for _ in range(85):
        sx = np.random.randint(40, W - 40)
        sy = np.random.randint(40, H - 40)
        sr = np.random.uniform(1.2, 2.8)
        alpha = np.random.randint(60, 210)
        col = (255, 240, 200, alpha) if np.random.rand() > 0.5 else (180, 230, 255, alpha)
        dust_draw.ellipse([sx - sr, sy - sr, sx + sr, sy + sr], fill=col)
    
    # Add a couple of glowing diamond sparks
    for _ in range(12):
        sx = np.random.randint(100, W - 100)
        sy = np.random.randint(100, H - 100)
        s_len = np.random.randint(5, 10)
        dust_draw.line([(sx - s_len, sy), (sx + s_len, sy)], fill=(255, 255, 255, 140), width=1)
        dust_draw.line([(sx, sy - s_len), (sx, sy + s_len)], fill=(255, 255, 255, 140), width=1)
        dust_draw.ellipse([sx - 1.5, sy - 1.5, sx + 1.5, sy + 1.5], fill=(255, 255, 255, 220))
        
    dust_layer = dust_layer.filter(ImageFilter.GaussianBlur(0.8))
    base_img = Image.alpha_composite(base_img, dust_layer)
    
    # 4. Cinematic HUD Corner Frame Accents
    hud_layer = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    hud_draw = ImageDraw.Draw(hud_layer)
    bracket_len = 50
    bracket_col = (100, 130, 175, 130)
    pad = 48
    
    # Top-Left
    hud_draw.line([(pad, pad), (pad + bracket_len, pad)], fill=bracket_col, width=2)
    hud_draw.line([(pad, pad), (pad, pad + bracket_len)], fill=bracket_col, width=2)
    # Top-Right
    hud_draw.line([(W - pad - bracket_len, pad), (W - pad, pad)], fill=bracket_col, width=2)
    hud_draw.line([(W - pad, pad), (W - pad, pad + bracket_len)], fill=bracket_col, width=2)
    # Bottom-Left
    hud_draw.line([(pad, H - pad), (pad + bracket_len, H - pad)], fill=bracket_col, width=2)
    hud_draw.line([(pad, H - pad - bracket_len), (pad, H - pad)], fill=bracket_col, width=2)
    # Bottom-Right
    hud_draw.line([(W - pad - bracket_len, H - pad), (W - pad, H - pad)], fill=bracket_col, width=2)
    hud_draw.line([(W - pad, H - pad - bracket_len), (W - pad, H - pad)], fill=bracket_col, width=2)
    
    # Subtle REC / 4K / HD Video Tag at top right
    font_mono_tiny = ImageFont.truetype(r'C:\Windows\Fonts\consola.ttf', 18)
    hud_draw.text((W - pad - 210, pad + 8), "● 4K • PREP404 CINEMATIC", font=font_mono_tiny, fill=(253, 184, 39, 180))
    
    base_img = Image.alpha_composite(base_img, hud_layer)

    # 5. Place Phoenix Scholar Mascot (Right Side)
    mascot_path = r'D:\Prep404\mascot_exports\mascot_with_swirls_tight.png'
    if not os.path.exists(mascot_path):
        mascot_path = r'D:\Prep404\mascot_exports\mascot_standalone_tight.png'
    
    mascot_img = Image.open(mascot_path).convert('RGBA')
    
    # Scale mascot to optimal hero size (height ~ 820px)
    target_mascot_h = 820
    target_mascot_w = int(mascot_img.width * (target_mascot_h / mascot_img.height))
    mascot_scaled = mascot_img.resize((target_mascot_w, target_mascot_h), Image.Resampling.LANCZOS)
    
    # Create soft drop-shadow / backlight for the mascot
    shadow_mask = mascot_scaled.split()[3]
    shadow_layer = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    mx = W - target_mascot_w - 90
    my = (H - target_mascot_h) // 2 + 15
    
    # Mascot warm back-glow
    backglow = Image.new('RGBA', mascot_scaled.size, (255, 170, 20, 160))
    backglow.putalpha(shadow_mask)
    backglow_canvas = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    backglow_canvas.paste(backglow, (mx, my), backglow)
    backglow_canvas = backglow_canvas.filter(ImageFilter.GaussianBlur(35))
    base_img = Image.alpha_composite(base_img, backglow_canvas)
    
    # Paste actual mascot
    base_img.paste(mascot_scaled, (mx, my), mascot_scaled)

    # 6. Hero Typography (Left Side)
    # Load fonts
    font_badge = ImageFont.truetype(r'C:\Windows\Fonts\bahnschrift.ttf', 20)
    font_logo_p1 = ImageFont.truetype(r'C:\Windows\Fonts\bahnschrift.ttf', 128)
    font_sub_bold = ImageFont.truetype(r'C:\Windows\Fonts\bahnschrift.ttf', 44)
    font_sub_desc = ImageFont.truetype(r'C:\Windows\Fonts\segoeui.ttf', 26)
    font_tag_pill = ImageFont.truetype(r'C:\Windows\Fonts\segoeuib.ttf', 19)

    text_layer = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    t_draw = ImageDraw.Draw(text_layer)
    
    tx = 135
    ty = 230
    
    # Top Pill Badge: "BANGLADESH'S #1 PRIVATE UNIVERSITY ADMISSION PLATFORM"
    pill_text = "✦ BANGLADESH PRIVATE UNIVERSITY ADMISSION COMPASS ✦"
    bbox_p = font_badge.getbbox(pill_text)
    pw, ph = bbox_p[2] - bbox_p[0], bbox_p[3] - bbox_p[1]
    px_pad, py_pad = 22, 10
    
    pill_rect = [tx, ty, tx + pw + px_pad * 2, ty + ph + py_pad * 2]
    t_draw.rounded_rectangle(pill_rect, radius=18, fill=(253, 184, 39, 35), outline=(253, 184, 39, 210), width=1)
    t_draw.text((tx + px_pad, ty + py_pad - 1), pill_text, font=font_badge, fill=(255, 205, 75, 255))
    
    # Main Title: "PREP" (White) + "404" (Luminous Gold Gradient)
    title_y = ty + 68
    
    # "PREP"
    prep_text = "PREP"
    t_draw.text((tx, title_y), prep_text, font=font_logo_p1, fill=(255, 255, 255, 255))
    prep_w = font_logo_p1.getbbox(prep_text)[2] - font_logo_p1.getbbox(prep_text)[0]
    
    # "404" with glowing orange/gold drop shadow
    c404_text = "404"
    c404_x = tx + prep_w + 14
    
    # 404 Glow
    for offset, alpha in [(6, 50), (4, 90), (2, 160)]:
        t_draw.text((c404_x + offset, title_y + offset), c404_text, font=font_logo_p1, fill=(255, 120, 0, alpha))
    t_draw.text((c404_x, title_y), c404_text, font=font_logo_p1, fill=(253, 184, 39, 255))
    
    # Glowing Divider Rule
    rule_y = title_y + 155
    rule_w = 640
    t_draw.rounded_rectangle([tx, rule_y, tx + rule_w, rule_y + 5], radius=2, fill=(253, 184, 39, 240))
    # Cyan accent at the end of the rule
    t_draw.rounded_rectangle([tx + rule_w - 90, rule_y, tx + rule_w, rule_y + 5], radius=2, fill=(0, 210, 211, 255))
    
    # Punchy Slogan: "FAILURE NOT FOUND • FIND YOUR PATH"
    slogan_y = rule_y + 24
    slogan_text = "FAILURE NOT FOUND • FIND YOUR PATH"
    t_draw.text((tx, slogan_y), slogan_text, font=font_sub_bold, fill=(255, 222, 120, 255))
    
    # Secondary Explanatory Text
    desc_y = slogan_y + 64
    desc_line1 = "Master admission exams with past question banks,"
    desc_line2 = "faculty-tailored mock tests, and instant analytics."
    t_draw.text((tx, desc_y), desc_line1, font=font_sub_desc, fill=(200, 218, 240, 240))
    t_draw.text((tx, desc_y + 38), desc_line2, font=font_sub_desc, fill=(155, 178, 208, 220))
    
    # University Badges Pills
    unis = [
        ("NSU", (255, 82, 82)),
        ("BRACU", (46, 213, 115)),
        ("IUB", (30, 144, 255)),
        ("AUST", (255, 159, 26)),
        ("UIU", (165, 94, 234)),
        ("AIUB", (0, 210, 211))
    ]
    
    pill_start_x = tx
    pill_row_y = desc_y + 105
    
    for uni_name, uni_color in unis:
        text_str = f"  {uni_name}  "
        bbox_u = font_tag_pill.getbbox(text_str)
        uw = bbox_u[2] - bbox_u[0]
        uh = bbox_u[3] - bbox_u[1]
        
        t_draw.rounded_rectangle(
            [pill_start_x, pill_row_y, pill_start_x + uw + 16, pill_row_y + uh + 14],
            radius=12,
            fill=(uni_color[0], uni_color[1], uni_color[2], 38),
            outline=(uni_color[0], uni_color[1], uni_color[2], 190),
            width=1
        )
        t_draw.text((pill_start_x + 8, pill_row_y + 6), text_str, font=font_tag_pill, fill=uni_color)
        pill_start_x += uw + 28
    
    # Merge text
    final_img = Image.alpha_composite(base_img, text_layer)
    
    # Convert to RGB and save
    out_path_16x9 = r'D:\Prep404\prep404_video_title_16x9.png'
    final_img.convert('RGB').save(out_path_16x9, quality=98)
    print(f"Created 16:9 Video Title Card: {out_path_16x9}")
    return out_path_16x9


def create_video_title_card_9x16():
    # Vertical format (1080x1920) for TikTok, YouTube Shorts, Instagram Reels
    W, H = 1080, 1920
    
    y_coords = np.linspace(0, 1, H)[:, None]
    r = (14 * (1 - y_coords) + 6 * y_coords).repeat(W, axis=1)
    g = (20 * (1 - y_coords) + 9 * y_coords).repeat(W, axis=1)
    b = (36 * (1 - y_coords) + 18 * y_coords).repeat(W, axis=1)
    
    bg_arr = np.dstack([r, g, b]).astype(np.uint8)
    base_img = Image.fromarray(bg_arr, 'RGB').convert('RGBA')
    
    # Center ambient glow
    glow = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    g_draw = ImageDraw.Draw(glow)
    g_draw.ellipse([W//2 - 420, 680 - 420, W//2 + 420, 680 + 420], fill=(253, 184, 39, 50))
    g_draw.ellipse([W//2 - 250, 680 - 250, W//2 + 250, 680 + 250], fill=(255, 140, 0, 60))
    glow = glow.filter(ImageFilter.GaussianBlur(100))
    base_img = Image.alpha_composite(base_img, glow)
    
    # Mascot Center-Top
    mascot_path = r'D:\Prep404\mascot_exports\mascot_with_swirls_tight.png'
    if not os.path.exists(mascot_path):
        mascot_path = r'D:\Prep404\mascot_exports\mascot_standalone_tight.png'
    
    mascot_img = Image.open(mascot_path).convert('RGBA')
    target_h = 750
    target_w = int(mascot_img.width * (target_h / mascot_img.height))
    mascot_scaled = mascot_img.resize((target_w, target_h), Image.Resampling.LANCZOS)
    
    mx = (W - target_w) // 2
    my = 260
    base_img.paste(mascot_scaled, (mx, my), mascot_scaled)
    
    # Fonts
    font_badge = ImageFont.truetype(r'C:\Windows\Fonts\bahnschrift.ttf', 24)
    font_logo_p1 = ImageFont.truetype(r'C:\Windows\Fonts\bahnschrift.ttf', 136)
    font_sub_bold = ImageFont.truetype(r'C:\Windows\Fonts\bahnschrift.ttf', 48)
    font_sub_desc = ImageFont.truetype(r'C:\Windows\Fonts\segoeui.ttf', 30)
    font_tag_pill = ImageFont.truetype(r'C:\Windows\Fonts\segoeuib.ttf', 22)
    
    draw = ImageDraw.Draw(base_img)
    
    # Top Tag
    pill_text = "✦ ADMISSION PATHFINDER ✦"
    bbox = font_badge.getbbox(pill_text)
    pw = bbox[2] - bbox[0]
    draw.rounded_rectangle([(W - pw)//2 - 24, 180, (W + pw)//2 + 24, 235], radius=18,
                           fill=(253, 184, 39, 40), outline=(253, 184, 39, 210), width=2)
    draw.text(((W - pw)//2, 192), pill_text, font=font_badge, fill=(255, 210, 80))
    
    # Typography below Mascot
    ty = 1070
    
    # "PREP 404" Centered
    full_title = "PREP404"
    title_w = font_logo_p1.getbbox(full_title)[2] - font_logo_p1.getbbox(full_title)[0]
    
    tx = (W - title_w) // 2
    draw.text((tx, ty), "PREP", font=font_logo_p1, fill=(255, 255, 255))
    pw = font_logo_p1.getbbox("PREP")[2] - font_logo_p1.getbbox("PREP")[0]
    
    # 404 with glow
    draw.text((tx + pw + 10 + 4, ty + 4), "404", font=font_logo_p1, fill=(255, 120, 0, 120))
    draw.text((tx + pw + 10, ty), "404", font=font_logo_p1, fill=(253, 184, 39))
    
    # Slogan
    slogan = "FAILURE NOT FOUND"
    sw = font_sub_bold.getbbox(slogan)[2] - font_sub_bold.getbbox(slogan)[0]
    draw.text(((W - sw)//2, ty + 160), slogan, font=font_sub_bold, fill=(255, 222, 120))
    
    tagline = "Crack Bangladesh's Top Private University Admissions"
    tw = font_sub_desc.getbbox(tagline)[2] - font_sub_desc.getbbox(tagline)[0]
    draw.text(((W - tw)//2, ty + 230), tagline, font=font_sub_desc, fill=(180, 205, 235))
    
    # University pills
    unis = [("NSU", (255, 82, 82)), ("BRACU", (46, 213, 115)), ("IUB", (30, 144, 255)), ("AUST", (255, 159, 26))]
    total_pill_w = 4 * 120 + 3 * 16
    px = (W - total_pill_w) // 2
    for name, col in unis:
        draw.rounded_rectangle([px, ty + 310, px + 120, ty + 365], radius=14,
                               fill=(col[0], col[1], col[2], 40), outline=col, width=1)
        tw_u = font_tag_pill.getbbox(name)[2] - font_tag_pill.getbbox(name)[0]
        draw.text((px + (120 - tw_u)//2, ty + 324), name, font=font_tag_pill, fill=col)
        px += 120 + 16
        
    out_path_9x16 = r'D:\Prep404\prep404_video_title_9x16.png'
    base_img.convert('RGB').save(out_path_9x16, quality=98)
    print(f"Created 9:16 Vertical Video Title Card: {out_path_9x16}")
    return out_path_9x16


if __name__ == '__main__':
    create_video_title_card_16x9()
    create_video_title_card_9x16()
