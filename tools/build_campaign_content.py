"""Build the canonical campaign JSON from compact, reviewable definitions.

This intentionally keeps campaign progression in data instead of GDScript.
Run from the project root with the bundled Python runtime.
"""
from __future__ import annotations

import json
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CONTENT_PATH = ROOT / "content" / "game_data.json"


CHARACTERS = [
    ("village_girl_01", "村娘1", "village_adult_frightened"),
    ("village_girl_02", "村娘2", "village_adult_02"),
    ("village_girl_03", "村娘3", "campaign_village_03"),
    ("adventurer_apprentice", "冒険者見習い", "apprentice_adventurer_adult"),
    ("mage_apprentice", "魔法使い見習い", "campaign_mage_apprentice"),
    ("town_girl_01", "街娘1", "town_adult"),
    ("town_girl_02", "街娘2", "campaign_town_02"),
    ("tavern_hostess", "酒場の看板娘", "campaign_tavern_hostess"),
    ("swordswoman", "剣士", "adventurer_adult"),
    ("archer", "弓使い", "campaign_archer"),
    ("mage", "魔法使い", "campaign_mage"),
    ("sister", "シスター", "sister_adult"),
    ("thief", "シーフ", "campaign_thief"),
    ("maid", "メイド", "campaign_maid"),
    ("noble_lady", "令嬢", "campaign_noble_lady"),
    ("knight", "騎士", "campaign_knight"),
    ("princess", "お姫様", "campaign_princess"),
]


STAGES = [
    ("stage_frontier_village", "辺境の村", "village", {"type": "flag", "id": "tutorial_completed", "value": True}, 1, (210, 475)),
    ("stage_thriving_town", "栄えた街", "town", {"type": "flag", "id": "dispatch_found_town", "value": True}, 2, (430, 375)),
    ("stage_noble_mansion", "貴族の屋敷", "mansion", {"type": "flag", "id": "dispatch_found_mansion", "value": True}, 3, (575, 220)),
    ("stage_dungeon", "ダンジョン", "dungeon", {"type": "flag", "id": "dispatch_found_dungeon", "value": True}, 3, (700, 480)),
    ("stage_chapel", "礼拝堂", "chapel", {"type": "ability", "id": "ability_barrier_break"}, 4, (760, 250)),
    ("stage_castle_town", "城下町", "castle_town", {"type": "ability", "id": "ability_hacking"}, 5, (930, 390)),
    ("stage_castle", "城", "castle", {"type": "character_captured", "id": "knight"}, 6, (1080, 185)),
]


NEW_ASSETS = [
    ("campaign_village_03", "村娘3", "character", "assets/generated/characters/campaign/village_03.png", 1024, 1536),
    ("campaign_mage_apprentice", "魔法使い見習い", "character", "assets/generated/characters/campaign/mage_apprentice.png", 1024, 1536),
    ("campaign_town_02", "街娘2", "character", "assets/generated/characters/campaign/town_02.png", 1024, 1536),
    ("campaign_tavern_hostess", "酒場の看板娘", "character", "assets/generated/characters/campaign/tavern_hostess.png", 1024, 1536),
    ("campaign_archer", "弓使い", "character", "assets/generated/characters/campaign/archer.png", 1024, 1536),
    ("campaign_mage", "魔法使い", "character", "assets/generated/characters/campaign/mage.png", 1024, 1536),
    ("campaign_thief", "シーフ", "character", "assets/generated/characters/campaign/thief.png", 1024, 1536),
    ("campaign_maid", "メイド", "character", "assets/generated/characters/campaign/maid.png", 1024, 1536),
    ("campaign_noble_lady", "令嬢", "character", "assets/generated/characters/campaign/noble_lady.png", 1024, 1536),
    ("campaign_knight", "騎士", "character", "assets/generated/characters/campaign/knight.png", 1024, 1536),
    ("campaign_princess", "お姫様", "character", "assets/generated/characters/campaign/princess.png", 1024, 1536),
]
for prefix, label in (("mansion", "貴族の屋敷"), ("castle_town", "城下町")):
    for progress in range(1, 4):
        NEW_ASSETS.append((
            f"{prefix}_progress_{progress}", f"{label}・探索進度{progress}", "map",
            f"assets/generated/backgrounds/campaign/{prefix}_progress_{progress}.png", 1672, 941,
        ))


def asset(item: tuple) -> dict:
    asset_id, name, kind, path, width, height = item
    return {"id": asset_id, "displayName": name, "type": kind, "path": path, "width": width, "height": height, "alt": name}


def condition_stats() -> dict:
    return {key: {"initial": 0, "max": 100, "baseState": "normal", "maxState": f"{key}_max"} for key in ("ze", "kai", "hara")}


def event(event_id: str, name: str, event_type: str = "scenario", character_id: str = "", image_id: str = "event_cg_01", text: str = "") -> dict:
    result = {
        "id": event_id, "displayName": name, "type": event_type,
        "nodes": [{"id": "node_01", "speaker": "システム", "speakerImageId": image_id, "text": text or name, "eventCgId": image_id}],
    }
    if character_id:
        result["characterId"] = character_id
        result["condition"] = {"type": "character_captured", "id": character_id}
        result["effects"] = {"conditionDeltas": {"ze": 0, "kai": 0, "hara": 0}}
    return result


def build_character(character_id: str, name: str, image_id: str) -> tuple[dict, list[dict]]:
    events: list[dict] = []
    actions = []
    event_ids = []
    variants = {
        "default": ("通常", {"ze": 0, "kai": 0, "hara": 0}),
        "zeMax": ("ZE最大", {"ze": 0, "kai": 0, "hara": 0}),
        "kaiMax": ("KAI最大", {"ze": 0, "kai": 0, "hara": 0}),
    }
    action_specs = [
        ("action_a", "行動A・対話", {"ze": 30, "kai": 10, "hara": 10}),
        ("action_b", "行動B・訓練", {"ze": 10, "kai": 30, "hara": 12}),
        ("action_c", "行動C・生活支援", {"ze": 12, "kai": 12, "hara": 35}),
    ]
    for action_id, action_name, base_delta in action_specs:
        action = {"id": action_id, "displayName": action_name}
        for variant, (variant_name, _) in variants.items():
            event_id = f"room_{character_id}_{action_id}_{variant.lower()}"
            delta = dict(base_delta)
            if variant == "zeMax":
                delta["ze"] = 0
                delta["kai"] += 8
            elif variant == "kaiMax":
                delta["kai"] = 0
                delta["ze"] += 8
            action[variant] = {"eventId": event_id, "conditionDeltas": delta}
            events.append(event(event_id, f"{name}・{action_name}・{variant_name}", "character_event", character_id, image_id, f"{name}の{action_name}が{variant_name}状態に応じて進行した。"))
            event_ids.append(event_id)
        actions.append(action)
    hara_event_id = f"hara_max_{character_id}"
    granted = []
    unit_id = "goblin_normal"
    count = 1
    # The full mage is encountered inside the chapel, so the earlier apprentice
    # must be the barrier-break source to avoid a circular unlock dependency.
    if character_id == "mage_apprentice":
        granted, unit_id, count = ["ability_barrier_break"], "goblin_barrier_breaker", 2
    elif character_id == "thief":
        granted, unit_id, count = ["ability_hacking"], "goblin_hacker", 2
    events.append(event(hara_event_id, f"{name}・HARA MAXイベント", "character_event", character_id, image_id, f"{name}のHARA値が最大になり、Unit Generation Eventが発生した。"))
    event_ids.append(hara_event_id)
    character = {
        "id": character_id, "displayName": name, "characterType": "recruitable_character",
        "imageId": image_id, "battleImageId": image_id, "damagedBattleImageId": image_id, "cutinImageId": image_id,
        "level": 1, "stats": {"hp": 36, "attack": 4, "defense": 1, "speed": 4},
        "traits": ["special_trait"] if granted else [], "hasSpecialAbility": bool(granted), "abilityIds": granted,
        "eventIds": event_ids, "conditionStats": condition_stats(), "characterActions": actions,
        "haraGeneration": {"delayTurns": 1, "maxEventId": hara_event_id, "unitId": unit_id, "count": count, "grantedAbilityIds": granted, "resetValue": 0},
        "progression": {"interactionThreshold": 2, "growthThreshold": 2, "growthAdvanceTrigger": "turn_end", "generatedUnitId": unit_id, "generatedCount": count, "repeatPolicy": "repeatable"},
        "presentation": {"standingImageId": image_id, "battleImageId": image_id, "halfHpImageId": image_id, "cutinImageId": image_id},
        "eventScenes": [{"id": f"scene_{event_id}", "eventId": event_id, "displayName": next(e["displayName"] for e in events if e["id"] == event_id), "eventImageId": image_id, "lines": [{"speaker": name, "speakerImageId": image_id, "text": next(e["nodes"][0]["text"] for e in events if e["id"] == event_id)}]} for event_id in event_ids],
        "encounter": {"enabled": False, "stageId": "", "condition": {}, "eventId": "", "battleId": ""},
    }
    return character, events


def battle(battle_id: str, name: str, character_id: str, background_id: str, *, fixed_loss: bool = False, recruitable: bool = True) -> dict:
    return {
        "id": battle_id, "displayName": name, "enemyCharacterId": character_id,
        "fixedLoss": fixed_loss, "recruitable": recruitable,
        "enemyHp": 80 if fixed_loss else 36, "enemyAttack": 25 if fixed_loss else 4,
        "playerDamageMultiplier": 0.1 if fixed_loss else 1.0,
        "fixedLossAfterEnemyAttacks": 2 if fixed_loss else 0,
        "foodReward": 0 if fixed_loss else 6, "cutinThreshold": 0.5,
        "backgroundImageId": background_id, "effectId": "battle_effect_basic_hit",
    }


def encounter(event_id: str, name: str, stage_id: str, progress: int, character_id: str, battle_id: str, priority: int = 100, condition: dict | None = None) -> dict:
    terms = [{"type": "stage_progress", "id": stage_id, "value": progress}, {"not": {"type": "character_captured", "id": character_id}}]
    if condition:
        terms.append(condition)
    return {
        "id": event_id, "displayName": name, "stageId": stage_id, "eventType": "character_encounter", "priority": priority, "once": True,
        "condition": {"all": terms}, "eventId": f"event_{event_id}", "battleId": battle_id, "characterId": character_id,
    }


def main() -> None:
    old = json.loads(CONTENT_PATH.read_text(encoding="utf-8"))
    old_asset_ids = {item["id"] for item in old["assets"]}
    assets = list(old["assets"])
    assets.extend(asset(item) for item in NEW_ASSETS if item[0] not in old_asset_ids)

    characters, events = [], []
    for row in CHARACTERS:
        character, owned_events = build_character(*row)
        characters.append(character)
        events.extend(owned_events)

    scenario_events = [
        event("event_intro", "冒頭", text="目を覚ますと最弱種のゴブリンになっていた。国を征服するため勢力を築く。"),
        event("event_tutorial_defeat", "戦闘チュートリアル・敗北", image_id="adventurer_adult", text="剣士への攻撃はほとんど通らず、二撃で敗走した。"),
        event("event_village_found", "敗走中の遭遇", image_id="village_adult_frightened", text="敗走中、怯えた村娘1と遭遇した。"),
        event("event_village_captured", "村娘1の加入", image_id="village_adult_damaged", text="村娘1との戦闘に勝利し、Character Roomへ迎えた。"),
        event("event_turn_tutorial", "ターン制チュートリアル", text="巣穴で行動し、ターン終了またはバトル勝利でResultへ進む。まず村娘1のCharacter Eventを実行する。"),
        event("event_rumor_tavern", "酒場の看板娘の噂", image_id="npc_rumor_scene", text="街人の会話から酒場の看板娘の居場所を知った。"),
        event("event_info_noble_lady", "令嬢の居場所", image_id="npc_rumor_scene", text="屋敷の人間から令嬢の居場所を聞き出した。"),
        event("event_dispatch_found_town", "派遣報告・街発見", text="部下が新しい街を見つけた。栄えた街が開放された。"),
        event("event_dispatch_found_mansion", "派遣報告・屋敷発見", text="部下が貴族の屋敷を見つけた。"),
        event("event_dispatch_found_dungeon", "派遣報告・ダンジョン発見", text="部下がダンジョンを見つけた。"),
        event("event_ending", "通常エンディング", image_id="campaign_princess", text="お姫様を迎え、王国攻略を達成した。"),
        event("event_ending_all_hara_max", "全員HARA MAXエンディング", image_id="campaign_princess", text="全員のHARA MAX履歴を達成して王国攻略を完遂した。"),
    ]
    events.extend(scenario_events)

    exploration_events = [
        encounter("encounter_village_03", "村娘3と遭遇", "stage_frontier_village", 1, "village_girl_03", "battle_village_03"),
        encounter("encounter_town_02", "街娘2と遭遇", "stage_thriving_town", 0, "town_girl_02", "battle_town_02"),
        {"id": "rumor_tavern", "displayName": "看板娘の噂", "stageId": "stage_thriving_town", "eventType": "npc_conversation", "priority": 110, "once": True, "condition": {"all": [{"type": "stage_progress", "id": "stage_thriving_town", "value": 1}, {"not": {"type": "information", "id": "info_tavern_hostess"}}]}, "eventId": "event_rumor_tavern", "informationId": "info_tavern_hostess"},
        encounter("encounter_tavern", "酒場の看板娘と遭遇", "stage_thriving_town", 1, "tavern_hostess", "battle_tavern_hostess", 100, {"type": "information", "id": "info_tavern_hostess"}),
        encounter("encounter_swordswoman", "剣士と再戦", "stage_thriving_town", 2, "swordswoman", "battle_swordswoman"),
        encounter("encounter_maid", "メイドと遭遇", "stage_noble_mansion", 0, "maid", "battle_maid"),
        {"id": "info_noble_lady", "displayName": "令嬢の居場所を聞く", "stageId": "stage_noble_mansion", "eventType": "npc_conversation", "priority": 110, "once": True, "condition": {"all": [{"type": "stage_progress", "id": "stage_noble_mansion", "value": 1}, {"not": {"type": "information", "id": "info_noble_lady_location"}}]}, "eventId": "event_info_noble_lady", "informationId": "info_noble_lady_location"},
        encounter("encounter_noble_lady", "令嬢と遭遇", "stage_noble_mansion", 2, "noble_lady", "battle_noble_lady", 100, {"type": "information", "id": "info_noble_lady_location"}),
        encounter("encounter_mage_apprentice", "魔法使い見習いと遭遇", "stage_dungeon", 0, "mage_apprentice", "battle_mage_apprentice"),
        encounter("encounter_archer", "弓使いと遭遇", "stage_dungeon", 1, "archer", "battle_archer"),
        encounter("encounter_thief", "シーフと遭遇", "stage_dungeon", 2, "thief", "battle_thief"),
        encounter("encounter_mage", "魔法使いと遭遇", "stage_chapel", 0, "mage", "battle_mage"),
        encounter("encounter_sister", "シスターと遭遇", "stage_chapel", 2, "sister", "battle_sister"),
        encounter("encounter_knight", "騎士と遭遇", "stage_castle_town", 0, "knight", "battle_knight"),
        encounter("encounter_princess", "お姫様と遭遇", "stage_castle", 0, "princess", "battle_princess"),
    ]
    for item in exploration_events:
        if item["eventType"] == "character_encounter":
            image_id = next(image for cid, _, image in CHARACTERS if cid == item["characterId"])
            events.append(event(item["eventId"], item["displayName"], image_id=image_id, text=f"{item['displayName']}。戦闘が始まる。"))

    stage_defs = []
    for stage_id, name, prefix, unlock, difficulty, position in STAGES:
        image_prefix = prefix
        stage = {
            "id": stage_id, "displayName": name, "mapImageId": f"{image_prefix}_progress_1",
            "progressImageIds": [f"{image_prefix}_progress_{i}" for i in range(1, 4)],
            "position": {"x": position[0], "y": position[1]}, "difficulty": difficulty,
            "unlockCondition": unlock, "exploreReward": {"food": 4 + difficulty}, "clearProgress": 2,
            "advanceLocks": [],
        }
        if stage_id == "stage_noble_mansion":
            stage["advanceLocks"] = [{"fromProgress": 1, "condition": {"type": "information", "id": "info_noble_lady_location"}, "message": "令嬢の居場所を聞き出す必要がある。"}]
        if stage_id == "stage_chapel":
            stage["advanceLocks"] = [{"fromProgress": 1, "condition": {"type": "character_captured", "id": "mage"}, "message": "魔法使いに勝利しないと先へ進めない。"}]
        stage_defs.append(stage)

    battles = [
        battle("battle_tutorial_swordswoman", "剣士戦・敗北チュートリアル", "swordswoman", "village_progress_1", fixed_loss=True, recruitable=False),
        battle("battle_tutorial_village_01", "村娘1戦", "village_girl_01", "village_progress_1"),
    ]
    battle_specs = [
        ("village_03", "村娘3", "village_girl_03", "village_progress_2"),
        ("town_02", "街娘2", "town_girl_02", "town_progress_1"),
        ("tavern_hostess", "酒場の看板娘", "tavern_hostess", "town_progress_2"),
        ("swordswoman", "剣士", "swordswoman", "town_progress_3"),
        ("maid", "メイド", "maid", "mansion_progress_1"),
        ("noble_lady", "令嬢", "noble_lady", "mansion_progress_3"),
        ("mage_apprentice", "魔法使い見習い", "mage_apprentice", "dungeon_progress_1"),
        ("archer", "弓使い", "archer", "dungeon_progress_2"),
        ("thief", "シーフ", "thief", "dungeon_progress_3"),
        ("mage", "魔法使い", "mage", "chapel_progress_1"),
        ("sister", "シスター", "sister", "chapel_progress_3"),
        ("knight", "騎士", "knight", "castle_town_progress_1"),
        ("princess", "お姫様", "princess", "castle_progress_1"),
    ]
    battles.extend(battle(f"battle_{slug}", f"{name}戦", cid, bg) for slug, name, cid, bg in battle_specs)

    data = {
        "meta": {"schemaVersion": 3, "contentVersion": "2.0.0", "updatedAt": "2026-08-14T23:00:00+09:00"},
        "settings": dict(old["settings"], clearCharacterId="princess", endingEventId="event_ending", allHaraMaxEndingEventId="event_ending_all_hara_max"),
        "assets": assets,
        "characters": characters,
        "events": events,
        "dispatchCharacters": [
            {"id": "dispatch_village_02", "displayName": "1回目・村娘2", "dispatchCount": 1, "characterId": "village_girl_02", "reportText": "村娘2を連れ帰った。"},
            {"id": "dispatch_town", "displayName": "3回目・栄えた街発見", "dispatchCount": 3, "flagId": "dispatch_found_town", "eventId": "event_dispatch_found_town", "reportText": "新しい街を発見した。"},
            {"id": "dispatch_town_01", "displayName": "4回目・街娘1", "dispatchCount": 4, "characterId": "town_girl_01", "reportText": "街娘1を連れ帰った。"},
            {"id": "dispatch_mansion", "displayName": "7回目・屋敷発見", "dispatchCount": 7, "flagId": "dispatch_found_mansion", "eventId": "event_dispatch_found_mansion", "reportText": "貴族の屋敷を発見した。"},
            {"id": "dispatch_apprentice", "displayName": "8回目・冒険者見習い", "dispatchCount": 8, "characterId": "adventurer_apprentice", "reportText": "冒険者見習いを連れ帰った。"},
            {"id": "dispatch_dungeon", "displayName": "10回目・ダンジョン発見", "dispatchCount": 10, "flagId": "dispatch_found_dungeon", "eventId": "event_dispatch_found_dungeon", "reportText": "ダンジョンを発見した。"},
        ],
        "explorationEvents": exploration_events,
        "stages": stage_defs,
        "items": old.get("items", []),
        "abilities": [
            {"id": "ability_barrier_break", "displayName": "結界破り", "imageId": "character_01", "description": "礼拝堂の結界を破る特殊能力。", "effect": {"type": "stage_unlock", "stageId": "stage_chapel"}},
            {"id": "ability_hacking", "displayName": "ハッキング", "imageId": "character_01", "description": "城下町の警備機構を突破する特殊能力。", "effect": {"type": "stage_unlock", "stageId": "stage_castle_town"}},
        ],
        "goblinUnits": [
            {"id": "goblin_normal", "displayName": "通常ゴブリン", "unitType": "normal", "imageId": "character_01", "hpPerGoblin": 5, "attackPerGoblin": 2, "abilityIds": []},
            {"id": "goblin_barrier_breaker", "displayName": "結界破りゴブリン", "unitType": "special", "imageId": "character_01", "hpPerGoblin": 6, "attackPerGoblin": 3, "abilityIds": ["ability_barrier_break"]},
            {"id": "goblin_hacker", "displayName": "ハッキングゴブリン", "unitType": "special", "imageId": "character_01", "hpPerGoblin": 6, "attackPerGoblin": 3, "abilityIds": ["ability_hacking"]},
        ],
        "battles": battles,
        "rooms": [{"id": f"room_holding_{i:02d}", "displayName": f"Character Room {i:02d}", "roomType": "holding_room", "initialState": "empty"} for i in range(1, 18)],
        "unitGenerationEvents": [
            {"id": "unit_generation_mage_apprentice", "displayName": "結界破りゴブリン生成", "sourceCharacterId": "mage_apprentice", "generationType": "special_unit_generation", "unitId": "goblin_barrier_breaker", "count": 2, "grantedAbilityIds": ["ability_barrier_break"]},
            {"id": "unit_generation_thief", "displayName": "ハッキングゴブリン生成", "sourceCharacterId": "thief", "generationType": "special_unit_generation", "unitId": "goblin_hacker", "count": 2, "grantedAbilityIds": ["ability_hacking"]},
        ],
    }
    CONTENT_PATH.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"Wrote {CONTENT_PATH}: {len(characters)} characters, {len(stage_defs)} stages, {len(events)} events")


if __name__ == "__main__":
    main()
