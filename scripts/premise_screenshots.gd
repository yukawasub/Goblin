extends SceneTree
## 前提見直し (2026-12-30) 後のイベント再生画面の撮影:
## 導入 (新前提) / 捕獲クライマックス / 無理矢理・絶望値最大 /
## 快楽責め・快楽値最大 / 孕値段階イベント。
## Run non-headless (Xvfb):
##   xvfb-run -a godot --path . -s scripts/premise_screenshots.gd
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

func _node_number() -> int:
	return _scan_node_number(root)

func _scan_node_number(node: Node) -> int:
	if node is Label:
		var t := (node as Label).text
		var parts := t.split("/")
		if parts.size() == 2 and parts[1].strip_edges().is_valid_int() and parts[0].length() >= 2:
			var tail := parts[0].substr(parts[0].length() - 2).strip_edges()
			if tail.is_valid_int():
				return int(tail)
	for child in node.get_children():
		var found := _scan_node_number(child)
		if found > 0:
			return found
	return 0

func _drain_events() -> void:
	for step in range(20):
		if game.screen_mode != "event":
			break
		if not press("次へ"):
			press("イベント完了")
		await wait(0.3)

func _run() -> void:
	out_dir = ProjectSettings.globalize_path("res://docs/verification/goblin-premise-2026-12-30")
	DirAccess.make_dir_recursive_absolute(out_dir)
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	await wait(0.6)
	# --- 導入: 新前提の宣言ノード ---
	press("ゲーム開始")
	await wait(1.2)
	press("次へ")
	await wait(0.8)
	await shot("01_intro_premise")
	await _drain_events()
	# --- 捕獲: セレス捕獲イベントのクライマックス (05/06 まで送る) ---
	game._show_event("capture_sister")
	await wait(0.8)
	for i in range(16):
		if _node_number() >= 5:
			break
		press("次へ")
		await wait(0.45)
	await wait(0.4)
	await shot("02_capture_climax")
	await _drain_events()
	# Fixture: Mina / Rita を捕獲し、キューの物語イベントを消化する
	for character_id in ["village_girl_01", "village_girl_02"]:
		game.model.capture_character(character_id, "screenshot_fixture")
	for request in game.model.pending_story_events():
		game.model.complete_story_event(String(request.eventId))
	var roster: Dictionary = game.model.state.characters
	# --- 無理矢理・絶望値最大: ミナ ---
	roster["village_girl_01"]["conditionValues"]["ze"] = 100
	roster["village_girl_01"]["conditionStates"]["ze"] = "ze_max"
	game._start_character_event("village_girl_01")
	await wait(0.8)
	press("無理矢理")
	await wait(0.9)
	await shot("03_room_force_ze_max")
	await _drain_events()
	# --- 快楽責め・快楽値最大: リタ ---
	roster["village_girl_02"]["conditionValues"]["kai"] = 100
	roster["village_girl_02"]["conditionStates"]["kai"] = "kai_max"
	game._start_character_event("village_girl_02")
	await wait(0.8)
	press("快楽責め")
	await wait(0.9)
	await shot("04_room_pleasure_kai_max")
	await _drain_events()
	# --- 孕値段階イベント (50) ---
	game._show_event("haru_village_girl_01_50")
	await wait(0.8)
	press("次へ")
	await wait(0.6)
	await shot("05_haru_stage_50")
	await _drain_events()
	print("PREMISE_SCREENSHOTS_DONE")
	quit(0)
