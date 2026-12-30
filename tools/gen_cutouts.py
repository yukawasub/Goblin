# -*- coding: utf-8 -*-
"""Generate transparent full-body cutouts of the 13 captured (frightened)
character portraits, and register them in content/game_data.json.

Method (same as the approved mock, nest_v7.py): a pixel counts as
background when every channel is above THRESHOLD; connected components
of that near-white mask that touch the image border are removed. The
alpha edge is feathered by 1px and lightly despilled so no white halo
remains. Characters whose white clothing / white hair is close to the
threshold can be tuned per asset id in THRESHOLD_OVERRIDES.

For every character in game_data.json this writes
    assets/generated/characters/<captured stem>_cutout.png
and adds (idempotently) an asset entry "<capturedImageId>_cutout" so the
game can load it through DataStore.load_texture().

Run:  python3 tools/gen_cutouts.py
"""
import json
import os
import numpy as np
from PIL import Image
from scipy import ndimage

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DATA_PATH = os.path.join(REPO, "content", "game_data.json")

DEFAULT_THRESHOLD = 238
# Per-asset threshold overrides, tuned after visual QA (higher = only
# purer white is treated as background, protecting pale hair/clothing).
THRESHOLD_OVERRIDES = {
    "sister_adult_frightened": 246,          # silver-white hair and veil
    "campaign_princess_frightened": 244,     # pale dress / light hair
    "campaign_mage_frightened": 242,         # white robe trims
}


def cutout(image, threshold):
    arr = np.asarray(image.convert("RGB")).astype(np.int16)
    near_white = (
        (arr[:, :, 0] > threshold)
        & (arr[:, :, 1] > threshold)
        & (arr[:, :, 2] > threshold)
    )
    structure = np.array([[0, 1, 0], [1, 1, 1], [0, 1, 0]])
    labels, count = ndimage.label(near_white, structure=structure)
    if count == 0:
        return image.convert("RGBA")
    border_labels = set()
    border_labels.update(np.unique(labels[0, :]))
    border_labels.update(np.unique(labels[-1, :]))
    border_labels.update(np.unique(labels[:, 0]))
    border_labels.update(np.unique(labels[:, -1]))
    border_labels.discard(0)
    background = np.isin(labels, list(border_labels))
    alpha = np.where(background, 0.0, 255.0)
    # 1px feather
    alpha = ndimage.gaussian_filter(alpha, sigma=0.7)
    alpha = np.clip(alpha, 0, 255)
    # Light despill: pull semi-transparent edge pixels away from white.
    rgb = np.asarray(image.convert("RGB")).astype(np.float32)
    a = (alpha / 255.0)[..., None]
    despilled = np.where(
        a > 0.01, np.clip((rgb - (1.0 - a) * 255.0) / np.maximum(a, 0.01), 0, 255), rgb
    )
    out = np.dstack([despilled, alpha[..., None]]).astype(np.uint8)
    return Image.fromarray(out, "RGBA")


def main():
    with open(DATA_PATH, encoding="utf-8") as fh:
        data = json.load(fh)
    assets = {a["id"]: a for a in data["assets"]}
    changed = False
    for character in data["characters"]:
        presentation = character.get("presentation", {})
        captured_id = presentation.get(
            "capturedImageId", character.get("capturedImageId", "")
        )
        if not captured_id or captured_id not in assets:
            print("SKIP", character.get("id"), "no captured asset", captured_id)
            continue
        src_rel = assets[captured_id]["path"]
        src_path = os.path.join(REPO, src_rel)
        stem = os.path.splitext(os.path.basename(src_rel))[0]
        out_rel = os.path.join(os.path.dirname(src_rel), stem + "_cutout.png")
        out_path = os.path.join(REPO, out_rel)
        threshold = THRESHOLD_OVERRIDES.get(captured_id, DEFAULT_THRESHOLD)
        result = cutout(Image.open(src_path), threshold)
        result.save(out_path)
        opaque = float((np.asarray(result)[:, :, 3] > 128).mean())
        print(
            "%s -> %s (threshold %d, opaque %.1f%%)"
            % (captured_id, out_rel, threshold, opaque * 100.0)
        )
        cutout_id = captured_id + "_cutout"
        if cutout_id not in assets:
            entry = {
                "id": cutout_id,
                "displayName": assets[captured_id].get("displayName", "") + "・透過",
                "type": "character",
                "path": out_rel.replace(os.sep, "/"),
                "width": result.width,
                "height": result.height,
                "alt": assets[captured_id].get("alt", ""),
            }
            data["assets"].append(entry)
            assets[cutout_id] = entry
            changed = True
    if changed:
        with open(DATA_PATH, "w", encoding="utf-8") as fh:
            json.dump(data, fh, ensure_ascii=False, indent=2)
            fh.write("\n")
        print("game_data.json updated with cutout assets")
    else:
        print("game_data.json unchanged (cutout assets already registered)")


if __name__ == "__main__":
    main()
