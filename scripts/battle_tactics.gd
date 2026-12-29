extends RefCounted
## A single, side-effect-free damage calculation shared by previews and battle turns.


static func forecast(model, action: String = "attack") -> Dictionary:
	var battle: Dictionary = model.active_battle
	if battle.is_empty() or bool(battle.get("ended", false)):
		return {"ok": false, "error": "No active battle", "action": action}
	if action not in ["attack", "guard", "focus"]:
		return {"ok": false, "error": "Unknown battle action", "action": action}
	var definition: Dictionary = battle.definition
	var settings: Dictionary = model.content.get("settings", {}).get("battle", {})
	var attack: int = model.party_attack(int(battle.partyCurrentHp))
	var damage_multiplier := maxf(0.0, float(definition.get("playerDamageMultiplier", 1.0)))
	var counter_multiplier := 1.0
	var focus_ready := bool(battle.get("focusReady", false))
	var focus_multiplier := clampf(float(settings.get("focusAttackMultiplier", 1.8)), 1.0, 5.0)
	var label := "勢力攻撃"
	var description := "全力で攻撃。倒しきれば反撃を受けません。"
	if action == "guard":
		label = "守備攻撃"
		damage_multiplier *= clampf(float(settings.get("guardDamageMultiplier", 0.55)), 0.0, 1.0)
		counter_multiplier = clampf(float(settings.get("guardCounterMultiplier", 0.4)), 0.0, 1.0)
		description = "攻撃を抑えて反撃を軽減。残り兵力を守ります。"
	elif action == "focus":
		label = "力をためる"
		counter_multiplier = clampf(float(settings.get("focusCounterMultiplier", 0.6)), 0.0, 1.0)
		description = "この手番は攻撃せず反撃を軽減。次の攻撃が%.1f倍（重ねがけ不可）。" % focus_multiplier
	if focus_ready and action != "focus":
		damage_multiplier *= focus_multiplier
	var damage := maxi(1, int(round(float(attack) * damage_multiplier))) if attack > 0 and action != "focus" else 0
	var fixed_loss := bool(definition.get("fixedLoss", false))
	var enemy_hp := maxi(0, int(battle.enemyCurrentHp) - damage)
	if fixed_loss:
		enemy_hp = maxi(1, enemy_hp)
	var will_win := enemy_hp <= 0 and not fixed_loss
	var raw_counter := int(definition.get("enemyAttack", 0))
	var rhythm := int(battle.get("enemyAttackCount", 0)) % 3
	var intent_label := "通常攻撃"
	if not fixed_loss and not String(definition.get("id", "")).begins_with("battle_tutorial"):
		if rhythm == 1:
			raw_counter = int(round(raw_counter * clampf(float(settings.get("enemyPressureMultiplier", 1.0)), 1.0, 3.0)))
			intent_label = "強攻撃・守りどころ"
		elif rhythm == 2:
			raw_counter = int(round(raw_counter * clampf(float(settings.get("enemyRecoveryMultiplier", 1.0)), 0.0, 1.0)))
			intent_label = "立て直し・攻めどころ"
	var counter := int(round(float(raw_counter) * counter_multiplier)) if not will_win else 0
	var party_hp := maxi(0, int(battle.partyCurrentHp) - counter)
	var fixed_loss_due := fixed_loss and int(battle.get("enemyAttackCount", 0)) + 1 >= maxi(1, int(definition.get("fixedLossAfterEnemyAttacks", 1)))
	if fixed_loss_due:
		party_hp = 0
	elif fixed_loss:
		party_hp = maxi(1, party_hp)
	var next_attack: int = model.party_attack(party_hp)
	return {
		"ok": true, "action": action, "label": label, "description": description,
		"partyAttack": attack, "enemyDamage": damage, "enemyCounterDamage": counter,
		"enemyHpAfter": enemy_hp, "partyHpAfter": party_hp,
		"willWin": will_win, "willLose": party_hp <= 0 and not will_win,
		"nextAttack": next_attack, "activeGoblinCount": model.active_goblin_count(party_hp),
		"focusReady": focus_ready, "focusReadyAfter": action == "focus", "fixedLoss": fixed_loss,
		"enemyIntent": "%s  /  反撃 %d" % [intent_label, raw_counter] if not fixed_loss_due else "この手番で敗走（チュートリアル）",
	}
