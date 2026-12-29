extends RefCounted
const MODEL = preload("res://scripts/game_model.gd")
var model
var failures: Array[String] = []
var checkpoints: Array[String] = []
var battles: Array = []
var generations := 0
var planner
var memo: Dictionary = {}

func plan(game_model) -> Array:
	planner = MODEL.new()
	planner.reset(game_model.content)
	planner.state = game_model.state.duplicate(true)
	planner.active_battle = game_model.active_battle.duplicate(true)
	memo.clear()
	return _search(planner.active_battle.duplicate(true), 0)

func _search(battle: Dictionary, depth: int) -> Array:
	if depth > 24 or int(battle.partyCurrentHp) <= 0: return []
	var key := "%d/%d/%s/%d" % [battle.partyCurrentHp,battle.enemyCurrentHp,battle.get("focusReady",false),int(battle.enemyAttackCount)%3]
	if memo.has(key): return memo[key]
	for action in ["attack","guard","focus"]:
		if action == "focus" and battle.get("focusReady",false): continue
		planner.active_battle = battle
		var f: Dictionary = planner.get_battle_forecast(action)
		if f.willWin:
			memo[key] = [action]
			return [action]
		if f.willLose: continue
		var next := battle.duplicate(true)
		next.partyCurrentHp=f.partyHpAfter
		next.enemyCurrentHp=f.enemyHpAfter
		next.focusReady=f.focusReadyAfter
		next.enemyAttackCount=int(battle.enemyAttackCount)+1
		var tail := _search(next,depth+1)
		if not tail.is_empty():
			var answer: Array = [action]
			answer.append_array(tail)
			memo[key]=answer
			return answer
	memo[key]=[]
	return []

func fight(bid: String, expect_loss := false) -> bool:
	model.start_battle(bid)
	var count := int(model.state.goblinCount)
	var sequence: Array = ["attack","attack"] if expect_loss else plan(model)
	if sequence.is_empty():
		failures.append("No winning strategy: %s at %d goblins" % [bid,count])
		return false
	for action in sequence:
		var forecast: Dictionary = model.get_battle_forecast(action)
		var result: Dictionary = model.player_attack_turn(action)
		if model.active_battle.partyCurrentHp != forecast.partyHpAfter or model.active_battle.enemyCurrentHp != forecast.enemyHpAfter:
			failures.append("Forecast mismatch: " + bid)
		if result.ended: break
	var won: bool = model.active_battle.result == ("lose" if expect_loss else "win")
	if not won: failures.append("Unexpected battle outcome: "+bid)
	battles.append({"battle":bid,"goblins":count,"actions":sequence,"hpAfter":model.active_battle.partyCurrentHp})
	print("V4_BATTLE ", JSON.stringify(battles[-1]))
	return won

func run(data: Dictionary) -> Dictionary:
	model=MODEL.new()
	model.reset(data)
	if not fight("battle_tutorial_swordswoman",true):return result()
	if model.state.gameOver or model.state.goblinCount != data.settings.initialGoblins:failures.append("Tutorial must waive losses")
	if not fight("battle_tutorial_village_01"):return result()
	model.complete_tutorial("village_girl_01")
	for step in range(500):
		if model.state.ending:break
		if model.state.gameOver:
			failures.append("Game over during normal leveling")
			break
		var objective: Dictionary = model.progression_objective()
		var operation: Dictionary = {}
		match String(objective.action):
			"dispatch":operation=model.dispatch_exploration()
			"end_turn":operation=model.end_current_turn()
			"room":
				operation=model.complete_character_action(String(objective.get("characterId","village_girl_01")),String(objective.get("characterActionId","action_c")))
			"event":
				var pending: Array = model.pending_hara_max_events()
				if pending.is_empty():failures.append("Missing pending growth event");break
				var before := int(model.state.goblinCount)
				operation=model.complete_hara_max_event(String(pending[0].characterId),String(pending[0].eventId))
				generations+=1
				print("V4_GROWTH ",pending[0].characterId," ",before," -> ",model.state.goblinCount)
				if model.complete_hara_max_event(String(pending[0].characterId),String(pending[0].eventId)).ok:failures.append("Growth completed twice")
			"explore":
				operation=model.explore_stage(String(objective.stageId),String(objective.get("command","search")))
				if not String(operation.get("encounterBattleId","")).is_empty():
					if not fight(String(operation.encounterBattleId)):break
					model.end_turn_after_battle()
			_:
				failures.append("Unresolved objective: " + JSON.stringify(objective))
				break
		if not operation.get("ok",false):
			failures.append("Operation failed: "+JSON.stringify(operation)+" objective="+JSON.stringify(objective))
			break
	if not model.state.ending or model.state.characters.size()!=13:failures.append("Did not complete all 13 characters")
	if generations<8:failures.append("Campaign did not require meaningful leveling")
	var expected: Array=[]
	for target in data.settings.campaign.roster:expected.append(target.characterId)
	if model.state.characters.keys()!=expected:failures.append("Acquisition order differs from roster")
	checkpoints.append("13 characters acquired in order through normal operations")
	var output:=result()
	var file:=FileAccess.open("user://campaign_v4_playthrough.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(output,"  "))
	return output

func result() -> Dictionary:
	return {"ok":failures.is_empty(),"failures":failures,"checkpoints":checkpoints,"battles":battles,"generations":generations,"turn":model.state.turn,"food":model.state.food,"goblinCount":model.state.goblinCount,"characterCount":model.state.characters.size(),"endingType":model.state.endingType,"finalState":model.state.duplicate(true)}
