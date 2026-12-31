extends RefCounted

const GAME_MODEL_SCRIPT := preload("res://scripts/game_model.gd")

var model
var failures: Array[String] = []
var checkpoints: Array[String] = []


func run(game_data: Dictionary) -> Dictionary:
	if int(game_data.settings.get("campaign", {}).get("version", 0)) >= 4:
		return preload("res://scripts/campaign_v4_test.gd").new().run(game_data)
	model = GAME_MODEL_SCRIPT.new()
	model.reset(game_data)
	checkpoint("NEW GAME", "デバッグコマンドを使わず通常操作だけで開始")
	if not finish_battle("battle_tutorial_swordswoman", "lose"):
		return result()
	if not finish_battle("battle_tutorial_village_01", "win"):
		return result()
	model.complete_tutorial("village_girl_01")
	model.end_current_turn()
	checkpoint("TUTORIAL", "村娘1加入と重複しない次ターンResultを確認")

	for dispatch_count in range(1, 11):
		var dispatch_result = model.dispatch_exploration()
		if not require(dispatch_result.ok, "派遣%d回目を実行できる" % dispatch_count):
			return result()
		model.end_current_turn()
	if not require(model.state.characters.has("village_girl_02") and model.state.characters.has("town_girl_01") and model.state.characters.has("adventurer_apprentice"), "派遣1・4・8回目で3キャラクターが確定加入"):
		return result()
	if not require(model.stage_is_available("stage_thriving_town") and model.stage_is_available("stage_noble_mansion") and model.stage_is_available("stage_dungeon"), "派遣3・7・10回目で3ステージが開放"):
		return result()
	checkpoint("DISPATCH", "10回の派遣マイルストーンを完了")

	if not advance_and_encounter("stage_frontier_village", 1, "battle_village_03", "village_girl_03"):
		return result()
	if not search_and_battle("stage_thriving_town", "battle_town_02", "town_girl_02"):
		return result()
	if not advance_stage("stage_thriving_town", 1): return result()
	if not search_information("stage_thriving_town", "info_tavern_hostess"): return result()
	end_turn_if_needed()
	if not search_and_battle("stage_thriving_town", "battle_tavern_hostess", "tavern_hostess"): return result()
	if not advance_and_encounter("stage_thriving_town", 2, "battle_swordswoman", "swordswoman"): return result()

	if not search_and_battle("stage_noble_mansion", "battle_maid", "maid"): return result()
	if not advance_stage("stage_noble_mansion", 1): return result()
	if not search_information("stage_noble_mansion", "info_noble_lady_location"): return result()
	end_turn_if_needed()
	if not advance_and_encounter("stage_noble_mansion", 2, "battle_noble_lady", "noble_lady"): return result()

	if not search_and_battle("stage_dungeon", "battle_mage_apprentice", "mage_apprentice"): return result()
	if not advance_and_encounter("stage_dungeon", 1, "battle_archer", "archer"): return result()
	if not advance_and_encounter("stage_dungeon", 2, "battle_thief", "thief"): return result()

	if not reach_hara_max_normally("mage_apprentice"): return result()
	if not require(model.stage_is_available("stage_chapel"), "結界破りゴブリンで礼拝堂が開放"): return result()
	if not search_and_battle("stage_chapel", "battle_mage", "mage"): return result()
	if not advance_stage("stage_chapel", 1): return result()
	if not advance_and_encounter("stage_chapel", 2, "battle_sister", "sister"): return result()

	if not reach_hara_max_normally("thief"): return result()
	if not require(model.stage_is_available("stage_castle_town"), "ハッキングゴブリンで城下町が開放"): return result()
	if not search_and_battle("stage_castle_town", "battle_knight", "knight"): return result()
	if not require(model.stage_is_available("stage_castle"), "騎士加入で城が開放"): return result()
	if not search_and_battle("stage_castle", "battle_princess", "princess"): return result()
	if not require(model.state.ending, "お姫様加入でクリア"):
		return result()
	checkpoint("ENDING", "通常操作だけで全17キャラクター・全7ステージ・最終クリアに到達")
	return result()


func finish_battle(battle_id: String, expected: String) -> bool:
	var started = model.start_battle(battle_id)
	if not require(started.ok, "%sを開始" % battle_id): return false
	var battle_result := ""
	for _round in range(20):
		var turn = model.player_attack_turn()
		if turn.get("ended", false):
			battle_result = String(turn.get("result", ""))
			break
	if not require(battle_result == expected, "%sが%sで終了" % [battle_id, expected]): return false
	if expected == "win": model.end_turn_after_battle()
	return true


func search_and_battle(stage_id: String, battle_id: String, character_id: String) -> bool:
	end_turn_if_needed()
	var search = model.explore_stage(stage_id, "search")
	if not require(search.ok and String(search.get("encounterBattleId", "")) == battle_id, "%sで%sに遭遇" % [stage_id, character_id]): return false
	if not finish_battle(battle_id, "win"): return false
	return require(model.state.characters.has(character_id), "%sをCharacter Roomへ追加" % character_id)


func advance_and_encounter(stage_id: String, target_progress: int, battle_id: String, character_id: String) -> bool:
	if not advance_stage(stage_id, target_progress): return false
	return search_and_battle(stage_id, battle_id, character_id)


func advance_stage(stage_id: String, target_progress: int) -> bool:
	while int(model.state.stages[stage_id].progress) < target_progress:
		end_turn_if_needed()
		var advance = model.explore_stage(stage_id, "advance")
		if not require(advance.ok, "%sを進度%dへ進行" % [stage_id, target_progress]): return false
	return true


func search_information(stage_id: String, information_id: String) -> bool:
	end_turn_if_needed()
	var search = model.explore_stage(stage_id, "search")
	return require(search.ok and information_id in model.state.information, "%sで情報%sを取得" % [stage_id, information_id])


func reach_hara_max_normally(character_id: String) -> bool:
	# 行動C is the configured HARA-focused user action. No debug API or direct state mutation.
	while int(model.state.characters[character_id].conditionValues.hara) < 100:
		if not model.can_take_action("character_event"):
			model.end_current_turn()
		var completed = model.complete_character_action(character_id, "action_b")
		if not require(completed.ok, "%sの行動Cを通常実行" % character_id): return false
	model.end_current_turn()
	model.end_current_turn()
	var event_id := String(model.get_entity("characters", character_id).haraGeneration.maxEventId)
	var generated = model.complete_hara_max_event(character_id, event_id)
	return require(generated.ok, "%sのHARA MAXイベントとUnit Generationを完了" % character_id)


func end_turn_if_needed() -> void:
	if not model.pending_hara_max_events().is_empty(): return
	if not model.can_take_action("explore"):
		model.end_current_turn()


func checkpoint(name: String, description: String) -> void:
	checkpoints.append("%s: %s" % [name, description])
	print("[CHECKPOINT] ", name, " — ", description)


func require(condition: bool, message: String) -> bool:
	if condition:
		print("[PASS] ", message)
		return true
	failures.append(message)
	push_error("[FULL PROGRESSION FAIL] %s" % message)
	return false


func result() -> Dictionary:
	return {
		"ok": failures.is_empty(), "failures": failures.duplicate(), "checkpoints": checkpoints.duplicate(),
		"turn": int(model.state.turn), "food": int(model.state.food), "goblinCount": int(model.state.goblinCount),
		"characterCount": model.state.characters.size(), "endingType": String(model.state.endingType), "finalState": model.state.duplicate(true),
	}
