import os
from pptx import Presentation
from pptx.util import Inches, Pt
from pptx.dml.color import RGBColor
from pptx.enum.text import PP_ALIGN, MSO_ANCHOR
from pptx.enum.shapes import MSO_SHAPE

# ==================== PATHS ====================
BASE_DIR = r"d:\Prep404"
LOGO_LIGHT = os.path.join(BASE_DIR, "Brand Identity", "final_confirmed_logo", "prep404_horizontal_transparent.png")
OUT_PPTX = os.path.join(BASE_DIR, "docs", "pitch", "Prep404_Aethermind_2026_Pitch_Deck.pptx")

# ==================== STRICT MINIMALIST PALETTE ====================
# Pure white canvas + deep ink/plum typography + ONE restrained brand accent (#F28C28)
WHITE       = RGBColor(0xFF, 0xFF, 0xFF)
SURFACE     = RGBColor(0xF8, 0xF8, 0xFA)  # Barely-there neutral tint
LINE        = RGBColor(0xE4, 0xE4, 0xE7)  # Crisp 0.75pt hairline border
LINE_DARK   = RGBColor(0xD4, 0xD4, 0xD8)  # Structural divider
INK         = RGBColor(0x18, 0x18, 0x1B)  # Primary body ink
PLUM        = RGBColor(0x45, 0x20, 0x4F)  # Brand headings only
MUTED       = RGBColor(0x52, 0x52, 0x5B)  # Secondary body text
LIGHT_TXT   = RGBColor(0x71, 0x71, 0x7A)  # Captions / metadata
ACCENT      = RGBColor(0xF2, 0x8C, 0x28)  # Single restrained brand accent (Warm Tangerine)
ACCENT_SOFT = RGBColor(0xFF, 0xF7, 0xED)  # Ultra-light warm tint for 1 highlighted column

FONT_HEAD = "Outfit"
FONT_BODY = "Plus Jakarta Sans"

# ==================== PPTX SETUP (16:9) ====================
prs = Presentation()
prs.slide_width = Inches(13.333)
prs.slide_height = Inches(7.5)
BLANK = prs.slide_layouts[6]

def set_white_bg(slide):
    fill = slide.background.fill
    fill.solid()
    fill.fore_color.rgb = WHITE

def add_box(slide, x, y, w, h, fill=WHITE, border=LINE, border_pt=0.75):
    sh = slide.shapes.add_shape(MSO_SHAPE.RECTANGLE, Inches(x), Inches(y), Inches(w), Inches(h))
    if fill is not None:
        sh.fill.solid()
        sh.fill.fore_color.rgb = fill
    else:
        sh.fill.background()
    if border is not None:
        sh.line.color.rgb = border
        sh.line.width = Pt(border_pt)
    else:
        sh.line.fill.background()
    sh.shadow.inherit = False
    return sh

def add_rule(slide, x, y, w, h=0.012, color=LINE):
    return add_box(slide, x, y, w, h, fill=color, border=None, border_pt=0)

def add_text(slide, x, y, w, h, text, font=FONT_BODY, size=11, bold=False, color=INK, align=PP_ALIGN.LEFT, valign=MSO_ANCHOR.TOP, ls=1.22):
    tb = slide.shapes.add_textbox(Inches(x), Inches(y), Inches(w), Inches(h))
    tf = tb.text_frame
    tf.word_wrap = True
    tf.margin_left = Inches(0.02)
    tf.margin_right = Inches(0.02)
    tf.margin_top = Inches(0.01)
    tf.margin_bottom = Inches(0.01)
    tf.vertical_anchor = valign
    p = tf.paragraphs[0]
    p.alignment = align
    p.line_spacing = ls
    r = p.add_run()
    r.text = text
    r.font.name = font
    r.font.size = Pt(size)
    r.font.bold = bold
    r.font.color.rgb = color
    return tb

def add_rich(slide, x, y, w, h, parts, font=FONT_HEAD, size=24, bold=True, ls=1.15, align=PP_ALIGN.LEFT):
    tb = slide.shapes.add_textbox(Inches(x), Inches(y), Inches(w), Inches(h))
    tf = tb.text_frame
    tf.word_wrap = True
    tf.margin_left = Inches(0.02)
    tf.margin_right = Inches(0.02)
    tf.margin_top = Inches(0.01)
    tf.margin_bottom = Inches(0.01)
    p = tf.paragraphs[0]
    p.alignment = align
    p.line_spacing = ls
    for txt, col in parts:
        r = p.add_run()
        r.text = txt
        r.font.name = font
        r.font.size = Pt(size)
        r.font.bold = bold
        r.font.color.rgb = col
    return tb

def add_bullets(slide, x, y, w, h, items, size=9.8, color=MUTED, space_after=4, ls=1.20):
    tb = slide.shapes.add_textbox(Inches(x), Inches(y), Inches(w), Inches(h))
    tf = tb.text_frame
    tf.word_wrap = True
    tf.margin_left = Inches(0.02)
    tf.margin_right = Inches(0.02)
    tf.margin_top = Inches(0.01)
    tf.margin_bottom = Inches(0.01)
    for idx, item in enumerate(items):
        p = tf.paragraphs[0] if idx == 0 else tf.add_paragraph()
        p.space_after = Pt(space_after)
        p.line_spacing = ls
        rb = p.add_run()
        rb.text = "—  "
        rb.font.name = FONT_BODY
        rb.font.size = Pt(size)
        rb.font.bold = True
        rb.font.color.rgb = ACCENT
        if isinstance(item, tuple):
            lead, rest = item
            r1 = p.add_run()
            r1.text = lead
            r1.font.name = FONT_BODY
            r1.font.size = Pt(size)
            r1.font.bold = True
            r1.font.color.rgb = INK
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

def add_chrome(slide, section_kicker, page_num):
    set_white_bg(slide)
    # Ultra-thin top accent line
    add_rule(slide, 0, 0, 13.333, 0.04, ACCENT)
    # Section kicker (plain typography, no pill box)
    add_text(slide, 0.60, 0.28, 7.5, 0.26, section_kicker.upper(), font=FONT_HEAD, size=9.2, bold=True, color=ACCENT)
    # Official horizontal logo top-right
    slide.shapes.add_picture(LOGO_LIGHT, Inches(11.45), Inches(0.18), height=Inches(0.42))
    # Subtle header divider
    add_rule(slide, 0.60, 0.62, 12.133, 0.01, LINE)
    # Footer hairline + minimal metadata
    add_rule(slide, 0.60, 7.02, 12.133, 0.01, LINE)
    add_text(slide, 0.60, 7.09, 8.8, 0.26, "Prep404  |  Aethermind 2026 National Innovation Challenge (BUCC)  |  Open-Source (MIT)", font=FONT_BODY, size=8.5, color=LIGHT_TXT)
    add_text(slide, 11.70, 7.09, 1.033, 0.26, f"0{page_num} / 07", font=FONT_HEAD, size=9.0, bold=True, color=PLUM, align=PP_ALIGN.RIGHT)


# ==============================================================================
# SLIDE 1: COVER — PURE WHITE SWISS MINIMALIST
# ==============================================================================
s1 = prs.slides.add_slide(BLANK)
set_white_bg(s1)
add_rule(s1, 0, 0, 13.333, 0.05, ACCENT)

# Top metadata row (plain typography)
add_text(s1, 0.70, 0.48, 6.2, 0.26, "AETHERMIND 2026  •  NATIONAL INNOVATION CHALLENGE (BUCC)", font=FONT_HEAD, size=9.5, bold=True, color=MUTED)
add_text(s1, 7.30, 0.48, 5.333, 0.26, "Category 2.6: Edtech   |   UN SDG 4 (4.3, 4.4, 4.5) & 10.2", font=FONT_HEAD, size=9.5, bold=True, color=PLUM, align=PP_ALIGN.RIGHT)
add_rule(s1, 0.70, 0.82, 11.933, 0.01, LINE)

# Official Hero Logo
s1.shapes.add_picture(LOGO_LIGHT, Inches(0.65), Inches(1.22), width=Inches(3.85))

# Headline
add_rich(s1, 0.70, 2.68, 10.8, 1.15, [
    ("AI-Powered Adaptive University Admission & Exam Readiness Platform for ", PLUM),
    ("Bangladesh", ACCENT),
], size=31, ls=1.14)

# Crisp 2-line description
add_text(
    s1, 0.70, 3.92, 9.8, 0.80,
    "Combining timed digital exams, offline Printable A4 OMR + QR grading, a universal FSRS Mistake Vault, and our multilingual “Prep404 Bhaiya” AI Mentor — at less than 1/15th the cost of Dhaka coaching.",
    font=FONT_BODY, size=13.5, color=MUTED, ls=1.35
)

# Clean 4-column typographic stat strip (separated by thin vertical hairlines — zero cards!)
add_rule(s1, 0.70, 5.02, 11.933, 0.012, LINE_DARK)
cover_stats = [
    ("1.45M+", "Annual Admission Aspirants", "HSC, Alim & O/A-Level students competing for <80,000 public seats."),
    ("90%+",   "Cost Reduction vs. Coaching", "৳1,499/season Pro Pass vs. ৳25,000+ Dhaka tuition & living costs."),
    ("39,223", "BANBEIS Schools Indexed", "Nationwide 4-board mapping across BUET, DU, Medical, GST & Private."),
    ("10 Days","Compliant MVP Sprint", "Static UI mockup in Round 1; full backend & AI built Dec 11–20."),
]
sx = 0.70
sw = 2.82
for i, (num, title, desc) in enumerate(cover_stats):
    add_text(s1, sx, 5.20, sw, 0.44, num, font=FONT_HEAD, size=25, bold=True, color=ACCENT)
    add_text(s1, sx, 5.66, sw, 0.26, title, font=FONT_HEAD, size=10.5, bold=True, color=PLUM)
    add_text(s1, sx, 5.93, sw, 0.62, desc, font=FONT_BODY, size=9.2, color=MUTED, ls=1.22)
    if i < 3:
        add_rule(s1, sx + sw + 0.09, 5.22, 0.01, 1.25, LINE)
    sx += sw + 0.21

# Clean Cover Footer
add_rule(s1, 0.70, 6.86, 11.933, 0.01, LINE)
add_text(s1, 0.70, 6.96, 6.5, 0.28, "Round 1 Preliminary Submission  •  Lean Canvas & Pitch Deck (7 Slides)", font=FONT_BODY, size=9.5, bold=True, color=INK)
add_text(s1, 7.40, 6.96, 5.233, 0.28, "Team FourZeroFour  •  Open-Source (MIT)  •  December 5, 2026", font=FONT_BODY, size=9.5, color=MUTED, align=PP_ALIGN.RIGHT)


# ==============================================================================
# SLIDE 2: PROBLEM STATEMENT (30% — PART 1)
# ==============================================================================
s2 = prs.slides.add_slide(BLANK)
add_chrome(s2, "01  •  Problem Statement & Bangladesh Reality  (30% Rubric Weight)", 2)

add_rich(s2, 0.60, 0.78, 12.1, 0.46, [
    ("1.45M+ HSC Graduates Face an Unfair, ", PLUM),
    ("Dhaka-Locked", ACCENT),
    (" Admission Bottleneck", PLUM),
], size=23)
add_text(s2, 0.60, 1.26, 11.8, 0.30, "Traditional coaching excludes rural talent by price and geography, while passive video apps fail to train real exam temperament.", font=FONT_BODY, size=11.2, color=MUTED)

# Left Column: 3 Numbered Editorial Blocks separated by thin hairlines (no box clutter)
probs = [
    ("01", "Geographic, Connectivity & Financial Exclusion Across 64 Districts",
     "Top admission coaching is concentrated in Dhaka (Farmgate/Nilkhet). Tuition (৳18,000–৳35,000) plus 4 months of hostel & food (৳40,000–৳60,000) totals ৳60,000–৳95,000 per season—locking out district families, while unstable internet disrupts online-only test sites."),
    ("02", "Passive Video Learning Fails Under Real Exam Pressure",
     "Existing EdTech apps rely on recorded lectures and flat quizzes. Students rarely practice physical paper OMR bubbling, university-specific marking rules (-0.25 penalty for DU/BUET/Medical vs. 0.00 for private universities), or authentic Bengali + KaTeX math stems."),
    ("03", "Zero Diagnostic Loop or Accessible Conceptual Mentorship",
     "Offline paper model tests return only a raw score days later. Students cannot track recurring weak topics, forget solved concepts without spaced repetition, and lack an affordable Bangla/Banglish mentor for instant step-by-step guidance."),
]
py = 1.78
for idx, (num, title, body) in enumerate(probs):
    add_text(s2, 0.60, py, 0.55, 0.40, num, font=FONT_HEAD, size=20, bold=True, color=ACCENT)
    add_text(s2, 1.22, py + 0.02, 6.55, 0.30, title, font=FONT_HEAD, size=13, bold=True, color=PLUM)
    add_text(s2, 1.22, py + 0.34, 6.55, 0.96, body, font=FONT_BODY, size=10.3, color=MUTED, ls=1.28)
    if idx < 2:
        add_rule(s2, 0.60, py + 1.44, 7.17, 0.01, LINE)
    py += 1.62

# Vertical divider between left & right columns
add_rule(s2, 8.05, 1.78, 0.01, 4.90, LINE)

# Right Column: Minimalist Horizontal Cost Comparison Chart
add_text(s2, 8.38, 1.78, 4.35, 0.28, "ADMISSION PREP COST GAP (PER SEASON)", font=FONT_HEAD, size=10, bold=True, color=PLUM)

bars = [
    ("Dhaka Coaching + Relocation", "৳75,000+", 1.00, LINE_DARK, INK),
    ("Offline Coaching Tuition Only", "৳25,000", 0.38, LINE_DARK, MUTED),
    ("Video-Only EdTech Courses", "৳5,500", 0.16, LINE_DARK, MUTED),
    ("Prep404 Pro Season Pass", "৳1,499  (90%+ Savings)", 0.07, ACCENT, ACCENT),
]
by = 2.22
for label, val, pct, bcol, vcol in bars:
    add_text(s2, 8.38, by, 2.55, 0.24, label, font=FONT_BODY, size=9.6, bold=(bcol == ACCENT), color=INK)
    add_text(s2, 10.60, by, 2.13, 0.24, val, font=FONT_HEAD, size=9.6, bold=True, color=vcol, align=PP_ALIGN.RIGHT)
    add_box(s2, 8.38, by + 0.27, 4.35, 0.13, fill=SURFACE, border=None)
    add_box(s2, 8.38, by + 0.27, max(0.30, 4.35 * pct), 0.13, fill=bcol, border=None)
    by += 0.62

# Clean Root Cause & Scope Summary (subtle neutral surface, thin left accent rule)
add_box(s2, 8.38, 4.82, 4.35, 1.85, fill=SURFACE, border=LINE, border_pt=0.75)
add_rule(s2, 8.38, 4.82, 0.05, 1.85, ACCENT)
add_text(s2, 8.58, 4.96, 3.98, 0.22, "ROOT CAUSE & TARGET TRACKS", font=FONT_HEAD, size=9.5, bold=True, color=PLUM)
add_text(s2, 8.58, 5.22, 3.98, 0.68, "Students don't lack static lectures—they lack an affordable, offline-resilient testing & Bhaiya AI diagnostic engine.", font=FONT_BODY, size=9.8, color=INK, ls=1.24)
add_text(s2, 8.58, 5.96, 3.98, 0.60, "Covers Bangla Medium, English Version, O/A-Level & Alim across BUET, Medical, DU/GST & BRACU/NSU/IBA.", font=FONT_BODY, size=9.2, color=MUTED, ls=1.22)


# ==============================================================================
# SLIDE 3: SOLUTION & CORE USER FLOW (30% — PART 2)
# ==============================================================================
s3 = prs.slides.add_slide(BLANK)
add_chrome(s3, "02  •  Proposed Solution & Core User Flow  (30% Rubric Weight)", 3)

add_rich(s3, 0.60, 0.78, 12.1, 0.46, [
    ("Physical-Exam Rigor Meets ", PLUM),
    ("Bhaiya AI", ACCENT),
    (" & Offline OMR Equity", PLUM),
], size=23)
add_text(s3, 0.60, 1.26, 11.8, 0.30, "Zero distraction feeds — every minute inside Prep404 builds exam speed, accuracy, and long-term conceptual retention.", font=FONT_BODY, size=11.2, color=MUTED)

# Top 4-Step User Flow (Clean horizontal typographic columns with top rule)
steps = [
    ("01", "4-Board Onboarding", "Select Bangla, English Version, O/A-Level or Alim, target units & BANBEIS school."),
    ("02", "Digital or Print OMR", "Take timed KaTeX digital exams OR print A4 OMR PDFs & scan QR (P404-XXXXXX)."),
    ("03", "Vault & Ask Bhaiya", "Mistakes auto-log to FSRS Mistake Vault; Bhaiya AI gives Bangla/EN step-by-step hints."),
    ("04", "Trail, PvP & Ranks", "Climb sinusoidal syllabus milestones, 1v1 PIN duels & National/Varsity Ranks."),
]
fx = 0.60
fw = 2.86
for idx, (num, title, desc) in enumerate(steps):
    add_box(s3, fx, 1.72, fw, 1.22, fill=SURFACE, border=LINE, border_pt=0.75)
    add_rule(s3, fx, 1.72, fw, 0.04, ACCENT if idx == 0 else PLUM)
    add_text(s3, fx + 0.14, 1.84, 0.42, 0.26, num, font=FONT_HEAD, size=11, bold=True, color=ACCENT)
    add_text(s3, fx + 0.50, 1.84, fw - 0.62, 0.26, title, font=FONT_HEAD, size=11.5, bold=True, color=PLUM)
    add_text(s3, fx + 0.14, 2.15, fw - 0.28, 0.70, desc, font=FONT_BODY, size=9.2, color=MUTED, ls=1.22)
    if idx < 3:
        add_text(s3, fx + fw + 0.01, 2.16, 0.21, 0.30, "→", font=FONT_HEAD, size=13, bold=True, color=ACCENT, align=PP_ALIGN.CENTER)
    fx += fw + 0.23

# 2x2 Clean Editorial Pillars Grid
pillars = [
    (0.60, 3.20, "1. Digital Exam + Printable OMR & QR Scanner",
     "Clean vertical digital runner (All | Answered | Left, KaTeX math, exact varsity penalties: -0.25 or 0.00, SQLite offline queue) plus Printable A4 OMR PDF packs with embedded vector QR codes (P404-XXXXXX) for instant paper-to-cloud camera grading.",
     "Real paper OMR practice   •   Idempotent submission   •   Offline-resilient"),
    (6.82, 3.20, "2. “Prep404 Bhaiya” Multilingual AI Mentor",
     "Not a basic prompt wrapper. Mirrors Bangla, Banglish & English with native Markdown + KaTeX rendering, inspects the student's chosen distractor option against NCTB syllabus context, and routes queries via a multi-node AI Fleet Balancer with failover.",
     "Distractor error analysis   •   Syllabus-grounded RAG   •   Dynamic fleet routing"),
    (0.60, 5.10, "3. Universal FSRS Mistake Vault & Analytics",
     "Automatically records every missed or skipped question across all exam modes, ranks weak topics by deficit impact (2 × wrong + skipped), tracks memory stability decay via FSRS spaced repetition, and launches 1-tap 15-question adaptive re-tests.",
     "Universal error ledger   •   FSRS decay tracking   •   Varsity readiness score"),
    (6.82, 5.10, "4. 1v1 PvP Arena, Live Ranks & Hiking Trail",
     "Real-time WebSocket 2–8 player 6-digit PIN duels (15s/question), dedicated Ranks tab (University Today & National Overall via Redis Lua atomic rank), sinusoidal syllabus hiking roadmap, and 7 Greek Leagues (Alpha → Omega).",
     "Dedicated Ranks tab   •   Study streak shields   •   Zero passive XP"),
]
for px, py, title, body, foot in pillars:
    add_box(s3, px, py, 5.91, 1.72, fill=WHITE, border=LINE, border_pt=0.75)
    add_rule(s3, px, py, 0.045, 1.72, PLUM)
    add_text(s3, px + 0.20, py + 0.14, 5.55, 0.28, title, font=FONT_HEAD, size=12.8, bold=True, color=PLUM)
    add_text(s3, px + 0.20, py + 0.46, 5.55, 0.82, body, font=FONT_BODY, size=9.8, color=MUTED, ls=1.24)
    add_rule(s3, px + 0.20, py + 1.34, 5.55, 0.01, LINE)
    add_text(s3, px + 0.20, py + 1.41, 5.55, 0.24, foot, font=FONT_HEAD, size=8.8, bold=True, color=INK)


# ==============================================================================
# SLIDE 4: MARKET RESEARCH & TARGET AUDIENCE (25%)
# ==============================================================================
s4 = prs.slides.add_slide(BLANK)
add_chrome(s4, "03  •  Market Research, Target Audience & Positioning  (25% Rubric Weight)", 4)

add_rich(s4, 0.60, 0.78, 12.1, 0.46, [
    ("A Recurring ", PLUM),
    ("৳2,900+ Cr", ACCENT),
    (" Annual Market Underserved in Diagnostic Testing", PLUM),
], size=23)
add_text(s4, 0.60, 1.26, 11.8, 0.30, "Every year, a fresh cohort of 1.45M+ Bangladeshi students enters the high-stakes university admission cycle (BANBEIS / Education Board).", font=FONT_BODY, size=11.0, color=MUTED)

# Left: Clean TAM / SAM / SOM Stack
add_text(s4, 0.60, 1.72, 5.20, 0.26, "MARKET SIZING (BANGLADESH ADMISSION SECTOR)", font=FONT_HEAD, size=9.8, bold=True, color=PLUM)

tiers = [
    ("TAM", "1.45M+ Students / Yr", "All HSC, Alim & O/A-Level candidates nationwide (~৳2,900 Cr / $240M+ annual coaching, guidebook & model test spend).", False),
    ("SAM", "650,000 Digital Aspirants", "Smartphone-active candidates targeting Engineering, Medical, DU/GST & Private Varsities (~৳97 Cr serviceable software market).", False),
    ("SOM", "35,000 Active  •  8,000 Paid", "Year 1–2 capture (~1.2% of SAM) generating ৳1.2–1.6 Cr ARR via seasonal passes & private varsity tracks.", True),
]
ty = 2.08
for tag, val, desc, hl in tiers:
    add_box(s4, 0.60, ty, 5.15, 1.02, fill=PLUM if hl else SURFACE, border=None if hl else LINE, border_pt=0 if hl else 0.75)
    add_text(s4, 0.76, ty + 0.14, 0.65, 0.26, tag, font=FONT_HEAD, size=10.5, bold=True, color=ACCENT if hl else PLUM)
    add_text(s4, 1.48, ty + 0.10, 4.12, 0.28, val, font=FONT_HEAD, size=14, bold=True, color=WHITE if hl else PLUM)
    add_text(s4, 1.48, ty + 0.40, 4.12, 0.56, desc, font=FONT_BODY, size=9.1, color=RGBColor(0xE4, 0xE4, 0xE7) if hl else MUTED, ls=1.20)
    ty += 1.12

# Target Customer Segments (Clean editorial list, no pill clutter)
add_text(s4, 0.60, 5.54, 5.15, 0.24, "VALIDATED TARGET CUSTOMER SEGMENTS", font=FONT_HEAD, size=9.5, bold=True, color=PLUM)
add_bullets(s4, 0.60, 5.82, 5.15, 1.05, [
    ("District HSC Science & GST (64 Districts): ", "Price-sensitive rural/semi-urban candidates."),
    ("Private Varsity Applicants: ", "BRACU, NSU, IBA, EWU, AUST mock-test seekers."),
    ("Engineering, Medical & Second-Timers: ", "High-intensity retakers needing weak-topic drills."),
], size=9.3, space_after=3, ls=1.18)

# Right: Clean Monochrome + Single-Accent Competitive Matrix
add_text(s4, 6.08, 1.72, 6.65, 0.26, "COMPETITIVE POSITIONING MATRIX", font=FONT_HEAD, size=9.8, bold=True, color=PLUM)

tbl_shape = s4.shapes.add_table(7, 5, Inches(6.08), Inches(2.08), Inches(6.65), Inches(3.40))
tbl = tbl_shape.table
for ci, cw in enumerate([1.95, 1.15, 1.20, 1.10, 1.25]):
    tbl.columns[ci].width = Inches(cw)

headers = ["Criteria", "Offline\n(Udvash)", "Video EdTech\n(10MS/Shikho)", "Quiz Apps\n/ PDFs", "Prep404"]
rows_m = [
    ["Season Cost",        "৳20k–35k+",  "৳4k–8k",      "Free/Low",   "৳1,499"],
    ["Print OMR + QR",     "Center Only","No",          "No",         "A4 PDF + QR"],
    ["Bhaiya AI Mentor",   "No",         "Basic Chat",  "No",         "Bangla/EN AI"],
    ["FSRS Mistake Vault", "Manual",     "No",          "No",         "Automated"],
    ["Live 1v1 & Ranks",   "Delayed",    "No",          "No",         "WS + Redis"],
    ["4 Boards + Private", "Siloed",     "Mostly HSC",  "Fragmented", "Unified"],
]

for ci, htxt in enumerate(headers):
    cell = tbl.cell(0, ci)
    cell.fill.solid()
    cell.fill.fore_color.rgb = PLUM if ci == 4 else SURFACE
    cell.vertical_anchor = MSO_ANCHOR.MIDDLE
    p = cell.text_frame.paragraphs[0]
    p.alignment = PP_ALIGN.LEFT if ci == 0 else PP_ALIGN.CENTER
    r = p.add_run()
    r.text = htxt
    r.font.name = FONT_HEAD
    r.font.size = Pt(9.0)
    r.font.bold = True
    r.font.color.rgb = WHITE if ci == 4 else PLUM

for ri, rdata in enumerate(rows_m, start=1):
    for ci, val in enumerate(rdata):
        cell = tbl.cell(ri, ci)
        cell.fill.solid()
        cell.fill.fore_color.rgb = SURFACE if ci == 4 else (WHITE if ri % 2 == 1 else SURFACE)
        cell.vertical_anchor = MSO_ANCHOR.MIDDLE
        p = cell.text_frame.paragraphs[0]
        p.alignment = PP_ALIGN.LEFT if ci == 0 else PP_ALIGN.CENTER
        r = p.add_run()
        r.text = val
        r.font.name = FONT_BODY
        r.font.size = Pt(8.9)
        r.font.bold = (ci == 0 or ci == 4)
        r.font.color.rgb = PLUM if ci == 4 else (INK if ci == 0 else MUTED)

# Clean Strategic White Space Box
add_box(s4, 6.08, 5.66, 6.65, 1.12, fill=SURFACE, border=LINE, border_pt=0.75)
add_rule(s4, 6.08, 5.66, 0.05, 1.12, ACCENT)
add_text(s4, 6.28, 5.78, 6.30, 0.22, "STRATEGIC WHITE SPACE", font=FONT_HEAD, size=9.5, bold=True, color=PLUM)
add_text(s4, 6.28, 6.02, 6.30, 0.66, "Offline coaching owns paper OMR rigor but fails on access and cost. Video EdTech owns lectures but fails on active testing. Prep404 bridges physical OMR, Bhaiya AI diagnostics, and FSRS retention nationwide.", font=FONT_BODY, size=9.5, color=MUTED, ls=1.24)


# ==============================================================================
# SLIDE 5: CLEAN ARCHITECTURAL 9-BLOCK LEAN CANVAS (20% — PART 1)
# ==============================================================================
s5 = prs.slides.add_slide(BLANK)
add_chrome(s5, "04  •  Official Lean Canvas  (9-Block Business Blueprint)", 5)

add_rich(s5, 0.60, 0.74, 12.1, 0.42, [
    ("Prep404 Lean Canvas — ", PLUM),
    ("Social Good", ACCENT),
    (" with a Sustainable Business Engine", PLUM),
], size=22)

def add_lc(x, y, w, h, num, title, items, fill=WHITE, border=LINE_DARK, subhead=None, subitems=None, top_accent=False):
    add_box(s5, x, y, w, h, fill=fill, border=border, border_pt=0.75)
    if top_accent:
        add_rule(s5, x, y, w, 0.045, ACCENT)
    add_text(s5, x + 0.12, y + 0.10, w - 0.40, 0.22, title, font=FONT_HEAD, size=9.2, bold=True, color=PLUM)
    add_text(s5, x + w - 0.32, y + 0.10, 0.22, 0.22, str(num), font=FONT_HEAD, size=8.8, bold=True, color=ACCENT, align=PP_ALIGN.RIGHT)
    add_rule(s5, x + 0.12, y + 0.34, w - 0.24, 0.01, LINE)
    add_bullets(s5, x + 0.10, y + 0.40, w - 0.20, h - 0.48, items, size=8.8, color=MUTED, space_after=3, ls=1.18)
    if subhead and subitems:
        sy = y + h - 0.96
        add_rule(s5, x + 0.12, sy - 0.06, w - 0.24, 0.01, LINE)
        add_text(s5, x + 0.12, sy, w - 0.24, 0.20, subhead, font=FONT_HEAD, size=8.2, bold=True, color=PLUM)
        add_bullets(s5, x + 0.10, sy + 0.20, w - 0.20, 0.68, subitems, size=8.5, color=MUTED, space_after=2, ls=1.15)

cw = 2.426
x0 = 0.60
y_top = 1.28
h_full = 4.18
h_half = 2.09

# Seamless architectural grid (zero gaps — crisp blueprint hairlines!)
add_lc(x0, y_top, cw, h_full, 1, "PROBLEM", [
    ("Cost & Access: ", "Dhaka coaching + living costs ৳60k–95k/season."),
    ("No Exam Rigor: ", "Video apps lack printable OMR, varsity penalties & KaTeX."),
    ("No Diagnostics: ", "No FSRS error vault or Bangla/EN AI mentor."),
], subhead="EXISTING ALTERNATIVES", subitems=["Offline coaching (Udvash/Retina), printed guidebooks, passive YouTube/video courses."])

add_lc(x0 + cw, y_top, cw, h_half, 4, "SOLUTION", [
    ("Digital + Print OMR: ", "KaTeX exams + A4 OMR PDF/QR."),
    ("Bhaiya AI: ", "Bangla/EN hints via Fleet Balancer."),
    ("FSRS Vault & PvP: ", "Weak-topic drills & live Ranks."),
])
add_lc(x0 + cw, y_top + h_half, cw, h_half, 8, "KEY METRICS", [
    "Weekly Active Exam Takers (WAET)",
    "Printable OMR Packs Scanned / Mo",
    "Free → Paid Season Pass Conv. %",
    "Avg Net Accuracy Gain (+% / 30d)",
])

add_lc(x0 + 2 * cw, y_top, cw, h_full, 3, "UNIQUE VALUE PROP", [
    ("“Failure Not Found”: ", "Offline-ready OMR rigor & Bhaiya AI at 1/15th coaching cost."),
    "Bridges physical paper OMR & digital AI via QR packs.",
    "4-board parity: Bangla, EN Version, O/A-Level & Alim.",
    "Zero distraction feeds; 100% exam velocity.",
], fill=SURFACE, border=LINE_DARK, top_accent=True,
   subhead="HIGH-LEVEL CONCEPT", subitems=["Duolingo's habit science + Udvash's OMR rigor + Bhaiya AI."])

add_lc(x0 + 3 * cw, y_top, cw, h_half, 9, "UNFAIR ADVANTAGE", [
    ("39,223 BANBEIS ", "institution graph for local college ranks."),
    "Printable A4 OMR + QR offline-to-cloud diagnostic loop.",
    "Dynamic AI Fleet Balancer cutting inference cost >70%.",
])
add_lc(x0 + 3 * cw, y_top + h_half, cw, h_half, 5, "CHANNELS", [
    "Free Daily National Live Model Tests (organic)",
    "Viral 1v1 PvP 6-digit PIN duels & scorecards",
    "Campus Ambassadors & Printable OMR packs",
])

add_lc(x0 + 4 * cw, y_top, cw, h_full, 2, "CUSTOMER SEGMENTS", [
    ("HSC / Alim Aspirants: ", "Engineering, Medical, DU & GST clusters."),
    ("Private Varsity: ", "BRACU, NSU, IBA, EWU, AUST applicants."),
    ("Second-Timers: ", "Retakers needing targeted weak-topic drills."),
], subhead="EARLY ADOPTERS", subitems=["District HSC Science/GST & Dhaka private varsity candidates with Android phones."])

# Bottom Row: Cost Structure & Revenue Streams (seamless 50/50 split)
y_bot = y_top + h_full
h_bot = 1.40
half_w = (cw * 5) / 2.0

add_box(s5, x0, y_bot, half_w, h_bot, fill=WHITE, border=LINE_DARK, border_pt=0.75)
add_text(s5, x0 + 0.14, y_bot + 0.10, 4.5, 0.22, "COST STRUCTURE", font=FONT_HEAD, size=9.2, bold=True, color=PLUM)
add_text(s5, x0 + half_w - 0.32, y_bot + 0.10, 0.22, 0.22, "7", font=FONT_HEAD, size=8.8, bold=True, color=ACCENT, align=PP_ALIGN.RIGHT)
add_rule(s5, x0 + 0.14, y_bot + 0.34, half_w - 0.28, 0.01, LINE)
cx = x0 + 0.14
for ct, cd in [
    ("Cloud & Realtime Infra", "Supabase Postgres, Redis & Fastify (~৳45k/mo at 10k users)."),
    ("AI Fleet & Caching", "Load-balanced GPU/LLM fleet + cached hints (~৳35/user/mo)."),
    ("Content & Acquisition", "Academic QA moderators, ambassadors & bKash 1.5% fee."),
]:
    add_text(s5, cx, y_bot + 0.42, 1.88, 0.22, ct, font=FONT_HEAD, size=8.6, bold=True, color=INK)
    add_text(s5, cx, y_bot + 0.64, 1.88, 0.68, cd, font=FONT_BODY, size=8.3, color=MUTED, ls=1.18)
    cx += 1.94

rx0 = x0 + half_w
add_box(s5, rx0, y_bot, half_w, h_bot, fill=WHITE, border=LINE_DARK, border_pt=0.75)
add_text(s5, rx0 + 0.14, y_bot + 0.10, 4.5, 0.22, "REVENUE STREAMS", font=FONT_HEAD, size=9.2, bold=True, color=PLUM)
add_text(s5, rx0 + half_w - 0.32, y_bot + 0.10, 0.22, 0.22, "6", font=FONT_HEAD, size=8.8, bold=True, color=ACCENT, align=PP_ALIGN.RIGHT)
add_rule(s5, rx0 + 0.14, y_bot + 0.34, half_w - 0.28, 0.01, LINE)
rx = rx0 + 0.14
for rt, rd in [
    ("Prep404 Pro Pass", "৳499/mo or ৳1,499/season (Exams, Print OMR, Bhaiya AI, PvP)."),
    ("Varsity Elite Pass", "৳999/mo or ৳2,499/season (BRACU/NSU/IBA mocks & PDFs)."),
    ("B2B Institutional SaaS", "White-label Printable OMR & analytics for colleges (Year 2)."),
]:
    add_text(s5, rx, y_bot + 0.42, 1.88, 0.22, rt, font=FONT_HEAD, size=8.6, bold=True, color=PLUM)
    add_text(s5, rx, y_bot + 0.64, 1.88, 0.68, rd, font=FONT_BODY, size=8.3, color=MUTED, ls=1.18)
    rx += 1.94


# ==============================================================================
# SLIDE 6: BUSINESS MODEL, UNIT ECONOMICS & SCALABILITY (20% — PART 2)
# ==============================================================================
s6 = prs.slides.add_slide(BLANK)
add_chrome(s6, "05  •  Business Model, Unit Economics & Scalability  (20% Rubric Weight)", 6)

add_rich(s6, 0.60, 0.78, 12.1, 0.46, [
    ("Localized ", PLUM),
    ("bKash/Nagad", ACCENT),
    (" Freemium Model with 84% Gross Margin", PLUM),
], size=23)
add_text(s6, 0.60, 1.26, 11.8, 0.30, "Designed for Bangladeshi student purchasing power — high-volume seasonal passes backed by organic viral acquisition.", font=FONT_BODY, size=11.2, color=MUTED)

# Top Row: 3 Clean Pricing Columns
tiers_p = [
    (0.60, "Free Starter", "Acquisition Tier", "৳0", "/ forever", False, [
        "1 Daily Live National Model Test",
        "Core Chapter Question Bank Access",
        "University Today & National Ranks",
        "Basic Study Streak & Analytics",
    ]),
    (4.74, "Prep404 Pro Pass", "Most Popular • Save 40%", "৳1,499", "/ season (or ৳499/mo)", True, [
        "Unlimited Digital & Printable OMR Packs",
        "Full Step-by-Step KaTeX Solutions",
        "Bhaiya AI Mentor & FSRS Mistake Vault",
        "Unlimited 1v1 PvP Arena & Streak Shields",
    ]),
    (8.88, "Varsity Elite Pass", "High-Margin Tier", "৳2,499", "/ season (or ৳999/mo)", False, [
        "Everything in Prep404 Pro Pass",
        "Specialized BRACU, NSU, IBA, EWU Mocks",
        "Unlimited Offline A4 OMR PDF Archives",
        "Priority Doubt Resolution & Zero Ads",
    ]),
]
for px, name, subtag, amt, cycle, hl, items in tiers_p:
    add_box(s6, px, 1.72, 3.85, 2.22, fill=PLUM if hl else WHITE, border=None if hl else LINE, border_pt=0 if hl else 0.75)
    add_rule(s6, px, 1.72, 3.85, 0.045, ACCENT if hl else PLUM)
    add_text(s6, px + 0.18, 1.86, 2.05, 0.26, name, font=FONT_HEAD, size=13, bold=True, color=WHITE if hl else PLUM)
    add_text(s6, px + 2.15, 1.88, 1.52, 0.24, subtag, font=FONT_HEAD, size=8.4, bold=True, color=ACCENT if hl else LIGHT_TXT, align=PP_ALIGN.RIGHT)
    add_text(s6, px + 0.18, 2.18, 1.40, 0.40, amt, font=FONT_HEAD, size=22, bold=True, color=ACCENT if hl else INK)
    add_text(s6, px + 1.42, 2.31, 2.25, 0.24, cycle, font=FONT_BODY, size=9.5, color=RGBColor(0xD4, 0xD4, 0xD8) if hl else MUTED)
    add_rule(s6, px + 0.18, 2.64, 3.49, 0.01, RGBColor(0x63, 0x39, 0x6E) if hl else LINE)
    add_bullets(s6, px + 0.18, 2.74, 3.49, 1.12, items, size=9.4, color=WHITE if hl else MUTED, space_after=3, ls=1.18)

# Bottom Left: Unit Economics
add_text(s6, 0.60, 4.20, 5.60, 0.24, "UNIT ECONOMICS  (PER PAID SEASON USER  •  BKASH / NAGAD)", font=FONT_HEAD, size=9.5, bold=True, color=PLUM)
kpis = [
    (0.60, 4.54, "৳1,650", "Blended Season ARPU (4-mo cycle)", PLUM),
    (3.45, 4.54, "~84%",   "Gross Margin (COGS ~৳260/season)", ACCENT),
    (0.60, 5.38, "~৳180",  "Blended CAC (Viral PvP + Live Tests)", INK),
    (3.45, 5.38, "9.2×",   "LTV : CAC Ratio (1.2× avg repeat)", PLUM),
]
for kx, ky, kv, kl, kc in kpis:
    add_box(s6, kx, ky, 2.68, 0.72, fill=SURFACE, border=LINE, border_pt=0.75)
    add_text(s6, kx + 0.14, ky + 0.07, 2.40, 0.34, kv, font=FONT_HEAD, size=18, bold=True, color=kc)
    add_text(s6, kx + 0.14, ky + 0.43, 2.40, 0.22, kl, font=FONT_BODY, size=8.5, color=MUTED)

add_text(s6, 0.60, 6.24, 5.53, 0.58, "Cost Control: Dynamic AI Fleet Balancer distributes load across cost-efficient nodes and caches verified chapter hints, capping AI cost under ৳35/user/month.", font=FONT_BODY, size=9.2, color=MUTED, ls=1.24)

# Vertical divider
add_rule(s6, 6.38, 4.20, 0.01, 2.60, LINE)

# Bottom Right: 3-Phase National Scalability Path
add_text(s6, 6.64, 4.20, 6.09, 0.24, "3-PHASE NATIONAL SCALABILITY ROADMAP  (64 DISTRICTS)", font=FONT_HEAD, size=9.5, bold=True, color=PLUM)
phases = [
    ("Months 1–4", "Metro & Private Varsity Launch (Dhaka, Ctg, Sylhet)",
     "Target 5,000 active learners via BRACU/NSU/IBA & DU/BUET free daily model tests and campus ambassador clubs."),
    ("Months 5–12", "64-District Expansion via BANBEIS + Printable OMR",
     "Activate college-vs-college leaderboards across 39,223 BANBEIS schools + rural Printable OMR QR packs; scale to 35,000+ users."),
    ("Year 2+", "B2B College OMR SaaS & Vertical Expansion",
     "License Printable OMR + QR grading and analytics to district colleges; expand into HSC Board Prep, BCS, and SAT/IELTS."),
]
phy = 4.54
for idx, (pbadge, phead, pdesc) in enumerate(phases):
    add_text(s6, 6.64, phy + 0.02, 1.10, 0.26, pbadge, font=FONT_HEAD, size=9.8, bold=True, color=ACCENT)
    add_text(s6, 7.82, phy, 4.91, 0.24, phead, font=FONT_HEAD, size=10.5, bold=True, color=PLUM)
    add_text(s6, 7.82, phy + 0.25, 4.91, 0.44, pdesc, font=FONT_BODY, size=9.0, color=MUTED, ls=1.20)
    if idx < 2:
        add_rule(s6, 6.64, phy + 0.74, 6.09, 0.01, LINE)
    phy += 0.82


# ==============================================================================
# SLIDE 7: TECHNICAL FEASIBILITY (15%) & UN SDG ALIGNMENT (10%)
# ==============================================================================
s7 = prs.slides.add_slide(BLANK)
add_chrome(s7, "06  •  Technical Feasibility & Frontend Mockup (15%)  +  UN SDG Alignment (10%)", 7)

add_rich(s7, 0.60, 0.76, 12.1, 0.44, [
    ("Modular ", PLUM),
    ("10-Day Architecture", ACCENT),
    (" & Measurable UN SDG 4 / 10 Impact", PLUM),
], size=22)

# Top Left: Clean Monochrome Architecture Diagram
add_text(s7, 0.60, 1.32, 6.20, 0.24, "PROPOSED SYSTEM ARCHITECTURE  (OPEN-SOURCE MIT)", font=FONT_HEAD, size=9.4, bold=True, color=PLUM)

arch_cols = [
    (0.60, "CLIENT LAYER", [
        ("Flutter / Web App", "KaTeX • Print OMR • QR", "white"),
        ("Ask Bhaiya & PvP", "SSE Chat • WS Live HUD", "white"),
        ("Round 1 Mockup", "Static UI Only (Pre-Dec 11)", "tangerine"),
    ]),
    (2.74, "GATEWAY & SERVICES", [
        ("Exam & OMR Service", "Fastify • QR Packs • FSRS", "white"),
        ("Bhaiya AI + Fleet", "Syllabus RAG • Failover", "plum"),
        ("Battle WS & Ranks", "6-Digit PIN • Lua Atomic", "white"),
    ]),
    (4.88, "DATA & INFRA", [
        ("PostgreSQL (Supabase)", "OMR Sets, Vault, RLS", "white"),
        ("Redis Cache", "ZSET Ranks & Locks", "white"),
        ("AI Fleet + Syllabus", "Grounded LaTeX Hints", "white"),
    ]),
]
for idx, (ax, ahead, boxes) in enumerate(arch_cols):
    add_box(s7, ax, 1.62, 1.90, 3.30, fill=SURFACE, border=LINE, border_pt=0.75)
    add_text(s7, ax + 0.06, 1.70, 1.78, 0.22, ahead, font=FONT_HEAD, size=8.4, bold=True, color=PLUM, align=PP_ALIGN.CENTER)
    by = 2.00
    for bt, bs, style in boxes:
        if style == "plum":
            add_box(s7, ax + 0.10, by, 1.70, 0.84, fill=PLUM, border=None, border_pt=0)
            tcol, scol = WHITE, RGBColor(0xE4, 0xE4, 0xE7)
        elif style == "tangerine":
            add_box(s7, ax + 0.10, by, 1.70, 0.84, fill=ACCENT, border=None, border_pt=0)
            tcol, scol = PLUM, INK
        else:
            add_box(s7, ax + 0.10, by, 1.70, 0.84, fill=WHITE, border=LINE_DARK, border_pt=0.75)
            tcol, scol = PLUM, MUTED
        add_text(s7, ax + 0.14, by + 0.15, 1.62, 0.24, bt, font=FONT_HEAD, size=9.0, bold=True, color=tcol, align=PP_ALIGN.CENTER)
        add_text(s7, ax + 0.14, by + 0.43, 1.62, 0.30, bs, font=FONT_BODY, size=7.9, color=scol, align=PP_ALIGN.CENTER)
        by += 0.94
    if idx < 2:
        for ay in (2.30, 3.24, 4.18):
            add_text(s7, ax + 1.90, ay, 0.24, 0.26, "→", font=FONT_HEAD, size=12, bold=True, color=ACCENT, align=PP_ALIGN.CENTER)

# Top Right: 10-Day Build Plan Table (Dec 11–20)
add_text(s7, 7.06, 1.32, 5.67, 0.24, "10-DAY BUILD PLAN  (DEC 11 – DEC 20  •  RULE 5.2 & 5.3 COMPLIANT)", font=FONT_HEAD, size=9.4, bold=True, color=PLUM)

sprints = [
    ("Pre-Dec 11", "Round 1 Static Mockup Only: Deployed UI prototype & docs in fresh public repo. Zero backend, DB, or AI code.", True),
    ("Days 1–3",   "Core Schema & Digital Exam: Supabase Auth/RLS, PostgreSQL schema, Fastify API & KaTeX exam runner.", False),
    ("Days 4–6",   "Print OMR + Bhaiya AI + FSRS: A4 OMR PDF/QR packs (P404-XXXXXX), Universal Vault & AI Fleet.", False),
    ("Days 7–8",   "1v1 PvP & Live Ranks: WebSocket PIN duels (15s sync), Redis Lua National/Varsity Ranks & trail.", False),
    ("Days 9–10",  "QA, Telemetry & Deploy: Offline queue tests, Bangla/KaTeX audit, README AI disclosures (≥8/10 days).", False),
]
spy = 1.62
for sday, sdesc, is_hl in sprints:
    add_box(s7, 7.06, spy, 5.67, 0.60, fill=PLUM if is_hl else WHITE, border=None if is_hl else LINE, border_pt=0 if is_hl else 0.75)
    add_text(s7, 7.18, spy + 0.16, 0.96, 0.28, sday, font=FONT_HEAD, size=9.4, bold=True, color=ACCENT if is_hl else PLUM)
    add_text(s7, 8.20, spy + 0.08, 4.42, 0.46, sdesc, font=FONT_BODY, size=8.7, color=WHITE if is_hl else MUTED, ls=1.18)
    spy += 0.675

# Bottom Full-Width UN SDG Alignment Section (Clean Editorial Strip)
add_rule(s7, 0.60, 5.18, 12.133, 0.03, PLUM)
add_text(s7, 0.60, 5.32, 5.35, 0.28, "UN SDG 4 (TARGETS 4.3, 4.4, 4.5)  &  SDG 10 (TARGET 10.2)", font=FONT_HEAD, size=11.0, bold=True, color=PLUM)
add_bullets(s7, 0.60, 5.66, 5.35, 1.15, [
    ("Targets 4.3 & 4.5: ", "Equal, affordable tertiary access & 4-board/rural equity via Printable OMR."),
    ("Targets 4.4 & 10.2: ", "Analytical mastery & urban–rural inclusion across all 64 districts."),
], size=9.4, space_after=5, ls=1.24)

# 3 Clean Measurable Impact KPIs (separated by thin vertical hairlines)
sdg_kpis = [
    (6.25, "90%+", "Cost Reduction", "৳1,499/season vs. ৳25,000+ Dhaka tuition & relocation."),
    (8.45, "≥40%", "Non-Dhaka Share", "District learner reach tracked via BANBEIS EIIN & Print OMR."),
    (10.65,"+22%", "Accuracy Lift", "Target 30-day gain via FSRS Mistake Vault & Bhaiya AI."),
]
for idx, (kx, kv, kt, kd) in enumerate(sdg_kpis):
    if idx > 0:
        add_rule(s7, kx - 0.14, 5.36, 0.01, 1.38, LINE)
    add_text(s7, kx, 5.32, 1.98, 0.40, kv, font=FONT_HEAD, size=22, bold=True, color=ACCENT)
    add_text(s7, kx, 5.76, 1.98, 0.24, kt, font=FONT_HEAD, size=10.2, bold=True, color=PLUM)
    add_text(s7, kx, 6.02, 1.98, 0.72, kd, font=FONT_BODY, size=8.8, color=MUTED, ls=1.20)

# ==================== SAVE PPTX ====================
prs.save(OUT_PPTX)
print("SAVED:", OUT_PPTX, "SIZE:", os.path.getsize(OUT_PPTX))
