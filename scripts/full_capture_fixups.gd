extends SceneTree
## Full-capture Phase 2, fixups: the genuine battle-triggered cut-in and
## the two special-unit birth results, which need their own setup.
##   xvfb-run -a godot --path . -s scripts/full_capture_fixups.gd
var game
var base_dir := ""
var reader_script: GDScript = preload("res://scripts/ui/event_reader.gd")

const ALL_CHARACTERS := ["village_girl_01", "village_girl_02", "mage_apprentice", "town_girl_01", "town_girl_02", "adventurer_apprentice", "swordswoman", "sister", "mage", "knight", "maid", "thief", "princess"]

func _initialize() -> void:
	call_deferred("_run")

func wait(seconds: float) -> void:
	await create_timer(seconds).timeout

func shot(subdir: String, name: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var dir := base_dir.path_join(subdir)
	DirAccess.make_dir_recursive_absolute(dir)
	var image := root.get_texture().get_image()
	image.save_png(dir.path_join(name + ".png"))
	print("SHOT ", subdir, "/", name)

func press(copy: String) -> bool:
	var found := _button(root, copy)
	if found == null:
		return false
	found.pressed.emit()
	return true

func _button(node: Node, copy: String) -> Button:
	if node is Button and node.text == copy and node.is_visible_in_tree() and not node.disabled:
		return node
	for child in node.get_children():
		var found := _button(child, copy)
		if found:
			return found
	return null

func _find_reader(node: Node) -> Control:
	if node.get_script() == reader_script:
		return node
	for child in node.get_children():
		var found := _find_reader(child)
		if found:
			return found
	return null

func _advance_event_to_end(max_steps := 40) -> void:
	for step in range(max_steps):
		if game.screen_mode != "event":
			return
		var reader := _find_reader(game)
		if reader:
			reader.set("reveal", 1000000.0)
		await process_frame
		if not press("次へ"):
			press("イベント完了")
		await wait(0.3)

func _drain_to_base() -> void:
	for step in range(40):
		# Fixture noise: story events queued by the mass capture are
		# completed in the model (they are captured separately in the
		# events pass); only the display flow matters here.
		for request in game.model.pending_story_events():
			game.model.complete_story_event(String(request.eventId))
		# The full-roster fixture satisfies ending conditions and
		# _show_base would keep replaying the ending event; the ending
		# screens are captured separately, so hold the flag down here.
		game.model.state["ending"] = false
		game.model.state["gameOver"] = false
		if game.screen_mode == "base":
			return
		if game.screen_mode == "event":
			await _advance_event_to_end()
		elif game.screen_mode == "result":
			press("確認")
			await wait(0.5)
		else:
			game._show_base("撮影用")
			await wait(0.6)

func _run() -> void:
	base_dir = ProjectSettings.globalize_path("res://docs/verification/full-capture-2026-12-30")
	DirAccess.make_dir_recursive_absolute(base_dir)
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	await wait(0.6)
	for character_id in ALL_CHARACTERS:
		game.model.capture_character(character_id, "capture_fixture")
	for request in game.model.pending_story_events():
		game.model.complete_story_event(String(request.eventId))
	# --- Genuine battle-triggered cut-in: 4 goblins deal 8 damage to
	# Mina (12 HP), crossing the 50% cut-in threshold without ending it.
	game.model.state["goblinCount"] = 4
	game._show_battle("battle_tutorial_village_01")
	await wait(0.9)
	var triggered := false
	for step in range(6):
		if game.screen_mode != "battle":
			break
		press("勢力攻撃")
		for poll in range(80):
			await wait(0.1)
			if game.cutin_player.is_playing():
				await wait(0.5)
				await shot("cutins", "battle_triggered_mina")
				triggered = true
				break
			if not game.battle_busy and poll > 20:
				break
		if triggered:
			break
		await wait(0.5)
	print("CUTIN_TRIGGERED=", triggered)
	await wait(2.5)
	# --- Special-unit birth results -------------------------------------
	await _drain_to_base()
	for pair in [["mage_apprentice", "hara_max_mage_apprentice", "unit_barrier_breaker"], ["mage", "hara_max_mage", "unit_lockpicker"]]:
		var character_id := String(pair[0])
		var progress: Dictionary = game.model.state.characters[character_id]
		progress["conditionValues"]["hara"] = 100
		progress["haraGenerationPending"] = {"eventId": String(pair[1]), "eventState": "ready", "readyTurn": 0}
		game.model.state.characters[character_id] = progress
		game.model.state["ending"] = false
		game.model.state["gameOver"] = false
		game._show_base("出産イベント撮影")
		await wait(0.7)
		await _drain_to_base()
		if press("出産イベントを開始"):
			await wait(0.7)
			await _advance_event_to_end()
			await wait(0.8)
			if game.screen_mode == "result":
				await shot("special", String(pair[2]))
				press("確認")
				await wait(0.5)
			else:
				print("BIRTH_RESULT_NOT_SHOWN ", character_id, " mode=", game.screen_mode)
		else:
			print("BIRTH_BUTTON_MISSING ", character_id, " mode=", game.screen_mode)
		await _drain_to_base()
	print("CAPTURE_FIXUPS_DONE")
	quit(0)
