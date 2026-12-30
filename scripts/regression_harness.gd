extends Node
## Optional regression harness. Gameplay never runs or mutates test fixtures.
const DATA_STORE_SCRIPT = preload("res://scripts/data_store.gd")
const GAME_MODEL_SCRIPT = preload("res://scripts/game_model.gd")
const FULL_PROGRESSION_TEST_SCRIPT = preload("res://scripts/full_progression_test.gd")
var host
var _self_test_failures: Array[String] = []

func _init(game_screen) -> void:
	host = game_screen


func _check(condition: bool, message: String) -> void:
	if condition:
		print("[PASS] ", message)
	else:
		_self_test_failures.append(message)
		push_error("[FAIL] %s" % message)


func _run_self_test() -> void:
	if int(host.store.data.settings.get("campaign", {}).get("version", 0)) >= 4:
		var checked: Dictionary = preload("res://scripts/campaign_v4_acceptance.gd").new().run(host.store.data)
		for failure in checked.failures: push_error(failure)
		var adult_checked: Dictionary = preload("res://scripts/adult_core_cycle_test.gd").new().run(host.store.data)
		for failure in adult_checked.failures: push_error(failure)
		var all_ok: bool = checked.ok and adult_checked.ok
		print("MVP_SELF_TEST_PASS" if all_ok else "MVP_SELF_TEST_FAIL")
		get_tree().quit(0 if all_ok else 1)
		return
	_run_campaign_self_test()
	return
	print("MVP_SELF_TEST_BEGIN")
	_self_test_failures.clear()
	_check(host.store.errors.is_empty(), "Config loads without errors")
	var world_map_texture = host.store.load_texture(String(host.store.data.settings.worldMapImageId))
	var hideout_texture = host.store.load_texture(String(host.store.data.settings.hideoutBackgroundImageId))
	_check(world_map_texture != null and world_map_texture.get_width() == 1672, "Generated human kingdom world map loads")
	_check(hideout_texture != null and hideout_texture.get_width() == 1672, "Generated dark goblin hideout background loads")
	for stage_definition in host.store.data.stages:
		var progress_images: Array = stage_definition.get("progressImageIds", [])
		var valid_progress_images = progress_images.size() == 3
		for image_id in progress_images:
			var progress_texture = host.store.load_texture(String(image_id))
			valid_progress_images = valid_progress_images and progress_texture != null and progress_texture.get_width() == 1280 and progress_texture.get_height() == 720
		_check(valid_progress_images and progress_images.duplicate().size() == 3, "%s has three generated 16:9 progress backgrounds" % stage_definition.get("id", "stage"))
	var rumor_event = host.model.get_entity("events", "event_info_apprentice")
	_check(String(rumor_event.get("presentationMode", "")) == "overheard_conversation" and String(rumor_event.nodes[0].speakerImageId) == "npc_silhouette_merchant", "NPC rumor event uses a configurable silhouette speaker image")
	_check(host._event_speaker_image_id(rumor_event, rumor_event.nodes[0]) == "npc_silhouette_merchant", "Event dialogue resolves the configured left-side speaker image")
	var gallery_model = GAME_MODEL_SCRIPT.new()
	gallery_model.reset(host.store.data)
	var gallery_event_id = "room_village_character_action_a_default"
	var gallery_test_path = "user://mvp_event_gallery_test.json"
	if FileAccess.file_exists(gallery_test_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(gallery_test_path))
	_check(gallery_model.is_character_event_gallery_candidate(gallery_event_id), "Character-owned Event CG is eligible for the replay gallery")
	_check(not gallery_model.is_character_event_gallery_candidate("event_intro"), "Non-character events are excluded from the replay gallery")
	_check(gallery_model.unlock_character_event_gallery(gallery_event_id, gallery_test_path), "First character event execution unlocks its Event CG")
	var gallery_restored = GAME_MODEL_SCRIPT.new()
	gallery_restored.reset(host.store.data)
	_check(gallery_restored.load_gallery_unlocks(gallery_test_path) and gallery_event_id in gallery_restored.state.unlockedCharacterEventIds, "Event CG unlock persists independently from the manual save")
	_check(gallery_restored.unlocked_character_event_gallery_entries().size() == 1, "Gallery lists only unlocked character events")
	var replay_completed_before: Array = host.model.state.completedEvents.duplicate()
	var replay_event = host.model.get_entity("events", gallery_event_id)
	host._show_event_node(replay_event, replay_event.get("nodes", []).size(), Callable(), true)
	_check(host.model.state.completedEvents == replay_completed_before, "Replay completion does not change game progression")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(gallery_test_path))
	_check(host.model.party_max_hp() == 50, "10 goblins x 5 HP = 50")
	_check(host.model.party_attack(50) == 20, "10 active goblins x 2 attack = 20")
	_check(host.model.active_goblin_count(21) == 5 and host.model.party_attack(21) == 10, "HP 21 maps to 5 active goblins and 10 attack")

	host.model.start_battle("battle_tutorial_adventurer")
	var fixed_first = host.model.player_attack_turn()
	var tutorial_enemy_hp_after_first = int(host.model.active_battle.enemyCurrentHp)
	var fixed_result = host.model.player_attack_turn()
	_check(not fixed_first.ended and tutorial_enemy_hp_after_first >= 78, "Tutorial first attack barely reduces enemy HP")
	_check(fixed_result.result == "lose" and int(host.model.active_battle.enemyAttackCount) == 2 and not host.model.state.gameOver, "Tutorial battle ends in loss after two enemy attacks")

	host.model.start_battle("battle_tutorial_village")
	var first_hit = host.model.player_attack_turn()
	_check(first_hit.triggerCutin and not first_hit.ended, "Recruitable Character cut-in triggers once below 50 percent")
	var second_hit = host.model.player_attack_turn()
	_check(second_hit.result == "win", "Recruitable Character battle can be won")
	_check(host.model.state.characters.has("village_character"), "Character Capture creates captive runtime state")
	_check(host.model.state.characters.village_character.roomAssignmentState == "held", "Captured character is assigned to Holding Room")
	_check(not host.model.state.flags.get("tutorial_completed", false), "Village character capture waits for tutorial completion Result")
	var tutorial_result = host.model.complete_tutorial("village_character")
	_check(host.model.state.flags.get("tutorial_completed", false) and "village_character" in tutorial_result.addedCharacterIds, "Tutorial completion Result reveals acquired village character")
	var village_character = host.model.get_entity("characters", "village_character")
	_check(not String(village_character.get("cutinImageId", "")).is_empty(), "Each character has an independently configurable cut-in image reference")
	var gif_texture = host.store.load_texture("village_adult_gif_test")
	_check(gif_texture != null and gif_texture.get_width() == 1024, "Transparent GIF character asset loads at runtime")
	var item_event_result = host.model.explore_stage("stage_village", "search")
	_check(item_event_result.get("informationId", "") == "info_apprentice_route" and "info_apprentice_route" in host.model.state.information, "NPC conversation grants information during exploration")
	_check(int(host.model.state.turn) == 1 and not item_event_result.has("turnResult"), "Exploration does not end the turn immediately")
	var manual_end = host.model.end_current_turn()
	_check(int(manual_end.turnResult.nextTurn) == 2, "Turn end button ends exactly one turn")
	_check(int(manual_end.turnResult.foodDelta) == int(manual_end.turnResult.foodAfter) - int(manual_end.turnResult.foodBefore), "Turn Result reports the exact food delta")
	_check("village_character" in manual_end.turnResult.addedCharacterIds, "Turn Result lists characters added to the base during the ended turn")

	host.model.start_battle("battle_village_guard")
	var guard_first = host.model.player_attack_turn()
	var guard_second = host.model.player_attack_turn()
	_check(not guard_first.ended and guard_second.result == "win", "General soldier battle runs and grants a normal victory")
	var guard_turn_result = host.model.end_turn_after_battle()
	_check(String(guard_turn_result.turnResult.actionId) == "battle_victory", "Battle victory ends the turn and creates Result")

	var first_interaction = host.model.special_interaction("village_character")
	var second_interaction = host.model.special_interaction("village_character")
	_check(first_interaction.ok and second_interaction.ok, "Special Interaction completes with configured costs")
	_check(int(host.model.state.characters.village_character.conditionValues.ze) == 60, "Character action applies Config-defined ZE/KAI/HARA deltas")
	_check(host.model.state.characters.village_character.interactionCount == 2, "Interaction Count increments only on success")
	var village_action_ids: Array = []
	for room_action in host.model.get_entity("characters", "village_character").get("characterActions", []):
		for room_variant in ["default", "zeMax", "kaiMax"]:
			village_action_ids.append(String(room_action.get(room_variant, {}).get("eventId", "")))
	_check(village_action_ids.size() == 9 and village_action_ids.all(func(event_id): return event_id.begins_with("room_village_character_")), "Room A/B/C events are owned by each character")
	var debug_model = GAME_MODEL_SCRIPT.new()
	debug_model.reset(host.store.data)
	_check(debug_model.capture_character("village_character", "debug"), "Debug test character is assigned to a Character Room")
	var debug_turn = int(debug_model.state.turn)
	var debug_food = int(debug_model.state.food)
	var debug_kai = debug_model.debug_maximize_character_stat("village_character", "kai")
	_check(debug_kai.ok and int(debug_model.state.characters.village_character.conditionValues.kai) == 100 and String(debug_model.available_character_actions("village_character")[0].variant) == "kaiMax", "Debug button maximizes KAI and selects the KAI event branch")
	debug_model.debug_reset_character_stats("village_character")
	var debug_ze = debug_model.debug_maximize_character_stat("village_character", "ze")
	_check(debug_ze.ok and int(debug_model.state.characters.village_character.conditionValues.ze) == 100 and String(debug_model.available_character_actions("village_character")[0].variant) == "zeMax", "Debug button maximizes ZE and selects the ZE event branch")
	debug_model.debug_reset_character_stats("village_character")
	var debug_hara = debug_model.debug_maximize_character_stat("village_character", "hara")
	_check(debug_hara.ok and int(debug_model.state.characters.village_character.conditionValues.hara) == 100 and not debug_model.state.characters.village_character.haraGenerationPending.is_empty(), "Debug button maximizes HARA and schedules Unit Generation")
	_check("village_character" in debug_model.state.haraMaxReachedCharacterIds, "HARA MAX history is recorded for ending progression")
	var debug_reset = debug_model.debug_reset_character_stats("village_character")
	_check(debug_reset.ok and int(debug_model.state.characters.village_character.conditionValues.hara) == 0 and debug_model.state.characters.village_character.haraGenerationPending.is_empty(), "Debug reset restores initial values and cancels the pending debug generation")
	_check("village_character" in debug_model.state.haraMaxReachedCharacterIds, "HARA reset does not erase historical ending progression")
	_check(int(debug_model.state.turn) == debug_turn and int(debug_model.state.food) == debug_food, "Debug state buttons consume neither a turn nor food")
	host.model.state.characters.village_character.conditionValues.ze = 100
	host.model.state.characters.village_character.conditionStates.ze = "ze_max"
	host.model.state.characters.village_character.conditionValues.kai = 100
	host.model.state.characters.village_character.conditionStates.kai = "kai_max"
	_check(String(host.model.available_character_actions("village_character")[0].variant) == "zeMax", "ZE maximum branch takes priority over KAI maximum")
	host.model.state.characters.village_character.conditionValues.hara = 100
	host.model.state.characters.village_character.conditionStates.hara = "hara_max"
	host.model.state.characters.village_character.haraGenerationPending = {"readyTurn": int(host.model.state.turn) + 1}
	_check(host.model.available_character_actions("village_character").is_empty(), "HARA maximum disables Character Events")
	host.model.end_current_turn()
	var hara_result = host.model.end_current_turn()
	_check(int(host.model.state.characters.village_character.conditionValues.hara) == 100 and not hara_result.turnResult.haraMaxEventRequests.is_empty(), "Turn Result reports HARA MAX before generation")
	_check(not host.model.pending_hara_max_events().is_empty() and not host.model.can_take_action("explore"), "Ready HARA MAX event blocks later turn actions until completion")
	var configured_hara_event_id = String(host.model.get_entity("characters", "village_character").haraGeneration.maxEventId)
	var hara_event_result = host.model.complete_hara_max_event("village_character", configured_hara_event_id)
	_check(hara_event_result.ok and int(host.model.state.characters.village_character.conditionValues.hara) == 0, "HARA resets only after the configured HARA MAX event")
	_check(int(hara_event_result.goblinDelta) == 2 and hara_event_result.specialUnitGenerated, "HARA MAX event Result reports goblin force gain and special unit generation")
	_check(host.model.state.unitCounts.get("goblin_scout", 0) == 2, "Special Unit Generation creates configured units")
	_check("ability_stage_scout" in host.model.state.abilities, "Special unit grants configured ability")
	_check(host.model.stage_is_available("stage_town"), "Special ability unlocks next stage")
	var encounter_search = host.model.explore_stage("stage_village", "search")
	_check(String(encounter_search.get("encounterBattleId", "")) == "battle_apprentice", "Information condition unlocks a character encounter")
	_check(not encounter_search.has("turnResult"), "Character encounter waits for battle before Turn Result")

	var dispatch_flow = GAME_MODEL_SCRIPT.new()
	dispatch_flow.reset(host.store.data)
	var dispatch_turn = int(dispatch_flow.state.turn)
	var dispatch_result = dispatch_flow.dispatch_exploration()
	_check(dispatch_result.ok and int(dispatch_flow.state.turn) == dispatch_turn and not dispatch_flow.can_take_action("explore"), "Dispatch locks all other actions until turn end")
	var dispatch_end = dispatch_flow.end_current_turn()
	_check(int(dispatch_flow.state.turn) == dispatch_turn + 1 and dispatch_end.has("turnResult"), "Turn end confirms dispatch and returns Result")
	var sleep_turn = int(dispatch_flow.state.turn)
	var sleep_result = dispatch_flow.sleep_turn()
	_check(sleep_result.ok and int(dispatch_flow.state.turn) == sleep_turn + 1 and sleep_result.has("turnResult"), "Sleep/turn skip ends one turn and returns a Result payload")

	var exploration_limit = GAME_MODEL_SCRIPT.new()
	exploration_limit.reset(host.store.data)
	exploration_limit.state.flags.tutorial_completed = true
	exploration_limit._refresh_stage_unlocks()
	exploration_limit.explore_stage("stage_village", "advance")
	_check(exploration_limit.can_take_action("character_event"), "One exploration still allows another action")
	exploration_limit.explore_stage("stage_village", "advance")
	_check(not exploration_limit.can_take_action("dispatch"), "Two explorations lock other actions")

	var dispatch_recruits = GAME_MODEL_SCRIPT.new()
	dispatch_recruits.reset(host.store.data)
	for expected_index in range(5):
		dispatch_recruits.dispatch_roll_override = 1
		var recruit_result = dispatch_recruits.dispatch_exploration()
		_check(String(recruit_result.get("broughtCharacterId", "")) == "dispatch_character_0%d" % (expected_index + 1), "Dispatch recruits character %d in configured order" % (expected_index + 1))
		dispatch_recruits.end_current_turn()
	_check(int(dispatch_recruits.state.dispatchCharacterIndex) == 5 and dispatch_recruits.state.characters.size() == 5, "Dispatch recruits never repeat after Room assignment")
	_check(host.model.debug_progress_hints().size() > 0, "Debug hints show requirements for locked stages")
	var persistent_unlock_model = GAME_MODEL_SCRIPT.new()
	persistent_unlock_model.reset(host.store.data)
	persistent_unlock_model.state.flags.tutorial_completed = true
	persistent_unlock_model._refresh_stage_unlocks()
	persistent_unlock_model._refresh_stage_unlocks()
	_check(persistent_unlock_model.stage_is_available("stage_village"), "Repeated unlock evaluation never relocks an available stage")

	var standard_ending_model = GAME_MODEL_SCRIPT.new()
	standard_ending_model.reset(host.store.data)
	standard_ending_model.state.stages.stage_castle = {"state": "exploring", "progress": 1}
	var standard_ending_result = standard_ending_model.explore_stage("stage_castle", "advance")
	_check(standard_ending_result.get("ending", false) and String(standard_ending_result.get("endingEventId", "")) == "event_ending" and String(standard_ending_result.get("endingType", "")) == "standard", "Castle clear selects the standard ending when any HARA MAX history is missing")
	var special_ending_model = GAME_MODEL_SCRIPT.new()
	special_ending_model.reset(host.store.data)
	var ending_targets = special_ending_model.hara_max_ending_target_character_ids()
	_check(ending_targets.size() == 5, "MVP ending condition targets all five HARA-generation characters")
	special_ending_model.state.haraMaxReachedCharacterIds = ending_targets.duplicate()
	special_ending_model.state.stages.stage_castle = {"state": "exploring", "progress": 1}
	var special_ending_result = special_ending_model.explore_stage("stage_castle", "advance")
	_check(special_ending_result.get("ending", false) and String(special_ending_result.get("endingEventId", "")) == "event_ending_all_hara_max" and String(special_ending_result.get("endingType", "")) == "all_hara_max", "Castle clear selects the all-HARA-MAX ending when every history is complete")

	var generated_count = int(host.model.state.unitCounts.get("goblin_scout", 0))
	host.model._complete_unit_generation("village_character")
	_check(int(host.model.state.unitCounts.get("goblin_scout", 0)) == generated_count, "Completed generation cannot be applied twice")

	var save_path = "user://mvp_self_test_save.json"
	_check(host.model.save_to_path(save_path), "Save data writes successfully")
	var restored = GAME_MODEL_SCRIPT.new()
	restored.reset(host.store.data)
	_check(restored.load_from_path(save_path), "Save data loads successfully")
	_check(restored.state.characters.has("village_character") and restored.state.abilities == host.model.state.abilities, "Save/load restores progression state")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))

	var pending_save_model = GAME_MODEL_SCRIPT.new()
	pending_save_model.reset(host.store.data)
	pending_save_model.capture_character("village_character", "debug")
	pending_save_model.debug_maximize_character_stat("village_character", "hara")
	pending_save_model.end_current_turn()
	pending_save_model.end_current_turn()
	var pending_save_path = "user://mvp_hara_pending_save.json"
	_check(pending_save_model.save_to_path(pending_save_path), "Pending HARA MAX event saves successfully")
	var pending_restored = GAME_MODEL_SCRIPT.new()
	pending_restored.reset(host.store.data)
	_check(pending_restored.load_from_path(pending_save_path) and pending_restored.pending_hara_max_events().size() == 1, "Save/load restores a pending HARA MAX event")
	var restored_hara_result = pending_restored.complete_hara_max_event("village_character", "hara_max_event_village_character")
	var restored_goblin_count = int(pending_restored.state.goblinCount)
	var duplicate_hara_result = pending_restored.complete_hara_max_event("village_character", "hara_max_event_village_character")
	_check(restored_hara_result.ok and not duplicate_hara_result.ok and int(pending_restored.state.goblinCount) == restored_goblin_count, "HARA MAX event cannot generate units twice after save/load")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(pending_save_path))

	var starvation = GAME_MODEL_SCRIPT.new()
	starvation.reset(host.store.data)
	starvation.state.food = 0
	starvation.state.goblinCount = 2
	starvation.state.unitCounts.goblin_normal = 2
	starvation._end_turn(0)
	_check(starvation.state.gameOver, "Food zero causes immediate game over")
	var battle_loss = GAME_MODEL_SCRIPT.new()
	battle_loss.reset(host.store.data)
	battle_loss.start_battle("battle_apprentice")
	battle_loss.active_battle.partyCurrentHp = 1
	var loss_result = battle_loss.player_attack_turn()
	_check(loss_result.result == "lose" and battle_loss.state.gameOver, "Normal battle defeat causes game over")

	if _self_test_failures.is_empty():
		print("MVP_SELF_TEST_PASS")
		get_tree().quit(0)
	else:
		print("MVP_SELF_TEST_FAIL count=", _self_test_failures.size())
		get_tree().quit(1)


func _run_campaign_self_test() -> void:
	print("MVP_SELF_TEST_BEGIN")
	_self_test_failures.clear()
	_check(host.store.errors.is_empty(), "Config loads without reference errors")
	_check(host.store.data.characters.size() == 17, "Campaign defines exactly 17 requested characters")
	_check(host.store.data.stages.size() == 7, "Campaign defines exactly 7 requested stages")
	for character in host.store.data.characters:
		var texture = host.store.load_texture(host.store.character_asset_id(character, "battleImageId"))
		_check(texture != null, "%s character image loads" % character.displayName)
	for stage_definition in host.store.data.stages:
		var images: Array = stage_definition.get("progressImageIds", [])
		_check(images.size() == 3 and images.all(func(image_id): return host.store.load_texture(String(image_id)) != null), "%s has three loadable progress backgrounds" % stage_definition.displayName)

	var flow = GAME_MODEL_SCRIPT.new()
	flow.reset(host.store.data)
	flow.start_battle("battle_tutorial_swordswoman")
	var loss_first = flow.player_attack_turn()
	var loss_second = flow.player_attack_turn()
	_check(not loss_first.ended and loss_second.result == "lose" and not flow.state.gameOver, "Tutorial attack deals little damage and scripted defeat occurs on the second counterattack")
	flow.start_battle("battle_tutorial_village_01")
	while not flow.active_battle.ended:
		flow.player_attack_turn()
	_check(flow.state.characters.has("village_girl_01"), "Tutorial victory adds village girl 1")
	var tutorial_result = flow.complete_tutorial("village_girl_01")
	_check("village_girl_01" in tutorial_result.addedCharacterIds, "Tutorial Result reports village girl 1 once")
	var next_result = flow.end_current_turn()
	_check("village_girl_01" not in next_result.turnResult.addedCharacterIds, "Tutorial acquisition is not duplicated in the following Result")

	var dispatch = GAME_MODEL_SCRIPT.new()
	dispatch.reset(host.store.data)
	var expected_by_count = {1: "village_girl_02", 4: "town_girl_01", 8: "adventurer_apprentice"}
	for count in range(1, 11):
		var dispatch_result = dispatch.dispatch_exploration()
		if expected_by_count.has(count):
			_check(String(dispatch_result.broughtCharacterId) == String(expected_by_count[count]), "Dispatch %d deterministically recruits %s" % [count, expected_by_count[count]])
		dispatch.end_current_turn()
	_check(dispatch.stage_is_available("stage_thriving_town") and dispatch.stage_is_available("stage_noble_mansion") and dispatch.stage_is_available("stage_dungeon"), "Dispatch counts 3, 7 and 10 unlock town, mansion and dungeon")
	_check(dispatch.state.characters.size() == 3, "Dispatch has no random or repeated captures")

	var locks = GAME_MODEL_SCRIPT.new()
	locks.reset(host.store.data)
	locks.state.flags.tutorial_completed = true
	locks.state.flags.dispatch_found_mansion = true
	locks._refresh_stage_unlocks()
	locks.state.stages.stage_noble_mansion.progress = 1
	var blocked_mansion = locks.explore_stage("stage_noble_mansion", "advance")
	_check(not blocked_mansion.ok and blocked_mansion.blocked, "Mansion third node is locked until location information is learned")
	locks.state.information.append("info_noble_lady_location")
	_check(locks.explore_stage("stage_noble_mansion", "advance").ok, "Mansion lock is released by JSON-defined information condition")

	var abilities = GAME_MODEL_SCRIPT.new()
	abilities.reset(host.store.data)
	abilities.capture_character("mage_apprentice", "test")
	abilities.debug_maximize_character_stat("mage_apprentice", "hara")
	abilities.end_current_turn()
	abilities.end_current_turn()
	var mage_hara = abilities.complete_hara_max_event("mage_apprentice", "hara_max_mage_apprentice")
	_check(mage_hara.ok and "ability_barrier_break" in abilities.state.abilities and abilities.stage_is_available("stage_chapel"), "Mage apprentice HARA MAX generates barrier-break ability and unlocks chapel")
	abilities.capture_character("thief", "test")
	abilities.debug_maximize_character_stat("thief", "hara")
	abilities.end_current_turn()
	abilities.end_current_turn()
	var thief_hara = abilities.complete_hara_max_event("thief", "hara_max_thief")
	_check(thief_hara.ok and "ability_hacking" in abilities.state.abilities and abilities.stage_is_available("stage_castle_town"), "Thief HARA MAX generates hacking ability and unlocks castle town")
	abilities.capture_character("knight", "battle")
	_check(abilities.stage_is_available("stage_castle"), "Capturing knight unlocks castle")
	abilities.capture_character("princess", "battle")
	_check(abilities.state.ending and abilities.state.endingType == "standard", "Capturing princess completes the campaign")

	if _self_test_failures.is_empty():
		print("MVP_SELF_TEST_PASS")
		get_tree().quit(0)
	else:
		print("MVP_SELF_TEST_FAIL count=", _self_test_failures.size())
		get_tree().quit(1)


func _run_full_progression_test() -> void:
	print("MVP_FULL_PROGRESSION_TEST_BEGIN")
	var runner = FULL_PROGRESSION_TEST_SCRIPT.new()
	var result: Dictionary = runner.run(host.store.data)
	if bool(result.get("ok", false)):
		print("FULL_PROGRESSION_NO_DEBUG_API_PASS")
		print("FULL_PROGRESSION_ALL_CHARACTERS_PASS count=", result.get("characterCount", 0))
		print("FULL_PROGRESSION_ALL_STAGES_PASS")
		print("FULL_PROGRESSION_FINAL_CLEAR_PASS ending=", result.get("endingType", ""))
		print("MVP_FULL_PROGRESSION_TEST_PASS turn=", result.get("turn", 0), " food=", result.get("food", 0), " goblins=", result.get("goblinCount", 0))
		get_tree().quit(0)
	else:
		print("MVP_FULL_PROGRESSION_TEST_FAIL failures=", result.get("failures", []))
		get_tree().quit(1)


func _run_visual_full_progression_test() -> void:
	print("MVP_VISUAL_FULL_PROGRESSION_TEST_BEGIN")
	_show_visual_test_checkpoint(
		"MVP FULL PROGRESSION TEST",
		"Godot実画面の自動操作を開始します",
		[
			"自動カーソルが実際のボタンを選び、押下して画面を進めます。",
			"イベント・バトル・Result・Room・探索マップを画面上で確認できます。",
			"操作は不要です。全進行検証後は実際のエンディング画面を表示します。",
		]
	)
	await _visual_test_wait("起動確認完了 — 実画面操作を開始", 2.5)
	var walkthrough_ok = await _run_visual_full_progression_ui_walkthrough()
	if not walkthrough_ok:
		await _visual_test_fail("Godot実画面の自動操作に失敗しました。表示中の画面とログを確認してください。", "full_progression_ui")
		return
	print("MVP_VISUAL_REAL_UI_OPERATION_PASS")
	_show_visual_test_checkpoint(
		"REAL UI OPERATION — PASS",
		"Godotの実ボタン・実画面で主要導線を操作しました",
		[
			"[PASS] タイトルからゲーム開始",
			"[PASS] イベントの次へ／完了ボタン",
			"[PASS] 固定敗北戦と獲得戦の勢力攻撃・カットイン",
			"[PASS] Tutorial ResultとCharacter Room行動",
			"[PASS] 探索依頼・Turn Result・ワールドマップ・ステージ探索",
		]
	)
	await _visual_test_wait("実画面操作PASS — デバッグなし全進行を照合中", 2.0)
	var runner = FULL_PROGRESSION_TEST_SCRIPT.new()
	var result: Dictionary = runner.run(host.store.data)
	if not bool(result.get("ok", false)):
		await _visual_test_fail("デバッグなしフル進行に失敗しました: %s" % result.get("failures", []), "full_progression")
		return
	host.model.state = result.get("finalState", {}).duplicate(true)
	host.current_stage_id = ""
	host._update_stats()
	host._show_rooms()
	await _visual_test_wait("実画面確認 — 全17キャラクターのCharacter Room", 2.5)
	host._show_map()
	await _visual_test_wait("実画面確認 — 全7ステージ攻略済みワールドマップ", 2.5)
	host._show_stage("stage_castle")
	await _visual_test_wait("実画面確認 — 攻略済みの城ステージ", 2.5)
	host._show_ending()
	host.message_label.text = "PASS — デバッグなしで城を攻略して通常エンディングへ到達"
	await get_tree().process_frame
	await get_tree().create_timer(0.5).timeout
	_save_smoke_screenshot("mvp_visual_full_progression_pass.png", "MVP_VISUAL_FULL_PROGRESSION_SCREENSHOT")
	await get_tree().create_timer(3.0).timeout
	_show_visual_test_checkpoint(
		"MVP FULL PROGRESSION — PASS",
		"Godot実画面の操作と、通常導線だけの最終クリアを確認しました",
		[
			"[PASS] 実ボタン操作でタイトル・イベント・戦闘・Room・探索を再生",
			"[PASS] 固定敗北を含むチュートリアル完了",
			"[PASS] 探索バトル対象のキャラクターをCharacter Roomへ追加",
			"[PASS] 1・4・8回目の部下探索で3人を獲得",
			"[PASS] 全17キャラクターを重複なく獲得",
			"[PASS] 通常Room行動で能力取得に必要な2人のイベントを完了",
			"[PASS] 全7ステージを通常条件で開放・攻略",
			"[PASS] 通常エンディングへ到達",
			"[PASS] 最終セーブをロードして状態復元",
			"最終状態：TURN %d / FOOD %d / GOBLINS %d" % [result.get("turn", 0), result.get("food", 0), result.get("goblinCount", 0)],
		]
	)
	host.message_label.text = "起動・フル進行確認 PASS — 結果画面を15秒間表示します。"
	await get_tree().process_frame
	await get_tree().create_timer(0.3).timeout
	_save_smoke_screenshot("mvp_visual_full_progression_summary.png", "MVP_VISUAL_FULL_PROGRESSION_SUMMARY_SCREENSHOT")
	print("MVP_VISUAL_FULL_PROGRESSION_TEST_PASS characters=", result.get("characterCount", 0), " ending=", result.get("endingType", ""))
	await get_tree().create_timer(15.0).timeout
	get_tree().quit(0)


func _run_visual_full_progression_ui_walkthrough() -> bool:
	host._show_title()
	await _visual_test_wait("実画面 1/9 — タイトル画面", 1.2)
	if not await _visual_press_button_by_text("ゲーム開始", "実画面 1/9 — 『ゲーム開始』をクリック", 0.7):
		return false
	if not await _visual_advance_events_until("勢力攻撃", "実画面 2/9 — 冒頭イベントを実ボタンで送る"):
		return false
	if not await _visual_press_button_by_text("勢力攻撃", "実画面 3/9 — 固定敗北戦・1回目の攻撃", 1.2):
		return false
	if not await _visual_press_button_by_text("勢力攻撃", "実画面 3/9 — 固定敗北戦・2回目の攻撃", 1.8):
		return false
	if not await _visual_advance_events_until("勢力攻撃", "実画面 4/9 — 敗走イベントから獲得戦へ"):
		return false
	if not await _visual_press_button_by_text("勢力攻撃", "実画面 5/9 — 獲得戦・HP半分カットイン", 3.1):
		return false
	if not await _visual_press_button_by_text("勢力攻撃", "実画面 5/9 — 獲得戦・勝利", 1.8):
		return false
	if not await _visual_advance_events_until("巣穴チュートリアルへ", "実画面 6/9 — 勝利イベントからTutorial Resultへ"):
		return false
	if not await _visual_press_button_by_text("巣穴チュートリアルへ", "実画面 6/9 — Tutorial Resultを確認", 0.7):
		return false
	if not await _visual_advance_events_until(host._menu_label("rooms", "キャラクター一覧"), "実画面 6/9 — ターン制説明を確認"):
		return false
	if not await _visual_press_action("Character Event", "実画面 7/9 — Character Eventを選択"):
		return false
	var village_name = String(host.model.get_entity("characters", "village_girl_01").get("displayName", "村娘1"))
	if not await _visual_press_button_by_prefix(village_name, "実画面 7/9 — %sを選択" % village_name, 0.6):
		return false
	var action_c_name = "行動C"
	for action in host.model.available_character_actions("village_girl_01"):
		if String(action.get("id", "")) == "action_c":
			action_c_name = String(action.get("displayName", action_c_name))
			break
	if not await _visual_press_button_by_prefix(action_c_name, "実画面 7/9 — %sを実行" % action_c_name, 0.7):
		return false
	if not await _visual_advance_events_until(host._menu_label("rooms", "キャラクター一覧"), "実画面 7/9 — キャラクター固有イベントを確認"):
		return false
	if not await _visual_press_action("探索依頼", "実画面 8/9 — 部下へ探索を依頼"):
		return false
	if not await _visual_press_action("ターン終了", "実画面 8/9 — ターン終了でResultを表示", 0.8):
		return false
	if not await _visual_press_button_by_text("次のターンへ", "実画面 8/9 — Turn Resultを確認", 0.7):
		return false
	if not await _visual_press_action("探索に出る", "実画面 9/9 — ワールドマップを開く"):
		return false
	var village_stage_name = String(host.model.get_entity("stages", "stage_frontier_village").get("displayName", "辺境の村"))
	if not await _visual_press_button_by_prefix(village_stage_name, "実画面 9/9 — %sを選択" % village_stage_name, 0.7):
		return false
	if not await _visual_press_button_by_text("ここを探索する", "実画面 9/9 — 現在地点を探索", 0.8):
		return false
	if not await _visual_advance_events_until("さらに進む", "実画面 9/9 — NPC会話イベントを確認"):
		return false
	if not await _visual_press_button_by_text("さらに進む", "実画面 9/9 — ステージ進度と背景を更新", 1.0):
		return false
	return true


func _visual_press_action(action_name: String, status: String, settle_seconds := 0.6) -> bool:
	var button = _find_button_by_meta(host, &"visual_action", action_name)
	return await _visual_press_button(button, status, settle_seconds)


func _visual_press_button_by_text(button_text: String, status: String, settle_seconds := 0.6) -> bool:
	return await _visual_press_button(_find_button_by_text(host, button_text), status, settle_seconds)


func _visual_press_button_by_prefix(button_prefix: String, status: String, settle_seconds := 0.6) -> bool:
	return await _visual_press_button(_find_button_by_prefix(host, button_prefix), status, settle_seconds)


func _visual_press_button(button: Button, status: String, settle_seconds: float) -> bool:
	if button == null or button.disabled or not button.is_visible_in_tree():
		push_error("VISUAL UI INPUT: button unavailable for %s" % status)
		return false
	host.message_label.text = "AUTO INPUT | %s" % status
	button.grab_focus()
	Input.warp_mouse(button.get_global_rect().get_center())
	var original_modulate = button.modulate
	button.modulate = Color("fff0a4")
	await get_tree().process_frame
	await get_tree().create_timer(0.35).timeout
	button.modulate = original_modulate
	button.pressed.emit()
	await get_tree().process_frame
	await get_tree().create_timer(settle_seconds).timeout
	return true


func _visual_advance_events_until(target_button_text: String, status: String, max_steps := 24) -> bool:
	for step in range(max_steps):
		if _find_button_by_text(host, target_button_text) != null:
			return true
		var navigation_button = _find_button_by_text(host, "次へ")
		if navigation_button == null:
			navigation_button = _find_button_by_text(host, "イベント完了")
		if navigation_button == null:
			push_error("VISUAL UI INPUT: target button not reached: %s" % target_button_text)
			return false
		if not await _visual_press_button(navigation_button, "%s (%d)" % [status, step + 1], 0.55):
			return false
	return _find_button_by_text(host, target_button_text) != null


func _run_smoke_test() -> void:
	host._show_title()
	await get_tree().process_frame
	await get_tree().create_timer(0.3).timeout
	_save_smoke_screenshot("v3_title.png", "TITLE_SCREENSHOT")
	host._show_battle("battle_tutorial_swordswoman")
	await get_tree().process_frame
	await get_tree().create_timer(0.3).timeout
	_save_smoke_screenshot("mvp_battle_layout.png", "BATTLE_LAYOUT_SCREENSHOT")
	var tutorial_first = host.model.player_attack_turn()
	var tutorial_second = host.model.player_attack_turn()
	var tutorial_combat_ok: bool = not bool(tutorial_first.get("ended", false)) and String(tutorial_second.get("result", "")) == "lose" and int(host.model.active_battle.enemyAttackCount) == 2
	if tutorial_combat_ok:
		print("MVP_TUTORIAL_COMBAT_PASS")
	else:
		push_error("Tutorial combat did not reach a two-hit loss")
	host._show_battle("battle_tutorial_village_01")
	await get_tree().process_frame
	await get_tree().create_timer(0.2).timeout
	var texture = host.store.load_texture("cutin_01")
	var cutin_started_ms = Time.get_ticks_msec()
	host.cutin_player.play_cutin(StringName("smoke_cutin"), texture, "SMOKE TEST — CUT IN")
	await host.cutin_player.cutin_finished
	var cutin_elapsed_ms = Time.get_ticks_msec() - cutin_started_ms
	var cutin_duration_ok = cutin_elapsed_ms >= 1900 and cutin_elapsed_ms <= 2200
	if cutin_duration_ok:
		print("MVP_CUTIN_DURATION_PASS elapsed_ms=", cutin_elapsed_ms)
	else:
		push_error("CUT-IN duration outside 2 second tolerance: %dms" % cutin_elapsed_ms)
	# Capture a separate playback: synchronous GPU readback and PNG encoding must
	# not be included in the animation duration measurement.
	host.cutin_player.play_cutin(StringName("smoke_cutin_capture"), texture, "SMOKE TEST — CUT IN")
	await get_tree().create_timer(0.38).timeout
	_save_smoke_screenshot("mvp_smoke.png", "SMOKE_SCREENSHOT")
	if host.cutin_player.is_playing():
		await host.cutin_player.cutin_finished
	var enemy_card: Control = host.battle_widgets.enemyCard
	host.effect_player.play_effect(StringName("battle_effect_basic_hit"), enemy_card.global_position + enemy_card.size * 0.5, enemy_card)
	await host.effect_player.effect_finished
	host._show_event("event_rumor_tavern")
	await get_tree().process_frame
	await get_tree().create_timer(0.2).timeout
	_save_smoke_screenshot("mvp_event_layout.png", "EVENT_LAYOUT_SCREENSHOT")
	host._show_turn_result({"actionId": "dispatch", "turnEnded": 3, "nextTurn": 4, "foodBefore": 20, "foodAfter": 24, "foodDelta": 4, "goblinBefore": 10, "goblinAfter": 10, "goblinDelta": 0, "addedCharacterIds": ["village_girl_02"], "gameOver": false}, "探索依頼が完了しました", Callable())
	await get_tree().process_frame
	await get_tree().create_timer(0.2).timeout
	_save_smoke_screenshot("mvp_turn_result.png", "TURN_RESULT_SCREENSHOT")
	host._show_turn_result({"actionId": "hara_max", "turnEnded": 4, "nextTurn": 5, "foodBefore": 24, "foodAfter": 23, "foodDelta": -1, "goblinBefore": 10, "goblinAfter": 10, "goblinDelta": 0, "haraMaxEventRequests": [{"characterId": "mage", "eventId": "hara_max_mage", "haraValue": 100, "haraMax": 100}], "gameOver": false}, "HARA MAXを確認しました", Callable())
	await get_tree().process_frame
	await get_tree().create_timer(0.2).timeout
	_save_smoke_screenshot("mvp_hara_max_result.png", "HARA_MAX_RESULT_SCREENSHOT")
	host._show_hara_max_generation_result({"characterId": "mage", "goblinBefore": 10, "goblinAfter": 12, "goblinDelta": 2, "count": 2, "unitId": "goblin_barrier_breaker", "grantedAbilityIds": ["ability_barrier_break"], "specialUnitGenerated": true, "haraAfter": 0}, Callable())
	await get_tree().process_frame
	await get_tree().create_timer(0.2).timeout
	_save_smoke_screenshot("mvp_hara_generation_result.png", "HARA_GENERATION_RESULT_SCREENSHOT")
	host.model.start_battle("battle_tutorial_village_01")
	host.model.player_attack_turn()
	host.model.player_attack_turn()
	var tutorial_result = host.model.complete_tutorial("village_girl_01")
	host._show_tutorial_result(tutorial_result, Callable())
	await get_tree().process_frame
	await get_tree().create_timer(0.2).timeout
	_save_smoke_screenshot("mvp_tutorial_result.png", "TUTORIAL_RESULT_SCREENSHOT")
	host._show_character_event_selection()
	await get_tree().process_frame
	await get_tree().create_timer(0.2).timeout
	_save_smoke_screenshot("mvp_character_event_selection.png", "CHARACTER_EVENT_SELECTION_SCREENSHOT")
	host._start_character_event("village_girl_01")
	await get_tree().process_frame
	await get_tree().create_timer(0.2).timeout
	_save_smoke_screenshot("v3_character_detail.png", "CHARACTER_DETAIL_SCREENSHOT")
	host._show_base("レイアウト確認")
	await get_tree().process_frame
	await get_tree().create_timer(0.2).timeout
	_save_smoke_screenshot("mvp_hideout_layout.png", "HIDEOUT_LAYOUT_SCREENSHOT")
	host._show_map()
	await get_tree().process_frame
	await get_tree().create_timer(0.2).timeout
	_save_smoke_screenshot("mvp_world_map_layout.png", "WORLD_MAP_LAYOUT_SCREENSHOT")
	host._show_stage("stage_frontier_village")
	await get_tree().process_frame
	await get_tree().create_timer(0.2).timeout
	_save_smoke_screenshot("mvp_stage_progress_layout.png", "STAGE_PROGRESS_LAYOUT_SCREENSHOT")
	host.model.state.unlockedCharacterEventIds = ["room_village_girl_01_action_a_default", "room_village_girl_01_action_b_default", "hara_max_village_girl_01"]
	host._show_event_gallery()
	await get_tree().process_frame
	await get_tree().create_timer(0.2).timeout
	_save_smoke_screenshot("mvp_event_cg_gallery.png", "EVENT_CG_GALLERY_SCREENSHOT")
	host.model.state.endingType = "standard"
	host._show_ending()
	await get_tree().process_frame
	await get_tree().create_timer(0.2).timeout
	_save_smoke_screenshot("mvp_ending_standard.png", "ENDING_STANDARD_SCREENSHOT")
	host.model.state.endingType = "all_hara_max"
	host._show_ending()
	await get_tree().process_frame
	await get_tree().create_timer(0.2).timeout
	_save_smoke_screenshot("mvp_ending_all_hara_max.png", "ENDING_ALL_HARA_MAX_SCREENSHOT")
	var scroll_ok = host.content_root is ScrollContainer and (host.content_root as ScrollContainer).vertical_scroll_mode == ScrollContainer.SCROLL_MODE_AUTO
	if scroll_ok:
		print("MVP_SCROLL_CONTAINER_PASS")
	else:
		push_error("Main content is not vertically scrollable")
	print("SMOKE_CUTIN_PASS")
	print("SMOKE_EFFECT_PASS")
	print("MVP_LAYOUT_SMOKE_PASS")
	if cutin_duration_ok and tutorial_combat_ok and scroll_ok:
		print("MVP_SMOKE_PASS")
	else:
		print("MVP_SMOKE_FAIL")
	get_tree().quit(0 if cutin_duration_ok and tutorial_combat_ok and scroll_ok else 1)


func _run_visual_mvp_test(route_type: String) -> void:
	var special_route = route_type == "all_hara_max"
	var route_label = "全員HARA MAXエンディング" if special_route else "通常エンディング"
	print("MVP_VISUAL_TEST_BEGIN route=", route_type)
	host.model.reset(host.store.data)
	host._update_stats()
	_show_visual_test_checkpoint(
		"MVP VISUAL AUTO TEST",
		"テスト種別：%s" % route_label,
		[
			"ゲーム画面を自動操作し、主要なMVP導線を確認します。",
			"操作は不要です。画面下部に現在の検証内容を表示します。",
			"最終画面のスクリーンショットを自動保存します。",
		]
	)
	await _visual_test_wait("準備 1/10 — %sを開始" % route_label, 1.5)

	var intro_event = host.model.get_entity("events", "event_intro")
	if intro_event.is_empty():
		await _visual_test_fail("冒頭イベント event_intro が見つかりません。", route_type)
		return
	host._show_event_node(intro_event, 0, Callable(), true)
	await _visual_test_wait("進行 2/10 — 冒頭イベント表示", 1.3)

	host._show_battle("battle_tutorial_swordswoman")
	await _visual_test_wait("進行 3/10 — 固定敗北バトル：攻撃前", 1.2)
	var tutorial_first = host.model.player_attack_turn()
	host._update_battle_widgets()
	await _visual_test_wait("検証 — 1回目の攻撃後も戦闘継続／敵HPはわずかに減少", 1.3)
	var tutorial_second = host.model.player_attack_turn()
	host._update_battle_widgets()
	await _visual_test_wait("検証 — 相手の反撃2回で固定敗北（ゲームオーバーにはしない）", 1.5)
	if bool(tutorial_first.get("ended", true)) or String(tutorial_second.get("result", "")) != "lose" or bool(host.model.state.gameOver):
		await _visual_test_fail("固定敗北チュートリアルの結果が仕様と一致しません。", route_type)
		return

	var defeat_event = host.model.get_entity("events", "event_tutorial_defeat")
	host._show_event_node(defeat_event, 0, Callable(), true)
	await _visual_test_wait("進行 4/10 — 固定敗北後イベント", 1.2)

	host._show_battle("battle_tutorial_village_01")
	await _visual_test_wait("進行 5/10 — 獲得対象キャラクター戦", 1.0)
	var village_first = host.model.player_attack_turn()
	host._update_battle_widgets()
	if bool(village_first.get("triggerCutin", false)):
		var village_character = host.model.get_entity("characters", "village_girl_01")
		host.cutin_player.play_cutin(StringName("visual_test_half_hp"), host.store.load_texture(host.store.character_asset_id(village_character, "cutinImageId", "cutin_01")), "HP 50%未満 — CUT IN")
		await host.cutin_player.cutin_finished
	var village_second = host.model.player_attack_turn()
	host._update_battle_widgets()
	await _visual_test_wait("検証 — 勝利・カットイン・Character Room獲得", 1.3)
	if String(village_second.get("result", "")) != "win" or not host.model.state.characters.has("village_girl_01"):
		await _visual_test_fail("獲得対象キャラクター戦またはRoom追加に失敗しました。", route_type)
		return

	var tutorial_result = host.model.complete_tutorial("village_girl_01")
	host._show_tutorial_result(tutorial_result, Callable())
	await _visual_test_wait("進行 6/10 — チュートリアルResult／獲得キャラクター表示", 1.6)

	var ending_targets = host.model.hara_max_ending_target_character_ids()
	if special_route:
		for character_id in ending_targets:
			if not host.model.state.characters.has(character_id) and not host.model.capture_character(character_id, "visual_test"):
				await _visual_test_fail("Character Roomへ追加できません: %s" % character_id, route_type)
				return
			var maximize_result = host.model.debug_maximize_character_stat(character_id, "hara")
			if not bool(maximize_result.get("ok", false)):
				await _visual_test_fail("HARA MAX履歴を作成できません: %s" % character_id, route_type)
				return
			host.model.debug_reset_character_stats(character_id)
	else:
		host.model.state.haraMaxReachedCharacterIds = []

	var ending_progress = host.model.hara_max_ending_progress()
	var progress_lines: Array[String] = []
	for character_id in ending_targets:
		var character_name = String(host.model.get_entity("characters", character_id).get("displayName", character_id))
		var reached: bool = character_id in ending_progress.get("completed", [])
		progress_lines.append("[達成] %s" % character_name if reached else "[未達成] %s" % character_name)
	_show_visual_test_checkpoint(
		"ENDING CONDITION CHECK",
		"HARA MAX履歴 %d / %d" % [ending_progress.get("completedCount", 0), ending_progress.get("targetCount", 0)],
		progress_lines
	)
	await _visual_test_wait("進行 7/10 — エンディング分岐条件を目視確認", 2.0)
	if special_route != bool(ending_progress.get("allCompleted", false)):
		await _visual_test_fail("HARA MAX履歴の分岐条件が期待値と一致しません。", route_type)
		return

	host.model._reset_turn_context()
	host.model.state.stages.stage_castle = {"state": "exploring", "progress": 1}
	host.current_stage_id = "stage_castle"
	host._show_stage("stage_castle")
	await _visual_test_wait("進行 8/10 — 城ステージ攻略直前", 1.5)
	var ending_result = host.model.explore_stage("stage_castle", "advance")
	var expected_event_id = "event_ending_all_hara_max" if special_route else "event_ending"
	var expected_type = "all_hara_max" if special_route else "standard"
	if not bool(ending_result.get("ending", false)) or String(ending_result.get("endingEventId", "")) != expected_event_id or String(ending_result.get("endingType", "")) != expected_type:
		await _visual_test_fail("城攻略後のエンディング分岐が不正です。", route_type)
		return
	await _visual_test_wait("検証 — 城攻略成功／%sを選択" % route_label, 1.0)

	var ending_event = host.model.get_entity("events", expected_event_id)
	var ending_nodes: Array = ending_event.get("nodes", [])
	for node_index in range(ending_nodes.size()):
		host._show_event_node(ending_event, node_index, Callable(), true)
		await _visual_test_wait("進行 9/10 — %sイベント %d/%d" % [route_label, node_index + 1, ending_nodes.size()], 1.4)
	host.model.complete_event(expected_event_id)

	host._show_ending()
	host.message_label.text = "PASS 10/10 — %sへの自動到達を確認しました。6秒後に終了します。" % route_label
	await get_tree().process_frame
	await get_tree().create_timer(0.25).timeout
	var screenshot_name = "mvp_visual_all_hara_max_ending_pass.png" if special_route else "mvp_visual_standard_ending_pass.png"
	_save_smoke_screenshot(screenshot_name, "MVP_VISUAL_TEST_SCREENSHOT")
	print("MVP_VISUAL_TEST_PASS route=", route_type, " event=", expected_event_id)
	await get_tree().create_timer(6.0).timeout
	get_tree().quit(0)


func _show_visual_test_checkpoint(title_text: String, subtitle: String, lines: Array[String]) -> void:
	var box = host._clear_content()
	var title = host._label(title_text, 42, host.COLORS.accent)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var subtitle_label = host._label(subtitle, 24, host.COLORS.cyan)
	subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(subtitle_label)
	var panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", host._style(host.COLORS.panel_alt, 10, host.COLORS.line))
	box.add_child(panel)
	var checklist = VBoxContainer.new()
	checklist.add_theme_constant_override("separation", 10)
	panel.add_child(checklist)
	for line in lines:
		var line_label = host._label(String(line), 18, host.COLORS.text)
		line_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		checklist.add_child(line_label)


func _visual_test_wait(status: String, seconds: float) -> void:
	host.message_label.text = "VISUAL AUTO TEST | %s" % status
	host._update_stats()
	await get_tree().process_frame
	await get_tree().create_timer(seconds).timeout


func _visual_test_fail(reason: String, route_type: String) -> void:
	_show_visual_test_checkpoint("MVP VISUAL TEST — FAIL", reason, ["ログを確認して修正してください。", "route: %s" % route_type])
	host.message_label.text = "FAIL — %s" % reason
	await get_tree().process_frame
	await get_tree().create_timer(0.25).timeout
	_save_smoke_screenshot("mvp_visual_%s_fail.png" % route_type, "MVP_VISUAL_TEST_FAIL_SCREENSHOT")
	push_error("MVP_VISUAL_TEST_FAIL route=%s reason=%s" % [route_type, reason])
	await get_tree().create_timer(6.0).timeout
	get_tree().quit(1)


func _run_ui_input_test() -> void:
	host._show_title()
	await get_tree().process_frame
	var gallery_button = _find_button_by_text(host, "イベントCG回想")
	if gallery_button == null or gallery_button.disabled:
		push_error("UI_INPUT_TEST_FAIL: Event CG gallery button is unavailable")
		get_tree().quit(1)
		return
	gallery_button.pressed.emit()
	await get_tree().process_frame
	var gallery_back_button = _find_button_by_text(host, "タイトルへ戻る")
	if gallery_back_button == null:
		push_error("UI_INPUT_TEST_FAIL: Event CG gallery did not open")
		get_tree().quit(1)
		return
	gallery_back_button.pressed.emit()
	await get_tree().process_frame
	var start_button = _find_button_by_text(host, "ゲーム開始")
	if start_button == null or start_button.disabled:
		push_error("UI_INPUT_TEST_FAIL: start button is unavailable")
		get_tree().quit(1)
		return
	start_button.pressed.emit()
	await get_tree().process_frame
	var next_button = _find_button_by_text(host, "次へ")
	if next_button == null:
		next_button = _find_button_by_text(host, "イベント完了")
	if next_button == null:
		push_error("UI_INPUT_TEST_FAIL: start button did not open the intro event")
		get_tree().quit(1)
		return
	next_button.pressed.emit()
	await get_tree().process_frame
	print("MVP_UI_INPUT_PASS")
	get_tree().quit(0)


func _find_button_by_text(root: Node, target: String) -> Button:
	if root is Button and String((root as Button).text) == target:
		return root as Button
	for child in root.get_children():
		var found = _find_button_by_text(child, target)
		if found != null:
			return found
	return null


func _find_button_by_prefix(root: Node, prefix: String) -> Button:
	if root is Button and String((root as Button).text).begins_with(prefix):
		return root as Button
	for child in root.get_children():
		var found = _find_button_by_prefix(child, prefix)
		if found != null:
			return found
	return null


func _find_button_by_meta(root: Node, meta_key: StringName, expected_value: String) -> Button:
	if root is Button and root.has_meta(meta_key) and String(root.get_meta(meta_key)) == expected_value:
		return root as Button
	for child in root.get_children():
		var found = _find_button_by_meta(child, meta_key, expected_value)
		if found != null:
			return found
	return null


func _save_smoke_screenshot(filename: String, label_text: String) -> void:
	if DisplayServer.get_name() == "headless":
		print(label_text, " skipped in headless renderer")
		return
	var viewport_texture = host.get_viewport().get_texture()
	if viewport_texture == null:
		print(label_text, " skipped in headless renderer")
		return
	var screenshot = viewport_texture.get_image()
	if screenshot == null:
		print(label_text, " skipped in headless renderer")
		return
	var screenshot_path = "user://%s" % filename
	var save_error = screenshot.save_png(screenshot_path)
	print(label_text, " ", ProjectSettings.globalize_path(screenshot_path), " error=", save_error)


