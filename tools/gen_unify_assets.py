# -*- coding: utf-8 -*-
"""Regenerate the remaining legacy UI textures in the unified design
language (2026-12-30 UI unification pass):

  panel_dark.png  - generic panel: dark mottled stone interior, plain
                    dark-wood + iron frame with rivets. The old skull /
                    fang corner ornaments are GONE.
  card_frame.png  - card panel: dark leather interior, thin double gold
                    border line only. The old bone corner pieces and
                    filigree diamonds are GONE.
  textwindow.png  - dialogue window: near-black board, thin gold double
                    border line only. No corner flourishes, so nothing
                    can overlap the first characters of the body text.
  topbar.png      - shell top/footer bar: dark wood planks with iron
                    strips and rivets. The old bone corner ornaments
                    at both ends are GONE.
  plate_*_wide.png - wide (4:1) torn plates for plate-styled buttons.
                    The square-ish plates squashed vertically into wide
                    buttons showed a dark band across the middle; the
                    wide variants use fine-scale noise and are meant to
                    be nine-sliced in game_theme.plate_button_style().

All plates keep the mock-approved vocabulary: torn stone / dark-red
slabs, bone-coloured text on top, NO bone/fang/ornament motifs anywhere.

Run:  python3 tools/gen_unify_assets.py
"""
import os
import numpy as np
from PIL import Image, ImageDraw

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
UI_DIR = os.path.join(REPO, "assets", "ui")

GOLD_LINE = (150, 124, 80)
IRON = (22, 22, 24)
RIVET = (128, 106, 70)


def noise(w, h, base, spread, seed, scale=110):
    rng = np.random.default_rng(seed)
    small = rng.normal(0, 1, (max(2, h // scale), max(2, w // scale))).astype(np.float32)
    im = Image.fromarray(
        ((small - small.min()) / (small.ptp() + 1e-6) * 255).astype(np.uint8)
    ).resize((w, h), Image.BICUBIC)
    arr = np.asarray(im).astype(np.float32) / 255.0 - 0.5
    grain = rng.normal(0, 0.045, (h, w)).astype(np.float32)
    out = np.zeros((h, w, 3), np.float32)
    for c in range(3):
        out[:, :, c] = base[c] + arr * spread + grain * 20
    return Image.fromarray(np.clip(out, 0, 255).astype(np.uint8))


def rivets(d, points, r=6):
    for x, y in points:
        d.ellipse([x - r, y - r, x + r, y + r], fill=RIVET)
        d.ellipse([x - r + 2, y - r + 2, x - 1, y - 1], fill=(168, 142, 96))


def panel_dark():
    S = 1024
    img = noise(S, S, (41, 38, 35), 13, 301, scale=130)
    d = ImageDraw.Draw(img)
    band = 92
    # wood frame band
    frame = noise(S, band, (35, 28, 20), 10, 302, scale=60)
    img.paste(frame, (0, 0))
    img.paste(frame, (0, S - band))
    side = noise(band, S - 2 * band, (35, 28, 20), 10, 303, scale=60)
    img.paste(side, (0, band))
    img.paste(side, (S - band, band))
    d = ImageDraw.Draw(img)
    # iron strips: outer edge + inner edge of the band
    for inset in (0, band - 13):
        d.rectangle([inset, inset, S - 1 - inset, S - 1 - inset], outline=IRON, width=13)
    # rivets along the iron strips
    pts = []
    for x in range(70, S - 40, 118):
        pts += [(x, 6), (x, S - 7), (x, band - 7), (x, S - band + 6)]
    for y in range(70 + band, S - band - 40, 118):
        pts += [(6, y), (S - 7, y), (band - 7, y), (S - band + 6, y)]
    rivets(d, pts, r=5)
    # single thin gold line inside the frame
    d.rectangle([band + 4, band + 4, S - band - 5, S - band - 5], outline=GOLD_LINE, width=2)
    img.save(os.path.join(UI_DIR, "panel_dark.png"))
    print("panel_dark.png", img.size)


def card_frame():
    W, H = 768, 512
    img = noise(W, H, (63, 49, 39), 11, 311, scale=100)
    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, W - 1, H - 1], outline=(28, 20, 14), width=10)
    d.rectangle([24, 24, W - 25, H - 25], outline=GOLD_LINE, width=3)
    d.rectangle([36, 36, W - 37, H - 37], outline=(110, 90, 58), width=1)
    img.save(os.path.join(UI_DIR, "card_frame.png"))
    print("card_frame.png", img.size)


def textwindow():
    W, H = 1600, 400
    img = noise(W, H, (11, 11, 11), 4, 321, scale=160)
    d = ImageDraw.Draw(img)
    d.rectangle([10, 10, W - 11, H - 11], outline=GOLD_LINE, width=2)
    d.rectangle([19, 19, W - 20, H - 20], outline=(96, 78, 48), width=1)
    img.save(os.path.join(UI_DIR, "textwindow.png"))
    print("textwindow.png", img.size)


def topbar():
    W, H = 1600, 128
    img = noise(W, H, (37, 29, 21), 9, 331, scale=90)
    d = ImageDraw.Draw(img)
    # plank seams
    for y in (44, 84):
        d.line([0, y, W, y], fill=(24, 18, 12), width=2)
    # iron strips top/bottom with rivets
    d.rectangle([0, 0, W - 1, 13], fill=IRON)
    d.rectangle([0, H - 14, W - 1, H - 1], fill=IRON)
    pts = []
    for x in range(60, W - 30, 130):
        pts += [(x, 7), (x, H - 8)]
    rivets(d, pts, r=4)
    d.line([0, 16, W, 16], fill=GOLD_LINE, width=1)
    d.line([0, H - 17, W, H - 17], fill=GOLD_LINE, width=1)
    img.save(os.path.join(UI_DIR, "topbar.png"))
    print("topbar.png", img.size)


def torn_poly(x, y, w, h, seed, jag=3):
    rng = np.random.default_rng(seed)
    pts = []
    n = 9
    for i in range(n + 1):
        pts.append((x + w * i / n, y + rng.uniform(-jag, jag)))
    for i in range(1, n + 1):
        pts.append((x + w + rng.uniform(-jag, jag), y + h * i / n))
    for i in range(n - 1, -1, -1):
        pts.append((x + w * i / n, y + h + rng.uniform(-jag, jag)))
    for i in range(n - 1, 0, -1):
        pts.append((x + rng.uniform(-jag, jag), y + h * i / n))
    return pts


def wide_plate(name, base, seed, spread):
    w, h = 1008, 252
    ss = 2
    W, H = w * ss, h * ss
    margin = 12 * ss
    tex = noise(W, H, base, spread, seed, scale=46 * ss)
    mask = Image.new("L", (W, H), 0)
    md = ImageDraw.Draw(mask)
    pts = torn_poly(margin, margin, W - 2 * margin, H - 2 * margin, seed, jag=3 * ss)
    md.polygon(pts, fill=255)
    out = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    out.paste(tex, (0, 0), mask)
    d = ImageDraw.Draw(out)
    d.line(pts + [pts[0]], fill=(24, 18, 12, 255), width=3 * ss)
    img = out.resize((w, h), Image.LANCZOS)
    img.save(os.path.join(UI_DIR, name))
    print(name, img.size)


def main():
    os.makedirs(UI_DIR, exist_ok=True)
    panel_dark()
    card_frame()
    textwindow()
    topbar()
    wide_plate("plate_red_wide.png", (122, 32, 34), 401, 12)
    wide_plate("plate_stone_dark_wide.png", (52, 44, 38), 402, 15)
    wide_plate("plate_stone_wide.png", (104, 94, 82), 403, 15)
    wide_plate("plate_stone_dim_wide.png", (62, 58, 55), 404, 10)
    wide_plate("plate_brown_wide.png", (96, 78, 58), 405, 15)


if __name__ == "__main__":
    main()
