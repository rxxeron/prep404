import os
import math
import shutil
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
import imageio
import imageio_ffmpeg

out_dir = r'D:\Prep404\mascot_exports'
dl_dir  = r'C:\Users\User\Downloads'
mascot_tight_path  = os.path.join(out_dir, 'mascot_standalone_tight.png')
mascot_swirls_path = os.path.join(out_dir, 'mascot_with_swirls_tight.png')
audio_path         = os.path.join(out_dir, 'duolingo_promo_audio.wav')
temp_video_path    = os.path.join(out_dir, 'temp_duolingo_no_audio.mp4')
final_video_path   = os.path.join(out_dir, 'prep404_duolingo_style_promo.mp4')

im_mascot = Image.open(mascot_tight_path).convert('RGBA')
im_swirls = Image.open(mascot_swirls_path).convert('RGBA')

# Fonts
font_huge   = ImageFont.truetype(r'C:\Windows\Fonts\impact.ttf', 84)
font_large  = ImageFont.truetype(r'C:\Windows\Fonts\segoeuib.ttf', 44)
font_med_b  = ImageFont.truetype(r'C:\Windows\Fonts\segoeuib.ttf', 30)
font_med    = ImageFont.truetype(r'C:\Windows\Fonts\segoeui.ttf', 24)
font_small  = ImageFont.truetype(r'C:\Windows\Fonts\segoeuib.ttf', 20)
font_mono_l = ImageFont.truetype(r'C:\Windows\Fonts\consola.ttf', 46)
font_mono_s = ImageFont.truetype(r'C:\Windows\Fonts\consola.ttf', 24)
font_speech_b = ImageFont.truetype(r'C:\Windows\Fonts\segoeuib.ttf', 24)
font_speech   = ImageFont.truetype(r'C:\Windows\Fonts\segoeuib.ttf', 22)

W, H = 1920, 1080
FPS = 30
TOTAL_FRAMES = 480 # 16.0 seconds

# Fixed random stars
np.random.seed(999)
NUM_STARS = 140
star_x = np.random.uniform(0, W, NUM_STARS)
star_y = np.random.uniform(0, H, NUM_STARS)
star_r = np.random.uniform(1.0, 2.8, NUM_STARS)
star_alpha = np.random.uniform(80, 240, NUM_STARS)
star_speed = np.random.uniform(0.3, 0.9, NUM_STARS)

def ease_out_cubic(x):
    return 1 - pow(1 - max(0.0, min(1.0, x)), 3)

def ease_out_back(x):
    c1 = 1.70158
    c3 = c1 + 1
    x = max(0.0, min(1.0, x))
    return 1 + c3 * pow(x - 1, 3) + c1 * pow(x - 1, 2)

# Dynamic Rigged Mascot Renderer with Lip-Sync, Eye States, and Stride
def render_mascot_actor(
    base_img,
    walk_phase=0.0,
    beak_open=0.0,
    eye_mode='normal',
    target_h=700
):
    scale = target_h / float(base_img.height)
    target_w = int(base_img.width * scale)
    img = base_img.resize((target_w, target_h), Image.Resampling.LANCZOS).copy()
    draw = ImageDraw.Draw(img, 'RGBA')
    
    bx = int(550 * scale)
    by = int(290 * scale)
    eye_lx = int(445 * scale)
    eye_ly = int(225 * scale)
    eye_rx = int(515 * scale)
    eye_ry = int(235 * scale)
    
    # 1. Beak Lip-Sync (mouth cavity opening & lower beak drop)
    if beak_open > 0.05:
        open_h = int(beak_open * 22 * scale)
        mouth_pts = [
            (bx - int(30 * scale), by - int(5 * scale)),
            (bx + int(35 * scale), by + int(5 * scale)),
            (bx + int(10 * scale), by + open_h + int(15 * scale)),
            (bx - int(25 * scale), by + open_h + int(8 * scale))
        ]
        draw.polygon(mouth_pts, fill=(80, 20, 30, 255), outline=(0, 0, 0, 255))
        lower_beak = [
            (bx - int(25 * scale), by + open_h + int(8 * scale)),
            (bx + int(15 * scale), by + open_h + int(15 * scale)),
            (bx + int(45 * scale), by + open_h + int(28 * scale)),
            (bx - int(20 * scale), by + open_h + int(24 * scale))
        ]
        draw.polygon(lower_beak, fill=(245, 166, 35, 255), outline=(0, 0, 0, 255))

    # 2. Eye Modes (Duolingo signature styles)
    if eye_mode == 'laser_glow':
        for eye_x, eye_y in [(eye_lx, eye_ly), (eye_rx, eye_ry)]:
            draw.ellipse([eye_x - 18, eye_y - 16, eye_x + 18, eye_y + 16], fill=(0, 210, 211, 150))
            draw.ellipse([eye_x - 11, eye_y - 10, eye_x + 11, eye_y + 10], fill=(0, 255, 255, 230))
            draw.ellipse([eye_x - 5, eye_y - 4, eye_x + 5, eye_y + 4], fill=(255, 255, 255, 255))
    elif eye_mode == 'shocked':
        for eye_x, eye_y in [(eye_lx, eye_ly), (eye_rx, eye_ry)]:
            draw.ellipse([eye_x - 16, eye_y - 16, eye_x + 16, eye_y + 16], fill=(255, 255, 255, 255), outline=(0, 0, 0, 255), width=2)
            draw.ellipse([eye_x - 6, eye_y - 6, eye_x + 6, eye_y + 6], fill=(20, 20, 40, 255))
    elif eye_mode == 'wink':
        draw.arc([eye_lx - 12, eye_ly - 8, eye_lx + 12, eye_ly + 8], start=180, end=360, fill=(0, 0, 0, 255), width=3)
        draw.ellipse([eye_rx - 10, eye_ry - 10, eye_rx + 10, eye_ry + 10], fill=(255, 255, 255, 255))
        draw.ellipse([eye_rx - 4, eye_ry - 4, eye_rx + 4, eye_ry + 4], fill=(0, 0, 0, 255))

    # 3. Walking Dynamics (Stride bounce, tilt, squash & stretch)
    if walk_phase != 0.0:
        bounce = -abs(math.sin(walk_phase)) * 28.0
        impact = 1.0 - abs(math.sin(walk_phase))
        scale_y = 1.0 - impact * 0.06 + (1 - impact) * 0.04
        scale_x = 1.0 / scale_y
        tilt_deg = math.sin(walk_phase) * 6.0
        
        sw = int(img.width * scale_x)
        sh = int(img.height * scale_y)
        img = img.resize((sw, sh), Image.Resampling.LANCZOS)
        img = img.rotate(tilt_deg, resample=Image.Resampling.BICUBIC, expand=True)
        return img, bounce

    return img, 0.0

def draw_speech_bubble(draw, title, lines, x, y, w, h, tail_x, tail_y, progress=1.0, alert=False):
    if progress <= 0: return
    scale = min(1.0, progress * 1.25)
    bw, bh = int(w * scale), int(h * scale)
    bx, by = x, y + int(h * (1 - scale))
    
    border_col = (255, 71, 87) if alert else (253, 184, 39)
    bg_col = (35, 18, 25, 245) if alert else (22, 33, 51, 245)
    
    draw.rounded_rectangle([bx, by, bx + bw, by + bh], radius=18, fill=bg_col, outline=border_col, width=3)
    if scale > 0.8:
        # Tail
        tx = bx + int(bw * 0.3)
        draw.polygon([(tx, by + bh), (tx + 24, by + bh), (tail_x, tail_y)], fill=bg_col)
        draw.line([(tx, by + bh), (tail_x, tail_y)], fill=border_col, width=3)
        draw.line([(tx + 24, by + bh), (tail_x, tail_y)], fill=border_col, width=3)
        
        # Content
        draw.text((bx + 20, by + 14), title, font=font_speech_b, fill=border_col)
        curr_y = by + 48
        for l in lines:
            draw.text((bx + 20, curr_y), l, font=font_speech, fill=(255, 255, 255))
            curr_y += 30

def draw_laser_beam(draw, sx, sy, tx, ty, col=(0, 210, 211), width=6):
    draw.line([(sx, sy), (tx, ty)], fill=(col[0], col[1], col[2], 90), width=width + 12)
    draw.line([(sx, sy), (tx, ty)], fill=(col[0], col[1], col[2], 180), width=width + 5)
    draw.line([(sx, sy), (tx, ty)], fill=(255, 255, 255, 255), width=width)
    for i in range(12):
        angle = i * (math.pi / 6)
        dx = tx + math.cos(angle) * 22
        dy = ty + math.sin(angle) * 22
        draw.line([(tx, ty), (dx, dy)], fill=(253, 184, 39, 230), width=2)

def draw_speed_lines(draw, center_x, center_y, intensity=1.0):
    for i in range(36):
        angle = i * (math.pi / 18)
        r_inner = 350 + np.random.uniform(0, 80)
        r_outer = 1100
        x1 = center_x + math.cos(angle) * r_inner
        y1 = center_y + math.sin(angle) * r_inner
        x2 = center_x + math.cos(angle) * r_outer
        y2 = center_y + math.sin(angle) * r_outer
        draw.line([(x1, y1), (x2, y2)], fill=(255, 255, 255, int(70 * intensity)), width=np.random.randint(2, 5))

base_bg = Image.new('RGB', (W, H), (14, 20, 32))
writer = imageio.get_writer(temp_video_path, fps=FPS, codec='libx264', quality=9, pixelformat='yuv420p', macro_block_size=1)

print(f"Rendering {TOTAL_FRAMES} Duolingo-style promo frames...")

for frame_idx in range(TOTAL_FRAMES):
    sec = frame_idx / FPS
    canvas = base_bg.copy()
    draw = ImageDraw.Draw(canvas, 'RGBA')
    
    # Background starry drift
    for i in range(NUM_STARS):
        sx_pos = (star_x[i] + star_speed[i] * frame_idx * 1.5) % W
        sy_pos = star_y[i]
        twinkle = int(star_alpha[i] * (0.65 + 0.35 * math.sin(frame_idx * 0.12 + i)))
        r = star_r[i]
        draw.ellipse([sx_pos - r, sy_pos - r, sx_pos + r, sy_pos + r], fill=(210, 230, 255, twinkle))

    # =========================================================================
    # SCENE 1 (0.0s – 3.2s, Frames 0–95): The Menacing "Duolingo Stare" Peek
    # =========================================================================
    if frame_idx < 95:
        # Mascot head slowly rises from bottom
        peek_prog = ease_out_cubic(min(1.0, frame_idx / 45.0))
        m_y = int(980 - peek_prog * 420)
        m_x = 760
        
        # Eyes laser glow after frame 35
        eye_mode = 'laser_glow' if frame_idx > 35 else 'normal'
        
        # Beak lip-sync talking
        beak_open = abs(math.sin(frame_idx * 0.8)) if frame_idx > 40 else 0.0
        
        m_img, _ = render_mascot_actor(im_mascot, beak_open=beak_open, eye_mode=eye_mode, target_h=750)
        canvas.paste(m_img, (m_x, m_y), m_img)
        
        # Red warning banner at top
        draw.rectangle([0, 0, W, 80], fill=(255, 71, 87, 220))
        draw.text((360, 22), "⚠️ ALERT: ADMISSION PREP INACTIVITY DETECTED", font=font_med_b, fill=(255, 255, 255))
        
        # Comic Dialogue Bubble
        if frame_idx > 40:
            b_prog = min(1.0, (frame_idx - 40) / 15.0)
            draw_speech_bubble(draw, "PATHFINDER PHOENIX:", 
                               ["I SAW YOU CLOSING YOUR ADMISSION STUDY TAB.",
                                "Did you think NSU & BRACU tests pass themselves?!"],
                               180, 240, 720, 150, m_x + 120, m_y + 120, b_prog, alert=True)
            
        # Dramatic Laser Eyes beaming forward
        if frame_idx > 48:
            for ex in [m_x + 335, m_x + 390]:
                ey = m_y + 175
                draw.line([(ex, ey), (ex - 800, ey - 300)], fill=(0, 255, 255, 140), width=6)
                draw.line([(ex, ey), (ex - 800, ey - 300)], fill=(255, 255, 255, 220), width=3)

    # =========================================================================
    # SCENE 2 (3.2s – 6.5s, Frames 95–195): Stomping Walk & Kicking the 404 Error
    # =========================================================================
    elif frame_idx < 195:
        progress = (frame_idx - 95) / 100.0
        
        # Screen shake on footfalls!
        shake_x = int(math.sin(frame_idx * 1.5) * 6) if (frame_idx % 12 < 4) else 0
        shake_y = int(math.cos(frame_idx * 1.5) * 4) if (frame_idx % 12 < 4) else 0
        
        # Mascot walking in from left
        walk_prog = ease_out_cubic(min(1.0, (frame_idx - 95) / 50.0))
        m_x = int(-200 + walk_prog * 680) + shake_x
        walk_phase = (frame_idx / 8.0) * (2 * math.pi) if frame_idx < 155 else 0.0
        
        beak_open = abs(math.sin(frame_idx * 0.9)) if frame_idx > 130 else 0.0
        eye_mode = 'shocked' if 120 <= frame_idx < 160 else 'normal'
        
        m_img, bounce = render_mascot_actor(im_mascot, walk_phase=walk_phase, beak_open=beak_open, 
                                             eye_mode=eye_mode, target_h=720)
        m_y = int(220 + bounce) + shake_y
        canvas.paste(m_img, (m_x, m_y), m_img)
        
        # Footfall dust puffs
        if walk_phase != 0.0 and abs(math.sin(walk_phase)) > 0.7:
            fx = m_x + int(m_img.width * 0.45)
            fy = m_y + m_img.height - 20
            draw.ellipse([fx - 15, fy - 8, fx + 15, fy + 8], fill=(253, 184, 39, 140))
            
        # The Red Error 404 Box
        card_x, card_y = 1120, 320
        if frame_idx < 160:
            draw.rounded_rectangle([card_x, card_y, card_x + 640, card_y + 220], radius=18, 
                                   fill=(35, 18, 25, 240), outline=(255, 71, 87), width=3)
            draw.text((card_x + 30, card_y + 30), "ERROR 404: PREPARATION NOT FOUND", font=font_mono_l, fill=(255, 71, 87))
            draw.text((card_x + 30, card_y + 110), "Status: 0 Mock Tests Taken Today.", font=font_med_b, fill=(255, 255, 255))
            draw.text((card_x + 30, card_y + 155), "Chance of getting into NSU/BRACU: DROPPING...", font=font_med, fill=(200, 180, 190))
        else:
            # The KICK! Box flies off-screen with motion blur!
            kick_prog = (frame_idx - 160) / 35.0
            fly_x = card_x + int(kick_prog * 900)
            fly_y = card_y - int(kick_prog * 400)
            rot_deg = int(kick_prog * 180)
            
            # Comic *WHACK!* impact star
            draw.text((m_x + m_img.width - 40, m_y + 300), "💥 *WHACK!*", font=font_huge, fill=(253, 184, 39))
            
        # Mascot Explains
        if frame_idx > 125:
            draw_speech_bubble(draw, "PATHFINDER PHOENIX:", 
                               ["A 404 IN YOUR STUDY SCHEDULE?!", 
                                "ABSOLUTELY NOT ON MY WATCH! WATCH THIS!"],
                               m_x + 380, 110, 580, 130, m_x + 240, m_y + 150, 1.0, alert=True)

    # =========================================================================
    # SCENE 3 (6.5s – 10.0s, Frames 195–295): The Hype Professor (Speed-Lines!)
    # =========================================================================
    elif frame_idx < 295:
        progress = (frame_idx - 195) / 100.0
        
        # Anime Speed Lines radiating from center!
        draw_speed_lines(draw, 1400, 540, intensity=0.75)
        
        # Mascot in teaching stance with glowing compass on right
        m_x = 980
        beak_open = abs(math.sin(frame_idx * 0.95))
        m_img, _ = render_mascot_actor(im_swirls, beak_open=beak_open, eye_mode='normal', target_h=780)
        m_y = 160 + int(math.sin(frame_idx * 0.2) * 10)
        canvas.paste(m_img, (m_x, m_y), m_img)
        
        beak_x = m_x + int(m_img.width * 0.45)
        beak_y = m_y + int(m_img.height * 0.25)
        compass_x = m_x + int(m_img.width * 0.38)
        compass_y = m_y + int(m_img.height * 0.52)
        
        # Left Content: Interactive Syllabus & Universities
        tx = 120
        draw.text((tx, 140), "PREP 404 • NO EXCUSES ENGINE", font=font_huge, fill=(253, 184, 39))
        draw.text((tx, 245), "FAILURE NOT FOUND • FIND YOUR PATH", font=font_large, fill=(255, 255, 255))
        
        # Dialogue
        draw_speech_bubble(draw, "PROFESSOR PATHFINDER:", 
                           ["LOOK AT THIS! NSU! BRACU! IUB! AUST! UIU!",
                            "Exact mock exams • Step-by-step KaTeX math • Negative marking calibrated!"],
                           tx, 310, 680, 140, beak_x, beak_y, 1.0)
        
        # Hologram Exam Question Card
        draw.rounded_rectangle([tx, 480, tx + 780, 720], radius=16, fill=(20, 32, 52, 240), outline=(0, 210, 211), width=2)
        draw.text((tx + 25, 505), "Q: Find \\lim_{x \\to 0} \\frac{\\sin(4x)}{x} [NSU/BRACU Pattern]", font=font_med_b, fill=(255, 255, 255))
        draw.text((tx + 25, 555), "Step 1: Apply L'Hôpital / Standard Limit Identity", font=font_med, fill=(160, 180, 210))
        draw.text((tx + 25, 595), "Result: 4 • Step-by-Step KaTeX Explanation Included!", font=font_med_b, fill=(46, 213, 115))
        draw.text((tx + 25, 645), "⚡ Weakness detected in Limits? Custom practice generated instantly!", font=font_small, fill=(253, 184, 39))
        
        # Laser pointer from compass to the question card!
        if frame_idx % 15 < 10:
            draw_laser_beam(draw, compass_x, compass_y, tx + 600, 525, col=(0, 210, 211), width=5)

    # =========================================================================
    # SCENE 4 (10.0s – 13.0s, Frames 295–395): Streak Panic & 1v1 Battle Victory
    # =========================================================================
    elif frame_idx < 395:
        progress = (frame_idx - 295) / 100.0
        
        # Mascot in battle stance
        eye_mode = 'wink' if progress > 0.6 else 'laser_glow'
        beak_open = abs(math.sin(frame_idx * 0.8)) if progress < 0.6 else 0.2
        
        m_img, _ = render_mascot_actor(im_swirls, beak_open=beak_open, eye_mode=eye_mode, target_h=760)
        m_x = 1040
        m_y = 160 + int(math.sin(frame_idx * 0.25) * 12)
        canvas.paste(m_img, (m_x, m_y), m_img)
        
        beak_x = m_x + int(m_img.width * 0.45)
        beak_y = m_y + int(m_img.height * 0.25)
        compass_x = m_x + int(m_img.width * 0.38)
        compass_y = m_y + int(m_img.height * 0.52)
        
        # Battle Arena
        lx = 140
        draw.text((lx, 130), "⚔️ LIVE 1v1 BATTLE ROOMS", font=font_huge, fill=(255, 71, 87))
        
        # Dialogue
        draw_speech_bubble(draw, "PATHFINDER PHOENIX:", 
                           ["DEFEND YOUR 14-DAY STREAK!",
                            "Never study alone — crush peer candidates and claim Omega Tier!"],
                           lx, 230, 680, 130, beak_x, beak_y, 1.0)
        
        # Battle Arena Card
        draw.rounded_rectangle([lx, 390, lx + 840, 640], radius=20, fill=(20, 30, 48, 245), outline=(255, 71, 87), width=3)
        
        # Contestants
        draw.text((lx + 40, 420), "YOU (Candidate #404)", font=font_med_b, fill=(0, 210, 211))
        draw.text((lx + 40, 470), "STREAK 🔥 14 DAYS", font=font_small, fill=(253, 184, 39))
        draw.text((lx + 40, 515), "98%", font=font_huge, fill=(253, 184, 39))
        draw.text((lx + 40, 595), "VICTORY! +500 XP EARNED", font=font_med_b, fill=(46, 213, 115))
        
        draw.text((lx + 390, 490), "VS", font=font_huge, fill=(255, 255, 255))
        
        draw.text((lx + 540, 420), "RIVAL CANDIDATE", font=font_med_b, fill=(200, 210, 230))
        draw.text((lx + 540, 470), "STREAK 🔥 3 DAYS", font=font_small, fill=(160, 170, 190))
        draw.text((lx + 540, 515), "84%", font=font_huge, fill=(160, 170, 190))
        draw.text((lx + 540, 595), "DEFEATED", font=font_med_b, fill=(255, 71, 87))
        
        # Rapid Laser Barrage at 320..350
        if 320 <= frame_idx < 350:
            draw_laser_beam(draw, compass_x, compass_y, lx + 650, 520, col=(0, 255, 255), width=7)

    # =========================================================================
    # SCENE 5 (13.0s – 16.0s, Frames 395–480): The Victory Flex & Direct Call to Action
    # =========================================================================
    else:
        progress = (frame_idx - 395) / 85.0
        
        # Mascot center stage, flapping wings & dancing!
        dance_y = -abs(math.sin(frame_idx * 0.35)) * 30
        beak_open = abs(math.sin(frame_idx * 0.7))
        
        m_img, _ = render_mascot_actor(im_swirls, beak_open=beak_open, eye_mode='wink', target_h=600)
        m_x = 960 - m_img.width // 2
        m_y = int(50 + dance_y)
        canvas.paste(m_img, (m_x, m_y), m_img)
        
        # Confetti showers
        for c_i in range(50):
            c_x = (c_i * 39 + frame_idx * 8) % W
            c_y = (c_i * 27 + frame_idx * 14) % H
            c_col = [(253, 184, 39), (0, 210, 211), (255, 71, 87), (46, 213, 115)][c_i % 4]
            draw.ellipse([c_x - 4, c_y - 4, c_x + 4, c_y + 4], fill=c_col)
            
        # Final Speech
        draw_speech_bubble(draw, "PATHFINDER PHOENIX:", 
                           ["Failure Not Found. Your dream campus is waiting!",
                            "Stop making excuses — join Prep404 right now!"],
                           560, 480, 800, 115, m_x + 300, m_y + 240, 1.0)
        
        # Giant Branding
        draw.text((740, 620), "PREP 404", font=font_huge, fill=(255, 255, 255))
        draw.text((640, 715), "FAILURE NOT FOUND • FIND YOUR PATH", font=font_large, fill=(253, 184, 39))
        
        # Massive Pulsing CTA Button
        btn_w, btn_h = 620, 72
        btn_x = 960 - btn_w // 2
        btn_y = 780
        pulse = max(0, int(6 * math.sin(progress * 14)))
        
        draw.rounded_rectangle([btn_x - pulse, btn_y - pulse, btn_x + btn_w + pulse, btn_y + btn_h + pulse], 
                               radius=36, fill=(253, 184, 39, 70))
        draw.rounded_rectangle([btn_x, btn_y, btn_x + btn_w, btn_y + btn_h], 
                               radius=36, fill=(253, 184, 39), outline=(255, 255, 255), width=3)
        draw.text((btn_x + 60, btn_y + 16), "START YOUR PREPARATION FREE →", font=font_med_b, fill=(14, 20, 32))
        
        draw.text((960 - 75, btn_y + 90), "prep404.com", font=font_mono_s, fill=(160, 180, 210))

    frame_np = np.array(canvas)
    writer.append_data(frame_np)
    
    if frame_idx % 60 == 0 or frame_idx == TOTAL_FRAMES - 1:
        print(f"Rendered frame {frame_idx + 1} / {TOTAL_FRAMES} ({sec:.1f}s)")

writer.close()
print("Raw video complete:", temp_video_path)

# Mux audio
ffmpeg_exe = imageio_ffmpeg.get_ffmpeg_exe()
print("Muxing audio track with ffmpeg...")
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
    print(f"Final Duolingo-style MP4 Video created: {final_video_path}")
    print(f"File size: {os.path.getsize(final_video_path):,} bytes")
    shutil.copy2(final_video_path, os.path.join(dl_dir, 'prep404_duolingo_style_promo.mp4'))
    if os.path.exists(temp_video_path):
        os.remove(temp_video_path)
else:
    print("FFmpeg error:", res.stderr)
