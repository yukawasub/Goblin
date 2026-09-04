#!/usr/bin/env python3
"""Generate deterministic, text-first placeholder PNGs for the first prototype."""

from __future__ import annotations

import argparse
import hashlib
import json
from pathlib import Path
from typing import Callable

try:
    from PIL import Image, ImageDraw, ImageFont
except ImportError as exc:  # pragma: no cover - environment-specific failure
    raise SystemExit("Pillow is required: install the 'Pillow' package.") from exc


AssetDrawer = Callable[[ImageDraw.ImageDraw, int, int, object], None]

PALETTE = {
    "background": "#172033",
    "panel": "#24324D",
    "line": "#6F86A8",
    "accent": "#F0C75E",
    "text": "#F4F7FB",
    "muted": "#B8C4D8",
}


def load_font(size: int, bold: bool = False):
    candidates = (
        "DejaVuSans-Bold.ttf" if bold else "DejaVuSans.ttf",
        "C:/Windows/Fonts/arialbd.ttf" if bold else "C:/Windows/Fonts/arial.ttf",
    )
    for candidate in candidates:
        try:
            return ImageFont.truetype(candidate, size=size)
        except OSError:
            continue
    return ImageFont.load_default()


def draw_centered(draw: ImageDraw.ImageDraw, text: str, y: int, width: int, font, fill: str) -> None:
    box = draw.textbbox((0, 0), text, font=font)
    text_width = box[2] - box[0]
    draw.text(((width - text_width) // 2, y), text, font=font, fill=fill)


def draw_frame(draw: ImageDraw.ImageDraw, width: int, height: int) -> None:
    draw.rectangle((8, 8, width - 9, height - 9), outline=PALETTE["accent"], width=4)
    draw.rectangle((22, 22, width - 23, height - 23), outline=PALETTE["line"], width=2)


def draw_common(draw: ImageDraw.ImageDraw, width: int, height: int, asset_id: str, title: str) -> None:
    draw_frame(draw, width, height)
    draw_centered(draw, "PLACEHOLDER / NOT FINAL", 34, width, load_font(24, True), PALETTE["accent"])
    draw_centered(draw, title, max(78, height // 4), width, load_font(max(30, min(width, height) // 10), True), PALETTE["text"])
    draw_centered(draw, asset_id, max(130, height // 2), width, load_font(28), PALETTE["muted"])
    draw_centered(draw, f"{width} x {height}", height - 72, width, load_font(22), PALETTE["muted"])


def draw_character(draw: ImageDraw.ImageDraw, width: int, height: int, _font) -> None:
    draw_common(draw, width, height, "character_01", "CHARACTER 01")
    draw.rectangle((80, 310, width - 80, 390), fill=PALETTE["panel"], outline=PALETTE["line"], width=2)
    draw_centered(draw, "TEXT-ONLY CHARACTER SLOT", 335, width, load_font(18, True), PALETTE["text"])


def draw_map(draw: ImageDraw.ImageDraw, width: int, height: int, _font) -> None:
    draw_frame(draw, width, height)
    draw_centered(draw, "PLACEHOLDER MAP 01", 28, width, load_font(42, True), PALETTE["text"])
    for x in range(80, width - 79, 160):
        draw.line((x, 110, x, height - 80), fill=PALETTE["line"], width=1)
    for y in range(110, height - 79, 110):
        draw.line((80, y, width - 80, y), fill=PALETTE["line"], width=1)
    stages = ((190, 210, "STAGE 01"), (530, 420, "STAGE 02"), (900, 235, "STAGE 03"))
    for x, y, label in stages:
        draw.rectangle((x, y, x + 190, y + 72), fill=PALETTE["panel"], outline=PALETTE["accent"], width=3)
        draw.text((x + 28, y + 22), label, font=load_font(22, True), fill=PALETTE["text"])
    draw_centered(draw, "map_01 / 1280 x 720 / TEXT LAYOUT ONLY", height - 54, width, load_font(20), PALETTE["muted"])


def draw_event_cg(draw: ImageDraw.ImageDraw, width: int, height: int, _font) -> None:
    draw_common(draw, width, height, "event_cg_01", "EVENT CG 01")
    draw_centered(draw, "SQUARE EVENT IMAGE SLOT", height // 2 + 90, width, load_font(24, True), PALETTE["text"])


def draw_cutin(draw: ImageDraw.ImageDraw, width: int, height: int, _font) -> None:
    draw_frame(draw, width, height)
    draw.rectangle((40, 72, width - 40, height - 72), fill=PALETTE["panel"], outline=PALETTE["accent"], width=3)
    draw_centered(draw, "CUT-IN 01", 108, width, load_font(68, True), PALETTE["text"])
    draw_centered(draw, "PLACEHOLDER / ANIMATED BY GODOT", 220, width, load_font(28), PALETTE["accent"])
    draw_centered(draw, "cutin_01 / 1280 x 360", height - 48, width, load_font(18), PALETTE["muted"])


ASSETS: dict[str, tuple[int, int, str, AssetDrawer]] = {
    "character_01": (512, 512, "Character display placeholder", draw_character),
    "map_01": (1280, 720, "World map placeholder", draw_map),
    "event_cg_01": (768, 768, "Square event CG placeholder", draw_event_cg),
    "cutin_01": (1280, 360, "Battle cut-in placeholder", draw_cutin),
}


def sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as stream:
        for chunk in iter(lambda: stream.read(65536), b""):
            digest.update(chunk)
    return digest.hexdigest()


def generate(output: Path, selected: list[str]) -> list[dict[str, object]]:
    output.mkdir(parents=True, exist_ok=True)
    manifest_assets: list[dict[str, object]] = []
    for asset_id in selected:
        width, height, purpose, drawer = ASSETS[asset_id]
        image = Image.new("RGB", (width, height), PALETTE["background"])
        draw = ImageDraw.Draw(image)
        drawer(draw, width, height, load_font(20))
        path = output / f"{asset_id}.png"
        image.save(path, format="PNG", optimize=False, compress_level=9)
        manifest_assets.append(
            {
                "id": asset_id,
                "file": path.name,
                "width": width,
                "height": height,
                "purpose": purpose,
                "sha256": sha256(path),
            }
        )
        print(path)
    return manifest_assets


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output", type=Path, default=Path("assets/placeholders/generated"))
    parser.add_argument("--only", nargs="*", choices=sorted(ASSETS), default=sorted(ASSETS))
    args = parser.parse_args()

    selected = list(dict.fromkeys(args.only))
    assets = generate(args.output, selected)
    manifest = {
        "version": 1,
        "generator": "Pillow",
        "aiImageEngineUsed": False,
        "textFirstPlaceholders": True,
        "assets": assets,
    }
    manifest_path = args.output / "placeholder_manifest.json"
    manifest_path.write_text(json.dumps(manifest, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(manifest_path)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
