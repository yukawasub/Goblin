extends SceneTree
## Captures every screen for the button-unification + fierce-goblin pass
## (2026-12-30): all buttons in the torn-plate language, no clipped
## labels, fierce goblin art in the intro event and tutorial battle.
## Run non-headless (Xvfb):
##   xvfb-run -a godot --path . -s scripts/ui_buttons_screenshots.gd
var game
var out_dir := ""

func _initialize() -> void:
	call_deferred("_run")

func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var path := out_dir.path_join(name + ".png")
	image.save_png(path)
	print("SHOT ", path, " ", image.get_size())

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

func wait(seconds: float) -> void:
	await create_timer(seconds).timeout

func _run() -> void:
	out_dir = ProjectSettings.globalize_path("res://docs/verification/ui-buttons-goblin-2026-12-30")
	DirAccess.make_dir_recursive_absolute(out_dir)
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	await wait(0.6)
	await shot("01_title")
	press("ゲーム開始")
	await wait(1.2)
	await shot("02_event_intro")
	# Advance the intro until the tutorial battle starts.
	for step in range(60):
		if game.screen_mode == "battle":
			break
		if not press("次へ"):
			press("イベント完了")
		await wait(0.25)
	await wait(0.8)
	await shot("03_battle")
	# Fixture roster for the nest / detail / map screens.
	for character_id in ["village_girl_01", "village_girl_02", "mage_apprentice", "town_girl_01", "town_girl_02", "adventurer_apprentice", "swordswoman", "sister"]:
		game.model.capture_character(character_id, "screenshot_fixture")
	for request in game.model.pending_story_events():
		game.model.complete_story_event(String(request.eventId))
	var roster: Dictionary = game.model.state.characters
	if roster.has("village_girl_02"):
		roster["village_girl_02"]["totalBirths"] = 1
		roster["village_girl_02"]["childrenBorn"] = 2
		roster["village_girl_02"]["conditionValues"]["hara"] = 25
	game._show_base("スクリーンショット確認")
	await wait(0.8)
	await shot("04_base")
	game.selected_cell_character_id = "village_girl_02"
	game._show_character_event_selection()
	await wait(0.8)
	await shot("05_nest")
	game._start_character_event("village_girl_02")
	await wait(0.8)
	await shot("06_character_detail")
	var first_stage := String(game.store.data.stages[0].get("id", ""))
	if not first_stage.is_empty():
		game._show_stage(first_stage)
		await wait(0.8)
		await shot("07_stage")
	# Display-only turn result fixture.
	game._show_turn_result({
		"turnEnded": 5, "nextTurn": 6, "actionId": "sleep",
		"foodBefore": 30, "foodAfter": 35, "foodDelta": 5,
		"goblinBefore": 5, "goblinAfter": 5, "goblinDelta": 0,
		"addedCharacterIds": ["village_girl_02"],
	}, "休息してターンを終えました。", func(): pass)
	await wait(0.8)
	await shot("08_turn_result")
	# Gallery with a couple of unlocked entries.
	game.model.record_event_seen("event_intro")
	game.model.record_event_seen("capture_village_girl_01")
	game.model.save_gallery_unlocks()
	game._show_event_gallery()
	await wait(0.8)
	await shot("09_gallery")
	# Late-game map: everyone but the princess captured.
	for character_id in ["mage", "knight", "maid", "thief"]:
		game.model.capture_character(character_id, "screenshot_fixture")
	for request in game.model.pending_story_events():
		game.model.complete_story_event(String(request.eventId))
	game._show_map()
	await wait(0.8)
	await shot("10_map_late")
	game.model.state["endingType"] = "standard"
	game._show_ending()
	await wait(0.8)
	await shot("11_ending")
	print("UI_BUTTONS_SCREENSHOTS_DONE")
	quit(0)
