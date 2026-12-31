class_name GameModel
extends RefCounted

const DEFAULT_GALLERY_PATH := "user://event_gallery_unlocks.json"
const BATTLE_TACTICS_SCRIPT := preload("res://scripts/battle_tactics.gd")
const CAMPAIGN_GUIDE_SCRIPT := preload("res://scripts/campaign_guide.gd")

var content: Dictionary = {}
var state: Dictionary = {}
var active_battle: Dictionary = {}


func reset(game_data: Dictionary) -> void:
	content = game_data
	var settings: Dictionary = content.get("settings", {})
	state = {
		"saveSchemaVersion": 3,
		"contentVersion": content.get("meta", {}).get("contentVersion", "0"),
		"turn": 1,
		"food": int(settings.get("initialFood", 20)),
		"goblinCount": int(settings.get("initialGoblins", 10)),
		"items": {},
		"information": [],
		"abilities": [],
		"unitCounts": {"goblin_normal": int(settings.get("initialGoblins", 10))},
		"flags": {},
		"completedEvents": [],
		"seenEventIds": [],
		"endingsUnlocked": [],
		"unlockedCharacterEventIds": [],
		"haraMaxReachedCharacterIds": [],
		"pendingStoryEvents": [],
		"totalChildrenBorn": 0,
		"completedExplorationEvents": [],
		"dispatchCount": 0,
		"reportedCharacterIds": [],
		"turnContext": {},
		"characters": {},
		"rooms": {},
		"stages": {},
		"gameOver": false,
		"ending": false,
		"endingEventId": "",
		"endingType": "",
		"log": [],
	}
	for room in content.get("rooms", []):
		state.rooms[room.id] = {"state": room.get("initialState", "empty"), "characterId": ""}
	for stage in content.get("stages", []):
		state.stages[stage.id] = {"state": "locked", "progress": 0, "searchCount": 0}
	_refresh_stage_unlocks()
	_reset_turn_context()
	active_battle = {}


func get_entity(collection: String, entity_id: String) -> Dictionary:
	for item in content.get(collection, []):
		if String(item.get("id", "")) == entity_id:
			return item
	return {}


func normal_unit() -> Dictionary:
	for unit in content.get("goblinUnits", []):
		if unit.get("unitType") == "normal":
			return unit
	return content.get("goblinUnits", [{}])[0]


func deployed_goblin_count() -> int:
	var count := int(state.get("goblinCount", 0))
	var limit := int(content.get("settings", {}).get("battle", {}).get("deployedGoblinLimit", 0))
	return count if limit <= 0 else mini(count, limit)


func party_max_hp() -> int:
	return deployed_goblin_count() * int(normal_unit().get("hpPerGoblin", 1))


func active_goblin_count(current_hp: int) -> int:
	var hp_per := maxi(1, int(normal_unit().get("hpPerGoblin", 1)))
	return clampi(int(ceil(float(current_hp) / float(hp_per))), 0, deployed_goblin_count())


func party_attack(current_hp: int) -> int:
	return active_goblin_count(current_hp) * int(normal_unit().get("attackPerGoblin", 1))


func start_battle(battle_id: String) -> Dictionary:
	var definition := get_entity("battles", battle_id)
	if definition.is_empty():
		return {"ok": false, "error": "Unknown battle: %s" % battle_id}
	active_battle = {
		"id": battle_id,
		"definition": definition,
		"foodAtStart": int(state.food),
		"partyCurrentHp": party_max_hp(),
		"partyMaxHp": party_max_hp(),
		"enemyCurrentHp": int(definition.get("enemyHp", 1)),
		"enemyMaxHp": int(definition.get("enemyHp", 1)),
		"enemyAttackCount": 0,
		"focusReady": false,
		"cutinShown": false,
		"ended": false,
		"result": "",
		"turnSnapshot": state.get("turnContext", {}).get("snapshot", _turn_snapshot()).duplicate(true),
	}
	_log("Battle started: %s" % battle_id)
	return {"ok": true}


func get_battle_forecast(action: String = "attack") -> Dictionary:
	return BATTLE_TACTICS_SCRIPT.forecast(self, action)


func battle_action_options() -> Array[Dictionary]:
	var options: Array[Dictionary] = []
	for action in ["attack", "guard", "focus"]:
		options.append(get_battle_forecast(action))
	return options


func player_attack_turn(action: String = "attack") -> Dictionary:
	var forecast := get_battle_forecast(action)
	if not forecast.get("ok", false):
		return forecast
	var definition: Dictionary = active_battle.definition
	var attack := int(forecast.partyAttack)
	var enemy_damage := int(forecast.enemyDamage)
	active_battle.enemyCurrentHp = int(forecast.enemyHpAfter)
	active_battle.focusReady = bool(forecast.focusReadyAfter)
	var result := {
		"ok": true,
		"action": action,
		"actionLabel": forecast.label,
		"focusReady": active_battle.focusReady,
		"partyAttack": attack,
		"enemyDamage": enemy_damage,
		"enemyCounterDamage": 0,
		"triggerCutin": false,
		"ended": false,
		"result": "",
	}
	if definition.get("fixedLoss", false) and int(active_battle.enemyCurrentHp) <= 0:
		active_battle.enemyCurrentHp = 1
	var threshold := float(definition.get("cutinThreshold", -1.0))
	if threshold >= 0.0 and not active_battle.cutinShown and int(active_battle.enemyCurrentHp) > 0 and float(active_battle.enemyCurrentHp) / float(active_battle.enemyMaxHp) < threshold:
		active_battle.cutinShown = true
		result.triggerCutin = true
	if int(active_battle.enemyCurrentHp) <= 0 and not definition.get("fixedLoss", false):
		active_battle.ended = true
		active_battle.result = "win"
		for encounter in content.get("explorationEvents", []):
			if String(encounter.get("battleId", "")) == String(active_battle.id) and String(encounter.id) not in state.completedExplorationEvents:
				state.completedExplorationEvents.append(String(encounter.id))
		result.ended = true
		result.result = "win"
		_add_food(int(definition.get("foodReward", 0)))
		if definition.get("recruitable", false):
			capture_character(String(definition.get("enemyCharacterId", "")), "battle")
		_log("Battle won: %s" % active_battle.id)
		return result
	var counter_damage := int(forecast.enemyCounterDamage)
	active_battle.partyCurrentHp = int(forecast.partyHpAfter)
	active_battle.enemyAttackCount = int(active_battle.enemyAttackCount) + 1
	result.enemyCounterDamage = counter_damage
	result.partyCurrentHp = active_battle.partyCurrentHp
	result.activeGoblinCount = active_goblin_count(int(active_battle.partyCurrentHp))
	result.nextAttack = party_attack(int(active_battle.partyCurrentHp))
	var fixed_loss_attacks := maxi(1, int(definition.get("fixedLossAfterEnemyAttacks", 1)))
	if definition.get("fixedLoss", false) and int(active_battle.enemyAttackCount) >= fixed_loss_attacks:
		active_battle.partyCurrentHp = 0
		active_battle.ended = true
		active_battle.result = "lose"
		result.partyCurrentHp = 0
		result.activeGoblinCount = 0
		result.nextAttack = 0
		result.ended = true
		result.result = "lose"
		state.flags["tutorial_fixed_loss"] = true
		_log("Fixed tutorial loss completed after %d enemy attacks" % active_battle.enemyAttackCount)
	elif int(active_battle.partyCurrentHp) <= 0:
		active_battle.ended = true
		active_battle.result = "lose"
		result.ended = true
		result.result = "lose"
		var loss := int(content.get("settings", {}).get("battle", {}).get("defeatLossCount", 0))
		if loss > 0:
			var before := int(state.goblinCount)
			state.goblinCount = maxi(0, before - loss)
			result["goblinsLost"] = before - int(state.goblinCount)
			var remaining := int(result.goblinsLost)
			var unit_ids: Array = state.unitCounts.keys()
			unit_ids.erase("goblin_normal")
			unit_ids.push_front("goblin_normal")
			for unit_id in unit_ids:
				var amount := mini(remaining, int(state.unitCounts.get(unit_id, 0)))
				state.unitCounts[unit_id] = int(state.unitCounts.get(unit_id, 0)) - amount
				remaining -= amount
			active_battle["goblinsLost"] = result.goblinsLost
			state.gameOver = int(state.goblinCount) <= 0
		else:
			state.gameOver = true
	return result


func progression_objective() -> Dictionary:
	return CAMPAIGN_GUIDE_SCRIPT.new(self).objective()


func stage_guidance(stage_id: String) -> Dictionary:
	return CAMPAIGN_GUIDE_SCRIPT.new(self).stage_guidance(stage_id)


func capture_character(character_id: String, route: String) -> bool:
	if character_id.is_empty() or state.characters.has(character_id):
		return false
	var room_id := ""
	for candidate in state.rooms:
		if state.rooms[candidate].state == "empty":
			room_id = candidate
			break
	if room_id.is_empty():
		return false
	state.characters[character_id] = {
		"acquisitionState": "captive",
		"roomAssignmentState": "held",
		"roomId": room_id,
		"acquisitionRoute": route,
		"acquiredTurn": state.turn,
		"interactionCount": 0,
		"growthState": "inactive",
		"growthProgress": 0,
		"unitGenerationCount": 0,
		"lastGenerationEventInstanceId": "",
		"pregnancyState": "none",
		"recoveryTurnsRemaining": 0,
		"totalBirths": 0,
		"childrenBorn": 0,
		"lastBirthTurn": -1,
		"haruMilestonesReached": [],
		"haraGenerationPending": {},
		"conditionValues": _initial_condition_values(character_id),
		"conditionStates": _initial_condition_states(character_id),
	}
	state.rooms[room_id] = {"state": "occupied", "characterId": character_id}
	_queue_story_event("capture_%s" % character_id, character_id)
	_refresh_stage_unlocks()
	_resolve_capture_ending(character_id)
	_log("Character captured and assigned: %s -> %s" % [character_id, room_id])
	return true


func _queue_story_event(event_id: String, character_id: String) -> void:
	if event_id.is_empty() or get_entity("events", event_id).is_empty():
		return
	if not state.has("pendingStoryEvents") or not state.pendingStoryEvents is Array:
		state["pendingStoryEvents"] = []
	for request in state.pendingStoryEvents:
		if String(request.get("eventId", "")) == event_id and String(request.get("characterId", "")) == character_id:
			return
	state.pendingStoryEvents.append({"eventId": event_id, "characterId": character_id, "queuedTurn": int(state.turn)})


func pending_story_events() -> Array:
	var requests: Array = []
	for request in state.get("pendingStoryEvents", []):
		requests.append(request.duplicate(true))
	return requests


func complete_story_event(event_id: String) -> bool:
	var queue: Array = state.get("pendingStoryEvents", [])
	for index in range(queue.size() - 1, -1, -1):
		if String(queue[index].get("eventId", "")) == event_id:
			queue.remove_at(index)
			state["pendingStoryEvents"] = queue
			if event_id not in state.completedEvents:
				state.completedEvents.append(event_id)
			record_event_seen(event_id)
			return true
	return false


func haru_display_name() -> String:
	return String(content.get("settings", {}).get("adultCoreLoop", {}).get("statDisplayName", "孕値"))


func _queue_haru_milestones(character_id: String, before_value: int, after_value: int) -> void:
	if not state.characters.has(character_id):
		return
	var progress: Dictionary = state.characters[character_id]
	var reached: Array = progress.get("haruMilestonesReached", [])
	for threshold in [25, 50, 75, 100]:
		if before_value < threshold and after_value >= threshold and threshold not in reached:
			reached.append(threshold)
			if threshold >= 100:
				_queue_story_event("pregnancy_%s" % character_id, character_id)
			else:
				_queue_story_event("haru_%s_%d" % [character_id, threshold], character_id)
	progress["haruMilestonesReached"] = reached
	state.characters[character_id] = progress


func _haru_blocked(progress: Dictionary) -> bool:
	return String(progress.get("pregnancyState", "none")) != "none"

func special_interaction(character_id: String) -> Dictionary:
	if not state.characters.has(character_id):
		return {"ok": false, "message": "対象キャラクターがHolding Roomにいません"}
	var actions := available_character_actions(character_id)
	if actions.is_empty():
		return {"ok": false, "message": "現在の状態で発生するCharacter Eventがありません"}
	return complete_character_action(character_id, String(actions[0].get("id", "action_a")))


func available_character_actions(character_id: String) -> Array:
	if not state.characters.has(character_id):
		return []
	var progress: Dictionary = state.characters[character_id]
	var values: Dictionary = progress.get("conditionValues", {})
	var stats: Dictionary = get_entity("characters", character_id).get("conditionStats", {})
	if _haru_blocked(progress) or int(values.get("hara", 0)) >= int(stats.get("hara", {}).get("max", 100)) or not progress.get("haraGenerationPending", {}).is_empty():
		return []
	var variant := "default"
	if int(values.get("ze", 0)) >= int(stats.get("ze", {}).get("max", 100)):
		variant = "zeMax"
	elif int(values.get("ze", 0)) >= 50:
		variant = "zeMid"
	var resolved: Array = []
	for action in get_entity("characters", character_id).get("characterActions", []):
		var variant_data: Dictionary = action.get(variant, action.get("default", {}))
		resolved.append({
			"id": String(action.get("id", "action_a")),
			"displayName": String(action.get("displayName", "行動")),
			"variant": variant,
			"eventId": String(variant_data.get("eventId", "")),
			"conditionDeltas": variant_data.get("conditionDeltas", {}).duplicate(true),
		})
	return resolved


func debug_maximize_character_stat(character_id: String, stat_key: String) -> Dictionary:
	if not bool(content.get("settings", {}).get("debugToolsEnabled", false)):
		return {"ok": false, "message": "デバッグ機能はConfigで無効になっています。"}
	if not state.characters.has(character_id):
		return {"ok": false, "message": "対象キャラクターがCharacter Roomにいません。"}
	if stat_key not in ["ze", "hara"]:
		return {"ok": false, "message": "対象の状態値が不正です。"}
	var progress: Dictionary = state.characters[character_id]
	var definition := get_entity("characters", character_id)
	var spec: Dictionary = definition.get("conditionStats", {}).get(stat_key, {})
	var maximum := maxi(1, int(spec.get("max", 100)))
	var values: Dictionary = progress.get("conditionValues", _initial_condition_values(character_id))
	var states: Dictionary = progress.get("conditionStates", _initial_condition_states(character_id))
	var hara_before_debug := int(values.get("hara", 0))
	values[stat_key] = maximum
	states[stat_key] = String(spec.get("maxState", "%s_max" % stat_key))
	progress["conditionValues"] = values
	progress["conditionStates"] = states
	if stat_key == "hara" and progress.get("haraGenerationPending", {}).is_empty():
		var generation: Dictionary = definition.get("haraGeneration", {})
		progress["haraGenerationPending"] = {
			"readyTurn": int(state.turn) + maxi(1, int(generation.get("delayTurns", 1))),
			"sourceActionId": "debug_hara_max",
		}
	if stat_key == "hara":
		progress["pregnancyState"] = "pregnant"
		_record_hara_max_reached(character_id)
	state.characters[character_id] = progress
	if stat_key == "hara":
		_queue_haru_milestones(character_id, hara_before_debug, maximum)
	_log("Debug stat maximized: %s.%s" % [character_id, stat_key])
	var stat_label: String = haru_display_name() if stat_key == "hara" else String({"ze": "絶望値"}.get(stat_key, stat_key.to_upper()))
	return {"ok": true, "message": "%s値を最大化しました（ターン・食料消費なし）。" % stat_label}


func debug_reset_character_stats(character_id: String) -> Dictionary:
	if not bool(content.get("settings", {}).get("debugToolsEnabled", false)):
		return {"ok": false, "message": "デバッグ機能はConfigで無効になっています。"}
	if not state.characters.has(character_id):
		return {"ok": false, "message": "対象キャラクターがCharacter Roomにいません。"}
	var progress: Dictionary = state.characters[character_id]
	progress["conditionValues"] = _initial_condition_values(character_id)
	progress["conditionStates"] = _initial_condition_states(character_id)
	progress["haraGenerationPending"] = {}
	progress["pregnancyState"] = "none"
	progress["recoveryTurnsRemaining"] = 0
	progress["haruMilestonesReached"] = []
	state.characters[character_id] = progress
	_log("Debug stats reset: %s" % character_id)
	return {"ok": true, "message": "絶望値・孕値を初期値へ戻しました（ターン・食料消費なし）。"}


func complete_character_action(character_id: String, action_id: String) -> Dictionary:
	var selected: Dictionary = {}
	for action in available_character_actions(character_id):
		if String(action.get("id", "")) == action_id:
			selected = action
			break
	if selected.is_empty():
		return {"ok": false, "message": "このキャラクターは現在イベントを選択できません"}
	var event_id := String(selected.get("eventId", ""))
	var event_definition := get_entity("events", event_id)
	if event_definition.is_empty():
		return {"ok": false, "message": "行動に設定されたCharacter Eventが見つかりません"}
	return _complete_character_event_effects(character_id, event_id, selected.get("conditionDeltas", {}), action_id)


func resolve_character_event(character_id: String) -> Dictionary:
	if not state.characters.has(character_id):
		return {}
	var candidates: Array[Dictionary] = []
	for event_definition in content.get("events", []):
		if String(event_definition.get("type", "")) != "character_event":
			continue
		if String(event_definition.get("characterId", "")) != character_id:
			continue
		if _condition_met(event_definition.get("condition", {})):
			candidates.append(event_definition)
	candidates.sort_custom(func(a: Dictionary, b: Dictionary): return int(a.get("priority", 0)) > int(b.get("priority", 0)))
	return candidates[0] if not candidates.is_empty() else {}


func complete_character_event(character_id: String, event_id: String) -> Dictionary:
	if not state.characters.has(character_id):
		return {"ok": false, "message": "対象キャラクターがCharacter Roomにいません"}
	var event_definition := get_entity("events", event_id)
	if event_definition.is_empty() or String(event_definition.get("type", "")) != "character_event":
		return {"ok": false, "message": "Character Event設定が見つかりません"}
	return _complete_character_event_effects(character_id, event_id, event_definition.get("effects", {}).get("conditionDeltas", {}), "legacy")


func _complete_character_event_effects(character_id: String, event_id: String, deltas: Dictionary, action_id: String) -> Dictionary:
	if state.characters.has(character_id) and String(state.characters[character_id].get("pregnancyState", "none")) == "recovering":
		return {"ok": false, "message": "出産後の回復期間中です。あと%dターン孕値は上がりません。" % int(state.characters[character_id].get("recoveryTurnsRemaining", 0))}
	if not can_take_action("character_event"):
		return {"ok": false, "message": "このターンは行動上限です。ターン終了を選択してください"}
	var cost := int(content.get("settings", {}).get("foodCosts", {}).get("special_interaction", 0))
	if int(state.food) < cost:
		return {"ok": false, "message": "食料が不足しています"}
	var progress: Dictionary = state.characters[character_id]
	var before_values: Dictionary = progress.get("conditionValues", {}).duplicate(true)
	_apply_condition_deltas(character_id, progress, deltas)
	progress.interactionCount = int(progress.interactionCount) + 1
	var character_definition := get_entity("characters", character_id)
	var hara_max := int(character_definition.get("conditionStats", {}).get("hara", {}).get("max", 100))
	_queue_haru_milestones(character_id, int(before_values.get("hara", 0)), int(progress.get("conditionValues", {}).get("hara", 0)))
	progress = state.characters[character_id]
	if int(progress.get("conditionValues", {}).get("hara", 0)) >= hara_max and progress.get("haraGenerationPending", {}).is_empty():
		var generation: Dictionary = character_definition.get("haraGeneration", {})
		progress["haraGenerationPending"] = {"readyTurn": int(state.turn) + maxi(1, int(generation.get("gestationTurns", generation.get("delayTurns", 1)))), "sourceActionId": action_id}
		progress["pregnancyState"] = "pregnant"
		_record_hara_max_reached(character_id)
	state.characters[character_id] = progress
	state.food = maxi(0, int(state.food) - cost)
	if int(state.food) == 0:
		state.gameOver = true
	var context: Dictionary = state.turnContext
	context.actions.append("character_event_%s" % action_id)
	state.turnContext = context
	if state.flags.get("tutorial_first_character_event", false):
		state.flags["tutorial_first_character_event"] = false
		state.flags["tutorial_turn_guide_completed"] = true
	var after_progress: Dictionary = state.characters[character_id]
	var condition_result := {
		"characterId": character_id,
		"before": before_values,
		"after": after_progress.get("conditionValues", {}).duplicate(true),
		"states": after_progress.get("conditionStates", {}).duplicate(true),
	}
	context = state.turnContext
	context["characterCondition"] = condition_result
	state.turnContext = context
	return {
		"ok": true,
		"eventId": event_id,
		"message": "Character Event完了 / Interaction %d" % after_progress.interactionCount,
		"characterCondition": condition_result,
		"turnPending": true,
	}


func complete_tutorial(character_id: String) -> Dictionary:
	state.flags["tutorial_completed"] = true
	state.flags["tutorial_first_character_event"] = true
	_refresh_stage_unlocks()
	var added_ids: Array[String] = []
	if state.characters.has(character_id):
		added_ids.append(character_id)
		_mark_characters_reported(added_ids)
	return {
		"resultType": "tutorial_complete",
		"foodBefore": int(active_battle.get("foodAtStart", state.food)),
		"foodAfter": int(state.food),
		"foodDelta": int(state.food) - int(active_battle.get("foodAtStart", state.food)),
		"addedCharacterIds": added_ids,
		"nextTurn": int(state.turn),
	}


func dispatch_exploration() -> Dictionary:
	if not can_take_action("dispatch"):
		return {"ok": false, "message": "探索依頼後はターン終了まで他の行動を実行できません"}
	var cost := int(content.get("settings", {}).get("foodCosts", {}).get("dispatch", 0))
	if int(state.food) < cost:
		return {"ok": false, "message": "食料が不足しています"}
	state.food = maxi(0, int(state.food) - cost)
	if int(state.food) == 0:
		state.gameOver = true
	_add_food(int(content.get("settings", {}).get("dispatchFoodReward", 5)))
	var context: Dictionary = state.turnContext
	context["dispatchUsed"] = true
	context["actionLocked"] = true
	context.actions.append("dispatch")
	state.turnContext = context
	state["dispatchCount"] = int(state.get("dispatchCount", 0)) + 1
	var brought_character_id := ""
	var report_event_id := ""
	var report_text := ""
	for milestone in content.get("dispatchCharacters", []):
		var completed: Array = state.get("completedDispatchMilestones", [])
		if int(milestone.get("dispatchCount", -1)) > int(state.dispatchCount) or String(milestone.id) in completed or not _condition_met(milestone.get("condition", {})):
			continue
		completed.append(String(milestone.id))
		state["completedDispatchMilestones"] = completed
		var character_id := String(milestone.get("characterId", ""))
		if not character_id.is_empty() and capture_character(character_id, "dispatch"):
			brought_character_id = character_id
		var flag_id := String(milestone.get("flagId", ""))
		if not flag_id.is_empty():
			state.flags[flag_id] = true
		report_event_id = String(milestone.get("eventId", ""))
		if not report_event_id.is_empty():
			_queue_discovery_event(report_event_id, character_id)
		report_text = String(milestone.get("reportText", ""))
	_refresh_stage_unlocks()
	var message := "探索依頼 %d回目完了。ターン終了を選択してください。" % int(state.dispatchCount)
	if not report_text.is_empty():
		message += " " + report_text
	return {"ok": true, "message": message, "dispatchCount": int(state.dispatchCount), "broughtCharacterId": brought_character_id, "reportEventId": report_event_id, "reportText": report_text}


func sleep_turn() -> Dictionary:
	return end_current_turn("end_turn_button")


func can_take_action(action_id: String) -> bool:
	if not pending_hara_max_events().is_empty():
		return false
	var context: Dictionary = state.get("turnContext", {})
	if bool(context.get("actionLocked", false)):
		return false
	if int(context.get("explorationCount", 0)) >= 2:
		return false
	return true


func end_current_turn(action_id := "end_turn_button") -> Dictionary:
	if not pending_hara_max_events().is_empty():
		return {"ok": false, "message": "出産イベントを完了してから次のターンへ進んでください。"}
	var context: Dictionary = state.get("turnContext", {})
	var result := _end_turn(0, action_id, context.get("snapshot", _turn_snapshot()))
	_reset_turn_context()
	return {"ok": true, "message": "ターンを終了しました", "turnResult": result}


func end_turn_after_battle() -> Dictionary:
	return end_current_turn("battle_victory")


func explore_stage(stage_id: String, command: String) -> Dictionary:
	if not state.stages.has(stage_id) or state.stages[stage_id].state == "locked":
		return {"ok": false, "message": "ステージは未開放です"}
	if command == "leave":
		return {"ok": true, "message": "巣穴へ戻りました", "left": true}
	if command not in ["advance", "search", "backtrack"]:
		return {"ok": false, "message": "探索コマンドが不正です"}
	if command == "backtrack" and int(state.stages[stage_id].get("progress", 0)) <= 0:
		return {"ok": false, "message": "ここがこの地域の入口です"}
	if not can_take_action("explore"):
		return {"ok": false, "message": "このターンは行動上限です。ターン終了を選択してください"}
	var cost := int(content.get("settings", {}).get("foodCosts", {}).get("explore", 0))
	if int(state.food) < cost:
		return {"ok": false, "message": "探索に必要な食料がありません"}
	var stage_def := get_entity("stages", stage_id)
	var runtime: Dictionary = state.stages[stage_id]
	var already_cleared := String(runtime.state) == "cleared"
	var exploration_event: Dictionary = {}
	if command == "advance":
		for lock in stage_def.get("advanceLocks", []):
			if int(lock.get("fromProgress", -1)) == int(runtime.progress) and not _condition_met(lock.get("condition", {})):
				return {"ok": false, "message": String(lock.get("message", "先へ進む条件を満たしていません。")), "blocked": true}
		runtime.progress = int(runtime.progress) + 1
	elif command == "backtrack":
		runtime.progress = maxi(0, int(runtime.progress) - 1)
	else:
		runtime["searchCount"] = int(runtime.get("searchCount", 0)) + 1
		exploration_event = _next_exploration_event(stage_id)
		if not exploration_event.is_empty():
			var exploration_id := String(exploration_event.get("id", ""))
			if exploration_id not in state.completedExplorationEvents and exploration_event.get("once", true) and String(exploration_event.get("battleId", "")).is_empty():
				state.completedExplorationEvents.append(exploration_id)
			if exploration_event.get("recruitWithoutBattle", false):
				capture_character(String(exploration_event.get("characterId", "")), "exploration")
				_queue_discovery_event(String(exploration_event.get("eventId", "")), String(exploration_event.get("characterId", "")))
				exploration_event = exploration_event.duplicate(true)
				exploration_event["eventId"] = ""
			var information_id := String(exploration_event.get("informationId", ""))
			if not information_id.is_empty() and information_id not in state.information:
				state.information.append(information_id)
		else:
			var reward: Dictionary = stage_def.get("exploreReward", {})
			_add_food(int(reward.get("food", 0)))
			var item_id := String(reward.get("itemId", ""))
			if not item_id.is_empty():
				state.items[item_id] = int(state.items.get(item_id, 0)) + 1
	runtime.state = "cleared" if already_cleared else "exploring"
	state.stages[stage_id] = runtime
	state.food = maxi(0, int(state.food) - cost)
	if int(state.food) == 0:
		state.gameOver = true
	var context: Dictionary = state.turnContext
	context["explorationCount"] = int(context.get("explorationCount", 0)) + 1
	context.actions.append("explore_%s" % command)
	if int(context.explorationCount) >= 2 and exploration_event.is_empty():
		context["actionLocked"] = true
	state.turnContext = context
	var cleared := false
	var ending_event_id := ""
	var ending_type := ""
	var result_message := "%s 進行度 %d" % [stage_def.get("displayName", stage_id), runtime.progress]
	if int(runtime.progress) >= int(stage_def.get("clearProgress", 1)):
		runtime.state = "cleared"
		state.stages[stage_id] = runtime
		_refresh_stage_unlocks()
		var ending_result := check_ending_conditions() if command != "backtrack" else {}
		if ending_result.is_empty() and command != "backtrack":
			ending_result = resolve_stage_ending(stage_id)
		if not ending_result.is_empty():
			if not bool(state.get("ending", false)):
				apply_ending(String(ending_result.get("type", "standard")), String(ending_result.get("eventId", "")))
			ending_event_id = String(ending_result.get("eventId", ""))
			ending_type = String(ending_result.get("type", "standard"))
			state["endingEventId"] = ending_event_id
			state["endingType"] = ending_type
		cleared = true
		result_message = "%sを攻略しました" % stage_def.get("displayName", stage_id)
	var result := {
		"ok": true,
		"message": result_message,
		"cleared": cleared,
		"ending": state.ending,
		"endingEventId": ending_event_id,
		"endingType": ending_type,
		"eventId": exploration_event.get("eventId", stage_def.get("exploreReward", {}).get("eventId", "")) if command == "search" else "",
		"turnPending": true,
	}
	if not exploration_event.is_empty():
		result["explorationEventId"] = String(exploration_event.get("id", ""))
		result["informationId"] = String(exploration_event.get("informationId", ""))
		result["encounterBattleId"] = String(exploration_event.get("battleId", ""))
		result["encounterCharacterId"] = String(exploration_event.get("characterId", ""))
		if not String(result.informationId).is_empty():
			context = state.turnContext
			context.informationGainedIds.append(String(result.informationId))
			state.turnContext = context
	return result


func hara_max_ending_target_character_ids() -> Array[String]:
	var targets: Array[String] = []
	for character in content.get("characters", []):
		var character_id := String(character.get("id", ""))
		if not character_id.is_empty() and not character.get("haraGeneration", {}).is_empty() and character.get("conditionStats", {}).has("hara"):
			targets.append(character_id)
	targets.sort()
	return targets


func all_hara_max_ending_requirements_met() -> bool:
	var targets := hara_max_ending_target_character_ids()
	if targets.is_empty():
		return false
	var reached: Array = state.get("haraMaxReachedCharacterIds", [])
	for character_id in targets:
		if character_id not in reached:
			return false
	return true


func hara_max_ending_progress() -> Dictionary:
	var targets := hara_max_ending_target_character_ids()
	var reached: Array = state.get("haraMaxReachedCharacterIds", [])
	var completed: Array[String] = []
	var remaining: Array[String] = []
	for character_id in targets:
		if character_id in reached:
			completed.append(character_id)
		else:
			remaining.append(character_id)
	return {
		"completed": completed,
		"remaining": remaining,
		"completedCount": completed.size(),
		"targetCount": targets.size(),
		"allCompleted": not targets.is_empty() and remaining.is_empty(),
	}


func ending_settings() -> Dictionary:
	return content.get("settings", {}).get("endings", {})


func total_birth_capacity() -> int:
	var total := 0
	for character_id in hara_max_ending_target_character_ids():
		var generation: Dictionary = get_entity("characters", character_id).get("haraGeneration", {})
		total += maxi(1, int(generation.get("count", 1)))
	return total


func domination_requirements_met() -> bool:
	var targets := hara_max_ending_target_character_ids()
	if targets.is_empty() or state.get("characters", {}).size() < targets.size():
		return false
	for character_id in targets:
		if not state.characters.has(character_id):
			return false
		if int(state.characters[character_id].get("totalBirths", 0)) < 1:
			return false
	var ratio := float(ending_settings().get("dominationTotalChildrenRatio", 0.5))
	var needed := int(ceil(float(total_birth_capacity()) * ratio))
	return int(state.get("totalChildrenBorn", 0)) >= needed


func prosperity_requirements_met() -> bool:
	var threshold := int(ending_settings().get("prosperityGoblinCount", 45))
	return threshold > 0 and int(state.get("goblinCount", 0)) >= threshold


func _domination_route_armed() -> bool:
	if state.characters.size() < content.get("characters", []).size():
		return false
	var settings: Dictionary = ending_settings()
	var ratio := float(settings.get("dominationTotalChildrenRatio", 0.5))
	var needed := int(ceil(ratio * float(maxi(total_birth_capacity(), 1))))
	var clear_id := String(content.get("settings", {}).get("clearCharacterId", ""))
	for character in content.get("characters", []):
		var character_id := String(character.get("id", ""))
		var progress: Dictionary = state.characters.get(character_id, {})
		if progress.is_empty():
			return false
		if character_id != clear_id and int(progress.get("totalBirths", 0)) < 1:
			return false
	var clear_count := 0
	for character in content.get("characters", []):
		if String(character.get("id", "")) == clear_id:
			clear_count = maxi(1, int(character.get("haraGeneration", {}).get("count", 1)))
	return int(state.totalChildrenBorn) >= needed - clear_count


func apply_ending(ending_type: String, event_id: String) -> Dictionary:
	if bool(state.get("ending", false)):
		return {}
	state["ending"] = true
	state["endingType"] = ending_type
	state["endingEventId"] = event_id
	if not state.has("endingsUnlocked") or not state.endingsUnlocked is Array:
		state["endingsUnlocked"] = []
	if ending_type not in state.endingsUnlocked:
		state.endingsUnlocked.append(ending_type)
	record_event_seen(event_id)
	save_gallery_unlocks()
	_log("Ending reached: %s (%s)" % [ending_type, event_id])
	return {"eventId": event_id, "type": ending_type}


func check_ending_conditions() -> Dictionary:
	if bool(state.get("ending", false)):
		return {}
	if bool(state.get("gameOver", false)):
		return apply_ending("defeat", "event_ending_defeat")
	if domination_requirements_met():
		return apply_ending("domination", "event_ending_domination")
	if prosperity_requirements_met():
		return apply_ending("prosperity", "event_ending_prosperity")
	var turn_limit := int(ending_settings().get("turnLimit", 0))
	if turn_limit > 0 and int(state.get("turn", 1)) > turn_limit:
		state["gameOver"] = true
		return apply_ending("defeat", "event_ending_defeat")
	return {}


func record_event_seen(event_id: String) -> bool:
	if event_id.is_empty() or get_entity("events", event_id).is_empty():
		return false
	if not state.has("seenEventIds") or not state.seenEventIds is Array:
		state["seenEventIds"] = []
	var changed := false
	if event_id not in state.seenEventIds:
		state.seenEventIds.append(event_id)
		changed = true
	if is_character_event_gallery_candidate(event_id):
		if not state.has("unlockedCharacterEventIds") or not state.unlockedCharacterEventIds is Array:
			state["unlockedCharacterEventIds"] = []
		if event_id not in state.unlockedCharacterEventIds:
			state.unlockedCharacterEventIds.append(event_id)
			changed = true
	if changed:
		save_gallery_unlocks()
	return changed


func gallery_entries(character_filter := "") -> Array:
	var entries: Array = []
	for event_definition in content.get("events", []):
		var event_id := String(event_definition.get("id", ""))
		var character_id := String(event_definition.get("characterId", ""))
		if not character_filter.is_empty():
			if character_filter == "story":
				if not character_id.is_empty():
					continue
			elif character_id != character_filter:
				continue
		entries.append({
			"event": event_definition,
			"eventId": event_id,
			"characterId": character_id,
			"seen": event_id in state.get("seenEventIds", []),
		})
	entries.sort_custom(func(a: Dictionary, b: Dictionary):
		var a_key := "%s/%s" % [String(a.get("characterId", "")), String(a.event.get("displayName", a.get("eventId", "")))]
		var b_key := "%s/%s" % [String(b.get("characterId", "")), String(b.event.get("displayName", b.get("eventId", "")))]
		return a_key < b_key
	)
	return entries


func resolve_stage_ending(stage_id: String) -> Dictionary:
	var stage := get_entity("stages", stage_id)
	if stage.is_empty():
		return {}
	var standard_event_id := String(stage.get("endingEventId", ""))
	if domination_requirements_met():
		return {"eventId": "event_ending_domination", "type": "domination"}
	if all_hara_max_ending_requirements_met():
		return {"eventId": String(content.get("settings", {}).get("allHaraMaxEndingEventId", "event_ending_all_hara_max")), "type": "all_hara_max"}
	if not standard_event_id.is_empty():
		return {"eventId": standard_event_id, "type": "standard"}
	return {}


func _record_hara_max_reached(character_id: String) -> void:
	if character_id not in hara_max_ending_target_character_ids():
		return
	if not state.has("haraMaxReachedCharacterIds") or not state.haraMaxReachedCharacterIds is Array:
		state["haraMaxReachedCharacterIds"] = []
	if not state.has("pendingStoryEvents") or not state.pendingStoryEvents is Array:
		state["pendingStoryEvents"] = []
	if not state.has("totalChildrenBorn"):
		state["totalChildrenBorn"] = 0
	if character_id not in state.haraMaxReachedCharacterIds:
		state.haraMaxReachedCharacterIds.append(character_id)
		_log("Haru MAX (pregnancy) reached for ending: %s" % character_id)
		if all_hara_max_ending_requirements_met():
			_queue_story_event("event_ending_all_hara_max", character_id)


func _next_exploration_event(stage_id: String) -> Dictionary:
	var candidates: Array[Dictionary] = []
	for event_definition in content.get("explorationEvents", []):
		if String(event_definition.get("stageId", "")) != stage_id:
			continue
		if event_definition.get("once", true) and String(event_definition.get("id", "")) in state.completedExplorationEvents:
			continue
		if _condition_met(event_definition.get("condition", {})):
			candidates.append(event_definition)
	candidates.sort_custom(func(a: Dictionary, b: Dictionary): return int(a.get("priority", 0)) > int(b.get("priority", 0)))
	return candidates[0] if not candidates.is_empty() else {}


func _resolve_capture_ending(character_id: String) -> void:
	if character_id != String(content.get("settings", {}).get("clearCharacterId", "")):
		return
	var settings: Dictionary = content.get("settings", {})
	# Domination route: if this capture completes the full set and every other
	# character has already given birth with enough total children, the game
	# does not end yet; the domination ending fires at the final character's
	# first birth instead.
	if _domination_route_armed():
		state["awaitingDomination"] = true
		_log("Domination route armed by final capture")
		return
	if domination_requirements_met():
		apply_ending("domination", "event_ending_domination")
	elif all_hara_max_ending_requirements_met():
		apply_ending("all_hara_max", String(settings.get("allHaraMaxEndingEventId", "event_ending_all_hara_max")))
	else:
		apply_ending("standard", String(settings.get("endingEventId", "event_ending")))
	_log("Campaign cleared by character capture: %s" % character_id)


func stage_is_available(stage_id: String) -> bool:
	return state.stages.has(stage_id) and state.stages[stage_id].state != "locked"


const SAVE_SLOT_COUNT := 3


static func save_slot_path(slot: int) -> String:
	# Slot 1 keeps the historical single-save path so existing saves stay
	# visible (and loadable) as slot 1 after the multi-slot update.
	if slot <= 1:
		return "user://save_campaign_v4.json"
	return "user://save_campaign_v4_slot%d.json" % slot


func save_to_slot(slot: int) -> bool:
	return save_to_path(save_slot_path(slot))


func load_from_slot(slot: int) -> bool:
	return load_from_path(save_slot_path(slot))


func save_to_path(path: String = "user://save_campaign_v4.json") -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(state, "  "))
	return true


func load_from_path(path: String = "user://save_campaign_v4.json") -> bool:
	if not FileAccess.file_exists(path):
		return false
	var file := FileAccess.open(path, FileAccess.READ)
	var parsed = JSON.parse_string(file.get_as_text())
	if not parsed is Dictionary:
		return false
	state = parsed
	_normalize_loaded_character_state()
	_refresh_stage_unlocks()
	return true


func _queue_discovery_event(event_id: String, character_id: String) -> void:
	if event_id.is_empty():
		return
	var queue: Array = state.get("discoveryEventQueue", [])
	for request in queue:
		if String(request.eventId) == event_id:
			return
	queue.append({"eventId": event_id, "characterId": character_id, "queuedTurn": int(state.turn)})
	state["discoveryEventQueue"] = queue


func pending_discovery_events() -> Array:
	var ready: Array = []
	for request in state.get("discoveryEventQueue", []):
		if int(request.queuedTurn) < int(state.turn):
			ready.append(request.duplicate(true))
	return ready


func complete_event(event_id: String) -> void:
	var queue: Array = state.get("discoveryEventQueue", [])
	for index in range(queue.size() - 1, -1, -1):
		if String(queue[index].eventId) == event_id and int(queue[index].queuedTurn) < int(state.turn):
			queue.remove_at(index)
	state["discoveryEventQueue"] = queue
	if event_id not in state.completedEvents:
		state.completedEvents.append(event_id)


func is_character_event_gallery_candidate(event_id: String) -> bool:
	var event_definition := get_entity("events", event_id)
	if event_definition.is_empty() or String(event_definition.get("type", "")) != "character_event":
		return false
	var character_id := String(event_definition.get("characterId", ""))
	if character_id.is_empty() or get_entity("characters", character_id).is_empty():
		return false
	for node in event_definition.get("nodes", []):
		if not String(node.get("eventCgId", "")).is_empty():
			return true
	return false


func character_event_gallery_candidates() -> Array:
	var candidates: Array = []
	for event_definition in content.get("events", []):
		if is_character_event_gallery_candidate(String(event_definition.get("id", ""))):
			candidates.append(event_definition)
	candidates.sort_custom(func(a: Dictionary, b: Dictionary):
		var a_key := "%s/%s" % [a.get("characterId", ""), a.get("displayName", a.get("id", ""))]
		var b_key := "%s/%s" % [b.get("characterId", ""), b.get("displayName", b.get("id", ""))]
		return a_key < b_key
	)
	return candidates


func unlocked_character_event_gallery_entries() -> Array:
	var unlocked: Array = state.get("unlockedCharacterEventIds", [])
	var entries: Array = []
	for event_definition in character_event_gallery_candidates():
		if String(event_definition.get("id", "")) in unlocked:
			entries.append(event_definition)
	return entries


func unlock_character_event_gallery(event_id: String, path: String = DEFAULT_GALLERY_PATH) -> bool:
	if not is_character_event_gallery_candidate(event_id):
		return false
	if not state.has("unlockedCharacterEventIds") or not state.unlockedCharacterEventIds is Array:
		state["unlockedCharacterEventIds"] = []
	if event_id not in state.unlockedCharacterEventIds:
		state.unlockedCharacterEventIds.append(event_id)
		save_gallery_unlocks(path)
	return true


func save_gallery_unlocks(path: String = DEFAULT_GALLERY_PATH) -> bool:
	var filtered_ids: Array = []
	for event_id in state.get("seenEventIds", []):
		var normalized_id := String(event_id)
		if not get_entity("events", normalized_id).is_empty() and normalized_id not in filtered_ids:
			filtered_ids.append(normalized_id)
	for event_id in state.get("unlockedCharacterEventIds", []):
		var normalized_id := String(event_id)
		if is_character_event_gallery_candidate(normalized_id) and normalized_id not in filtered_ids:
			filtered_ids.append(normalized_id)
	var endings: Array = []
	for ending_type in state.get("endingsUnlocked", []):
		if String(ending_type) not in endings:
			endings.append(String(ending_type))
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify({"version": 2, "eventIds": filtered_ids, "endings": endings}, "  "))
	return true


func load_gallery_unlocks(path: String = DEFAULT_GALLERY_PATH) -> bool:
	if not state.has("unlockedCharacterEventIds") or not state.unlockedCharacterEventIds is Array:
		state["unlockedCharacterEventIds"] = []
	if not FileAccess.file_exists(path):
		return false
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return false
	var parsed = JSON.parse_string(file.get_as_text())
	if not parsed is Dictionary or not parsed.get("eventIds", []) is Array:
		return false
	if not state.has("seenEventIds") or not state.seenEventIds is Array:
		state["seenEventIds"] = []
	if not state.has("endingsUnlocked") or not state.endingsUnlocked is Array:
		state["endingsUnlocked"] = []
	for event_id in parsed.get("eventIds", []):
		var normalized_id := String(event_id)
		if not get_entity("events", normalized_id).is_empty() and normalized_id not in state.seenEventIds:
			state.seenEventIds.append(normalized_id)
		if is_character_event_gallery_candidate(normalized_id) and normalized_id not in state.unlockedCharacterEventIds:
			state.unlockedCharacterEventIds.append(normalized_id)
	for ending_type in parsed.get("endings", []):
		if String(ending_type) not in state.endingsUnlocked:
			state.endingsUnlocked.append(String(ending_type))
	return true


func _turn_snapshot() -> Dictionary:
	return {
		"turn": int(state.turn),
		"food": int(state.food),
		"goblinCount": int(state.goblinCount),
	}


func _end_turn(food_cost: int, action_id := "system", turn_snapshot: Dictionary = {}) -> Dictionary:
	var before := turn_snapshot if not turn_snapshot.is_empty() else _turn_snapshot()
	var ended_turn := int(state.turn)
	state.food = maxi(0, int(state.food) - food_cost)
	var hara_max_event_requests: Array = []
	for character_id in state.characters.keys():
		var progress: Dictionary = state.characters[character_id]
		if String(progress.get("pregnancyState", "none")) == "recovering" and int(progress.get("recoveryTurnsRemaining", 0)) > 0:
			progress["recoveryTurnsRemaining"] = int(progress.get("recoveryTurnsRemaining", 0)) - 1
			if int(progress.get("recoveryTurnsRemaining", 0)) <= 0:
				progress["pregnancyState"] = "none"
				_log("Recovery finished, haru can accumulate again: %s" % character_id)
		var pending: Dictionary = progress.get("haraGenerationPending", {})
		var ready_threshold := ended_turn + (1 if int(content.settings.get("campaign", {}).get("version", 0)) >= 4 else 0)
		if not pending.is_empty() and int(pending.get("readyTurn", 999999)) <= ready_threshold:
			var definition := get_entity("characters", String(character_id))
			var generation: Dictionary = definition.get("haraGeneration", {})
			pending["eventState"] = "ready"
			pending["eventId"] = String(generation.get("maxEventId", ""))
			progress["haraGenerationPending"] = pending
			hara_max_event_requests.append({
				"characterId": String(character_id),
				"eventId": String(pending.get("eventId", "")),
				"haraValue": int(progress.get("conditionValues", {}).get("hara", 0)),
				"haraMax": int(definition.get("conditionStats", {}).get("hara", {}).get("max", 100)),
			})
		if progress.growthState == "incubating":
			progress.growthProgress = int(progress.growthProgress) + 1
			var definition := get_entity("characters", character_id)
			var threshold := int(definition.get("progression", {}).get("growthThreshold", 1))
			if int(progress.growthProgress) >= threshold:
				progress.growthState = "ready"
				state.characters[character_id] = progress
				_complete_unit_generation(character_id)
				progress = state.characters[character_id]
		state.characters[character_id] = progress
	if int(state.food) == 0:
		state.gameOver = true
	state.turn = int(state.turn) + 1
	check_ending_conditions()
	_refresh_stage_unlocks()
	var added_character_ids: Array[String] = []
	for character_id in state.characters.keys():
		if int(state.characters[character_id].get("acquiredTurn", -1)) == ended_turn and character_id not in state.get("reportedCharacterIds", []):
			added_character_ids.append(String(character_id))
	_mark_characters_reported(added_character_ids)
	return {
		"actionId": action_id,
		"turnEnded": ended_turn,
		"nextTurn": int(state.turn),
		"foodBefore": int(before.get("food", state.food)),
		"foodAfter": int(state.food),
		"foodDelta": int(state.food) - int(before.get("food", state.food)),
		"goblinBefore": int(before.get("goblinCount", state.goblinCount)),
		"goblinAfter": int(state.goblinCount),
		"goblinDelta": int(state.goblinCount) - int(before.get("goblinCount", state.goblinCount)),
		"addedCharacterIds": added_character_ids,
		"haraMaxEventRequests": hara_max_event_requests,
		"haraGenerationResults": [],
		"informationGainedIds": state.get("turnContext", {}).get("informationGainedIds", []).duplicate(),
		"characterCondition": state.get("turnContext", {}).get("characterCondition", {}).duplicate(true),
		"gameOver": bool(state.gameOver),
		"ending": bool(state.get("ending", false)),
		"endingType": String(state.get("endingType", "")),
		"endingEventId": String(state.get("endingEventId", "")),
	}


func _mark_characters_reported(character_ids: Array) -> void:
	if not state.has("reportedCharacterIds") or not state.reportedCharacterIds is Array:
		state["reportedCharacterIds"] = []
	for character_id in character_ids:
		if character_id not in state.reportedCharacterIds:
			state.reportedCharacterIds.append(character_id)


func pending_hara_max_events() -> Array:
	var requests: Array = []
	for character_id in state.get("characters", {}).keys():
		var progress: Dictionary = state.characters[character_id]
		var pending: Dictionary = progress.get("haraGenerationPending", {})
		if pending.is_empty():
			continue
		if String(pending.get("eventState", "")) != "ready" and int(pending.get("readyTurn", 999999)) >= int(state.get("turn", 1)):
			continue
		var definition := get_entity("characters", String(character_id))
		var generation: Dictionary = definition.get("haraGeneration", {})
		requests.append({
			"characterId": String(character_id),
			"eventId": String(pending.get("eventId", generation.get("maxEventId", ""))),
			"haraValue": int(progress.get("conditionValues", {}).get("hara", 0)),
			"haraMax": int(definition.get("conditionStats", {}).get("hara", {}).get("max", 100)),
		})
	requests.sort_custom(func(a: Dictionary, b: Dictionary): return String(a.get("characterId", "")) < String(b.get("characterId", "")))
	return requests


func complete_hara_max_event(character_id: String, event_id: String) -> Dictionary:
	if not state.characters.has(character_id):
		return {"ok": false, "message": "対象キャラクターがCharacter Roomにいません。"}
	var progress: Dictionary = state.characters[character_id]
	var pending: Dictionary = progress.get("haraGenerationPending", {})
	if pending.is_empty() or (String(pending.get("eventState", "")) != "ready" and int(pending.get("readyTurn", 999999)) >= int(state.get("turn", 1))):
		return {"ok": false, "message": "完了可能な出産イベントがありません。"}
	var definition := get_entity("characters", character_id)
	_record_hara_max_reached(character_id)
	var generation: Dictionary = definition.get("haraGeneration", {})
	var configured_event_id := String(generation.get("maxEventId", ""))
	if configured_event_id.is_empty() or event_id != configured_event_id:
		return {"ok": false, "message": "出産イベントの設定が一致しません。"}
	var unit_id := String(generation.get("unitId", "goblin_normal"))
	var count := maxi(1, int(generation.get("count", 1)))
	var goblin_before := int(state.goblinCount)
	state.unitCounts[unit_id] = int(state.unitCounts.get(unit_id, 0)) + count
	state.goblinCount = goblin_before + count
	var granted: Array = generation.get("grantedAbilityIds", []).duplicate()
	var newly_granted: Array = []
	for ability_id in granted:
		if ability_id not in state.abilities:
			state.abilities.append(ability_id)
			newly_granted.append(ability_id)
	var values: Dictionary = progress.get("conditionValues", {})
	values["hara"] = int(generation.get("resetValue", 0))
	progress["conditionValues"] = values
	_apply_condition_deltas(character_id, progress, {})
	progress["haraGenerationPending"] = {}
	progress["unitGenerationCount"] = int(progress.get("unitGenerationCount", 0)) + 1
	progress["lastHaraMaxEventId"] = event_id
	var recovery_turns := maxi(0, int(generation.get("recoveryTurns", 3)))
	progress["pregnancyState"] = "recovering" if recovery_turns > 0 else "none"
	progress["recoveryTurnsRemaining"] = recovery_turns
	progress["totalBirths"] = int(progress.get("totalBirths", 0)) + 1
	progress["childrenBorn"] = int(progress.get("childrenBorn", 0)) + count
	progress["lastBirthTurn"] = int(state.turn)
	progress["haruMilestonesReached"] = []
	state["totalChildrenBorn"] = int(state.get("totalChildrenBorn", 0)) + count
	state.characters[character_id] = progress
	_queue_story_event("postbirth_%s" % character_id, character_id)
	_refresh_stage_unlocks()
	check_ending_conditions()
	var unit := get_entity("goblinUnits", unit_id)
	var is_special := not granted.is_empty() or String(unit.get("unitType", "normal")) != "normal"
	_log("Birth event completed: %s -> %s x%d" % [character_id, unit_id, count])
	return {
		"ok": true,
		"message": "出産イベントが完了しました。",
		"characterId": character_id,
		"eventId": event_id,
		"unitId": unit_id,
		"count": count,
		"goblinBefore": goblin_before,
		"goblinAfter": int(state.goblinCount),
		"goblinDelta": count,
		"grantedAbilityIds": granted,
		"newlyGrantedAbilityIds": newly_granted,
		"specialUnitGenerated": is_special,
		"haraAfter": int(progress.get("conditionValues", {}).get("hara", 0)),
		"birthCount": count,
		"childrenBornTotal": int(progress.get("childrenBorn", 0)),
		"recoveryTurns": int(progress.get("recoveryTurnsRemaining", 0)),
		"totalChildrenBorn": int(state.get("totalChildrenBorn", 0)),
	}


func _complete_unit_generation(character_id: String) -> void:
	var progress: Dictionary = state.characters[character_id]
	if progress.growthState != "ready":
		return
	var execution_id := "%s_%d" % [character_id, state.turn]
	if progress.lastGenerationEventInstanceId == execution_id:
		return
	var definition := get_entity("characters", character_id)
	var progression: Dictionary = definition.get("progression", {})
	var unit_id := String(progression.get("generatedUnitId", "goblin_normal"))
	var count := int(progression.get("generatedCount", 1))
	state.unitCounts[unit_id] = int(state.unitCounts.get(unit_id, 0)) + count
	state.goblinCount = int(state.goblinCount) + count
	var unit := get_entity("goblinUnits", unit_id)
	for ability_id in unit.get("abilityIds", []):
		if ability_id not in state.abilities:
			state.abilities.append(ability_id)
	progress.growthState = "completed"
	progress.unitGenerationCount = int(progress.unitGenerationCount) + 1
	progress.lastGenerationEventInstanceId = execution_id
	state.characters[character_id] = progress
	_log("Unit Generation Event completed: %s x%d" % [unit_id, count])
	_refresh_stage_unlocks()


func _refresh_stage_unlocks() -> void:
	for stage in content.get("stages", []):
		var stage_id := String(stage.id)
		if not state.stages.has(stage_id):
			state.stages[stage_id] = {"state": "locked", "progress": 0, "searchCount": 0}
		var runtime: Dictionary = state.stages[stage_id]
		if not runtime.has("searchCount"):
			runtime["searchCount"] = 0
		if runtime.state == "cleared":
			continue
		if _condition_met(stage.get("unlockCondition", {})):
			if runtime.state == "locked":
				runtime.state = "available"
		else:
			runtime.state = "locked"
		state.stages[stage_id] = runtime


func _condition_met(condition: Dictionary) -> bool:
	if condition.is_empty():
		return true
	if condition.has("all"):
		for child in condition.all:
			if not _condition_met(child):
				return false
		return true
	if condition.has("any"):
		for child in condition.any:
			if _condition_met(child):
				return true
		return false
	if condition.has("not"):
		return not _condition_met(condition.not)
	match String(condition.get("type", "")):
		"flag": return state.flags.get(String(condition.get("id", "")), false) == condition.get("value", true)
		"item": return int(state.items.get(String(condition.get("id", "")), 0)) > 0
		"ability": return String(condition.get("id", "")) in state.abilities
		"stage_cleared": return state.stages.get(String(condition.get("id", "")), {}).get("state", "locked") == "cleared"
		"information": return String(condition.get("id", "")) in state.information
		"character_captured": return state.characters.has(String(condition.get("id", "")))
		"dispatch_count": return int(state.get("dispatchCount", 0)) >= int(condition.get("value", 0))
		"stage_progress": return int(state.stages.get(String(condition.get("id", "")), {}).get("progress", 0)) == int(condition.get("value", 0))
		"character_state":
			var character_id := String(condition.get("id", ""))
			var state_key := String(condition.get("stat", "ze"))
			return String(state.characters.get(character_id, {}).get("conditionStates", {}).get(state_key, "normal")) == String(condition.get("value", "normal"))
		"character_value":
			var character_id := String(condition.get("id", ""))
			var stat_key := String(condition.get("stat", "ze"))
			var current_value := int(state.characters.get(character_id, {}).get("conditionValues", {}).get(stat_key, 0))
			var target_value := int(condition.get("value", 0))
			match String(condition.get("operator", "gte")):
				"lt": return current_value < target_value
				"lte": return current_value <= target_value
				"eq": return current_value == target_value
				"gt": return current_value > target_value
				_: return current_value >= target_value
		"turn": return int(state.turn) >= int(condition.get("value", 0))
		"goblin_count": return int(state.goblinCount) >= int(condition.get("value", 0))
		"food": return int(state.food) >= int(condition.get("value", 0))
	return false


func _initial_condition_values(character_id: String) -> Dictionary:
	var definition := get_entity("characters", character_id)
	var stats: Dictionary = definition.get("conditionStats", {})
	var values := {}
	for key in stats.keys():
		values[key] = clampi(int(stats.get(key, {}).get("initial", 0)), 0, maxi(1, int(stats.get(key, {}).get("max", 100))))
	return values


func _initial_condition_states(character_id: String) -> Dictionary:
	var values := _initial_condition_values(character_id)
	var definition := get_entity("characters", character_id)
	var stats: Dictionary = definition.get("conditionStats", {})
	var states := {}
	for key in stats.keys():
		var spec: Dictionary = stats.get(key, {})
		states[key] = String(spec.get("maxState", "%s_max" % key)) if int(values[key]) >= maxi(1, int(spec.get("max", 100))) else String(spec.get("baseState", "normal"))
	return states


func _apply_condition_deltas(character_id: String, progress: Dictionary, deltas: Dictionary) -> void:
	var definition := get_entity("characters", character_id)
	var stats: Dictionary = definition.get("conditionStats", {})
	var values: Dictionary = progress.get("conditionValues", _initial_condition_values(character_id))
	var states: Dictionary = progress.get("conditionStates", _initial_condition_states(character_id))
	for key in stats.keys():
		var spec: Dictionary = stats.get(key, {})
		var maximum := maxi(1, int(spec.get("max", 100)))
		values[key] = clampi(int(values.get(key, 0)) + int(deltas.get(key, 0)), 0, maximum)
		states[key] = String(spec.get("maxState", "%s_max" % key)) if int(values[key]) >= maximum else String(spec.get("baseState", "normal"))
	progress["conditionValues"] = values
	progress["conditionStates"] = states


func _normalize_loaded_character_state() -> void:
	state["saveSchemaVersion"] = 3
	if not state.has("log") or not state.log is Array:
		state["log"] = []
	if not state.has("flags") or not state.flags is Dictionary:
		state["flags"] = {}
	if not state.has("information") or not state.information is Array:
		state["information"] = []
	if not state.has("completedExplorationEvents") or not state.completedExplorationEvents is Array:
		state["completedExplorationEvents"] = []
	if not state.has("unlockedCharacterEventIds") or not state.unlockedCharacterEventIds is Array:
		state["unlockedCharacterEventIds"] = []
	else:
		var valid_gallery_ids: Array = []
		for event_id in state.unlockedCharacterEventIds:
			var normalized_id := String(event_id)
			if is_character_event_gallery_candidate(normalized_id) and normalized_id not in valid_gallery_ids:
				valid_gallery_ids.append(normalized_id)
		state["unlockedCharacterEventIds"] = valid_gallery_ids
	if not state.has("haraMaxReachedCharacterIds") or not state.haraMaxReachedCharacterIds is Array:
		state["haraMaxReachedCharacterIds"] = []
	if not state.has("seenEventIds") or not state.seenEventIds is Array:
		state["seenEventIds"] = []
	else:
		var valid_seen: Array = []
		for seen_id in state.seenEventIds:
			if not get_entity("events", String(seen_id)).is_empty() and String(seen_id) not in valid_seen:
				valid_seen.append(String(seen_id))
		for legacy_id in state.get("completedEvents", []):
			if not get_entity("events", String(legacy_id)).is_empty() and String(legacy_id) not in valid_seen:
				valid_seen.append(String(legacy_id))
		state["seenEventIds"] = valid_seen
	if not state.has("endingsUnlocked") or not state.endingsUnlocked is Array:
		state["endingsUnlocked"] = []
	if not state.has("endingEventId"):
		state["endingEventId"] = ""
	if not state.has("endingType"):
		state["endingType"] = ""
	if not state.has("dispatchCount"):
		state["dispatchCount"] = int(state.get("dispatchCharacterIndex", 0))
	if not state.has("reportedCharacterIds") or not state.reportedCharacterIds is Array:
		state["reportedCharacterIds"] = []
	if bool(state.flags.get("tutorial_completed", false)) and state.get("characters", {}).has("village_girl_01") and "village_girl_01" not in state.reportedCharacterIds:
		state.reportedCharacterIds.append("village_girl_01")
	for room in content.get("rooms", []):
		if not state.get("rooms", {}).has(String(room.id)):
			state.rooms[String(room.id)] = {"state": room.get("initialState", "empty"), "characterId": ""}
	for character_id in state.get("characters", {}).keys():
		var progress: Dictionary = state.characters[character_id]
		if not progress.has("conditionValues"):
			progress["conditionValues"] = _initial_condition_values(String(character_id))
		if not progress.has("conditionStates"):
			progress["conditionStates"] = _initial_condition_states(String(character_id))
		# Drop condition keys the current content no longer defines (saves
		# written before the third stat was removed carry a harmless
		# leftover entry; it is discarded here so it can never resurface).
		var defined_stats: Dictionary = get_entity("characters", String(character_id)).get("conditionStats", {})
		for section in ["conditionValues", "conditionStates"]:
			var cleaned: Dictionary = {}
			for key in progress.get(section, {}).keys():
				if defined_stats.has(key):
					cleaned[key] = progress[section][key]
			progress[section] = cleaned
		if not progress.has("haraGenerationPending"):
			progress["haraGenerationPending"] = {}
		if not progress.has("pregnancyState"):
			progress["pregnancyState"] = "pregnant" if not progress.get("haraGenerationPending", {}).is_empty() else "none"
		if not progress.has("recoveryTurnsRemaining"):
			progress["recoveryTurnsRemaining"] = 0
		if not progress.has("totalBirths"):
			progress["totalBirths"] = int(progress.get("unitGenerationCount", 0))
		if not progress.has("childrenBorn"):
			progress["childrenBorn"] = 0
		if not progress.has("lastBirthTurn"):
			progress["lastBirthTurn"] = -1
		if not progress.has("haruMilestonesReached"):
			progress["haruMilestonesReached"] = []
		state.characters[character_id] = progress
		var definition := get_entity("characters", String(character_id))
		var hara_max := int(definition.get("conditionStats", {}).get("hara", {}).get("max", 100))
		var reached_in_old_save := int(progress.get("conditionValues", {}).get("hara", 0)) >= hara_max or int(progress.get("unitGenerationCount", 0)) > 0 or not String(progress.get("lastHaraMaxEventId", "")).is_empty()
		if reached_in_old_save:
			_record_hara_max_reached(String(character_id))
	if not state.has("turnContext") or not state.turnContext is Dictionary or not state.turnContext.has("snapshot"):
		_reset_turn_context()


func _reset_turn_context() -> void:
	state["turnContext"] = {
		"snapshot": _turn_snapshot(),
		"actions": [],
		"explorationCount": 0,
		"dispatchUsed": false,
		"actionLocked": false,
		"informationGainedIds": [],
		"characterCondition": {},
	}


func debug_progress_hints() -> Array[String]:
	var hints: Array[String] = []
	for stage in content.get("stages", []):
		var stage_id := String(stage.id)
		if state.stages.get(stage_id, {}).get("state", "locked") == "locked":
			hints.append("%s：%s" % [stage.get("displayName", stage_id), _condition_hint(stage.get("unlockCondition", {}))])
	return hints


func _condition_hint(condition: Dictionary) -> String:
	if condition.has("all"):
		var parts: Array[String] = []
		for child in condition.all: parts.append(_condition_hint(child))
		return " ＋ ".join(parts)
	match String(condition.get("type", "")):
		"information": return "探索会話で情報「%s」を取得" % condition.get("id", "")
		"ability": return "特殊能力「%s」を取得" % condition.get("id", "")
		"character_captured": return "キャラクター「%s」をCharacter Roomへ迎える" % condition.get("id", "")
		"dispatch_count": return "部下探索を%d回実行" % int(condition.get("value", 0))
		"stage_progress": return "ステージ「%s」の進度を%dにする" % [condition.get("id", ""), int(condition.get("value", 0))]
		"stage_cleared": return "ステージ「%s」を攻略" % condition.get("id", "")
		"item": return "アイテム「%s」を取得" % condition.get("id", "")
		"flag": return "進行フラグ「%s」を達成" % condition.get("id", "")
	return "条件ID %s を達成" % condition.get("id", "")


func _add_food(amount: int) -> void:
	var maximum := int(content.get("settings", {}).get("maxFood", 99))
	state.food = clampi(int(state.food) + amount, 0, maximum)


func _log(message: String) -> void:
	state.log.append("T%d %s" % [state.get("turn", 0), message])
