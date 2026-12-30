#!/usr/bin/env python3
"""Rock/earth textured UI slabs for Goblin Dominion (buttons + title panel).

Design brief (2026-12-30 rock pass):
- Strong, clearly visible earth/rock mottling (fractal patches + sedimentary
  strata + fine grain + sparse pits) -- texture must read as "a slab of rock"
  at screenshot size. No ornaments, no motifs, no carvings.
- Shape stays a clean near-rectangle; border is at most one thin light line,
  a subtle top highlight and bottom shade.
- Run: python3 assets/ui/source/gen_rock_ui.py
"""
import numpy as np
from PIL import Image

rng_global = np.random.default_rng(20261230)


def noise_layer(w, h, cells_x, cells_y, rng):
    """One octave of smooth value noise."""
    grid = rng.random((cells_y + 1, cells_x + 1)).astype(np.float32)
    # wrap-ish edges: mirror so seams look natural
    img = Image.fromarray((grid * 255).astype(np.uint8), "L").resize((w, h), Image.BICUBIC)
    return np.asarray(img, dtype=np.float32) / 255.0


def fbm(w, h, rng, octaves=((3, 2, 0.50), (6, 4, 0.30), (13, 9, 0.20), (28, 20, 0.13), (60, 42, 0.08))):
    total = np.zeros((h, w), dtype=np.float32)
    amp_sum = 0.0
    for cx, cy, amp in octaves:
        total += noise_layer(w, h, cx, cy, rng) * amp
        amp_sum += amp
    total /= amp_sum
    lo, hi = total.min(), total.max()
    return (total - lo) / max(hi - lo, 1e-6)


def smoothstep(a, b, x):
    t = np.clip((x - a) / (b - a), 0.0, 1.0)
    return t * t * (3 - 2 * t)


def mix(c1, c2, t):
    t = t[..., None]
    a = c1.reshape(1, 1, 3) if c1.ndim == 1 else c1
    b = c2.reshape(1, 1, 3) if c2.ndim == 1 else c2
    return a * (1 - t) + b * t


def rock_field(w, h, seed, palette, center_calm=True):
    """Return float RGB array (h, w, 3) in 0..255 with strong earth/rock mottling."""
    rng = np.random.default_rng(seed)
    # Domain warp so patches are organic, not blobby-grid aligned.
    warp_x = fbm(w, h, rng, ((2, 2, 0.6), (5, 4, 0.4))) - 0.5
    warp_y = fbm(w, h, rng, ((2, 2, 0.6), (5, 4, 0.4))) - 0.5
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    # Sample the patch field on warped coordinates via a second fbm is costly;
    # instead blend two fbm fields with the warp as a mixer for organic edges.
    patch_a = fbm(w, h, rng)
    patch_b = fbm(w, h, rng)
    patch = np.clip(patch_a * (0.65 + 0.7 * warp_x + 0.35) + patch_b * (0.35 - 0.7 * warp_x), 0, 1)
    patch = (patch - patch.min()) / max(patch.max() - patch.min(), 1e-6)

    dark, mid, light, grey = palette
    col = mix(dark, mid, smoothstep(0.18, 0.55, patch))
    col = mix(col, light, smoothstep(0.55, 0.85, patch))
    # Grey rock patches cutting through the brown earth.
    grey_mask = smoothstep(0.58, 0.78, fbm(w, h, rng)) * 0.55
    col = mix(col, grey, grey_mask)

    # Sedimentary strata: wavy horizontal bands, warped by low-freq noise.
    band_phase = (yy / max(h, 1)) * 5.0 + (fbm(w, h, rng, ((3, 2, 0.7), (7, 5, 0.3))) - 0.5) * 2.6
    strata = 0.5 + 0.5 * np.sin(band_phase * np.pi)
    strata = 0.94 + 0.10 * (strata - 0.5) * 2 * 0.5 + 0.05 * (strata - 0.5)
    col *= strata[..., None]

    # Broad brightness variation.
    bright = 0.84 + 0.32 * fbm(w, h, rng)
    col *= bright[..., None]

    # Sparse dark pits / inclusions.
    pit = fbm(w, h, rng, ((64, 40, 0.55), (120, 80, 0.45)))
    pit_mask = smoothstep(0.74, 0.93, pit) * 0.30
    col *= (1.0 - pit_mask[..., None])
    # A few lighter mineral flecks.
    fleck = fbm(w, h, rng, ((70, 46, 0.5), (130, 90, 0.5)))
    fleck_mask = smoothstep(0.78, 0.95, fleck) * 0.20
    col *= (1.0 + fleck_mask[..., None])

    # Fine grain.
    grain = rng.normal(0, 4.5, (h, w, 1)).astype(np.float32)
    col += grain

    if center_calm:
        # Slightly calm the middle band so bone-white labels stay readable.
        cy = np.clip(1.0 - np.abs(yy - h * 0.5) / (h * 0.30), 0, 1)
        mean = col.mean(axis=(0, 1), keepdims=True)
        col = col * (1 - 0.16 * cy[..., None]) + mean * (0.16 * cy[..., None])
    return np.clip(col, 0, 255)


def finish_slab(rgb, line_alpha=0.34):
    """Rectangular slab finish: dark rim, one thin light line, soft top/bottom shade."""
    h, w, _ = rgb.shape
    out = rgb.astype(np.float32).copy()
    yy = np.linspace(0, 1, h, dtype=np.float32)[:, None, None]
    out *= (1.045 - 0.10 * yy)  # gentle top-light to bottom-shade
    # Thin light line inset by 5px.
    line = np.array([236, 226, 205], dtype=np.float32)
    inset = 5
    out[inset, inset:w - inset] = out[inset, inset:w - inset] * (1 - line_alpha) + line * line_alpha
    out[h - 1 - inset, inset:w - inset] = out[h - 1 - inset, inset:w - inset] * (1 - line_alpha * 0.7) + line * (line_alpha * 0.7)
    out[inset:h - inset, inset] = out[inset:h - inset, inset] * (1 - line_alpha) + line * line_alpha
    out[inset:h - inset, w - 1 - inset] = out[inset:h - inset, w - 1 - inset] * (1 - line_alpha) + line * line_alpha
    # Dark outer rim.
    rim = 0.52
    out[:2, :] *= rim; out[-2:, :] *= rim; out[:, :2] *= rim; out[:, -2:] *= rim
    return Image.fromarray(np.clip(out, 0, 255).astype(np.uint8), "RGB")


ROCK = (
    np.array([46, 39, 33], dtype=np.float32),    # dark charcoal-brown
    np.array([99, 84, 66], dtype=np.float32),    # mid brown-grey
    np.array([146, 120, 86], dtype=np.float32),  # ochre tan
    np.array([110, 104, 94], dtype=np.float32),  # grey rock
)
RED_EARTH = (
    np.array([43, 20, 18], dtype=np.float32),    # dark maroon-brown
    np.array([94, 40, 32], dtype=np.float32),    # dark red earth
    np.array([128, 66, 46], dtype=np.float32),   # rust
    np.array([86, 52, 44], dtype=np.float32),    # muted red-grey rock
)


def main():
    import os
    ui = os.path.join(os.path.dirname(__file__), "..")
    jobs = [
        ("btn_stone.png", 1005, 235, 11, ROCK),
        ("btn_stone_small.png", 512, 120, 22, ROCK),
        ("btn_stone_accent.png", 1010, 248, 33, RED_EARTH),
        ("btn_stone_icon.png", 478, 477, 44, ROCK),
    ]
    for name, w, h, seed, palette in jobs:
        img = finish_slab(rock_field(w, h, seed, palette, center_calm=(h < 300)))
        img.save(os.path.join(ui, name))
        print("wrote", name, img.size)

    # Title panel: rock frame band (30px) + darker earth inner field.
    w = h = 985
    frame = rock_field(w, h, 55, ROCK, center_calm=False)
    inner = rock_field(w, h, 66, ROCK, center_calm=False) * 0.58
    band = 30
    panel = frame.copy()
    panel[band:h - band, band:w - band] = inner[band:h - band, band:w - band]
    img = finish_slab(panel)
    # Extra thin light line where frame meets the inner field.
    arr = np.asarray(img).astype(np.float32)
    line = np.array([236, 226, 205], dtype=np.float32)
    for off in (band, h - band - 1):
        arr[off, band:w - band] = arr[off, band:w - band] * 0.72 + line * 0.28
        arr[band:h - band, off] = arr[band:h - band, off] * 0.72 + line * 0.28
    Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGB").save(os.path.join(ui, "panel_stone.png"))
    print("wrote panel_stone.png", (w, h))


if __name__ == "__main__":
    main()
