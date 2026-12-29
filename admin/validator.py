from __future__ import annotations

import math
import re
from pathlib import Path
from typing import Any

ID_PATTERN = re.compile(r"^[a-z0-9_]+$")
ENTITY_KEYS = (
    "assets",
    "characters",
    "events",
    "dispatchCharacters",
    "explorationEvents",
    "stages",
    "items",
    "abilities",
    "goblinUnits",
    "battles",
    "rooms",
    "unitGenerationEvents",
)
ALLOWED_ACTIONS = {
    "set_flag",
    "add_food",
    "remove_food",
    "add_goblins",
    "remove_goblins",
    "add_item",
    "remove_item",
    "set_character_state",
    "character_capture",
    "character_recruitment",
    "assign_character_room",
    "increment_interaction_count",
    "set_growth_state",
    "increment_growth_progress",
    "queue_unit_generation",
    "unit_generation",
    "set_stage_state",
    "grant_ability",
    "start_battle",
    "queue_event",
    "start_ending",
}


def error(path: str, message: str, entity_id: str = "") -> dict[str, str]:
    return {"path": path, "message": message, "id": entity_id}


def validate_structure(data: Any) -> list[dict[str, str]]:
    """Reject malformed authoring input before normalization can change it."""
    if not isinstance(data, dict):
        return [error("$", "ルートはJSONオブジェクトである必要があります")]
    errors = []
    for key in ("meta", "settings", *ENTITY_KEYS):
        if key not in data:
            errors.append(error(f"$.{key}", "必須項目がありません"))
    objects = {"meta", "settings", "presentation", "menuLabels", "stats", "conditionStats", "encounter", "haraGeneration", "conditionDeltas", "effects", "default", "zeMax", "kaiMax", "foodCosts", "exploreReward"}
    lists = {"nodes", "lines", "eventScenes", "characterActions", "actions", "choices", "advanceLocks"}
    string_lists = {"abilityIds", "eventIds", "progressImageIds", "grantedAbilityIds", "traits", "tags"}

    def visit(value: Any, path: str) -> None:
        if not isinstance(value, dict):
            return
        for key, child in value.items():
            child_path = f"{path}.{key}"
            if key in objects and not isinstance(child, dict):
                errors.append(error(child_path, "オブジェクトで指定してください"))
            elif key in lists or (path == "$" and key in ENTITY_KEYS):
                if not isinstance(child, list):
                    errors.append(error(child_path, "配列で指定してください"))
                else:
                    for index, item in enumerate(child):
                        if not isinstance(item, dict):
                            errors.append(error(f"{child_path}[{index}]", "オブジェクトで指定してください"))
            elif key in string_lists and (not isinstance(child, list) or any(not isinstance(item, str) for item in child)):
                errors.append(error(child_path, "文字列の配列で指定してください"))
            elif key == "id" and not isinstance(child, str):
                errors.append(error(child_path, "IDは文字列で指定してください"))
            elif key.endswith("Id") and child is not None and not isinstance(child, str):
                errors.append(error(child_path, "参照IDは文字列で指定してください"))
            if isinstance(child, dict):
                visit(child, child_path)
            elif isinstance(child, list):
                for index, item in enumerate(child):
                    visit(item, f"{child_path}[{index}]")
        if "characterActions" in value and isinstance(value["characterActions"], list) and len(value["characterActions"]) != 3:
            errors.append(error(f"{path}.characterActions", "行動A/B/Cの3件を設定してください"))

    visit(data, "$")
    scene_owners = {}
    for character_index, character in enumerate(data.get("characters", []) if isinstance(data.get("characters"), list) else []):
        if not isinstance(character, dict) or not isinstance(character.get("eventScenes", []), list):
            continue
        for scene_index, scene in enumerate(character.get("eventScenes", [])):
            if not isinstance(scene, dict) or not isinstance(scene.get("eventId"), str):
                continue
            event_id = scene["eventId"]
            path = f"$.characters[{character_index}].eventScenes[{scene_index}].eventId"
            if event_id in scene_owners:
                errors.append(error(path, f"同じイベントを複数のシーンから編集できません: {scene_owners[event_id]}", event_id))
            scene_owners[event_id] = path
    return errors


def _entity_map(data: dict[str, Any], key: str) -> dict[str, dict[str, Any]]:
    values = data.get(key, [])
    if not isinstance(values, list):
        return {}
    return {item["id"]: item for item in values if isinstance(item, dict) and isinstance(item.get("id"), str) and item["id"]}


def _check_ref(
    errors: list[dict[str, str]],
    path: str,
    value: Any,
    known: dict[str, Any],
    label: str,
    *,
    optional: bool = True,
) -> None:
    if value in (None, "") and optional:
        return
    if not isinstance(value, str) or value not in known:
        errors.append(error(path, f"存在しない{label}IDです: {value}"))


def _check_number(
    errors: list[dict[str, str]],
    path: str,
    value: Any,
    *,
    minimum: float | None = None,
    maximum: float | None = None,
    integer: bool = False,
) -> None:
    if isinstance(value, bool) or not isinstance(value, (int, float)) or not math.isfinite(value):
        errors.append(error(path, "有限の数値を入力してください"))
        return
    if integer and not isinstance(value, int):
        errors.append(error(path, "整数を入力してください"))
    if minimum is not None and value < minimum:
        errors.append(error(path, f"{minimum}以上を入力してください"))
    if maximum is not None and value > maximum:
        errors.append(error(path, f"{maximum}以下を入力してください"))


def _condition_errors(
    condition: Any,
    path: str,
    maps: dict[str, dict[str, Any]],
    errors: list[dict[str, str]],
) -> None:
    if not isinstance(condition, dict):
        errors.append(error(path, "条件はオブジェクトで指定してください"))
        return
    for operator in ("all", "any"):
        if operator in condition:
            values = condition[operator]
            if not isinstance(values, list) or not values:
                errors.append(error(f"{path}.{operator}", "1件以上の条件が必要です"))
                return
            for index, child in enumerate(values):
                _condition_errors(child, f"{path}.{operator}[{index}]", maps, errors)
            return
    if "not" in condition:
        _condition_errors(condition["not"], f"{path}.not", maps, errors)
        return
    condition_type = condition.get("type")
    if not isinstance(condition_type, str):
        errors.append(error(f"{path}.type", "条件種別を指定してください"))
        return
    ref_id = condition.get("id")
    target_key = {
        "item": "items",
        "ability": "abilities",
        "stage_cleared": "stages",
        "stage_progress": "stages",
        "character_state": "characters",
        "character_captured": "characters",
    }.get(condition_type)
    if target_key:
        _check_ref(errors, f"{path}.id", ref_id, maps[target_key], target_key, optional=False)
        if condition_type == "stage_progress":
            _check_number(errors, f"{path}.value", condition.get("value"), minimum=0)
    elif condition_type == "flag":
        if not isinstance(ref_id, str) or not ref_id:
            errors.append(error(f"{path}.id", "フラグIDが必要です"))
    elif condition_type == "information":
        if not isinstance(ref_id, str) or not ref_id:
            errors.append(error(f"{path}.id", "情報IDが必要です"))
    elif condition_type == "character_value":
        _check_ref(errors, f"{path}.id", ref_id, maps["characters"], "キャラクター", optional=False)
        if condition.get("stat") not in {"ze", "kai", "hara"}:
            errors.append(error(f"{path}.stat", "状態値はze / kai / haraから選択してください"))
        if condition.get("operator", "gte") not in {"lt", "lte", "eq", "gte", "gt"}:
            errors.append(error(f"{path}.operator", "未対応の比較方法です"))
        _check_number(errors, f"{path}.value", condition.get("value"), minimum=0)
    elif condition_type in {"turn", "goblin_count", "food", "dispatch_count"}:
        _check_number(errors, f"{path}.value", condition.get("value"), minimum=0)
    else:
        errors.append(error(f"{path}.type", f"未対応の条件種別です: {condition_type}"))


def validate_data(data: Any, project_root: Path) -> list[dict[str, str]]:
    errors = validate_structure(data)
    if errors:
        return errors

    for key in ("meta", "settings", *ENTITY_KEYS):
        if key not in data:
            errors.append(error(f"$.{key}", "必須項目がありません"))
    if errors:
        return errors

    for key in ENTITY_KEYS:
        values = data.get(key)
        if not isinstance(values, list):
            errors.append(error(f"$.{key}", "配列である必要があります"))
            continue
        seen: set[str] = set()
        for index, item in enumerate(values):
            path = f"$.{key}[{index}]"
            if not isinstance(item, dict):
                errors.append(error(path, "オブジェクトである必要があります"))
                continue
            entity_id = item.get("id")
            if not isinstance(entity_id, str) or not ID_PATTERN.fullmatch(entity_id):
                errors.append(error(f"{path}.id", "IDは英小文字・数字・アンダースコアのみです", str(entity_id or "")))
            elif entity_id in seen:
                errors.append(error(f"{path}.id", "同じデータ種別内でIDが重複しています", entity_id))
            else:
                seen.add(entity_id)
            if not isinstance(item.get("displayName"), str) or not item.get("displayName", "").strip():
                errors.append(error(f"{path}.displayName", "表示名を入力してください", str(entity_id or "")))

    maps = {key: _entity_map(data, key) for key in ENTITY_KEYS}
    settings = data.get("settings", {})
    if not isinstance(settings, dict):
        errors.append(error("$.settings", "設定はオブジェクトである必要があります"))
        settings = {}
    for field in ("initialFood", "maxFood", "initialGoblins", "starvationLoss"):
        _check_number(errors, f"$.settings.{field}", settings.get(field), minimum=0, integer=True)
    if "debugToolsEnabled" in settings and not isinstance(settings.get("debugToolsEnabled"), bool):
        errors.append(error("$.settings.debugToolsEnabled", "デバッグボタン設定はtrueまたはfalseで指定してください"))
    presentation = settings.get("presentation", {})
    for field in ("title", "subtitle"):
        if field in presentation and not isinstance(presentation[field], str):
            errors.append(error(f"$.settings.presentation.{field}", "表示文言は文字列で指定してください"))
    for field, label in presentation.get("menuLabels", {}).items():
        if not isinstance(label, str) or not label.strip():
            errors.append(error(f"$.settings.presentation.menuLabels.{field}", "メニュー名を入力してください"))
    battle_settings = settings.get("battle", {})
    audio_settings = settings.get("audio", {})
    if not isinstance(audio_settings, dict):
        errors.append(error("$.settings.audio", "BGM設定はオブジェクトで指定してください"))
    else:
        if "volume" in audio_settings:
            _check_number(errors, "$.settings.audio.volume", audio_settings["volume"], minimum=0, maximum=1)
        if "seVolume" in audio_settings:
            _check_number(errors, "$.settings.audio.seVolume", audio_settings["seVolume"], minimum=0, maximum=1)
        for field in ("hideoutPath", "explorationPath", "battlePath", "eventPath", "endingPath"):
            if field not in audio_settings:
                continue
            path = audio_settings[field]
            if not isinstance(path, str) or not path.startswith("assets/") or ".." in path or "\\" in path or not path.endswith(".wav"):
                errors.append(error(f"$.settings.audio.{field}", "assets/内のWAV相対パスを指定してください"))
            elif not (project_root / path).is_file():
                errors.append(error(f"$.settings.audio.{field}", "BGMファイルが存在しません"))
    if not isinstance(battle_settings, dict):
        errors.append(error("$.settings.battle", "戦闘設定はオブジェクトで指定してください"))
    else:
        if "defeatLossCount" in battle_settings:
            _check_number(errors, "$.settings.battle.defeatLossCount", battle_settings["defeatLossCount"], minimum=1, integer=True)
        for field, lower, upper in (("enemyPressureMultiplier", 1, 3), ("enemyRecoveryMultiplier", 0, 1)):
            if field in battle_settings:
                _check_number(errors, f"$.settings.battle.{field}", battle_settings[field], minimum=lower, maximum=upper)
        if battle_settings.get("goblinImageId"):
            _check_ref(errors, "$.settings.battle.goblinImageId", battle_settings["goblinImageId"], maps["assets"], "戦闘ゴブリン画像")
        for field in ("guardDamageMultiplier", "guardCounterMultiplier", "focusCounterMultiplier", "focusAttackMultiplier"):
            if field in battle_settings:
                _check_number(errors, f"$.settings.battle.{field}", battle_settings[field], minimum=1 if field == "focusAttackMultiplier" else 0, maximum=5 if field == "focusAttackMultiplier" else 1)
    _check_ref(errors, "$.settings.worldMapImageId", settings.get("worldMapImageId"), maps["assets"], "全体マップ画像")
    _check_ref(errors, "$.settings.hideoutBackgroundImageId", settings.get("hideoutBackgroundImageId"), maps["assets"], "巣穴UI背景")
    _check_ref(errors, "$.settings.clearCharacterId", settings.get("clearCharacterId"), maps["characters"], "クリア対象キャラクター")
    _check_ref(errors, "$.settings.endingEventId", settings.get("endingEventId"), maps["events"], "通常エンディング")
    _check_ref(errors, "$.settings.allHaraMaxEndingEventId", settings.get("allHaraMaxEndingEventId"), maps["events"], "全員HARA MAXエンディング")
    food_costs = settings.get("foodCosts", {})
    if not isinstance(food_costs, dict):
        errors.append(error("$.settings.foodCosts", "行動コスト設定が必要です"))
    else:
        for field in ("special_interaction", "explore", "dispatch", "sleep"):
            _check_number(errors, f"$.settings.foodCosts.{field}", food_costs.get(field), minimum=0, integer=True)

    content_root = project_root.resolve()
    for index, asset in enumerate(data.get("assets", [])):
        if not isinstance(asset, dict):
            continue
        asset_path = asset.get("path")
        path = f"$.assets[{index}].path"
        if not isinstance(asset_path, str) or not asset_path:
            errors.append(error(path, "相対アセットパスを入力してください", asset.get("id", "")))
            continue
        if "://" in asset_path or Path(asset_path).is_absolute() or ".." in Path(asset_path).parts:
            errors.append(error(path, "コンテンツルート内の相対パスだけを使用できます", asset.get("id", "")))
            continue
        resolved = (content_root / asset_path).resolve()
        try:
            resolved.relative_to(content_root)
        except ValueError:
            errors.append(error(path, "コンテンツルート外のパスです", asset.get("id", "")))
            continue
        if not resolved.is_file():
            errors.append(error(path, f"画像ファイルが存在しません: {asset_path}", asset.get("id", "")))
        _check_number(errors, f"$.assets[{index}].width", asset.get("width"), minimum=1, integer=True)
        _check_number(errors, f"$.assets[{index}].height", asset.get("height"), minimum=1, integer=True)

    for index, character in enumerate(data.get("characters", [])):
        if not isinstance(character, dict):
            continue
        base = f"$.characters[{index}]"
        presentation = character.get("presentation", {})
        presentation_fields = {
            "standingImageId": character.get("imageId"),
            "battleImageId": character.get("battleImageId"),
            "halfHpImageId": character.get("damagedBattleImageId"),
            "cutinImageId": character.get("cutinImageId"),
        }
        for field, legacy_value in presentation_fields.items():
            value = presentation.get(field, legacy_value) if isinstance(presentation, dict) else legacy_value
            _check_ref(errors, f"{base}.presentation.{field}", value, maps["assets"], "アセット")
        for scene_index, scene in enumerate(character.get("eventScenes", [])):
            if isinstance(scene, dict):
                scene_path = f"{base}.eventScenes[{scene_index}]"
                _check_ref(errors, f"{scene_path}.eventId", scene.get("eventId"), maps["events"], "イベント", optional=False)
                _check_ref(errors, f"{scene_path}.eventImageId", scene.get("eventImageId"), maps["assets"], "イベント画像")
                if not scene.get("lines"):
                    errors.append(error(f"{scene_path}.lines", "台詞を1件以上追加してください", character["id"]))
                for line_index, line in enumerate(scene.get("lines", [])):
                    if isinstance(line, dict):
                        _check_ref(errors, f"{scene_path}.lines[{line_index}].eventCgId", line.get("eventCgId"), maps["assets"], "イベント画像")
                        _check_ref(errors, f"{base}.eventScenes[{scene_index}].lines[{line_index}].speakerImageId", line.get("speakerImageId"), maps["assets"], "話者画像")
        encounter = character.get("encounter", {})
        if isinstance(encounter, dict) and encounter.get("enabled"):
            _check_ref(errors, f"{base}.encounter.stageId", encounter.get("stageId"), maps["stages"], "ステージ", optional=False)
            _check_ref(errors, f"{base}.encounter.eventId", encounter.get("eventId"), maps["events"], "イベント")
            _check_ref(errors, f"{base}.encounter.battleId", encounter.get("battleId"), maps["battles"], "バトル")
            _condition_errors(encounter.get("condition", {}), f"{base}.encounter.condition", maps, errors)
        _check_number(errors, f"{base}.level", character.get("level"), minimum=1, integer=True)
        stats = character.get("stats", {})
        for field in ("hp", "attack", "defense", "speed"):
            _check_number(errors, f"{base}.stats.{field}", stats.get(field) if isinstance(stats, dict) else None, minimum=0)
        for ability_id in character.get("abilityIds", []):
            _check_ref(errors, f"{base}.abilityIds", ability_id, maps["abilities"], "特殊能力", optional=False)
        for event_id in character.get("eventIds", []):
            _check_ref(errors, f"{base}.eventIds", event_id, maps["events"], "イベント", optional=False)
        if character.get("hasSpecialAbility") and not character.get("abilityIds"):
            errors.append(error(f"{base}.abilityIds", "特殊能力ありの場合は能力IDを1件以上選択してください", character.get("id", "")))
        if not character.get("hasSpecialAbility") and character.get("abilityIds"):
            errors.append(error(f"{base}.hasSpecialAbility", "能力IDがあるため特殊能力ありにしてください", character.get("id", "")))
        condition_stats = character.get("conditionStats", {})
        if condition_stats:
            for key in ("ze", "kai", "hara"):
                spec = condition_stats.get(key, {}) if isinstance(condition_stats, dict) else {}
                if not isinstance(spec, dict):
                    errors.append(error(f"{base}.conditionStats.{key}", "状態値設定はオブジェクトで指定してください"))
                    continue
                _check_number(errors, f"{base}.conditionStats.{key}.initial", spec.get("initial"), minimum=0, integer=True)
                _check_number(errors, f"{base}.conditionStats.{key}.max", spec.get("max"), minimum=1, integer=True)
                if isinstance(spec.get("initial"), (int, float)) and isinstance(spec.get("max"), (int, float)) and spec["initial"] > spec["max"]:
                    errors.append(error(f"{base}.conditionStats.{key}.initial", "初期値は最大値以下にしてください", character.get("id", "")))
        actions = character.get("characterActions", [])
        if actions:
            if not isinstance(actions, list) or len(actions) != 3:
                errors.append(error(f"{base}.characterActions", "行動A/B/Cの3件を設定してください", character.get("id", "")))
            else:
                for action_index, action in enumerate(actions):
                    action_path = f"{base}.characterActions[{action_index}]"
                    for variant in ("default", "zeMax", "kaiMax"):
                        variant_data = action.get(variant, {}) if isinstance(action, dict) else {}
                        _check_ref(errors, f"{action_path}.{variant}.eventId", variant_data.get("eventId"), maps["events"], "イベント", optional=False)
                        for key in ("ze", "kai", "hara"):
                            _check_number(errors, f"{action_path}.{variant}.conditionDeltas.{key}", variant_data.get("conditionDeltas", {}).get(key))
        generation = character.get("haraGeneration", {})
        if generation:
            _check_number(errors, f"{base}.haraGeneration.delayTurns", generation.get("delayTurns"), minimum=1, integer=True)
            _check_ref(errors, f"{base}.haraGeneration.maxEventId", generation.get("maxEventId"), maps["events"], "HARA MAXイベント", optional=False)
            _check_ref(errors, f"{base}.haraGeneration.unitId", generation.get("unitId"), maps["goblinUnits"], "ゴブリンユニット", optional=False)
            _check_number(errors, f"{base}.haraGeneration.count", generation.get("count"), minimum=1, integer=True)
            for ability_id in generation.get("grantedAbilityIds", []):
                _check_ref(errors, f"{base}.haraGeneration.grantedAbilityIds", ability_id, maps["abilities"], "特殊能力", optional=False)

    for index, event_item in enumerate(data.get("events", [])):
        if not isinstance(event_item, dict):
            continue
        base = f"$.events[{index}]"
        if "trigger" in event_item:
            _condition_errors(event_item.get("trigger"), f"{base}.trigger", maps, errors)
        if event_item.get("type") == "character_event":
            _check_ref(errors, f"{base}.characterId", event_item.get("characterId"), maps["characters"], "キャラクター", optional=False)
            _condition_errors(event_item.get("condition", {}), f"{base}.condition", maps, errors)
            deltas = event_item.get("effects", {}).get("conditionDeltas", {})
            if not isinstance(deltas, dict):
                errors.append(error(f"{base}.effects.conditionDeltas", "状態値の増減はオブジェクトで指定してください"))
            else:
                for key in ("ze", "kai", "hara"):
                    _check_number(errors, f"{base}.effects.conditionDeltas.{key}", deltas.get(key, 0))
        nodes = event_item.get("nodes")
        if not isinstance(nodes, list) or not nodes:
            errors.append(error(f"{base}.nodes", "イベントノードが1件以上必要です", event_item.get("id", "")))
            continue
        node_ids = {node.get("id") for node in nodes if isinstance(node, dict)}
        if len(node_ids) != len(nodes) or None in node_ids or "" in node_ids:
            errors.append(error(f"{base}.nodes", "ノードIDが未入力または重複しています", event_item.get("id", "")))
        for node_index, node in enumerate(nodes):
            if not isinstance(node, dict):
                continue
            node_path = f"{base}.nodes[{node_index}]"
            if not isinstance(node.get("id"), str) or not ID_PATTERN.fullmatch(node.get("id", "")):
                errors.append(error(f"{node_path}.id", "ノードIDは英小文字・数字・アンダースコアのみです", event_item.get("id", "")))
            for field in ("speaker", "text"):
                if not isinstance(node.get(field), str):
                    errors.append(error(f"{node_path}.{field}", "文字列で入力してください", event_item.get("id", "")))
            _check_ref(errors, f"{node_path}.eventCgId", node.get("eventCgId"), maps["assets"], "Event CG")
            _check_ref(errors, f"{node_path}.speakerImageId", node.get("speakerImageId"), maps["assets"], "話者画像")
            next_node = node.get("nextNodeId")
            if next_node and (not isinstance(next_node, str) or next_node not in node_ids):
                errors.append(error(f"{node_path}.nextNodeId", f"存在しない次ノードです: {next_node}", event_item.get("id", "")))
            for action in node.get("actions", []):
                action_type = action.get("type") if isinstance(action, dict) else None
                if not isinstance(action_type, str) or action_type not in ALLOWED_ACTIONS:
                    errors.append(error(f"{node_path}.actions", f"許可されていないアクションです: {action}", event_item.get("id", "")))
                    continue
                for field, target, label in (("characterId", "characters", "キャラクター"), ("eventId", "events", "イベント"), ("battleId", "battles", "バトル"), ("itemId", "items", "アイテム"), ("abilityId", "abilities", "特殊能力"), ("stageId", "stages", "ステージ"), ("unitId", "goblinUnits", "ゴブリンユニット"), ("roomId", "rooms", "部屋")):
                    if field in action:
                        _check_ref(errors, f"{node_path}.actions.{field}", action[field], maps[target], label, optional=False)
        # The runtime follows a single nextNodeId or falls through to the next
        # line. Diagnose loops and skipped authored lines before publishing.
        # Extension choice graphs are retained, but are not interpreted here.
        if len(node_ids) == len(nodes) and all(isinstance(node.get("id"), str) and node["id"] for node in nodes) and not any(node.get("choices") for node in nodes):
            indices = {node["id"]: index for index, node in enumerate(nodes)}
            visited, current = set(), 0
            while current < len(nodes):
                if current in visited:
                    errors.append(error(f"{base}.nodes[{current}].nextNodeId", "ノード遷移が循環しています", event_item.get("id", "")))
                    break
                visited.add(current)
                target = nodes[current].get("nextNodeId")
                if target and not isinstance(target, str):
                    break
                current = indices.get(target, len(nodes)) if target else current + 1
            for node_index in sorted(set(range(len(nodes))) - visited):
                errors.append(error(f"{base}.nodes[{node_index}]", "先頭から到達できないノードです。次ノード設定を確認してください", event_item.get("id", "")))

    for index, stage in enumerate(data.get("stages", [])):
        if not isinstance(stage, dict):
            continue
        base = f"$.stages[{index}]"
        _check_ref(errors, f"{base}.mapImageId", stage.get("mapImageId"), maps["assets"], "マップ画像", optional=False)
        for image_id in stage.get("progressImageIds", []):
            _check_ref(errors, f"{base}.progressImageIds", image_id, maps["assets"], "進度別背景", optional=False)
        _condition_errors(stage.get("unlockCondition"), f"{base}.unlockCondition", maps, errors)
        _check_ref(errors, f"{base}.battleId", stage.get("battleId"), maps["battles"], "バトル")
        reward = stage.get("exploreReward", {})
        if isinstance(reward, dict):
            _check_ref(errors, f"{base}.exploreReward.itemId", reward.get("itemId"), maps["items"], "アイテム")
            _check_ref(errors, f"{base}.exploreReward.eventId", reward.get("eventId"), maps["events"], "イベント")
        ending = stage.get("endingEventId")
        _check_ref(errors, f"{base}.endingEventId", ending, maps["events"], "イベント")
        all_hara_ending = stage.get("allHaraMaxEndingEventId")
        _check_ref(errors, f"{base}.allHaraMaxEndingEventId", all_hara_ending, maps["events"], "イベント")
        for lock_index, lock in enumerate(stage.get("advanceLocks", [])):
            lock_path = f"{base}.advanceLocks[{lock_index}]"
            _check_number(errors, f"{lock_path}.fromProgress", lock.get("fromProgress"), minimum=0)
            _condition_errors(lock.get("condition", {}), f"{lock_path}.condition", maps, errors)

    for index, exploration in enumerate(data.get("explorationEvents", [])):
        if not isinstance(exploration, dict):
            continue
        base = f"$.explorationEvents[{index}]"
        _check_ref(errors, f"{base}.stageId", exploration.get("stageId"), maps["stages"], "ステージ", optional=False)
        _condition_errors(exploration.get("condition", {}), f"{base}.condition", maps, errors)
        _check_ref(errors, f"{base}.eventId", exploration.get("eventId"), maps["events"], "イベント", optional=False)
        _check_ref(errors, f"{base}.battleId", exploration.get("battleId"), maps["battles"], "バトル")
        _check_ref(errors, f"{base}.characterId", exploration.get("characterId"), maps["characters"], "キャラクター")

    for index, dispatch in enumerate(data.get("dispatchCharacters", [])):
        if isinstance(dispatch, dict):
            base = f"$.dispatchCharacters[{index}]"
            _condition_errors(dispatch.get("condition", {}), f"{base}.condition", maps, errors)
            _check_number(errors, f"{base}.dispatchCount", dispatch.get("dispatchCount"), minimum=1, integer=True)
            _check_ref(errors, f"{base}.characterId", dispatch.get("characterId"), maps["characters"], "キャラクター")
            _check_ref(errors, f"{base}.eventId", dispatch.get("eventId"), maps["events"], "イベント")
            if not dispatch.get("characterId") and not dispatch.get("flagId") and not dispatch.get("eventId"):
                errors.append(error(base, "派遣マイルストーンには加入・フラグ・イベントのいずれかが必要です"))

    for index, item in enumerate(data.get("items", [])):
        if isinstance(item, dict):
            _check_ref(errors, f"$.items[{index}].imageId", item.get("imageId"), maps["assets"], "アセット")
            _check_number(errors, f"$.items[{index}].maxStack", item.get("maxStack"), minimum=1, integer=True)

    for index, ability in enumerate(data.get("abilities", [])):
        if not isinstance(ability, dict):
            continue
        _check_ref(errors, f"$.abilities[{index}].imageId", ability.get("imageId"), maps["assets"], "アセット")
        effect = ability.get("effect", {})
        if isinstance(effect, dict) and effect.get("type") == "stage_unlock":
            _check_ref(errors, f"$.abilities[{index}].effect.stageId", effect.get("stageId"), maps["stages"], "ステージ", optional=False)

    for index, unit in enumerate(data.get("goblinUnits", [])):
        if not isinstance(unit, dict):
            continue
        base = f"$.goblinUnits[{index}]"
        _check_ref(errors, f"{base}.imageId", unit.get("imageId"), maps["assets"], "アセット")
        _check_number(errors, f"{base}.hpPerGoblin", unit.get("hpPerGoblin"), minimum=1)
        _check_number(errors, f"{base}.attackPerGoblin", unit.get("attackPerGoblin"), minimum=1)
        for ability_id in unit.get("abilityIds", []):
            _check_ref(errors, f"{base}.abilityIds", ability_id, maps["abilities"], "特殊能力", optional=False)

    for index, battle in enumerate(data.get("battles", [])):
        if not isinstance(battle, dict):
            continue
        base = f"$.battles[{index}]"
        if "recommendedGoblins" in battle:
            _check_number(errors, f"{base}.recommendedGoblins", battle["recommendedGoblins"], minimum=1, integer=True)
        _check_ref(errors, f"{base}.enemyCharacterId", battle.get("enemyCharacterId"), maps["characters"], "キャラクター", optional=False)
        _check_ref(errors, f"{base}.backgroundImageId", battle.get("backgroundImageId"), maps["assets"], "背景画像")
        for field in ("enemyHp", "enemyAttack", "foodReward"):
            _check_number(errors, f"{base}.{field}", battle.get(field), minimum=0)
        _check_number(errors, f"{base}.playerDamageMultiplier", battle.get("playerDamageMultiplier", 1), minimum=0)
        if battle.get("fixedLoss"):
            _check_number(errors, f"{base}.fixedLossAfterEnemyAttacks", battle.get("fixedLossAfterEnemyAttacks"), minimum=1, integer=True)

    for index, generation in enumerate(data.get("unitGenerationEvents", [])):
        if not isinstance(generation, dict):
            continue
        base = f"$.unitGenerationEvents[{index}]"
        _check_ref(errors, f"{base}.sourceCharacterId", generation.get("sourceCharacterId"), maps["characters"], "キャラクター", optional=False)
        _check_ref(errors, f"{base}.unitId", generation.get("unitId"), maps["goblinUnits"], "ゴブリンユニット", optional=False)
        _check_number(errors, f"{base}.count", generation.get("count"), minimum=1, integer=True)
        for ability_id in generation.get("grantedAbilityIds", []):
            _check_ref(errors, f"{base}.grantedAbilityIds", ability_id, maps["abilities"], "特殊能力", optional=False)
        character = maps["characters"].get(generation.get("sourceCharacterId"), {})
        if generation.get("generationType") == "special_unit_generation" and "special_trait" not in character.get("traits", []):
            errors.append(error(f"{base}.generationType", "special_traitのないキャラクターから特殊ユニットを生成できません", generation.get("id", "")))

    return errors
