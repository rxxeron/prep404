import os
import math
import shutil
import numpy as np
from PIL import Image, ImageDraw, ImageFont
import imageio
import imageio_ffmpeg

# Paths
out_dir = r'D:\Prep404\mascot_exports'
dl_dir  = r'C:\Users\User\Downloads'
mascot_tight_path  = os.path.join(out_dir, 'mascot_standalone_tight.png')
mascot_swirls_path = os.path.join(out_dir, 'mascot_with_swirls_tight.png')
audio_path         = os.path.join(out_dir, 'promo_audio.wav')
temp_video_path    = os.path.join(out_dir, 'temp_video_no_audio.mp4')
final_video_path   = os.path.join(out_dir, 'prep404_mascot_promo.mp4')

im_mascot = Image.open(mascot_tight_path).convert('RGBA')
im_swirls = Image.open(mascot_swirls_path).convert('RGBA')

# Pre-cache pre-scaled mascots
def get_scaled(img, target_h):
    target_w = int(img.width * (target_h / img.height))
    return img.resize((target_w, target_h), Image.Resampling.LANCZOS)

# Fonts
font_huge   = ImageFont.truetype(r'C:\Windows\Fonts\segoeuib.ttf', 76)
font_large  = ImageFont.truetype(r'C:\Windows\Fonts\segoeuib.ttf', 44)
font_med_b  = ImageFont.truetype(r'C:\Windows\Fonts\segoeuib.ttf', 30)
font_med    = ImageFont.truetype(r'C:\Windows\Fonts\segoeui.ttf', 24)
font_small  = ImageFont.truetype(r'C:\Windows\Fonts\segoeuib.ttf', 20)
font_mono_l = ImageFont.truetype(r'C:\Windows\Fonts\consola.ttf', 48)
font_mono_s = ImageFont.truetype(r'C:\Windows\Fonts\consola.ttf', 24)

W, H = 1920, 1080
FPS = 30
TOTAL_FRAMES = 450 # 15 seconds

# Fixed random stars background
np.random.seed(404)
NUM_STARS = 120
star_x = np.random.uniform(0, W, NUM_STARS)
star_y = np.random.uniform(0, H, NUM_STARS)
star_r = np.random.uniform(1.0, 2.5, NUM_STARS)
star_alpha = np.random.uniform(80, 240, NUM_STARS)
star_speed = np.random.uniform(0.2, 0.8, NUM_STARS)

# Helper functions
def ease_out_cubic(x):
    return 1 - pow(1 - x, 3)

def draw_pill(draw, text, x, y, bg_color, text_color, font=font_small):
    bbox = font.getbbox(text)
    tw, th = bbox[2] - bbox[0], bbox[3] - bbox[1]
    px, py = 16, 8
    draw.rounded_rectangle([x, y, x + tw + px*2, y + th + py*2], radius=14, fill=bg_color, outline=text_color, width=1)
    draw.text((x + px, y + py - 2), text, font=font, fill=text_color)
    return tw + px*2

def draw_card(draw, x, y, w, h, radius=16, bg=(22, 33, 51, 230), border=(42, 58, 86, 255)):
    draw.rounded_rectangle([x, y, x + w, y + h], radius=radius, fill=bg, outline=border, width=2)

print("Pre-rendering background and assets...")
base_bg = Image.new('RGB', (W, H), (14, 20, 32))

# Open video writer using imageio with macro_block_size=1
writer = imageio.get_writer(temp_video_path, fps=FPS, codec='libx264', quality=9, pixelformat='yuv420p', macro_block_size=1)

print(f"Rendering {TOTAL_FRAMES} frames ({TOTAL_FRAMES/FPS:.1f}s)...")

for frame_idx in range(TOTAL_FRAMES):
    sec = frame_idx / FPS
    
    # Create canvas for this frame
    canvas = base_bg.copy()
    draw = ImageDraw.Draw(canvas, 'RGBA')
    
    # Draw drifting stars
    for i in range(NUM_STARS):
        sx_pos = (star_x[i] + star_speed[i] * frame_idx * 1.5) % W
        sy_pos = star_y[i]
        twinkle = int(star_alpha[i] * (0.7 + 0.3 * math.sin(frame_idx * 0.1 + i)))
        r = star_r[i]
        draw.ellipse([sx_pos - r, sy_pos - r, sx_pos + r, sy_pos + r], fill=(200, 225, 255, twinkle))
        
    # Floating sinusoidal offset for mascot
    float_y = int(math.sin(sec * 2.8) * 16)
    
    # -------------------------------------------------------------------------
    # SCENE 1: 0.0s - 3.0s (Frames 0 - 90) -> The Admission Dilemma / 404 Crisis
    # -------------------------------------------------------------------------
    if frame_idx < 90:
        progress = frame_idx / 90.0
        
        # Mascot enters from left
        m_prog = ease_out_cubic(min(1.0, frame_idx / 45.0))
        m_x = int(-400 + m_prog * 680)
        m_y = 220 + float_y
        m_img = get_scaled(im_mascot, 680)
        canvas.paste(m_img, (m_x, m_y), m_img)
        
        # Compass pulsing beacon
        if frame_idx > 30:
            pulse_rad = max(6, int(35 + 25 * math.sin((frame_idx - 30) * 0.25)))
            cx = m_x + int(m_img.width * 0.72)
            cy = m_y + int(m_img.height * 0.58)
            draw.ellipse([cx - pulse_rad, cy - pulse_rad, cx + pulse_rad, cy + pulse_rad], 
                         outline=(0, 210, 211, 200), width=3)
            draw.ellipse([cx - 8, cy - 8, cx + 8, cy + 8], fill=(0, 255, 255, 255))
            
        # Right text card
        if frame_idx > 15:
            text_prog = ease_out_cubic(min(1.0, (frame_idx - 15) / 30.0))
            card_x = int(1200 - (1.0 - text_prog) * 100)
            card_y = 300
            
            draw_pill(draw, "ADMISSION PREP CRISIS?", card_x, card_y, (255, 71, 87, 40), (255, 71, 87))
            
            # Glitch text typewriter
            full_txt = "ERROR 404: DIRECTION NOT FOUND"
            chars_show = int(min(len(full_txt), (frame_idx - 25) * 1.5))
            if chars_show > 0:
                draw.text((card_x, card_y + 55), full_txt[:chars_show], font=font_mono_l, fill=(255, 255, 255))
                
            if frame_idx > 45:
                draw.text((card_x, card_y + 130), "Syllabus overwhelming? Exam patterns unknown?", font=font_med, fill=(160, 180, 210))
                draw.text((card_x, card_y + 175), "Where do you even begin your private uni prep?", font=font_med, fill=(130, 150, 180))
                
                # Radar scan element
                draw_pill(draw, "SCANNING PRIVATE UNIVERSITY SYLLABUS...", card_x, card_y + 240, 
                          (0, 210, 211, 30), (0, 210, 211), font=font_mono_s)

    # -------------------------------------------------------------------------
    # SCENE 2: 3.0s - 6.5s (Frames 90 - 195) -> Enter Prep404 & Target Unis
    # -------------------------------------------------------------------------
    elif frame_idx < 195:
        progress = (frame_idx - 90) / 105.0
        
        # Golden radial light behind mascot
        cx, cy = 1380, 520
        rad = max(10, int(250 + 40 * math.sin(progress * 8)))
        draw.ellipse([cx - rad, cy - rad, cx + rad, cy + rad], fill=(253, 184, 39, 35))
        draw.ellipse([cx - rad//2, cy - rad//2, cx + rad//2, cy + rad//2], fill=(253, 184, 39, 65))
        
        # Mascot with swirls on right
        m_img = get_scaled(im_swirls, 760)
        m_x = 980
        m_y = 160 + float_y
        canvas.paste(m_img, (m_x, m_y), m_img)
        
        # Left Side Typography & Badges
        p_anim = ease_out_cubic(min(1.0, progress * 2.5))
        tx = int(140 + (1.0 - p_anim) * 80)
        
        draw_pill(draw, "YOUR ADMISSION PATHFINDER", tx, 230, (253, 184, 39, 50), (253, 184, 39))
        draw.text((tx, 290), "PREP 404", font=font_huge, fill=(255, 255, 255))
        
        # Expanding gold divider rule
        rule_w = int(p_anim * 440)
        draw.rounded_rectangle([tx, 395, tx + rule_w, 401], radius=3, fill=(253, 184, 39))
        
        draw.text((tx, 418), "FAILURE NOT FOUND • FIND YOUR PATH", font=font_large, fill=(253, 184, 39))
        draw.text((tx, 490), "Built specifically for Bangladesh's top private university admissions.", font=font_med, fill=(180, 200, 225))
        
        # Staggered Target Universities Pills
        unis = [
            ("NSU", "North South", (255, 71, 87)),
            ("BRACU", "BRAC University", (46, 213, 115)),
            ("IUB", "Independent", (30, 144, 255)),
            ("AUST", "Ahsanullah", (255, 165, 2)),
            ("UIU", "United Int.", (155, 89, 182))
        ]
        curr_x = tx
        pill_y = 560
        for idx, (code, full, col) in enumerate(unis):
            delay = 0.2 + idx * 0.12
            if progress > delay:
                pill_prog = ease_out_cubic(min(1.0, (progress - delay) * 4.0))
                py_off = int((1.0 - pill_prog) * 30)
                w = draw_pill(draw, f" {code} • {full} ", curr_x, pill_y + py_off, 
                              (col[0], col[1], col[2], 45), col, font=font_small)
                curr_x += w + 16

    # -------------------------------------------------------------------------
    # SCENE 3: 6.5s - 10.0s (Frames 195 - 300) -> Smart Practice & Analytics
    # -------------------------------------------------------------------------
    elif frame_idx < 300:
        progress = (frame_idx - 195) / 105.0
        
        # Mascot on left
        m_img = get_scaled(im_mascot, 700)
        m_x = 100
        m_y = 190 + float_y
        canvas.paste(m_img, (m_x, m_y), m_img)
        
        # Header on right
        rx = 780
        draw_pill(draw, "EXAM ENGINE & DIAGNOSTICS", rx, 140, (0, 210, 211, 40), (0, 210, 211))
        draw.text((rx, 190), "Study Smarter, Not Harder", font=font_large, fill=(255, 255, 255))
        
        # 3 Animated Cards
        cards = [
            ("⚡", "Syllabus-Exact Mock Tests", "Calibrated for Engineering, BBA, Architecture & Pharmacy", (253, 184, 39)),
            ("📊", "Instant Real-Time Analytics", "Detailed accuracy breakdown by subject, faculty & topic", (0, 210, 211)),
            ("📐", "Step-by-Step KaTeX Explanations", "Crystal-clear mathematical & English reasoning for every question", (162, 155, 254))
        ]
        
        card_w, card_h = 980, 110
        start_y = 270
        for i, (icon, title, desc, col) in enumerate(cards):
            c_delay = i * 0.15
            if progress > c_delay:
                c_prog = ease_out_cubic(min(1.0, (progress - c_delay) * 3.5))
                cx_off = int((1.0 - c_prog) * 80)
                cy_pos = start_y + i * 130
                
                draw_card(draw, rx + cx_off, cy_pos, card_w, card_h, bg=(20, 30, 48, 220), border=(col[0], col[1], col[2], 120))
                # Icon circle
                draw.ellipse([rx + cx_off + 20, cy_pos + 25, rx + cx_off + 80, cy_pos + 85], fill=(col[0], col[1], col[2], 40))
                draw.text((rx + cx_off + 35, cy_pos + 36), icon, font=font_med_b, fill=col)
                # Text
                draw.text((rx + cx_off + 105, cy_pos + 22), title, font=font_med_b, fill=(255, 255, 255))
                draw.text((rx + cx_off + 105, cy_pos + 62), desc, font=font_med, fill=(160, 180, 210))

        # Bottom animated mastery progress bar
        if progress > 0.45:
            bar_prog = min(1.0, (progress - 0.45) * 2.2)
            bar_y = 680
            draw.text((rx, bar_y), "Target Mastery Calibration:", font=font_med, fill=(200, 220, 240))
            draw.text((rx + 330, bar_y), f"{int(bar_prog * 98)}% Ready", font=font_med_b, fill=(253, 184, 39))
            draw.text((rx + 520, bar_y), "[+350 XP Gained]", font=font_small, fill=(46, 213, 115))
            
            # Progress bar track
            draw.rounded_rectangle([rx, bar_y + 40, rx + 980, bar_y + 58], radius=9, fill=(30, 45, 70))
            # Progress bar fill
            fill_w = int(bar_prog * 980 * 0.98)
            if fill_w > 18:
                draw.rounded_rectangle([rx, bar_y + 40, rx + fill_w, bar_y + 58], radius=9, fill=(253, 184, 39))

    # -------------------------------------------------------------------------
    # SCENE 4: 10.0s - 13.0s (Frames 300 - 390) -> Gamification & Battle Rooms
    # -------------------------------------------------------------------------
    elif frame_idx < 390:
        progress = (frame_idx - 300) / 90.0
        
        # Mascot on right with swirls
        m_img = get_scaled(im_swirls, 760)
        m_x = 1040
        m_y = 160 + float_y
        canvas.paste(m_img, (m_x, m_y), m_img)
        
        # Left side: Live Battle Room card
        lx = 140
        draw_pill(draw, "LIVE 1v1 COMPETITION", lx, 150, (255, 71, 87, 45), (255, 71, 87))
        draw.text((lx, 205), "Battle Rooms & Leagues", font=font_large, fill=(255, 255, 255))
        
        # Big Battle Card
        draw_card(draw, lx, 280, 840, 340, radius=20, bg=(20, 30, 48, 240), border=(255, 71, 87, 140))
        
        # Left contestant (You)
        draw.text((lx + 40, 315), "YOU (Candidate #404)", font=font_med_b, fill=(0, 210, 211))
        draw_pill(draw, "STREAK 🔥 14 DAYS", lx + 40, 360, (253, 184, 39, 45), (253, 184, 39))
        draw.text((lx + 40, 420), "98%", font=font_huge, fill=(253, 184, 39))
        draw.text((lx + 40, 520), "49/50 Correct", font=font_med, fill=(160, 180, 210))
        
        # Center VS Badge
        draw.ellipse([lx + 380, 390, lx + 460, 470], fill=(255, 71, 87), outline=(255, 255, 255), width=2)
        draw.text((lx + 398, 412), "VS", font=font_med_b, fill=(255, 255, 255))
        
        # Right contestant
        draw.text((lx + 540, 315), "Rival Aspirant", font=font_med_b, fill=(255, 255, 255))
        draw_pill(draw, "STREAK 🔥 4 DAYS", lx + 540, 360, (150, 160, 180, 30), (180, 190, 210))
        draw.text((lx + 540, 420), "84%", font=font_huge, fill=(180, 190, 210))
        draw.text((lx + 540, 520), "42/50 Correct", font=font_med, fill=(140, 150, 170))
        
        # League status badge below
        curr_x = lx
        leagues = ["ALPHA", "BETA", "DELTA", "OMEGA TIER"]
        for l_idx, l_name in enumerate(leagues):
            is_active = (l_name == "OMEGA TIER")
            c = (253, 184, 39) if is_active else (120, 140, 170)
            bg_c = (253, 184, 39, 45) if is_active else (30, 45, 65, 120)
            prefix = "⭐ " if is_active else ""
            w = draw_pill(draw, f"{prefix}{l_name}", curr_x, 650, bg_c, c, font=font_small)
            curr_x += w + 14

    # -------------------------------------------------------------------------
    # SCENE 5: 13.0s - 15.0s (Frames 390 - 450) -> Grand Finale & Call to Action
    # -------------------------------------------------------------------------
    else:
        progress = (frame_idx - 390) / 60.0
        
        # Sunburst rays in center
        center_x, center_y = 960, 340
        draw.ellipse([center_x - 300, center_y - 300, center_x + 300, center_y + 300], fill=(253, 184, 39, 40))
        draw.ellipse([center_x - 180, center_y - 180, center_x + 180, center_y + 180], fill=(253, 184, 39, 70))
        
        # Mascot centered
        m_img = get_scaled(im_swirls, 560)
        m_x = center_x - m_img.width // 2
        m_y = 60 + float_y
        canvas.paste(m_img, (m_x, m_y), m_img)
        
        # Title below mascot
        title_y = 630
        draw_pill(draw, "YOUR ADMISSION SUCCESS STARTS HERE", 730, title_y, (253, 184, 39, 45), (253, 184, 39))
        draw.text((800, title_y + 50), "PREP 404", font=font_huge, fill=(255, 255, 255))
        draw.text((660, title_y + 145), "FAILURE NOT FOUND • FIND YOUR PATH", font=font_large, fill=(253, 184, 39))
        
        # Glowing CTA Button
        btn_w, btn_h = 560, 68
        btn_x = center_x - btn_w // 2
        btn_y = title_y + 220
        
        pulse_btn = max(0, int(6 * math.sin(progress * 10)))
        draw.rounded_rectangle([btn_x - pulse_btn, btn_y - pulse_btn, 
                                btn_x + btn_w + pulse_btn, btn_y + btn_h + pulse_btn], 
                               radius=34, fill=(253, 184, 39, 60))
        draw.rounded_rectangle([btn_x, btn_y, btn_x + btn_w, btn_y + btn_h], 
                               radius=34, fill=(253, 184, 39), outline=(255, 255, 255), width=2)
        draw.text((btn_x + 60, btn_y + 15), "START YOUR PREP — GET STARTED FREE →", font=font_med_b, fill=(14, 20, 32))
        
        # Web link
        draw.text((center_x - 70, btn_y + 85), "prep404.com", font=font_mono_s, fill=(160, 180, 210))

    # Convert to numpy array and append to video
    frame_np = np.array(canvas)
    writer.append_data(frame_np)
    
    if frame_idx % 60 == 0 or frame_idx == TOTAL_FRAMES - 1:
        print(f"Rendered frame {frame_idx + 1} / {TOTAL_FRAMES} ({sec:.1f}s)")

writer.close()
print("Raw video render complete:", temp_video_path)

# Mux audio and video using ffmpeg
ffmpeg_exe = imageio_ffmpeg.get_ffmpeg_exe()
print(f"Muxing audio track with ffmpeg: {ffmpeg_exe}...")

import subprocess
cmd = [
    ffmpeg_exe,
    "-y",
    "-i", temp_video_path,
    "-i", audio_path,
    "-c:v", "copy",
    "-c:a", "aac",
    "-b:a", "192k",
    "-shortest",
    final_video_path
]

res = subprocess.run(cmd, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
if res.returncode == 0:
    print(f"Final MP4 Video created successfully: {final_video_path}")
    print(f"File size: {os.path.getsize(final_video_path):,} bytes")
    # Copy to downloads
    dl_video = os.path.join(dl_dir, 'prep404_mascot_promo.mp4')
    shutil.copy2(final_video_path, dl_video)
    print(f"Copied to downloads: {dl_video}")
    # Remove temp video
    if os.path.exists(temp_video_path):
        os.remove(temp_video_path)
else:
    print("FFmpeg error:", res.stderr)
