#!/usr/bin/env python3
"""Regenerate panel_dark.png and card_frame.png as true 9-slice-safe
textures (phase-1 layout fix, 2026-12-30).

Problem: the old panel_dark.png was a *picture of a framed panel* -- an
outer rivet band plus an inner area with a different fill, its gold frame
lines sitting ~113px from the edges while the styleboxes used 100px
texture margins. The frame lines therefore lived in the 9-slice centre
region, and any panel much smaller than the texture (battle cards, stage
captions, result summaries, the base objective panel) compressed that
inner framed area into a floating dark bar / gold line / rivet row across
the middle of the panel, striking through text.

Fix: uniform fill across the whole texture (flat, low-contrast mottling),
and every decoration confined to the outer 20px (panel) / 24px (card),
well inside the new texture margins (22 / 28). Any panel size then draws
decorations at its edges only and a plain centre behind the content.

Old textures are preserved under assets/ui/source/ with a _framed suffix.
"""
import random
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
UI = ROOT / "assets" / "ui"
SRC = UI / "source"
SRC.mkdir(parents=True, exist_ok=True)

GOLD = (172, 141, 74)
GOLD_LIGHT = (198, 166, 92)
GOLD_DARK = (120, 96, 48)


def mottled(size, base, spread, seed):
    """Flat low-contrast mottling: large soft patches, no gradients that
    read as 3D shading (user's flat-mottle preference)."""
    rng = random.Random(seed)
    img = Image.new("RGB", size, base)
    overlay = Image.new("RGB", size, base)
    d = ImageDraw.Draw(overlay)
    w, h = size
    for _ in range(46):
        cx, cy = rng.uniform(0, w), rng.uniform(0, h)
        rw, rh = rng.uniform(60, 240), rng.uniform(50, 200)
        delta = rng.uniform(-spread, spread)
        color = tuple(max(0, min(255, int(c + delta))) for c in base)
        d.ellipse([cx - rw, cy - rh, cx + rw, cy + rh], fill=color)
    # Soften patch edges so patches read as tone variation, not shapes.
    from PIL import ImageFilter

    overlay = overlay.filter(ImageFilter.GaussianBlur(28))
    img = Image.blend(img, overlay, 0.55)
    return img


def panel_dark():
    size = (512, 512)
    img = mottled(size, (88, 80, 71), 7, seed=20261230)
    d = ImageDraw.Draw(img)
    w, h = size
    # Near-black outer edge.
    d.rectangle([0, 0, w - 1, h - 1], outline=(14, 12, 10), width=6)
    # Single thin gold line just inside the edge.
    d.rectangle([13, 13, w - 14, h - 14], outline=GOLD, width=2)
    # Corner rivets on the line.
    for cx, cy in [(13, 13), (w - 14, 13), (13, h - 14), (w - 14, h - 14)]:
        d.ellipse([cx - 4, cy - 4, cx + 4, cy + 4], fill=GOLD_LIGHT, outline=GOLD_DARK)
    return img


def card_frame():
    size = (768, 512)
    img = mottled(size, (76, 60, 45), 6, seed=20261231)
    d = ImageDraw.Draw(img)
    w, h = size
    d.rectangle([0, 0, w - 1, h - 1], outline=(22, 17, 12), width=6)
    d.rectangle([15, 15, w - 16, h - 16], outline=(170, 139, 72), width=2)
    d.rectangle([23, 23, w - 24, h - 24], outline=(146, 119, 62), width=1)
    return img


def main():
    for name, maker in [("panel_dark", panel_dark), ("card_frame", card_frame)]:
        target = UI / f"{name}.png"
        backup = SRC / f"{name}_framed.png"
        if target.exists() and not backup.exists():
            backup.write_bytes(target.read_bytes())
            print("backup:", backup)
        maker().save(target)
        print("wrote:", target)


if __name__ == "__main__":
    main()
