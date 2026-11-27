import os
import json
from PIL import Image

output_dir = r"D:\Prep404\extracted_exam_data\NSU_BBA\figures"
os.makedirs(output_dir, exist_ok=True)

# 1. Precise Crops for NSU Spring 2024
crops_config = [
    {
        "id": "nsu_spring_2024_q06",
        "file": r"D:\BookScans\NSU BBA\NSU(PYQ)\page_043.jpg",
        "box": (240, 750, 500, 960),
        "q_num": 6,
        "tikz": r"""\begin{tikzpicture}[scale=1.2]
  \draw[thick] (0,0) circle (1.5);
  \draw[thick] (0,0) rectangle (1.06,1.06);
  \node[below left] at (0,0) {B};
  \node[above left] at (0,1.06) {A};
  \node[above right] at (1.06,1.06) {D};
  \node[below right] at (1.06,0) {C};
\end{tikzpicture}""",
        "svg": """<svg viewBox="0 0 200 200" xmlns="http://www.w3.org/2000/svg">
  <circle cx="100" cy="100" r="70" stroke="currentColor" stroke-width="2" fill="none"/>
  <rect x="100" y="50" width="50" height="50" stroke="currentColor" stroke-width="2" fill="none"/>
  <text x="88" y="112" fill="currentColor" font-size="13" font-weight="bold">B</text>
  <text x="88" y="46" fill="currentColor" font-size="13" font-weight="bold">A</text>
  <text x="154" y="46" fill="currentColor" font-size="13" font-weight="bold">D</text>
  <text x="154" y="112" fill="currentColor" font-size="13" font-weight="bold">C</text>
</svg>"""
    },
    {
        "id": "nsu_spring_2024_q07",
        "file": r"D:\BookScans\NSU BBA\NSU(PYQ)\page_043.jpg",
        "box": (250, 990, 500, 1210),
        "q_num": 7,
        "tikz": r"""\begin{tikzpicture}[scale=1.2]
  \draw[thick] (0,0) circle (1.5);
  \coordinate (A) at (0,1.5);
  \coordinate (B) at (-1.15,-0.96);
  \coordinate (C) at (1.15,-0.96);
  \coordinate (D) at (0,0);
  \draw[thick] (A) -- (B) -- (C) -- cycle;
  \draw[thick] (B) -- (D) -- (C);
  \node[above] at (A) {A};
  \node[below left] at (B) {B};
  \node[below right] at (C) {C};
  \node[above] at (D) {D};
  \node at (0.2,1.1) {\small $35^\circ$};
  \node at (0,-0.3) {\small $100^\circ$};
\end{tikzpicture}""",
        "svg": """<svg viewBox="0 0 200 200" xmlns="http://www.w3.org/2000/svg">
  <circle cx="100" cy="100" r="70" stroke="currentColor" stroke-width="2" fill="none"/>
  <polygon points="100,30 45,145 155,145" stroke="currentColor" stroke-width="2" fill="none"/>
  <line x1="45" y1="145" x2="100" y2="100" stroke="currentColor" stroke-width="2"/>
  <line x1="155" y1="145" x2="100" y2="100" stroke="currentColor" stroke-width="2"/>
  <text x="96" y="22" fill="currentColor" font-size="13" font-weight="bold">A</text>
  <text x="32" y="152" fill="currentColor" font-size="13" font-weight="bold">B</text>
  <text x="160" y="152" fill="currentColor" font-size="13" font-weight="bold">C</text>
  <text x="96" y="94" fill="currentColor" font-size="13" font-weight="bold">D</text>
  <text x="108" y="55" fill="currentColor" font-size="10">35°</text>
  <text x="92" y="125" fill="currentColor" font-size="10">100°</text>
</svg>"""
    },
    {
        "id": "nsu_spring_2024_q13",
        "file": r"D:\BookScans\NSU BBA\NSU(PYQ)\page_044.jpg",
        "box": (340, 420, 510, 620),
        "q_num": 13,
        "tikz": r"""\begin{tikzpicture}[scale=1]
  \draw[thick] (0,0) coordinate (B) -- (2.5,0) coordinate (C) -- (2.5,4) coordinate (A) -- cycle;
  \coordinate (D) at (1,2.4);
  \draw[dashed] (C) -- (D);
  \node[below] at (B) {B};
  \node[below] at (C) {C};
  \node[above] at (A) {A};
  \node[left] at (D) {D};
  \node[below] at (1.25,0) {$10\sqrt{2}$};
\end{tikzpicture}""",
        "svg": """<svg viewBox="0 0 200 200" xmlns="http://www.w3.org/2000/svg">
  <polygon points="120,40 120,160 50,160" stroke="currentColor" stroke-width="2" fill="none"/>
  <line x1="120" y1="100" x2="85" y2="160" stroke="currentColor" stroke-width="1.5" stroke-dasharray="3,3"/>
  <text x="124" y="38" fill="currentColor" font-size="13" font-weight="bold">A</text>
  <text x="124" y="105" fill="currentColor" font-size="13" font-weight="bold">C</text>
  <text x="124" y="172" fill="currentColor" font-size="13" font-weight="bold">B</text>
  <text x="40" y="165" fill="currentColor" font-size="13" font-weight="bold">D</text>
  <text x="70" y="178" fill="currentColor" font-size="11">10√2</text>
  <text x="100" y="105" fill="currentColor" font-size="10">30°</text>
</svg>"""
    },
    {
        "id": "nsu_spring_2024_q24",
        "file": r"D:\BookScans\NSU BBA\NSU(PYQ)\page_044.jpg",
        "box": (330, 1170, 460, 1340),
        "q_num": 24,
        "tikz": r"""\begin{tikzpicture}
  \draw[thick] (0,0) ellipse (0.8 and 0.25);
  \draw[thick] (0,2.5) ellipse (0.8 and 0.25);
  \draw[thick] (-0.8,0) -- (-0.8,2.5);
  \draw[thick] (0.8,0) -- (0.8,2.5);
  \draw[<->] (-0.8,2.5) -- (0.8,2.5) node[midway,above] {\small $5\sqrt{2}$};
  \draw[<->] (-1,0) -- (-1,2.5) node[midway,left] {\small $10\sqrt{3}$};
\end{tikzpicture}""",
        "svg": """<svg viewBox="0 0 200 200" xmlns="http://www.w3.org/2000/svg">
  <ellipse cx="100" cy="50" rx="40" ry="12" stroke="currentColor" stroke-width="2" fill="none"/>
  <path d="M60,50 L60,150 A40,12 0 0,0 140,150 L140,50" stroke="currentColor" stroke-width="2" fill="none"/>
  <path d="M60,150 A40,12 0 0,1 140,150" stroke="currentColor" stroke-width="1.5" stroke-dasharray="3,3" fill="none"/>
  <line x1="60" y1="50" x2="140" y2="50" stroke="currentColor" stroke-width="1" stroke-dasharray="2,2"/>
  <text x="90" y="42" fill="currentColor" font-size="11">5√2</text>
  <text x="25" y="105" fill="currentColor" font-size="11">10√3</text>
</svg>"""
    },
    {
        "id": "nsu_spring_2024_q26",
        "file": r"D:\BookScans\NSU BBA\NSU(PYQ)\page_045.jpg",
        "box": (280, 440, 450, 580),
        "q_num": 26,
        "tikz": r"""\begin{tikzpicture}
  \draw[thick] (0,0) rectangle (3,2);
  \draw (0,0) -- (3,2);
  \draw (0,2) -- (3,0);
  \node[above left] at (0,2) {A};
  \node[above right] at (3,2) {D};
  \node[below left] at (0,0) {B};
  \node[below right] at (3,0) {C};
  \node[below] at (1.5,1) {O};
  \node[right] at (0,1) {3};
  \node[above] at (2.25,1.5) {5};
\end{tikzpicture}""",
        "svg": """<svg viewBox="0 0 200 150" xmlns="http://www.w3.org/2000/svg">
  <rect x="40" y="30" width="120" height="80" stroke="currentColor" stroke-width="2" fill="none"/>
  <line x1="40" y1="30" x2="160" y2="110" stroke="currentColor" stroke-width="1.5"/>
  <line x1="40" y1="110" x2="160" y2="30" stroke="currentColor" stroke-width="1.5"/>
  <text x="32" y="26" fill="currentColor" font-size="12" font-weight="bold">A</text>
  <text x="164" y="26" fill="currentColor" font-size="12" font-weight="bold">D</text>
  <text x="32" y="124" fill="currentColor" font-size="12" font-weight="bold">B</text>
  <text x="164" y="124" fill="currentColor" font-size="12" font-weight="bold">C</text>
  <text x="96" y="85" fill="currentColor" font-size="11">O</text>
  <text x="46" y="75" fill="currentColor" font-size="11">3</text>
  <text x="125" y="55" fill="currentColor" font-size="11">5</text>
</svg>"""
    },
    {
        "id": "nsu_spring_2024_q27",
        "file": r"D:\BookScans\NSU BBA\NSU(PYQ)\page_045.jpg",
        "box": (260, 630, 480, 780),
        "q_num": 27,
        "tikz": r"""\begin{tikzpicture}
  \draw[thick] (0,0) rectangle (4,2);
  \draw[thick] (2,0) -- (2,2);
  \fill[gray!40] (0,2) -- (2,0) -- (2,2) -- cycle;
  \draw[thick] (0,2) -- (2,0);
  \node[above left] at (0,2) {A};
  \node[above] at (2,2) {E};
  \node[above right] at (4,2) {D};
  \node[below left] at (0,0) {B};
  \node[below] at (2,0) {F};
  \node[below right] at (4,0) {C};
  \node at (1.3,0.3) {\small $45^\circ$};
\end{tikzpicture}""",
        "svg": """<svg viewBox="0 0 200 150" xmlns="http://www.w3.org/2000/svg">
  <rect x="30" y="30" width="140" height="80" stroke="currentColor" stroke-width="2" fill="none"/>
  <line x1="100" y1="30" x2="100" y2="110" stroke="currentColor" stroke-width="1.5"/>
  <polygon points="30,30 100,30 100,110" fill="gray" fill-opacity="0.5" stroke="currentColor" stroke-width="2"/>
  <text x="22" y="26" fill="currentColor" font-size="12" font-weight="bold">A</text>
  <text x="98" y="24" fill="currentColor" font-size="12" font-weight="bold">E</text>
  <text x="174" y="26" fill="currentColor" font-size="12" font-weight="bold">D</text>
  <text x="22" y="122" fill="currentColor" font-size="12" font-weight="bold">B</text>
  <text x="98" y="124" fill="currentColor" font-size="12" font-weight="bold">F</text>
  <text x="174" y="122" fill="currentColor" font-size="12" font-weight="bold">C</text>
  <text x="65" y="105" fill="currentColor" font-size="10">45°</text>
</svg>"""
    },
    {
        "id": "nsu_spring_2024_q29",
        "file": r"D:\BookScans\NSU BBA\NSU(PYQ)\page_045.jpg",
        "box": (270, 890, 450, 1080),
        "q_num": 29,
        "tikz": r"""\begin{tikzpicture}
  \coordinate (A) at (1.5,3);
  \coordinate (B) at (0,0);
  \coordinate (C) at (3,0);
  \coordinate (D) at (0.6,1.2);
  \coordinate (E) at (2.4,1.2);
  \draw[thick] (A) -- (B) -- (C) -- cycle;
  \draw[thick] (D) -- (E);
  \node[above] at (A) {A};
  \node[below left] at (B) {B};
  \node[below right] at (C) {C};
  \node[left] at (D) {D};
  \node[right] at (E) {E};
  \node[above] at (1.5,1.2) {\small $5.5$};
  \node[below] at (1.5,0) {\small $6.5$};
  \node[right] at (2.7,0.6) {\small $3$};
\end{tikzpicture}""",
        "svg": """<svg viewBox="0 0 200 200" xmlns="http://www.w3.org/2000/svg">
  <polygon points="100,20 40,160 160,160" stroke="currentColor" stroke-width="2" fill="none"/>
  <line x1="62" y1="110" x2="138" y2="110" stroke="currentColor" stroke-width="2"/>
  <text x="96" y="14" fill="currentColor" font-size="13" font-weight="bold">A</text>
  <text x="30" y="168" fill="currentColor" font-size="13" font-weight="bold">B</text>
  <text x="165" y="168" fill="currentColor" font-size="13" font-weight="bold">C</text>
  <text x="48" y="112" fill="currentColor" font-size="13" font-weight="bold">D</text>
  <text x="144" y="112" fill="currentColor" font-size="13" font-weight="bold">E</text>
  <text x="94" y="104" fill="currentColor" font-size="11">5.5</text>
  <text x="94" y="176" fill="currentColor" font-size="11">6.5</text>
  <text x="156" y="140" fill="currentColor" font-size="11">3</text>
</svg>"""
    },
    {
        "id": "nsu_spring_2024_q30",
        "file": r"D:\BookScans\NSU BBA\NSU(PYQ)\page_045.jpg",
        "box": (260, 1180, 480, 1330),
        "q_num": 30,
        "tikz": r"""\begin{tikzpicture}
  \draw[thick] (0,2) coordinate (A) -- (0,0) coordinate (B) -- (3.46,0) coordinate (C) -- cycle;
  \node[above left] at (A) {A};
  \node[below left] at (B) {B};
  \node[below right] at (C) {C};
  \node[left] at (0,1) {$2\sqrt{3}$};
  \node at (2.6,0.3) {\small $30^\circ$};
\end{tikzpicture}""",
        "svg": """<svg viewBox="0 0 200 150" xmlns="http://www.w3.org/2000/svg">
  <polygon points="40,30 40,110 160,110" stroke="currentColor" stroke-width="2" fill="none"/>
  <text x="32" y="25" fill="currentColor" font-size="13" font-weight="bold">A</text>
  <text x="32" y="125" fill="currentColor" font-size="13" font-weight="bold">B</text>
  <text x="165" y="125" fill="currentColor" font-size="13" font-weight="bold">C</text>
  <text x="8" y="75" fill="currentColor" font-size="11">2√3</text>
  <text x="125" y="104" fill="currentColor" font-size="11">30°</text>
</svg>"""
    },
    {
        "id": "nsu_spring_2024_q31",
        "file": r"D:\BookScans\NSU BBA\NSU(PYQ)\page_046.jpg",
        "box": (280, 440, 520, 600),
        "q_num": 31,
        "tikz": r"""\begin{tikzpicture}
  \draw[thick] (-2,-1) -- (2,1);
  \draw[thick] (-2,1) -- (2,-1);
  \node at (0,1) {\small $5x+5a$};
  \node at (1.5,0.3) {\small $2x+3y$};
  \node at (0,-1) {\small $\frac{5y}{2}$};
\end{tikzpicture}""",
        "svg": """<svg viewBox="0 0 200 150" xmlns="http://www.w3.org/2000/svg">
  <line x1="30" y1="30" x2="170" y2="120" stroke="currentColor" stroke-width="2"/>
  <line x1="30" y1="120" x2="170" y2="30" stroke="currentColor" stroke-width="2"/>
  <text x="85" y="35" fill="currentColor" font-size="11">5x + 5a</text>
  <text x="135" y="78" fill="currentColor" font-size="11">2x + 3y</text>
  <text x="90" y="135" fill="currentColor" font-size="11">5y / 2</text>
</svg>"""
    },
    {
        "id": "nsu_spring_2024_q32",
        "file": r"D:\BookScans\NSU BBA\NSU(PYQ)\page_046.jpg",
        "box": (280, 640, 520, 820),
        "q_num": 32,
        "tikz": r"""\begin{tikzpicture}[scale=0.8]
  \draw (0,1) circle (1.5);
  \draw (-1,-0.5) circle (1.5);
  \draw (1,-0.5) circle (1.5);
  \node[above] at (0,2.6) {A};
  \node[below left] at (-2.6,-1.2) {B};
  \node[below right] at (2.6,-1.2) {C};
  \node at (0,1.8) {2};
  \node at (-0.6,0.6) {6};
  \node at (0.6,0.6) {0};
  \node at (0,0) {4};
  \node at (-1.5,-0.5) {5};
  \node at (-0.5,-0.9) {9};
  \node at (0.5,-0.9) {11};
  \node at (1.5,-0.5) {7};
  \node at (0,-1.7) {20};
\end{tikzpicture}""",
        "svg": """<svg viewBox="0 0 220 200" xmlns="http://www.w3.org/2000/svg">
  <circle cx="110" cy="80" r="50" stroke="currentColor" stroke-width="1.5" fill="none"/>
  <circle cx="80" cy="120" r="50" stroke="currentColor" stroke-width="1.5" fill="none"/>
  <circle cx="140" cy="120" r="50" stroke="currentColor" stroke-width="1.5" fill="none"/>
  <text x="108" y="24" fill="currentColor" font-size="12" font-weight="bold">A</text>
  <text x="25" y="155" fill="currentColor" font-size="12" font-weight="bold">B</text>
  <text x="195" y="155" fill="currentColor" font-size="12" font-weight="bold">C</text>
  <text x="107" y="60" fill="currentColor" font-size="11">2</text>
  <text x="86" y="86" fill="currentColor" font-size="11">6</text>
  <text x="127" y="86" fill="currentColor" font-size="11">0</text>
  <text x="107" y="112" fill="currentColor" font-size="11">4</text>
  <text x="56" y="125" fill="currentColor" font-size="11">5</text>
  <text x="96" y="136" fill="currentColor" font-size="11">9</text>
  <text x="118" y="136" fill="currentColor" font-size="11">11</text>
  <text x="156" y="125" fill="currentColor" font-size="11">7</text>
  <text x="106" y="160" fill="currentColor" font-size="11">20</text>
</svg>"""
    },
    {
        "id": "nsu_spring_2024_q34",
        "file": r"D:\BookScans\NSU BBA\NSU(PYQ)\page_046.jpg",
        "box": (250, 1180, 520, 1430),
        "q_num": 34,
        "tikz": r"""\begin{tikzpicture}[scale=0.8]
  \draw[->] (-3,0) -- (3,0) node[right] {$x$};
  \draw[->] (0,-3) -- (0,3) node[above] {$y$};
  \draw[thick] (-2,2.5) -- (1.5,-2.5) node[below] {$l$};
  \draw[thick] (-2,-1.5) -- (2.5,1.5) node[right] {$t$};
  \node[above left] at (-2,2.5) {\small $(-3,8)$};
  \node[below right] at (1.5,-2.5) {\small $(x,-4)$};
  \node[below left] at (-2,-1.5) {\small $(-2,-3)$};
  \node[above right] at (2.5,1.5) {\small $(12,4)$};
\end{tikzpicture}""",
        "svg": """<svg viewBox="0 0 200 200" xmlns="http://www.w3.org/2000/svg">
  <line x1="20" y1="100" x2="180" y2="100" stroke="currentColor" stroke-width="1"/>
  <line x1="100" y1="20" x2="100" y2="180" stroke="currentColor" stroke-width="1"/>
  <line x1="50" y1="40" x2="140" y2="160" stroke="currentColor" stroke-width="2"/>
  <line x1="40" y1="150" x2="160" y2="50" stroke="currentColor" stroke-width="2"/>
  <text x="25" y="38" fill="currentColor" font-size="10">(-3, 8)</text>
  <text x="142" y="168" fill="currentColor" font-size="10">(x, -4)</text>
  <text x="18" y="162" fill="currentColor" font-size="10">(-2, -3)</text>
  <text x="145" y="45" fill="currentColor" font-size="10">(12, 4)</text>
  <text x="135" y="178" fill="currentColor" font-size="12" font-weight="bold">l</text>
  <text x="168" y="58" fill="currentColor" font-size="12" font-weight="bold">t</text>
</svg>"""
    }
]

print(f"Processing {len(crops_config)} figures...")

crop_records = {}

for c in crops_config:
    img = Image.open(c["file"])
    crop_img = img.crop(c["box"])
    out_file = f"{c['id']}.png"
    out_path = os.path.join(output_dir, out_file)
    crop_img.save(out_path)
    
    crop_records[c["q_num"]] = {
        "crop_path": f"figures/{out_file}",
        "tikz": c["tikz"],
        "svg": c["svg"]
    }
    print(f"Saved {out_file} (size: {crop_img.size})")

# 2. Update NSU BBA Spring 2024 JSON
json_path = r"D:\Prep404\extracted_exam_data\NSU_BBA\nsu_bba_pyq.json"
with open(json_path, "r", encoding="utf-8") as f:
    data = json.load(f)

# Find and inject into Spring 2024
updated_count = 0
exams = data.get("part2_data", {}).get("exams", {})
if "nsu_spring_2024" in exams:
    sec2 = exams["nsu_spring_2024"].get("sections", {}).get("section_2_quantitative", {})
    for q in sec2.get("questions", []):
        qn = q.get("question_number")
        if qn in crop_records:
            q["figure"] = crop_records[qn]
            updated_count += 1

with open(json_path, "w", encoding="utf-8") as f:
    json.dump(data, f, ensure_ascii=False, indent=2)

print(f"Updated {updated_count} questions in {json_path} with figure crops, TikZ, and SVG!")
