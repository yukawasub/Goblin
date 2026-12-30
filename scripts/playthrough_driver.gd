extends SceneTree
## Full playthrough driver: plays the game from title to ending through the
## real UI (button presses, event-reader forwards, battle action buttons),
## following the in-game objective guide ("目的へ進む"). No debug APIs and no
## direct state writes; progression happens only through the same handlers a
## player triggers. Captures milestone screenshots and a timeline log.
## Run non-headless (Xvfb):
##   xvfb-run -a godot --path . -s scripts/playthrough_driver.gd
## Outputs: docs/verification/playthrough-2026-12-30/*.png + result.json

const V4_TEST := preload("res://scripts/campaign_v4_test.gd")
const MAX_STEPS := 12000

var game
var out_dir := ""
var step_count := 0
var done := false
var phase := "play" # play -> to_gallery -> gallery -> replay -> finish
var timeline: Array[String] = []
var notes: Array[String] = []
var shots: Dictionary = {}
var prev_chars: Dictionary = {}
var prev_stages: Dictionary = {}
var prev_completed: Dictionary = {}
var prev_turn := -1
var prev_screen := ""
var expect_event := ""
var last_heading := ""
var battle_plan: Array = []
var battle_plan_key := ""
var rooms_purpose := "" # "", "shot05", "shot08"
var last_sig := ""
var stuck := 0
var start_msec := 0
var ending_summary := {}

func _initialize() -> void:
	call_deferred("_run")

func log_line(text: String) -> void:
	timeline.append(text)
	print("[PLAY] ", text)

func note(text: String) -> void:
	notes.append(text)
	print("[NOTE] ", text)

func wait_s(seconds: float) -> void:
	await create_timer(seconds).timeout

func shot(key: String, filename: String) -> void:
	if shots.has(key):
		return
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var path := out_dir.path_join(filename)
	image.save_png(path)
	shots[key] = filename
	print("SHOT ", key, " -> ", path, " ", image.get_size())

# ------------------------------------------------------------------ buttons
func _collect_buttons(node: Node, out: Array) -> void:
	if node is Button and node.is_visible_in_tree() and not node.disabled:
		out.append(node)
	for child in node.get_children():
		_collect_buttons(child, out)

func all_buttons() -> Array:
	var out: Array = []
	_collect_buttons(root, out)
	return out

func press(btn: Button) -> void:
	if btn != null:
		btn.pressed.emit()

func button_exact(text: String) -> Button:
	for btn in all_buttons():
		if btn.text == text:
			return btn
	return null

func button_contains(text: String) -> Button:
	for btn in all_buttons():
		if btn.text.contains(text):
			return btn
	return null

func button_begins(text: String) -> Button:
	for btn in all_buttons():
		if btn.text.begins_with(text):
			return btn
	return null

func button_meta(key: String, value: String) -> Button:
	for btn in all_buttons():
		if btn.has_meta(key) and String(btn.get_meta(key)) == value:
			return btn
	return null

func footer_button() -> Button:
	if game == null or game.footer_panel == null:
		return null
	var out: Array = []
	_collect_buttons(game.footer_panel, out)
	return out[0] if not out.is_empty() else null

func find_reader() -> Node:
	return _find_reader(root)

func _find_reader(node: Node) -> Node:
	if node.has_signal("advance_requested") and node.has_method("_forward"):
		return node
	for child in node.get_children():
		var found := _find_reader(child)
		if found != null:
			return found
	return null

func tree_has_label(text_part: String) -> bool:
	return _label_search(root, text_part)

func _label_search(node: Node, text_part: String) -> bool:
	if node is Label and node.is_visible_in_tree() and node.text.contains(text_part):
		return true
	for child in node.get_children():
		if _label_search(child, text_part):
			return true
	return false

# ------------------------------------------------------------- state diff
func diff_state() -> void:
	var model = game.model
	if model == null or model.state.is_empty():
		return
	var st: Dictionary = model.state
	var turn := int(st.get("turn", 0))
	if prev_turn >= 0 and turn != prev_turn:
		log_line("―― ターン %d 開始（ゴブリン %d体 / 捕獲 %d人 / 食料 %d）" % [turn, int(st.get("goblinCount", 0)), st.get("characters", {}).size(), int(st.get("food", 0))])
	prev_turn = turn
	var chars: Dictionary = st.get("characters", {})
	for character_id in chars:
		var p: Dictionary = chars[character_id]
		var values: Dictionary = p.get("conditionValues", {})
		var cur := {
			"hara": int(values.get("hara", 0)),
			"pregnancy": String(p.get("pregnancyState", "none")),
			"births": int(p.get("totalBirths", 0)),
			"children": int(p.get("childrenBorn", 0)),
		}
		var name := String(model.get_entity("characters", character_id).get("displayName", character_id))
		if not prev_chars.has(character_id):
			log_line("ターン%d: 【捕獲】%s（累計 %d人）" % [turn, name, chars.size()])
			if expect_event == "":
				expect_event = "capture"
		else:
			var prev: Dictionary = prev_chars[character_id]
			if cur.hara >= 100 and int(prev.hara) < 100:
				log_line("ターン%d: 【孕値MAX】%s の孕値が100に到達" % [turn, name])
			if cur.pregnancy == "pregnant" and String(prev.pregnancy) != "pregnant":
				log_line("ターン%d: 【妊娠】%s が妊娠した" % [turn, name])
				if expect_event == "":
					expect_event = "pregnancy"
			if cur.births > int(prev.births):
				log_line("ターン%d: 【出産】%s が出産（このキャラ通算 %d回 / 子ゴブリン累計 %d体 / 勢力 %d体）" % [turn, name, cur.births, int(st.get("totalChildrenBorn", 0)), int(st.get("goblinCount", 0))])
		prev_chars[character_id] = cur
	for stage_id in st.get("stages", {}):
		var runtime: Dictionary = st.stages[stage_id]
		var available: bool = model.stage_is_available(stage_id)
		var definition: Dictionary = model.get_entity("stages", stage_id)
		var cleared := int(runtime.get("progress", 0)) >= int(definition.get("clearProgress", 999))
		var prev: Dictionary = prev_stages.get(stage_id, {"available": false, "cleared": false})
		if available and not bool(prev.available):
			log_line("ターン%d: 【地域解放】%s が解放された" % [turn, String(definition.get("displayName", stage_id))])
		if cleared and not bool(prev.cleared):
			log_line("ターン%d: 【地域攻略】%s を制圧（進行 %d/%d）" % [turn, String(definition.get("displayName", stage_id)), int(runtime.get("progress", 0)), int(definition.get("clearProgress", 0))])
		prev_stages[stage_id] = {"available": available, "cleared": cleared}
	for event_id in st.get("completedEvents", []):
		if not prev_completed.has(event_id):
			prev_completed[event_id] = true
			var event_name := String(model.get_entity("events", event_id).get("displayName", event_id))
			log_line("ターン%d: イベント完了「%s」（%s）" % [turn, event_name, event_id])

func signature() -> String:
	var model = game.model
	if model == null or model.state.is_empty():
		return game.screen_mode if game != null else ""
	var st: Dictionary = model.state
	var births := 0
	for character_id in st.get("characters", {}):
		births += int(st.characters[character_id].get("totalBirths", 0))
	var battle_sig := ""
	if game.screen_mode == "battle" and not model.active_battle.is_empty():
		battle_sig = "%d/%d" % [int(model.active_battle.get("partyCurrentHp", 0)), int(model.active_battle.get("enemyCurrentHp", 0))]
	return "%s|%d|%d|%d|%d|%s|%s" % [game.screen_mode, int(st.get("turn", 0)), int(st.get("goblinCount", 0)), st.get("characters", {}).size(), births, battle_sig, last_heading]

# ---------------------------------------------------------------- screens
func handle_title() -> void:
	if phase == "to_gallery":
		var gallery_btn := button_contains("回想")
		if gallery_btn != null:
			press(gallery_btn)
			phase = "gallery"
		return
	if not shots.has("title"):
		await shot("title", "01_title.png")
	var start_btn := button_exact("ゲーム開始")
	if start_btn != null:
		press(start_btn)
		log_line("タイトルで「ゲーム開始」を押して新規プレイ開始")

func handle_event() -> void:
	var reader = find_reader()
	if reader == null:
		return
	var heading_label: Label = reader.get("heading")
	var heading := heading_label.text if heading_label != null else ""
	if heading != last_heading:
		last_heading = heading
		if heading.contains("01 /") or heading.contains(" 01 /"):
			# First node of a new event: complete the typewriter, then capture.
			reader._forward()
			await wait_s(0.55)
			if phase == "play":
				if expect_event == "birth" and not shots.has("birth"):
					await shot("birth", "07_birth_event.png")
				elif expect_event == "pregnancy" and not shots.has("birth"):
					await shot("birth", "07_birth_event.png")
				elif expect_event == "capture" and not shots.has("capture"):
					await shot("capture", "04_capture_event.png")
				elif not shots.has("adv"):
					await shot("adv", "06_event_adv.png")
			return
	reader._forward()

func handle_battle() -> void:
	if game.battle_busy:
		return
	var model = game.model
	if model.active_battle.is_empty():
		return
	if not shots.has("battle"):
		await wait_s(0.4)
		await shot("battle", "03_battle.png")
	var battle_id := String(model.active_battle.get("id", ""))
	var key := battle_id + "@" + str(int(model.active_battle.get("enemyCurrentHp", 0)))
	if battle_plan_key != key and battle_plan.is_empty():
		var v4 = V4_TEST.new()
		battle_plan = v4.plan(model)
		battle_plan_key = key
	var action := "attack"
	if not battle_plan.is_empty():
		action = String(battle_plan.pop_front())
	var buttons: Dictionary = game.battle_widgets.get("actionButtons", {})
	var btn: Button = buttons.get(action, null)
	if btn == null:
		btn = buttons.get("attack", null)
	if btn != null and not btn.disabled:
		press(btn)

func handle_result() -> void:
	if expect_event == "birth":
		expect_event = ""
	if tree_has_label("出産で勢力増加") and not shots.has("birth_result"):
		await shot("birth_result", "07b_birth_result.png")
	var btn := footer_button()
	if btn != null:
		if btn.text == "出産イベントへ":
			expect_event = "birth"
		press(btn)
		return
	for candidate in ["出産イベントへ", "次のターンへ", "確認", "巣穴へ戻る"]:
		var found := button_exact(candidate)
		if found != null:
			if candidate == "出産イベントへ":
				expect_event = "birth"
			press(found)
			return

func handle_base() -> void:
	var model = game.model
	if not model.pending_hara_max_events().is_empty():
		var btn := button_exact("出産イベントを開始")
		if btn != null:
			expect_event = "birth"
			press(btn)
			return
	# Screenshot detours (free navigation, no turn cost).
	if not shots.has("map_early"):
		var explore_btn := button_meta("visual_action", "探索に出る")
		if explore_btn != null:
			press(explore_btn)
			return
	if not shots.has("nest") and model.state.get("characters", {}).size() >= 3:
		var rooms_btn := button_meta("visual_action", "Character Event")
		if rooms_btn != null:
			rooms_purpose = "shot05"
			press(rooms_btn)
			return
	if shots.has("birth") and not shots.has("nest_after") :
		var total_births := 0
		for character_id in model.state.get("characters", {}):
			total_births += int(model.state.characters[character_id].get("totalBirths", 0))
		if total_births >= 1:
			var rooms_btn2 := button_meta("visual_action", "Character Event")
			if rooms_btn2 != null:
				rooms_purpose = "shot08"
				press(rooms_btn2)
				return
	if not shots.has("map_castle") and pre_castle_state():
		var explore_btn2 := button_meta("visual_action", "探索に出る")
		if explore_btn2 != null:
			press(explore_btn2)
			return
		# The explore card is disabled once this turn's explorations are used
		# up; opening the map is free navigation, so use the same handler the
		# card calls and record it.
		note("王城攻略前マップ撮影のため _show_map() で地図を開いた（探索カードは行動回数切れで無効だった）")
		game._show_map()
		return
	var objective_btn := button_contains("目的へ進む")
	if objective_btn != null:
		press(objective_btn)

func handle_rooms() -> void:
	# Character detail screen: action buttons carry "絶望値 ..." tooltips.
	var ze_buttons: Array = []
	for btn in all_buttons():
		if btn.tooltip_text.begins_with("絶望値 "):
			ze_buttons.append(btn)
	if not ze_buttons.is_empty():
		var objective: Dictionary = game.model.progression_objective()
		var index := 2
		if String(objective.get("action", "")) == "room":
			index = int({"action_a": 0, "action_b": 1, "action_c": 2}.get(String(objective.get("characterActionId", "action_c")), 2))
		index = mini(index, ze_buttons.size() - 1)
		expect_event = "room"
		press(ze_buttons[index])
		return
	# Cell selection screen.
	if rooms_purpose == "shot05" and not shots.has("nest"):
		await wait_s(0.5)
		await shot("nest", "05_nest_cells.png")
	elif rooms_purpose == "shot08" and not shots.has("nest_after"):
		await wait_s(0.5)
		await shot("nest_after", "08_nest_after_birth.png")
	rooms_purpose = ""
	var back := button_exact("巣穴へ戻る")
	if back != null:
		press(back)
		return
	var to_selection := button_exact("キャラクター選択へ戻る")
	if to_selection != null:
		press(to_selection)

func pre_castle_state() -> bool:
	# Everyone but the final character is captured and the castle stage is
	# available: the moment just before the final assault. (The map's own
	# "target" pointer tracks stage progress, not roster completion, so it
	# never lands on the castle during a normal guide-driven run.)
	var model = game.model
	var roster: Array = model.content.get("settings", {}).get("campaign", {}).get("roster", [])
	if roster.is_empty():
		return false
	var final_char := String(roster[roster.size() - 1].get("characterId", ""))
	var chars: Dictionary = model.state.get("characters", {})
	var final_id: String = game._map_final_stage_id()
	return not final_id.is_empty() and model.stage_is_available(final_id) and chars.size() >= roster.size() - 1 and not chars.has(final_char)

func handle_map() -> void:
	var target_id: String = game._map_target_stage_id()
	if not shots.has("map_early"):
		await wait_s(0.5)
		await shot("map_early", "02_map_early.png")
	elif not shots.has("map_castle") and pre_castle_state():
		await wait_s(0.5)
		await shot("map_castle", "09_map_before_castle.png")
	var stage: Dictionary = game.model.get_entity("stages", target_id)
	var display_name := String(stage.get("displayName", ""))
	var btn := button_begins(display_name)
	if btn != null:
		press(btn)
	else:
		note("マップで標的「%s」のボタンが見つからず _show_stage で遷移" % display_name)
		game._show_stage(target_id)

func handle_stage() -> void:
	var guidance: Dictionary = game.model.stage_guidance(game.current_stage_id)
	var command := String(guidance.get("command", "search"))
	var label := String({"advance": "さらに進む", "search": "ここを探索する", "backtrack": "一つ前へ"}.get(command, "ここを探索する"))
	var btn := button_exact(label)
	if btn != null and not btn.disabled:
		press(btn)
		return
	var battle_btn := button_exact("一般兵と戦う")
	if battle_btn != null and not battle_btn.disabled:
		press(battle_btn)
		return
	var sleep_btn := button_exact("ターン終了")
	if sleep_btn != null and not sleep_btn.disabled:
		press(sleep_btn)

func handle_ending() -> void:
	if not shots.has("ending"):
		await wait_s(0.6)
		await shot("ending", "10_ending.png")
	var st: Dictionary = game.model.state
	ending_summary = {
		"endingType": String(st.get("endingType", "")),
		"turn": int(st.get("turn", 0)),
		"characters": st.get("characters", {}).size(),
		"goblinCount": int(st.get("goblinCount", 0)),
		"totalChildrenBorn": int(st.get("totalChildrenBorn", 0)),
	}
	log_line("【エンディング到達】type=%s / ターン%d / 捕獲%d人 / 子ゴブリン累計%d体 / 最終勢力%d体" % [ending_summary.endingType, ending_summary.turn, ending_summary.characters, ending_summary.totalChildrenBorn, ending_summary.goblinCount])
	phase = "to_gallery"
	var btn := button_exact("タイトルへ")
	if btn != null:
		press(btn)

func handle_gallery() -> void:
	if phase == "gallery":
		await wait_s(0.5)
		if not shots.has("gallery"):
			await shot("gallery", "11_gallery.png")
		var replay_btn := button_exact("回想する")
		if replay_btn != null:
			press(replay_btn)
			phase = "replay"
			return
		done = true
		return
	if phase == "replay":
		# Replay finished and we are back on the gallery screen.
		done = true

func handle_game_over() -> void:
	if not shots.has("game_over"):
		await shot("game_over", "99_game_over.png")
	log_line("【ゲームオーバー】ターン%d で敗北エンド/ゲームオーバー画面に到達" % int(game.model.state.get("turn", 0)))
	ending_summary = {"endingType": String(game.model.state.get("endingType", "game_over")), "turn": int(game.model.state.get("turn", 0)), "characters": game.model.state.get("characters", {}).size(), "goblinCount": int(game.model.state.get("goblinCount", 0)), "totalChildrenBorn": int(game.model.state.get("totalChildrenBorn", 0))}
	done = true

func fallback() -> void:
	note("停滞を検出（screen=%s, step=%d）: フォールバック操作を試行" % [game.screen_mode, step_count])
	match game.screen_mode:
		"result":
			var btn := footer_button()
			if btn != null:
				press(btn)
		"rooms":
			var back := button_exact("巣穴へ戻る")
			if back != null:
				press(back)
			else:
				var sel := button_exact("キャラクター選択へ戻る")
				if sel != null:
					press(sel)
		"stage":
			var leave := button_exact("ステージを去る")
			if leave != null:
				press(leave)
		"base":
			var sleep_btn := button_meta("visual_action", "ターン終了")
			if sleep_btn != null:
				press(sleep_btn)
		"map":
			game._show_base()
		"battle":
			battle_plan.clear()
			battle_plan_key = ""

func _run() -> void:
	out_dir = ProjectSettings.globalize_path("res://docs/verification/playthrough-2026-12-30")
	DirAccess.make_dir_recursive_absolute(out_dir)
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	await wait_s(1.0)
	start_msec = Time.get_ticks_msec()
	log_line("通しプレイ開始（UI駆動ドライバ / 目的ガイド追随）")
	while not done and step_count < MAX_STEPS:
		step_count += 1
		await wait_s(0.22)
		if game == null or not is_instance_valid(game):
			break
		diff_state()
		var sig := signature()
		if sig == last_sig:
			stuck += 1
		else:
			stuck = 0
			last_sig = sig
		if stuck > 55:
			fallback()
			stuck = 0
			continue
		if game.screen_mode != prev_screen:
			prev_screen = game.screen_mode
			if prev_screen != "event":
				last_heading = ""
		match game.screen_mode:
			"title":
				handle_title()
			"event":
				await handle_event()
			"battle":
				await handle_battle()
			"result":
				await handle_result()
			"base":
				handle_base()
			"rooms":
				await handle_rooms()
			"map":
				await handle_map()
			"stage":
				handle_stage()
			"ending":
				await handle_ending()
			"gallery":
				await handle_gallery()
			"game_over":
				await handle_game_over()
			_:
				pass
		if phase == "finish":
			done = true
	if ending_summary.is_empty() and game != null and is_instance_valid(game):
		var st: Dictionary = game.model.state
		ending_summary = {"endingType": String(st.get("endingType", "")), "turn": int(st.get("turn", 0)), "characters": st.get("characters", {}).size(), "goblinCount": int(st.get("goblinCount", 0)), "totalChildrenBorn": int(st.get("totalChildrenBorn", 0)), "incomplete": true}
	var total_births := 0
	if game != null and is_instance_valid(game):
		for character_id in game.model.state.get("characters", {}):
			total_births += int(game.model.state.characters[character_id].get("totalBirths", 0))
	var result := {
		"summary": ending_summary,
		"totalBirths": total_births,
		"steps": step_count,
		"elapsedSec": (Time.get_ticks_msec() - start_msec) / 1000.0,
		"shots": shots,
		"timeline": timeline,
		"notes": notes,
	}
	var file := FileAccess.open(out_dir.path_join("result.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify(result, "  "))
	print("PLAYTHROUGH_DRIVER_DONE steps=", step_count, " summary=", JSON.stringify(ending_summary))
	quit(0)
