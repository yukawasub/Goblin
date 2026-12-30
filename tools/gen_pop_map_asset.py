# -*- coding: utf-8 -*-
"""Import the approved pop world-map art into the game assets.

Source (AI-generated webp, outside the repo):
  ~/workspace/game-dev/goblin/cell-art/
    media-generation-bright-pop-colorful-fantasy-wo-0-8d6ae5a1-*.webp
  Bright pop fantasy map: blue sky, vivid green farmland west, orange-roof
  town in the centre, fortress on the northern cliff, white/gold castle
  with pink roofs in the east. Approved mock:
  docs/verification/ui-mock-2026-12-30/ref_mock_3_map.png (map_v2.py).

Output:
  assets/generated/backgrounds/world_map_pop.png  (1672x941)
  Registered in content/game_data.json as asset id "world_map_pop" and
  selected via settings.worldMapImageId. The 1672 width matches the
  previous kingdom map so the regression harness size check still holds.

Run:  python3 tools/gen_pop_map_asset.py
"""
import glob
import os

from PIL import Image

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC_DIR = os.path.expanduser("~/workspace/game-dev/goblin/cell-art")
OUT = os.path.join(REPO, "assets", "generated", "backgrounds", "world_map_pop.png")
TARGET_SIZE = (1672, 941)


def main() -> None:
    candidates = sorted(
        glob.glob(os.path.join(SRC_DIR, "media-generation-bright-pop-colorful-fantasy-wo-*.webp"))
    )
    if not candidates:
        raise SystemExit("source webp not found in %s" % SRC_DIR)
    src = candidates[0]
    image = Image.open(src).convert("RGB")
    image = image.resize(TARGET_SIZE, Image.LANCZOS)
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    image.save(OUT)
    print("wrote %s (%dx%d) from %s" % (OUT, TARGET_SIZE[0], TARGET_SIZE[1], src))


if __name__ == "__main__":
    main()
