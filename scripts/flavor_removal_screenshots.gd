extends SceneTree
## 2027-01-01 テキスト修正 (職業絡みセリフ全消し) の確認スクリーンショット:
## 以前は職業・属性絡みだったキャラの行為イベントを撮影する。
## セリフは性格ベースの生の反応のみ、地の文には誇り系テーマ (許容) が入る。
## Run: xvfb-run -a godot --path . -s scripts/flavor_removal_screenshots.gd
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
	out_dir = ProjectSettings.globalize_path("res://docs/verification/text-flavor-removal-2027-01-01")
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
	# シルヴィ (じっくり行為・通常): ノード3 = 行為中セリフ (旧: 精霊への呼びかけ)
	game._show_event("room_thief_action_a_default")
	await wait(0.7)
	await advance()
	await advance()
	await shot("01_event_sylvie_mid")
	await _drain_events()
	# メイファ (全力種付け・通常): ノード3 = 行為中セリフ (旧: 諜報員風の言い回し)
	game._show_event("room_maid_action_b_default")
	await wait(0.7)
	await advance()
	await advance()
	await shot("02_event_meifa_mid")
	await _drain_events()
	# アーディス (じっくり行為・絶望値最大): ノード3 = 行為中セリフ (旧: 戦場絡み)
	game._show_event("room_knight_action_a_ze_max")
	await wait(0.7)
	await advance()
	await advance()
	await shot("03_event_ardis_mid")
	# ノード4 = 地の文 (クライマックス+余韻+誇り系テーマ: 地の文では許容)
	await advance()
	await shot("04_event_ardis_narration")
	await _drain_events()
	# シルヴィ捕獲: ノード4 = 行為中セリフ (旧: 「精霊たちよ、助けて」)
	game._show_event("capture_thief")
	await wait(0.7)
	await advance()
	await advance()
	await advance()
	await shot("05_event_sylvie_capture_mid")
	await _drain_events()
	print("FLAVOR_REMOVAL_SHOTS_DONE")
	quit(0)
