extends SceneTree
## 2027-01-01 画像スロット整備の確認スクリーンショット:
## ミナ じっくり行為・通常 (8ノード) で CG が 導入(仮絵) → 中盤(既存・襲撃CG)
## → フィニッシュ(仮絵) と切り替わることを確認する。
##   ノード2 = 導入 / ノード4 = 中盤 / ノード7 = フィニッシュ (6が whiteFlash)
## ついでに 全力種付け・通常 のフィニッシュ (孕ませフィニッシュ仮絵) も1点。
## Run: xvfb-run -a godot --path . -s scripts/image_slots_screenshots.gd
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
	for step in range(40):
		if game.screen_mode != "event":
			break
		if not press("次へ"):
			press("イベント完了")
		await wait(0.3)

func _current_node() -> int:
	var label := _heading_label(root)
	if label == null:
		return -1
	var text := label.text
	var slash := text.rfind("/")
	if slash < 0:
		return -1
	var head := text.substr(0, slash).strip_edges()
	var num := ""
	for i in range(head.length() - 1, -1, -1):
		var ch := head.substr(i, 1)
		if ch >= "0" and ch <= "9":
			num = ch + num
		elif num != "":
			break
	return int(num) if num != "" else -1

func _heading_label(node: Node) -> Label:
	if node is Label and node.is_visible_in_tree() and " / " in node.text and "◆" in node.text:
		return node
	for child in node.get_children():
		var found := _heading_label(child)
		if found:
			return found
	return null

func goto_node(target: int) -> void:
	for step in range(60):
		var cur := _current_node()
		if cur == target:
			await wait(0.6)
			return
		press("次へ")
		await wait(0.45)
	await wait(0.6)

func _run() -> void:
	out_dir = ProjectSettings.globalize_path("res://docs/verification/image-slots-2027-01-01")
	DirAccess.make_dir_recursive_absolute(out_dir)
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	await wait(0.8)
	press("ゲーム開始")
	await wait(1.0)
	await _drain_events()
	game.model.capture_character("village_girl_01", "debug")
	game._show_base()
	await wait(0.5)
	await _drain_events()
	# じっくり行為・通常: 導入 → 中盤 → フィニッシュ
	game._show_event("room_village_girl_01_action_a_default")
	await wait(0.7)
	await goto_node(2)
	await shot("01_event_assault_intro")
	await goto_node(4)
	await shot("02_event_assault_mid")
	await goto_node(7)
	await shot("03_event_assault_finish")
	await _drain_events()
	# 全力種付け・通常: フィニッシュ (孕ませ側)
	game._show_event("room_village_girl_01_action_b_default")
	await wait(0.7)
	await goto_node(7)
	await shot("04_event_seed_finish")
	await _drain_events()
	print("IMAGE_SLOTS_SHOTS_DONE")
	quit(0)
