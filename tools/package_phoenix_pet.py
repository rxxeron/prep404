"""Package Blender's transparent PNG sequence as a Flutter-friendly GIF."""

from pathlib import Path
from PIL import Image


ROOT = Path(__file__).resolve().parents[1]
ASSET_DIR = ROOT / "assets" / "animations" / "phoenix_pet_prototype"
OUTPUT = ASSET_DIR / "phoenix_idle.gif"
FRAME_SIZE = (320, 342)


def to_gif_frame(path: Path) -> Image.Image:
    rgba = Image.open(path).convert("RGBA")
    rgba.thumbnail(FRAME_SIZE, Image.Resampling.LANCZOS)
    if rgba.size != FRAME_SIZE:
        canvas = Image.new("RGBA", FRAME_SIZE, (0, 0, 0, 0))
        canvas.alpha_composite(rgba, ((FRAME_SIZE[0] - rgba.width) // 2,
                                      (FRAME_SIZE[1] - rgba.height) // 2))
        rgba = canvas

    alpha = rgba.getchannel("A")
    rgb = Image.new("RGB", rgba.size, (0, 0, 0))
    rgb.paste(rgba, mask=alpha)
    indexed = rgb.quantize(colors=255, method=Image.Quantize.MEDIANCUT)

    # Reserve palette entry 255 for GIF transparency.
    palette = indexed.getpalette() or []
    palette.extend([0] * (768 - len(palette)))
    indexed.putpalette(palette[:768])
    transparent_mask = alpha.point(lambda value: 255 if value < 128 else 0)
    indexed.paste(255, mask=transparent_mask)
    return indexed


frames = [to_gif_frame(path) for path in sorted(ASSET_DIR.glob("idle_*.png"))]
if len(frames) != 72:
    raise RuntimeError(f"Expected 72 rendered frames, found {len(frames)}")

frames[0].save(
    OUTPUT,
    save_all=True,
    append_images=frames[1:],
    duration=42,
    loop=0,
    disposal=2,
    transparency=255,
    optimize=False,
)
print(f"Wrote {OUTPUT} ({OUTPUT.stat().st_size:,} bytes)")
