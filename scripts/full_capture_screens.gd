extends SceneTree
## Full-capture Phase 2, part 2: main screens, character details, nest
## cells, battles, cut-in displays (all 13) + one genuine battle-triggered
## cut-in, special-unit birth results, endings and game over.
## Run non-headless (Xvfb):
##   xvfb-run -a godot --path . -s scripts/full_capture_screens.gd
var game
var base_dir := ""
var reader_script: GDScript = preload("res://scripts/ui/event_reader.gd")

const ALL_CHARACTERS := ["village_girl_01", "village_girl_02", "mage_apprentice", "town_girl_01", "town_girl_02", "adventurer_apprentice", "swordswoman", "sister", "mage", "knight", "maid", "thief", "princess"]
const BATTLES := ["battle_tutorial_swordswoman", "battle_tutorial_village_01", "battle_mage_apprentice", "battle_adventurer_apprentice", "battle_swordswoman", "battle_sister", "battle_mage", "battle_knight", "battle_maid", "battle_thief", "battle_princess"]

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
	var path := dir.path_join(name + ".png")
	image.save_png(path)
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

func _find_scroll(node: Node) -> ScrollContainer:
	if node is ScrollContainer and (node as ScrollContainer).is_visible_in_tree():
		return node
	for child in node.get_children():
		var found := _find_scroll(child)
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

func _run() -> void:
	base_dir = ProjectSettings.globalize_path("res://docs/verification/full-capture-2026-12-30")
	DirAccess.make_dir_recursive_absolute(base_dir)
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	await wait(0.6)
	# --- Main screens -----------------------------------------------------
	await shot("screens", "title")
	game._show_map()
	await wait(0.8)
	await shot("screens", "map_early")
	game._show_base("撮影用")
	await wait(0.8)
	await shot("screens", "base_early")
	# Fixture: full roster captured.
	for character_id in ALL_CHARACTERS:
		game.model.capture_character(character_id, "capture_fixture")
	for request in game.model.pending_story_events():
		game.model.complete_story_event(String(request.eventId))
	game.model.state["goblinCount"] = 60
	# --- Nest cells (3 scroll positions cover all 13) ---------------------
	game.selected_cell_character_id = "village_girl_01"
	game._show_character_event_selection()
	await wait(0.8)
	await shot("screens", "nest_cells_top")
	var scroll := _find_scroll(game)
	if scroll:
		scroll.scroll_vertical = 420
		await wait(0.5)
		await shot("screens", "nest_cells_mid")
		scroll.scroll_vertical = 900
		await wait(0.5)
		await shot("screens", "nest_cells_bottom")
	# --- Character details -------------------------------------------------
	for character_id in ALL_CHARACTERS:
		game.selected_cell_character_id = character_id
		game._start_character_event(character_id)
		await wait(0.7)
		await shot("characters", character_id + "_detail")
	# --- Stage screen -------------------------------------------------------
	var first_stage := String(game.store.data.stages[0].get("id", ""))
	game._show_stage(first_stage)
	await wait(0.8)
	await shot("screens", "stage_first")
	# --- Gallery (all events unlocked for the shot) ------------------------
	for event_data in game.store.data.get("events", []):
		game.model.record_event_seen(String(event_data.get("id", "")))
	game.model.save_gallery_unlocks()
	game._show_event_gallery()
	await wait(0.8)
	await shot("screens", "gallery_full")
	# --- Battles -------------------------------------------------------------
	for battle_id in BATTLES:
		game._show_battle(battle_id)
		await wait(0.9)
		if game.screen_mode == "battle":
			await shot("battles", battle_id)
		else:
			print("BATTLE_FAILED ", battle_id, " mode=", game.screen_mode)
	# --- Cut-in displays (all 13, over the base screen) ---------------------
	game._show_base("カットイン撮影")
	await wait(0.6)
	for character_id in ALL_CHARACTERS:
		var character: Dictionary = game.model.get_entity("characters", character_id)
		var texture: Texture2D = game._portrait_texture(game.store.character_asset_id(character, "cutinImageId", ""))
		game.cutin_player.play_cutin(StringName("recruitable_half_hp"), texture, String(character.get("displayName", "")))
		await wait(0.85)
		await shot("cutins", character_id + "_cutin")
		await game.cutin_player.cutin_finished
		await wait(0.2)
	# --- One genuine battle-triggered cut-in (Mina, tutorial village) -------
	game.model.state["goblinCount"] = 3
	game._show_battle("battle_tutorial_village_01")
	await wait(0.9)
	var triggered := false
	for step in range(10):
		if game.screen_mode != "battle":
			break
		press("勢力攻撃")
		for poll in range(30):
			await wait(0.1)
			if game.cutin_player.is_playing():
				await wait(0.55)
				await shot("cutins", "battle_triggered_mina")
				triggered = true
				break
		if triggered:
			break
		await wait(1.2)
	print("CUTIN_TRIGGERED=", triggered)
	await wait(2.5)
	# --- Special-unit birth results (real flow, fixtured pending state) -----
	for pair in [["mage_apprentice", "hara_max_mage_apprentice", "unit_barrier_breaker"], ["mage", "hara_max_mage", "unit_lockpicker"]]:
		var character_id := String(pair[0])
		var progress: Dictionary = game.model.state.characters[character_id]
		progress["conditionValues"]["hara"] = 100
		progress["haraGenerationPending"] = {"eventId": String(pair[1]), "eventState": "ready", "readyTurn": 0}
		game.model.state.characters[character_id] = progress
		game._show_base("出産イベント撮影")
		await wait(0.7)
		if press("出産イベントを開始"):
			await wait(0.7)
			await _advance_event_to_end()
			await wait(0.8)
			await shot("special", String(pair[2]))
			press("確認")
			await wait(0.5)
		else:
			print("BIRTH_BUTTON_MISSING ", character_id)
	# --- Endings -------------------------------------------------------------
	for ending_type in ["standard", "all_hara_max", "domination", "prosperity", "defeat"]:
		game.model.state["endingType"] = ending_type
		game._show_ending()
		await wait(0.7)
		await shot("endings", "ending_" + ending_type)
	game.model.state["endingType"] = "defeat"
	game._show_game_over()
	await wait(0.7)
	await shot("endings", "game_over_defeat")
	# --- Map late --------------------------------------------------------------
	game._show_map()
	await wait(0.8)
	await shot("screens", "map_late")
	print("CAPTURE_SCREENS_DONE")
	quit(0)
