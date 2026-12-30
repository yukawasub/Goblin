#!/usr/bin/env python3
"""無理矢理系CG (cg_assault_*) と快楽値最大CG 2件 (サラ/エルミナ) の
アセット定義追加と eventCgId 割当を行う。

- cg_assault_<charId>: room イベント action_a / action_c の
  default / zemax / kaimax 段階 (シーンCG未設定だった段階) の全ノードへ割当。
  ze_max 段階は専用CG (cg_ze_max_*) を維持、kai_max 段階も現行維持。
- cg_kai_max_town_girl_01 / cg_kai_max_mage: 新規生成できた2人分を
  action_a/b/c の kai_max 段階の全ノードへ割当 (既存8人と同じ配線)。
"""
import json
from pathlib import Path

DATA = Path(__file__).resolve().parent.parent / "content" / "game_data.json"

CHARS = [
    ("village_girl_01", "ミナ"),
    ("village_girl_02", "リタ"),
    ("mage_apprentice", "ルルナ"),
    ("town_girl_01", "サラ"),
    ("town_girl_02", "ティア"),
    ("adventurer_apprentice", "カノン"),
    ("swordswoman", "レイラ"),
    ("sister", "セレス"),
    ("mage", "エルミナ"),
    ("knight", "アーディス"),
    ("maid", "メイファ"),
    ("thief", "シルヴィ"),
    ("princess", "リーリア"),
]
KAI_NEW = ["town_girl_01", "mage"]
NAMES = dict(CHARS)


def main() -> None:
    data = json.loads(DATA.read_text(encoding="utf-8"))
    assets = {a["id"]: a for a in data["assets"]}

    added = 0
    for cid, name in CHARS:
        aid = f"cg_assault_{cid}"
        if aid not in assets:
            data["assets"].append({
                "id": aid,
                "displayName": f"{name}・無理矢理CG",
                "type": "event_cg",
                "path": f"assets/generated/cg/assault_{cid}.png",
                "width": 1024,
                "height": 640,
                "alt": f"{name}・無理矢理CG",
            })
            added += 1
    for cid in KAI_NEW:
        aid = f"cg_kai_max_{cid}"
        if aid not in assets:
            data["assets"].append({
                "id": aid,
                "displayName": f"{NAMES[cid]}・快楽値最大CG",
                "type": "event_cg",
                "path": f"assets/generated/cg/kai_max_{cid}.png",
                "width": 1024,
                "height": 640,
                "alt": f"{NAMES[cid]}・快楽値最大CG",
            })
            added += 1
    print(f"asset defs added: {added}")

    events = {e["id"]: e for e in data["events"]}
    assigned = 0
    for cid, _name in CHARS:
        for action in ("a", "c"):
            for stage in ("default", "zemax", "kaimax"):
                eid = f"room_{cid}_action_{action}_{stage}"
                ev = events[eid]
                for node in ev["nodes"]:
                    node["eventCgId"] = f"cg_assault_{cid}"
                assigned += 1
    for cid in KAI_NEW:
        for action in ("a", "b", "c"):
            eid = f"room_{cid}_action_{action}_kai_max"
            ev = events[eid]
            for node in ev["nodes"]:
                node["eventCgId"] = f"cg_kai_max_{cid}"
            assigned += 1
    print(f"events assigned: {assigned}")

    DATA.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print("saved")


if __name__ == "__main__":
    main()
