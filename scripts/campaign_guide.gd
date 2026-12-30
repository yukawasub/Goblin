extends RefCounted
## Read-only navigation derived from the same conditions as campaign actions.

var model


func _init(game_model) -> void:
	model = game_model


func objective() -> Dictionary:
	if bool(model.state.get("ending", false)):
		return _step("城の攻略を達成", "物語の結末を確認しましょう。", "ending", {"eventId": model.state.get("endingEventId", "")})
	if bool(model.state.get("gameOver", false)):
		return _step("遠征をやり直す", "記録を読み込むか、はじめから再挑戦できます。", "load")
	var pending: Array = model.pending_hara_max_events()
	if not pending.is_empty():
		var request: Dictionary = pending[0]
		return _step("%sのイベントが発生" % _name("characters", request.characterId), "イベントを確認すると勢力と能力が更新されます。", "event", request)
	if not model.can_take_action("explore"):
		return _step("今日の行動を確定", "ターンを終了して、報告と次の行動を確認しましょう。", "end_turn")
	if bool(model.state.get("flags", {}).get("tutorial_first_character_event", false)):
		for character_id in model.state.get("characters", {}):
			return _step("最初の個別イベントへ", "%sの部屋で行動を選ぶと、勢力強化につながります。" % _name("characters", character_id), "room", {"characterId": character_id})
	if not bool(model.state.get("flags", {}).get("tutorial_completed", false)):
		return _step("冒頭の物語を進める", "戦闘と巣穴の使い方を確認しましょう。", "tutorial")
	var food_costs: Dictionary = model.content.get("settings", {}).get("foodCosts", {})
	var reserve := maxi(int(food_costs.get("explore", 0)), int(food_costs.get("special_interaction", 0)))
	if int(model.state.get("food", 0)) <= reserve * 2:
		var dispatch_cost := int(food_costs.get("dispatch", 0))
		if int(model.state.get("food", 0)) > dispatch_cost and int(model.content.get("settings", {}).get("dispatchFoodReward", 0)) > dispatch_cost:
			return _step("次の行動に備えて食料を確保", "部下探索の報告で食料を補充できます。", "dispatch")
	for stage in model.content.get("stages", []):
		if int(model.content.settings.get("campaign", {}).get("version", 0)) >= 4:
			return _leveled_campaign()
		var stage_id := String(stage.get("id", ""))
		if not model.stage_is_available(stage_id):
			var route := _condition_route(stage.get("unlockCondition", {}))
			if not route.is_empty():
				route["destinationStageId"] = stage_id
				route["detail"] = "%sを開くために。%s" % [_name("stages", stage_id), route.get("detail", "")]
				return route
		else:
			var guide := stage_guidance(stage_id)
			if not guide.get("complete", false):
				return guide.get("nextObjective", _step(guide.title, guide.detail, "explore", {"stageId": stage_id, "command": guide.command}))
	return _step("巣穴で次の準備", "個別イベントで勢力を増やすか、各地の探索を続けましょう。", "room")


func stage_guidance(stage_id: String) -> Dictionary:
	var stage: Dictionary = model.get_entity("stages", stage_id)
	if stage.is_empty():
		return {"ok": false, "title": "地域が見つかりません", "detail": "", "command": "", "requirements": []}
	var runtime: Dictionary = model.state.get("stages", {}).get(stage_id, {})
	var unlocked: bool = model.stage_is_available(stage_id)
	var guide := {
		"ok": true, "stageId": stage_id, "title": _name("stages", stage_id),
		"detail": "", "command": "", "unlocked": unlocked,
		"cleared": runtime.get("state", "locked") == "cleared", "complete": false,
		"progress": int(runtime.get("progress", 0)), "targetProgress": int(stage.get("clearProgress", 1)),
		"requirements": _unmet_requirements(stage.get("unlockCondition", {})),
	}
	if not unlocked:
		guide.detail = "開放条件：%s" % " / ".join(guide.requirements)
		return guide
	var event: Dictionary = model._next_exploration_event(stage_id)
	if not event.is_empty():
		guide.command = "search"
		guide.detail = "ここを探索すると「%s」が進みます。" % _event_name(event)
		var encounter_battle: Dictionary = model.get_entity("battles", String(event.get("battleId", "")))
		if encounter_battle.has("recommendedGoblins"):
			guide.detail += " 現在 %d体 / 推奨 %d体。足りない時は巣穴でイベントを進めましょう。" % [model.state.goblinCount, encounter_battle.recommendedGoblins]
		guide["eventId"] = String(event.get("eventId", ""))
		return guide
	var future: Array[Dictionary] = []
	for candidate in model.content.get("explorationEvents", []):
		if String(candidate.get("stageId", "")) != stage_id or _event_done(candidate):
			continue
		var position := _condition_position(candidate.get("condition", {}), stage_id)
		if position < 0 or not _condition_at_position(candidate.get("condition", {}), stage_id, position):
			continue
		future.append({"event": candidate, "position": position, "distance": absi(position - int(guide.progress))})
	future.sort_custom(func(a: Dictionary, b: Dictionary): return int(a.distance) < int(b.distance) if a.distance != b.distance else int(a.position) < int(b.position))
	if not future.is_empty():
		var destination: Dictionary = future[0]
		guide.targetProgress = int(destination.position)
		guide.command = "backtrack" if int(destination.position) < int(guide.progress) else "advance"
		guide.detail = "一つ前の地点へ戻り、未確認の出会いを探しましょう。" if guide.command == "backtrack" else "次の地点へ進むと、新しい探索イベントがあります。"
	elif not bool(guide.cleared):
		guide.command = "advance"
		guide.detail = "さらに進んで、この地域の攻略を進めましょう。"
	else:
		guide.complete = true
		guide.command = "search"
		guide.detail = "この地域の探索を完了。再探索で資源を集められます。"
	if guide.command == "advance":
		for lock in stage.get("advanceLocks", []):
			if int(lock.get("fromProgress", -1)) == int(guide.progress) and not model._condition_met(lock.get("condition", {})):
				guide["blocked"] = true
				guide.detail = String(lock.get("message", "先へ進む条件を確認しましょう。"))
				guide.requirements = _unmet_requirements(lock.get("condition", {}))
				var route := _condition_route(lock.get("condition", {}))
				if not route.is_empty():
					guide["nextObjective"] = route
	return guide

func _leveled_campaign() -> Dictionary:
	if model.state.characters.has("village_girl_01") and int(model.state.characters.village_girl_01.get("unitGenerationCount", 0)) == 0:
		var tutorial_growth := _character_growth_step("village_girl_01", "")
		tutorial_growth.title = "育成チュートリアル：最初の部隊増加へ"
		return tutorial_growth
	for target in model.content.settings.campaign.roster:
		var cid := String(target.characterId)
		if model.state.characters.has(cid): continue
		if target.acquisition == "dispatch":
			return _step("%sを巣穴へ" % _name("characters", cid), "部下探索で報告を受け取りましょう。条件を満たすまでの派遣回数も無駄になりません。", "dispatch")
		var sid := String(target.stageId)
		if not model.stage_is_available(sid):
			return _condition_route(model.get_entity("stages", sid).get("unlockCondition", {}))
		var recommended := int(model.get_entity("battles", String(target.get("battleId", ""))).get("recommendedGoblins", target.get("recommendedGoblins", 0)))
		if int(model.state.goblinCount) < recommended:
			var owned: Array = model.state.characters.keys()
			owned.reverse()
			for grow_id in owned:
				if not model.get_entity("characters", String(grow_id)).is_empty():
					var growth := _character_growth_step(String(grow_id), "")
					growth.title = "%sに挑む部隊を育てる" % _name("characters", cid)
					growth.detail = "兵力 %d / 推奨 %d体。%s" % [model.state.goblinCount, recommended, growth.detail]
					return growth
		return _character_route(cid, 0)
	return _step("城の攻略を達成", "姫との出会いを完了しました。", "ending")


func _condition_route(condition: Dictionary, depth: int = 0) -> Dictionary:
	if depth > 12 or model._condition_met(condition):
		return {}
	for key in ["all", "any"]:
		if condition.has(key):
			for child in condition[key]:
				var route := _condition_route(child, depth + 1)
				if not route.is_empty():
					return route
			return {}
	var entity_id := String(condition.get("id", ""))
	match String(condition.get("type", "")):
		"flag":
			for milestone in model.content.get("dispatchCharacters", []):
				if String(milestone.get("flagId", "")) == entity_id:
					return _dispatch_step(int(milestone.get("dispatchCount", 0)))
		"dispatch_count":
			return _dispatch_step(int(condition.get("value", 0)))
		"ability":
			for character in model.content.get("characters", []):
				if entity_id in character.get("haraGeneration", {}).get("grantedAbilityIds", []):
					var character_id := String(character.id)
					if not model.state.get("characters", {}).has(character_id):
						return _character_route(character_id, depth + 1)
					return _character_growth_step(character_id, entity_id)
		"character_captured":
			return _character_route(entity_id, depth + 1)
		"information":
			for event in model.content.get("explorationEvents", []):
				if String(event.get("informationId", "")) == entity_id:
					return _exploration_route(event, depth + 1)
		"stage_cleared", "stage_progress":
			if not model.stage_is_available(entity_id):
				return _condition_route(model.get_entity("stages", entity_id).get("unlockCondition", {}), depth + 1)
			return _step("%sを探索" % _name("stages", entity_id), _condition_text(condition), "explore", {"stageId": entity_id, "command": "advance"})
		"food", "goblin_count":
			return _step("巣穴で勢力を整える", _condition_text(condition), "dispatch" if condition.type == "food" else "room")
		"turn":
			return _step("次の報告を待つ", _condition_text(condition), "end_turn")
	return _step("開放条件を確認", _condition_text(condition), "map")


func _character_route(character_id: String, depth: int) -> Dictionary:
	for milestone in model.content.get("dispatchCharacters", []):
		if String(milestone.get("characterId", "")) == character_id and int(model.state.get("dispatchCount", 0)) < int(milestone.get("dispatchCount", 0)):
			return _dispatch_step(int(milestone.dispatchCount))
	for event in model.content.get("explorationEvents", []):
		if String(event.get("characterId", "")) == character_id and not _event_done(event):
			return _exploration_route(event, depth + 1)
	return _step("%sとの出会いを探す" % _name("characters", character_id), "各地の未確認イベントを探索しましょう。", "map")


func _exploration_route(event: Dictionary, depth: int) -> Dictionary:
	if depth > 12:
		return {}
	var stage_id := String(event.get("stageId", ""))
	if not model.stage_is_available(stage_id):
		return _condition_route(model.get_entity("stages", stage_id).get("unlockCondition", {}), depth + 1)
	var current := int(model.state.stages[stage_id].get("progress", 0))
	var target := _condition_position(event.get("condition", {}), stage_id)
	var command := "search" if target < 0 or target == current else ("backtrack" if target < current else "advance")
	if command == "advance":
		for lock in model.get_entity("stages", stage_id).get("advanceLocks", []):
			if int(lock.get("fromProgress", -1)) == current and not model._condition_met(lock.get("condition", {})):
				return _condition_route(lock.get("condition", {}), depth + 1)
	if command == "search" and model._next_exploration_event(stage_id).is_empty() and not model._condition_met(event.get("condition", {})):
		return _condition_route(event.get("condition", {}), depth + 1)
	var detail := "ここを探索して、次のイベントを確認しましょう。"
	if command == "advance":
		detail = "さらに進み、目的の地点で探索しましょう。"
	elif command == "backtrack":
		detail = "一つ前へ戻ると、見逃した出会いを探せます。"
	return _step("%sを探索" % _name("stages", stage_id), detail, "explore", {"stageId": stage_id, "command": command, "characterId": event.get("characterId", "")})


func _character_growth_step(character_id: String, ability_id: String) -> Dictionary:
	var character: Dictionary = model.get_entity("characters", character_id)
	var progress: Dictionary = model.state.characters[character_id]
	if String(progress.get("pregnancyState", "none")) == "recovering":
		return _step("%sの回復を待つ" % _name("characters", character_id), "出産後の回復期間中（あと%dターン）。回復が終わると再び孕値を蓄積できます。" % int(progress.get("recoveryTurnsRemaining", 0)), "end_turn", {"characterId": character_id})
	var title := "%sのイベントを進める" % _name("characters", character_id)
	if not progress.get("haraGenerationPending", {}).is_empty():
		return _step("%sの次のイベントを待つ" % _name("characters", character_id), "ターン終了後の出産イベントを完了すると、産出数だけゴブリンが増えます。", "end_turn", {"characterId": character_id})
	var maximum := int(character.get("conditionStats", {}).get("hara", {}).get("max", 100))
	var current := int(progress.get("conditionValues", {}).get("hara", 0))
	var best: Dictionary = {}
	for action in model.available_character_actions(character_id):
		if int(action.get("conditionDeltas", {}).get("hara", 0)) > int(best.get("conditionDeltas", {}).get("hara", 0)):
			best = action
	var detail := "孕値の進行 %d / %d。完了後のイベントで「%s」を取得できます。" % [current, maximum, _name("abilities", ability_id)]
	if ability_id.is_empty():
		detail = "孕値 %d / %d。100で妊娠し、ターン終了後の出産イベントでゴブリン +%d体。" % [current, maximum, int(character.get("haraGeneration", {}).get("count", 1))]
	if not best.is_empty():
		detail += "「%s」で進行 +%d。" % [best.get("displayName", "行動"), int(best.get("conditionDeltas", {}).get("hara", 0))]
	return _step(title, detail, "room", {"characterId": character_id, "characterActionId": best.get("id", ""), "abilityId": ability_id})


func _dispatch_step(target: int) -> Dictionary:
	var count := int(model.state.get("dispatchCount", 0))
	return _step("部下を探索へ派遣", "報告まであと%d回（現在 %d / %d回）。" % [maxi(0, target - count), count, target], "dispatch", {"dispatchTarget": target})


func _event_done(event: Dictionary) -> bool:
	return bool(event.get("once", true)) and String(event.get("id", "")) in model.state.get("completedExplorationEvents", [])


func _condition_position(condition: Dictionary, stage_id: String) -> int:
	if String(condition.get("type", "")) == "stage_progress" and String(condition.get("id", "")) == stage_id:
		return int(condition.get("value", 0))
	for key in ["all", "any"]:
		for child in condition.get(key, []):
			var position := _condition_position(child, stage_id)
			if position >= 0:
				return position
	return -1


func _condition_at_position(condition: Dictionary, stage_id: String, position: int) -> bool:
	if String(condition.get("type", "")) == "stage_progress" and String(condition.get("id", "")) == stage_id:
		return int(condition.get("value", 0)) == position
	if condition.has("all"):
		for child in condition.all:
			if not _condition_at_position(child, stage_id, position): return false
		return true
	if condition.has("any"):
		for child in condition.any:
			if _condition_at_position(child, stage_id, position): return true
		return false
	if condition.has("not"):
		return not _condition_at_position(condition.not, stage_id, position)
	return model._condition_met(condition)


func _unmet_requirements(condition: Dictionary) -> Array[String]:
	var lines: Array[String] = []
	if model._condition_met(condition):
		return lines
	if condition.has("all"):
		for child in condition.all:
			lines.append_array(_unmet_requirements(child))
	else:
		lines.append(_condition_text(condition))
	return lines


func _condition_text(condition: Dictionary) -> String:
	for key in ["all", "any"]:
		if condition.has(key):
			var parts: Array[String] = []
			for child in condition[key]: parts.append(_condition_text(child))
			return ("、かつ" if key == "all" else "、または").join(parts)
	if condition.has("not"):
		return "「%s」より前" % _condition_text(condition.not)
	var entity_id := String(condition.get("id", ""))
	match String(condition.get("type", "")):
		"flag":
			for milestone in model.content.get("dispatchCharacters", []):
				if String(milestone.get("flagId", "")) == entity_id:
					return "部下探索を%d回実行（現在%d回）" % [int(milestone.get("dispatchCount", 0)), int(model.state.get("dispatchCount", 0))]
			return "冒頭の物語を完了" if entity_id == "tutorial_completed" else "関連イベントを完了"
		"dispatch_count": return "部下探索を%d回実行（現在%d回）" % [int(condition.get("value", 0)), int(model.state.get("dispatchCount", 0))]
		"ability": return "特殊能力「%s」を取得" % _name("abilities", entity_id)
		"character_captured": return "%sを巣穴へ迎える" % _name("characters", entity_id)
		"stage_cleared": return "%sを攻略" % _name("stages", entity_id)
		"stage_progress": return "%sの%d地点目へ進む" % [_name("stages", entity_id), int(condition.get("value", 0)) + 1]
		"information":
			for event in model.content.get("explorationEvents", []):
				if String(event.get("informationId", "")) == entity_id:
					return "%sを探索して「%s」を確認" % [_name("stages", String(event.get("stageId", ""))), _event_name(event)]
			return "探索で必要な情報を集める"
		"item": return "「%s」を入手" % _name("items", entity_id)
		"turn": return "%dターン目まで進む" % int(condition.get("value", 0))
		"goblin_count": return "勢力を%d体まで増やす" % int(condition.get("value", 0))
		"food": return "食料を%d以上確保" % int(condition.get("value", 0))
		"character_value", "character_state": return "%sの個別イベントを進める" % _name("characters", entity_id)
	return "関連する探索・個別イベントを進める"


func _name(collection: String, entity_id: String) -> String:
	return String(model.get_entity(collection, entity_id).get("displayName", "対象"))


func _event_name(event: Dictionary) -> String:
	return String(event.get("displayName", "新しいイベント"))


func _step(title: String, detail: String, action: String, extra: Dictionary = {}) -> Dictionary:
	var result := {"title": title, "detail": detail, "action": action}
	result.merge(extra, true)
	return result
