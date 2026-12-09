#!/usr/bin/env python3
"""Shared page-orientation + deskew logic for Prep404 book scans.

Used by:
  * tools/preprocess_scan_pages.py          (PIL pipeline)
  * tools/mcp/bookscan_pipeline_mcp.py       (OpenCV pipeline, preprocess_scan_image)

Only depends on NumPy + Pillow (OpenCV is NOT required), so both pipelines
can import it.

Method (projection-profile analysis)
------------------------------------
1. Downscale to <= ``max_side`` px, flatten the background (divide by a
   box-blurred copy, which also turns desk / cloth / fingers into "paper"),
   binarize with Otsu's threshold (ink = 1, paper = 0) and erase long
   straight rules (table borders) that would otherwise dominate the profile.
2. Coarse 0 vs 90: compute the *horizontal projection profile* (ink per row).
   Upright text lines alternate dense rows / blank inter-line gaps, giving a
   high normalized row variance  var(p) / mean(p)^2.  When the page is turned
   90 degrees every row cuts across all lines and the profile is flat.  We
   score the image and its 90-degree rotation (each at its best small skew,
   in 4 vertical strips so two-page spreads / page curl don't smear lines)
   and keep the better one.
3. Deskew: search small angles in [-max_skew, +max_skew] (coarse 1 deg steps,
   then 0.2 deg refinement) and keep the angle that maximizes the same
   projection score.
4. 0 vs 180: projection variance is identical for an image and its 180-degree
   rotation, so two heuristics are used (on a higher-resolution mask):
   a) Margin alignment (primary).  Text-line segments in each column strip
      start at an aligned left margin and end raggedly (MCQ options, worked
      solutions, short lines).  If line *starts* are more concentrated than
      line *ends* the page is upright; if ends are more concentrated it is
      upside down.  Works at phone-photo resolution where letter shapes are
      only a few pixels tall.
   b) Line-shape asymmetry (fallback when (a) has too little evidence).  For
      every text-line band we find the dense "core" (x-height body for Latin)
      and compare ink sticking out ABOVE the core (ascenders, capitals,
      i-dots) with ink hanging BELOW it (descenders).  For headline scripts
      (Bangla / Devanagari), where the matra row is far denser than the rest
      of the line, "headline in the upper half of the line" means upright.

Known limitations (documented on purpose)
-----------------------------------------
* The 0/180 decision is heuristic.  Margin alignment is fooled by pages
  whose lines end on a right-aligned element (e.g. Bangla MCQ books that put
  "[DB '19]" source tags flush right) or that are fully justified; the line
  shape fallback is weak at low resolution and on pages dominated by display
  math, tables, digits or all-caps headings.  ``flip_confidence`` is the
  magnitude of the cue used; treat low values (< ~0.1) as "needs review", or
  use a book-level majority vote (``tools/preprocess_scan_pages.py`` does).
* Spot check on 3 x 61 random real phone photos from Prep404_Datasets/BookScans
  (one per folder, no hand-labelled ground truth): the 0-vs-90 axis matched
  what the pages visibly needed on the ~8 pages inspected by eye; roughly 5-8% of pages
  received a 180/270 answer that disagrees with the book-level majority and is
  probably a flip error.
* Two-page spreads with a strong central gutter, or pages with very little
  text, can weaken the 0 vs 90 decision.  ``coarse_confidence`` reports the
  relative margin between the two candidate scores.
* Deskew is limited to +/- ``max_skew`` degrees (default 10) with 0.2 degree
  resolution; page curl / perspective is NOT corrected.
* Right-to-left and vertical scripts are out of scope.

Angle convention: every angle returned is the COUNTER-CLOCKWISE rotation (in
degrees, PIL ``Image.rotate`` convention) that must be applied to the input
to make it upright.
"""

from __future__ import annotations

from dataclasses import asdict, dataclass, field
from typing import Any, Dict, List, Tuple, Union

import numpy as np
from PIL import Image

ImageLike = Union[Image.Image, np.ndarray]


# --------------------------------------------------------------------------- #
# Basic helpers
# --------------------------------------------------------------------------- #
def to_gray_array(img: ImageLike) -> np.ndarray:
    """Return a 2-D uint8 grayscale array from a PIL image or numpy array."""
    if isinstance(img, Image.Image):
        return np.asarray(img.convert("L"), dtype=np.uint8)
    arr = np.asarray(img)
    if arr.ndim == 2:
        return arr.astype(np.uint8, copy=False)
    if arr.ndim == 3:
        # channel order (RGB vs BGR) barely matters for luminance-based binarization
        rgb = arr[..., :3].astype(np.float32)
        gray = 0.299 * rgb[..., 0] + 0.587 * rgb[..., 1] + 0.114 * rgb[..., 2]
        return np.clip(gray, 0, 255).astype(np.uint8)
    raise ValueError(f"Unsupported image array shape: {arr.shape}")


def otsu_threshold(gray: np.ndarray) -> int:
    """Classic Otsu threshold on a uint8 image (pure NumPy)."""
    hist = np.bincount(gray.ravel(), minlength=256).astype(np.float64)
    total = hist.sum()
    if total == 0:
        return 127
    prob = hist / total
    omega = np.cumsum(prob)
    mu = np.cumsum(prob * np.arange(256))
    mu_t = mu[-1]
    denom = omega * (1.0 - omega)
    denom[denom == 0] = np.nan
    sigma_b2 = (mu_t * omega - mu) ** 2 / denom
    if np.all(np.isnan(sigma_b2)):
        return 127
    return int(np.nanargmax(sigma_b2))


def flatten_background(gray: np.ndarray) -> np.ndarray:
    """Divide by a heavily blurred copy (background estimate) and rescale to uint8.

    Removes uneven lighting / shadows and turns large uniform dark regions
    (desk, cloth, fingers) into "paper", so only thin strokes stay dark.
    """
    from PIL import ImageFilter

    h, w = gray.shape
    radius = max(8, int(max(h, w) / 40))
    bg = np.asarray(Image.fromarray(gray).filter(ImageFilter.BoxBlur(radius)), dtype=np.float32)
    ratio = gray.astype(np.float32) / np.maximum(bg, 1.0)
    return np.clip(ratio * 255.0, 0, 255).astype(np.uint8)


def binarize(gray: np.ndarray, flatten: bool = True) -> np.ndarray:
    """Otsu binarization -> uint8 mask with ink=1 (dark), paper=0.

    With ``flatten`` (default) the background is normalized first so camera
    photos with dark surroundings / shadows still binarize to text strokes.
    """
    if flatten:
        gray = flatten_background(gray)
    t = otsu_threshold(gray)
    ink = (gray <= t).astype(np.uint8)
    # If "ink" covers most of the page the scan is probably inverted (light text on dark).
    if ink.mean() > 0.5:
        ink = 1 - ink
    return ink


def _long_runs(mask: np.ndarray, length: int, axis: int) -> np.ndarray:
    """Pixels belonging to straight ink runs >= ``length`` along ``axis`` (1 = horizontal)."""
    if length <= 1:
        return mask.astype(bool)
    m = mask if axis == 1 else mask.T
    acc = np.int16 if m.shape[1] < 32000 else np.int32
    c = np.cumsum(np.pad(m.astype(acc), ((0, 0), (1, 0))), axis=1, dtype=acc)
    full = (c[:, length:] - c[:, :-length]) == length        # window starting at j fully inked
    out = np.zeros(m.shape, dtype=bool)
    # dilate the window starts back over the window (opening = erosion + dilation)
    starts = np.pad(full.astype(acc), ((0, 0), (0, length - 1)))
    cs = np.cumsum(np.pad(starts, ((0, 0), (1, 0))), axis=1, dtype=acc)
    idx = np.arange(m.shape[1])
    lo = np.maximum(idx - length + 1, 0)
    covered = (cs[:, idx + 1] - cs[:, lo]) > 0
    out |= covered
    return out if axis == 1 else out.T


def remove_rules(mask: np.ndarray, frac: float = 0.06) -> np.ndarray:
    """Erase long horizontal/vertical rules (table borders, page edges, fraction-free lines).

    Table grid lines otherwise dominate the projection profile and can make a
    sideways table look "upright".
    """
    h, w = mask.shape
    hl = _long_runs(mask, max(8, int(w * frac)), axis=1)
    vl = _long_runs(mask, max(8, int(h * frac)), axis=0)
    return (mask.astype(bool) & ~(hl | vl)).astype(np.uint8)


def _downscale(gray: np.ndarray, max_side: int) -> np.ndarray:
    h, w = gray.shape
    scale = max(h, w) / float(max_side)
    if scale <= 1.0:
        return gray
    im = Image.fromarray(gray).resize((max(1, int(w / scale)), max(1, int(h / scale))), Image.BILINEAR)
    return np.asarray(im, dtype=np.uint8)


def _profile_score(mask: np.ndarray) -> float:
    profile = mask.sum(axis=1).astype(np.float64)
    m = profile.mean()
    if m <= 0:
        return 0.0
    return float(profile.var() / (m * m))


def projection_score(mask: np.ndarray, strips: int = 4) -> float:
    """Normalized variance of the horizontal projection profile (row ink sums).

    var(p) / mean(p)^2 is scale-invariant, so it can compare an image with its
    90-degree rotation (different number of rows).  The page is split into
    ``strips`` vertical strips scored independently (ink-weighted mean); this
    keeps the score robust to two-page spreads whose lines do not align across
    the gutter, to page curl, and to residual skew.
    """
    if mask.size == 0:
        return 0.0
    h, w = mask.shape
    strips = max(1, min(strips, w // 16 or 1))
    edges = np.linspace(0, w, strips + 1).astype(int)
    num = den = 0.0
    for x0, x1 in zip(edges[:-1], edges[1:]):
        sub = mask[:, x0:x1]
        ink = float(sub.sum())
        if ink <= 0:
            continue
        num += _profile_score(sub) * ink
        den += ink
    return float(num / den) if den > 0 else 0.0


def _rotate_mask(mask: np.ndarray, angle: float) -> np.ndarray:
    """Rotate a 0/1 mask CCW by ``angle`` degrees (no expand; fills paper)."""
    if abs(angle) < 1e-9:
        return mask
    im = Image.fromarray(mask.astype(np.uint8, copy=False))
    rot = im.rotate(angle, resample=Image.NEAREST, expand=False, fillcolor=0)
    return np.asarray(rot, dtype=np.uint8)


def _center_crop(mask: np.ndarray, frac: float = 0.8) -> np.ndarray:
    """Crop the centre so rotation corners (filled with paper) don't bias scores."""
    h, w = mask.shape
    dh, dw = int(h * (1 - frac) / 2), int(w * (1 - frac) / 2)
    return mask[dh:h - dh or h, dw:w - dw or w]


# --------------------------------------------------------------------------- #
# Deskew
# --------------------------------------------------------------------------- #
def estimate_skew(mask: np.ndarray, max_skew: float = 10.0, coarse_step: float = 1.0,
                  fine_step: float = 0.2) -> Tuple[float, float]:
    """Return (angle_ccw_degrees, score) maximizing projection variance in [-max_skew, max_skew]."""
    def score_at(a: float) -> float:
        return projection_score(_center_crop(_rotate_mask(mask, a)))

    coarse = np.arange(-max_skew, max_skew + 1e-9, coarse_step)
    scores = [score_at(float(a)) for a in coarse]
    best = float(coarse[int(np.argmax(scores))])
    lo, hi = max(-max_skew, best - coarse_step), min(max_skew, best + coarse_step)
    fine = np.arange(lo, hi + 1e-9, fine_step)
    fscores = [score_at(float(a)) for a in fine]
    i = int(np.argmax(fscores))
    return round(float(fine[i]), 2), float(fscores[i])


# --------------------------------------------------------------------------- #
# 0 vs 180 heuristic
# --------------------------------------------------------------------------- #
def _text_line_bands(mask: np.ndarray, min_height: int = 4) -> List[Tuple[int, int]]:
    profile = mask.sum(axis=1).astype(np.float64)
    if profile.max() <= 0:
        return []
    on = profile > 0.05 * profile.max()
    bands: List[Tuple[int, int]] = []
    start = None
    for i, v in enumerate(on):
        if v and start is None:
            start = i
        elif not v and start is not None:
            if i - start >= min_height:
                bands.append((start, i))
            start = None
    if start is not None and len(on) - start >= min_height:
        bands.append((start, len(on)))
    if not bands:
        return []
    # drop outliers (figures / big blocks): keep bands up to 3x the median height
    heights = np.array([b - a for a, b in bands])
    med = float(np.median(heights))
    return [(a, b) for a, b in bands if (b - a) <= 3 * med]


def upright_asymmetry(mask: np.ndarray, headline_ratio: float = 1.8) -> float:
    """Ink-weighted vote in [-1, 1]: positive => upright, negative => upside down.

    Each text-line band (row profile p) votes in one of two regimes:

    * Headline scripts (Bangla / Devanagari): the matra makes one row far
      denser than the rest of the line (peak / median >= ``headline_ratio``)
      and that peak sits at one end of the band.  Upright <=> the headline is
      in the upper half of the band.
    * Latin-like scripts: the *core* is the span of rows with ink >= 50% of the
      peak (x-height body).  Upright <=> more ink sticks out above the core
      (ascenders, capitals, i-dots) than hangs below it (descenders).
    """
    num = 0.0
    den = 0.0
    for a, b in _text_line_bands(mask):
        band = mask[a:b].sum(axis=1).astype(np.float64)
        n = len(band)
        peak = band.max()
        total = band.sum()
        if peak <= 0 or n < 4:
            continue
        med = float(np.median(band))
        p = int(np.argmax(band))
        if med > 0 and peak / med >= headline_ratio and (p < n / 4.0 or p >= 3.0 * n / 4.0):
            vote = 1.0 if p < n / 2.0 else -1.0
        else:
            core = np.nonzero(band >= 0.5 * peak)[0]
            c0, c1 = int(core[0]), int(core[-1]) + 1
            above = band[:c0].sum()
            below = band[c1:].sum()
            vote = float((above - below) / (above + below)) if (above + below) > 0 else 0.0
        num += vote * total
        den += total
    return float(num / den) if den > 0 else 0.0


# --------------------------------------------------------------------------- #
# Public API
# --------------------------------------------------------------------------- #
@dataclass
class OrientationResult:
    coarse_angle: int            # 0 / 90 / 180 / 270, CCW rotation to apply
    skew_angle: float            # small CCW correction in degrees (after coarse)
    total_angle: float           # coarse_angle + skew_angle
    coarse_confidence: float     # relative margin between 0 and 90 projection scores
    flip_confidence: float       # |asymmetry| used for the 0 vs 180 decision
    scores: Dict[str, Any] = field(default_factory=dict)

    def to_dict(self) -> Dict[str, Any]:
        return asdict(self)


def _runs(flags: np.ndarray) -> List[Tuple[int, int]]:
    d = np.diff(np.concatenate([[0], flags.astype(np.int8), [0]]))
    return list(zip(np.nonzero(d == 1)[0].tolist(), np.nonzero(d == -1)[0].tolist()))


def _alignment_single(mask: np.ndarray, min_segments: int = 5) -> float:
    """Left-edge vs right-edge alignment of text-line segments in one column strip.

    Returns (H_start - H_end) / (H_start + H_end) where H is the concentration
    (Herfindahl index) of the histogram of segment start / end x-positions.
    Left-aligned, ragged-right text => starts are concentrated => positive.
    Returns 0.0 when there is not enough evidence.
    """
    h, w = mask.shape
    starts: List[int] = []
    ends: List[int] = []
    for a, b in _text_line_bands(mask):
        bh = b - a
        merged: List[Tuple[int, int]] = []
        for s0, e0 in _runs(mask[a:b].sum(axis=0) > 0):
            if merged and s0 - merged[-1][1] < 2 * bh:      # merge words into a line segment
                merged[-1] = (merged[-1][0], e0)
            else:
                merged.append((s0, e0))
        for s0, e0 in merged:
            if e0 - s0 > 4 * bh:
                starts.append(s0)
                ends.append(e0)
    if len(starts) < min_segments:
        return 0.0
    bw = max(2, w // 150)
    nb = w // bw + 2
    k = np.ones(3)
    hs = np.convolve(np.bincount(np.array(starts) // bw, minlength=nb).astype(float), k, "same")
    he = np.convolve(np.bincount(np.array(ends) // bw, minlength=nb).astype(float), k, "same")
    hs_c = (hs ** 2).sum() / (hs.sum() ** 2)
    he_c = (he ** 2).sum() / (he.sum() ** 2)
    return float((hs_c - he_c) / (hs_c + he_c)) if (hs_c + he_c) > 0 else 0.0


def alignment_asymmetry(mask: np.ndarray, strips: int = 4) -> float:
    """Mean :func:`_alignment_single` over ``strips`` vertical strips (columns / pages).

    Positive => left edges aligned (upright for left-to-right scripts),
    negative => right edges aligned (upside down).
    """
    h, w = mask.shape
    strips = max(1, min(strips, w // 64 or 1))
    edges = np.linspace(0, w, strips + 1).astype(int)
    vals = [_alignment_single(mask[:, x0:x1]) for x0, x1 in zip(edges[:-1], edges[1:])]
    return float(np.mean(vals)) if vals else 0.0


def upright_asymmetry_strips(mask: np.ndarray, strips: int = 6, headline_ratio: float = 1.8) -> float:
    """:func:`upright_asymmetry` computed per vertical strip (ink-weighted mean).

    Strips keep line bands from different columns / the two pages of a spread
    from merging into one blurred band.
    """
    h, w = mask.shape
    strips = max(1, min(strips, w // 32 or 1))
    edges = np.linspace(0, w, strips + 1).astype(int)
    num = den = 0.0
    for x0, x1 in zip(edges[:-1], edges[1:]):
        sub = mask[:, x0:x1]
        ink = float(sub.sum())
        if ink <= 0:
            continue
        num += upright_asymmetry(sub, headline_ratio=headline_ratio) * ink
        den += ink
    return float(num / den) if den > 0 else 0.0


def detect_orientation(img: ImageLike, max_side: int = 600, flip_max_side: int = 1600,
                       max_skew: float = 10.0, deskew: bool = True,
                       min_flip_confidence: float = 0.02) -> OrientationResult:
    """Detect the CCW rotation that makes a scanned text page upright.

    ``max_side``      working resolution for the 0/90 decision and deskew search.
    ``flip_max_side`` working resolution for the 0/180 heuristic, which needs
                      a few pixels per text line to see ascenders / matra.

    Returns an :class:`OrientationResult`; apply it with :func:`apply_orientation`.
    """
    full_gray = to_gray_array(img)
    gray = _downscale(full_gray, max_side)
    mask = remove_rules(binarize(gray))

    # 1) 0 vs 90 by projection-profile variance.  A skewed upright page has a
    #    flat profile too, so each candidate is scored at its best small skew
    #    (coarse 2-degree grid) before comparing.
    def best_coarse(m: np.ndarray) -> float:
        grid = np.arange(-max_skew, max_skew + 1e-9, 2.0) if deskew else [0.0]
        return max(projection_score(_center_crop(_rotate_mask(m, float(a)))) for a in grid)

    s0 = best_coarse(mask)
    s90 = best_coarse(np.rot90(mask, 1))
    base = 90 if s90 > s0 else 0
    hi, lo = max(s0, s90), min(s0, s90)
    coarse_conf = float((hi - lo) / hi) if hi > 0 else 0.0
    upright = np.rot90(mask, base // 90) if base else mask

    # 2) small-angle deskew (fine search on the chosen orientation).
    skew = 0.0
    skew_score = projection_score(_center_crop(upright))
    if deskew:
        skew, skew_score = estimate_skew(upright, max_skew=max_skew)

    # 3) 0 vs 180 via line-band asymmetry, on a higher-resolution upright mask.
    hr = _downscale(full_gray, flip_max_side)
    hr = np.ascontiguousarray(np.rot90(hr, base // 90)) if base else hr
    if abs(skew) > 0.05:
        hr = np.asarray(Image.fromarray(hr).rotate(skew, resample=Image.BILINEAR, expand=False, fillcolor=255))
    hr_mask = remove_rules(binarize(hr))
    hr_mask = _center_crop(hr_mask, 0.9)
    align = alignment_asymmetry(hr_mask, strips=4)
    if abs(align) < min_flip_confidence:
        align = alignment_asymmetry(hr_mask, strips=2)
    line_asym = upright_asymmetry_strips(hr_mask)
    # Primary cue: margin alignment (robust at phone-photo resolution);
    # fallback: per-line typographic asymmetry.
    flip_cue = "alignment" if abs(align) >= min_flip_confidence else "line_asymmetry"
    asym = align if flip_cue == "alignment" else line_asym
    flip = asym < 0 and abs(asym) >= min_flip_confidence
    coarse = (base + (180 if flip else 0)) % 360

    return OrientationResult(
        coarse_angle=coarse,
        skew_angle=skew,
        total_angle=round(coarse + skew, 2),
        coarse_confidence=round(coarse_conf, 4),
        flip_confidence=round(abs(asym), 4),
        scores={"proj_0": round(s0, 5), "proj_90": round(s90, 5),
                "proj_after_deskew": round(skew_score, 5), "alignment": round(align, 5),
                "line_asymmetry": round(line_asym, 5), "flip_cue_used": flip_cue},
    )


def apply_orientation(img: ImageLike, result: OrientationResult, fill: Union[int, Tuple[int, ...]] = 255) -> ImageLike:
    """Apply an :class:`OrientationResult` to a PIL image or numpy array (returns same type).

    Coarse rotation is lossless (np.rot90 / Image.transpose); skew uses bicubic
    rotation with ``expand=True`` and a white fill.
    """
    k = (result.coarse_angle // 90) % 4
    if isinstance(img, Image.Image):
        out = img
        if k:
            out = out.transpose({1: Image.ROTATE_90, 2: Image.ROTATE_180, 3: Image.ROTATE_270}[k])
        if abs(result.skew_angle) > 0.05:
            if out.mode not in ("L", "RGB", "RGBA"):
                out = out.convert("RGB")
            f = fill
            if out.mode in ("RGB", "RGBA") and isinstance(fill, int):
                f = (fill,) * len(out.getbands())
            out = out.rotate(result.skew_angle, resample=Image.BICUBIC, expand=True, fillcolor=f)
        return out

    arr = np.asarray(img)
    if k:
        arr = np.ascontiguousarray(np.rot90(arr, k))
    if abs(result.skew_angle) > 0.05:
        pil = Image.fromarray(arr)
        f = fill
        if arr.ndim == 3 and isinstance(fill, int):
            f = (fill,) * arr.shape[2]
        pil = pil.rotate(result.skew_angle, resample=Image.BICUBIC, expand=True, fillcolor=f)
        arr = np.array(pil)  # writable copy (OpenCV callers may write in place)
    return arr


def auto_orient(img: ImageLike, **kwargs: Any) -> Tuple[ImageLike, OrientationResult]:
    """Convenience: detect + apply. Returns (upright_image, result)."""
    res = detect_orientation(img, **kwargs)
    return apply_orientation(img, res), res
