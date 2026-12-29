extends SceneTree
## Neutral integration checks against the actual game controls and scene lifecycle.
var game
var failures: Array[String] = []
var checks := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await _settle()
	_check(_button("ゲーム開始") != null, "Game title opens")
	_check(InputMap.action_get_events("quick_save")[0].physical_keycode == KEY_F5, "F5 matches save documentation")
	_check(InputMap.action_get_events("quick_load")[0].physical_keycode == KEY_F6, "F6 matches load documentation")
	_fit(_button("ゲーム開始"), "Start control visible")
	game.model.capture_character("village_girl_01", "test")
	game.model.complete_tutorial("village_girl_01")
	game._show_base()
	await _settle()
	for action in ["Character Event", "探索に出る", "探索依頼", "ターン終了"]:
		var control := _meta(game, "visual_action", action)
		_check(control != null, "Main action exists: " + action)
		_fit(control, "Main action fits: " + action)
	_fit(_button("セーブ"), "Save control fits")
	game._show_map()
	await _settle()
	for stage in game.store.data.stages:
		_fit(_prefix(game, String(stage.displayName) + "   /"), "Stage visible: " + String(stage.displayName))
	_fit(_button("巣穴へ戻る"), "Map return is always visible")
	game._show_stage("stage_frontier_village")
	await _settle()
	for caption in ["さらに進む", "ここを探索する", "一つ前へ", "ターン終了", "ステージを去る"]:
		_fit(_button(caption), "Exploration control visible: " + caption)
	_check(_button("一つ前へ").disabled, "Backtrack unavailable at entrance")
	var stage: Dictionary = game.model.get_entity("stages", "stage_frontier_village")
	stage.battleId = "battle_tutorial_village_01"
	game._show_stage("stage_frontier_village")
	await _settle()
	_check(_button("一般兵と戦う") != null, "Admin-defined general battle remains accessible")
	stage.erase("battleId")
	game.model.dispatch_exploration()
	game._start_character_event("village_girl_01")
	await _settle()
	var action: Dictionary = game.model.available_character_actions("village_girl_01")[0]
	_check(_button(String(action.displayName)).disabled, "Locked turn disables character actions")
	var state_before: Dictionary = game.model.state.duplicate(true)
	game._execute_character_action("village_girl_01", action)
	_check(game.screen_mode == "rooms" and game.model.state == state_before, "Rejected action cannot unlock a CG or enter reader")
	game._show_turn_result({"turnEnded": 1, "nextTurn": 2, "addedCharacterIds": ["village_girl_01", "village_girl_02", "town_girl_01"]}, "報告を確認します。", Callable())
	await _settle()
	_fit(_button("次のターンへ"), "Result continuation is fixed outside long reports")
	game.model.end_current_turn()
	var completed := {"count": 0}
	var event_data := {"id": "ui_neutral_scene", "displayName": "表示確認", "nodes": [
		{"id": "opening", "speaker": "案内", "text": "準備を確認します。", "eventCgId": "npc_rumor_scene", "nextNodeId": "closing"},
		{"id": "unused", "speaker": "案内", "text": "この行は通りません。"},
		{"id": "closing", "speaker": "案内", "text": "確認が完了しました。", "eventCgId": "npc_rumor_scene"}
	]}
	state_before = game.model.state.duplicate(true)
	game.event_history.clear()
	game._show_event_node(event_data, 0, func(): completed.count += 1, true)
	await _settle()
	var reader = game.content_root.get_child(0)
	var art: TextureRect = reader.get_node("EventCG")
	_check(art.size.x >= 1200 and art.size.y >= 670, "CG uses nearly the whole 1280 x 720 viewport")
	_fit(_button("次へ"), "Reader next visible")
	reader._toggle_art()
	_check(not reader.dialogue.visible and not reader.toolbar.visible and art.visible, "Image-only mode preserves full CG")
	reader._toggle_art()
	reader._toggle_history()
	_check(reader.history_panel.visible, "History can be opened")
	reader._forward()
	_check(completed.count == 0 and game.event_history.size() == 1, "History cannot accidentally advance")
	reader._toggle_history()
	reader.reveal = 0.0
	reader._forward()
	_check(reader.copy.visible_characters == reader.copy.text.length(), "First press reveals whole line")
	reader._forward()
	await _settle()
	reader = game.content_root.get_child(0)
	_check(reader.copy.text == "確認が完了しました。" and game.event_history.size() == 2, "Explicit nextNodeId is followed")
	reader.preferences.auto = true
	reader._process(20.0)
	_check(completed.count == 0, "Auto mode never confirms final event effects")
	reader._forward()
	reader._forward()
	_check(completed.count == 1, "Event completion is emitted only once")
	_check(game.model.state == state_before, "Replay presentation never mutates progression")
	reader.preferences.auto = false
	game._show_battle("battle_tutorial_swordswoman")
	await _settle()
	for caption in ["勢力攻撃", "守りながら攻撃", "集中"]:
		_fit(_button(caption), "Tactic control visible: " + caption)
	var enemy_card: Control = game.battle_widgets.enemyCard
	var enemy_status: Control = game.battle_widgets.enemyHp.get_parent().get_parent()
	_check(not enemy_status.get_global_rect().intersects(enemy_card.get_global_rect()), "Enemy status does not cover the character")
	var expected: Dictionary = game.model.get_battle_forecast("focus")
	_button("集中").pressed.emit()
	while game.battle_busy: await process_frame
	await _settle()
	_check(game.model.active_battle.partyCurrentHp == expected.partyHpAfter, "Focus button resolves advertised damage")
	_check(_button("集中").disabled, "Focus-ready state is visible and cannot stack")
	var texture_a = game.store.load_texture("npc_rumor_scene")
	var texture_b = game.store.load_texture("npc_rumor_scene")
	_check(texture_a == texture_b, "Repeated CG requests reuse decoded texture")
	game.store.load_from_path()
	_check(texture_a != game.store.load_texture("npc_rumor_scene"), "Content reload invalidates edited image cache")
	print("UI_UPGRADE_TEST_%s checks=%d" % ["PASS" if failures.is_empty() else "FAIL", checks])
	for failure in failures: push_error(failure)
	quit(0 if failures.is_empty() else 1)

func _settle() -> void:
	for frame in range(4): await process_frame

func _button(caption: String) -> Button:
	return _prefix(game, caption, true)

func _prefix(node: Node, caption: String, exact := false) -> Button:
	if node is Button and ((node.text == caption) if exact else node.text.begins_with(caption)):
		return node
	for child in node.get_children():
		var result := _prefix(child, caption, exact)
		if result != null: return result
	return null

func _meta(node: Node, key: String, value: String) -> Control:
	if node is Control and node.get_meta(key, "") == value: return node
	for child in node.get_children():
		var result := _meta(child, key, value)
		if result != null: return result
	return null

func _fit(control: Control, message: String) -> void:
	if control == null:
		_check(false, message + " (missing)")
		return
	var rect := control.get_global_rect()
	var viewport := Rect2(Vector2.ZERO, root.get_visible_rect().size)
	_check(control.is_visible_in_tree() and rect.size.x > 0 and rect.size.y > 0 and viewport.grow(1).encloses(rect), message + " " + str(rect))

func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures.append(message)
