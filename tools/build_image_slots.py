#!/usr/bin/env python3
"""2027-01-01 画像スロット整備:
キャラごとに「犯され(じっくり) 導入/中盤/フィニッシュ」「孕ませ(全力種付け) 導入/中盤/フィニッシュ」
の6スロットを確定し、不足分は仮絵(プレースホルダ)を生成して登録する。
部屋イベント(78)と捕獲イベント(13)のノードへ 導入→中盤→フィニッシュ の流れで配線し、
eventScenes ミラーも scene_from_event で再生成して整合させる。

Run: python3 tools/build_image_slots.py
"""
from __future__ import annotations

import json
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "admin"))
from server import scene_from_event  # noqa: E402

DATA_FILE = ROOT / "content" / "game_data.json"
CG_DIR = ROOT / "assets" / "generated" / "cg"
FONT_BOLD = ROOT / "assets" / "fonts" / "ZenOldMincho-Bold.ttf"
FONT_REG = ROOT / "assets" / "fonts" / "ZenOldMincho-Regular.ttf"
W, H = 1024, 640

# slot key -> (asset id template, label, presentation key)
SLOTS = [
    ("assault_intro", "cg_assault_intro_{cid}", "犯され導入（じっくり）", "assaultIntroImageId"),
    ("assault_mid", "cg_assault_{cid}", "犯され中盤（じっくり）", "assaultMidImageId"),
    ("assault_finish", "cg_assault_finish_{cid}", "犯されフィニッシュ（じっくり）", "assaultFinishImageId"),
    ("seed_intro", "cg_seed_intro_{cid}", "孕ませ導入（全力種付け）", "seedIntroImageId"),
    ("seed_mid", "cg_seed_mid_{cid}", "孕ませ中盤（全力種付け）", "seedMidImageId"),
    ("seed_finish", "cg_seed_finish_{cid}", "孕ませフィニッシュ（全力種付け）", "seedFinishImageId"),
]
# 流用: リタのフィニッシュ(じっくり)は既存の直接襲撃CGを使う
REUSE = {("village_girl_02", "assault_finish"): "cg_assault_direct_village_girl_02"}
# 新規アセットのファイル名テンプレート (asset id と同名で配置する)
NEW_SLOTS = {"assault_intro", "assault_finish", "seed_intro", "seed_mid", "seed_finish"}


def draw_placeholder(path: Path, char_name: str, label: str, asset_id: str) -> None:
    img = Image.new("RGB", (W, H), (22, 16, 26))
    px = img.load()
    # subtle vertical gradient + center glow
    for y in range(H):
        t = y / H
        for x in range(0, W, 4):
            glow = max(0.0, 1.0 - ((x - W / 2) ** 2 / (W * 0.42) ** 2 + (y - H / 2) ** 2 / (H * 0.62) ** 2))
            r = int(22 + 26 * glow + 6 * t)
            g = int(16 + 14 * glow + 3 * t)
            b = int(26 + 24 * glow + 8 * t)
            for dx in range(4):
                px[x + dx, y] = (r, g, b)
    d = ImageDraw.Draw(img)
    d.rectangle([18, 18, W - 19, H - 19], outline=(96, 74, 92), width=3)
    d.rectangle([30, 30, W - 31, H - 31], outline=(58, 44, 62), width=1)

    def centered(text: str, y: int, font: ImageFont.FreeTypeFont, fill) -> None:
        box = d.textbbox((0, 0), text, font=font)
        d.text(((W - (box[2] - box[0])) / 2 - box[0], y), text, font=font, fill=fill)

    f_name = ImageFont.truetype(str(FONT_BOLD), 54)
    f_kari = ImageFont.truetype(str(FONT_BOLD), 205)
    f_label = ImageFont.truetype(str(FONT_BOLD), 58)
    f_small = ImageFont.truetype(str(FONT_REG), 29)
    centered(char_name, 62, f_name, (236, 229, 211))
    centered("仮絵", 128, f_kari, (229, 139, 177))
    centered(label, 392, f_label, (236, 229, 211))
    centered(asset_id, 500, f_small, (154, 143, 163))
    centered("1024×640 プレースホルダ（PixAI制作後に差し替え）", 548, f_small, (120, 110, 132))
    path.parent.mkdir(parents=True, exist_ok=True)
    img.save(path, format="PNG")


def main() -> None:
    data = json.loads(DATA_FILE.read_text(encoding="utf-8"))
    assets = {a["id"]: a for a in data["assets"]}
    characters = {c["id"]: c for c in data["characters"]}
    events = {e["id"]: e for e in data["events"]}

    new_assets = 0
    placeholders = 0
    reused = 0
    slot_ids: dict[str, dict[str, str]] = {}

    for cid, char in characters.items():
        name = char.get("displayName", cid)
        slot_ids[cid] = {}
        presentation = char.setdefault("presentation", {})
        for key, template, label, pres_key in SLOTS:
            asset_id = REUSE.get((cid, key)) or template.format(cid=cid)
            slot_ids[cid][key] = asset_id
            presentation[pres_key] = asset_id
            if asset_id in assets:
                reused += 1
                continue
            assert key in NEW_SLOTS, f"unexpected missing asset for {key}"
            rel = f"assets/generated/cg/{asset_id}.png"
            draw_placeholder(ROOT / rel, name, label, asset_id)
            placeholders += 1
            asset = {
                "id": asset_id,
                "displayName": f"{name}・{label}CG",
                "type": "event_cg",
                "path": rel,
                "width": W,
                "height": H,
                "alt": f"{name}・{label}CG",
            }
            data["assets"].append(asset)
            assets[asset_id] = asset
            new_assets += 1

    # ---- 配線 ----
    wired_events = 0
    wired_nodes = 0
    for event in data["events"]:
        eid = event["id"]
        is_room = eid.startswith("room_")
        is_capture = eid.startswith("capture_")
        if not (is_room or is_capture):
            continue
        cid = event.get("characterId", "")
        if cid not in slot_ids:
            raise SystemExit(f"unknown characterId {cid} for {eid}")
        if is_capture:
            side = "assault"
        elif "_action_a_" in eid:
            side = "assault"
        elif "_action_b_" in eid:
            side = "seed"
        else:
            raise SystemExit(f"cannot classify event {eid}")
        nodes = event["nodes"]
        wf = [i for i, n in enumerate(nodes) if n.get("whiteFlash")]
        assert len(wf) == 1, f"{eid}: whiteFlash count {len(wf)}"
        w = wf[0]
        assert w >= 3, f"{eid}: whiteFlash too early at {w}"
        finish_id = slot_ids[cid][f"{side}_finish"]
        if eid.endswith("_ze_max"):
            finish_id = f"cg_ze_max_{cid}"  # 絶望値最大は専用CGを優先
        phase_ids = {}
        for i in range(len(nodes)):
            if i < w - 3:
                phase_ids[i] = slot_ids[cid][f"{side}_intro"]
            elif i < w:
                phase_ids[i] = slot_ids[cid][f"{side}_mid"]
            else:
                phase_ids[i] = finish_id
        for i, node in enumerate(nodes):
            node["eventCgId"] = phase_ids[i]
            wired_nodes += 1
        wired_events += 1

    # ---- eventScenes ミラーを再生成 ----
    wired_ids = {e["id"] for e in data["events"]
                 if e["id"].startswith("room_") or e["id"].startswith("capture_")}
    scenes_regen = 0
    for char in data["characters"]:
        scenes = char.get("eventScenes", [])
        for idx, scene in enumerate(scenes):
            if scene.get("eventId") in wired_ids:
                scenes[idx] = scene_from_event(events[scene["eventId"]])
                scenes_regen += 1

    DATA_FILE.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"new_assets={new_assets} placeholders={placeholders} reused_refs={reused}")
    print(f"wired_events={wired_events} wired_nodes={wired_nodes} scenes_regenerated={scenes_regen}")
    print(f"total_assets={len(data['assets'])}")


if __name__ == "__main__":
    main()
