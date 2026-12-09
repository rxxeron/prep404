"""Unit tests for the Prep404 ingestion tooling.

Run:  python -m pytest tools/tests -q
Needs: pytest, numpy, pillow (opencv-python-headless only for the MCP smoke test).
"""

from __future__ import annotations

import json
import random
import sys
import types
import uuid
from pathlib import Path

import numpy as np
import pytest
from PIL import Image, ImageDraw, ImageFont

TOOLS = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(TOOLS))
sys.path.insert(0, str(TOOLS / "scripts"))

import audit_and_sanitize_parsed_json as audit  # noqa: E402
import eval_ocr_golden as ev  # noqa: E402
import scan_orientation as so  # noqa: E402


# --------------------------------------------------------------------------- #
# Deterministic uuid
# --------------------------------------------------------------------------- #
def test_uuid5_is_deterministic_and_v5():
    a = audit.deterministic_question_id("ACS/Highermath1stpaper", "p9-p10", "n3", "What is $x$?")
    b = audit.deterministic_question_id("ACS/Highermath1stpaper", "p9-p10", "n3", "What is $x$?")
    assert a == b
    assert uuid.UUID(a).version == 5


def test_uuid5_ignores_whitespace_and_case_but_not_content():
    base = audit.deterministic_question_id("book", "p1", "t0", "What  is\n$X$ ?")
    assert base == audit.deterministic_question_id("book", "p1", "t0", "what is $x$ ?")
    assert base != audit.deterministic_question_id("book", "p1", "t0", "what is $y$ ?")
    assert base != audit.deterministic_question_id("book", "p2", "t0", "what is $x$ ?")
    assert base != audit.deterministic_question_id("other", "p1", "t0", "what is $x$ ?")


def test_namespace_constant_is_fixed():
    assert str(audit.PREP404_QUESTION_NAMESPACE) == "be599204-7f29-433f-9da6-cffb1536145a"


def test_page_key_from_filename():
    assert audit.page_key_from_filename("batch_005_p09_p10") == "p9-p10"
    assert audit.page_key_from_filename("VersityAunit_Chemistry2ndPaper_page_032") == "p32"
    assert audit.page_key_from_filename("all_questions") == "all_questions"


def _records():
    return [
        {"id": "uuid-v4", "item_type": "mcq_standalone", "stem_primary": "Q one $a$",
         "options": [{"key_original": "A", "text": "1", "is_correct": True},
                     {"key_original": "B", "text": "2", "is_correct": False}]},
        {"id": None, "item_type": "mcq_standalone", "stem_primary": "Q two",
         "options": ["x", "y", "z"], "correct_answer": "B"},
        {"id": "9a9387b3-2c84-45d8-ae89-2551541f5008", "item_type": "written_analytical", "stem_primary": "Q three"},
        {"item_type": "written_analytical", "stem_primary": "Q one $a$"},  # same text as #0 -> must differ
    ]


def test_sanitize_assigns_stable_ids_and_keeps_existing():
    d1, d2 = _records(), _records()
    audit.sanitize_records(d1, "bookA", "p1")
    audit.sanitize_records(d2, "bookA", "p1")
    ids1 = [q["id"] for q in d1]
    assert ids1 == [q["id"] for q in d2]                       # deterministic across runs
    assert ids1[2] == "9a9387b3-2c84-45d8-ae89-2551541f5008"   # existing id kept
    assert len(set(ids1)) == 4                                 # duplicate text disambiguated
    assert all(uuid.UUID(i) for i in ids1)


def test_reassign_ids_flag_replaces_existing():
    d = _records()
    audit.sanitize_records(d, "bookA", "p1", reassign_ids=True)
    assert d[2]["id"] != "9a9387b3-2c84-45d8-ae89-2551541f5008"
    assert uuid.UUID(d[2]["id"]).version == 5


def test_dry_run_does_not_write(tmp_path):
    f = tmp_path / "batch_001_p01_p02.json"
    f.write_text(json.dumps(_records()), encoding="utf-8")
    before = f.read_bytes()
    res = audit.sanitize_batch_file(f, dry_run=True, id_root=tmp_path)
    assert res["stats"]["modified"] is True
    assert f.read_bytes() == before
    audit.sanitize_batch_file(f, dry_run=False, id_root=tmp_path)
    assert f.read_bytes() != before


def test_main_exit_codes(tmp_path):
    bad = tmp_path / "batch_001_p01.json"
    bad.write_text(json.dumps([{"id": "uuid-v4", "item_type": "mcq_standalone", "stem_primary": "x = $a",
                                "options": [{"key_original": "A", "text": "1"}, {"key_original": "B", "text": "2"}],
                                "correct_answer": "C"}]), encoding="utf-8")
    rep = tmp_path / "r.json"
    assert audit.main([str(bad), "--dry-run", "--report", str(rep), "--id-root", str(tmp_path)]) == 1
    report = json.loads(rep.read_text(encoding="utf-8"))
    assert report["error_counts"]["katex_odd_dollar_count"] == 1
    assert report["error_counts"]["answer_key_not_in_options"] == 1
    assert report["passed"] is False
    assert audit.main([str(bad), "--dry-run", "--allow-errors", "--report", str(rep),
                       "--id-root", str(tmp_path)]) == 0


# --------------------------------------------------------------------------- #
# KaTeX balance
# --------------------------------------------------------------------------- #
@pytest.mark.parametrize("text", [
    "plain text, no math",
    "$x^2$ and $\\frac{1}{2}$",
    "$$\\int_0^1 x\\,dx$$",
    "price is \\$5 and $y$",
    "$\\{1,2\\}$ is a set",
    "$a$$b$",                                # adjacent inline spans
    "$\\left\\{ x \\right.$",
    "মান $|A| = 3\\sqrt{3}$ হলে",
])
def test_katex_valid(text):
    assert audit.check_katex(text) == []


@pytest.mark.parametrize("text,code", [
    ("$x^2", "katex_odd_dollar_count"),
    ("a $b$ c $d", "katex_odd_dollar_count"),
    ("$$x^2", "katex_unmatched_display_math"),
    ("$$ a $ b $$", "katex_unmatched_display_math"),
    ("$\\frac{1}{2$", "katex_unbalanced_braces"),
    ("$x}$", "katex_unbalanced_braces"),
])
def test_katex_errors(text, code):
    assert code in audit.check_katex(text)


def test_validate_record_structure():
    ok = {"id": str(uuid.uuid4()), "item_type": "mcq_standalone", "stem_primary": "Q?",
          "options": [{"key_original": k, "text": t, "is_correct": k == "b"} for k, t in zip("abcd", "1234")],
          "correct_answer": "(b)"}
    assert [i for i in audit.validate_record(ok) if i["severity"] == "error"] == []

    six = dict(ok, options=[{"key_original": k, "text": k} for k in "abcdef"], correct_answer="a")
    assert "mcq_option_count_out_of_range" in {i["code"] for i in audit.validate_record(six)}

    mism = dict(ok, correct_answer="c")
    assert "answer_key_flag_mismatch" in {i["code"] for i in audit.validate_record(mism)}

    none = dict(ok, options=[{"key_original": k, "text": k} for k in "ab"])
    none.pop("correct_answer")
    assert "missing_answer_key" in {i["code"] for i in audit.validate_record(none)}

    # answer stored as option text is accepted
    as_text = dict(ok, options=[{"key_original": "a", "text": "Fe"}, {"key_original": "b", "text": "Cu"}],
                   correct_answer="Cu")
    assert [i for i in audit.validate_record(as_text) if i["severity"] == "error"] == []

    bad_math = dict(ok, solution_markdown="since $x = 2")
    issues = audit.validate_record(bad_math)
    assert any(i["code"] == "katex_odd_dollar_count" and i["field"] == "solution_markdown" for i in issues)

    assert audit.validate_record({"stimulus_type": "passage", "content_text": "..."})[0]["code"] == "non_question_record"


# --------------------------------------------------------------------------- #
# Orientation detection on synthetic pages
# --------------------------------------------------------------------------- #
WORDS = ("The quick brown fox jumps over the lazy dog while bold kids hold little flat bulbs "
         "and The Theory of Light behaves like waves").split()


def _font(size):
    try:
        return ImageFont.load_default(size=size)
    except TypeError:  # Pillow < 10.1
        return ImageFont.load_default()


def synthetic_page(seed=0, w=900, h=1200, size=24, spacing=40):
    rnd = random.Random(seed)
    im = Image.new("L", (w, h), 255)
    d = ImageDraw.Draw(im)
    font = _font(size)
    y = 60
    while y < h - 80:
        n = rnd.randint(4, 9)   # ragged right edge, aligned left margin
        d.text((60, y), " ".join(rnd.choice(WORDS) for _ in range(n)), fill=0, font=font)
        y += spacing
    return im


@pytest.fixture(scope="module")
def page():
    return synthetic_page(1)


@pytest.mark.parametrize("rot", [0, 90, 180, 270])
def test_detect_coarse_orientation(page, rot):
    im = page.rotate(rot, expand=True, fillcolor=255)
    r = so.detect_orientation(im, max_side=500, flip_max_side=1200)
    assert r.coarse_angle == (-rot) % 360, r
    assert abs(r.skew_angle) <= 0.6


@pytest.mark.parametrize("rot,skew", [(0, 4.0), (90, -6.0), (0, -9.0)])
def test_detect_skew(page, rot, skew):
    im = page.rotate(rot, expand=True, fillcolor=255).rotate(skew, expand=True, fillcolor=255,
                                                              resample=Image.BICUBIC)
    r = so.detect_orientation(im, max_side=500, flip_max_side=1200)
    assert r.coarse_angle == (-rot) % 360, r
    assert abs(r.skew_angle + skew) <= 0.6, r


def test_apply_orientation_restores_upright(page):
    im = page.rotate(270, expand=True, fillcolor=255)
    fixed, r = so.auto_orient(im, max_side=500, flip_max_side=1200)
    assert fixed.size == page.size
    # numpy path gives the same geometry
    arr = so.apply_orientation(np.asarray(im.convert("RGB")), r)
    assert arr.shape[:2] == (page.size[1], page.size[0])
    assert arr.flags.writeable


def test_otsu_threshold_bimodal():
    g = np.concatenate([np.full(500, 30, np.uint8), np.full(500, 220, np.uint8)])
    t = so.otsu_threshold(g)
    assert 30 <= t < 220


def test_remove_rules_erases_long_lines():
    m = np.zeros((100, 200), np.uint8)
    m[50, 10:190] = 1           # long horizontal rule
    m[20:25, 30:34] = 1         # small glyph
    out = so.remove_rules(m)
    assert out[50].sum() == 0
    assert out[20:25, 30:34].sum() == 20


def test_mcp_preprocess_uses_auto_rotation(tmp_path, monkeypatch, page):
    cv2 = pytest.importorskip("cv2")
    # stub the MCP SDK so the module imports without the server dependency
    fastmcp = types.ModuleType("mcp.server.fastmcp")

    class FastMCP:  # noqa: D401 - minimal stand-in
        def __init__(self, *a, **k):
            pass

        def tool(self):
            return lambda f: f

    fastmcp.FastMCP = FastMCP
    for name in ("mcp", "mcp.server"):
        monkeypatch.setitem(sys.modules, name, types.ModuleType(name))
    monkeypatch.setitem(sys.modules, "mcp.server.fastmcp", fastmcp)
    sys.path.insert(0, str(TOOLS / "mcp"))
    import importlib
    mod = importlib.import_module("bookscan_pipeline_mcp")

    src = tmp_path / "sideways.png"
    page.rotate(90, expand=True, fillcolor=255).convert("RGB").save(src)
    out = json.loads(mod.preprocess_scan_image(str(src), str(tmp_path / "out"), split_two_page_spread=False,
                                               remove_shadows=False))
    assert out["orientation"]["applied"] is True
    assert out["orientation"]["coarse_angle"] == 270
    h, w = cv2.imread(out["outputs"][0]).shape[:2]
    assert h > w  # back to portrait


# --------------------------------------------------------------------------- #
# CER / Levenshtein / golden scoring
# --------------------------------------------------------------------------- #
@pytest.mark.parametrize("a,b,d", [
    ("", "", 0), ("abc", "", 3), ("", "abc", 3), ("kitten", "sitting", 3),
    ("flaw", "lawn", 2), ("সমাধান", "সমাধান", 0), ("সমাধান", "সমাধন", 1),
])
def test_levenshtein(a, b, d):
    assert ev.levenshtein(a, b) == d
    assert ev.levenshtein(b, a) == d


def test_cer():
    assert ev.cer("abc", "abc") == 0.0
    assert ev.cer("abd", "abc") == pytest.approx(1 / 3)
    assert ev.cer("", "abcd") == 1.0
    assert ev.cer("", "") == 0.0
    assert ev.cer("x", "") == 1.0


def test_score_page_metrics():
    gold = [
        {"stem_primary": "What is the value of $x$ if $2x = 4$?",
         "options": [{"key_original": "A", "text": "1"}, {"key_original": "B", "text": "2"}], "correct_answer": "B"},
        {"stem_primary": "Name the capital of Bangladesh.",
         "options": [{"key_original": "A", "text": "Dhaka"}, {"key_original": "B", "text": "Khulna"}],
         "correct_answer": "A"},
    ]
    pred = [
        {"stem_primary": "What is the valve of $x$ if $2x = 4$?",          # OCR typo
         "options": [{"key_original": "A", "text": "1"}, {"key_original": "B", "text": "2"}], "correct_answer": "B"},
        {"stem_primary": "Completely unrelated hallucinated question text here",
         "options": [{"key_original": "A", "text": "$x"}], "correct_answer": "A"},
    ]
    r = ev.score_page(gold, pred, threshold=0.6)
    agg = ev.aggregate([r])
    assert r["matched"] == 1
    assert agg["question_precision"] == 0.5 and agg["question_recall"] == 0.5
    assert agg["option_exact_match_rate"] == 1.0
    assert agg["answer_key_accuracy"] == 1.0
    assert 0 < agg["stem_cer"] < 0.05
    assert agg["katex_validity_rate"] == pytest.approx(4 / 5)   # 5 text fields, the "$x" option is invalid


def test_eval_run_end_to_end(tmp_path):
    g = tmp_path / "golden"
    (g / "pipeline_output").mkdir(parents=True)
    recs = [{"stem_primary": "A question?", "options": [{"key_original": "A", "text": "x"},
                                                         {"key_original": "B", "text": "y"}], "correct_answer": "A"}]
    (g / "page1.json").write_text(json.dumps({"verified": True, "questions": recs}), encoding="utf-8")
    (g / "page2.json").write_text(json.dumps({"verified": False, "questions": recs}), encoding="utf-8")
    (g / "pipeline_output" / "page1.json").write_text(json.dumps(recs), encoding="utf-8")
    assert ev.main(["--golden-dir", str(g), "--out-dir", str(tmp_path / "rep")]) == 0
    rep = json.loads((tmp_path / "rep" / "ocr_golden_eval.json").read_text(encoding="utf-8"))
    assert rep["summary"]["pages"] == 1 and rep["summary"]["question_recall"] == 1.0
    assert rep["skipped"][0]["reason"] == "not verified"
    assert (tmp_path / "rep" / "ocr_golden_eval.md").exists()
