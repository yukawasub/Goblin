extends RefCounted
const MODEL = preload("res://scripts/game_model.gd")
const RUNNER = preload("res://scripts/campaign_v4_test.gd")
var failures: Array[String] = []
var checks := 0
func check(ok: bool, detail: String) -> void:
	checks += 1
	if not ok: failures.append(detail)
func run(data: Dictionary) -> Dictionary:
	var model = MODEL.new()
	model.reset(data)
	check(data.characters.size()==13, "Exactly 13 active characters")
	var opening: Dictionary = model.get_entity("battles","battle_tutorial_swordswoman")
	var knight: Dictionary = model.get_entity("battles","battle_knight")
	check(opening.enemyCharacterId==knight.enemyCharacterId and opening.enemyHp==knight.enemyHp and opening.enemyAttack==knight.enemyAttack and opening.playerDamageMultiplier==knight.playerDamageMultiplier,"Opening and rematch use the same knight strength")
	var runner=RUNNER.new()
	for battle in data.battles:
		if battle.get("fixedLoss",false):continue
		var recommended:=int(battle.recommendedGoblins)
		model.reset(data)
		model.state.goblinCount=recommended
		model.start_battle(String(battle.id))
		check(not runner.plan(model).is_empty(),"Recommended army can win: "+battle.id)
		model.state.goblinCount=maxi(1,recommended-2)
		model.start_battle(String(battle.id))
		check(runner.plan(model).is_empty(),"Underleveled army cannot bypass growth: "+battle.id)
	model.reset(data)
	model.capture_character("village_girl_01","fixture")
	model.complete_tutorial("village_girl_01")
	for index in range(5):
		model.dispatch_exploration()
		model.end_current_turn()
	check(not model.state.characters.has("town_girl_02"),"Early dispatch cannot bypass apprentice and town girl one")
	model.capture_character("town_girl_01","fixture")
	model.dispatch_exploration()
	check(model.state.characters.has("town_girl_02"),"Overdue milestone can be received after prerequisites")
	model.reset(data)
	model.capture_character("village_girl_01","fixture")
	model.capture_character("village_girl_02","fixture")
	model.complete_tutorial("village_girl_01")
	var encounter: Dictionary=model.explore_stage("stage_thriving_town","search")
	check(encounter.get("encounterBattleId","")=="battle_mage_apprentice","Encounter starts correct battle")
	model.start_battle(String(encounter.encounterBattleId))
	while not model.active_battle.ended:model.player_attack_turn("attack")
	check(model.state.goblinCount==1 and not model.state.gameOver,"Defeat loses two goblins and permits recovery")
	check(model.state.unitCounts.goblin_normal==1,"Unit counts match troop casualties")
	check(String(encounter.explorationEventId) not in model.state.completedExplorationEvents,"Losing encounter stays available")
	model.end_current_turn()
	check(model.explore_stage("stage_thriving_town","search").get("encounterBattleId","")=="battle_mage_apprentice","Defeated encounter can be retried")
	model.end_current_turn()
	for index in range(3):check(model.complete_character_action("village_girl_01","action_b").ok,"Recovery growth action")
	check(model.state.goblinCount==1,"HARA MAX alone does not generate units")
	model.end_current_turn()
	check(not model.pending_hara_max_events().is_empty(),"End turn makes growth event ready")
	var path:="user://v4_pending_test.json"
	check(model.save_to_path(path),"Pending growth saves")
	var restored=MODEL.new()
	restored.reset(data)
	check(restored.load_from_path(path),"Pending growth loads")
	if restored.pending_hara_max_events().is_empty():
		return {"ok":false,"failures":failures+["No ready growth event after load"],"checks":checks}
	var request:Dictionary=restored.pending_hara_max_events()[0]
	check(restored.complete_hara_max_event(request.characterId,request.eventId).ok and restored.state.goblinCount==3,"Growth after loss restores troops only on event completion")
	check(not restored.complete_hara_max_event(request.characterId,request.eventId).ok,"Reloaded event cannot generate twice")
	DirAccess.remove_absolute(path)
	print("CAMPAIGN_V4_ACCEPTANCE_%s checks=%d" % ["PASS" if failures.is_empty() else "FAIL",checks])
	return {"ok":failures.is_empty(),"failures":failures,"checks":checks}
