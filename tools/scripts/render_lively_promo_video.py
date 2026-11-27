import os
import math
import shutil
import numpy as np
from PIL import Image, ImageDraw, ImageFont
import imageio
import imageio_ffmpeg

out_dir = r'D:\Prep404\mascot_exports'
dl_dir  = r'C:\Users\User\Downloads'
mascot_tight_path  = os.path.join(out_dir, 'mascot_standalone_tight.png')
mascot_swirls_path = os.path.join(out_dir, 'mascot_with_swirls_tight.png')
audio_path         = os.path.join(out_dir, 'lively_promo_audio.wav')
temp_video_path    = os.path.join(out_dir, 'temp_lively_no_audio.mp4')
final_video_path   = os.path.join(out_dir, 'prep404_lively_mascot_promo.mp4')

im_mascot = Image.open(mascot_tight_path).convert('RGBA')
im_swirls = Image.open(mascot_swirls_path).convert('RGBA')

# Fonts
font_huge   = ImageFont.truetype(r'C:\Windows\Fonts\segoeuib.ttf', 72)
font_large  = ImageFont.truetype(r'C:\Windows\Fonts\segoeuib.ttf', 40)
font_med_b  = ImageFont.truetype(r'C:\Windows\Fonts\segoeuib.ttf', 28)
font_med    = ImageFont.truetype(r'C:\Windows\Fonts\segoeui.ttf', 22)
font_small  = ImageFont.truetype(r'C:\Windows\Fonts\segoeuib.ttf', 18)
font_mono_l = ImageFont.truetype(r'C:\Windows\Fonts\consola.ttf', 44)
font_mono_s = ImageFont.truetype(r'C:\Windows\Fonts\consola.ttf', 22)
font_speech_b = ImageFont.truetype(r'C:\Windows\Fonts\segoeuib.ttf', 20)
font_speech   = ImageFont.truetype(r'C:\Windows\Fonts\segoeui.ttf', 20)

W, H = 1920, 1080
FPS = 30
TOTAL_FRAMES = 480 # 16.0 seconds

# Stars background
np.random.seed(777)
NUM_STARS = 130
star_x = np.random.uniform(0, W, NUM_STARS)
star_y = np.random.uniform(0, H, NUM_STARS)
star_r = np.random.uniform(1.0, 2.5, NUM_STARS)
star_alpha = np.random.uniform(80, 230, NUM_STARS)
star_speed = np.random.uniform(0.3, 0.9, NUM_STARS)

def ease_out_cubic(x):
    return 1 - pow(1 - max(0.0, min(1.0, x)), 3)

def ease_in_out(x):
    x = max(0.0, min(1.0, x))
    return 0.5 * (1 - math.cos(math.pi * x))

def get_walk_pose(im, walk_phase, base_height=680):
    # Step bounce
    bounce = -abs(math.sin(walk_phase)) * 24.0
    impact = 1.0 - abs(math.sin(walk_phase))
    scale_y = 1.0 - impact * 0.05 + (1 - impact) * 0.03
    scale_x = 1.0 / scale_y
    tilt_deg = math.sin(walk_phase) * 5.0
    
    target_h = max(10, int(base_height * scale_y))
    target_w = max(10, int(im.width * (base_height / im.height) * scale_x))
    
    resized = im.resize((target_w, target_h), Image.Resampling.LANCZOS)
    rotated = resized.rotate(tilt_deg, resample=Image.Resampling.BICUBIC, expand=True)
    return rotated, bounce

def draw_pill(draw, text, x, y, bg_color, text_color, font=font_small):
    bbox = font.getbbox(text)
    tw, th = bbox[2] - bbox[0], bbox[3] - bbox[1]
    px, py = 14, 6
    draw.rounded_rectangle([x, y, x + tw + px*2, y + th + py*2], radius=13, fill=bg_color, outline=text_color, width=1)
    draw.text((x + px, y + py - 2), text, font=font, fill=text_color)
    return tw + px*2

def draw_card(draw, x, y, w, h, radius=16, bg=(22, 33, 51, 235), border=(42, 58, 86, 255)):
    draw.rounded_rectangle([x, y, x + w, y + h], radius=radius, fill=bg, outline=border, width=2)

def draw_speech_bubble(draw, text_line1, text_line2, x, y, w, h, beak_x, beak_y, progress=1.0):
    if progress <= 0: return
    # Spring pop scale
    scale = min(1.0, progress * 1.3)
    bw, bh = int(w * scale), int(h * scale)
    bx, by = x, y + int(h * (1 - scale))
    
    draw.rounded_rectangle([bx, by, bx + bw, by + bh], radius=16, fill=(22, 33, 51, 245), outline=(253, 184, 39), width=2)
    # Speech tail triangle pointing to beak
    if scale > 0.8:
        tail_x = bx + int(bw * 0.25)
        draw.polygon([(tail_x, by + bh), (tail_x + 20, by + bh), (beak_x, beak_y)], fill=(22, 33, 51, 245))
        draw.line([(tail_x, by + bh), (beak_x, beak_y)], fill=(253, 184, 39), width=2)
        draw.line([(tail_x + 20, by + bh), (beak_x, beak_y)], fill=(253, 184, 39), width=2)
    
    if scale > 0.6:
        draw.text((bx + 18, by + 12), "PATHFINDER PHOENIX:", font=font_speech_b, fill=(253, 184, 39))
        draw.text((bx + 18, by + 42), text_line1, font=font_speech, fill=(255, 255, 255))
        if text_line2:
            draw.text((bx + 18, by + 70), text_line2, font=font_speech, fill=(200, 220, 245))

def draw_laser_beam(draw, start_x, start_y, end_x, end_y, color=(0, 210, 211), width=4, glow=True):
    if glow:
        draw.line([(start_x, start_y), (end_x, end_y)], fill=(color[0], color[1], color[2], 80), width=width + 8)
        draw.line([(start_x, start_y), (end_x, end_y)], fill=(color[0], color[1], color[2], 160), width=width + 4)
    draw.line([(start_x, start_y), (end_x, end_y)], fill=(255, 255, 255, 255), width=width)
    # Spark at target
    for i in range(8):
        angle = i * (math.pi / 4)
        spx = end_x + math.cos(angle) * 16
        spy = end_y + math.sin(angle) * 16
        draw.line([(end_x, end_y), (spx, spy)], fill=(253, 184, 39, 220), width=2)

base_bg = Image.new('RGB', (W, H), (14, 20, 32))
writer = imageio.get_writer(temp_video_path, fps=FPS, codec='libx264', quality=9, pixelformat='yuv420p', macro_block_size=1)

print(f"Rendering {TOTAL_FRAMES} lively animation frames...")

for frame_idx in range(TOTAL_FRAMES):
    sec = frame_idx / FPS
    canvas = base_bg.copy()
    draw = ImageDraw.Draw(canvas, 'RGBA')
    
    # Drifting starry particle background
    for i in range(NUM_STARS):
        sx_pos = (star_x[i] + star_speed[i] * frame_idx * 1.6) % W
        sy_pos = star_y[i]
        twinkle = int(star_alpha[i] * (0.65 + 0.35 * math.sin(frame_idx * 0.12 + i)))
        r = star_r[i]
        draw.ellipse([sx_pos - r, sy_pos - r, sx_pos + r, sy_pos + r], fill=(210, 230, 255, twinkle))

    # =========================================================================
    # SCENE 1: 0.0s – 3.2s (Frames 0 – 95): Walking Entrance & Shattering 404
    # =========================================================================
    if frame_idx < 95:
        progress = frame_idx / 95.0
        
        # Mascot walking across from left
        # Walks from x=-300 to x=360 over frames 0..65
        walk_prog = ease_out_cubic(min(1.0, frame_idx / 65.0))
        m_x = int(-300 + walk_prog * 660)
        
        is_walking = frame_idx < 65
        walk_phase = (frame_idx / 12.0) * (2 * math.pi) if is_walking else 0.0
        
        m_img, bounce = get_walk_pose(im_mascot, walk_phase, base_height=700)
        m_y = int(220 + bounce)
        canvas.paste(m_img, (m_x, m_y), m_img)
        
        # Dust particles under feet during walk
        if is_walking and abs(math.sin(walk_phase)) > 0.7:
            for d in range(3):
                dx = m_x + int(m_img.width * 0.45) + (d - 1) * 14
                dy = m_y + m_img.height - 12
                draw.ellipse([dx - 5, dy - 3, dx + 5, dy + 3], fill=(253, 184, 39, 120))
                
        beak_x = m_x + int(m_img.width * 0.58)
        beak_y = m_y + int(m_img.height * 0.28)
        compass_x = m_x + int(m_img.width * 0.72)
        compass_y = m_y + int(m_img.height * 0.60)
        
        # Error Card on the right
        card_x, card_y = 1120, 280
        if frame_idx < 75:
            # Error card visible
            draw_card(draw, card_x, card_y, 680, 240, radius=18, bg=(35, 20, 28, 230), border=(255, 71, 87, 220))
            draw_pill(draw, "SYSTEM ALERT", card_x + 30, card_y + 25, (255, 71, 87, 45), (255, 71, 87))
            draw.text((card_x + 30, card_y + 75), "ERROR 404: DIRECTION NOT FOUND", font=font_mono_l, fill=(255, 255, 255))
            draw.text((card_x + 30, card_y + 140), "Syllabus overloaded. Exam patterns unknown.", font=font_med, fill=(200, 180, 190))
            draw.text((card_x + 30, card_y + 180), "Where do you begin your admission journey?", font=font_med, fill=(170, 150, 160))
        else:
            # Shattered into golden stardust after beam hit
            shatter_prog = (frame_idx - 75) / 20.0
            for sp in range(25):
                angle = sp * 0.25 + shatter_prog * 2.0
                dist = shatter_prog * 280 + sp * 8
                sx_p = card_x + 340 + math.cos(angle) * dist
                sy_p = card_y + 120 + math.sin(angle) * dist * 0.6
                draw.ellipse([sx_p - 4, sy_p - 4, sx_p + 4, sy_p + 4], fill=(253, 184, 39, int(255 * (1 - shatter_prog))))
                
        # Mascot Explains via Speech Bubble
        if frame_idx > 30:
            bubble_prog = min(1.0, (frame_idx - 30) / 15.0)
            draw_speech_bubble(draw, "Lost in the admission maze? Don't worry!", 
                               "Watch me fix this 404 error right now!", 
                               m_x + 380, 110, 500, 110, beak_x, beak_y, bubble_prog)
            
        # Mascot Interacts: Compass Laser Beam fires at Error 404 at frame 70..85
        if 70 <= frame_idx < 88:
            target_x = card_x + 280
            target_y = card_y + 100
            draw_laser_beam(draw, compass_x, compass_y, target_x, target_y, color=(0, 210, 211), width=6)
            # Pulse ring at compass
            draw.ellipse([compass_x - 30, compass_y - 30, compass_x + 30, compass_y + 30], outline=(0, 255, 255, 220), width=4)

    # =========================================================================
    # SCENE 2: 3.2s – 6.5s (Frames 95 – 195): Explaining Universities & Platform
    # =========================================================================
    elif frame_idx < 195:
        progress = (frame_idx - 95) / 100.0
        
        # Mascot walks over to right stage (x ~ 1020) and gestures to the left!
        walk_prog = ease_out_cubic(min(1.0, (frame_idx - 95) / 40.0))
        m_x = int(500 + walk_prog * 520)
        walk_phase = (frame_idx / 11.0) * (2 * math.pi) if frame_idx < 135 else 0.0
        
        m_img, bounce = get_walk_pose(im_swirls, walk_phase, base_height=760)
        m_y = int(160 + bounce)
        canvas.paste(m_img, (m_x, m_y), m_img)
        
        beak_x = m_x + int(m_img.width * 0.45)
        beak_y = m_y + int(m_img.height * 0.25)
        compass_x = m_x + int(m_img.width * 0.38)
        compass_y = m_y + int(m_img.height * 0.52)
        
        # Left Platform Branding & Universities
        tx = 140
        draw_pill(draw, "YOUR ADMISSION PATHFINDER", tx, 160, (253, 184, 39, 45), (253, 184, 39))
        draw.text((tx, 215), "PREP 404", font=font_huge, fill=(255, 255, 255))
        draw.rounded_rectangle([tx, 310, tx + 460, 316], radius=3, fill=(253, 184, 39))
        draw.text((tx, 330), "FAILURE NOT FOUND • FIND YOUR PATH", font=font_large, fill=(253, 184, 39))
        draw.text((tx, 395), "Bangladesh's Premier Private University Exam Prep Engine.", font=font_med, fill=(180, 200, 225))
        
        # Mascot Explains via Speech Bubble on Left
        draw_speech_bubble(draw, "I'm Pathfinder! Prep404 is built specifically", 
                           "for your target private university admission success!", 
                           tx, 450, 560, 110, beak_x, beak_y, min(1.0, progress * 3.0))
        
        # Staggered University Badges with beam highlighting
        unis = [
            ("NSU", "North South University", (255, 71, 87), 130),
            ("BRACU", "BRAC University", (46, 213, 115), 145),
            ("IUB", "Independent University", (30, 144, 255), 160),
            ("AUST", "Ahsanullah University", (255, 165, 2), 175),
            ("UIU", "United Int. University", (155, 89, 182), 185)
        ]
        
        curr_x = tx
        pill_y = 600
        for code, full, col, start_f in unis:
            if frame_idx >= start_f:
                u_prog = ease_out_cubic(min(1.0, (frame_idx - start_f) / 12.0))
                py_off = int((1.0 - u_prog) * 20)
                w = draw_pill(draw, f" {code} • {full} ", curr_x, pill_y + py_off, 
                              (col[0], col[1], col[2], 50), col, font=font_small)
                
                # Beam connection when badge first unlocks
                if start_f <= frame_idx < start_f + 8:
                    draw_laser_beam(draw, compass_x, compass_y, curr_x + w//2, pill_y + 15, color=col, width=3, glow=False)
                curr_x += w + 14

    # =========================================================================
    # SCENE 3: 6.5s – 9.8s (Frames 195 – 295): Explaining Exam Engine & KaTeX
    # =========================================================================
    elif frame_idx < 295:
        progress = (frame_idx - 195) / 100.0
        
        # Mascot walks across to left side (x ~ 120), gestures to cards on the right
        walk_prog = ease_out_cubic(min(1.0, (frame_idx - 195) / 35.0))
        m_x = int(800 - walk_prog * 680)
        walk_phase = (frame_idx / 11.0) * (2 * math.pi) if frame_idx < 230 else 0.0
        
        m_img, bounce = get_walk_pose(im_mascot, walk_phase, base_height=710)
        m_y = int(210 + bounce)
        canvas.paste(m_img, (m_x, m_y), m_img)
        
        beak_x = m_x + int(m_img.width * 0.58)
        beak_y = m_y + int(m_img.height * 0.28)
        compass_x = m_x + int(m_img.width * 0.72)
        compass_y = m_y + int(m_img.height * 0.58)
        
        # Speech bubble above mascot
        draw_speech_bubble(draw, "Master exact university questions with step-by-step", 
                           "KaTeX reasoning and smart real-time weakness detection!", 
                           m_x + 180, 80, 560, 110, beak_x, beak_y, min(1.0, progress * 3.0))
        
        # Right Side: Feature Cards
        rx = 780
        draw_pill(draw, "DIAGNOSTIC EXAM ARCHITECTURE", rx, 140, (0, 210, 211, 45), (0, 210, 211))
        draw.text((rx, 190), "Study Smarter With Precision", font=font_large, fill=(255, 255, 255))
        
        cards = [
            ("⚡", "Syllabus-Exact Mock Tests", "Engineering, BBA & Pharmacy patterns with negative marking calibration", (253, 184, 39)),
            ("📐", "Step-by-Step KaTeX Explanations", "Crystal-clear mathematical & English reasoning for every single question", (162, 155, 254)),
            ("📊", "Topic Mastery & Weakness Detection", "Instant diagnostic breakdown identifying high-yield topics to revise", (0, 210, 211))
        ]
        
        card_w, card_h = 980, 105
        start_y = 260
        for i, (icon, title, desc, col) in enumerate(cards):
            c_delay = i * 0.15
            if progress > c_delay:
                c_prog = ease_out_cubic(min(1.0, (progress - c_delay) * 3.5))
                cx_off = int((1.0 - c_prog) * 80)
                cy_pos = start_y + i * 125
                draw_card(draw, rx + cx_off, cy_pos, card_w, card_h, bg=(20, 30, 48, 220), border=(col[0], col[1], col[2], 120))
                draw.ellipse([rx + cx_off + 20, cy_pos + 22, rx + cx_off + 76, cy_pos + 78], fill=(col[0], col[1], col[2], 40))
                draw.text((rx + cx_off + 33, cy_pos + 33), icon, font=font_med_b, fill=col)
                draw.text((rx + cx_off + 95, cy_pos + 20), title, font=font_med_b, fill=(255, 255, 255))
                draw.text((rx + cx_off + 95, cy_pos + 58), desc, font=font_med, fill=(160, 180, 210))
                
        # Mascot Interacts: Compass charges up and zaps Mastery Bar at frame 255..275!
        if progress > 0.45:
            bar_prog = min(1.0, (progress - 0.45) * 2.2)
            bar_y = 660
            draw.text((rx, bar_y), "Target Mastery Calibration:", font=font_med, fill=(200, 220, 240))
            draw.text((rx + 330, bar_y), f"{int(bar_prog * 98)}% Ready", font=font_med_b, fill=(253, 184, 39))
            
            draw.rounded_rectangle([rx, bar_y + 38, rx + 980, bar_y + 56], radius=9, fill=(30, 45, 70))
            fill_w = int(bar_prog * 980 * 0.98)
            if fill_w > 18:
                draw.rounded_rectangle([rx, bar_y + 38, rx + fill_w, bar_y + 56], radius=9, fill=(253, 184, 39))
                
            # Beam from compass to progress bar
            if 250 <= frame_idx < 275:
                draw_laser_beam(draw, compass_x, compass_y, rx + fill_w, bar_y + 47, color=(253, 184, 39), width=5)
                # Floating XP Chip
                draw_pill(draw, "⭐ +350 XP UNLOCKED!", rx + fill_w - 60, bar_y - 25, (46, 213, 115, 60), (46, 213, 115), font=font_small)

    # =========================================================================
    # SCENE 4: 9.8s – 13.2s (Frames 295 – 395): Live 1v1 Battles & Leagues
    # =========================================================================
    elif frame_idx < 395:
        progress = (frame_idx - 295) / 100.0
        
        # Mascot in celebration jump / stance on right
        jump_phase = math.sin((frame_idx - 295) * 0.18)
        jump_y = -abs(jump_phase) * 35 if progress < 0.6 else math.sin((frame_idx - 295) * 0.1) * 12
        
        m_img, _ = get_walk_pose(im_swirls, 0.0, base_height=760)
        m_x = 1040
        m_y = int(160 + jump_y)
        canvas.paste(m_img, (m_x, m_y), m_img)
        
        beak_x = m_x + int(m_img.width * 0.45)
        beak_y = m_y + int(m_img.height * 0.25)
        
        # Left Side Battle Card
        lx = 140
        draw_pill(draw, "REAL-TIME COMPETITION", lx, 140, (255, 71, 87, 45), (255, 71, 87))
        draw.text((lx, 195), "1v1 Battle Rooms & Leagues", font=font_large, fill=(255, 255, 255))
        
        # Speech bubble
        draw_speech_bubble(draw, "Compete head-to-head in live 1v1 battle rooms,", 
                           "protect your streak, and climb to Omega League!", 
                           lx, 260, 560, 110, beak_x, beak_y, min(1.0, progress * 3.0))
        
        # Battle Arena Card
        draw_card(draw, lx, 395, 840, 240, radius=20, bg=(20, 30, 48, 240), border=(255, 71, 87, 140))
        
        # Contestant Left (You)
        draw.text((lx + 40, 420), "YOU (Candidate #404)", font=font_med_b, fill=(0, 210, 211))
        draw_pill(draw, "STREAK 🔥 14 DAYS", lx + 40, 465, (253, 184, 39, 45), (253, 184, 39))
        draw.text((lx + 40, 515), "98%", font=font_huge, fill=(253, 184, 39))
        draw.text((lx + 40, 595), "VICTORY! +500 XP", font=font_small, fill=(46, 213, 115))
        
        # Center VS Badge
        draw.ellipse([lx + 380, 480, lx + 460, 560], fill=(255, 71, 87), outline=(255, 255, 255), width=2)
        draw.text((lx + 398, 502), "VS", font=font_med_b, fill=(255, 255, 255))
        
        # Contestant Right
        draw.text((lx + 540, 420), "Rival Aspirant", font=font_med_b, fill=(255, 255, 255))
        draw_pill(draw, "STREAK 🔥 4 DAYS", lx + 540, 465, (150, 160, 180, 30), (180, 190, 210))
        draw.text((lx + 540, 515), "84%", font=font_huge, fill=(180, 190, 210))
        draw.text((lx + 540, 595), "DEFIEATED", font=font_small, fill=(160, 170, 190))
        
        # League Tiers
        curr_x = lx
        leagues = ["ALPHA", "BETA", "DELTA", "OMEGA TIER"]
        for l_name in leagues:
            is_active = (l_name == "OMEGA TIER")
            c = (253, 184, 39) if is_active else (120, 140, 170)
            bg_c = (253, 184, 39, 45) if is_active else (30, 45, 65, 120)
            prefix = "⭐ " if is_active else ""
            w = draw_pill(draw, f"{prefix}{l_name}", curr_x, 660, bg_c, c, font=font_small)
            curr_x += w + 14

    # =========================================================================
    # SCENE 5: 13.2s – 16.0s (Frames 395 – 480): Grand Finale & Call to Action
    # =========================================================================
    else:
        progress = (frame_idx - 395) / 85.0
        
        # Mascot walks to center stage!
        walk_prog = ease_out_cubic(min(1.0, (frame_idx - 395) / 30.0))
        m_x = int(1040 - walk_prog * 400)
        walk_phase = (frame_idx / 11.0) * (2 * math.pi) if frame_idx < 425 else 0.0
        
        # Gentle waving / floating
        float_wave = math.sin((frame_idx - 395) * 0.15) * 12
        m_img, bounce = get_walk_pose(im_swirls, walk_phase, base_height=580)
        m_y = int(50 + bounce + float_wave)
        canvas.paste(m_img, (m_x, m_y), m_img)
        
        beak_x = m_x + int(m_img.width * 0.52)
        beak_y = m_y + int(m_img.height * 0.28)
        
        # Final Speech Bubble
        draw_speech_bubble(draw, "Your admission success starts right now!", 
                           "Join Prep404 — Failure Not Found • Find Your Path!", 
                           640, 480, 640, 105, beak_x, beak_y, min(1.0, progress * 2.5))
        
        # Branding
        title_y = 610
        draw.text((790, title_y), "PREP 404", font=font_huge, fill=(255, 255, 255))
        draw.text((660, title_y + 88), "FAILURE NOT FOUND • FIND YOUR PATH", font=font_large, fill=(253, 184, 39))
        
        # Glowing Interactive CTA Button
        btn_w, btn_h = 580, 68
        btn_x = 960 - btn_w // 2
        btn_y = title_y + 160
        
        pulse_btn = max(0, int(6 * math.sin(progress * 12)))
        draw.rounded_rectangle([btn_x - pulse_btn, btn_y - pulse_btn, 
                                btn_x + btn_w + pulse_btn, btn_y + btn_h + pulse_btn], 
                               radius=34, fill=(253, 184, 39, 65))
        draw.rounded_rectangle([btn_x, btn_y, btn_x + btn_w, btn_y + btn_h], 
                               radius=34, fill=(253, 184, 39), outline=(255, 255, 255), width=2)
        draw.text((btn_x + 55, btn_y + 15), "START YOUR PREP — GET STARTED FREE →", font=font_med_b, fill=(14, 20, 32))
        
        # Web Link
        draw.text((960 - 75, btn_y + 85), "prep404.com", font=font_mono_s, fill=(160, 180, 210))

    frame_np = np.array(canvas)
    writer.append_data(frame_np)
    
    if frame_idx % 60 == 0 or frame_idx == TOTAL_FRAMES - 1:
        print(f"Rendered frame {frame_idx + 1} / {TOTAL_FRAMES} ({sec:.1f}s)")

writer.close()
print("Raw lively video rendered successfully.")

# Mux lively audio
ffmpeg_exe = imageio_ffmpeg.get_ffmpeg_exe()
print("Muxing lively audio...")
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
    print(f"Final Lively Video Created: {final_video_path}")
    print(f"File Size: {os.path.getsize(final_video_path):,} bytes")
    shutil.copy2(final_video_path, os.path.join(dl_dir, 'prep404_lively_mascot_promo.mp4'))
    if os.path.exists(temp_video_path):
        os.remove(temp_video_path)
else:
    print("FFmpeg error:", res.stderr)
