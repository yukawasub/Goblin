extends SceneTree

const MODEL := preload("res://scripts/game_model.gd")
const FULL_PROGRESSION := preload("res://scripts/full_progression_test.gd")
var data: Dictionary
var failures: Array[String] = []
var checks := 0


func _initialize() -> void:
	data = JSON.parse_string(FileAccess.get_file_as_string("res://content/game_data.json"))
	if int(data.settings.get("campaign", {}).get("version", 0)) >= 4:
		data = JSON.parse_string(FileAccess.get_file_as_string("res://content/legacy/campaign_v3.json"))
	_test_attack_compatibility()
	_test_tactics()
	_test_enemy_rhythm()
	_test_guidance()
	_test_missed_encounters()
	_test_save_compatibility()
	_test_objective_playthrough()
	var old_progression: Dictionary = FULL_PROGRESSION.new().run(data)
	_check(old_progression.get("ok", false), "Existing full campaign progression remains valid: %s" % str(old_progression.get("failures", [])))
	if failures.is_empty():
		print("MODEL STRATEGY TEST PASS (%d checks)" % checks)
		quit(0)
	else:
		for failure in failures: push_error(failure)
		print("MODEL STRATEGY TEST FAILED (%d / %d)" % [failures.size(), checks])
		quit(1)


func _fresh():
	var model = MODEL.new()
	model.reset(data.duplicate(true))
	return model


func _test_attack_compatibility() -> void:
	for battle_definition in data.get("battles", []):
		var model = _fresh()
		model.start_battle(String(battle_definition.id))
		for index in range(30):
			var before: Dictionary = model.active_battle.duplicate(true)
			var attack: int = model.party_attack(int(before.partyCurrentHp))
			var expected := maxi(1, int(round(attack * maxf(0.0, float(battle_definition.get("playerDamageMultiplier", 1.0)))))) if attack > 0 else 0
			var forecast: Dictionary = model.get_battle_forecast()
			_check(model.active_battle == before, "Forecast is read-only")
			var result: Dictionary = model.player_attack_turn()
			_check(result.enemyDamage == expected, "Legacy attack damage is unchanged")
			_assert_forecast_matches(model, forecast, result)
			if result.get("ended", false):
				_check(result.result == ("lose" if battle_definition.get("fixedLoss", false) else "win"), "Legacy battle outcome is unchanged")
				break
			_check(index < 29, "Legacy battle terminates")


func _test_tactics() -> void:
	var model = _fresh()
	model.start_battle("battle_tutorial_village_01")
	var snapshot: Dictionary = model.active_battle.duplicate(true)
	_check(not model.player_attack_turn("bad_action").ok and model.active_battle == snapshot, "Invalid tactic is rejected without mutation")
	var attack: Dictionary = model.get_battle_forecast("attack")
	var guard: Dictionary = model.get_battle_forecast("guard")
	_check(guard.enemyDamage < attack.enemyDamage and guard.enemyCounterDamage < attack.enemyCounterDamage, "Guard trades outgoing damage for less counter damage")
	_assert_forecast_matches(model, guard, model.player_attack_turn("guard"))
	model.start_battle("battle_tutorial_village_01")
	model.active_battle.enemyCurrentHp = 999
	var focus: Dictionary = model.get_battle_forecast("focus")
	_check(focus.enemyDamage == 0 and focus.enemyCounterDamage > 0, "Focus has a real counterattack cost and deals no damage")
	_assert_forecast_matches(model, focus, model.player_attack_turn("focus"))
	_check(model.active_battle.focusReady, "Focus prepares one boost")
	_assert_forecast_matches(model, model.get_battle_forecast("focus"), model.player_attack_turn("focus"))
	var boosted: Dictionary = model.get_battle_forecast("attack")
	var expected := maxi(1, int(round(model.party_attack(model.active_battle.partyCurrentHp) * 1.8)))
	_check(boosted.enemyDamage == expected, "Repeated focus does not stack")
	_assert_forecast_matches(model, boosted, model.player_attack_turn("attack"))
	_check(not model.active_battle.focusReady, "A damaging action consumes focus")
	model.start_battle("battle_tutorial_village_01")
	model.active_battle.enemyCurrentHp = 1
	var winning: Dictionary = model.get_battle_forecast("guard")
	_check(winning.willWin and winning.enemyCounterDamage == 0, "Winning preview suppresses counterattack")
	_assert_forecast_matches(model, winning, model.player_attack_turn("guard"))
	_check(not model.get_battle_forecast().ok, "Ended battle has no available tactic")
	for action in ["attack", "guard", "focus"]:
		model.start_battle("battle_tutorial_swordswoman")
		model.player_attack_turn(action)
		var last: Dictionary = model.get_battle_forecast(action)
		_check(last.willLose and last.fixedLoss, "Tutorial loss is previewed for every tactic")
		_assert_forecast_matches(model, last, model.player_attack_turn(action))
		_check(not model.state.gameOver and model.active_battle.result == "lose", "Tactics cannot bypass fixed tutorial loss")
	model = _fresh()
	model.content.settings.battle.merge({"guardDamageMultiplier": 0.25, "guardCounterMultiplier": 0.75, "focusCounterMultiplier": 0.25, "focusAttackMultiplier": 2.0}, true)
	model.start_battle("battle_tutorial_village_01")
	_check(model.get_battle_forecast("guard").enemyDamage == 5 and model.get_battle_forecast("guard").enemyCounterDamage == 3, "Guard balance reads content settings")
	_check(model.get_battle_forecast("focus").enemyCounterDamage == 1, "Focus balance reads content settings")
	model.player_attack_turn("focus")
	_check(model.get_battle_forecast("attack").enemyDamage == 40, "Focus boost reads content settings")


func _test_guidance() -> void:
	var model = _fresh()
	_check(model.progression_objective().action == "tutorial", "New campaign starts with tutorial guidance")
	model.capture_character("village_girl_01", "test")
	model.complete_tutorial("village_girl_01")
	_check(model.progression_objective().action == "room", "Tutorial points to first character event")
	model.complete_character_action("village_girl_01", "action_a")
	model.end_current_turn()
	var locked: Dictionary = model.stage_guidance("stage_thriving_town")
	_check(not locked.unlocked and "3回" in locked.detail and "dispatch_found" not in locked.detail, "Locked-stage guidance resolves dispatch flags to actual count")
	model.state.stages.stage_frontier_village.state = "cleared"
	model.capture_character("village_girl_03", "test")
	_check(model.progression_objective().action == "dispatch", "Completed first region points to dispatch milestone")
	model.dispatch_exploration()
	_check(model.progression_objective().action == "end_turn", "A locked turn points to turn completion")
	model.end_current_turn()
	for stage in model.content.stages:
		if stage.id in ["stage_frontier_village", "stage_thriving_town", "stage_noble_mansion", "stage_dungeon"]:
			model.state.stages[stage.id].state = "cleared"
			for event in model.content.explorationEvents:
				if event.stageId == stage.id: model.state.completedExplorationEvents.append(event.id)
	model.capture_character("mage_apprentice", "test")
	var growth: Dictionary = model.progression_objective()
	_check(growth.action == "room" and growth.characterId == "mage_apprentice" and "結界破り" in growth.detail, "Ability prerequisite resolves to the correct character event")
	_check(growth.characterActionId == "action_b", "Guidance chooses the action with the greatest required progression")
	model.state.characters.mage_apprentice.haraGenerationPending = {"readyTurn": model.state.turn + 1}
	_check(model.progression_objective().action == "end_turn", "Pending character growth points to waiting")
	model.state.characters.mage_apprentice.haraGenerationPending.eventState = "ready"
	_check(model.progression_objective().action == "event", "Ready growth event takes priority")
	var before: Dictionary = model.state.duplicate(true)
	model.progression_objective()
	model.stage_guidance("stage_chapel")
	_check(model.state == before, "All guidance reads leave campaign state unchanged")
	model.state.ending = true
	_check(model.progression_objective().action == "ending", "Completed campaign has ending guidance")


func _test_enemy_rhythm() -> void:
	var model = _fresh()
	var selected := ""
	for definition in data.battles:
		if not String(definition.id).begins_with("battle_tutorial") and not definition.get("fixedLoss", false):
			selected = String(definition.id)
			break
	model.start_battle(selected)
	model.active_battle.enemyCurrentHp = 9999
	model.active_battle.partyCurrentHp = 9999
	var raw := int(model.active_battle.definition.enemyAttack)
	for step in range(6):
		var forecast: Dictionary = model.get_battle_forecast("guard")
		var multiplier: float = [1.0, 1.5, 0.6][step % 3]
		var expected := int(round(round(raw * multiplier) * 0.4))
		_check(forecast.enemyCounterDamage == expected, "Enemy rhythm repeats and guard mitigates the announced counter")
		_assert_forecast_matches(model, forecast, model.player_attack_turn("guard"))


func _test_missed_encounters() -> void:
	for pair in [["stage_dungeon", "mage_apprentice"], ["stage_castle_town", "knight"], ["stage_castle", "princess"]]:
		var model = _fresh()
		var stage_id := String(pair[0])
		model.state.flags["dispatch_found_dungeon"] = true
		model.state.abilities.append("ability_hacking")
		if stage_id == "stage_castle": model.capture_character("knight", "test")
		model.state.stages[stage_id].state = "available"
		model.explore_stage(stage_id, "advance")
		model.end_current_turn()
		var result: Dictionary = model.explore_stage(stage_id, "backtrack")
		_check(result.ok and model.state.stages[stage_id].progress == 0, "Backtracking restores a missed key encounter location")
		model.end_current_turn()
		var search: Dictionary = model.explore_stage(stage_id, "search")
		_check(search.get("encounterCharacterId", "") == pair[1], "Recovered encounter can be started normally")
	var model = _fresh()
	model.state.stages.stage_dungeon = {"state": "cleared", "progress": 2, "searchCount": 0}
	var before: Dictionary = model.state.duplicate(true)
	_check(not model.explore_stage("stage_dungeon", "unknown").ok and model.state == before, "Unknown exploration commands leave state unchanged")
	model.explore_stage("stage_dungeon", "backtrack")
	_check(model.state.stages.stage_dungeon.state == "cleared", "Revisiting a cleared stage preserves completion")
	model = _fresh()
	model.state.stages.stage_noble_mansion.state = "available"
	model.explore_stage("stage_noble_mansion", "advance")
	before = model.state.duplicate(true)
	_check(model.explore_stage("stage_noble_mansion", "advance").get("blocked", false) and model.state == before, "Blocked advance cannot mutate stage or consume resources")


func _test_objective_playthrough() -> void:
	var model = _fresh()
	_finish_battle(model, "battle_tutorial_swordswoman")
	_finish_battle(model, "battle_tutorial_village_01")
	model.complete_tutorial("village_girl_01")
	for step_index in range(300):
		if model.state.ending: break
		var step: Dictionary = model.progression_objective()
		var outcome: Dictionary = {}
		match String(step.action):
			"room":
				var character_id := String(step.get("characterId", ""))
				var actions: Array = model.available_character_actions(character_id)
				if actions.is_empty():
					_check(false, "Objective points to an unavailable character action: %s" % str(step))
					return
				outcome = model.complete_character_action(character_id, String(step.get("characterActionId", actions[0].id)))
				model.end_current_turn()
			"dispatch": outcome = model.dispatch_exploration()
			"end_turn": outcome = model.end_current_turn()
			"event": outcome = model.complete_hara_max_event(String(step.characterId), String(step.eventId))
			"explore":
				outcome = model.explore_stage(String(step.stageId), String(step.get("command", "search")))
				if not String(outcome.get("encounterBattleId", "")).is_empty():
					_finish_battle(model, String(outcome.encounterBattleId))
					model.end_turn_after_battle()
			_:
				_check(false, "Objective playthrough has an actionable next step: %s" % str(step))
				return
		if not outcome.get("ok", false):
			_check(false, "Objective action succeeds: %s -> %s" % [str(step), str(outcome)])
			return
		_check(step_index < 299, "Objective guide reaches ending in bounded actions")
	_check(model.state.ending and model.state.characters.has("princess"), "Following objective guidance alone reaches castle ending")
	_check(model.state.characters.size() == data.characters.size(), "Guided playthrough finds all campaign characters")


func _test_save_compatibility() -> void:
	var model = _fresh()
	model.capture_character("village_girl_01", "test")
	model.complete_tutorial("village_girl_01")
	model.state.saveSchemaVersion = 2
	model.state["dispatchCharacterIndex"] = 2
	model.state.erase("dispatchCount")
	model.state.characters.village_girl_01.erase("haraGenerationPending")
	model.state.characters.village_girl_01.erase("conditionValues")
	model.state.characters.village_girl_01.erase("conditionStates")
	var path := "res://.runtime/model_strategy_legacy_save.json"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://.runtime"))
	_check(model.save_to_path(path), "Legacy save fixture can be written")
	var restored = _fresh()
	_check(restored.load_from_path(path), "Existing saves remain loadable")
	_check(restored.state.dispatchCount == 2 and restored.state.saveSchemaVersion == 3, "Existing dispatch progress is preserved by migration")
	_check(restored.progression_objective().action == "room", "Guidance works with normalized legacy character data")
	restored.start_battle("battle_tutorial_village_01")
	_check(not restored.active_battle.focusReady and restored.get_battle_forecast("attack").enemyDamage == 20, "Existing saves begin battles with the original attack baseline")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _finish_battle(model, battle_id: String) -> void:
	model.start_battle(battle_id)
	for _round in range(30):
		if model.player_attack_turn().get("ended", false): return
	_check(false, "Battle terminates during guide playthrough")


func _assert_forecast_matches(model, forecast: Dictionary, result: Dictionary) -> void:
	_check(result.ok and result.enemyDamage == forecast.enemyDamage and result.enemyCounterDamage == forecast.enemyCounterDamage, "Forecast exactly matches resolved damage")
	_check(model.active_battle.partyCurrentHp == forecast.partyHpAfter and model.active_battle.enemyCurrentHp == forecast.enemyHpAfter, "Forecast exactly matches resulting HP")
	_check((result.get("result", "") == "win") == bool(forecast.willWin) and (result.get("result", "") == "lose") == bool(forecast.willLose), "Forecast exactly matches battle outcome")


func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures.append(message)
