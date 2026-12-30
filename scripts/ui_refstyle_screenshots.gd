extends SceneTree
## Captures screens after the reference-style (mock-approved) UI pass:
## title plates, prison-cell nest screen, and the unlock-based world map.
## Run non-headless (Xvfb):
##   xvfb-run -a godot --path . -s scripts/ui_refstyle_screenshots.gd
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
	out_dir = ProjectSettings.globalize_path("res://docs/verification/ui-refstyle-2026-12-30")
	DirAccess.make_dir_recursive_absolute(out_dir)
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	await wait(0.6)
	await shot("01_title")
	press("ゲーム開始")
	await wait(1.6)
	for step in range(12):
		if game.screen_mode != "event":
			break
		if not press("次へ"):
			press("イベント完了")
		await wait(0.35)
	# Fixture: capture a roster so the cells are occupied, with varied
	# states so the name plates show the existing state vocabulary.
	for character_id in ["village_girl_01", "village_girl_02", "mage_apprentice", "town_girl_01", "town_girl_02", "adventurer_apprentice", "swordswoman", "sister"]:
		game.model.capture_character(character_id, "screenshot_fixture")
	for request in game.model.pending_story_events():
		game.model.complete_story_event(String(request.eventId))
	var roster: Dictionary = game.model.state.characters
	if roster.has("village_girl_01"):
		roster["village_girl_01"]["pregnancyState"] = "pregnant"
		roster["village_girl_01"]["conditionValues"]["hara"] = 100
	if roster.has("village_girl_02"):
		roster["village_girl_02"]["conditionValues"]["hara"] = 75
	if roster.has("mage_apprentice"):
		roster["mage_apprentice"]["conditionValues"]["hara"] = 50
	if roster.has("swordswoman"):
		roster["swordswoman"]["pregnancyState"] = "recovering"
		roster["swordswoman"]["recoveryTurnsRemaining"] = 2
		roster["swordswoman"]["totalBirths"] = 1
	game.selected_cell_character_id = "village_girl_01"
	game._show_character_event_selection()
	await wait(0.8)
	await shot("02_nest")
	game._show_map()
	await wait(0.8)
	await shot("03_map")
	print("UI_REFSTYLE_SCREENSHOTS_DONE")
	quit(0)
