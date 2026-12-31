extends SceneTree
## 2026-12-31 テキスト修正の確認スクリーンショット:
## 行為イベントのセリフ (行為中の断片的な反応 mid / 行為後の close) が
## 分かる画面を撮影する。地の文は外見特徴なし。
## Run: xvfb-run -a godot --path . -s scripts/text_revision_screenshots.gd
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

func advance() -> void:
	# 「次へ」1回目はタイプ表示の完了に消費されるため2回押す
	press("次へ")
	await wait(0.4)
	press("次へ")
	await wait(0.8)

func _run() -> void:
	out_dir = ProjectSettings.globalize_path("res://docs/verification/text-revision-2026-12-31")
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
	# じっくり行為 (ミナ・通常): ノード3 = 行為中セリフ, ノード5 = 行為後セリフ
	game._show_event("room_village_girl_01_action_a_default")
	await wait(0.7)
	await advance()
	await advance()
	await shot("01_event_jikkuri_mid")
	await advance()
	await advance()
	await shot("02_event_jikkuri_close")
	await _drain_events()
	# 全力種付け (リタ・通常): ノード3 = 行為中セリフ
	game._show_event("room_village_girl_02_action_b_default")
	await wait(0.7)
	await advance()
	await advance()
	await shot("03_event_full_seed_mid")
	await _drain_events()
	# 絶望値最大 (シルヴィ・じっくり行為): ノード3 = 行為中セリフ
	game._show_event("room_thief_action_a_ze_max")
	await wait(0.7)
	await advance()
	await advance()
	await shot("04_event_ze_max_mid")
	await _drain_events()
	print("TEXT_REVISION_SHOTS_DONE")
	quit(0)
