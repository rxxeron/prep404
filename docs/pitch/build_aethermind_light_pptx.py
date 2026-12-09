import os
from collections import deque
from PIL import Image
from pptx import Presentation
from pptx.util import Inches, Pt
from pptx.dml.color import RGBColor
from pptx.enum.text import PP_ALIGN, MSO_ANCHOR
from pptx.enum.shapes import MSO_SHAPE

# ==================== PATHS ====================
BASE_DIR = r"d:\Prep404"
LOGO_LIGHT = os.path.join(BASE_DIR, "Brand Identity", "final_confirmed_logo", "prep404_horizontal_transparent.png")
MASCOT_DIR = os.path.join(BASE_DIR, "Brand Identity", "mascots")
OUT_PPTX = os.path.join(BASE_DIR, "docs", "pitch", "Prep404_Aethermind_2026_Pitch_Deck.pptx")
TMP_DIR = r"C:\Users\User\.gemini\antigravity\brain\6e5aadef-a65f-4d8d-bf8d-7c4433113e53\scratch\mascot_slices"
os.makedirs(TMP_DIR, exist_ok=True)

# ==================== OFFICIAL PREP404 LIGHT PALETTE ====================
CREAM       = RGBColor(0xFF, 0xF2, 0xDF)  # Main canvas (#FFF2DF)
CREAM_SOFT  = RGBColor(0xFF, 0xF9, 0xF0)  # Subtle tinted surface (#FFF9F0)
WHITE       = RGBColor(0xFF, 0xFF, 0xFF)  # Editorial paper card (#FFFFFF)
PLUM        = RGBColor(0x45, 0x20, 0x4F)  # Primary typography & headers (#45204F)
PLUM_SOFT   = RGBColor(0x5E, 0x35, 0x69)  # Secondary plum (#5E3569)
TANGERINE   = RGBColor(0xF2, 0x8C, 0x28)  # Brand primary accent (#F28C28)
TANG_DEEP   = RGBColor(0xD9, 0x6B, 0x0C)  # Deep orange text accent (#D96B0C)
PEACH       = RGBColor(0xF7, 0xD9, 0xB5)  # Pill / warm tint (#F7D9B5)
PEACH_LIGHT = RGBColor(0xFD, 0xEB, 0xD3)  # Soft warm strip (#FDEBD3)
BORDER      = RGBColor(0xE2, 0xCC, 0xB0)  # Clean 1pt editorial border
TEXT_SEC    = RGBColor(0x4B, 0x55, 0x63)  # Body copy (#4B5563)
TEXT_MUTED  = RGBColor(0x6B, 0x72, 0x80)  # Muted captions (#6B7280)
SUCCESS     = RGBColor(0x05, 0x96, 0x69)  # Emerald (#059669)
SUCCESS_BG  = RGBColor(0xE8, 0xFA, 0xF1)  # Soft emerald tint
DANGER      = RGBColor(0xDC, 0x26, 0x26)  # Danger red (#DC2626)
DANGER_BG   = RGBColor(0xFE, 0xE2, 0xE2)  # Soft red tint
INFO        = RGBColor(0x1D, 0x4E, 0xD8)  # Blue (#1D4ED8)
INFO_BG     = RGBColor(0xE8, 0xF1, 0xFE)  # Soft blue tint
AMBER       = RGBColor(0xD9, 0x77, 0x06)  # Amber (#D97706)
SDG_RED     = RGBColor(0xC5, 0x19, 0x2D)  # Official UN SDG 4 Red

FONT_HEAD = "Outfit"
FONT_BODY = "Plus Jakarta Sans"

# ==================== MASCOT SLICER WITH CLEAN ALPHA ====================
GRID_POS = {
    "up_left": (0, 0),    "up": (0, 1),    "up_right": (0, 2),
    "left": (1, 0),       "front": (1, 1), "right": (1, 2),
    "down_left": (2, 0),  "down": (2, 1),  "down_right": (2, 2),
}

def slice_mascot(char_name: str, direction: str) -> str:
    out_path = os.path.join(TMP_DIR, f"{char_name}_{direction}.png")
    src_path = os.path.join(MASCOT_DIR, f"{char_name}-directions.webp")
    im = Image.open(src_path).convert("RGBA")
    w, h = im.size
    cw, ch = w // 3, h // 3
    r, c = GRID_POS[direction]
    tile = im.crop((c * cw, r * ch, (c + 1) * cw, (r + 1) * ch))

    # Flood-fill outer white background to transparent so it sits natively on cream/white
    px = tile.load()
    tw, th = tile.size
    visited = [[False] * tw for _ in range(th)]
    q = deque()
    for x in range(tw):
        q.append((x, 0))
        q.append((x, th - 1))
    for y in range(th):
        q.append((0, y))
        q.append((tw - 1, y))

    while q:
        x, y = q.popleft()
        if x < 0 or x >= tw or y < 0 or y >= th or visited[y][x]:
            continue
        visited[y][x] = True
        R, G, B, A = px[x, y]
        # Treat near-white exterior pixels as background
        if R >= 238 and G >= 238 and B >= 238:
            px[x, y] = (255, 255, 255, 0)
            q.append((x + 1, y))
            q.append((x - 1, y))
            q.append((x, y + 1))
            q.append((x, y - 1))

    # Trim transparent margins cleanly
    bbox = tile.getbbox()
    if bbox:
        tile = tile.crop(bbox)
    tile.save(out_path, "PNG")
    return out_path

# Pre-slice directional mascots
M_PANDA_RIGHT     = slice_mascot("panda", "right")
M_PANDA_UP        = slice_mascot("panda", "up")
M_PANDA_DOWN      = slice_mascot("panda", "down")
M_CAP_DOWN_RIGHT  = slice_mascot("cap", "down_right")
M_CAP_UP_RIGHT    = slice_mascot("cap", "up_right")
M_HIJABI_RIGHT    = slice_mascot("hijabi", "right")
M_GLASSES_LEFT    = slice_mascot("glasses", "left")

# ==================== PPTX HELPERS ====================
prs = Presentation()
prs.slide_width = Inches(13.333)
prs.slide_height = Inches(7.5)
BLANK_LAYOUT = prs.slide_layouts[6]

def set_bg(slide, color=CREAM):
    bg = slide.background
    fill = bg.fill
    fill.solid()
    fill.fore_color.rgb = color

def add_rect(slide, x, y, w, h, fill=WHITE, border=BORDER, border_pt=1.0, radius=0.06):
    shape = slide.shapes.add_shape(MSO_SHAPE.ROUNDED_RECTANGLE, Inches(x), Inches(y), Inches(w), Inches(h))
    shape.adjustments[0] = radius
    shape.fill.solid()
    shape.fill.fore_color.rgb = fill
    if border is not None:
        shape.line.color.rgb = border
        shape.line.width = Pt(border_pt)
    else:
        shape.line.fill.background()
    shape.shadow.inherit = False
    return shape

def add_plain_rect(slide, x, y, w, h, fill=TANGERINE, border=None, border_pt=0):
    shape = slide.shapes.add_shape(MSO_SHAPE.RECTANGLE, Inches(x), Inches(y), Inches(w), Inches(h))
    shape.fill.solid()
    shape.fill.fore_color.rgb = fill
    if border is not None:
        shape.line.color.rgb = border
        shape.line.width = Pt(border_pt)
    else:
        shape.line.fill.background()
    shape.shadow.inherit = False
    return shape

def add_pill(slide, x, y, w, h, text, fill=PEACH, fg=PLUM, font_size=9.5, bold=True, align=PP_ALIGN.CENTER):
    shape = slide.shapes.add_shape(MSO_SHAPE.ROUNDED_RECTANGLE, Inches(x), Inches(y), Inches(w), Inches(h))
    shape.adjustments[0] = 0.5
    shape.fill.solid()
    shape.fill.fore_color.rgb = fill
    shape.line.fill.background()
    shape.shadow.inherit = False
    tf = shape.text_frame
    tf.word_wrap = False
    tf.margin_left = Inches(0.08)
    tf.margin_right = Inches(0.08)
    tf.margin_top = Inches(0.02)
    tf.margin_bottom = Inches(0.02)
    tf.vertical_anchor = MSO_ANCHOR.MIDDLE
    p = tf.paragraphs[0]
    p.alignment = align
    run = p.add_run()
    run.text = text
    run.font.name = FONT_HEAD
    run.font.size = Pt(font_size)
    run.font.bold = bold
    run.font.color.rgb = fg
    return shape

def add_text(slide, x, y, w, h, text, font=FONT_BODY, size=12, bold=False, color=PLUM, align=PP_ALIGN.LEFT, valign=MSO_ANCHOR.TOP, line_spacing=1.18):
    tb = slide.shapes.add_textbox(Inches(x), Inches(y), Inches(w), Inches(h))
    tf = tb.text_frame
    tf.word_wrap = True
    tf.margin_left = Inches(0.02)
    tf.margin_right = Inches(0.02)
    tf.margin_top = Inches(0.02)
    tf.margin_bottom = Inches(0.02)
    tf.vertical_anchor = valign
    p = tf.paragraphs[0]
    p.alignment = align
    p.line_spacing = line_spacing
    run = p.add_run()
    run.text = text
    run.font.name = font
    run.font.size = Pt(size)
    run.font.bold = bold
    run.font.color.rgb = color
    return tb

def add_rich_title(slide, x, y, w, h, parts, size=24, line_spacing=1.12):
    tb = slide.shapes.add_textbox(Inches(x), Inches(y), Inches(w), Inches(h))
    tf = tb.text_frame
    tf.word_wrap = True
    tf.margin_left = Inches(0.02)
    tf.margin_right = Inches(0.02)
    tf.margin_top = Inches(0.01)
    tf.margin_bottom = Inches(0.01)
    p = tf.paragraphs[0]
    p.line_spacing = line_spacing
    for txt, col in parts:
        r = p.add_run()
        r.text = txt
        r.font.name = FONT_HEAD
        r.font.size = Pt(size)
        r.font.bold = True
        r.font.color.rgb = col
    return tb

def add_bullets(slide, x, y, w, h, items, size=10.5, color=TEXT_SEC, bullet_color=TANGERINE, space_after=4, line_spacing=1.18):
    tb = slide.shapes.add_textbox(Inches(x), Inches(y), Inches(w), Inches(h))
    tf = tb.text_frame
    tf.word_wrap = True
    tf.margin_left = Inches(0.02)
    tf.margin_right = Inches(0.02)
    tf.margin_top = Inches(0.02)
    tf.margin_bottom = Inches(0.02)
    for idx, item in enumerate(items):
        p = tf.paragraphs[0] if idx == 0 else tf.add_paragraph()
        p.space_after = Pt(space_after)
        p.line_spacing = line_spacing
        r_b = p.add_run()
        r_b.text = "•  "
        r_b.font.name = FONT_HEAD
        r_b.font.size = Pt(size)
        r_b.font.bold = True
        r_b.font.color.rgb = bullet_color
        if isinstance(item, tuple):
            lead, rest = item
            r1 = p.add_run()
            r1.text = lead
            r1.font.name = FONT_BODY
            r1.font.size = Pt(size)
            r1.font.bold = True
            r1.font.color.rgb = PLUM
            r2 = p.add_run()
            r2.text = rest
            r2.font.name = FONT_BODY
            r2.font.size = Pt(size)
            r2.font.color.rgb = color
        else:
            r1 = p.add_run()
            r1.text = item
            r1.font.name = FONT_BODY
            r1.font.size = Pt(size)
            r1.font.color.rgb = color
    return tb

def add_header_footer(slide, section_label, page_num):
    set_bg(slide, CREAM)
    # Top accent bar (clean thin editorial rule)
    add_plain_rect(slide, 0, 0, 13.333, 0.07, fill=TANGERINE)
    # Section pill
    add_pill(slide, 0.50, 0.25, 4.85, 0.30, section_label, fill=PEACH, fg=PLUM, font_size=9.5, bold=True, align=PP_ALIGN.LEFT)
    # Top-right official logo
    slide.shapes.add_picture(LOGO_LIGHT, Inches(11.35), Inches(0.18), height=Inches(0.46))
    # Footer divider + text + page pill
    add_plain_rect(slide, 0.50, 7.02, 12.333, 0.012, fill=BORDER)
    add_text(slide, 0.50, 7.08, 8.5, 0.28, "Prep404  •  Aethermind 2026 National Innovation Challenge (BUCC)  •  Open-Source (MIT)", font=FONT_BODY, size=9, bold=False, color=TEXT_MUTED)
    add_pill(slide, 12.05, 7.07, 0.78, 0.27, f"0{page_num} / 07", fill=PLUM, fg=CREAM, font_size=9, bold=True)


# ==============================================================================
# SLIDE 1: COVER (100% LIGHT EDITORIAL THEME + PANDA LOOKING RIGHT)
# ==============================================================================
s1 = prs.slides.add_slide(BLANK_LAYOUT)
set_bg(s1, CREAM)
add_plain_rect(s1, 0, 0, 13.333, 0.10, fill=TANGERINE)
add_plain_rect(s1, 0, 0.10, 4.2, 0.04, fill=PLUM)

# Top badges
add_pill(s1, 0.60, 0.42, 4.65, 0.34, "AETHERMIND 2026  •  NATIONAL INNOVATION CHALLENGE (BUCC)", fill=WHITE, fg=PLUM, font_size=9.5, bold=True)
add_pill(s1, 8.75, 0.42, 3.98, 0.34, "Category 2.6: Edtech  |  UN SDG 4 (4.3, 4.4, 4.5) & 10.2", fill=SUCCESS_BG, fg=SUCCESS, font_size=9.5, bold=True)

# Hero logo (Single Lockup Rule — no duplicate tagline)
s1.shapes.add_picture(LOGO_LIGHT, Inches(0.55), Inches(1.12), width=Inches(4.35))

# Main headline
add_rich_title(s1, 0.60, 2.75, 7.35, 1.15, [
    ("AI-Powered Adaptive Admission & Exam Readiness Platform for ", PLUM),
    ("Bangladesh", TANGERINE),
], size=27)

# Executive description
add_text(
    s1, 0.60, 3.98, 7.20, 1.10,
    "Democratizing university admission preparation across all 64 districts with high-fidelity digital exams, offline Printable A4 OMR + QR grading, universal FSRS Mistake Vault, and our multilingual “Prep404 Bhaiya” Socratic AI Mentor — at less than 1/15th the cost of Dhaka coaching.",
    font=FONT_BODY, size=12.5, color=TEXT_SEC, line_spacing=1.35
)

# Feature tags (flat light editorial pills)
pills_s1 = [
    ("Printable OMR + QR Scan", 2.10),
    ("Bhaiya Socratic AI (BN/EN)", 2.25),
    ("Universal FSRS Vault", 1.85),
    ("1v1 PvP & Live Ranks", 1.80),
    ("4-Board Parity", 1.45),
]
px_x = 0.60
px_y = 5.25
for idx, (label, pw) in enumerate(pills_s1):
    if idx == 3:
        px_x = 0.60
        px_y = 5.68
    add_pill(s1, px_x, px_y, pw, 0.33, label, fill=PEACH_LIGHT, fg=PLUM, font_size=9.5, bold=True)
    px_x += pw + 0.12

# Mascot: Panda looking RIGHT, directing viewer's eye toward the right-hand stats panel!
s1.shapes.add_picture(M_PANDA_RIGHT, Inches(6.65), Inches(5.05), height=Inches(1.45))

# Right Editorial Stats Card (Crisp White Paper Card — zero glass/glow)
add_rect(s1, 8.35, 1.25, 4.38, 5.25, fill=WHITE, border=BORDER, border_pt=1.2, radius=0.04)
add_plain_rect(s1, 8.35, 1.25, 4.38, 0.08, fill=PLUM)

stats_s1 = [
    ("1.45M+", "Annual Admission Aspirants", "HSC, Alim & O/A-Level candidates competing for <80,000 public university seats."),
    ("90%+",   "Cost Reduction vs. Coaching", "৳1,499/season Pro Pass vs. ৳25,000+ tuition & Dhaka relocation costs."),
    ("39,223", "BANBEIS Institutions Indexed", "Nationwide curriculum mapping across BUET, DU, Medical, GST & Private Varsities."),
    ("10 Days","Compliant MVP Build Sprint", "Static Round 1 mockup now; modular backend, DB & AI built Dec 11–20, 2026."),
]
sy = 1.52
for i, (num, title, desc) in enumerate(stats_s1):
    add_text(s1, 8.60, sy, 1.35, 0.45, num, font=FONT_HEAD, size=22, bold=True, color=TANGERINE)
    add_text(s1, 10.00, sy - 0.02, 2.55, 0.28, title, font=FONT_HEAD, size=11, bold=True, color=PLUM)
    add_text(s1, 10.00, sy + 0.25, 2.55, 0.62, desc, font=FONT_BODY, size=9.2, color=TEXT_SEC, line_spacing=1.2)
    if i < 3:
        add_plain_rect(s1, 8.60, sy + 1.02, 3.88, 0.012, fill=BORDER)
    sy += 1.22

# Cover Footer
add_plain_rect(s1, 0.60, 6.82, 12.133, 0.015, fill=BORDER)
add_text(s1, 0.60, 6.92, 6.2, 0.30, "Round 1 Preliminary Submission  •  Lean Canvas & Pitch Deck (7 Slides)", font=FONT_BODY, size=10, bold=True, color=PLUM)
add_text(s1, 7.60, 6.92, 5.133, 0.30, "Team FourZeroFour  •  Open-Source (MIT)  •  December 5, 2026", font=FONT_BODY, size=10, bold=False, color=TEXT_SEC, align=PP_ALIGN.RIGHT)


# ==============================================================================
# SLIDE 2: PROBLEM STATEMENT (30%) + CAP MASCOT LOOKING DOWN-RIGHT AT COST GAP
# ==============================================================================
s2 = prs.slides.add_slide(BLANK_LAYOUT)
add_header_footer(s2, "01  •  PROBLEM STATEMENT & BANGLADESH REALITY (30%)", 2)

add_rich_title(s2, 0.50, 0.68, 12.3, 0.48, [
    ("1.45M+ HSC Graduates Face an Unfair, ", PLUM),
    ("Dhaka-Locked", TANGERINE),
    (" Admission Bottleneck", PLUM),
], size=23)
add_text(s2, 0.50, 1.15, 12.0, 0.32, "Traditional coaching excludes rural talent by price and geography, while passive video apps fail to train real exam temperament.", font=FONT_BODY, size=11.5, color=TEXT_SEC)

# Left: 3 Editorial Problem Cards
probs = [
    ("01", "Geographic, Connectivity & Financial Exclusion Across 64 Districts",
     "Quality admission coaching is concentrated in Dhaka (Farmgate/Nilkhet). Tuition (৳18,000–৳35,000) plus 4 months of hostel & food (৳40,000–৳60,000) locks out rural families—and unstable district internet breaks online-only test portals.",
     "৳60,000–৳95,000 Total Season Cost in Dhaka"),
    ("02", "Passive Video Learning Fails Under Real Exam Pressure",
     "Existing EdTech apps focus on recorded lectures and flat quizzes. Students rarely practice real paper OMR bubbling, university-specific marking rules (-0.25 penalty for DU/BUET/Medical vs. 0.00 for private varsities), or crisp Bengali + KaTeX stems.",
     "High Drop-Off Between Practice & Timed Admission Scores"),
    ("03", "Zero Diagnostic Loop or Accessible Conceptual Mentorship",
     "Paper model tests return only a raw score days later. Students never track recurring weak topics, forget solved concepts without spaced repetition, and lack a Bangla/Banglish mentor for instant Socratic guidance.",
     "Repeated Mistakes Across Engineering, Medical, GST & Private Tracks"),
]
py = 1.58
for num, head, body, tag in probs:
    add_rect(s2, 0.50, py, 7.65, 1.66, fill=WHITE, border=BORDER, border_pt=1.0, radius=0.05)
    add_rect(s2, 0.68, py + 0.20, 0.46, 0.46, fill=PLUM, border=None, radius=0.18)
    add_text(s2, 0.68, py + 0.24, 0.46, 0.38, num, font=FONT_HEAD, size=14, bold=True, color=TANGERINE, align=PP_ALIGN.CENTER, valign=MSO_ANCHOR.MIDDLE)
    add_text(s2, 1.28, py + 0.16, 6.68, 0.30, head, font=FONT_HEAD, size=13, bold=True, color=PLUM)
    add_text(s2, 1.28, py + 0.47, 6.68, 0.72, body, font=FONT_BODY, size=10.2, color=TEXT_SEC, line_spacing=1.22)
    add_pill(s2, 1.28, py + 1.25, 4.15, 0.26, tag, fill=DANGER_BG, fg=DANGER, font_size=8.8, bold=True, align=PP_ALIGN.LEFT)
    py += 1.79

# Right: Cost Gap Card (Clean White Card with Plum Header Strip — NO dark glass)
add_rect(s2, 8.38, 1.58, 4.45, 3.85, fill=WHITE, border=BORDER, border_pt=1.1, radius=0.05)
add_plain_rect(s2, 8.38, 1.58, 4.45, 0.42, fill=PLUM)
add_text(s2, 8.55, 1.65, 3.60, 0.30, "ADMISSION PREP COST GAP (PER SEASON)", font=FONT_HEAD, size=10.5, bold=True, color=CREAM)

# Mascot: Cap looking DOWN-RIGHT at the cost bars (clear of ৳75,000+ text)
s2.shapes.add_picture(M_CAP_DOWN_RIGHT, Inches(11.82), Inches(1.06), height=Inches(0.96))

bars = [
    ("Dhaka Coaching + Relocation", "৳75,000+", 1.00, DANGER),
    ("Offline Coaching Tuition Only", "৳25,000", 0.38, AMBER),
    ("Video-Only EdTech Courses", "৳5,500", 0.16, TEXT_MUTED),
    ("Prep404 Pro Season Pass", "৳1,499 (90%+ Savings)", 0.06, SUCCESS),
]
by = 2.18
for label, val, pct, col in bars:
    add_text(s2, 8.58, by, 2.55, 0.24, label, font=FONT_BODY, size=9.8, bold=True, color=PLUM)
    add_text(s2, 10.60, by, 2.02, 0.24, val, font=FONT_HEAD, size=9.8, bold=True, color=col, align=PP_ALIGN.RIGHT)
    add_rect(s2, 8.58, by + 0.25, 4.02, 0.14, fill=PEACH_LIGHT, border=None, radius=0.5)
    add_rect(s2, 8.58, by + 0.25, max(0.24, 4.02 * pct), 0.14, fill=col, border=None, radius=0.5)
    by += 0.56

add_plain_rect(s2, 8.58, 4.45, 4.02, 0.012, fill=BORDER)
add_text(s2, 8.58, 4.54, 4.02, 0.22, "THE ROOT CAUSE", font=FONT_HEAD, size=9.5, bold=True, color=TANG_DEEP)
add_text(s2, 8.58, 4.76, 4.02, 0.60, "Students don't lack static lectures—they lack an affordable, offline-resilient testing & Socratic AI diagnostic engine.", font=FONT_BODY, size=9.8, color=TEXT_SEC, line_spacing=1.2)

# Bottom Right Coverage Callout
add_rect(s2, 8.38, 5.58, 4.45, 1.24, fill=PEACH_LIGHT, border=TANGERINE, border_pt=1.2, radius=0.05)
add_text(s2, 8.58, 5.70, 4.05, 0.24, "4-BOARD & MULTI-VARSITY COVERAGE", font=FONT_HEAD, size=10, bold=True, color=TANG_DEEP)
add_text(s2, 8.58, 5.96, 4.05, 0.78, "Bangla Medium (NCTB), English Version, O/A-Level & Madrasah (Alim) • BUET/CKRUET, Medical, DU/GST & BRACU, NSU, IBA, AUST, EWU.", font=FONT_BODY, size=10.0, color=PLUM, line_spacing=1.25)


# ==============================================================================
# SLIDE 3: SOLUTION & CORE USER FLOW (30%) + HIJABI LOOKING RIGHT ALONG FLOW
# ==============================================================================
s3 = prs.slides.add_slide(BLANK_LAYOUT)
add_header_footer(s3, "02  •  PROPOSED SOLUTION & CORE USER FLOW (30%)", 3)

add_rich_title(s3, 0.50, 0.68, 12.3, 0.48, [
    ("Physical-Exam Rigor Meets ", PLUM),
    ("Bhaiya Socratic AI", TANGERINE),
    (" & Offline OMR Equity", PLUM),
], size=23)
add_text(s3, 0.50, 1.15, 12.0, 0.30, "Zero doom-scrolling or passive feeds — every minute inside Prep404 builds speed, accuracy, and long-term conceptual retention.", font=FONT_BODY, size=11.5, color=TEXT_SEC)

# Mascot: Hijabi looking RIGHT leading into the 4-step user journey!
s3.shapes.add_picture(M_HIJABI_RIGHT, Inches(0.48), Inches(1.52), height=Inches(1.18))

# 4-Step User Flow Strip (clean white + plum accent top, shifted slightly right for mascot)
steps = [
    ("STEP 01 • PROFILE", "4-Board Onboarding", "Select Bangla/EN/Alim medium, target units & BANBEIS school."),
    ("STEP 02 • SIMULATE", "Digital or Print OMR", "Timed KaTeX digital exams OR A4 OMR PDF + QR (P404-XXXXXX)."),
    ("STEP 03 • DIAGNOSE", "Vault & Ask Bhaiya", "Mistakes auto-log to FSRS Vault; Bhaiya gives Socratic hints."),
    ("STEP 04 • COMPETE", "Trail, PvP & Ranks", "Sinusoidal roadmap, 1v1 PIN duels & National/Varsity Ranks."),
]
fx = 1.65
fw = 2.66
for idx, (st, head, desc) in enumerate(steps):
    add_rect(s3, fx, 1.56, fw, 1.16, fill=WHITE, border=PLUM, border_pt=1.2, radius=0.06)
    add_plain_rect(s3, fx, 1.56, fw, 0.06, fill=TANGERINE)
    add_text(s3, fx + 0.12, 1.67, fw - 0.24, 0.22, st, font=FONT_HEAD, size=8.8, bold=True, color=TANG_DEEP)
    add_text(s3, fx + 0.12, 1.88, fw - 0.24, 0.26, head, font=FONT_HEAD, size=12, bold=True, color=PLUM)
    add_text(s3, fx + 0.12, 2.15, fw - 0.24, 0.52, desc, font=FONT_BODY, size=9.2, color=TEXT_SEC, line_spacing=1.18)
    if idx < 3:
        add_text(s3, fx + fw + 0.01, 1.94, 0.18, 0.30, "→", font=FONT_HEAD, size=14, bold=True, color=TANGERINE, align=PP_ALIGN.CENTER)
    fx += fw + 0.18

# 2x2 Product Pillar Cards
pillars = [
    (0.50, 2.92, "1. Digital Exam + Printable OMR & QR Scanner", "OFFLINE-FIRST", PEACH_LIGHT, TANG_DEEP,
     "Clean vertical digital runner (All | Answered | Left, KaTeX math, exact varsity penalties: -0.25 or 0.00, SQLite offline queue) plus Printable A4 OMR PDF packs with vector QR codes (P404-XXXXXX) for instant camera grading on paper.",
     "✓ Real Paper OMR Practice    ✓ Idempotent Submit    ✓ Zero Data Loss"),
    (6.78, 2.92, "2. “Prep404 Bhaiya” Multilingual Socratic AI", "BEYOND WRAPPERS", INFO_BG, INFO,
     "Persistent Ask Bhaiya mentor mirroring Bangla, Banglish & English with native Markdown + KaTeX math. Grounds hints in NCTB syllabus & chosen distractors, powered by a multi-node AI Fleet Balancer with circuit-breaker failover.",
     "✓ Distractor Error Analysis    ✓ Dynamic Fleet Routing    ✓ Persistent History"),
    (0.50, 4.96, "3. Universal FSRS Mistake Vault & Analytics", "SPACED REPETITION", SUCCESS_BG, SUCCESS,
     "Automatically captures every missed or skipped item across all exam modes, ranks weak topics by deficit impact (2 × wrong + skipped), tracks FSRS memory stability decay, and launches 1-tap adaptive 15-question re-tests.",
     "✓ Universal Error Ledger    ✓ Memory Decay Bars    ✓ Varsity Readiness"),
    (6.78, 4.96, "4. 1v1 PvP Arena, Live Ranks & Hiking Trail", "ACTIVE RETENTION", PEACH, PLUM,
     "Real-time WebSocket 2–8 player 6-digit PIN duels (15s/question), dedicated Ranks tab (University Today & National Overall via Redis Lua atomic rank), sinusoidal syllabus hiking trail, and 7 Greek Leagues (Alpha → Omega).",
     "✓ Dedicated Ranks Tab    ✓ Study Streak Shields    ✓ Zero Passive XP"),
]
for px, py, title, btxt, bbg, bfg, body, foot in pillars:
    add_rect(s3, px, py, 6.05, 1.88, fill=WHITE, border=BORDER, border_pt=1.0, radius=0.05)
    add_text(s3, px + 0.18, py + 0.16, 4.25, 0.30, title, font=FONT_HEAD, size=13, bold=True, color=PLUM)
    add_pill(s3, px + 4.48, py + 0.15, 1.40, 0.26, btxt, fill=bbg, fg=bfg, font_size=8.3, bold=True)
    add_text(s3, px + 0.18, py + 0.52, 5.68, 0.86, body, font=FONT_BODY, size=10.2, color=TEXT_SEC, line_spacing=1.22)
    add_plain_rect(s3, px + 0.18, py + 1.44, 5.68, 0.012, fill=BORDER)
    add_text(s3, px + 0.18, py + 1.52, 5.68, 0.26, foot, font=FONT_HEAD, size=9.4, bold=True, color=PLUM)


# ==============================================================================
# SLIDE 4: MARKET RESEARCH & POSITIONING (25%) + GLASSES LOOKING LEFT AT MATRIX
# ==============================================================================
s4 = prs.slides.add_slide(BLANK_LAYOUT)
add_header_footer(s4, "03  •  MARKET RESEARCH, TARGET AUDIENCE & POSITIONING (25%)", 4)

add_rich_title(s4, 0.50, 0.68, 12.3, 0.48, [
    ("A Recurring ", PLUM),
    ("৳2,900+ Cr", TANGERINE),
    (" Annual Market Underserved in Diagnostic Testing", PLUM),
], size=23)
add_text(s4, 0.50, 1.15, 12.0, 0.30, "Every year, a fresh cohort of 1.45M+ Bangladeshi students enters the high-stakes university admission cycle.", font=FONT_BODY, size=11.5, color=TEXT_SEC)

# Left: Market Sizing Card
add_rect(s4, 0.50, 1.56, 5.35, 3.85, fill=WHITE, border=BORDER, border_pt=1.0, radius=0.05)
add_text(s4, 0.70, 1.72, 4.90, 0.30, "Bangladesh Admission Market Sizing", font=FONT_HEAD, size=13.5, bold=True, color=PLUM)

tiers = [
    ("TAM", PLUM, CREAM, CREAM_SOFT, "1.45M+ Students / Yr",
     "All HSC, Alim & O/A-Level candidates across Bangladesh (~৳2,900 Cr / $240M+ annual coaching, guidebooks & test spend)."),
    ("SAM", TANGERINE, PLUM, PEACH_LIGHT, "650,000 Digital Aspirants",
     "Smartphone-active candidates targeting Engineering, Medical, DU/GST & Private Universities (~৳97 Cr serviceable market)."),
    ("SOM", SUCCESS, WHITE, SUCCESS_BG, "35,000 Active • 8,000 Paid",
     "Year 1–2 realistic capture (~1.2% of SAM) generating ৳1.2–1.6 Cr ARR via seasonal passes & private varsity tracks."),
]
ty = 2.12
for badge, bfill, bfg, rowbg, val, desc in tiers:
    add_rect(s4, 0.70, ty, 4.95, 0.98, fill=rowbg, border=BORDER, border_pt=0.75, radius=0.08)
    add_pill(s4, 0.84, ty + 0.33, 0.72, 0.32, badge, fill=bfill, fg=bfg, font_size=10, bold=True)
    add_text(s4, 1.68, ty + 0.10, 3.84, 0.30, val, font=FONT_HEAD, size=14.5, bold=True, color=PLUM if badge != "SOM" else SUCCESS)
    add_text(s4, 1.68, ty + 0.40, 3.84, 0.52, desc, font=FONT_BODY, size=9.2, color=TEXT_SEC, line_spacing=1.18)
    ty += 1.08

# Bottom Left: Segments
add_rect(s4, 0.50, 5.54, 5.35, 1.30, fill=PEACH_LIGHT, border=PEACH, border_pt=1.0, radius=0.05)
add_text(s4, 0.70, 5.65, 4.95, 0.24, "PRIMARY VALIDATED CUSTOMER SEGMENTS", font=FONT_HEAD, size=9.8, bold=True, color=PLUM)
segs = [
    (0.70, 5.96, 2.55, "District HSC Science / GST (64 Districts)"),
    (3.35, 5.96, 2.30, "Private Varsity (BRACU, NSU, IBA)"),
    (0.70, 6.36, 2.35, "Medical & Engineering Aspirants"),
    (3.15, 6.36, 2.50, "Second-Timer & Alim Candidates"),
]
for sx, sy, sw, stxt in segs:
    add_rect(s4, sx, sy, sw, 0.32, fill=WHITE, border=BORDER, border_pt=0.8, radius=0.15)
    add_text(s4, sx + 0.08, sy + 0.05, sw - 0.16, 0.22, stxt, font=FONT_BODY, size=9.0, bold=True, color=PLUM, align=PP_ALIGN.CENTER)

# Right: Competitive Differentiation Matrix
add_rect(s4, 6.08, 1.56, 6.75, 5.28, fill=WHITE, border=BORDER, border_pt=1.0, radius=0.05)
add_text(s4, 6.30, 1.72, 6.30, 0.30, "Competitive Differentiation Matrix", font=FONT_HEAD, size=13.5, bold=True, color=PLUM)

# Native PPTX Table
rows, cols = 7, 5
tbl_shape = s4.shapes.add_table(rows, cols, Inches(6.28), Inches(2.12), Inches(6.35), Inches(3.25))
tbl = tbl_shape.table
col_widths = [1.85, 1.15, 1.10, 1.05, 1.20]
for ci, cw in enumerate(col_widths):
    tbl.columns[ci].width = Inches(cw)

headers = ["Criteria", "Offline\n(Udvash)", "Video EdTech\n(10MS/Shikho)", "Quiz Apps\n/ PDFs", "Prep404"]
data_rows = [
    ["Season Cost",         "৳20k–35k+",  "৳4k–8k",      "Free/Low",   "৳1,499"],
    ["Print OMR + QR",      "Center Only","✕ None",      "✕ None",     "✓ A4 + QR"],
    ["Bhaiya Socratic AI",  "✕ None",     "◐ Basic Chat","✕ None",     "✓ BN/EN AI"],
    ["Universal FSRS",      "✕ Manual",   "✕ None",      "✕ None",     "✓ Auto-Decay"],
    ["Live 1v1 & Ranks",    "✕ Delayed",  "✕ None",      "✕ None",     "✓ WS+Redis"],
    ["4 Boards + Private",  "◐ Siloed",   "◐ Mostly HSC","◐ Fragmented","✓ Unified"],
]

for ci, htxt in enumerate(headers):
    cell = tbl.cell(0, ci)
    cell.fill.solid()
    cell.fill.fore_color.rgb = PLUM if ci == 4 else PEACH_LIGHT
    cell.vertical_anchor = MSO_ANCHOR.MIDDLE
    p = cell.text_frame.paragraphs[0]
    p.alignment = PP_ALIGN.LEFT if ci == 0 else PP_ALIGN.CENTER
    r = p.add_run()
    r.text = htxt
    r.font.name = FONT_HEAD
    r.font.size = Pt(9.0)
    r.font.bold = True
    r.font.color.rgb = TANGERINE if ci == 4 else PLUM

for ri, rdata in enumerate(data_rows, start=1):
    for ci, val in enumerate(rdata):
        cell = tbl.cell(ri, ci)
        cell.fill.solid()
        if ci == 4:
            cell.fill.fore_color.rgb = SUCCESS_BG
        else:
            cell.fill.fore_color.rgb = WHITE if ri % 2 == 1 else CREAM_SOFT
        cell.vertical_anchor = MSO_ANCHOR.MIDDLE
        p = cell.text_frame.paragraphs[0]
        p.alignment = PP_ALIGN.LEFT if ci == 0 else PP_ALIGN.CENTER
        r = p.add_run()
        r.text = val
        r.font.name = FONT_BODY
        r.font.size = Pt(8.8)
        r.font.bold = (ci == 0 or ci == 4)
        if ci == 4:
            r.font.color.rgb = SUCCESS
        elif "✕" in val or "20k" in val:
            r.font.color.rgb = DANGER
        elif "◐" in val or "Center" in val or "4k" in val:
            r.font.color.rgb = AMBER
        elif ci == 0:
            r.font.color.rgb = PLUM
        else:
            r.font.color.rgb = SUCCESS

# Strategic White Space Strip + Glasses Mascot looking LEFT pointing at Prep404 advantage!
add_rect(s4, 6.28, 5.56, 5.20, 1.08, fill=PEACH_LIGHT, border=TANGERINE, border_pt=1.0, radius=0.06)
add_text(s4, 6.44, 5.66, 4.90, 0.24, "STRATEGIC WHITE SPACE", font=FONT_HEAD, size=9.5, bold=True, color=TANG_DEEP)
add_text(s4, 6.44, 5.90, 4.90, 0.68, "Offline coaching owns paper OMR rigor but fails on access & cost. Video EdTech owns lectures but fails on testing. Prep404 bridges physical OMR + Socratic AI + FSRS nationwide.", font=FONT_BODY, size=9.4, color=PLUM, line_spacing=1.2)
s4.shapes.add_picture(M_GLASSES_LEFT, Inches(11.55), Inches(5.48), height=Inches(1.22))


# ==============================================================================
# SLIDE 5: COMPLETE 9-BLOCK LEAN CANVAS (LIGHT EDITORIAL) + PANDA LOOKING UP
# ==============================================================================
s5 = prs.slides.add_slide(BLANK_LAYOUT)
add_header_footer(s5, "04  •  OFFICIAL LEAN CANVAS (9-BLOCK BUSINESS BLUEPRINT)", 5)

add_rich_title(s5, 0.50, 0.66, 12.3, 0.44, [
    ("Prep404 Lean Canvas — ", PLUM),
    ("Social Good", TANGERINE),
    (" with a Sustainable Business Engine", PLUM),
], size=22)

def add_lc_box(x, y, w, h, num, title, items, fill=WHITE, border=BORDER, subhead=None, subitems=None, accent_top=False):
    add_rect(s5, x, y, w, h, fill=fill, border=border, border_pt=1.0, radius=0.04)
    if accent_top:
        add_plain_rect(s5, x, y, w, 0.06, fill=TANGERINE)
    add_text(s5, x + 0.12, y + 0.10, w - 0.48, 0.24, title, font=FONT_HEAD, size=9.8, bold=True, color=PLUM)
    add_pill(s5, x + w - 0.34, y + 0.09, 0.24, 0.22, str(num), fill=TANGERINE if accent_top else PEACH, fg=PLUM, font_size=8.2, bold=True)
    add_plain_rect(s5, x + 0.12, y + 0.35, w - 0.24, 0.01, fill=BORDER)
    add_bullets(s5, x + 0.10, y + 0.40, w - 0.20, h - 0.46, items, size=8.9, color=TEXT_SEC, space_after=3, line_spacing=1.15)
    if subhead and subitems:
        sy = y + h - 0.92
        add_text(s5, x + 0.12, sy, w - 0.24, 0.20, subhead, font=FONT_HEAD, size=8.4, bold=True, color=TANG_DEEP)
        add_bullets(s5, x + 0.10, sy + 0.20, w - 0.20, 0.66, subitems, size=8.6, color=TEXT_SEC, space_after=2, line_spacing=1.12)

# Top 5 Columns (width each = 2.38, gap = 0.105 -> total 12.32)
cw = 2.38
cg = 0.108
x0 = 0.50
y_top = 1.20
h_full = 4.18
h_half = 2.04

# Col 1: Problem
add_lc_box(x0, y_top, cw, h_full, 1, "PROBLEM", [
    ("Cost & Access: ", "Dhaka coaching + living costs ৳60k–95k/season."),
    ("No Exam Rigor: ", "Video apps lack printable OMR, varsity penalties & KaTeX."),
    ("No Diagnostics: ", "No FSRS error vault or Bangla/EN Socratic mentor."),
], subhead="EXISTING ALTERNATIVES", subitems=["Offline coaching (Udvash/Retina), printed guidebooks, passive YouTube/video apps."])

# Col 2: Solution (top) + Key Metrics (bottom)
x1 = x0 + cw + cg
add_lc_box(x1, y_top, cw, h_half, 4, "SOLUTION", [
    ("Digital + Print OMR: ", "KaTeX exams + A4 OMR PDF/QR."),
    ("Bhaiya Socratic AI: ", "Bangla/EN hints via Fleet Balancer."),
    ("FSRS Vault & PvP: ", "Weak-topic drills & live Ranks."),
])
add_lc_box(x1, y_top + h_half + 0.10, cw, h_half, 8, "KEY METRICS", [
    "Weekly Active Exam Takers (WAET)",
    "Printable OMR Packs Scanned / Mo",
    "Free → Paid Season Pass Conv. %",
    "Avg Net Accuracy Gain (+% / 30d)",
])

# Col 3: Unique Value Proposition (Highlighted Warm Editorial Peach Card + Panda looking UP!)
x2 = x1 + cw + cg
add_lc_box(x2, y_top, cw, h_full, 3, "UNIQUE VALUE PROP", [
    ("“Failure Not Found”: ", "Offline-ready OMR rigor & Bhaiya Socratic AI at 1/15th coaching cost."),
    "Bridges physical paper OMR & digital AI via QR packs.",
    "4-board parity: Bangla, EN Version, O/A-Level & Alim.",
    "Zero distraction feeds; 100% exam velocity.",
], fill=PEACH_LIGHT, border=TANGERINE, accent_top=True)
# High-level concept + Panda looking UP at the UVP!
s5.shapes.add_picture(M_PANDA_UP, Inches(x2 + 0.74), Inches(y_top + h_full - 1.12), height=Inches(1.02))

# Col 4: Unfair Advantage (top) + Channels (bottom)
x3 = x2 + cw + cg
add_lc_box(x3, y_top, cw, h_half, 9, "UNFAIR ADVANTAGE", [
    ("39,223 BANBEIS ", "institution graph for local college ranks."),
    "Printable A4 OMR + QR offline-to-cloud diagnostic loop.",
    "Dynamic AI Fleet Balancer cutting inference cost >70%.",
])
add_lc_box(x3, y_top + h_half + 0.10, cw, h_half, 5, "CHANNELS", [
    "Free Daily National Live Model Tests (organic)",
    "Viral 1v1 PvP 6-digit PIN duels & scorecards",
    "Campus Ambassadors & Printable OMR packs",
])

# Col 5: Customer Segments
x4 = x3 + cw + cg
add_lc_box(x4, y_top, cw, h_full, 2, "CUSTOMER SEGMENTS", [
    ("HSC / Alim Aspirants: ", "Engineering, Medical, DU & GST clusters."),
    ("Private Varsity: ", "BRACU, NSU, IBA, EWU, AUST applicants."),
    ("Second-Timers: ", "Retakers needing targeted weak-topic drills."),
], subhead="EARLY ADOPTERS", subitems=["District HSC Science/GST & Dhaka private varsity candidates with Android phones."])

# Bottom Row: Cost Structure (left half) & Revenue Streams (right half)
y_bot = 5.48
h_bot = 1.40
half_w = 6.11

add_rect(s5, 0.50, y_bot, half_w, h_bot, fill=CREAM_SOFT, border=BORDER, border_pt=1.0, radius=0.05)
add_text(s5, 0.64, y_bot + 0.08, 4.5, 0.24, "COST STRUCTURE", font=FONT_HEAD, size=9.8, bold=True, color=PLUM)
add_pill(s5, 0.50 + half_w - 0.34, y_bot + 0.07, 0.24, 0.22, "7", fill=PEACH, fg=PLUM, font_size=8.2, bold=True)
add_plain_rect(s5, 0.64, y_bot + 0.33, half_w - 0.28, 0.01, fill=BORDER)
costs = [
    ("Cloud & Realtime Infra", "Supabase Postgres, Redis & Fastify (~৳45k/mo at 10k users)."),
    ("AI Fleet & Caching", "Load-balanced GPU/LLM fleet + cached hints (~৳35/user/mo)."),
    ("Content & Acquisition", "Academic QA moderators, ambassadors & bKash 1.5% fee."),
]
cx = 0.64
for ct, cd in costs:
    add_text(s5, cx, y_bot + 0.40, 1.90, 0.22, ct, font=FONT_HEAD, size=8.8, bold=True, color=PLUM)
    add_text(s5, cx, y_bot + 0.62, 1.90, 0.70, cd, font=FONT_BODY, size=8.4, color=TEXT_SEC, line_spacing=1.15)
    cx += 1.96

rx0 = 0.50 + half_w + 0.11
add_rect(s5, rx0, y_bot, half_w, h_bot, fill=CREAM_SOFT, border=BORDER, border_pt=1.0, radius=0.05)
add_text(s5, rx0 + 0.14, y_bot + 0.08, 4.5, 0.24, "REVENUE STREAMS", font=FONT_HEAD, size=9.8, bold=True, color=PLUM)
add_pill(s5, rx0 + half_w - 0.34, y_bot + 0.07, 0.24, 0.22, "6", fill=PEACH, fg=PLUM, font_size=8.2, bold=True)
add_plain_rect(s5, rx0 + 0.14, y_bot + 0.33, half_w - 0.28, 0.01, fill=BORDER)
revs = [
    ("Prep404 Pro Pass", "৳499/mo or ৳1,499/season (Exams, Print OMR, Bhaiya AI, PvP)."),
    ("Varsity Elite Pass", "৳999/mo or ৳2,499/season (BRACU/NSU/IBA mocks & PDFs)."),
    ("B2B Institutional SaaS", "White-label Printable OMR & analytics for colleges (Year 2)."),
]
rx = rx0 + 0.14
for rt, rd in revs:
    add_text(s5, rx, y_bot + 0.40, 1.90, 0.22, rt, font=FONT_HEAD, size=8.8, bold=True, color=TANG_DEEP)
    add_text(s5, rx, y_bot + 0.62, 1.90, 0.70, rd, font=FONT_BODY, size=8.4, color=TEXT_SEC, line_spacing=1.15)
    rx += 1.96


# ==============================================================================
# SLIDE 6: BUSINESS MODEL, UNIT ECONOMICS & SCALE (20%) + CAP LOOKING UP-RIGHT
# ==============================================================================
s6 = prs.slides.add_slide(BLANK_LAYOUT)
add_header_footer(s6, "05  •  BUSINESS MODEL, UNIT ECONOMICS & NATIONAL SCALE (20%)", 6)

add_rich_title(s6, 0.50, 0.68, 12.3, 0.48, [
    ("Localized ", PLUM),
    ("bKash/Nagad", TANGERINE),
    (" Freemium Model with 84% Gross Margin", PLUM),
], size=23)
add_text(s6, 0.50, 1.15, 12.0, 0.30, "Designed for Bangladeshi student purchasing power — high-volume seasonal passes with strong viral organic acquisition.", font=FONT_BODY, size=11.5, color=TEXT_SEC)

# Top Row: 3 Pricing Cards (Clean Light Editorial — Pro Pass highlighted with Tangerine border & Warm Cream fill)
tiers_p = [
    (0.50, "Free Starter", "ACQUISITION", PEACH_LIGHT, PLUM, "৳0", "/ forever", WHITE, BORDER, 1.0, [
        "✓ 1 Daily Live National Model Test",
        "✓ Core Chapter Question Bank Access",
        "✓ University Today & National Ranks",
        "✓ Basic Study Streak & Analytics",
    ]),
    (4.68, "Prep404 Pro Pass", "MOST POPULAR • SAVE 40%", TANGERINE, PLUM, "৳1,499", "/ season (or ৳499/mo)", PEACH_LIGHT, TANGERINE, 2.0, [
        "✓ Unlimited Digital & Printable OMR Packs",
        "✓ Full Step-by-Step KaTeX Solutions",
        "✓ Bhaiya Socratic AI & FSRS Mistake Vault",
        "✓ Unlimited 1v1 PvP Arena & Streak Shields",
    ]),
    (8.86, "Varsity Elite Pass", "HIGH-MARGIN", PEACH_LIGHT, TANG_DEEP, "৳2,499", "/ season (or ৳999/mo)", WHITE, BORDER, 1.0, [
        "✓ Everything in Prep404 Pro Pass",
        "✓ Specialized BRACU, NSU, IBA, EWU Mocks",
        "✓ Unlimited Offline A4 OMR PDF Archives",
        "✓ Priority Doubt Resolution & Zero Ads",
    ]),
]
for px, name, tag, tbg, tfg, amt, sub, cfill, cborder, bpt, items in tiers_p:
    add_rect(s6, px, 1.56, 3.97, 2.15, fill=cfill, border=cborder, border_pt=bpt, radius=0.05)
    add_text(s6, px + 0.18, 1.68, 2.10, 0.28, name, font=FONT_HEAD, size=13.5, bold=True, color=PLUM)
    add_pill(s6, px + 2.08, 1.67, 1.72, 0.25, tag, fill=tbg, fg=tfg, font_size=7.8, bold=True)
    add_text(s6, px + 0.18, 2.00, 1.45, 0.42, amt, font=FONT_HEAD, size=22, bold=True, color=TANG_DEEP if bpt > 1.5 else PLUM)
    add_text(s6, px + 1.48, 2.14, 2.30, 0.26, sub, font=FONT_BODY, size=9.8, color=TEXT_SEC)
    add_text(s6, px + 0.18, 2.48, 3.62, 1.15, "\n".join(items), font=FONT_BODY, size=9.8, color=PLUM if bpt > 1.5 else TEXT_SEC, line_spacing=1.35)

# Bottom Left: Unit Economics Card
add_rect(s6, 0.50, 3.90, 5.75, 2.95, fill=WHITE, border=BORDER, border_pt=1.0, radius=0.05)
add_text(s6, 0.70, 4.04, 3.60, 0.28, "Unit Economics (Per Paid Season User)", font=FONT_HEAD, size=12.5, bold=True, color=PLUM)
add_pill(s6, 4.55, 4.03, 1.50, 0.26, "bKash / Nagad Ready", fill=SUCCESS_BG, fg=SUCCESS, font_size=8.4, bold=True)

kpis = [
    (0.70, 4.44, "৳1,650", "Blended Season ARPU (4-mo cycle)", PLUM),
    (3.45, 4.44, "~84%",   "Gross Margin (COGS ~৳260/season)", SUCCESS),
    (0.70, 5.26, "~৳180",  "Blended CAC (Viral PvP + Live Tests)", TANG_DEEP),
    (3.45, 5.26, "9.2×",   "LTV : CAC Ratio (1.2× avg repeat)", PLUM),
]
for kx, ky, kv, kl, kc in kpis:
    add_rect(s6, kx, ky, 2.60, 0.72, fill=CREAM_SOFT, border=BORDER, border_pt=0.8, radius=0.08)
    add_text(s6, kx + 0.14, ky + 0.06, 2.32, 0.34, kv, font=FONT_HEAD, size=18, bold=True, color=kc)
    add_text(s6, kx + 0.14, ky + 0.42, 2.32, 0.24, kl, font=FONT_BODY, size=8.6, color=TEXT_SEC)

add_plain_rect(s6, 0.70, 6.12, 5.35, 0.012, fill=BORDER)
add_text(s6, 0.70, 6.20, 5.35, 0.55, "Cost Control: Dynamic AI Fleet Balancer distributes load across cost-efficient nodes + caches verified chapter hints, capping AI cost under ৳35/user/month.", font=FONT_BODY, size=9.4, color=TEXT_SEC, line_spacing=1.22)

# Bottom Right: 3-Phase National Scalability Roadmap + Cap Mascot looking UP-RIGHT!
add_rect(s6, 6.45, 3.90, 6.38, 2.95, fill=WHITE, border=BORDER, border_pt=1.0, radius=0.05)
add_text(s6, 6.65, 4.04, 4.20, 0.28, "3-Phase National Scalability Roadmap", font=FONT_HEAD, size=12.5, bold=True, color=PLUM)
add_pill(s6, 11.55, 4.03, 1.08, 0.26, "64 Districts", fill=PEACH, fg=PLUM, font_size=8.6, bold=True)

phases = [
    ("Months 1–4", "Metro & Private Varsity Launch (Dhaka, Ctg, Sylhet)",
     "Target 5,000 active learners via BRACU/NSU/IBA & DU/BUET free daily tests and campus clubs."),
    ("Months 5–12", "64-District Expansion via BANBEIS + Printable OMR",
     "Activate college-vs-college ranks across 39,223 BANBEIS schools + rural OMR QR packs; 35k+ users."),
    ("Year 2+", "B2B College OMR SaaS & Vertical Expansion",
     "License Printable OMR + QR grading to district colleges; expand to HSC Board, BCS & SAT/IELTS."),
]
phy = 4.44
for pbadge, phead, pdesc in phases:
    add_rect(s6, 6.65, phy, 4.95, 0.72, fill=CREAM_SOFT, border=BORDER, border_pt=0.8, radius=0.08)
    add_pill(s6, 6.76, phy + 0.20, 0.92, 0.30, pbadge, fill=PLUM, fg=TANGERINE, font_size=8.4, bold=True)
    add_text(s6, 7.78, phy + 0.06, 3.74, 0.24, phead, font=FONT_HEAD, size=10.2, bold=True, color=PLUM)
    add_text(s6, 7.78, phy + 0.30, 3.74, 0.38, pdesc, font=FONT_BODY, size=8.6, color=TEXT_SEC, line_spacing=1.15)
    phy += 0.80

# Mascot: Cap looking UP-RIGHT beside the scalability roadmap (symbolizing growth!)
s6.shapes.add_picture(M_CAP_UP_RIGHT, Inches(11.66), Inches(5.32), height=Inches(1.38))


# ==============================================================================
# SLIDE 7: ARCHITECTURE, 10-DAY PLAN & UN SDG 4/10 (100% LIGHT) + PANDA LOOKING DOWN
# ==============================================================================
s7 = prs.slides.add_slide(BLANK_LAYOUT)
add_header_footer(s7, "06  •  TECHNICAL FEASIBILITY (15%) & UN SDG IMPACT (10%)", 7)

add_rich_title(s7, 0.50, 0.66, 12.3, 0.46, [
    ("Modular ", PLUM),
    ("10-Day Architecture", TANGERINE),
    (" Built for Measurable ", PLUM),
    ("UN SDG 4 & 10", SUCCESS),
    (" Impact", PLUM),
], size=22)

# Top Left: Clean Light Vector Architecture Diagram
add_rect(s7, 0.50, 1.24, 6.45, 3.92, fill=WHITE, border=BORDER, border_pt=1.0, radius=0.05)
add_text(s7, 0.70, 1.38, 3.80, 0.26, "Proposed Modular Architecture", font=FONT_HEAD, size=12.5, bold=True, color=PLUM)
add_pill(s7, 4.95, 1.37, 1.82, 0.25, "Open-Source (MIT)", fill=SUCCESS_BG, fg=SUCCESS, font_size=8.4, bold=True)

# 3 Architecture Columns inside the card
arch_cols = [
    (0.70, "CLIENT LAYER", TANGERINE, [
        ("Flutter / Web App", "KaTeX • Print OMR • QR", WHITE, BORDER),
        ("Ask Bhaiya & PvP", "SSE Chat • WS Live HUD", WHITE, BORDER),
        ("ROUND 1 MOCKUP", "Static UI Only (Pre-Dec 11)", PEACH_LIGHT, TANGERINE),
    ]),
    (2.78, "GATEWAY & SERVICES", PLUM, [
        ("Exam & OMR Service", "Fastify • QR Packs • FSRS", WHITE, BORDER),
        ("Bhaiya AI + Fleet", "Socratic RAG • Failover", SUCCESS_BG, SUCCESS),
        ("Battle WS & Ranks", "6-Digit PIN • Lua Atomic", WHITE, BORDER),
    ]),
    (4.86, "DATA & INFRA", PLUM, [
        ("PostgreSQL (Supabase)", "OMR Sets, Vault, RLS", WHITE, BORDER),
        ("Redis Cache", "ZSET Ranks & Locks", WHITE, BORDER),
        ("AI Fleet + Syllabus", "Grounded LaTeX Hints", WHITE, BORDER),
    ]),
]
for idx, (ax, ahead, hcol, boxes) in enumerate(arch_cols):
    add_rect(s7, ax, 1.76, 1.86, 3.22, fill=CREAM_SOFT, border=BORDER, border_pt=0.9, radius=0.06)
    add_text(s7, ax + 0.06, 1.84, 1.74, 0.24, ahead, font=FONT_HEAD, size=8.6, bold=True, color=hcol, align=PP_ALIGN.CENTER)
    by = 2.14
    for bt, bs, bfill, bcol in boxes:
        add_rect(s7, ax + 0.11, by, 1.64, 0.82, fill=bfill, border=bcol, border_pt=1.0, radius=0.08)
        add_text(s7, ax + 0.15, by + 0.14, 1.56, 0.26, bt, font=FONT_HEAD, size=9.2, bold=True, color=PLUM, align=PP_ALIGN.CENTER)
        add_text(s7, ax + 0.15, by + 0.42, 1.56, 0.30, bs, font=FONT_BODY, size=8.0, color=TEXT_SEC, align=PP_ALIGN.CENTER)
        by += 0.92
    if idx < 2:
        # Clean directional arrows between layers
        for ay in (2.42, 3.34, 4.26):
            add_text(s7, ax + 1.86, ay, 0.22, 0.26, "→", font=FONT_HEAD, size=12, bold=True, color=TANGERINE, align=PP_ALIGN.CENTER)

# Top Right: 10-Day Build Plan Card
add_rect(s7, 7.15, 1.24, 5.68, 3.92, fill=WHITE, border=BORDER, border_pt=1.0, radius=0.05)
add_text(s7, 7.35, 1.38, 3.50, 0.26, "10-Day Build Plan (Dec 11 – Dec 20)", font=FONT_HEAD, size=12.5, bold=True, color=PLUM)
add_pill(s7, 11.02, 1.37, 1.62, 0.25, "Rule 5.2 & 5.3 Safe", fill=PEACH, fg=PLUM, font_size=8.4, bold=True)

sprints = [
    ("Pre-Dec 11", "Round 1 Static Mockup Only: Deployed UI prototype & docs in fresh public repo. Zero backend/DB/AI code.", True),
    ("Days 1–3",   "Core Schema & Digital Exam: Supabase Auth/RLS, PostgreSQL schema, Fastify API & KaTeX exam runner.", False),
    ("Days 4–6",   "Print OMR + Bhaiya AI + FSRS: A4 OMR PDF/QR packs (P404-XXXXXX), Universal Vault & AI Fleet.", False),
    ("Days 7–8",   "1v1 PvP & Live Ranks: WebSocket PIN duels (15s sync), Redis Lua National/Varsity Ranks & trail.", False),
    ("Days 9–10",  "QA, Telemetry & Deploy: Offline queue tests, Bangla/KaTeX audit, README AI disclosures (≥8/10 days).", False),
]
spy = 1.76
for sday, sdesc, is_hl in sprints:
    add_rect(s7, 7.35, spy, 5.28, 0.58, fill=PEACH_LIGHT if is_hl else CREAM_SOFT, border=TANGERINE if is_hl else BORDER, border_pt=1.0 if is_hl else 0.8, radius=0.08)
    add_text(s7, 7.46, spy + 0.14, 0.96, 0.30, sday, font=FONT_HEAD, size=9.6, bold=True, color=TANG_DEEP)
    add_text(s7, 8.46, spy + 0.06, 4.08, 0.46, sdesc, font=FONT_BODY, size=8.8, color=PLUM if is_hl else TEXT_SEC, line_spacing=1.15)
    spy += 0.65

# Bottom Full-Width UN SDG 4 & 10 Impact Banner (Light Editorial with Emerald Border)
add_rect(s7, 0.50, 5.32, 12.333, 1.54, fill=WHITE, border=SUCCESS, border_pt=1.5, radius=0.05)
add_plain_rect(s7, 0.50, 5.32, 0.10, 1.54, fill=SUCCESS)

# Official SDG 4 Square Badge
add_rect(s7, 0.78, 5.56, 0.88, 0.96, fill=SDG_RED, border=None, radius=0.10)
add_text(s7, 0.78, 5.62, 0.88, 0.48, "4", font=FONT_HEAD, size=26, bold=True, color=WHITE, align=PP_ALIGN.CENTER)
add_text(s7, 0.78, 6.12, 0.88, 0.32, "QUALITY\nEDUCATION", font=FONT_HEAD, size=7.2, bold=True, color=WHITE, align=PP_ALIGN.CENTER, line_spacing=1.0)

add_text(s7, 1.80, 5.48, 4.15, 0.28, "UN SDG 4 (Targets 4.3, 4.4, 4.5) & SDG 10 (10.2)", font=FONT_HEAD, size=12, bold=True, color=SUCCESS)
add_text(s7, 1.80, 5.78, 4.15, 0.92,
         "• Targets 4.3 & 4.5: Affordable tertiary access & 4-board/rural equity via Printable OMR.\n• Targets 4.4 & 10.2: Analytical mastery & urban–rural inclusion across 64 districts.",
         font=FONT_BODY, size=9.4, color=TEXT_SEC, line_spacing=1.25)

# 3 Measurable KPI Boxes
sdg_kpis = [
    (6.15, "90%+", "Cost Reduction vs. Dhaka coaching (৳1,499 vs. ৳25,000+ tuition)"),
    (8.38, "≥40%", "Non-Dhaka Learner Share via BANBEIS EIIN & Printable OMR"),
    (10.61,"+22%", "Target Accuracy Lift over 30d via FSRS Vault & Bhaiya AI"),
]
for kx, kv, kl in sdg_kpis:
    add_rect(s7, kx, 5.48, 2.08, 1.22, fill=CREAM_SOFT, border=BORDER, border_pt=0.9, radius=0.08)
    add_text(s7, kx + 0.14, 5.56, 1.80, 0.38, kv, font=FONT_HEAD, size=20, bold=True, color=TANGERINE)
    add_text(s7, kx + 0.14, 5.96, 1.80, 0.66, kl, font=FONT_BODY, size=8.6, color=PLUM, line_spacing=1.18)

# Mascot: Panda looking DOWN perched cleanly on the top border of the SDG 4 Banner!
s7.shapes.add_picture(M_PANDA_DOWN, Inches(6.58), Inches(4.56), height=Inches(0.84))

# ==================== SAVE PPTX ====================
prs.save(OUT_PPTX)
print("SAVED:", OUT_PPTX, "SIZE:", os.path.getsize(OUT_PPTX))
