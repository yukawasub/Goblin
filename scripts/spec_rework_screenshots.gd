extends SceneTree
## 2026-12-31 仕様変更の確認スクリーンショット:
## タイトル / セーブスロットUI / タイトルへ確認ダイアログ / 巣穴(部屋一覧) /
## キャラ詳細 (絶望値・孕値のみ + 行動2種) / イベント再生 (ゴブリンの鳴き声・
## 捕獲クライマックス) / 全力種付け / 絶望値最大。
## Run: xvfb-run -a godot --path . -s scripts/spec_rework_screenshots.gd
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
	for step in range(30):
		if game.screen_mode != "event":
			break
		if not press("次へ"):
			press("イベント完了")
		await wait(0.3)

func _run() -> void:
	out_dir = ProjectSettings.globalize_path("res://docs/verification/spec-rework-2026-12-31")
	DirAccess.make_dir_recursive_absolute(out_dir)
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	await wait(0.8)
	await shot("01_title")
	press("ゲーム開始")
	await wait(1.0)
	await _drain_events()
	# ミナを捕獲して部屋・詳細画面を撮影できる状態にする
	game.model.capture_character("village_girl_01", "debug")
	game._show_base()
	await wait(0.5)
	await _drain_events()
	# スロットUIで埋まり具合が見えるよう 1 と 3 に保存しておく
	game.model.save_to_slot(1)
	game.model.save_to_slot(3)
	game._save_game()
	await wait(0.6)
	await shot("02_save_slots")
	press("戻る")
	await wait(0.5)
	game._confirm_return_to_title()
	await wait(0.6)
	await shot("03_title_confirm_dialog")
	press("キャンセル")
	await wait(0.4)
	game._show_rooms()
	await wait(0.6)
	await shot("04_rooms")
	game._start_character_event("village_girl_01")
	await wait(0.6)
	await shot("05_character_detail")
	# 捕獲イベント: ノード2 = ゴブリンの鳴き声, ノード3 = クライマックス地の文
	# (「次へ」1回目はタイプ表示の完了に消費されるため、各送りに2回押す)
	game._show_event("capture_village_girl_02")
	await wait(0.7)
	await shot("06_event_capture_open")
	press("次へ")
	await wait(0.4)
	press("次へ")
	await wait(0.8)
	await shot("07_event_goblin_cry")
	press("次へ")
	await wait(0.4)
	press("次へ")
	await wait(1.2)
	await shot("08_event_capture_climax")
	await _drain_events()
	# 全力種付けイベント: ノード2 = 種付けの地の文 (whiteFlash)
	game._show_event("room_village_girl_02_action_b_default")
	await wait(0.7)
	press("次へ")
	await wait(0.4)
	press("次へ")
	await wait(3.8)
	await shot("09_event_full_seed")
	await _drain_events()
	# 絶望値最大イベント
	game._show_event("room_knight_action_a_ze_max")
	await wait(0.7)
	await shot("10_event_ze_max")
	await _drain_events()
	print("SPEC_REWORK_SHOTS_DONE")
	quit(0)
