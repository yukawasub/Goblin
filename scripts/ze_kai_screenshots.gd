extends SceneTree
## Captures: status screen with renamed stats （絶望値/快楽値）, a 絶望値MAX
## event playback (new CG), and a 快楽値MAX event playback (new CG).
## Run non-headless (Xvfb):
##   xvfb-run -a godot --path . -s scripts/ze_kai_screenshots.gd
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

func _drain_events() -> void:
	for step in range(16):
		if game.screen_mode != "event":
			break
		if not press("次へ"):
			press("イベント完了")
		await wait(0.3)

func _run() -> void:
	out_dir = ProjectSettings.globalize_path("res://docs/verification/ze-kai-rename-2026-12-30")
	DirAccess.make_dir_recursive_absolute(out_dir)
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	await wait(0.6)
	press("ゲーム開始")
	await wait(1.4)
	await _drain_events()
	# Fixture: capture Mina and Rita, clear queued story events.
	for character_id in ["village_girl_01", "village_girl_02"]:
		game.model.capture_character(character_id, "screenshot_fixture")
	for request in game.model.pending_story_events():
		game.model.complete_story_event(String(request.eventId))
	# --- 絶望値MAX: Mina (fixture: set state directly, debug tools are off) ---
	var roster: Dictionary = game.model.state.characters
	roster["village_girl_01"]["conditionValues"]["ze"] = 100
	roster["village_girl_01"]["conditionStates"]["ze"] = "ze_max"
	game._start_character_event("village_girl_01")
	await wait(0.8)
	await shot("01_status_renamed")
	press("言葉で屈服させる")
	await wait(0.9)
	await shot("02_ze_max_event")
	await _drain_events()
	# --- 快楽値MAX: Rita ---
	roster["village_girl_02"]["conditionValues"]["kai"] = 100
	roster["village_girl_02"]["conditionStates"]["kai"] = "kai_max"
	game._start_character_event("village_girl_02")
	await wait(0.8)
	press("言葉で屈服させる")
	await wait(0.9)
	await shot("03_kai_max_event")
	print("ZE_KAI_SCREENSHOTS_DONE")
	quit(0)
