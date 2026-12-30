extends SceneTree
## Captures the pop world-map screen after the painted-map pass:
## nodes on the art's real landmarks, castle always visible as the final
## goal, dotted route, header strips and the bottom region index.
## Run non-headless (Xvfb):
##   xvfb-run -a godot --path . -s scripts/ui_popmap_screenshots.gd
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
	out_dir = ProjectSettings.globalize_path("res://docs/verification/ui-popmap-2026-12-30")
	DirAccess.make_dir_recursive_absolute(out_dir)
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	await wait(0.6)
	press("ゲーム開始")
	await wait(1.2)
	for step in range(12):
		if game.screen_mode != "event":
			break
		if not press("次へ"):
			press("イベント完了")
		await wait(0.35)
	# Early-game fixture: tutorial done, first region is the current target,
	# everything else still locked, the castle visible as the final goal.
	game.model.capture_character("village_girl_01", "screenshot_fixture")
	game.model.complete_tutorial("village_girl_01")
	for request in game.model.pending_story_events():
		game.model.complete_story_event(String(request.eventId))
	game._show_map()
	await wait(0.8)
	await shot("01_map")
	# Mid-game fixture: village cleared and Rita captured, so the town is
	# unlocked and the castle countdown ticks down.
	game.model.state.stages["stage_frontier_village"]["state"] = "cleared"
	game.model.state.stages["stage_frontier_village"]["progress"] = 2
	game.model.capture_character("village_girl_02", "screenshot_fixture")
	for request in game.model.pending_story_events():
		game.model.complete_story_event(String(request.eventId))
	game.model._refresh_stage_unlocks()
	game._show_map()
	await wait(0.8)
	await shot("02_map_progress")
	print("UI_POPMAP_SCREENSHOTS_DONE")
	quit(0)
