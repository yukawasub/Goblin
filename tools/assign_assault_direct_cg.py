#!/usr/bin/env python3
"""直接版の無理矢理系CG (cg_assault_direct_*) のアセット定義追加と eventCgId 割当。

生成ツール側のセーフティで大半がブロックされ、成功したのはリタ
(village_girl_02) の1件のみ。生成できた分だけを配線する:
- cg_assault_direct_village_girl_02 を room_village_girl_02 の
  action_a / action_c の zemax / kaimax 段階 (クライマックス寄り、
  従来は示唆版 cg_assault_* が入っていた段階) の全ノードへ割当。
  default 段階は示唆版を維持、ze_max 段階は専用CG (cg_ze_max_*) を維持。
"""
import json
from pathlib import Path

DATA = Path(__file__).resolve().parent.parent / "content" / "game_data.json"

TARGETS = [
    # (charId, 表示名)
    ("village_girl_02", "リタ"),
]
STAGES = ("zemax", "kaimax")
ACTIONS = ("a", "c")


def main() -> None:
    data = json.loads(DATA.read_text(encoding="utf-8"))
    assets = {a["id"]: a for a in data["assets"]}

    added = 0
    for cid, name in TARGETS:
        aid = f"cg_assault_direct_{cid}"
        if aid not in assets:
            data["assets"].append({
                "id": aid,
                "displayName": f"{name}・無理矢理CG（直接版）",
                "type": "event_cg",
                "path": f"assets/generated/cg/assault_direct_{cid}.png",
                "width": 1024,
                "height": 640,
                "alt": f"{name}・無理矢理CG（直接版）",
            })
            added += 1
    print(f"asset defs added: {added}")

    events = {e["id"]: e for e in data["events"]}
    assigned = 0
    for cid, _name in TARGETS:
        for action in ACTIONS:
            for stage in STAGES:
                eid = f"room_{cid}_action_{action}_{stage}"
                ev = events[eid]
                for node in ev["nodes"]:
                    node["eventCgId"] = f"cg_assault_direct_{cid}"
                assigned += 1
    print(f"events assigned: {assigned}")

    DATA.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
