# -*- coding: utf-8 -*-
"""Generate the reference-style (mock-approved 2026-12-30) UI assets.

Sources:
  - Cell interior art and vertical-bars art live outside the repo in
    ~/workspace/game-dev/goblin/cell-art/ (AI-generated webp). This script
    imports them into assets/ui/ as PNG.
  - Plate textures (torn-edge stone / dark-red / brown slabs, NO bone
    ornaments) are drawn procedurally exactly like the approved mocks
    (see ~/workspace/game-dev/goblin/ref_mocks.py): fractal noise fill
    clipped by a jittered "torn" polygon with a dark outline.

Outputs (assets/ui/):
  cell_interior.png   - painted prison-cell interior (stone walls/floor/bed/torch)
  cell_bars.png       - vertical iron bars only, alpha derived from luminance
  plate_red.png       - dark red torn plate (name plates, primary actions)
  plate_stone_dark.png- dark stone torn plate (title panel, counters, status)
  plate_stone.png     - lighter stone torn plate (map nodes, unlocked)
  plate_stone_dim.png - dark desaturated torn plate (map nodes, locked)
  plate_brown.png     - brown torn plate (map stage cards)

Run:  python3 tools/gen_refstyle_assets.py
"""
import os
import numpy as np
from PIL import Image, ImageDraw

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
UI_DIR = os.path.join(REPO, "assets", "ui")
CELL_ART_DIR = os.path.expanduser("~/workspace/game-dev/goblin/cell-art")
CELL_SRC = os.path.join(
    CELL_ART_DIR,
    "media-generation-dark-fantasy-game-background-a-0-d43725e3-9fe1-4f45-8745-56543b1c2134.webp",
)
BARS_SRC = os.path.join(
    CELL_ART_DIR,
    "media-generation-game-asset-sprite-on-a-pure-so-0-df6632a1-72a2-4885-a7bc-b2ba91bec345.webp",
)


def noise_tex(w, h, base, spread, seed, scale=90):
    rng = np.random.default_rng(seed)
    small = rng.normal(0, 1, (max(2, h // scale), max(2, w // scale))).astype(np.float32)
    im = Image.fromarray(
        ((small - small.min()) / (small.ptp() + 1e-6) * 255).astype(np.uint8)
    ).resize((w, h), Image.BICUBIC)
    arr = np.asarray(im).astype(np.float32) / 255.0 - 0.5
    grain = rng.normal(0, 0.05, (h, w)).astype(np.float32)
    out = np.zeros((h, w, 3), np.float32)
    for c in range(3):
        out[:, :, c] = base[c] + arr * spread + grain * 22
    return Image.fromarray(np.clip(out, 0, 255).astype(np.uint8))


def torn_poly(x, y, w, h, seed, jag=3):
    rng = np.random.default_rng(seed)
    pts = []
    n = 7
    for i in range(n + 1):
        pts.append((x + w * i / n, y + rng.uniform(-jag, jag)))
    for i in range(1, n + 1):
        pts.append((x + w + rng.uniform(-jag, jag), y + h * i / n))
    for i in range(n - 1, -1, -1):
        pts.append((x + w * i / n, y + h + rng.uniform(-jag, jag)))
    for i in range(n - 1, 0, -1):
        pts.append((x + rng.uniform(-jag, jag), y + h * i / n))
    return pts


def plate_texture(w, h, base, seed, spread=18):
    """Torn-edge plate on transparency, rendered at 2x and downscaled."""
    ss = 2
    W, H = w * ss, h * ss
    margin = 14 * ss
    tex = noise_tex(W, H, base, spread, seed, scale=90 * ss)
    mask = Image.new("L", (W, H), 0)
    md = ImageDraw.Draw(mask)
    pts = torn_poly(margin, margin, W - 2 * margin, H - 2 * margin, seed, jag=3 * ss)
    md.polygon(pts, fill=255)
    out = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    out.paste(tex, (0, 0), mask)
    d = ImageDraw.Draw(out)
    d.line(pts + [pts[0]], fill=(24, 18, 12, 255), width=3 * ss)
    return out.resize((w, h), Image.LANCZOS)


def main():
    os.makedirs(UI_DIR, exist_ok=True)

    # --- cell interior (painted art) ---
    cell = Image.open(CELL_SRC).convert("RGB")
    cell.save(os.path.join(UI_DIR, "cell_interior.png"))
    print("cell_interior.png", cell.size)

    # --- vertical bars: white background -> alpha from luminance ---
    bars = Image.open(BARS_SRC).convert("RGB")
    lum = np.asarray(bars.convert("L")).astype(np.float32)
    alpha = np.clip((242.0 - lum) * 1.6, 0, 255).astype(np.uint8)
    bars_rgba = bars.convert("RGBA")
    bars_rgba.putalpha(Image.fromarray(alpha))
    bars_rgba.save(os.path.join(UI_DIR, "cell_bars.png"))
    print("cell_bars.png", bars_rgba.size)

    # --- torn plates (mock palette, no ornaments) ---
    plates = [
        ("plate_red.png", 768, 192, (122, 32, 34), 101, 14),
        ("plate_stone_dark.png", 768, 384, (52, 44, 38), 102, 18),
        ("plate_stone.png", 768, 384, (104, 94, 82), 103, 18),
        ("plate_stone_dim.png", 768, 384, (62, 58, 55), 104, 12),
        ("plate_brown.png", 768, 384, (96, 78, 58), 105, 18),
    ]
    for name, w, h, base, seed, spread in plates:
        img = plate_texture(w, h, base, seed, spread)
        img.save(os.path.join(UI_DIR, name))
        print(name, img.size)


if __name__ == "__main__":
    main()
