extends RefCounted
## Adult core loop通し検証: 捕獲 -> 孕値100 -> 妊娠 -> 出産で勢力増 -> 回復期間 -> 再蓄積
const MODEL = preload("res://scripts/game_model.gd")
var failures: Array[String] = []
var checks := 0

func check(ok: bool, detail: String) -> void:
	checks += 1
	if not ok: failures.append(detail)
	print("ADULT_CORE_CHECK %s %s" % ["PASS" if ok else "FAIL", detail])

func run(data: Dictionary) -> Dictionary:
	var model = MODEL.new()
	model.reset(data)
	model.state.food = 99
	# 1. capture + capture story event queued
	check(model.capture_character("village_girl_01", "fixture"), "capture Mina")
	var story_ids: Array = []
	for request in model.pending_story_events(): story_ids.append(String(request.eventId))
	check("capture_village_girl_01" in story_ids, "capture story event queued")
	check(model.complete_story_event("capture_village_girl_01"), "capture story event completable")
	# 2. raise haru with normal actions (action_b 全力種付け = +35)
	var guard := 0
	while int(model.state.characters.village_girl_01.conditionValues.hara) < 100 and guard < 10:
		guard += 1
		var result: Dictionary = model.complete_character_action("village_girl_01", "action_b")
		if not result.get("ok", false): break
		model.end_current_turn()
	check(int(model.state.characters.village_girl_01.conditionValues.hara) >= 100, "haru reached 100 via actions")
	story_ids.clear()
	for request in model.pending_story_events(): story_ids.append(String(request.eventId))
	for expected in ["haru_village_girl_01_25", "haru_village_girl_01_50", "haru_village_girl_01_75", "pregnancy_village_girl_01"]:
		check(expected in story_ids, "story event queued: " + expected)
	check(String(model.state.characters.village_girl_01.pregnancyState) == "pregnant", "pregnancy state at haru 100")
	check(model.available_character_actions("village_girl_01").is_empty(), "actions blocked while pregnant")
	var goblins_before := int(model.state.goblinCount)
	check(not model.pending_hara_max_events().is_empty(), "birth event ready after gestation turn")
	# 3. birth -> force growth by birthCount (Mina = 2)
	var request: Dictionary = model.pending_hara_max_events()[0]
	var birth: Dictionary = model.complete_hara_max_event(String(request.characterId), String(request.eventId))
	check(birth.get("ok", false), "birth event completes")
	check(int(model.state.goblinCount) == goblins_before + int(birth.get("birthCount", 0)), "force grows by birth count")
	check(int(birth.get("birthCount", 0)) == 2, "Mina birthCount is 2")
	check(int(model.state.totalChildrenBorn) == 2, "totalChildrenBorn tracked")
	check(String(model.state.characters.village_girl_01.pregnancyState) == "recovering", "recovering after birth")
	check(int(model.state.characters.village_girl_01.conditionValues.hara) == 0, "haru reset after birth")
	story_ids.clear()
	for request2 in model.pending_story_events(): story_ids.append(String(request2.eventId))
	check("postbirth_village_girl_01" in story_ids, "post-birth story event queued")
	check(not model.complete_hara_max_event(String(request.characterId), String(request.eventId)).ok, "birth cannot complete twice")
	# 4. recovery: actions blocked, haru does not rise
	check(model.available_character_actions("village_girl_01").is_empty(), "actions blocked during recovery")
	var recovery_turns := int(model.state.characters.village_girl_01.recoveryTurnsRemaining)
	check(recovery_turns > 0, "recovery turns remaining > 0")
	for i in range(recovery_turns):
		model.end_current_turn()
	check(String(model.state.characters.village_girl_01.pregnancyState) == "none", "recovery finished after turns")
	# 5. cycle again: haru rises again
	var again: Dictionary = model.complete_character_action("village_girl_01", "action_b")
	check(again.get("ok", false), "action works after recovery")
	check(int(model.state.characters.village_girl_01.conditionValues.hara) > 0, "haru accumulates again in second cycle")
	print("ADULT_CORE_CYCLE_%s checks=%d failures=%s" % ["PASS" if failures.is_empty() else "FAIL", checks, failures])
	return {"ok": failures.is_empty(), "failures": failures, "checks": checks}
