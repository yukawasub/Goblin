extends Control

const GAME_UI = preload("res://scripts/ui/game_theme.gd")
const MAP_ROUTES = preload("res://scripts/ui/map_routes.gd")
const EVENT_READER = preload("res://scripts/ui/event_reader.gd")
const GOBLIN_SQUAD = preload("res://scripts/ui/goblin_squad.gd")

const CUTIN_SCENE := preload("res://scenes/effects/cut_in_player.tscn")
const EFFECT_SCENE := preload("res://scenes/effects/battle_effect_player.tscn")
const DATA_STORE_SCRIPT := preload("res://scripts/data_store.gd")
const GAME_MODEL_SCRIPT := preload("res://scripts/game_model.gd")

var store = DATA_STORE_SCRIPT.new()
var model = GAME_MODEL_SCRIPT.new()
var cutin_player: CanvasLayer
var effect_player: CanvasLayer
var music_director: CanvasLayer
var sound_director: Node

var main_vbox: VBoxContainer
var shell_background: TextureRect
var top_panel: PanelContainer
var content_panel: PanelContainer
var footer_panel: PanelContainer
var footer_navigation: Control
var content_root: Control
var stats_label: Label
var stat_value_labels: Dictionary = {}
var message_label: Label
var battle_widgets: Dictionary = {}
var current_stage_id := ""
var current_stage_progress_view := 0
var pending_battle_character_condition: Dictionary = {}
var reader_preferences: Dictionary = {"auto": false, "fontSize": 22}
var event_history: Array = []
var gallery_filter := ""
var selected_cell_character_id := ""
var cell_frames: Dictionary = {}
var cell_status_nodes: Dictionary = {}
var screen_mode := "title"
var battle_busy := false


const COLORS := {
	"background": Color("050806"),
	"panel": Color("0b110de8"),
	"panel_alt": Color("151d14ef"),
	"line": Color("53613a"),
	"text": Color("f1ead8"),
	"muted": Color("b2aa91"),
	"accent": Color("a7ce45"),
	"cyan": Color("d2a94e"),
	"danger": Color("de6655"),
	"parchment": Color("ead9a8f5"),
	"parchment_light": Color("f4e8c5f8"),
	"ink": Color("352a1c"),
	"wood": Color("705337"),
	"green": Color("57943d"),
	"green_hover": Color("70ad4e"),
	"green_pressed": Color("3c6f2d"),
	"green_dark": Color("315d2a"),
}


func _ready() -> void:
	_build_shell()
	if not store.load_from_path():
		_show_fatal_error("Configの読み込みに失敗しました\n%s" % "\n".join(store.errors))
		return
	shell_background.texture = store.load_texture(String(store.data.get("settings", {}).get("hideoutBackgroundImageId", "")))
	model.reset(store.data)
	model.load_gallery_unlocks()
	cutin_player = CUTIN_SCENE.instantiate() as CanvasLayer
	effect_player = EFFECT_SCENE.instantiate() as CanvasLayer
	add_child(effect_player)
	add_child(cutin_player)
	sound_director = preload("res://scripts/sound_director.gd").new()
	add_child(sound_director)
	sound_director.setup(float(store.data.settings.get("audio", {}).get("seVolume", 0.55)))
	music_director = preload("res://scripts/music_director.gd").new()
	add_child(music_director)
	music_director.setup(self)
	_update_stats()
	var args := OS.get_cmdline_user_args()
	var test_suite: Node
	if Array(args).any(func(arg): return String(arg).contains("test")):
		test_suite = load("res://scripts/regression_harness.gd").new(self)
		add_child(test_suite)
	if "--self-test" in args:
		test_suite.call_deferred("_run_self_test")
	elif "--smoke-test" in args:
		test_suite.call_deferred("_run_smoke_test")
	elif "--ui-test" in args:
		test_suite.call_deferred("_run_ui_input_test")
	elif "--visual-test-standard" in args:
		test_suite.call_deferred("_run_visual_mvp_test", "standard")
	elif "--visual-test-all-hara-max" in args:
		test_suite.call_deferred("_run_visual_mvp_test", "all_hara_max")
	elif "--full-progression-test" in args:
		test_suite.call_deferred("_run_full_progression_test")
	elif "--visual-full-progression-test" in args:
		test_suite.call_deferred("_run_visual_full_progression_test")
	else:
		_show_title()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("quick_save"):
		_quick_save()
	elif event.is_action_pressed("quick_load"):
		_quick_load()


func _build_shell() -> void:
	shell_background = TextureRect.new()
	shell_background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shell_background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	shell_background.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	shell_background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shell_background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shell_background)

	var background := ColorRect.new()
	background.color = Color(0.015, 0.025, 0.018, 0.66)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_bottom", 12)
	add_child(margin)

	main_vbox = VBoxContainer.new()
	main_vbox.add_theme_constant_override("separation", 9)
	margin.add_child(main_vbox)

	top_panel = PanelContainer.new()
	top_panel.custom_minimum_size.y = 62
	top_panel.add_theme_stylebox_override("panel", GAME_UI.topbar_style())
	main_vbox.add_child(top_panel)
	var top_margin := MarginContainer.new()
	top_margin.add_theme_constant_override("margin_left", 12)
	top_margin.add_theme_constant_override("margin_right", 12)
	top_margin.add_theme_constant_override("margin_top", 8)
	top_margin.add_theme_constant_override("margin_bottom", 8)
	top_panel.add_child(top_margin)
	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 10)
	top_margin.add_child(top_row)
	var title_box := VBoxContainer.new()
	title_box.custom_minimum_size.x = 205
	title_box.alignment = BoxContainer.ALIGNMENT_CENTER
	top_row.add_child(title_box)
	var eyebrow := _label("巣穴の記録", 11, COLORS.accent)
	title_box.add_child(eyebrow)
	var title := _label("GOBLIN DOMINION", 22, COLORS.text)
	title_box.add_child(title)
	for stat_definition in [
		{"key": "turn", "icon": "T", "caption": "ターン"},
		{"key": "food", "icon": "F", "caption": "食料"},
		{"key": "goblins", "icon": "G", "caption": "ゴブリン"},
		{"key": "abilities", "icon": "A", "caption": "特殊能力"},
	]:
		top_row.add_child(_stat_card(String(stat_definition.key), String(stat_definition.icon), String(stat_definition.caption)))
	stats_label = _label("", 1, Color.TRANSPARENT)
	stats_label.visible = false
	top_row.add_child(stats_label)

	content_panel = PanelContainer.new()
	content_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content_panel.add_theme_stylebox_override("panel", GAME_UI.panel_texture(Color(0.34, 0.33, 0.30, 1.0)))
	main_vbox.add_child(content_panel)

	footer_panel = PanelContainer.new()
	footer_panel.custom_minimum_size.y = 30
	footer_panel.add_theme_stylebox_override("panel", GAME_UI.topbar_style())
	main_vbox.add_child(footer_panel)
	message_label = _label("起動中…", 13, COLORS.muted)
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	footer_panel.add_child(message_label)


func _stat_card(stat_key: String, icon_text: String, caption: String) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(150, 42)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# The topbar texture carries ruler ticks along its top edge; using it
	# for the small stat cards struck those ticks through the captions.
	# Stat cards use the plain dark-stone plate instead.
	var card_style := GAME_UI.plate_style("stone_dark")
	card_style.content_margin_left = 12
	card_style.content_margin_right = 12
	card_style.content_margin_top = 5
	card_style.content_margin_bottom = 5
	panel.add_theme_stylebox_override("panel", card_style)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	panel.add_child(row)
	var icon_panel := PanelContainer.new()
	icon_panel.custom_minimum_size = Vector2(40, 40)
	icon_panel.add_theme_stylebox_override("panel", GAME_UI.flat(Color("151912"), COLORS.wood))
	row.add_child(icon_panel)
	var icon := GAME_UI.art(GAME_UI.ICONS.texture(stat_key))
	icon.custom_minimum_size = Vector2(28, 28)
	icon_panel.add_child(icon)
	var copy := VBoxContainer.new()
	copy.alignment = BoxContainer.ALIGNMENT_CENTER
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(copy)
	var caption_label := _label(caption, 12, COLORS.muted)
	copy.add_child(caption_label)
	var value_label := _label("--", 19, COLORS.parchment_light)
	value_label.add_theme_font_size_override("font_size", 19)
	copy.add_child(value_label)
	stat_value_labels[stat_key] = value_label
	return panel


func _clear_content(immersive := false) -> VBoxContainer:
	_hide_base_footer_navigation()
	top_panel.visible = not immersive
	footer_panel.visible = not immersive
	if content_root and is_instance_valid(content_root):
		content_root.get_parent().remove_child(content_root)
		content_root.queue_free()
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if immersive:
		var frame := StyleBoxEmpty.new()
		content_panel.add_theme_stylebox_override("panel", frame)
		content_panel.add_child(box)
		content_root = box
	else:
		content_panel.add_theme_stylebox_override("panel", GAME_UI.panel_texture(Color(0.34, 0.33, 0.30, 1.0)))
		var scroll := ScrollContainer.new()
		scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.follow_focus = true
		content_panel.add_child(scroll)
		var margin := MarginContainer.new()
		margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_set_margins(margin, 4, 4)
		scroll.add_child(margin)
		margin.add_child(box)
		content_root = scroll
	return box


func _show_title() -> void:
	screen_mode = "title"
	var box := _clear_content(true)
	var scene := Control.new()
	scene.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(scene)
	var background := GAME_UI.art(GAME_UI.key_visual(), true)
	_anchor_control(background, 0, 0, 1, 1)
	scene.add_child(background)
	var shade := ColorRect.new()
	shade.color = Color("10160b8f")
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_anchor_control(shade, 0, 0, 1, 1)
	scene.add_child(shade)
	var title_panel := PanelContainer.new()
	_anchor_control(title_panel, 0.05, 0.16, 0.53, 0.87)
	title_panel.add_theme_stylebox_override("panel", GAME_UI.title_panel_refstyle())
	scene.add_child(title_panel)
	var menu := VBoxContainer.new()
	menu.add_theme_constant_override("separation", 16)
	title_panel.add_child(menu)
	menu.add_child(_label("G O B L I N   D O M I N I O N", 15, Color("a89e88")))
	var title := _label(String(store.data.settings.get("presentation", {}).get("title", store.data.settings.get("gameTitle", "Goblin Dominion"))), 38, Color("ece5d3"))
	title.add_theme_font_override("font", GAME_UI.FONT_BOLD)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	menu.add_child(title)
	var subtitle := _label(String(store.data.settings.get("presentation", {}).get("subtitle", "最弱の群れから、城を陥とす勢力へ。")), 18, Color("ddd5c2"))
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	menu.add_child(subtitle)
	menu.add_spacer(false)
	var start_button := _button("ゲーム開始", _start_tutorial, true)
	GAME_UI.restyle_button_as_plate(start_button, "red")
	menu.add_child(start_button)
	var continue_button := _button("セーブデータから再開", _load_game)
	GAME_UI.restyle_button_as_plate(continue_button, "stone_dark")
	continue_button.disabled = not _any_save_slot_exists()
	menu.add_child(continue_button)
	var gallery_button := _button(_menu_label("gallery", "イベントCG回想"), _show_event_gallery)
	GAME_UI.restyle_button_as_plate(gallery_button, "stone_dark")
	menu.add_child(gallery_button)
	var endings_plate := _label("到達エンディング  %d / 5" % model.state.get("endingsUnlocked", []).size(), 14, Color("a89e88"))
	endings_plate.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu.add_child(endings_plate)
	var version_label := _label("Ver. %s" % String(store.data.get("meta", {}).get("contentVersion", "")), 12, Color("7e7668"))
	version_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu.add_child(version_label)
	var footnote := _label("探索  ─  イベント  ─  勢力強化  ─  城の攻略", 16, COLORS.parchment_light)
	_anchor_control(footnote, 0.59, 0.87, 0.98, 0.97)
	footnote.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	scene.add_child(footnote)


func _show_event_gallery() -> void:
	screen_mode = "gallery"
	model.load_gallery_unlocks()
	var box := _clear_content()
	message_label.text = "一度見たイベントを回想できます"
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 18)
	box.add_child(header)
	var heading_box := VBoxContainer.new()
	heading_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(heading_box)
	heading_box.add_child(_label("イベントCG回想", 34, COLORS.accent))
	var note := _label("一度見たイベントは全て回想できます。未発生のイベントは伏せて表示されます。回想ではゲーム進行・状態値・ターンを変更しません。", 15, COLORS.muted)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	heading_box.add_child(note)
	var all_entries := model.gallery_entries("")
	var seen_count := 0
	for entry in all_entries:
		if bool(entry.get("seen", false)):
			seen_count += 1
	var count_label := _label("回想可能  %d / %d" % [seen_count, all_entries.size()], 18, COLORS.cyan)
	count_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	header.add_child(count_label)
	var separator := HSeparator.new()
	separator.add_theme_color_override("separator", COLORS.line)
	box.add_child(separator)
	var filters := GridContainer.new()
	filters.columns = 5
	filters.add_theme_constant_override("h_separation", 8)
	filters.add_theme_constant_override("v_separation", 8)
	box.add_child(filters)
	filters.add_child(_gallery_filter_button("全て", ""))
	filters.add_child(_gallery_filter_button("物語", "story"))
	for character in store.data.get("characters", []):
		filters.add_child(_gallery_filter_button(String(character.get("displayName", "")), String(character.get("id", ""))))
	var entries := model.gallery_entries(gallery_filter)
	if entries.is_empty():
		var empty_panel := PanelContainer.new()
		empty_panel.custom_minimum_size.y = 300
		empty_panel.add_theme_stylebox_override("panel", _style(COLORS.panel_alt, 10, COLORS.line))
		box.add_child(empty_panel)
		var empty_label := _label("この分類のイベントはまだありません。", 20, COLORS.muted)
		empty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		empty_panel.add_child(empty_label)
	else:
		var grid := GridContainer.new()
		grid.columns = 3
		grid.add_theme_constant_override("h_separation", 14)
		grid.add_theme_constant_override("v_separation", 14)
		box.add_child(grid)
		for entry in entries:
			grid.add_child(_event_gallery_entry_card(entry))
	_dock_continue("タイトルへ戻る", _confirm_return_to_title)


func _gallery_filter_button(label_text: String, filter_value: String) -> Button:
	var action := func():
		gallery_filter = filter_value
		_show_event_gallery()
	return _button(label_text, action, gallery_filter == filter_value)


func _event_gallery_entry_card(entry: Dictionary) -> PanelContainer:
	var event_data: Dictionary = entry.get("event", {})
	if bool(entry.get("seen", false)):
		return _event_gallery_card(event_data)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(285, 420)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", _style(Color("0c0f0acc"), 10, COLORS.line))
	var margin := MarginContainer.new()
	_set_margins(margin, 12, 12)
	panel.add_child(margin)
	var card := VBoxContainer.new()
	card.add_theme_constant_override("separation", 9)
	margin.add_child(card)
	var placeholder := _label("？？？", 64, COLORS.muted)
	placeholder.custom_minimum_size.y = 280
	placeholder.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	placeholder.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	card.add_child(placeholder)
	var character := model.get_entity("characters", String(event_data.get("characterId", "")))
	card.add_child(_label(String(character.get("displayName", "物語")), 14, COLORS.muted))
	var event_name := _label("未発生のイベント", 18, COLORS.muted)
	event_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	event_name.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.add_child(event_name)
	var locked := _button("未解放", Callable(), false)
	locked.disabled = true
	card.add_child(locked)
	return panel


func _event_gallery_card(event_data: Dictionary) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(285, 420)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", GAME_UI.card_style())
	var margin := MarginContainer.new()
	_set_margins(margin, 12, 12)
	panel.add_child(margin)
	var card := VBoxContainer.new()
	card.add_theme_constant_override("separation", 9)
	margin.add_child(card)
	var preview := TextureRect.new()
	preview.custom_minimum_size.y = 280
	preview.texture = store.load_texture(_event_gallery_preview_image_id(event_data))
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	card.add_child(preview)
	var character := model.get_entity("characters", String(event_data.get("characterId", "")))
	card.add_child(_label(String(character.get("displayName", event_data.get("characterId", ""))), 14, COLORS.cyan))
	var event_name := _label(String(event_data.get("displayName", event_data.get("id", ""))), 18, COLORS.text)
	event_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	event_name.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.add_child(event_name)
	var event_id := String(event_data.get("id", ""))
	card.add_child(_button("回想する", func(): _show_event(event_id, _show_event_gallery, true), true))
	return panel


func _event_gallery_preview_image_id(event_data: Dictionary) -> String:
	for node in event_data.get("nodes", []):
		var image_id := String(node.get("eventCgId", ""))
		if not image_id.is_empty():
			return image_id
	var character: Dictionary = model.get_entity("characters", String(event_data.get("characterId", "")))
	if not character.is_empty():
		var captured_id := store.character_asset_id(character, "capturedImageId", "")
		var cutout_id := store.cutout_asset_id(captured_id)
		return cutout_id if not cutout_id.is_empty() else captured_id
	return ""


func _start_tutorial() -> void:
	model.reset(store.data)
	model.load_gallery_unlocks()
	_show_event("event_intro", func(): _show_battle("battle_tutorial_swordswoman"))


func _show_event(event_id: String, on_complete: Callable = Callable(), replay := false) -> void:
	event_history.clear()
	var event_data = model.get_entity("events", event_id)
	if event_data.is_empty():
		message_label.text = "イベントが見つかりません: %s" % event_id
		if on_complete.is_valid(): on_complete.call()
		return
	if not replay:
		model.record_event_seen(event_id)
		model.unlock_character_event_gallery(event_id)
	_show_event_node(event_data, 0, on_complete, replay)


func _show_event_node(event_data: Dictionary, node_index: int, on_complete: Callable, replay := false) -> void:
	var nodes: Array = event_data.get("nodes", [])
	if node_index >= nodes.size():
		if not replay: model.complete_event(String(event_data.id))
		if on_complete.is_valid(): on_complete.call()
		return
	screen_mode = "event"
	var node: Dictionary = nodes[node_index]
	event_history.append({"speaker": node.get("speaker", ""), "text": node.get("text", "")})
	if event_history.size() > 200: event_history.pop_front()
	var box := _clear_content(true)
	var reader := EVENT_READER.new()
	box.add_child(reader)
	reader.setup(store, event_data, node_index, event_history, reader_preferences)
	reader.advance_requested.connect(func():
		sound_director.play("page")
		var next_index := node_index + 1
		var next_id := String(node.get("nextNodeId", ""))
		if not next_id.is_empty():
			for index in range(nodes.size()):
				if String(nodes[index].get("id", "")) == next_id:
					next_index = index
					break
		_show_event_node(event_data, next_index, on_complete, replay)
	)
	reader.skip_requested.connect(func(): _show_event_node(event_data, nodes.size(), on_complete, replay))


func _show_battle(battle_id: String) -> void:
	var started = model.start_battle(battle_id)
	if not started.get("ok", false):
		_show_fatal_error(String(started.get("error", "戦闘を開始できません")))
		return
	screen_mode = "battle"
	battle_busy = false
	var battle: Dictionary = model.active_battle.definition
	var enemy: Dictionary = model.get_entity("characters", String(battle.enemyCharacterId))
	var box := _clear_content(true)
	var stage := Control.new()
	stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.clip_contents = true
	box.add_child(stage)
	var background_id := String(battle.get("backgroundImageId", ""))
	if background_id.is_empty(): background_id = _stage_background_image_id(current_stage_id)
	if background_id.is_empty(): background_id = String(store.data.settings.get("hideoutBackgroundImageId", ""))
	var background := GAME_UI.art(store.load_texture(background_id), true)
	_anchor_control(background, 0, 0, 1, 1)
	background.modulate = Color(0.56, 0.59, 0.51)
	stage.add_child(background)
	var enemy_card := Control.new()
	_anchor_control(enemy_card, 0.35, 0.015, 1.0, 0.80)
	stage.add_child(enemy_card)
	var enemy_image := GAME_UI.art(_portrait_texture(store.character_asset_id(enemy, "battleImageId")))
	_anchor_control(enemy_image, 0, 0, 1, 1)
	enemy_card.add_child(enemy_image)
	var title := _label("◆  %s" % battle.get("displayName", "戦闘"), 18, COLORS.text)
	if battle.has("recommendedGoblins"):
		title.text += "  /  推奨兵力 %d体" % int(battle.recommendedGoblins)
	_anchor_control(title, 0.025, 0.025, 0.48, 0.08)
	stage.add_child(title)
	var player_card := PanelContainer.new()
	_anchor_control(player_card, 0.025, 0.49, 0.35, 0.74)
	player_card.add_theme_stylebox_override("panel", GAME_UI.panel(Color("10190de8")))
	stage.add_child(player_card)
	var player_status_box := VBoxContainer.new()
	player_status_box.add_theme_constant_override("separation", 8)
	player_card.add_child(player_status_box)
	player_status_box.add_child(_label("あなたのゴブリン部隊", 20, COLORS.parchment_light))
	var player_hp := _label("HP", 18, COLORS.text)
	player_status_box.add_child(player_hp)
	var player_bar := _health_bar(COLORS.accent)
	player_status_box.add_child(player_bar)
	var strategy_hint := _label("兵力が攻撃力になる。強攻撃には守りを。", 13, COLORS.muted)
	strategy_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	player_status_box.add_child(strategy_hint)
	var squad := GOBLIN_SQUAD.new()
	_anchor_control(squad, 0.025, 0.28, 0.35, 0.49)
	stage.add_child(squad)
	squad.sprite = _portrait_texture(String(store.data.settings.battle.get("goblinImageId", "goblin_warrior")))
	var enemy_status := PanelContainer.new()
	_anchor_control(enemy_status, 0.025, 0.10, 0.32, 0.28)
	enemy_status.add_theme_stylebox_override("panel", GAME_UI.panel(Color("191911de")))
	stage.add_child(enemy_status)
	var enemy_status_box := VBoxContainer.new()
	enemy_status_box.add_theme_constant_override("separation", 6)
	enemy_status.add_child(enemy_status_box)
	enemy_status_box.add_child(_label(String(enemy.get("displayName", "相手")), 23, COLORS.parchment_light))
	var enemy_hp := _label("HP", 16, COLORS.text)
	enemy_status_box.add_child(enemy_hp)
	var enemy_bar := _health_bar(Color("cc8463"))
	enemy_status_box.add_child(enemy_bar)
	var intent_panel := PanelContainer.new()
	_anchor_control(intent_panel, 0.37, 0.675, 0.975, 0.745)
	intent_panel.add_theme_stylebox_override("panel", GAME_UI.panel(Color("10190de8")))
	stage.add_child(intent_panel)
	var intent := _label("", 15, COLORS.parchment_light)
	intent_panel.add_child(intent)
	var action_panel := PanelContainer.new()
	_anchor_control(action_panel, 0.025, 0.76, 0.975, 0.975)
	action_panel.add_theme_stylebox_override("panel", GAME_UI.panel(Color("0b140ff5")))
	stage.add_child(action_panel)
	var action_row := HBoxContainer.new()
	action_row.add_theme_constant_override("separation", 14)
	action_panel.add_child(action_row)
	var battle_dialogue := _label("① 相手の構えを読む\n② 行動後の兵力を比べる\n③ 部隊へ指示を出す", 15, COLORS.text)
	battle_dialogue.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	battle_dialogue.custom_minimum_size.x = 230
	battle_dialogue.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	battle_dialogue.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	action_row.add_child(battle_dialogue)
	var buttons: Dictionary = {}
	var forecasts: Dictionary = {}
	for definition in [["attack", "勢力攻撃"], ["guard", "守りながら攻撃"], ["focus", "集中"]]:
		var column := VBoxContainer.new()
		column.custom_minimum_size.x = 205
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		action_row.add_child(column)
		var forecast := _label("", 14, COLORS.muted)
		forecast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(forecast)
		var action_id := String(definition[0])
		var button := _button(String(definition[1]), func(id = action_id): _battle_attack(id), action_id == "attack")
		button.size_flags_vertical = Control.SIZE_EXPAND_FILL
		column.add_child(button)
		buttons[action_id] = button
		forecasts[action_id] = forecast
	battle_widgets = {"squad": squad, "intent": intent, "playerCard": player_card, "enemyCard": enemy_card, "playerHp": player_hp, "enemyHp": enemy_hp, "playerBar": player_bar, "enemyBar": enemy_bar, "enemyImage": enemy_image, "battleDialogue": battle_dialogue, "attackButton": buttons.attack, "actionButtons": buttons, "forecasts": forecasts}
	_update_battle_widgets()


func _battle_card(title_text: String, caption: String, texture: Texture2D, accent: Color) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.name = "BattleCard"
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", _style(COLORS.panel_alt, 12, accent))
	var margin := MarginContainer.new()
	margin.name = "Margin"
	for side in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_%s" % side, 16)
	panel.add_child(margin)
	var box := VBoxContainer.new()
	box.name = "Box"
	box.add_theme_constant_override("separation", 9)
	margin.add_child(box)
	var caption_label := _label(caption, 11, accent)
	box.add_child(caption_label)
	var title := _label(title_text, 22, COLORS.text)
	box.add_child(title)
	var image := TextureRect.new()
	image.custom_minimum_size = Vector2(0, 250)
	image.texture = texture
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	box.add_child(image)
	var hp_label := _label("HP", 15, COLORS.text)
	hp_label.name = "HpLabel"
	box.add_child(hp_label)
	var hp_bar := ProgressBar.new()
	hp_bar.name = "HpBar"
	hp_bar.custom_minimum_size.y = 24
	hp_bar.show_percentage = false
	box.add_child(hp_bar)
	return panel


func _battle_attack(action_id: String = "attack") -> void:
	if battle_busy or screen_mode != "battle": return
	battle_busy = true
	for button in battle_widgets.actionButtons.values(): button.disabled = true
	var enemy_card: Control = battle_widgets.enemyCard
	var effect_id := String(model.active_battle.definition.get("effectId", "battle_effect_basic_hit"))
	var forecast: Dictionary = model.get_battle_forecast(action_id)
	battle_widgets.battleDialogue.text = "部隊の指示：%s" % forecast.get("label", "")
	await battle_widgets.squad.perform(action_id)
	var target: Control = battle_widgets.squad if action_id == "focus" else enemy_card
	var effect_kind := "focus" if action_id == "focus" else ("power" if forecast.get("focusReady", false) else action_id)
	sound_director.play("attack" if effect_kind == "guard" else effect_kind)
	effect_player.play_effect(StringName(effect_id), target.global_position + target.size * 0.5, target, effect_kind, int(forecast.get("enemyDamage", 0)))
	await effect_player.effect_finished
	if int(forecast.get("enemyCounterDamage", 0)) > 0:
		battle_widgets.battleDialogue.text = "相手の反撃！" if action_id == "attack" else "部隊が反撃に備える！"
		var squad: Control = battle_widgets.squad
		sound_director.play("counter" if action_id == "attack" else "block")
		effect_player.play_effect(&"enemy_counter", squad.global_position + squad.size * 0.5, squad, "counter" if action_id == "attack" else "block", int(forecast.enemyCounterDamage))
		await effect_player.effect_finished
	var result: Dictionary = model.player_attack_turn(action_id)
	_update_battle_widgets()
	var battle_message := "与えたダメージ %d ／ 受けたダメージ %d\n有効ゴブリン %d体" % [result.get("enemyDamage", 0), result.get("enemyCounterDamage", 0), model.active_goblin_count(int(model.active_battle.partyCurrentHp))]
	if action_id == "focus": battle_message = "集中した。次の攻撃が強化される。\n受けたダメージ %d" % result.get("enemyCounterDamage", 0)
	message_label.text = battle_message
	battle_widgets.battleDialogue.text = battle_message
	if result.get("triggerCutin", false):
		var enemy: Dictionary = model.get_entity("characters", String(model.active_battle.definition.enemyCharacterId))
		cutin_player.play_cutin(StringName("recruitable_half_hp"), _portrait_texture(store.character_asset_id(enemy, "cutinImageId", "cutin_01")), String(enemy.get("displayName", "")))
		await cutin_player.cutin_finished
	if result.get("ended", false):
		await get_tree().create_timer(0.35).timeout
		_finish_battle(String(result.get("result", "")))
	else:
		battle_busy = false
		_update_battle_widgets()


func _update_battle_widgets() -> void:
	if battle_widgets.is_empty(): return
	var battle: Dictionary = model.active_battle
	var current_hp := int(battle.partyCurrentHp)
	var max_hp := int(battle.partyMaxHp)
	battle_widgets.playerHp.text = "HP  %d / %d\n攻撃力 %d  ・  有効数 %d体" % [current_hp, max_hp, model.party_attack(current_hp), model.active_goblin_count(current_hp)]
	battle_widgets.playerBar.max_value = max_hp
	battle_widgets.playerBar.value = current_hp
	battle_widgets.squad.configure(model.active_goblin_count(current_hp), model.active_goblin_count(max_hp), bool(battle.get("focusReady", false)))
	var intent_forecast: Dictionary = model.get_battle_forecast("attack")
	battle_widgets.intent.text = "第%d手  /  相手の構え：%s" % [int(battle.get("enemyAttackCount", 0)) + 1, String(intent_forecast.get("enemyIntent", "戦闘終了"))]
	battle_widgets.enemyHp.text = "HP  %d / %d" % [battle.enemyCurrentHp, battle.enemyMaxHp]
	battle_widgets.enemyBar.max_value = battle.enemyMaxHp
	battle_widgets.enemyBar.value = battle.enemyCurrentHp
	var enemy: Dictionary = model.get_entity("characters", String(battle.definition.enemyCharacterId))
	var image_id := store.character_asset_id(enemy, "battleImageId")
	var half_hp_image_id := store.character_asset_id(enemy, "damagedBattleImageId", "")
	if float(battle.enemyCurrentHp) / maxf(1.0, float(battle.enemyMaxHp)) < 0.5 and not half_hp_image_id.is_empty(): image_id = half_hp_image_id
	battle_widgets.enemyImage.texture = _portrait_texture(image_id)
	for action_id in battle_widgets.get("actionButtons", {}):
		var forecast: Dictionary = model.get_battle_forecast(action_id)
		var button: Button = battle_widgets.actionButtons[action_id]
		button.disabled = battle_busy or not forecast.get("ok", false) or battle.get("ended", false)
		button.tooltip_text = String(forecast.get("description", ""))
		var forecast_label: Label = battle_widgets.forecasts[action_id]
		forecast_label.text = "与ダメ %d  /  被ダメ %d" % [forecast.get("enemyDamage", 0), forecast.get("enemyCounterDamage", 0)]
		forecast_label.text += "\n兵力 %d体 / 基礎攻撃 %d" % [forecast.get("activeGoblinCount", 0), forecast.get("nextAttack", 0)]
		if forecast.get("willWin", false): forecast_label.text = "与 %d  /  撃破" % forecast.get("enemyDamage", 0)
		elif forecast.get("willLose", false): forecast_label.text += "  危険"
		if action_id == "focus":
			button.disabled = button.disabled or bool(forecast.get("focusReady", false))
			if forecast.get("focusReady", false): forecast_label.text = "集中済み・次の攻撃を強化"
	_update_stats()


func _finish_battle(result: String) -> void:
	sound_director.play("win" if result == "win" else "lose")
	var battle_id := String(model.active_battle.id)
	if battle_id == "battle_tutorial_swordswoman":
		_show_event("event_tutorial_defeat", func(): _show_event("event_village_found", func(): _show_battle("battle_tutorial_village_01")))
	elif battle_id == "battle_tutorial_village_01" and result == "win":
		_show_event("event_village_captured", func():
			var tutorial_result := model.complete_tutorial("village_girl_01")
			_show_tutorial_result(tutorial_result, func():
				_show_event("event_turn_tutorial", func(): _show_base("まずはCharacter Eventを選び、村娘にイベントを起こしてください。"))
			)
		)
	elif result == "lose":
		if model.state.gameOver:
			_show_game_over()
		else:
			var loss_turn: Dictionary = model.end_current_turn("battle_defeat")
			_show_turn_result(loss_turn.turnResult, "敗北。ゴブリン%d体を失い、巣穴へ撤退しました。イベントで部隊を育てて再挑戦できます。" % int(model.active_battle.get("goblinsLost", 0)), func(): _show_base("部隊を立て直しましょう。"))
	else:
		var battle_turn := model.end_turn_after_battle()
		_show_turn_result(battle_turn.turnResult, "バトル勝利。ターン終了。", func(): _show_base("バトル勝利"))


func _show_base(status: String = "巣穴へ戻りました") -> void:
	if not model.pending_discovery_events().is_empty():
		_play_discovery_events(func(): _show_base(status))
		return
	if model.state.gameOver:
		_show_game_over()
		return
	if model.state.ending:
		var ending_id := String(model.state.get("endingEventId", "event_ending"))
		_show_event(ending_id, _show_ending)
		return
	screen_mode = "base"
	var box := _clear_content()
	message_label.text = status
	var story_pending: Array = model.pending_story_events()
	if not story_pending.is_empty():
		_play_story_events(story_pending, func(): _show_base(status))
		return
	var pending: Array = model.pending_hara_max_events()
	if not pending.is_empty():
		box.add_child(_label("新しいイベントが発生しています", 28, COLORS.cyan))
		for request in pending:
			var character: Dictionary = model.get_entity("characters", String(request.get("characterId", "")))
			box.add_child(_label(String(character.get("displayName", "")), 24, COLORS.text))
		box.add_child(_button("出産イベントを開始", func(): _play_hara_max_event_queue(pending, 0, func(): _show_base("イベント完了")), true))
		_update_stats()
		return
	var context: Dictionary = model.state.get("turnContext", {})
	var heading := HBoxContainer.new()
	box.add_child(heading)
	var home := _label("巣穴  /  次の一手", 24, COLORS.parchment_light)
	home.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(home)
	heading.add_child(_label("探索 %d / 2   ・   派遣 %d回" % [int(context.get("explorationCount", 0)), int(model.state.get("dispatchCount", 0))], 15, COLORS.muted))
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 20)
	box.add_child(row)
	var hero := Control.new()
	hero.custom_minimum_size = Vector2(430, 390)
	hero.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(hero)
	var hero_background := GAME_UI.art(store.load_texture(String(store.data.settings.get("hideoutBackgroundImageId", ""))), true)
	_anchor_control(hero_background, 0, 0, 1, 1)
	hero.add_child(hero_background)
	var character_ids: Array = model.state.characters.keys()
	var featured_id := String(character_ids[-1]) if not character_ids.is_empty() else ""
	var featured: Dictionary = model.get_entity("characters", featured_id)
	if not featured.is_empty():
		var portrait := GAME_UI.art(_portrait_texture(store.character_asset_id(featured, "capturedImageId")))
		_anchor_control(portrait, 0.08, 0, 0.98, 1)
		hero.add_child(portrait)
	var caption := PanelContainer.new()
	_anchor_control(caption, 0.035, 0.78, 0.965, 0.975)
	caption.add_theme_stylebox_override("panel", GAME_UI.panel(Color("10160de6")))
	hero.add_child(caption)
	var hero_copy := VBoxContainer.new()
	caption.add_child(hero_copy)
	hero_copy.add_child(_label("出撃部隊 %d体  /  巣穴のキャラクター %d人" % [model.deployed_goblin_count(), character_ids.size()], 13, COLORS.cyan))
	hero_copy.add_child(_label(String(featured.get("displayName", "探索で出会いを探す")), 25, COLORS.text))
	var commands := VBoxContainer.new()
	commands.custom_minimum_size.x = 590
	commands.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	commands.add_theme_constant_override("separation", 12)
	row.add_child(commands)
	var objective: Dictionary = model.progression_objective()
	var goal := PanelContainer.new()
	goal.add_theme_stylebox_override("panel", GAME_UI.panel(Color("29301be8")))
	commands.add_child(goal)
	var goal_copy := VBoxContainer.new()
	goal_copy.add_theme_constant_override("separation", 5)
	goal.add_child(goal_copy)
	goal_copy.add_child(_label("◆  次の目的", 13, COLORS.cyan))
	var goal_title := _label(String(objective.get("title", "城の攻略を目指す")), 20, COLORS.text)
	goal_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	goal_copy.add_child(goal_title)
	var goal_detail := _label(String(objective.get("detail", "")), 14, COLORS.muted)
	goal_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	goal_copy.add_child(goal_detail)
	goal_copy.add_child(_button("目的へ進む  →", func(): _follow_objective(objective), true))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	commands.add_child(grid)
	grid.add_child(_action_card("Character Event", "キャラクターを選び、イベントを進める", "食料 -%d" % store.data.settings.foodCosts.special_interaction, _show_character_event_selection, model.can_take_action("character_event")))
	grid.add_child(_action_card("探索に出る", "地域を選び、進む・探索する", "食料 -%d / 1ターン2回まで" % store.data.settings.foodCosts.explore, _show_map, model.can_take_action("explore")))
	grid.add_child(_action_card("探索依頼", "部下の報告で、新たな出会いと地域へ", "食料 %+d" % (int(store.data.settings.get("dispatchFoodReward", 5)) - int(store.data.settings.foodCosts.dispatch)), _do_dispatch, model.can_take_action("dispatch")))
	grid.add_child(_action_card("ターン終了", "行動を確定して、結果を確認する", "次のターンへ", _do_sleep))
	_show_base_footer_navigation()
	_update_stats()


func _action_card(title_text: String, description: String, cost: String, action: Callable, enabled := true) -> PanelContainer:
	var key := String({"Character Event": "characterEvent", "探索に出る": "explore", "探索依頼": "dispatch", "ターン終了": "endTurn"}.get(title_text, ""))
	var default_title := "キャラクターイベント" if title_text == "Character Event" else title_text
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", GAME_UI.card_style())
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 5)
	panel.add_child(column)
	var button := _button(_menu_label(key, default_title) + "  →", action)
	button.set_meta("visual_action", title_text)
	button.disabled = not enabled
	button.tooltip_text = description
	column.add_child(button)
	var detail := _label(cost, 14, COLORS.muted)
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(detail)
	return panel


func _action_badge(title_text: String) -> String:
	match title_text:
		"Character Event": return "EVENT"
		"探索に出る": return "MAP"
		"探索依頼": return "SCOUT"
		"ターン終了": return "END"
	return "GO"


func _base_nav_button(prefix: String, caption: String, action: Callable) -> Button:
	var button := _button(caption, action)
	button.tooltip_text = prefix
	button.custom_minimum_size = Vector2(230, 48)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return button


func _show_base_footer_navigation() -> void:
	_hide_base_footer_navigation()
	message_label.visible = false
	footer_panel.custom_minimum_size.y = 58
	var nav_margin := MarginContainer.new()
	nav_margin.add_theme_constant_override("margin_left", 8)
	nav_margin.add_theme_constant_override("margin_right", 8)
	nav_margin.add_theme_constant_override("margin_top", 4)
	nav_margin.add_theme_constant_override("margin_bottom", 4)
	footer_panel.add_child(nav_margin)
	var nav_grid := GridContainer.new()
	nav_grid.columns = 4
	nav_grid.add_theme_constant_override("h_separation", 9)
	nav_margin.add_child(nav_grid)
	nav_grid.add_child(_base_nav_button("ROOMS", _menu_label("rooms", "キャラクター一覧"), _show_rooms))
	nav_grid.add_child(_base_nav_button("SAVE", "セーブ", _save_game))
	nav_grid.add_child(_base_nav_button("LOAD", "ロード", _load_game))
	nav_grid.add_child(_base_nav_button("EXIT", "タイトルへ", _confirm_return_to_title))
	footer_navigation = nav_margin


func _hide_base_footer_navigation() -> void:
	if footer_navigation != null and is_instance_valid(footer_navigation):
		if footer_navigation.get_parent() != null:
			footer_navigation.get_parent().remove_child(footer_navigation)
		footer_navigation.queue_free()
	footer_navigation = null
	if message_label != null and is_instance_valid(message_label):
		message_label.visible = true
	if footer_panel != null and is_instance_valid(footer_panel):
		footer_panel.custom_minimum_size.y = 30


func _show_debug_progress_hints() -> void:
	var box := _clear_content()
	message_label.text = "次のステージとエンディング条件を確認"
	box.add_child(_label("PROGRESSION HINTS — 進行ヒント", 30, COLORS.accent))
	var hint_panel := PanelContainer.new()
	hint_panel.add_theme_stylebox_override("panel", _style(COLORS.parchment, 8, COLORS.wood, 3))
	box.add_child(hint_panel)
	var hint_margin := MarginContainer.new()
	_set_margins(hint_margin, 22, 18)
	hint_panel.add_child(hint_margin)
	var hint_box := VBoxContainer.new()
	hint_box.add_theme_constant_override("separation", 10)
	hint_margin.add_child(hint_box)
	var hints := model.debug_progress_hints()
	if hints.is_empty():
		hint_box.add_child(_label("現在表示できる次ステージヒントはありません。", 17, COLORS.ink))
	else:
		for hint in hints:
			hint_box.add_child(_label("● %s" % String(hint), 16, COLORS.ink))
	var ending_progress := model.hara_max_ending_progress()
	hint_box.add_child(HSeparator.new())
	hint_box.add_child(_label("エンディング条件　孕値MAX到達履歴 %d / %d" % [ending_progress.get("completedCount", 0), ending_progress.get("targetCount", 0)], 19, COLORS.green_dark))
	var remaining_names: Array[String] = []
	for character_id in ending_progress.get("remaining", []):
		remaining_names.append(String(model.get_entity("characters", String(character_id)).get("displayName", character_id)))
	if not remaining_names.is_empty():
		hint_box.add_child(_label("未達成：%s" % " / ".join(remaining_names), 16, COLORS.ink))
	var back := _button("巣穴へ戻る", _show_base, true)
	back.custom_minimum_size = Vector2(340, 52)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(back)


func _do_special_interaction() -> void:
	var result = model.special_interaction("village_girl_01")
	_update_stats()
	if result.get("ok", false) and result.has("turnResult"):
		_show_turn_result(result.turnResult, String(result.get("message", "")), func(): _show_base(String(result.get("message", ""))))
	else:
		_show_base(String(result.get("message", "")))


func _character_state_text(progress: Dictionary) -> String:
	match String(progress.get("pregnancyState", "none")):
		"pregnant":
			return "妊娠中"
		"recovering":
			return "回復中（あと%dターン）" % int(progress.get("recoveryTurnsRemaining", 0))
	if int(progress.get("totalBirths", 0)) > 0:
		return "出産 %d回" % int(progress.get("totalBirths", 0))
	var hara := int(progress.get("conditionValues", {}).get("hara", 0))
	if hara > 0:
		return "孕値 %d / 100" % hara
	return "捕獲済み"


func _counter_plate(caption: String, value: String) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(128, 84)
	panel.add_theme_stylebox_override("panel", GAME_UI.plate_style("stone_dark"))
	var copy := VBoxContainer.new()
	copy.alignment = BoxContainer.ALIGNMENT_CENTER
	copy.add_theme_constant_override("separation", 0)
	panel.add_child(copy)
	var caption_label := _label(caption, 13, COLORS.muted)
	caption_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	copy.add_child(caption_label)
	var value_label := _label(value, 32, Color("ece5d3"))
	value_label.add_theme_font_override("font", GAME_UI.FONT_BOLD)
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	copy.add_child(value_label)
	return panel


func _show_character_event_selection() -> void:
	screen_mode = "rooms"
	var box := _clear_content(true)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 14)
	box.add_child(header)
	var heading := VBoxContainer.new()
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.alignment = BoxContainer.ALIGNMENT_CENTER
	header.add_child(heading)
	heading.add_child(_label(_menu_label("characterEvent", "キャラクターイベント"), 28, COLORS.parchment_light))
	heading.add_child(_label("地下牢 ― キャラクターを選んで、イベントと状態を確認する", 15, COLORS.muted))
	if model.state.flags.get("tutorial_first_character_event", false): heading.add_child(_label("まずは村娘のイベントを一度進めましょう。", 18, COLORS.cyan))
	header.add_child(_counter_plate("経過ターン", "%d" % int(model.state.turn)))
	var action_points := 0
	if model.can_take_action("character_event"):
		action_points = maxi(0, 2 - int(model.state.get("turnContext", {}).get("explorationCount", 0)))
	header.add_child(_counter_plate("行動力", "%d" % action_points))
	# Keep the counter plates clear of the global volume button, which is
	# fixed to the top-right corner of the window and used to cover the
	# action-point plate's corner on this immersive screen.
	var volume_clearance := Control.new()
	volume_clearance.custom_minimum_size.x = 104
	header.add_child(volume_clearance)
	var character_ids: Array = model.state.characters.keys()
	if not character_ids.has(selected_cell_character_id):
		selected_cell_character_id = String(character_ids[0]) if not character_ids.is_empty() else ""
	cell_frames.clear()
	cell_status_nodes.clear()
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	box.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	scroll.add_child(grid)
	for character_id in character_ids:
		grid.add_child(_character_cell(String(character_id)))
	if character_ids.is_empty():
		box.add_child(_label("探索や部下の報告からキャラクターが巣穴へ加わります。", 19, COLORS.muted))
	else:
		box.add_child(_cell_status_plate())
	_dock_continue("巣穴へ戻る", _show_base)


func _character_cell(character_id: String) -> Control:
	var character: Dictionary = model.get_entity("characters", character_id)
	var progress: Dictionary = model.state.characters.get(character_id, {})
	var wrap := Control.new()
	wrap.custom_minimum_size = Vector2(300, 252)
	wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var body := Control.new()
	body.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	body.offset_top = 28
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(body)
	var interior := GAME_UI.art(GAME_UI.cell_interior(), true)
	_anchor_control(interior, 0, 0, 1, 1)
	body.add_child(interior)
	# Transparent full-body cutout; the whole figure stays inside the cell
	# with margin on every side (never clipped by the frame).
	var captured_id := store.character_asset_id(character, "capturedImageId", "")
	var portrait_texture := store.load_texture(captured_id + "_cutout")
	if portrait_texture == null:
		portrait_texture = store.load_texture(captured_id)
	var portrait := GAME_UI.art(portrait_texture)
	portrait.anchor_left = 0.335
	portrait.anchor_top = 0.045
	portrait.anchor_right = 0.665
	portrait.anchor_bottom = 0.955
	portrait.offset_left = 0
	portrait.offset_top = 0
	portrait.offset_right = 0
	portrait.offset_bottom = 0
	body.add_child(portrait)
	# Vertical bars only; faded where they cross the character (mock spec).
	var bars := GAME_UI.cell_bars(Rect2(0.335, 0.045, 0.33, 0.91))
	_anchor_control(bars, 0, 0, 1, 1)
	body.add_child(bars)
	var frame := Panel.new()
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var frame_style := StyleBoxFlat.new()
	frame_style.bg_color = Color.TRANSPARENT
	frame_style.border_color = Color("d83c3c")
	frame_style.set_border_width_all(3)
	frame.add_theme_stylebox_override("panel", frame_style)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.visible = character_id == selected_cell_character_id
	body.add_child(frame)
	cell_frames[character_id] = frame
	# Dark-red name plate (name / state) overlapping the cell's top edge.
	var plate := PanelContainer.new()
	plate.anchor_left = 0.5
	plate.anchor_right = 0.5
	plate.offset_left = -100
	plate.offset_right = 100
	plate.offset_top = 0
	plate.offset_bottom = 56
	plate.add_theme_stylebox_override("panel", GAME_UI.plate_style("red"))
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(plate)
	var plate_copy := VBoxContainer.new()
	plate_copy.add_theme_constant_override("separation", 0)
	plate_copy.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_child(plate_copy)
	var name_label := _label(String(character.get("displayName", character_id)), 17, Color("f5f0e2"))
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.add_theme_font_override("font", GAME_UI.FONT_BOLD)
	plate_copy.add_child(name_label)
	var state_label := _label(_character_state_text(progress), 13, Color("ffcdbf"))
	state_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	plate_copy.add_child(state_label)
	# Click layer: first click selects, second click on the same cell opens.
	var click := Button.new()
	click.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	click.flat = true
	click.text = ""
	click.tooltip_text = String(character.get("displayName", character_id))
	click.focus_mode = Control.FOCUS_NONE
	var empty := StyleBoxEmpty.new()
	var hover := StyleBoxFlat.new()
	hover.bg_color = Color(1, 1, 1, 0.07)
	click.add_theme_stylebox_override("normal", empty)
	click.add_theme_stylebox_override("hover", hover)
	click.add_theme_stylebox_override("pressed", empty)
	click.add_theme_stylebox_override("focus", empty)
	click.pressed.connect(func(id = character_id): _select_cell_character(id))
	wrap.add_child(click)
	return wrap


func _select_cell_character(character_id: String) -> void:
	if character_id == selected_cell_character_id:
		_start_character_event(character_id)
		return
	selected_cell_character_id = character_id
	for id in cell_frames:
		(cell_frames[id] as Control).visible = id == character_id
	_update_cell_status_plate()


func _open_selected_cell_character() -> void:
	if not selected_cell_character_id.is_empty():
		_start_character_event(selected_cell_character_id)


func _cell_status_plate() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", GAME_UI.plate_style("stone_dark"))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	panel.add_child(row)
	var chip := PanelContainer.new()
	chip.custom_minimum_size = Vector2(86, 42)
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	chip.add_theme_stylebox_override("panel", GAME_UI.plate_style("red"))
	var chip_label := _label("選択中", 15, Color("f5f0e2"))
	chip_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	chip_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	chip.add_child(chip_label)
	row.add_child(chip)
	var copy := VBoxContainer.new()
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy.add_theme_constant_override("separation", 3)
	row.add_child(copy)
	var name_label := _label("", 20, COLORS.text)
	name_label.add_theme_font_override("font", GAME_UI.FONT_BOLD)
	copy.add_child(name_label)
	var bar := _health_bar(Color("e58bb1"))
	bar.max_value = 100
	bar.custom_minimum_size.y = 9
	copy.add_child(bar)
	var detail_label := _label("", 14, COLORS.muted)
	copy.add_child(detail_label)
	var open_button := _button("イベントを開く", _open_selected_cell_character, true)
	GAME_UI.restyle_button_as_plate(open_button, "red")
	open_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(open_button)
	cell_status_nodes = {"name": name_label, "detail": detail_label, "bar": bar, "open": open_button}
	_update_cell_status_plate()
	return panel


func _update_cell_status_plate() -> void:
	if cell_status_nodes.is_empty():
		return
	var character_id := selected_cell_character_id
	var character: Dictionary = model.get_entity("characters", character_id)
	var progress: Dictionary = model.state.characters.get(character_id, {})
	var values: Dictionary = progress.get("conditionValues", {})
	var hara := int(values.get("hara", 0))
	(cell_status_nodes.name as Label).text = String(character.get("displayName", character_id)) if not character.is_empty() else "―"
	(cell_status_nodes.bar as ProgressBar).value = hara
	var state_text := _character_state_text(progress)
	var births := int(progress.get("totalBirths", 0))
	# _character_state_text already reports "出産 N回" for mothers who are
	# neither pregnant nor recovering; appending the count again here made
	# the status plate show it twice.
	var detail := "孕値 %d / 100    ・    %s" % [hara, state_text]
	if births > 0 and not state_text.begins_with("出産"):
		detail += "    ・    出産 %d回" % births
	if String(progress.get("pregnancyState", "none")) == "pregnant":
		detail += "    ・    ターン終了で出産イベントが発生します"
	elif String(progress.get("pregnancyState", "none")) == "recovering":
		detail += "    ・    回復期間中は孕値が上がりません"
	(cell_status_nodes.detail as Label).text = detail
	var actions: Array = model.available_character_actions(character_id)
	(cell_status_nodes.open as Button).disabled = character.is_empty() or (actions.is_empty() and not bool(store.data.settings.get("debugToolsEnabled", false)))


func _start_character_event(character_id: String, notice: String = "") -> void:
	screen_mode = "rooms"
	var actions: Array = model.available_character_actions(character_id)
	var character: Dictionary = model.get_entity("characters", character_id)
	var progress: Dictionary = model.state.characters.get(character_id, {})
	var values: Dictionary = progress.get("conditionValues", {})
	var stats: Dictionary = character.get("conditionStats", {})
	var box := _clear_content()
	message_label.text = notice
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 28)
	box.add_child(row)
	var portrait := GAME_UI.art(_portrait_texture(store.character_asset_id(character, "capturedImageId")))
	portrait.custom_minimum_size = Vector2(420, 440)
	portrait.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(portrait)
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = 530
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 14)
	row.add_child(column)
	column.add_child(_label(String(character.get("displayName", character_id)), 32, COLORS.parchment_light))
	var growth_count := int(character.get("haraGeneration", {}).get("count", 1))
	column.add_child(_label("孕値100（妊娠）→ ターン終了 → 出産イベントで ゴブリン +%d体" % growth_count, 16, COLORS.cyan))
	# No separate "growth" bar here: the hara row in the stat list below
	# shows the same value with its label, and the unlabeled duplicate
	# bar read as a stray element floating under the caption.
	var bar_colors := {"ze": Color("d2a94e"), "hara": Color("e58bb1")}
	for key in stats.keys():
		var definition: Dictionary = stats.get(key, {})
		column.add_child(_label("%s   %d / %d" % [definition.get("displayName", String(key).to_upper()), values.get(key, 0), definition.get("max", 100)], 15, COLORS.muted))
		var stat_bar := _health_bar(bar_colors.get(key, Color("a7ce45")))
		stat_bar.custom_minimum_size.y = 9
		stat_bar.max_value = int(definition.get("max", 100))
		stat_bar.value = int(values.get(key, 0))
		column.add_child(stat_bar)
	column.add_child(HSeparator.new())
	column.add_child(_label("イベントを選ぶ", 20, COLORS.cyan))
	for action in actions:
		var deltas: Dictionary = action.get("conditionDeltas", {})
		var button := _button(String(action.get("displayName", "イベント")), func(selected = action): _execute_character_action(character_id, selected), true)
		button.tooltip_text = "絶望値 %+d / 孕値 %+d" % [deltas.get("ze", 0), deltas.get("hara", 0)]
		button.disabled = not model.can_take_action("character_event") or int(model.state.food) < int(store.data.settings.foodCosts.special_interaction)
		column.add_child(button)
		column.add_child(_label(button.tooltip_text, 13, COLORS.muted))
	if String(progress.get("pregnancyState", "none")) == "recovering": column.add_child(_label("出産後の回復期間中（あと%dターン）。孕値は上がりません。" % int(progress.get("recoveryTurnsRemaining", 0)), 17, COLORS.muted))
	elif String(progress.get("pregnancyState", "none")) == "pregnant": column.add_child(_label("妊娠中。ターン終了で出産イベントが発生します。", 17, COLORS.muted))
	if actions.is_empty(): column.add_child(_label("次のイベントを確認してください。", 17, COLORS.muted))
	if bool(store.data.settings.get("debugToolsEnabled", false)):
		var debug_controls := GridContainer.new()
		debug_controls.columns = 2
		debug_controls.visible = false
		debug_controls.add_theme_constant_override("h_separation", 8)
		debug_controls.add_theme_constant_override("v_separation", 8)
		column.add_child(_button("開発用の状態操作", func(): debug_controls.visible = not debug_controls.visible))
		column.add_child(debug_controls)
		for key in ["ze", "hara"]:
			debug_controls.add_child(_button(({"ze": "絶望値", "hara": "孕値"}[key]) + "を最大化", func(stat = key): _debug_maximize_character_stat(character_id, stat)))
		debug_controls.add_child(_button("状態値をリセット", func(): _debug_reset_character_stats(character_id)))
	column.add_spacer(false)
	_dock_continue("キャラクター選択へ戻る", _show_character_event_selection)


func _debug_maximize_character_stat(character_id: String, stat_key: String) -> void:
	var result := model.debug_maximize_character_stat(character_id, stat_key)
	_update_stats()
	_start_character_event(character_id, String(result.get("message", "")))


func _debug_reset_character_stats(character_id: String) -> void:
	var result := model.debug_reset_character_stats(character_id)
	_update_stats()
	_start_character_event(character_id, String(result.get("message", "")))


func _execute_character_action(character_id: String, action: Dictionary) -> void:
	if not model.can_take_action("character_event"):
		_show_notice("このターンの行動は終了しています。ターン終了を選んでください")
		return
	if int(model.state.food) < int(store.data.settings.foodCosts.special_interaction):
		_show_notice("イベントに必要な食料が不足しています。部下探索などで補充してください")
		return
	var available: Array = model.available_character_actions(character_id)
	if not available.any(func(candidate): return String(candidate.get("id", "")) == String(action.get("id", "")) and String(candidate.get("eventId", "")) == String(action.get("eventId", ""))):
		_show_notice("現在の状態では、このイベントを実行できません")
		return
	_show_event(String(action.get("eventId", "")), func():
		var result := model.complete_character_action(character_id, String(action.get("id", "")))
		_update_stats()
		_show_base(String(result.get("message", "")))
	)


func _do_dispatch() -> void:
	var result = model.dispatch_exploration()
	_update_stats()
	var status := String(result.get("message", ""))
	if not String(result.get("broughtCharacterId", "")).is_empty():
		status += " キャラクターを連れ帰りました。"
	_show_base(status)


func _do_sleep() -> void:
	var result = model.sleep_turn()
	_update_stats()
	if result.get("ok", false) and result.has("turnResult"):
		_show_turn_result(result.turnResult, String(result.get("message", "")), func(): _show_base(String(result.get("message", ""))))
	else:
		_show_base(String(result.get("message", "")))


func _show_turn_result(turn_result: Dictionary, summary: String, on_continue: Callable) -> void:
	if not model.pending_discovery_events().is_empty():
		_play_discovery_events(func(): _show_turn_result(turn_result, summary, on_continue))
		return
	screen_mode = "result"
	var box := _clear_content()
	message_label.text = "TURN %d 終了 / NEXT TURN %d" % [turn_result.get("turnEnded", 0), turn_result.get("nextTurn", 0)]
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 16)
	box.add_child(header)
	var title_box := VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title_box)
	title_box.add_child(_label("TURN %02d RESULT" % int(turn_result.get("turnEnded", 0)), 32, COLORS.accent))
	title_box.add_child(_label(_turn_action_label(String(turn_result.get("actionId", "system"))), 15, COLORS.muted))
	var next_turn := _label("NEXT  %02d" % int(turn_result.get("nextTurn", 0)), 24, COLORS.cyan)
	next_turn.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	header.add_child(next_turn)

	var summary_panel := PanelContainer.new()
	summary_panel.add_theme_stylebox_override("panel", _style(COLORS.panel_alt, 8, COLORS.line))
	box.add_child(summary_panel)
	var summary_margin := MarginContainer.new()
	_set_margins(summary_margin, 18, 14)
	summary_panel.add_child(summary_margin)
	var summary_box := VBoxContainer.new()
	summary_box.add_theme_constant_override("separation", 6)
	summary_margin.add_child(summary_box)
	summary_box.add_child(_label(summary, 18, COLORS.text))
	var food_delta := int(turn_result.get("foodDelta", 0))
	var food_color: Color = COLORS.accent if food_delta >= 0 else COLORS.danger
	summary_box.add_child(_label("食料  %d → %d   (%+d)" % [turn_result.get("foodBefore", 0), turn_result.get("foodAfter", 0), food_delta], 24, food_color))
	var goblin_delta := int(turn_result.get("goblinDelta", 0))
	if goblin_delta != 0:
		summary_box.add_child(_label("ゴブリン勢力  %d → %d   (%+d)" % [turn_result.get("goblinBefore", 0), turn_result.get("goblinAfter", 0), goblin_delta], 17, COLORS.accent if goblin_delta > 0 else COLORS.danger))
	var condition_result: Dictionary = turn_result.get("characterCondition", {})
	if not condition_result.is_empty():
		var before: Dictionary = condition_result.get("before", {})
		var after: Dictionary = condition_result.get("after", {})
		var states: Dictionary = condition_result.get("states", {})
		for key in ["ze", "hara"]:
			var before_value := int(before.get(key, 0))
			var after_value := int(after.get(key, 0))
			summary_box.add_child(_label("%s  %d → %d  (%+d)  [%s]" % [({"ze": "絶望値", "hara": "孕値"}[String(key)]), before_value, after_value, after_value - before_value, states.get(key, "normal")], 16, COLORS.cyan))
	for information_id in turn_result.get("informationGainedIds", []):
		summary_box.add_child(_label("情報取得  %s — 関連する探索イベントが解放されました" % information_id, 16, COLORS.cyan))
	var hara_max_requests: Array = turn_result.get("haraMaxEventRequests", [])
	for request in hara_max_requests:
		var max_character := model.get_entity("characters", String(request.get("characterId", "")))
		summary_box.add_child(_label("孕値MAX  %s：孕値 %d / %d  [MAX]" % [max_character.get("displayName", request.get("characterId", "")), request.get("haraValue", 0), request.get("haraMax", 100)], 19, COLORS.cyan))
		summary_box.add_child(_label("このResultの後、キャラクター固有の出産イベントが発生します。", 15, COLORS.text))
	for generation in turn_result.get("haraGenerationResults", []):
		var source := model.get_entity("characters", String(generation.get("characterId", "")))
		var unit := model.get_entity("goblinUnits", String(generation.get("unitId", "")))
		summary_box.add_child(_label("出産結果  %s：%s ×%d / 孕値リセット" % [source.get("displayName", generation.get("characterId", "")), unit.get("displayName", generation.get("unitId", "")), generation.get("count", 0)], 17, COLORS.accent))
		if not generation.get("grantedAbilityIds", []).is_empty():
			summary_box.add_child(_label("特殊能力付与  %s" % ", ".join(generation.get("grantedAbilityIds", [])), 15, COLORS.cyan))

	var character_ids: Array = turn_result.get("addedCharacterIds", [])
	if not character_ids.is_empty():
		box.add_child(_label("巣穴に追加できるキャラクター", 21, COLORS.cyan))
		var character_row := GridContainer.new()
		character_row.columns = 2 if character_ids.size() > 1 else 1
		character_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
		character_row.add_theme_constant_override("separation", 14)
		box.add_child(character_row)
		for character_id in character_ids:
			character_row.add_child(_turn_result_character_card(String(character_id)))
	else:
		var no_character := PanelContainer.new()
		no_character.size_flags_vertical = Control.SIZE_EXPAND_FILL
		no_character.add_theme_stylebox_override("panel", _style(Color("09151e"), 8, COLORS.line))
		box.add_child(no_character)
		var no_character_label := _label("このターンに追加されたキャラクターはいません", 17, COLORS.muted)
		no_character_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		no_character_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		no_character.add_child(no_character_label)

	var continue_action := on_continue
	var continue_text := "次のターンへ"
	if turn_result.get("gameOver", false):
		continue_action = _show_game_over
	elif not hara_max_requests.is_empty():
		continue_action = func(): _play_hara_max_event_queue(hara_max_requests, 0, on_continue)
		continue_text = "出産イベントへ"
	_dock_continue(continue_text, continue_action)
	_update_stats()


func _play_hara_max_event_queue(requests: Array, index: int, on_complete: Callable) -> void:
	if index >= requests.size():
		if on_complete.is_valid():
			on_complete.call()
		return
	var request: Dictionary = requests[index]
	var character_id := String(request.get("characterId", ""))
	var event_id := String(request.get("eventId", ""))
	_show_event(event_id, func():
		var generation_result := model.complete_hara_max_event(character_id, event_id)
		if not generation_result.get("ok", false):
			_show_fatal_error(String(generation_result.get("message", "出産イベントの完了に失敗しました。")))
			return
		_update_stats()
		_show_hara_max_generation_result(generation_result, func(): _play_hara_max_event_queue(requests, index + 1, on_complete))
	)


func _show_hara_max_generation_result(result: Dictionary, on_continue: Callable) -> void:
	screen_mode = "result"
	var box := _clear_content()
	var character := model.get_entity("characters", String(result.get("characterId", "")))
	var unit := model.get_entity("goblinUnits", String(result.get("unitId", "")))
	message_label.text = "%sの出産イベント完了" % character.get("displayName", result.get("characterId", ""))
	var title := _label("勢力が強化されました", 34, COLORS.accent)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var result_panel := PanelContainer.new()
	result_panel.add_theme_stylebox_override("panel", _style(COLORS.panel_alt, 10, COLORS.cyan))
	box.add_child(result_panel)
	var result_margin := MarginContainer.new()
	_set_margins(result_margin, 22, 20)
	result_panel.add_child(result_margin)
	var result_box := VBoxContainer.new()
	result_box.add_theme_constant_override("separation", 12)
	result_margin.add_child(result_box)
	result_box.add_child(_label("%s  出産イベント終了" % character.get("displayName", result.get("characterId", "")), 24, COLORS.cyan))
	result_box.add_child(_label("孕値  MAX → %d" % int(result.get("haraAfter", 0)), 20, COLORS.text))
	result_box.add_child(_label("出産で勢力増加  子ゴブリン +%d体（このキャラが産んだ子 累計%d体）" % [int(result.get("birthCount", 0)), int(result.get("childrenBornTotal", 0))], 20, COLORS.text))
	result_box.add_child(_label("出産後の回復期間  %dターン（回復中は孕値は上がりません）" % int(result.get("recoveryTurns", 0)), 17, COLORS.muted))
	result_box.add_child(_label("ゴブリン勢力  %d → %d  (+%d)" % [result.get("goblinBefore", 0), result.get("goblinAfter", 0), result.get("goblinDelta", 0)], 27, COLORS.accent))
	result_box.add_child(_label("部隊最大HP +%d  /  基礎攻撃力 +%d" % [int(result.get("goblinDelta", 0)) * int(model.normal_unit().hpPerGoblin), int(result.get("goblinDelta", 0)) * int(model.normal_unit().attackPerGoblin)], 22, COLORS.cyan))
	var next_goal: Dictionary = model.progression_objective()
	var next_copy := _label("次の目標：%s\n%s" % [next_goal.title, next_goal.detail], 17, COLORS.text)
	next_copy.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	result_box.add_child(next_copy)
	result_box.add_child(_label("%s ×%d が勢力に加わりました。" % [unit.get("displayName", result.get("unitId", "")), result.get("count", 0)], 19, COLORS.text))
	if result.get("specialUnitGenerated", false):
		result_box.add_child(_label("特殊能力ゴブリンが生まれた！", 27, COLORS.cyan))
		var ability_names: Array[String] = []
		for ability_id in result.get("grantedAbilityIds", []):
			var ability := model.get_entity("abilities", String(ability_id))
			ability_names.append(String(ability.get("displayName", ability_id)))
		if not ability_names.is_empty():
			result_box.add_child(_label("特殊能力：%s" % " / ".join(ability_names), 17, COLORS.text))
	_dock_continue("確認", on_continue)
	_update_stats()


func _show_tutorial_result(result: Dictionary, on_continue: Callable) -> void:
	screen_mode = "result"
	var box := _clear_content()
	message_label.text = "戦闘チュートリアル完了"
	var title := _label("巣穴への帰還", 38, COLORS.accent)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var summary_panel := PanelContainer.new()
	summary_panel.add_theme_stylebox_override("panel", _style(COLORS.panel_alt, 8, COLORS.line))
	box.add_child(summary_panel)
	var summary := VBoxContainer.new()
	summary.add_theme_constant_override("separation", 8)
	summary_panel.add_child(summary)
	summary.add_child(_label("戦闘を乗り越え、巣穴へ帰還しました。", 18, COLORS.text))
	var food_delta := int(result.get("foodDelta", 0))
	summary.add_child(_label("食料  %d → %d  (%+d)" % [result.get("foodBefore", 0), result.get("foodAfter", 0), food_delta], 22, COLORS.accent if food_delta >= 0 else COLORS.danger))
	var character_ids: Array = result.get("addedCharacterIds", [])
	if not character_ids.is_empty():
		box.add_child(_label("チュートリアル終了後の獲得キャラクター", 21, COLORS.cyan))
		for character_id in character_ids:
			box.add_child(_turn_result_character_card(String(character_id)))
	_dock_continue("巣穴チュートリアルへ", on_continue)
	_update_stats()


func _turn_result_character_card(character_id: String) -> PanelContainer:
	var character = model.get_entity("characters", character_id)
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var card := GAME_UI.card_style()
	# Keep clear room inside the card frame on every side so the name
	# and copy never sit on the frame's gold lines.
	card.content_margin_left = 44
	card.content_margin_right = 44
	card.content_margin_top = 36
	card.content_margin_bottom = 30
	panel.add_theme_stylebox_override("panel", card)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	panel.add_child(row)
	var image := TextureRect.new()
	image.custom_minimum_size = Vector2(220, 260)
	image.texture = _portrait_texture(store.character_asset_id(character, "capturedImageId"))
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	row.add_child(image)
	var copy := VBoxContainer.new()
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy.add_theme_constant_override("separation", 8)
	row.add_child(copy)
	copy.add_child(_label(String(character.get("displayName", character_id)), 22, COLORS.cyan))
	var dialogue := _character_result_dialogue(character)
	var dialogue_label := _label("「%s」" % dialogue, 17, COLORS.text)
	dialogue_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialogue_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	copy.add_child(dialogue_label)
	copy.add_child(_label("巣穴へ加わりました", 13, COLORS.accent))
	return panel


func _character_result_dialogue(character: Dictionary) -> String:
	for event_id in character.get("eventIds", []):
		var event_data = model.get_entity("events", String(event_id))
		if String(event_data.get("type", "")) == "character_event":
			continue
		var nodes: Array = event_data.get("nodes", [])
		if not nodes.is_empty() and not String(nodes[0].get("text", "")).is_empty():
			return String(nodes[0].text)
	return "新しいキャラクターが巣穴へ加わりました。"


func _turn_action_label(action_id: String) -> String:
	match action_id:
		"special_interaction": return "キャラクターイベント"
		"dispatch": return "探索依頼"
		"sleep": return "休息・ターンスキップ"
		"explore_advance": return "探索：さらに進む"
		"explore_search": return "探索：現在地点を調べる"
	return "ターン終了処理"


func _show_rooms() -> void:
	_show_character_event_selection()


func _stage_roster_character_ids(stage_id: String) -> Array:
	var ids: Array = []
	for target in store.data.settings.get("campaign", {}).get("roster", []):
		if String(target.get("stageId", "")) == stage_id:
			ids.append(String(target.get("characterId", "")))
	return ids


func _stage_captured_count(stage_id: String) -> int:
	var count := 0
	for character_id in _stage_roster_character_ids(stage_id):
		if model.state.characters.has(character_id):
			count += 1
	return count


func _stage_done(stage_id: String) -> bool:
	# Real campaign progress is capture-based (campaign v4 roster): a
	# region is done once every character assigned to it has been
	# captured, however they were obtained. The exploration "cleared"
	# flag alone under-reports regions finished through dispatch or
	# encounter battles, which made the map contradict actual play
	# (e.g. "あと5地域" with only the castle left). Stages without a
	# roster fall back to the exploration cleared flag.
	var ids := _stage_roster_character_ids(stage_id)
	if ids.is_empty():
		return bool(model.stage_guidance(stage_id).get("cleared", false))
	for character_id in ids:
		if not model.state.characters.has(character_id):
			return false
	return true


func _map_target_stage_id() -> String:
	# The current target: first available stage that is not done yet,
	# measured by actual captures (see _stage_done).
	for stage in store.data.stages:
		var stage_id := String(stage.id)
		if model.stage_is_available(stage_id) and not _stage_done(stage_id):
			return stage_id
	return ""


func _map_next_unlock_text() -> String:
	# Unlock condition of the first still-locked region, for the header strip.
	for stage in store.data.stages:
		var stage_id := String(stage.id)
		if not model.stage_is_available(stage_id):
			return String(model.stage_guidance(stage_id).get("detail", ""))
	return "全ての地域が解放されています"


func _map_final_stage_id() -> String:
	# The castle: last region in campaign order, always shown as the goal.
	if store.data.stages.is_empty():
		return ""
	return String(store.data.stages[store.data.stages.size() - 1].id)


func _map_unlocked_count() -> int:
	var count := 0
	for stage in store.data.stages:
		if model.stage_is_available(String(stage.id)):
			count += 1
	return count


func _map_stage_status_text(stage_id: String, target_id: String) -> String:
	var guidance: Dictionary = model.stage_guidance(stage_id)
	if stage_id == _map_final_stage_id():
		# The final goal is never hidden behind "???".
		return "解放済" if _stage_done(stage_id) else "最終目標：姫がいる"
	if not model.stage_is_available(stage_id):
		# Locked stages report their unlock condition even when their
		# characters happen to be captured already; "解放済" is reserved
		# for regions that are both unlocked and done.
		var requirements: Array = guidance.get("requirements", [])
		if requirements.is_empty():
			return "未解放"
		var locked_status := "未解放：%s" % String(requirements[0])
		if requirements.size() > 1:
			locked_status += " ほか"
		return locked_status
	if _stage_done(stage_id):
		return "解放済"
	if stage_id == target_id:
		return "現在の標的"
	return "攻略可能"


func _map_castle_remaining() -> int:
	# Regions before the castle that are not done yet, measured by
	# actual captures so the count matches the player's real progress.
	var remaining := 0
	for stage in store.data.stages:
		var stage_id := String(stage.id)
		if stage_id == _map_final_stage_id():
			break
		if not _stage_done(stage_id):
			remaining += 1
	return remaining


func _map_plate_style() -> StyleBoxTexture:
	var style := GAME_UI.plate_style("stone_dark")
	style.content_margin_left = 20
	style.content_margin_right = 20
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	return style


func _show_map() -> void:
	screen_mode = "map"
	var box := _clear_content(true)
	var scene := Control.new()
	scene.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(scene)
	var target_id := _map_target_stage_id()
	var final_id := _map_final_stage_id()
	# Painted pop world map fills the whole screen; region nodes sit on the
	# landmarks drawn in the art (positions come from stage.mapPosition).
	var map := GAME_UI.art(store.load_texture(String(store.data.settings.get("worldMapImageId", "map_01"))), true)
	map.stretch_mode = TextureRect.STRETCH_SCALE
	_anchor_control(map, 0, 0, 1, 1)
	scene.add_child(map)
	var routes = MAP_ROUTES.new()
	routes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_anchor_control(routes, 0, 0, 1, 1)
	map.add_child(routes)
	var route_points: Array = []
	var reached := 0
	for stage in store.data.stages:
		var pos: Array = stage.get("mapPosition", [0.5, 0.5])
		route_points.append(Vector2(float(pos[0]), float(pos[1])))
		if model.stage_is_available(String(stage.id)):
			reached += 1
	routes.set_route(route_points, reached)
	for stage in store.data.stages:
		var pos2: Array = stage.get("mapPosition", [0.5, 0.5])
		var stage_id2 := String(stage.id)
		var unlocked2 := model.stage_is_available(stage_id2)
		var is_final := stage_id2 == final_id
		# Every region keeps its name visible -- the castle above all, which
		# always reads as the final goal instead of hiding behind "???".
		# Locked regions stay unselectable but show their unlock condition.
		var marker := _button(String(stage.displayName) + "\n", func(id = stage_id2): _show_stage(id), stage_id2 == target_id)
		GAME_UI.restyle_button_as_plate(marker, "red" if stage_id2 == target_id or is_final else "stone")
		GAME_UI.set_button_font_size(marker, 15)
		marker.disabled = not unlocked2
		marker.tooltip_text = String(model.stage_guidance(stage_id2).get("detail", ""))
		marker.anchor_left = float(pos2[0])
		marker.anchor_top = float(pos2[1])
		marker.anchor_right = float(pos2[0])
		marker.anchor_bottom = float(pos2[1])
		var half_width := 105.0 if is_final else 95.0
		marker.offset_left = -half_width
		marker.offset_top = -70
		marker.offset_right = half_width
		marker.offset_bottom = -10
		map.add_child(marker)
		var status_label := _label(_map_stage_status_text(stage_id2, target_id), 10, Color("ffd6aa") if is_final else Color("e8dfc8"))
		status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		status_label.add_theme_color_override("font_outline_color", Color(0.08, 0.05, 0.02, 0.9))
		status_label.add_theme_constant_override("outline_size", 4)
		status_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		status_label.anchor_left = float(pos2[0])
		status_label.anchor_top = float(pos2[1])
		status_label.anchor_right = float(pos2[0])
		status_label.anchor_bottom = float(pos2[1])
		status_label.offset_left = -130
		status_label.offset_top = -33
		status_label.offset_right = 130
		status_label.offset_bottom = -13
		map.add_child(status_label)
		if is_final and not _stage_done(stage_id2):
			var remaining := _map_castle_remaining()
			var goal_text := ("最終目標まで あと%d地域" % remaining) if remaining > 0 else "いよいよ最終目標"
			# Sit the goal text on its own dark plate: as a bare label it
			# was half-swallowed by the bright castle art and the red
			# node plate above it.
			var goal_plate := PanelContainer.new()
			goal_plate.add_theme_stylebox_override("panel", _map_plate_style())
			goal_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
			goal_plate.anchor_left = float(pos2[0])
			goal_plate.anchor_top = float(pos2[1])
			goal_plate.anchor_right = float(pos2[0])
			goal_plate.anchor_bottom = float(pos2[1])
			goal_plate.offset_left = -118
			goal_plate.offset_top = 16
			goal_plate.offset_right = 118
			goal_plate.offset_bottom = 46
			map.add_child(goal_plate)
			var goal_label := _label(goal_text, 13, Color("fff3cf"))
			goal_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			goal_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			goal_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
			goal_plate.add_child(goal_label)
	# Header strips: liberated count on the left, next unlock condition on the right.
	var header_left := PanelContainer.new()
	_anchor_control(header_left, 0.012, 0.018, 0.345, 0.10)
	header_left.add_theme_stylebox_override("panel", _map_plate_style())
	scene.add_child(header_left)
	var header_left_label := _label("世界地図 ― 解放 %d / %d 地域" % [_map_unlocked_count(), store.data.stages.size()], 17, COLORS.parchment_light)
	header_left_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	header_left.add_child(header_left_label)
	var header_right := PanelContainer.new()
	# Ends before the top-right corner so the global volume button never
	# sits on top of the unlock-condition strip.
	_anchor_control(header_right, 0.42, 0.018, 0.855, 0.10)
	header_right.add_theme_stylebox_override("panel", _map_plate_style())
	scene.add_child(header_right)
	var unlock_text := "全ての地域が解放されています"
	if _map_unlocked_count() < store.data.stages.size():
		unlock_text = "次の解放条件：%s" % _map_next_unlock_text().trim_prefix("開放条件：")
	var unlock_label := _label(unlock_text, 15, Color("ffcdbf"))
	unlock_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	unlock_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	header_right.add_child(unlock_label)
	# Bottom index strip: exact progress numbers and conditions for every
	# region in compact rows. The painted nodes above are the primary
	# selection UI; this strip is the detailed index, not a second map.
	var strip := PanelContainer.new()
	_anchor_control(strip, 0.012, 0.862, 0.988, 0.99)
	strip.add_theme_stylebox_override("panel", _map_plate_style())
	scene.add_child(strip)
	var strip_rows := VBoxContainer.new()
	strip_rows.add_theme_constant_override("separation", 5)
	strip.add_child(strip_rows)
	var strip_row: HBoxContainer = null
	for stage_index in range(store.data.stages.size()):
		if stage_index % 4 == 0:
			strip_row = HBoxContainer.new()
			strip_row.add_theme_constant_override("separation", 6)
			strip_rows.add_child(strip_row)
		var stage: Dictionary = store.data.stages[stage_index]
		var guidance: Dictionary = model.stage_guidance(String(stage.id))
		var runtime: Dictionary = model.state.stages[stage.id]
		var unlocked := model.stage_is_available(String(stage.id))
		var stage_id := String(stage.id)
		var label_text := ""
		if unlocked:
			# Show capture progress (the real completion measure) instead
			# of exploration progress, which lagged behind actual play.
			var roster_ids := _stage_roster_character_ids(stage_id)
			if not roster_ids.is_empty():
				label_text = "%s   /   捕獲 %d / %d" % [stage.displayName, _stage_captured_count(stage_id), roster_ids.size()]
			else:
				label_text = "%s   /   進行 %d / %d" % [stage.displayName, runtime.progress, stage.clearProgress]
		else:
			label_text = "%s   /   未開放" % stage.displayName
		var button := _button(label_text, func(id = stage_id): _show_stage(id), stage_id == target_id)
		GAME_UI.restyle_button_as_plate(button, "red" if stage_id == target_id else ("brown" if unlocked else "stone_dim"))
		GAME_UI.set_button_font_size(button, 12)
		button.tooltip_text = String(guidance.get("detail", ""))
		button.disabled = not unlocked
		button.custom_minimum_size.y = 0
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.size_flags_vertical = Control.SIZE_EXPAND_FILL
		strip_row.add_child(button)
	var back_button := _button("巣穴へ戻る", _show_base)
	GAME_UI.restyle_button_as_plate(back_button, "stone_dark")
	GAME_UI.set_button_font_size(back_button, 12)
	back_button.custom_minimum_size = Vector2(110, 0)
	back_button.size_flags_vertical = Control.SIZE_EXPAND_FILL
	strip_row.add_child(back_button)


func _show_stage(stage_id: String) -> void:
	screen_mode = "stage"
	current_stage_id = stage_id
	var definition: Dictionary = model.get_entity("stages", stage_id)
	var runtime: Dictionary = model.state.stages[stage_id]
	var guidance: Dictionary = model.stage_guidance(stage_id)
	var box := _clear_content(true)
	var scene := Control.new()
	scene.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(scene)
	var background := GAME_UI.art(store.load_texture(_stage_background_image_id(stage_id)), true)
	_anchor_control(background, 0, 0, 1, 1)
	scene.add_child(background)
	var caption := PanelContainer.new()
	_anchor_control(caption, 0.025, 0.025, 0.61, 0.155)
	caption.add_theme_stylebox_override("panel", GAME_UI.panel(Color("141d12e8")))
	scene.add_child(caption)
	var caption_box := VBoxContainer.new()
	caption.add_child(caption_box)
	caption_box.add_child(_label(String(definition.displayName), 28, COLORS.parchment_light))
	caption_box.add_child(_label("進行 %d / %d   ・   難度 %d   ・   食料 %d" % [runtime.progress, definition.clearProgress, definition.difficulty, model.state.food], 16, COLORS.muted))
	var command_panel := PanelContainer.new()
	_anchor_control(command_panel, 0.025, 0.70, 0.975, 0.975)
	command_panel.add_theme_stylebox_override("panel", GAME_UI.panel(Color("0e190fef")))
	scene.add_child(command_panel)
	var command_box := VBoxContainer.new()
	command_box.add_theme_constant_override("separation", 10)
	command_panel.add_child(command_box)
	var hint := _label(String(guidance.get("detail", "進むか、現在地点を探索しましょう。")), 17, COLORS.parchment_light)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	command_box.add_child(hint)
	var costs := _label("探索  %d / 2回   ｜   1回につき食料 -%d   ｜   行動を終えたらターン終了" % [int(model.state.get("turnContext", {}).get("explorationCount", 0)), store.data.settings.foodCosts.explore], 13, COLORS.muted)
	command_box.add_child(costs)
	var commands := HBoxContainer.new()
	commands.add_theme_constant_override("separation", 9)
	command_box.add_child(commands)
	var can_explore := model.can_take_action("explore")
	for command in [["advance", "さらに進む"], ["search", "ここを探索する"], ["backtrack", "一つ前へ"]]:
		var command_id := String(command[0])
		var button := _button(String(command[1]), func(id = command_id): _stage_command(id), String(guidance.get("command", "")) == command_id)
		button.disabled = not can_explore or (command_id == "backtrack" and int(runtime.progress) <= 0) or (command_id == "advance" and int(runtime.progress) >= int(definition.clearProgress))
		if command_id == "advance" and guidance.get("blocked", false): button.disabled = true
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		commands.add_child(button)
	if not String(definition.get("battleId", "")).is_empty():
		var battle_button := _button("一般兵と戦う", func(): _show_battle(String(definition.battleId)))
		battle_button.disabled = not model.can_take_action("battle")
		commands.add_child(battle_button)
	commands.add_child(_button("ステージを去る", func(): _stage_command("leave")))
	commands.add_child(_button("ターン終了", _do_sleep, not can_explore))


func _play_story_events(requests: Array, on_complete: Callable) -> void:
	if requests.is_empty():
		if on_complete.is_valid(): on_complete.call()
		return
	var request: Dictionary = requests[0]
	var event_id := String(request.get("eventId", ""))
	model.complete_story_event(event_id)
	var rest: Array = requests.slice(1)
	_show_event(event_id, func(): _play_story_events(rest, on_complete))


func _play_discovery_events(on_complete: Callable) -> void:
	var pending: Array = model.pending_discovery_events()
	if pending.is_empty():
		on_complete.call()
		return
	_show_event(String(pending[0].eventId), func(): _play_discovery_events(on_complete))


func _stage_command(command: String) -> void:
	var result = model.explore_stage(current_stage_id, command)
	_update_stats()
	if result.get("left", false):
		_show_base(String(result.message))
	elif not result.get("ok", false):
		_show_stage(current_stage_id)
		message_label.text = String(result.get("message", ""))
	else:
		var after_event := func():
			if not String(result.get("encounterBattleId", "")).is_empty():
				_show_battle(String(result.encounterBattleId))
			elif result.get("ending", false):
				_show_event(String(result.get("endingEventId", "event_ending")), _show_ending)
			else:
				_show_stage(current_stage_id)
		if not String(result.get("eventId", "")).is_empty():
			_show_event(String(result.eventId), after_event)
		else:
			after_event.call()


func _stage_background_image_id(stage_id: String) -> String:
	var stage := model.get_entity("stages", stage_id)
	if stage.is_empty():
		return ""
	var runtime: Dictionary = model.state.get("stages", {}).get(stage_id, {})
	var progress_images: Array = stage.get("progressImageIds", [])
	if not progress_images.is_empty():
		return String(progress_images[mini(int(runtime.get("progress", 0)), progress_images.size() - 1)])
	return String(stage.get("mapImageId", ""))


func _event_speaker_image_id(event_data: Dictionary, node: Dictionary) -> String:
	var explicit_id := String(node.get("speakerImageId", ""))
	if not explicit_id.is_empty():
		return explicit_id
	var character_id := String(event_data.get("characterId", ""))
	if not character_id.is_empty():
		var character := model.get_entity("characters", character_id)
		if not character.is_empty():
			return store.character_asset_id(character, "imageId", "")
	var speaker_name := String(node.get("speaker", ""))
	for character in store.data.get("characters", []):
		if String(character.get("displayName", "")) == speaker_name:
			return store.character_asset_id(character, "imageId", "")
	return ""


var current_save_slot := 1


func _any_save_slot_exists() -> bool:
	for slot in range(1, GAME_MODEL_SCRIPT.SAVE_SLOT_COUNT + 1):
		if FileAccess.file_exists(GAME_MODEL_SCRIPT.save_slot_path(slot)):
			return true
	return false


func _slot_summary(slot: int) -> Dictionary:
	var path := GAME_MODEL_SCRIPT.save_slot_path(slot)
	if not FileAccess.file_exists(path):
		return {"exists": false}
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary:
		return {"exists": false}
	var modified := ""
	var timestamp := FileAccess.get_modified_time(path)
	if timestamp > 0:
		var dt := Time.get_datetime_dict_from_unix_time(timestamp)
		modified = "%04d/%02d/%02d %02d:%02d" % [dt.year, dt.month, dt.day, dt.hour, dt.minute]
	return {
		"exists": true,
		"turn": int(parsed.get("turn", 0)),
		"goblins": int(parsed.get("goblinCount", 0)),
		"captured": (parsed.get("characters", {}) as Dictionary).size(),
		"modified": modified,
	}


func _save_game() -> void:
	if screen_mode not in ["base", "rooms", "map", "stage", "result"]:
		_show_notice("イベント・戦闘を終えてからセーブできます")
		return
	_show_save_slots("save", _show_base)


func _load_game() -> void:
	if screen_mode in ["battle", "event"]:
		_show_notice("イベント・戦闘を終えてからロードできます")
		return
	_show_save_slots("load", _show_title if screen_mode == "title" else _show_base)


func _quick_save() -> void:
	if screen_mode not in ["base", "rooms", "map", "stage", "result"]:
		return
	var ok: bool = model.save_to_slot(current_save_slot)
	_show_notice("スロット%dにセーブしました" % current_save_slot if ok else "セーブに失敗しました")


func _quick_load() -> void:
	if screen_mode in ["battle", "event"]:
		return
	if model.load_from_slot(current_save_slot):
		model.load_gallery_unlocks()
		model.save_gallery_unlocks()
		_update_stats()
		_show_base("スロット%dのセーブデータを読み込みました" % current_save_slot)
	else:
		_show_notice("セーブデータがないか、読み込めませんでした")


func _show_save_slots(mode: String, back_action: Callable) -> void:
	screen_mode = "slots"
	var box := _clear_content()
	message_label.text = "セーブするスロットを選んでください" if mode == "save" else "ロードするスロットを選んでください"
	box.add_child(_label("セーブスロット" if mode == "save" else "ロードスロット", 32, COLORS.accent))
	box.add_child(_label("プロフィール（回想・到達エンディング）はスロット共通で保持されます。", 14, COLORS.muted))
	for slot in range(1, GAME_MODEL_SCRIPT.SAVE_SLOT_COUNT + 1):
		var summary := _slot_summary(slot)
		var panel := PanelContainer.new()
		panel.add_theme_stylebox_override("panel", _style(COLORS.panel_alt, 10, COLORS.line))
		box.add_child(panel)
		var margin := MarginContainer.new()
		_set_margins(margin, 16, 12)
		panel.add_child(margin)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 16)
		margin.add_child(row)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)
		info.add_child(_label("スロット %d" % slot, 22, COLORS.text))
		if bool(summary.get("exists", false)):
			info.add_child(_label("ターン %d　ゴブリン %d体　捕獲 %d人　%s" % [summary.turn, summary.goblins, summary.captured, summary.modified], 15, COLORS.muted))
		else:
			info.add_child(_label("空きスロット", 15, COLORS.muted))
		var button := _button("セーブ" if mode == "save" else "ロード", func(picked = slot): _on_save_slot_picked(mode, picked, back_action), mode == "save")
		button.custom_minimum_size = Vector2(180, 48)
		button.disabled = mode == "load" and not bool(summary.get("exists", false))
		row.add_child(button)
	_dock_continue("戻る", back_action)


func _on_save_slot_picked(mode: String, slot: int, back_action: Callable) -> void:
	current_save_slot = slot
	if mode == "save":
		if model.save_to_slot(slot):
			_show_base("スロット%dにセーブしました" % slot)
		else:
			_show_notice("セーブに失敗しました")
	else:
		if model.load_from_slot(slot):
			model.load_gallery_unlocks()
			model.save_gallery_unlocks()
			_update_stats()
			_show_base("スロット%dのセーブデータを読み込みました" % slot)
		else:
			_show_notice("セーブデータがないか、読み込めませんでした")


func _confirm_return_to_title() -> void:
	if screen_mode == "title":
		_show_title()
		return
	var overlay := CanvasLayer.new()
	overlay.layer = 40
	add_child(overlay)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.62)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(560, 0)
	panel.add_theme_stylebox_override("panel", GAME_UI.panel(Color("1c2619f8")))
	center.add_child(panel)
	var margin := MarginContainer.new()
	_set_margins(margin, 24, 20)
	panel.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	margin.add_child(column)
	column.add_child(_label("タイトルへ戻りますか？", 24, COLORS.text))
	column.add_child(_label("セーブしていない進行は失われます。", 15, COLORS.muted))
	var save_button := _button("スロット%dにセーブしてタイトルへ" % current_save_slot, func():
		overlay.queue_free()
		if model.save_to_slot(current_save_slot):
			_show_title()
		else:
			_show_notice("セーブに失敗しました")
	, true)
	column.add_child(save_button)
	column.add_child(_button("セーブせずタイトルへ", func():
		overlay.queue_free()
		_show_title()
	))
	column.add_child(_button("キャンセル", func(): overlay.queue_free()))


func _show_game_over() -> void:
	screen_mode = "game_over"
	var box := _clear_content()
	message_label.text = ""
	# Centre the short block vertically instead of leaving it at the top
	# of a tall empty panel.
	var top_spacer := Control.new()
	top_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(top_spacer)
	if String(model.state.get("endingType", "")) == "defeat":
		box.add_child(_label("ENDING — 敗北", 48, COLORS.danger))
		box.add_child(_label("巣穴の灯は消えた。だが、支配の物語はここで終わらせるものではない。", 20, COLORS.text))
		box.add_child(_button("エピローグを見る", func(): _show_event("event_ending_defeat", _show_title), true))
	else:
		box.add_child(_label("GAME OVER", 48, COLORS.danger))
		box.add_child(_label("ゴブリン勢力がゼロになりました。", 20, COLORS.text))
	box.add_child(_button("タイトルへ", _confirm_return_to_title, true))
	var bottom_spacer := Control.new()
	bottom_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(bottom_spacer)


func _show_ending() -> void:
	screen_mode = "ending"
	var box := _clear_content()
	# The footer must not keep the previous turn-result message
	# ("TURN 29 終了 / NEXT TURN 30") under the ending.
	message_label.text = ""
	var ending_type := String(model.state.get("endingType", "standard"))
	var ending_titles := {"standard": "ENDING — 制覇", "all_hara_max": "ENDING — ALL 孕値MAX", "domination": "ENDING — 支配", "prosperity": "ENDING — 繁栄", "defeat": "ENDING — 敗北"}
	var ending_messages := {"standard": "城の攻略と国の征服を達成しました。", "all_hara_max": "全員の孕値MAX到達履歴を揃え、城の攻略と国の征服を達成しました。", "domination": "全員を捕らえ、全員を母とし、巣穴は一つの王国になりました。真の支配エンディングです。", "prosperity": "巣穴の子らが満ち、勢力は王国に並ぶ繁栄を掴みました。", "defeat": "巣穴の灯は消えました。"}
	# Centre the short block vertically (see _show_game_over).
	var top_spacer := Control.new()
	top_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(top_spacer)
	box.add_child(_label(String(ending_titles.get(ending_type, "ENDING")), 48, COLORS.accent))
	var ending_message := String(ending_messages.get(ending_type, "城の攻略と国の征服を達成しました。"))
	box.add_child(_label(ending_message, 22, COLORS.text))
	box.add_child(_button("タイトルへ", _confirm_return_to_title, true))
	var bottom_spacer := Control.new()
	bottom_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(bottom_spacer)


func _show_fatal_error(message: String) -> void:
	var box := _clear_content()
	box.add_child(_label("起動エラー", 34, COLORS.danger))
	var details := _label(message, 17, COLORS.text)
	details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(details)
	message_label.text = "Configを修正してください"


func _update_stats() -> void:
	if model.state.is_empty():
		stats_label.text = ""
		for label in stat_value_labels.values():
			(label as Label).text = "--"
		return
	stats_label.text = "TURN %d    FOOD %d/%d    GOBLINS %d    ABILITIES %d" % [model.state.turn, model.state.food, store.data.settings.maxFood, model.state.goblinCount, model.state.abilities.size()]
	if stat_value_labels.has("turn"):
		(stat_value_labels.turn as Label).text = "%d" % int(model.state.turn)
	if stat_value_labels.has("food"):
		(stat_value_labels.food as Label).text = "%d / %d" % [int(model.state.food), int(store.data.settings.maxFood)]
	if stat_value_labels.has("goblins"):
		(stat_value_labels.goblins as Label).text = "%d" % int(model.state.goblinCount)
	if stat_value_labels.has("abilities"):
		(stat_value_labels.abilities as Label).text = "%d" % int(model.state.abilities.size())


func _anchor_control(control: Control, left: float, top: float, right: float, bottom: float) -> void:
	control.anchor_left = left
	control.anchor_top = top
	control.anchor_right = right
	control.anchor_bottom = bottom
	control.offset_left = 0.0
	control.offset_top = 0.0
	control.offset_right = 0.0
	control.offset_bottom = 0.0


func _set_margins(margin: MarginContainer, horizontal: int, vertical: int) -> void:
	margin.add_theme_constant_override("margin_left", horizontal)
	margin.add_theme_constant_override("margin_right", horizontal)
	margin.add_theme_constant_override("margin_top", vertical)
	margin.add_theme_constant_override("margin_bottom", vertical)


func _label(text_value: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text_value
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label


func _button(text_value: String, action: Callable, primary := false) -> Button:
	return GAME_UI.button(text_value, action, primary)


func _portrait_texture(asset_id: String) -> Texture2D:
	## Loads the transparent cutout variant of a portrait asset when one is
	## registered (tools/gen_cutouts.py), so portraits composited over a
	## scene never appear as white-background rectangles.
	var cutout_id := store.cutout_asset_id(asset_id)
	return store.load_texture(cutout_id if not cutout_id.is_empty() else asset_id)


func _style(color: Color, radius: int, border_color: Color, border_width := 1) -> StyleBox:
	if color.get_luminance() <= 0.55:
		var textured := GAME_UI.panel(color, border_color)
		textured.set_texture_margin(SIDE_LEFT, 22)
		textured.set_texture_margin(SIDE_RIGHT, 22)
		textured.set_texture_margin(SIDE_TOP, 22)
		textured.set_texture_margin(SIDE_BOTTOM, 22)
		textured.content_margin_left = 12
		textured.content_margin_right = 12
		textured.content_margin_top = 9
		textured.content_margin_bottom = 9
		return textured
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = border_color
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(radius)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 9
	style.content_margin_bottom = 9
	return style


func _menu_label(key: String, fallback: String) -> String:
	var value := String(store.data.get("settings", {}).get("presentation", {}).get("menuLabels", {}).get(key, "")).strip_edges()
	return fallback if value.is_empty() else value


func _health_bar(color: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.custom_minimum_size.y = 12
	bar.show_percentage = false
	bar.add_theme_stylebox_override("background", GAME_UI.gauge_back_style())
	bar.add_theme_stylebox_override("fill", GAME_UI.flat(color, color))
	return bar


func _follow_objective(objective: Dictionary) -> void:
	match String(objective.get("action", "explore")):
		"room":
			var character_id := String(objective.get("characterId", ""))
			if character_id.is_empty(): _show_character_event_selection()
			else: _start_character_event(character_id)
		"end_turn": _do_sleep()
		"dispatch": _do_dispatch()
		"event":
			var pending: Array = model.pending_hara_max_events()
			if not pending.is_empty(): _play_hara_max_event_queue(pending, 0, _show_base)
			else: _show_base()
		_:
			var stage_id := String(objective.get("stageId", ""))
			if not stage_id.is_empty() and model.stage_is_available(stage_id): _show_stage(stage_id)
			else: _show_map()


func _show_notice(copy: String) -> void:
	message_label.text = copy
	var overlay := CanvasLayer.new()
	overlay.layer = 30
	add_child(overlay)
	var panel := PanelContainer.new()
	panel.position = Vector2(320, 18)
	panel.custom_minimum_size = Vector2(640, 48)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", GAME_UI.panel(Color("283624f5")))
	overlay.add_child(panel)
	var caption := _label(copy, 18, COLORS.text)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(caption)
	get_tree().create_timer(2.8).timeout.connect(func(): overlay.queue_free())


func _dock_continue(caption: String, action: Callable) -> void:
	_hide_base_footer_navigation()
	footer_panel.visible = true
	message_label.visible = false
	footer_panel.custom_minimum_size.y = 58
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	footer_panel.add_child(row)
	footer_navigation = row
	var hint := _label("確認したら、物語の続きを。", 14, COLORS.muted)
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(hint)
	var button := _button(caption, action, true)
	button.custom_minimum_size = Vector2(320, 44)
	row.add_child(button)
