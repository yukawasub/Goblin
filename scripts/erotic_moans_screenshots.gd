extends SceneTree
## 2027-01-01 喘ぎ声追加 (スキル erotic_moans) の確認スクリーンショット:
## 行為系イベントで、段階の異なる喘ぎ単独ノードが表示される画面を撮影する。
## 部屋イベントのノード構成 (8): 1=open/鳴き声 2=地の文 3=喘ぎ(pre)
##   4=行為中セリフ 5=喘ぎ(post) 6=地の文(whiteFlash) 7=喘ぎ(peak) 8=締め/鳴き声
## 捕獲イベントのノード構成 (9): 1=導入 2=鳴き声 3=地の文 4=喘ぎ(pre)
##   5=行為中セリフ 6=喘ぎ(post) 7=地の文(whiteFlash) 8=喘ぎ(peak) 9=締め
## 送りは見出しの「NN / MM」を読んで目標ノードまで1回ずつ進める。
## Run: xvfb-run -a godot --path . -s scripts/erotic_moans_screenshots.gd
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
	# 見出しラベル「◆  <イベント名>     NN / MM」から現在のノード番号を読む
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
	out_dir = ProjectSettings.globalize_path("res://docs/verification/erotic-moans-2027-01-01")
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
	# 序盤 (拒否系の短い声): ミナ じっくり行為・通常 ノード3 = 喘ぎpre「いやっ…！」
	game._show_event("room_village_girl_01_action_a_default")
	await wait(0.7)
	await goto_node(3)
	await shot("01_moan_early_mina")
	await _drain_events()
	# 中盤 (連続の声): シルヴィ 捕獲 ノード6 = 喘ぎpost「あっあっあっあっ」
	game._show_event("capture_thief")
	await wait(0.7)
	await goto_node(6)
	await shot("02_moan_mid_sylvie")
	await _drain_events()
	# クライマックス (絶頂系): アーディス 全力種付け・絶望値最大 ノード7 = 喘ぎpeak
	game._show_event("room_knight_action_b_ze_max")
	await wait(0.7)
	await goto_node(7)
	await shot("03_moan_peak_ardis")
	# 絶頂直後のフィニッシュ (絶望値最大のみ): ノード8 = 声が出ないフィニッシュ
	await goto_node(8)
	await shot("04_moan_finish_ardis")
	await _drain_events()
	print("EROTIC_MOANS_SHOTS_DONE")
	quit(0)
