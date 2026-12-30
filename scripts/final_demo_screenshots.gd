extends SceneTree
## Captures the main screens for the final demo record. Run non-headless (Xvfb):
##   xvfb-run -a godot --path . -s scripts/final_demo_screenshots.gd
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
	out_dir = ProjectSettings.globalize_path("res://docs/verification/final-demo")
	DirAccess.make_dir_recursive_absolute(out_dir)
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	await wait(0.6)
	await shot("01_title")
	press("ゲーム開始")
	await wait(1.6)
	await shot("04_event")
	# Advance the intro event to its end.
	for step in range(12):
		if game.screen_mode != "event":
			break
		if not press("次へ"):
			press("イベント完了")
		await wait(0.35)
	game._show_base()
	await wait(0.6)
	await shot("03_nest")
	game._show_map()
	await wait(0.6)
	await shot("02_map")
	game._show_character_event_selection()
	await wait(0.6)
	await shot("05_rooms")
	game._show_battle("battle_mage_apprentice")
	await wait(1.2)
	await shot("06_battle")
	game._show_event_gallery()
	await wait(0.6)
	await shot("07_gallery")
	game.model.apply_ending("domination", "event_ending_domination")
	game._show_event("event_ending_domination", Callable(game, "_show_ending"))
	await wait(1.4)
	for step in range(10):
		if game.screen_mode != "event":
			break
		if not press("次へ"):
			press("イベント完了")
		await wait(0.35)
	await wait(0.6)
	await shot("08_ending")
	print("FINAL_DEMO_SCREENSHOTS_DONE")
	quit(0)
