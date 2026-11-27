import os
import math
import subprocess
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter

def render_cinematic_merge_video():
    W, H = 1920, 1080
    FPS = 30
    TOTAL_FRAMES = 180  # 6.0 seconds
    COLLISION_FRAME = 55  # 1.83 seconds (Exact impact)
    
    # Paths
    banner_path = r'D:\Prep404\prep404_cinematic_banner.jpg'
    audio_path = r'D:\Prep404\cinematic_merge_audio.wav'
    output_video_path = r'D:\Prep404\prep404_cinematic_merge.mp4'
    temp_video_path = r'D:\Prep404\temp_cinematic_video.mp4'
    ffmpeg_exe = r'C:\Users\User\AppData\Local\Python\pythoncore-3.14-64\Lib\site-packages\imageio_ffmpeg\binaries\ffmpeg-win-x86_64-v7.1.exe'
    
    # Load and prepare banner
    print("Loading and preparing assets...")
    orig_banner = Image.open(banner_path).convert('RGBA')
    banner_full = orig_banner.resize((W, H), Image.Resampling.LANCZOS)
    
    # Clean cosmic nebula background (soft ambient plate for pre-merge)
    nebula_bg = banner_full.filter(ImageFilter.GaussianBlur(70))
    # Slightly dim nebula for higher contrast during text flight
    dimmer = Image.new('RGBA', (W, H), (6, 10, 20, 90))
    nebula_bg = Image.alpha_composite(nebula_bg, dimmer)
    
    # Fonts
    font_hero = ImageFont.truetype(r'C:\Windows\Fonts\bahnschrift.ttf', 155)
    font_sub_bold = ImageFont.truetype(r'C:\Windows\Fonts\bahnschrift.ttf', 44)
    font_sub_light = ImageFont.truetype(r'C:\Windows\Fonts\segoeui.ttf', 24)
    font_badge = ImageFont.truetype(r'C:\Windows\Fonts\bahnschrift.ttf', 20)
    font_mono_rec = ImageFont.truetype(r'C:\Windows\Fonts\consola.ttf', 18)
    
    # Target coordinates for text merge
    # "PREP" width and "404" width
    bbox_prep = font_hero.getbbox("PREP")
    prep_w = bbox_prep[2] - bbox_prep[0]
    bbox_404 = font_hero.getbbox("404")
    c404_w = bbox_404[2] - bbox_404[0]
    
    gap = 20
    total_title_w = prep_w + gap + c404_w
    target_center_x = W // 2
    target_y = H // 2 - 40
    
    target_prep_x = target_center_x - (total_title_w // 2)
    target_404_x = target_prep_x + prep_w + gap
    
    # Pre-render text sprites with glow for fast, ultra-smooth compositing
    def create_text_sprite(text, text_color, glow_color, font):
        pad = 60
        bbox = font.getbbox(text)
        tw = bbox[2] - bbox[0]
        th = bbox[3] - bbox[1]
        sw, sh = tw + pad * 2, th + pad * 2
        
        # Glow layer
        glow_img = Image.new('RGBA', (sw, sh), (0, 0, 0, 0))
        g_draw = ImageDraw.Draw(glow_img)
        # Multi-pass glow
        for off in [8, 5, 3]:
            g_draw.text((pad, pad - bbox[1]), text, font=font, fill=glow_color)
        glow_img = glow_img.filter(ImageFilter.GaussianBlur(14))
        
        # Solid text on top
        txt_img = Image.new('RGBA', (sw, sh), (0, 0, 0, 0))
        t_draw = ImageDraw.Draw(txt_img)
        # Drop shadow
        t_draw.text((pad + 4, pad - bbox[1] + 4), text, font=font, fill=(0, 0, 0, 180))
        # Main text
        t_draw.text((pad, pad - bbox[1]), text, font=font, fill=text_color)
        
        sprite = Image.alpha_composite(glow_img, txt_img)
        return sprite, pad
    
    prep_sprite, pad_prep = create_text_sprite("PREP", (240, 255, 255, 255), (0, 220, 255, 140), font_hero)
    c404_sprite, pad_404 = create_text_sprite("404", (255, 240, 200, 255), (255, 140, 0, 160), font_hero)
    
    # Micro Starfield Setup
    np.random.seed(404)
    NUM_STARS = 100
    star_x = np.random.uniform(0, W, NUM_STARS)
    star_y = np.random.uniform(0, H, NUM_STARS)
    star_r = np.random.uniform(1.0, 2.5, NUM_STARS)
    star_speed = np.random.uniform(0.3, 1.2, NUM_STARS)
    
    # Blast particles setup (triggered at COLLISION_FRAME)
    NUM_PARTICLES = 130
    p_angles = np.random.uniform(0, 2 * math.pi, NUM_PARTICLES)
    p_speeds = np.random.uniform(12, 45, NUM_PARTICLES)
    p_sizes = np.random.uniform(2.5, 6.0, NUM_PARTICLES)
    p_colors = []
    for i in range(NUM_PARTICLES):
        if np.random.rand() > 0.45:
            # Gold / Amber
            p_colors.append((255, np.random.randint(180, 240), np.random.randint(20, 80)))
        else:
            # Cyan / Ice Blue
            p_colors.append((np.random.randint(40, 120), np.random.randint(220, 255), 255))
            
    # Open FFmpeg pipe for high-performance direct rendering
    print("Initializing FFmpeg raw video stream...")
    ffmpeg_cmd = [
        ffmpeg_exe,
        '-y',
        '-f', 'rawvideo',
        '-vcodec', 'rawvideo',
        '-s', f'{W}x{H}',
        '-pix_fmt', 'rgb24',
        '-r', str(FPS),
        '-i', '-',
        '-c:v', 'libx264',
        '-preset', 'fast',
        '-crf', '18',
        '-pix_fmt', 'yuv420p',
        temp_video_path
    ]
    
    pipe = subprocess.Popen(ffmpeg_cmd, stdin=subprocess.PIPE)
    
    print(f"Rendering {TOTAL_FRAMES} frames ({TOTAL_FRAMES/FPS:.1f}s)...")
    
    for f in range(TOTAL_FRAMES):
        # 1. Base Canvas & Starfield
        # Ken Burns slow cinematic push-in (1.00 -> 1.05)
        zoom = 1.0 + 0.05 * (f / TOTAL_FRAMES)
        
        # Decide base layer: Nebula during intro, blend to banner at collision
        if f < COLLISION_FRAME:
            frame_bg = nebula_bg.copy()
        else:
            # Banner emerges at collision with quick flash decay
            merge_prog = min(1.0, (f - COLLISION_FRAME) / 10.0)
            frame_bg = Image.blend(nebula_bg, banner_full, merge_prog)
            
        # Draw moving stars
        draw = ImageDraw.Draw(frame_bg, 'RGBA')
        for i in range(NUM_STARS):
            sx = (star_x[i] + star_speed[i] * f * 1.8) % W
            sy = star_y[i]
            twinkle = int(140 + 100 * math.sin(f * 0.15 + i))
            r = star_r[i]
            draw.ellipse([sx - r, sy - r, sx + r, sy + r], fill=(210, 235, 255, twinkle))
            
        # 2. Cinematic HUD Corner Accents
        hud_bracket = 40
        hud_pad = 42
        hud_col = (90, 125, 170, 120)
        # Corners
        draw.line([(hud_pad, hud_pad), (hud_pad + hud_bracket, hud_pad)], fill=hud_col, width=2)
        draw.line([(hud_pad, hud_pad), (hud_pad, hud_pad + hud_bracket)], fill=hud_col, width=2)
        draw.line([(W - hud_pad - hud_bracket, hud_pad), (W - hud_pad, hud_pad)], fill=hud_col, width=2)
        draw.line([(W - hud_pad, hud_pad), (W - hud_pad, hud_pad + hud_bracket)], fill=hud_col, width=2)
        draw.line([(hud_pad, H - hud_pad), (hud_pad + hud_bracket, H - hud_pad)], fill=hud_col, width=2)
        draw.line([(hud_pad, H - hud_pad - hud_bracket), (hud_pad, H - hud_pad)], fill=hud_col, width=2)
        draw.line([(W - hud_pad - hud_bracket, H - hud_pad), (W - hud_pad, H - hud_pad)], fill=hud_col, width=2)
        draw.line([(W - hud_pad, H - hud_pad - hud_bracket), (W - hud_pad, H - hud_pad)], fill=hud_col, width=2)
        
        # 4K REC indicator top-right
        rec_dot_color = (255, 75, 75, 240) if (f // 15) % 2 == 0 else (120, 40, 40, 160)
        draw.ellipse([W - hud_pad - 195, hud_pad + 6, W - hud_pad - 181, hud_pad + 20], fill=rec_dot_color)
        draw.text((W - hud_pad - 172, hud_pad + 3), "4K • PREP404", font=font_mono_rec, fill=(200, 220, 245, 180))

        # ---------------------------------------------------------------------
        # PHASE A: THE CINEMATIC ENTRY (Frames 0 to 55)
        # ---------------------------------------------------------------------
        if f < COLLISION_FRAME:
            # Ease-in progression (accelerating toward collision)
            # Starts moving noticeably from frame 15
            if f >= 10:
                t_norm = (f - 10) / (COLLISION_FRAME - 10)
                # Aggressive ease-in cubic / quartic
                ease_prog = pow(t_norm, 2.6)
                
                # "PREP" enters from far left (-700 -> target_prep_x)
                start_prep_x = -700
                cur_prep_x = start_prep_x + (target_prep_x - start_prep_x) * ease_prog
                cur_prep_y = target_y - (1.0 - ease_prog) * 45  # Slight swoop down
                
                # "404" enters from far right (W + 700 -> target_404_x)
                start_404_x = W + 700
                cur_404_x = start_404_x + (target_404_x - start_404_x) * ease_prog
                cur_404_y = target_y + (1.0 - ease_prog) * 45  # Slight swoop up
                
                # Motion blur ghosts (trailing behind each half)
                num_ghosts = 3
                for g_idx in range(num_ghosts, 0, -1):
                    ghost_prog = max(0.0, ease_prog - g_idx * 0.045)
                    gx_prep = start_prep_x + (target_prep_x - start_prep_x) * ghost_prog
                    gy_prep = target_y - (1.0 - ghost_prog) * 45
                    gx_404 = start_404_x + (target_404_x - start_404_x) * ghost_prog
                    gy_404 = target_y + (1.0 - ghost_prog) * 45
                    
                    alpha_factor = (0.28 / (g_idx + 1))
                    
                    # Tinted ghost paste
                    frame_bg.paste(prep_sprite, (int(gx_prep - pad_prep), int(gy_prep - pad_prep)), prep_sprite)
                    frame_bg.paste(c404_sprite, (int(gx_404 - pad_404), int(gy_404 - pad_404)), c404_sprite)
                
                # Paste solid hero sprites
                frame_bg.paste(prep_sprite, (int(cur_prep_x - pad_prep), int(cur_prep_y - pad_prep)), prep_sprite)
                frame_bg.paste(c404_sprite, (int(cur_404_x - pad_404), int(cur_404_y - pad_404)), c404_sprite)
                
                # Energy arcs / Lightning sparks jumping between them as they close in
                if t_norm > 0.45:
                    arc_draw = ImageDraw.Draw(frame_bg, 'RGBA')
                    num_arcs = int((t_norm - 0.45) * 8)
                    for _ in range(num_arcs):
                        x1 = cur_prep_x + prep_w
                        y1 = cur_prep_y + 60 + np.random.uniform(-40, 40)
                        x2 = cur_404_x
                        y2 = cur_404_y + 60 + np.random.uniform(-40, 40)
                        mid_x = (x1 + x2) / 2 + np.random.uniform(-30, 30)
                        mid_y = (y1 + y2) / 2 + np.random.uniform(-30, 30)
                        arc_draw.line([(x1, y1), (mid_x, mid_y), (x2, y2)], fill=(180, 240, 255, 210), width=2)
                        arc_draw.line([(x1, y1), (mid_x, mid_y), (x2, y2)], fill=(255, 255, 255, 255), width=1)

        # ---------------------------------------------------------------------
        # PHASE B: THE TITANIC IMPACT & MERGE (Frames 55 to 80)
        # ---------------------------------------------------------------------
        else:
            frames_since_collision = f - COLLISION_FRAME
            
            # 1. SCREEN SHAKE (Violent camera tremor with exponential decay)
            if frames_since_collision < 24:
                decay = math.exp(-frames_since_collision / 6.0)
                shake_x = int(math.sin(frames_since_collision * 1.9) * 26 * decay)
                shake_y = int(math.cos(frames_since_collision * 2.4) * 18 * decay)
                # Shift canvas
                shifted = Image.new('RGBA', (W, H), (8, 12, 22, 255))
                shifted.paste(frame_bg, (shake_x, shake_y))
                frame_bg = shifted
            
            overlay = Image.new('RGBA', (W, H), (0, 0, 0, 0))
            o_draw = ImageDraw.Draw(overlay)
            
            # 2. RADIAL SHOCKWAVE EXPANSION
            if frames_since_collision < 32:
                # Shockwave expands from collision center
                sw_prog = frames_since_collision / 32.0
                sw_rad = int(pow(sw_prog, 0.7) * 1100)
                sw_alpha = int((1.0 - sw_prog) * 230)
                
                # Outer cyan wave
                o_draw.ellipse([target_center_x - sw_rad, target_y + 50 - sw_rad,
                                target_center_x + sw_rad, target_y + 50 + sw_rad],
                               outline=(0, 220, 255, sw_alpha), width=max(2, int(8 * (1 - sw_prog))))
                
                # Inner gold secondary wave
                sw_rad_gold = int(sw_rad * 0.8)
                o_draw.ellipse([target_center_x - sw_rad_gold, target_y + 50 - sw_rad_gold,
                                target_center_x + sw_rad_gold, target_y + 50 + sw_rad_gold],
                               outline=(255, 180, 40, int(sw_alpha * 0.9)), width=max(2, int(6 * (1 - sw_prog))))
            
            # 3. WHITE-HOT EXPLOSIVE FLASH BLOOM (first 10 frames after impact)
            if frames_since_collision < 14:
                flash_alpha = int(math.exp(-frames_since_collision / 3.0) * 255)
                # Central blinding core
                flash_r = int(180 + frames_since_collision * 45)
                o_draw.ellipse([target_center_x - flash_r, target_y + 50 - flash_r,
                                target_center_x + flash_r, target_y + 50 + flash_r],
                               fill=(255, 245, 210, flash_alpha))
                # Full-screen ambient flash
                full_flash = Image.new('RGBA', (W, H), (255, 240, 220, int(flash_alpha * 0.45)))
                overlay = Image.alpha_composite(overlay, full_flash)
            
            # 4. EXPLODING RADIAL SPARK PARTICLES
            if frames_since_collision < 40:
                p_time = frames_since_collision / 30.0
                for i in range(NUM_PARTICLES):
                    ang = p_angles[i]
                    spd = p_speeds[i]
                    dist = spd * (1.0 - math.exp(-p_time * 8.0)) * 28
                    
                    px = target_center_x + math.cos(ang) * dist
                    py = target_y + 50 + math.sin(ang) * dist + (p_time ** 2) * 80  # Gravity drop
                    
                    p_alpha = int(max(0, (1.0 - (frames_since_collision / 40.0)) * 240))
                    col = p_colors[i]
                    sz = p_sizes[i] * max(0.4, 1.0 - (frames_since_collision / 40.0))
                    
                    # Particle head
                    o_draw.ellipse([px - sz, py - sz, px + sz, py + sz], fill=(col[0], col[1], col[2], p_alpha))
                    # Particle streak
                    trail_x = px - math.cos(ang) * sz * 3
                    trail_y = py - math.sin(ang) * sz * 3
                    o_draw.line([(trail_x, trail_y), (px, py)], fill=(col[0], col[1], col[2], int(p_alpha * 0.7)), width=2)
            
            # 5. ANAMORPHIC LENS FLARE / LIGHT SWEEP (Sweeps across logo at frames 68 - 105)
            if 12 <= frames_since_collision <= 50:
                sweep_t = (frames_since_collision - 12) / 38.0
                sweep_x = int((target_prep_x - 100) + sweep_t * (total_title_w + 200))
                flare_alpha = int(math.sin(sweep_t * math.pi) * 190)
                
                # Horizontal light beam
                beam_w = 420
                beam_h = 16
                o_draw.ellipse([sweep_x - beam_w, target_y + 40 - beam_h,
                                sweep_x + beam_w, target_y + 40 + beam_h],
                               fill=(255, 255, 255, flare_alpha))
                # Center intense diamond glint
                glint_sz = 35
                o_draw.line([(sweep_x - glint_sz, target_y + 40), (sweep_x + glint_sz, target_y + 40)],
                            fill=(255, 255, 255, flare_alpha), width=3)
                o_draw.line([(sweep_x, target_y + 40 - glint_sz), (sweep_x, target_y + 40 + glint_sz)],
                            fill=(255, 255, 255, flare_alpha), width=3)
            
            # 6. SUBTITLE & BADGE LASER WIPE (Reveals at frame 75+)
            if frames_since_collision >= 18:
                sub_prog = min(1.0, (frames_since_collision - 18) / 25.0)
                sub_alpha = int(sub_prog * 255)
                
                # Subtitle: "FAILURE NOT FOUND • FIND YOUR PATH"
                slogan = "FAILURE NOT FOUND • FIND YOUR PATH"
                bbox_s = font_sub_bold.getbbox(slogan)
                sw = bbox_s[2] - bbox_s[0]
                sx = target_center_x - (sw // 2)
                sy = target_y + 175
                
                # Glowing laser rule below logo
                rule_w = int(sub_prog * (sw + 60))
                o_draw.rounded_rectangle([target_center_x - rule_w // 2, sy - 14,
                                          target_center_x + rule_w // 2, sy - 10],
                                         radius=2, fill=(253, 184, 39, sub_alpha))
                
                # Slogan text with golden glow
                o_draw.text((sx + 2, sy + 2), slogan, font=font_sub_bold, fill=(0, 0, 0, int(sub_alpha * 0.7)))
                o_draw.text((sx, sy), slogan, font=font_sub_bold, fill=(255, 222, 120, sub_alpha))
                
                # Top Pill Badge
                if frames_since_collision >= 28:
                    pill_prog = min(1.0, (frames_since_collision - 28) / 20.0)
                    p_alpha = int(pill_prog * 255)
                    pill_text = "✦ BANGLADESH PRIVATE UNIVERSITY ADMISSION COMPASS ✦"
                    bbox_p = font_badge.getbbox(pill_text)
                    pw = bbox_p[2] - bbox_p[0]
                    px = target_center_x - (pw // 2)
                    py = target_y - 85
                    
                    o_draw.rounded_rectangle([px - 20, py - 6, px + pw + 20, py + 30],
                                             radius=14, fill=(253, 184, 39, int(p_alpha * 0.2)),
                                             outline=(253, 184, 39, int(p_alpha * 0.8)), width=1)
                    o_draw.text((px, py), pill_text, font=font_badge, fill=(255, 210, 80, p_alpha))
            
            frame_bg = Image.alpha_composite(frame_bg, overlay)
            
        # ---------------------------------------------------------------------
        # PHASE C: CINEMATIC OUTRO FADE TO BLACK (Frames 155 to 180)
        # ---------------------------------------------------------------------
        if f >= 155:
            fade_prog = (f - 155) / 25.0
            fade_alpha = int(fade_prog * 255)
            fade_layer = Image.new('RGBA', (W, H), (6, 9, 16, fade_alpha))
            frame_bg = Image.alpha_composite(frame_bg, fade_layer)

        # Convert frame to raw RGB24 and stream to FFmpeg pipe
        raw_bytes = frame_bg.convert('RGB').tobytes()
        pipe.stdin.write(raw_bytes)
        
        if f % 30 == 0 or f == TOTAL_FRAMES - 1:
            print(f"  Frame {f}/{TOTAL_FRAMES} rendered ({f/TOTAL_FRAMES*100:.0f}%)")
            
    pipe.stdin.close()
    pipe.wait()
    print("Video frame generation completed.")
    
    # -------------------------------------------------------------------------
    # Mux with Cinematic Audio
    # -------------------------------------------------------------------------
    print("Muxing video with cinematic audio track...")
    mux_cmd = [
        ffmpeg_exe,
        '-y',
        '-i', temp_video_path,
        '-i', audio_path,
        '-c:v', 'copy',
        '-c:a', 'aac',
        '-b:a', '192k',
        '-shortest',
        output_video_path
    ]
    subprocess.run(mux_cmd, check=True)
    
    # Clean up temp video
    if os.path.exists(temp_video_path):
        os.remove(temp_video_path)
        
    print(f"\n==========================================")
    print(f"CINEMATIC MERGE VIDEO READY: {output_video_path}")
    print(f"==========================================")
    return output_video_path

if __name__ == '__main__':
    render_cinematic_merge_video()
