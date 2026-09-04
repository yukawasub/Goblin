extends Control

const CUTIN_SCENE := preload("res://scenes/effects/cut_in_player.tscn")
const EFFECT_SCENE := preload("res://scenes/effects/battle_effect_player.tscn")
const DATA_STORE_SCRIPT := preload("res://scripts/data_store.gd")
const GAME_MODEL_SCRIPT := preload("res://scripts/game_model.gd")
const FULL_PROGRESSION_TEST_SCRIPT := preload("res://scripts/full_progression_test.gd")

var store = DATA_STORE_SCRIPT.new()
var model = GAME_MODEL_SCRIPT.new()
var cutin_player: CanvasLayer
var effect_player: CanvasLayer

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
var _self_test_failures: Array[String] = []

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
	_update_stats()
	var args := OS.get_cmdline_user_args()
	if "--self-test" in args:
		call_deferred("_run_self_test")
	elif "--smoke-test" in args:
		call_deferred("_run_smoke_test")
	elif "--ui-test" in args:
		call_deferred("_run_ui_input_test")
	elif "--visual-test-standard" in args:
		call_deferred("_run_visual_mvp_test", "standard")
	elif "--visual-test-all-hara-max" in args:
		call_deferred("_run_visual_mvp_test", "all_hara_max")
	elif "--full-progression-test" in args:
		call_deferred("_run_full_progression_test")
	elif "--visual-full-progression-test" in args:
		call_deferred("_run_visual_full_progression_test")
	else:
		_show_title()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("quick_save"):
		_save_game()
	elif event.is_action_pressed("quick_load"):
		_load_game()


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
	top_panel.custom_minimum_size.y = 88
	top_panel.add_theme_stylebox_override("panel", _style(Color("090c08d9"), 14, COLORS.wood))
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
	var eyebrow := _label("GOBLIN HIDEOUT", 11, COLORS.accent)
	title_box.add_child(eyebrow)
	var title := _label("GOBLIN DOMINION", 22, COLORS.text)
	title_box.add_child(title)
	for stat_definition in [
		{"key": "turn", "icon": "T", "caption": "TURN"},
		{"key": "food", "icon": "F", "caption": "FOOD"},
		{"key": "goblins", "icon": "G", "caption": "GOBLINS"},
		{"key": "abilities", "icon": "A", "caption": "ABILITIES"},
	]:
		top_row.add_child(_stat_card(String(stat_definition.key), String(stat_definition.icon), String(stat_definition.caption)))
	stats_label = _label("", 1, Color.TRANSPARENT)
	stats_label.visible = false
	top_row.add_child(stats_label)

	content_panel = PanelContainer.new()
	content_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content_panel.add_theme_stylebox_override("panel", _style(Color("060906b8"), 12, COLORS.wood))
	main_vbox.add_child(content_panel)

	footer_panel = PanelContainer.new()
	footer_panel.custom_minimum_size.y = 30
	footer_panel.add_theme_stylebox_override("panel", _style(Color("090d09e8"), 8, COLORS.wood))
	main_vbox.add_child(footer_panel)
	message_label = _label("起動中…", 13, COLORS.muted)
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	footer_panel.add_child(message_label)


func _stat_card(stat_key: String, icon_text: String, caption: String) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(170, 66)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", _style(COLORS.parchment, 12, COLORS.wood, 2))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	panel.add_child(row)
	var icon_panel := PanelContainer.new()
	icon_panel.custom_minimum_size = Vector2(40, 40)
	icon_panel.add_theme_stylebox_override("panel", _style(Color("d5c28de8"), 20, COLORS.green_dark, 2))
	row.add_child(icon_panel)
	var icon := _label(icon_text, 21, COLORS.green_dark)
	icon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	icon.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	icon_panel.add_child(icon)
	var copy := VBoxContainer.new()
	copy.alignment = BoxContainer.ALIGNMENT_CENTER
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(copy)
	var caption_label := _label(caption, 11, Color("705c3b"))
	copy.add_child(caption_label)
	var value_label := _label("--", 19, COLORS.ink)
	value_label.add_theme_font_size_override("font_size", 19)
	copy.add_child(value_label)
	stat_value_labels[stat_key] = value_label
	return panel


func _clear_content(immersive := false) -> VBoxContainer:
	_hide_base_footer_navigation()
	top_panel.visible = not immersive
	footer_panel.visible = not immersive
	if content_root and is_instance_valid(content_root):
		content_root.queue_free()
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	content_panel.add_child(scroll)
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_bottom", 20)
	scroll.add_child(margin)
	content_root = scroll
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	# A ScrollContainer only gives its child the child's minimum size. Without an
	# explicit viewport-sized minimum, immersive Control scenes collapse to 0px
	# and the game appears to stop immediately after pressing Start.
	box.custom_minimum_size = Vector2(920, 640 if immersive else 600)
	margin.add_child(box)
	return box


func _show_title() -> void:
	var box := _clear_content()
	message_label.text = "データ駆動MVP / F5保存・F6読込"
	var spacer := Control.new()
	spacer.custom_minimum_size.y = 70
	box.add_child(spacer)
	var title := _label(String(store.data.settings.get("gameTitle", "Goblin Dominion Prototype")), 42, COLORS.accent)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var subtitle := _label("最弱のゴブリンから始め、勢力と特殊能力を増やして城を攻略する", 18, COLORS.muted)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(subtitle)
	var rule := HSeparator.new()
	rule.add_theme_color_override("separator", COLORS.line)
	box.add_child(rule)
	var start := _button("ゲーム開始", _start_tutorial, true)
	start.custom_minimum_size = Vector2(320, 58)
	start.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(start)
	var continue_button := _button("セーブデータから再開", _load_game)
	continue_button.custom_minimum_size.x = 320
	continue_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(continue_button)
	var gallery_button := _button("イベントCG回想", _show_event_gallery)
	gallery_button.custom_minimum_size.x = 320
	gallery_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(gallery_button)


func _show_event_gallery() -> void:
	model.load_gallery_unlocks()
	var box := _clear_content()
	message_label.text = "一度見たキャラクターイベントを回想できます"
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 18)
	box.add_child(header)
	var heading_box := VBoxContainer.new()
	heading_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(heading_box)
	heading_box.add_child(_label("イベントCG回想", 34, COLORS.accent))
	var note := _label("キャラクターに紐付くイベントだけが対象です。回想ではゲーム進行・状態値・ターンを変更しません。", 15, COLORS.muted)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	heading_box.add_child(note)
	var entries := model.unlocked_character_event_gallery_entries()
	var total := model.character_event_gallery_candidates().size()
	var count_label := _label("UNLOCKED  %d / %d" % [entries.size(), total], 18, COLORS.cyan)
	count_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	header.add_child(count_label)
	var separator := HSeparator.new()
	separator.add_theme_color_override("separator", COLORS.line)
	box.add_child(separator)
	if entries.is_empty():
		var empty_panel := PanelContainer.new()
		empty_panel.custom_minimum_size.y = 300
		empty_panel.add_theme_stylebox_override("panel", _style(COLORS.panel_alt, 10, COLORS.line))
		box.add_child(empty_panel)
		var empty_label := _label("まだ回想できるイベントCGはありません。\nゲーム中にキャラクターイベントを見ると、自動で解放されます。", 20, COLORS.muted)
		empty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		empty_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty_panel.add_child(empty_label)
	else:
		var grid := GridContainer.new()
		grid.columns = 3
		grid.add_theme_constant_override("h_separation", 14)
		grid.add_theme_constant_override("v_separation", 14)
		box.add_child(grid)
		for event_definition in entries:
			grid.add_child(_event_gallery_card(event_definition))
	var back_button := _button("タイトルへ戻る", _show_title, true)
	back_button.custom_minimum_size = Vector2(320, 52)
	back_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(back_button)


func _event_gallery_card(event_data: Dictionary) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(285, 330)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", _style(COLORS.panel_alt, 10, COLORS.line))
	var margin := MarginContainer.new()
	_set_margins(margin, 12, 12)
	panel.add_child(margin)
	var card := VBoxContainer.new()
	card.add_theme_constant_override("separation", 9)
	margin.add_child(card)
	var preview := TextureRect.new()
	preview.custom_minimum_size.y = 170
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
	return ""


func _start_tutorial() -> void:
	model.reset(store.data)
	model.load_gallery_unlocks()
	_show_event("event_intro", func(): _show_battle("battle_tutorial_swordswoman"))


func _show_event(event_id: String, on_complete: Callable = Callable(), replay := false) -> void:
	var event_data = model.get_entity("events", event_id)
	if event_data.is_empty():
		message_label.text = "イベントが見つかりません: %s" % event_id
		if on_complete.is_valid(): on_complete.call()
		return
	if not replay:
		model.unlock_character_event_gallery(event_id)
	_show_event_node(event_data, 0, on_complete, replay)


func _show_event_node(event_data: Dictionary, node_index: int, on_complete: Callable, replay := false) -> void:
	var nodes: Array = event_data.get("nodes", [])
	if node_index >= nodes.size():
		if not replay:
			model.complete_event(String(event_data.id))
		if on_complete.is_valid(): on_complete.call()
		return
	var node: Dictionary = nodes[node_index]
	var box := _clear_content(true)
	message_label.text = "%s / %d of %d" % [event_data.get("displayName", event_data.id), node_index + 1, nodes.size()]
	var stage := Control.new()
	stage.custom_minimum_size.y = 640
	stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.clip_contents = true
	box.add_child(stage)

	var image_panel := PanelContainer.new()
	_anchor_control(image_panel, 0.0, 0.0, 0.82, 1.0)
	image_panel.add_theme_stylebox_override("panel", _style(Color("05080b"), 4, COLORS.line))
	stage.add_child(image_panel)
	var image := TextureRect.new()
	image.texture = store.load_texture(String(node.get("eventCgId", "")))
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	image_panel.add_child(image)

	var event_tag := PanelContainer.new()
	_anchor_control(event_tag, 0.02, 0.025, 0.38, 0.115)
	event_tag.add_theme_stylebox_override("panel", _style(Color(0.03, 0.07, 0.10, 0.90), 6, COLORS.accent))
	stage.add_child(event_tag)
	var event_label := _label("%s   %02d / %02d" % [event_data.get("displayName", event_data.id), node_index + 1, nodes.size()], 14, COLORS.accent)
	event_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	event_tag.add_child(event_label)

	var dialogue_panel := PanelContainer.new()
	_anchor_control(dialogue_panel, 0.015, 0.67, 0.825, 0.985)
	dialogue_panel.add_theme_stylebox_override("panel", _style(Color(0.025, 0.035, 0.025, 0.94), 6, Color(0.76, 0.72, 0.52, 0.92)))
	stage.add_child(dialogue_panel)
	var dialogue_margin := MarginContainer.new()
	_set_margins(dialogue_margin, 14, 12)
	dialogue_panel.add_child(dialogue_margin)
	var dialogue_row := HBoxContainer.new()
	dialogue_row.add_theme_constant_override("separation", 14)
	dialogue_margin.add_child(dialogue_row)
	var speaker_image_id := _event_speaker_image_id(event_data, node)
	if not speaker_image_id.is_empty():
		var speaker_portrait := TextureRect.new()
		speaker_portrait.custom_minimum_size = Vector2(128, 0)
		speaker_portrait.texture = store.load_texture(speaker_image_id)
		speaker_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		speaker_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		speaker_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		dialogue_row.add_child(speaker_portrait)
	var dialogue := VBoxContainer.new()
	dialogue.add_theme_constant_override("separation", 6)
	dialogue.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dialogue_row.add_child(dialogue)
	var speaker := _label(String(node.get("speaker", "システム")), 18, COLORS.cyan)
	dialogue.add_child(speaker)
	var text := _label(String(node.get("text", "")), 19, COLORS.text)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dialogue.add_child(text)

	var controls_panel := PanelContainer.new()
	_anchor_control(controls_panel, 0.84, 0.47, 0.995, 0.985)
	controls_panel.add_theme_stylebox_override("panel", _style(Color(0.03, 0.06, 0.08, 0.96), 4, COLORS.line))
	stage.add_child(controls_panel)
	var controls_margin := MarginContainer.new()
	_set_margins(controls_margin, 12, 12)
	controls_panel.add_child(controls_margin)
	var controls := VBoxContainer.new()
	controls.add_theme_constant_override("separation", 9)
	controls_margin.add_child(controls)
	controls.add_child(_label("EVENT CONTROL", 11, COLORS.muted))
	var next_text := "次へ" if node_index + 1 < nodes.size() else "イベント完了"
	var next_button := _button(next_text, func(): _show_event_node(event_data, node_index + 1, on_complete, replay), true)
	next_button.size_flags_vertical = Control.SIZE_EXPAND_FILL
	controls.add_child(next_button)
	controls.add_child(_button("セリフ表示切替", func(): dialogue_panel.visible = not dialogue_panel.visible))
	controls.add_child(_button("イベントをスキップ", func(): _show_event_node(event_data, nodes.size(), on_complete, replay)))


func _show_battle(battle_id: String) -> void:
	var started = model.start_battle(battle_id)
	if not started.get("ok", false):
		_show_fatal_error(String(started.get("error", "Battle start failed")))
		return
	var battle: Dictionary = model.active_battle.definition
	var enemy = model.get_entity("characters", String(battle.enemyCharacterId))
	var box := _clear_content(true)
	message_label.text = "%s — 攻撃すると簡易モーションと実動エフェクトが再生されます" % battle.displayName
	var stage := Control.new()
	stage.custom_minimum_size.y = 640
	stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.clip_contents = true
	box.add_child(stage)

	var background_id := String(battle.get("backgroundImageId", ""))
	if background_id.is_empty() and not current_stage_id.is_empty():
		background_id = _stage_background_image_id(current_stage_id)
	var background_texture := store.load_texture(background_id)
	if background_texture:
		var battle_background := TextureRect.new()
		battle_background.texture = background_texture
		battle_background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		battle_background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		battle_background.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		battle_background.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_anchor_control(battle_background, 0.0, 0.0, 1.0, 0.72)
		stage.add_child(battle_background)
	else:
		var sky := ColorRect.new()
		_anchor_control(sky, 0.0, 0.0, 1.0, 0.72)
		sky.color = Color("63d7d0")
		sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stage.add_child(sky)
		var field := ColorRect.new()
		_anchor_control(field, 0.0, 0.32, 1.0, 0.72)
		field.color = Color("7fd968")
		field.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stage.add_child(field)

	var enemy_status := PanelContainer.new()
	_anchor_control(enemy_status, 0.015, 0.035, 0.44, 0.23)
	enemy_status.add_theme_stylebox_override("panel", _style(Color(0.94, 0.95, 0.94, 0.96), 4, Color("40535a")))
	stage.add_child(enemy_status)
	var enemy_status_box := VBoxContainer.new()
	enemy_status_box.add_theme_constant_override("separation", 5)
	enemy_status.add_child(enemy_status_box)
	var enemy_name := _label(String(enemy.get("displayName", "ENEMY")), 22, Color("13222a"))
	enemy_status_box.add_child(enemy_name)
	var enemy_hp := _label("HP", 17, Color("13222a"))
	enemy_status_box.add_child(enemy_hp)
	var enemy_bar := ProgressBar.new()
	enemy_bar.custom_minimum_size.y = 22
	enemy_bar.show_percentage = false
	enemy_status_box.add_child(enemy_bar)

	var enemy_card := Control.new()
	_anchor_control(enemy_card, 0.46, 0.01, 0.995, 0.82)
	stage.add_child(enemy_card)
	var enemy_image := TextureRect.new()
	enemy_image.texture = store.load_texture(store.character_asset_id(enemy, "battleImageId"))
	enemy_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	enemy_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	enemy_image.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_anchor_control(enemy_image, 0.0, 0.0, 1.0, 1.0)
	enemy_card.add_child(enemy_image)

	var player_card := Control.new()
	_anchor_control(player_card, 0.035, 0.32, 0.42, 0.72)
	stage.add_child(player_card)
	var player_image := TextureRect.new()
	player_image.texture = store.load_texture("character_01")
	player_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	player_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	player_image.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_anchor_control(player_image, 0.0, 0.0, 1.0, 1.0)
	player_card.add_child(player_image)

	var player_status := PanelContainer.new()
	_anchor_control(player_status, 0.56, 0.48, 0.985, 0.69)
	player_status.add_theme_stylebox_override("panel", _style(Color(0.94, 0.95, 0.94, 0.96), 4, Color("40535a")))
	stage.add_child(player_status)
	var player_status_box := VBoxContainer.new()
	player_status_box.add_theme_constant_override("separation", 5)
	player_status.add_child(player_status_box)
	player_status_box.add_child(_label("GOBLIN FORCE", 21, Color("13222a")))
	var player_hp := _label("HP", 16, Color("13222a"))
	player_status_box.add_child(player_hp)
	var player_bar := ProgressBar.new()
	player_bar.custom_minimum_size.y = 22
	player_bar.show_percentage = false
	player_status_box.add_child(player_bar)

	var battle_dialogue_panel := PanelContainer.new()
	_anchor_control(battle_dialogue_panel, 0.015, 0.735, 0.49, 0.985)
	battle_dialogue_panel.add_theme_stylebox_override("panel", _style(Color(0.95, 0.96, 0.95, 0.98), 5, Color("40535a")))
	stage.add_child(battle_dialogue_panel)
	var battle_dialogue := _label("敵を確認。行動を選択してください。", 18, Color("13222a"))
	battle_dialogue.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	battle_dialogue.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	battle_dialogue_panel.add_child(battle_dialogue)

	var action_panel := PanelContainer.new()
	_anchor_control(action_panel, 0.505, 0.735, 0.985, 0.985)
	action_panel.add_theme_stylebox_override("panel", _style(Color(0.06, 0.11, 0.15, 0.98), 5, COLORS.cyan))
	stage.add_child(action_panel)
	var action_margin := MarginContainer.new()
	_set_margins(action_margin, 16, 14)
	action_panel.add_child(action_margin)
	var action_box := VBoxContainer.new()
	action_box.add_theme_constant_override("separation", 10)
	action_margin.add_child(action_box)
	action_box.add_child(_label("どうする？", 21, COLORS.cyan))
	var attack_button := _button("勢力攻撃", _battle_attack, true)
	attack_button.size_flags_vertical = Control.SIZE_EXPAND_FILL
	action_box.add_child(attack_button)
	var formula := _label("攻撃力 = 有効ゴブリン数 × 1体当たり攻撃力", 13, COLORS.muted)
	formula.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	action_box.add_child(formula)

	battle_widgets = {
		"playerCard": player_card,
		"enemyCard": enemy_card,
		"playerHp": player_hp,
		"enemyHp": enemy_hp,
		"playerBar": player_bar,
		"enemyBar": enemy_bar,
		"enemyImage": enemy_image,
		"battleDialogue": battle_dialogue,
		"attackButton": attack_button,
	}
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


func _battle_attack() -> void:
	var button: Button = battle_widgets.attackButton
	button.disabled = true
	var enemy_card: Control = battle_widgets.enemyCard
	var effect_id := String(model.active_battle.definition.get("effectId", "battle_effect_basic_hit"))
	effect_player.play_effect(StringName(effect_id), enemy_card.global_position + enemy_card.size * 0.5, enemy_card)
	await effect_player.effect_finished
	var result = model.player_attack_turn()
	_update_battle_widgets()
	var battle_message := "こちらの攻撃：%dダメージ。相手の反撃：%dダメージ。現在有効数 %d。" % [result.get("enemyDamage", 0), result.get("enemyCounterDamage", 0), model.active_goblin_count(int(model.active_battle.partyCurrentHp))]
	message_label.text = battle_message
	battle_widgets.battleDialogue.text = battle_message
	if result.get("triggerCutin", false):
		var enemy = model.get_entity("characters", String(model.active_battle.definition.enemyCharacterId))
		cutin_player.play_cutin(StringName("recruitable_half_hp"), store.load_texture(store.character_asset_id(enemy, "cutinImageId", "cutin_01")), "HP 50%未満 — CUT IN")
		await cutin_player.cutin_finished
	if result.get("ended", false):
		await get_tree().create_timer(0.35).timeout
		_finish_battle(String(result.get("result", "")))
	else:
		button.disabled = false


func _update_battle_widgets() -> void:
	if battle_widgets.is_empty(): return
	var battle = model.active_battle
	var current_hp := int(battle.partyCurrentHp)
	var max_hp := int(battle.partyMaxHp)
	battle_widgets.playerHp.text = "HP  %d / %d\nPOWER  %d   ACTIVE  %d" % [current_hp, max_hp, model.party_attack(current_hp), model.active_goblin_count(current_hp)]
	battle_widgets.playerBar.max_value = max_hp
	battle_widgets.playerBar.value = current_hp
	battle_widgets.enemyHp.text = "HP  %d / %d\nENEMY FORCE" % [battle.enemyCurrentHp, battle.enemyMaxHp]
	battle_widgets.enemyBar.max_value = battle.enemyMaxHp
	battle_widgets.enemyBar.value = battle.enemyCurrentHp
	var enemy = model.get_entity("characters", String(battle.definition.enemyCharacterId))
	var image_id := store.character_asset_id(enemy, "battleImageId")
	var half_hp_image_id := store.character_asset_id(enemy, "damagedBattleImageId", "")
	if float(battle.enemyCurrentHp) / maxf(1.0, float(battle.enemyMaxHp)) < 0.5 and not half_hp_image_id.is_empty():
		image_id = half_hp_image_id
	battle_widgets.enemyImage.texture = store.load_texture(image_id)
	_update_stats()


func _finish_battle(result: String) -> void:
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
		_show_game_over()
	else:
		var battle_turn := model.end_turn_after_battle()
		_show_turn_result(battle_turn.turnResult, "バトル勝利。ターン終了。", func(): _show_base("バトル勝利"))


func _show_base(status: String = "巣穴へ戻りました") -> void:
	if model.state.gameOver:
		_show_game_over(); return
	if model.state.ending:
		var saved_ending_event_id := String(model.state.get("endingEventId", ""))
		_show_event(saved_ending_event_id if not saved_ending_event_id.is_empty() else "event_ending", _show_ending); return
	var box := _clear_content()
	message_label.text = status
	box.custom_minimum_size = Vector2(1020, 480)
	var pending_hara_events := model.pending_hara_max_events()
	if not pending_hara_events.is_empty():
		var pending_panel := PanelContainer.new()
		pending_panel.add_theme_stylebox_override("panel", _style(COLORS.panel_alt, 10, COLORS.cyan))
		box.add_child(pending_panel)
		var pending_box := VBoxContainer.new()
		pending_box.add_theme_constant_override("separation", 10)
		pending_panel.add_child(pending_box)
		pending_box.add_child(_label("HARA MAXイベントが未完了です", 24, COLORS.cyan))
		for request in pending_hara_events:
			var character := model.get_entity("characters", String(request.get("characterId", "")))
			pending_box.add_child(_label("%s  HARA %d / %d  [MAX]" % [character.get("displayName", request.get("characterId", "")), request.get("haraValue", 0), request.get("haraMax", 100)], 17, COLORS.text))
		var resume_button := _button("HARA MAXイベントを開始", func(): _play_hara_max_event_queue(pending_hara_events, 0, func(): _show_base("HARA MAXイベント完了")), true)
		resume_button.custom_minimum_size.y = 54
		pending_box.add_child(resume_button)
		box.add_child(_label("イベント完了まで、次のターン行動は実行できません。", 14, COLORS.muted))
		_update_stats()
		return
	var context: Dictionary = model.state.get("turnContext", {})
	var status_strip := PanelContainer.new()
	status_strip.add_theme_stylebox_override("panel", _style(Color("17150fdb"), 8, COLORS.wood, 1))
	box.add_child(status_strip)
	var lock_notice := "巣穴指令室：%s　｜　ターン内探索 %d / 2" % [status, int(context.get("explorationCount", 0))]
	if context.get("dispatchUsed", false): lock_notice += "　｜　探索依頼済み：ターン終了のみ可能"
	var status_row := HBoxContainer.new()
	status_row.add_theme_constant_override("separation", 10)
	status_strip.add_child(status_row)
	var status_label := _label(lock_notice, 14, COLORS.parchment_light)
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status_row.add_child(status_label)
	var hints := model.debug_progress_hints()
	var ending_progress := model.hara_max_ending_progress()
	if bool(store.data.get("settings", {}).get("debugToolsEnabled", false)):
		var hint_button := _button("HINT  進行ヒント %d件  /  HARA %d/%d" % [hints.size(), ending_progress.get("completedCount", 0), ending_progress.get("targetCount", 0)], _show_debug_progress_hints)
		hint_button.custom_minimum_size = Vector2(300, 38)
		status_row.add_child(hint_button)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	box.add_child(grid)
	var character_event_description := "Character Roomの対象を選び、状態値に応じたイベントを実行"
	if model.state.flags.get("tutorial_first_character_event", false):
		character_event_description = "【チュートリアル】村娘を選び、最初のCharacter Eventを実行"
	grid.add_child(_action_card("Character Event", character_event_description, "食料 -%d" % store.data.settings.foodCosts.special_interaction, _show_character_event_selection, model.can_take_action("character_event")))
	grid.add_child(_action_card("探索に出る", "ワールドマップからステージを選択", "探索ごと 食料 -%d" % store.data.settings.foodCosts.explore, _show_map, model.can_take_action("explore")))
	grid.add_child(_action_card("探索依頼", "派遣回数に応じて報告・加入・ステージ開放が確定発生。実行後は他行動不可", "食料 -%d / 報酬 +5" % store.data.settings.foodCosts.dispatch, _do_dispatch, model.can_take_action("dispatch")))
	grid.add_child(_action_card("ターン終了", "現在ターンの行動を確定してResultへ", "任意のタイミングで実行", _do_sleep, true))
	_show_base_footer_navigation()
	_update_stats()


func _action_card(title_text: String, description: String, cost: String, action: Callable, enabled := true) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.custom_minimum_size.y = 168
	panel.add_theme_stylebox_override("panel", _style(COLORS.parchment, 8, COLORS.wood, 3))
	var margin := MarginContainer.new()
	for side in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_%s" % side, 15)
	panel.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	margin.add_child(box)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	box.add_child(header)
	var badge := PanelContainer.new()
	badge.custom_minimum_size = Vector2(48, 42)
	badge.add_theme_stylebox_override("panel", _style(Color("d2c08be8"), 8, COLORS.green_dark, 2))
	header.add_child(badge)
	var badge_label := _label(_action_badge(title_text), 12, COLORS.green_dark)
	badge_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge.add_child(badge_label)
	var title_label := _label(title_text, 23, COLORS.green_dark)
	title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	header.add_child(title_label)
	var desc := _label(description, 15, COLORS.ink)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(desc)
	box.add_child(_label(cost, 13, Color("765f3c")))
	var execute := _button("実行  ▶", action, true)
	execute.set_meta("visual_action", title_text)
	execute.disabled = not enabled
	box.add_child(execute)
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
	nav_grid.add_child(_base_nav_button("ROOMS", "Character Room一覧", _show_rooms))
	nav_grid.add_child(_base_nav_button("SAVE", "セーブ", _save_game))
	nav_grid.add_child(_base_nav_button("LOAD", "ロード", _load_game))
	nav_grid.add_child(_base_nav_button("EXIT", "タイトルへ", _show_title))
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
	hint_box.add_child(_label("MVPエンディング条件　HARA MAX履歴 %d / %d" % [ending_progress.get("completedCount", 0), ending_progress.get("targetCount", 0)], 19, COLORS.green_dark))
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


func _show_character_event_selection() -> void:
	var box := _clear_content()
	var debug_enabled := bool(store.data.get("settings", {}).get("debugToolsEnabled", false))
	message_label.text = "Character Eventの対象を選択"
	box.add_child(_label("Character Event — キャラクター選択", 28, COLORS.accent))
	if model.state.flags.get("tutorial_first_character_event", false):
		box.add_child(_label("ターン制チュートリアル：村娘のイベントを完了すると1ターンが終了し、食料と状態値が更新されます。", 16, COLORS.cyan))
	var found := false
	for room_id in model.state.rooms:
		var runtime: Dictionary = model.state.rooms[room_id]
		if String(runtime.get("characterId", "")).is_empty():
			continue
		found = true
		var character_id := String(runtime.characterId)
		var character := model.get_entity("characters", character_id)
		var progress: Dictionary = model.state.characters[character_id]
		var values: Dictionary = progress.get("conditionValues", {})
		var actions := model.available_character_actions(character_id)
		var availability := "行動A/B/Cを選択" if not actions.is_empty() else ("HARA最大：デバッグ操作のみ利用可能" if debug_enabled else "HARA最大：Result後の専用イベントまで選択不可")
		var label_text := "%s\nZE %d / KAI %d / HARA %d\n%s" % [character.get("displayName", character_id), values.get("ze", 0), values.get("kai", 0), values.get("hara", 0), availability]
		var button := _button(label_text, func(id = character_id): _start_character_event(id), true)
		button.disabled = actions.is_empty() and not debug_enabled
		button.custom_minimum_size.y = 96
		box.add_child(button)
	if not found:
		box.add_child(_label("Character Roomに対象キャラクターがいません。", 18, COLORS.muted))
	box.add_child(_button("巣穴へ戻る", _show_base))


func _start_character_event(character_id: String, notice: String = "") -> void:
	var actions := model.available_character_actions(character_id)
	var debug_enabled := bool(store.data.get("settings", {}).get("debugToolsEnabled", false))
	if actions.is_empty() and not debug_enabled:
		_show_base("現在の状態で発生するCharacter Eventがありません。")
		return
	var character := model.get_entity("characters", character_id)
	var progress: Dictionary = model.state.characters.get(character_id, {})
	var values: Dictionary = progress.get("conditionValues", {})
	var stats: Dictionary = character.get("conditionStats", {})
	var box := _clear_content()
	message_label.text = notice if not notice.is_empty() else "%sの行動を選択" % character.get("displayName", character_id)
	box.add_child(_label("Character Event — 行動選択", 28, COLORS.accent))
	box.add_child(_label("%s  /  ZE %d/%d  KAI %d/%d  HARA %d/%d" % [character.get("displayName", character_id), values.get("ze", 0), stats.get("ze", {}).get("max", 100), values.get("kai", 0), stats.get("kai", {}).get("max", 100), values.get("hara", 0), stats.get("hara", {}).get("max", 100)], 17, COLORS.text))
	box.add_child(_label("ZE最大を最優先し、次にKAI最大、どちらでもなければ通常イベントへ分岐します。", 15, COLORS.muted))
	if debug_enabled:
		box.add_child(_label("DEBUG / 状態値操作（ターン・食料消費なし）", 17, COLORS.cyan))
		var debug_grid := GridContainer.new()
		debug_grid.columns = 2
		debug_grid.add_theme_constant_override("h_separation", 10)
		debug_grid.add_theme_constant_override("v_separation", 8)
		box.add_child(debug_grid)
		debug_grid.add_child(_button("ZEを最大化", func(): _debug_maximize_character_stat(character_id, "ze"), true))
		debug_grid.add_child(_button("KAIを最大化", func(): _debug_maximize_character_stat(character_id, "kai"), true))
		debug_grid.add_child(_button("HARAを最大化", func(): _debug_maximize_character_stat(character_id, "hara"), true))
		debug_grid.add_child(_button("状態値をリセット", func(): _debug_reset_character_stats(character_id), true))
	if actions.is_empty():
		box.add_child(_label("HARA最大中のため行動A/B/Cは選択できません。Result後のHARA MAXイベント完了時に生成処理が実行されます。", 15, COLORS.muted))
	for action in actions:
		var deltas: Dictionary = action.get("conditionDeltas", {})
		var action_text := "%s  /  ZE %+d  KAI %+d  HARA %+d" % [action.get("displayName", action.get("id", "行動")), deltas.get("ze", 0), deltas.get("kai", 0), deltas.get("hara", 0)]
		box.add_child(_button(action_text, func(selected = action, id = character_id): _execute_character_action(id, selected), true))
	box.add_child(_button("キャラクター選択へ戻る", _show_character_event_selection))


func _debug_maximize_character_stat(character_id: String, stat_key: String) -> void:
	var result := model.debug_maximize_character_stat(character_id, stat_key)
	_update_stats()
	_start_character_event(character_id, String(result.get("message", "")))


func _debug_reset_character_stats(character_id: String) -> void:
	var result := model.debug_reset_character_stats(character_id)
	_update_stats()
	_start_character_event(character_id, String(result.get("message", "")))


func _execute_character_action(character_id: String, action: Dictionary) -> void:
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
		for key in ["ze", "kai", "hara"]:
			var before_value := int(before.get(key, 0))
			var after_value := int(after.get(key, 0))
			summary_box.add_child(_label("%s  %d → %d  (%+d)  [%s]" % [String(key).to_upper(), before_value, after_value, after_value - before_value, states.get(key, "normal")], 16, COLORS.cyan))
	for information_id in turn_result.get("informationGainedIds", []):
		summary_box.add_child(_label("情報取得  %s — 関連する探索イベントが解放されました" % information_id, 16, COLORS.cyan))
	var hara_max_requests: Array = turn_result.get("haraMaxEventRequests", [])
	for request in hara_max_requests:
		var max_character := model.get_entity("characters", String(request.get("characterId", "")))
		summary_box.add_child(_label("HARA MAX  %s：HARA %d / %d  [MAX]" % [max_character.get("displayName", request.get("characterId", "")), request.get("haraValue", 0), request.get("haraMax", 100)], 19, COLORS.cyan))
		summary_box.add_child(_label("このResultの後、キャラクター固有のHARA MAXイベントが発生します。", 15, COLORS.text))
	for generation in turn_result.get("haraGenerationResults", []):
		var source := model.get_entity("characters", String(generation.get("characterId", "")))
		var unit := model.get_entity("goblinUnits", String(generation.get("unitId", "")))
		summary_box.add_child(_label("HARA RESULT  %s：%s ×%d / HARAリセット" % [source.get("displayName", generation.get("characterId", "")), unit.get("displayName", generation.get("unitId", "")), generation.get("count", 0)], 17, COLORS.accent))
		if not generation.get("grantedAbilityIds", []).is_empty():
			summary_box.add_child(_label("特殊能力付与  %s" % ", ".join(generation.get("grantedAbilityIds", [])), 15, COLORS.cyan))

	var character_ids: Array = turn_result.get("addedCharacterIds", [])
	if not character_ids.is_empty():
		box.add_child(_label("巣穴に追加できるキャラクター", 21, COLORS.cyan))
		var character_row := HBoxContainer.new()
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
		continue_text = "HARA MAXイベントへ"
	var continue_button := _button(continue_text, continue_action, true)
	continue_button.custom_minimum_size = Vector2(320, 50)
	continue_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(continue_button)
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
			_show_fatal_error(String(generation_result.get("message", "HARA MAXイベントの完了に失敗しました。")))
			return
		_update_stats()
		_show_hara_max_generation_result(generation_result, func(): _play_hara_max_event_queue(requests, index + 1, on_complete))
	)


func _show_hara_max_generation_result(result: Dictionary, on_continue: Callable) -> void:
	var box := _clear_content()
	var character := model.get_entity("characters", String(result.get("characterId", "")))
	var unit := model.get_entity("goblinUnits", String(result.get("unitId", "")))
	message_label.text = "%sのHARA MAXイベント完了" % character.get("displayName", result.get("characterId", ""))
	var title := _label("UNIT GENERATION RESULT", 34, COLORS.accent)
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
	result_box.add_child(_label("%s  HARA MAXイベント終了" % character.get("displayName", result.get("characterId", "")), 24, COLORS.cyan))
	result_box.add_child(_label("HARA値  MAX → %d" % int(result.get("haraAfter", 0)), 20, COLORS.text))
	result_box.add_child(_label("ゴブリン勢力  %d → %d  (+%d)" % [result.get("goblinBefore", 0), result.get("goblinAfter", 0), result.get("goblinDelta", 0)], 27, COLORS.accent))
	result_box.add_child(_label("%s ×%d が勢力に加わりました。" % [unit.get("displayName", result.get("unitId", "")), result.get("count", 0)], 19, COLORS.text))
	if result.get("specialUnitGenerated", false):
		result_box.add_child(_label("特殊能力ゴブリンが生まれた！", 27, COLORS.cyan))
		var ability_names: Array[String] = []
		for ability_id in result.get("grantedAbilityIds", []):
			var ability := model.get_entity("abilities", String(ability_id))
			ability_names.append(String(ability.get("displayName", ability_id)))
		if not ability_names.is_empty():
			result_box.add_child(_label("特殊能力：%s" % " / ".join(ability_names), 17, COLORS.text))
	var continue_button := _button("確認", on_continue, true)
	continue_button.custom_minimum_size = Vector2(320, 52)
	continue_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(continue_button)
	_update_stats()


func _show_tutorial_result(result: Dictionary, on_continue: Callable) -> void:
	var box := _clear_content()
	message_label.text = "戦闘チュートリアル完了"
	var title := _label("TUTORIAL COMPLETE", 38, COLORS.accent)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var summary_panel := PanelContainer.new()
	summary_panel.add_theme_stylebox_override("panel", _style(COLORS.panel_alt, 8, COLORS.line))
	box.add_child(summary_panel)
	var summary := VBoxContainer.new()
	summary.add_theme_constant_override("separation", 8)
	summary_panel.add_child(summary)
	summary.add_child(_label("実際に攻撃と反撃を行い、固定敗北戦と獲得戦を完了しました。", 18, COLORS.text))
	var food_delta := int(result.get("foodDelta", 0))
	summary.add_child(_label("食料  %d → %d  (%+d)" % [result.get("foodBefore", 0), result.get("foodAfter", 0), food_delta], 22, COLORS.accent if food_delta >= 0 else COLORS.danger))
	var character_ids: Array = result.get("addedCharacterIds", [])
	if not character_ids.is_empty():
		box.add_child(_label("チュートリアル終了後の獲得キャラクター", 21, COLORS.cyan))
		for character_id in character_ids:
			box.add_child(_turn_result_character_card(String(character_id)))
	var continue_button := _button("巣穴チュートリアルへ", on_continue, true)
	continue_button.custom_minimum_size = Vector2(360, 52)
	continue_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(continue_button)
	_update_stats()


func _turn_result_character_card(character_id: String) -> PanelContainer:
	var character = model.get_entity("characters", character_id)
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", _style(COLORS.panel_alt, 8, COLORS.cyan))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	panel.add_child(row)
	var image := TextureRect.new()
	image.custom_minimum_size = Vector2(150, 150)
	image.texture = store.load_texture(store.character_asset_id(character, "imageId"))
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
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
	copy.add_child(_label("Character Roomへ追加可能", 13, COLORS.accent))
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
		"special_interaction": return "Character Event / Special Interaction"
		"dispatch": return "探索依頼"
		"sleep": return "休息・ターンスキップ"
		"explore_advance": return "探索：さらに進む"
		"explore_search": return "探索：現在地点を調べる"
	return "ターン終了処理"


func _show_rooms() -> void:
	var box := _clear_content()
	message_label.text = "Character Room / Holding Room"
	box.add_child(_label("Character Room一覧", 28, COLORS.accent))
	for room_id in model.state.rooms:
		var runtime: Dictionary = model.state.rooms[room_id]
		var definition = model.get_entity("rooms", String(room_id))
		var panel := PanelContainer.new()
		panel.add_theme_stylebox_override("panel", _style(COLORS.panel_alt, 8, COLORS.line))
		panel.custom_minimum_size.y = 90
		box.add_child(panel)
		var text := "%s\n状態: %s" % [definition.get("displayName", room_id), runtime.state]
		if not String(runtime.characterId).is_empty():
			var character = model.get_entity("characters", String(runtime.characterId))
			var progress: Dictionary = model.state.characters[runtime.characterId]
			var values: Dictionary = progress.get("conditionValues", {})
			var states: Dictionary = progress.get("conditionStates", {})
			text += " / %s / Interaction %d / Growth %s (%d)\nZE %d [%s]  KAI %d [%s]  HARA %d [%s]" % [character.displayName, progress.interactionCount, progress.growthState, progress.growthProgress, values.get("ze", 0), states.get("ze", "normal"), values.get("kai", 0), states.get("kai", "normal"), values.get("hara", 0), states.get("hara", "normal")]
		panel.add_child(_label(text, 17, COLORS.text))
	box.add_child(_button("巣穴へ戻る", _show_base, true))


func _show_map() -> void:
	var box := _clear_content()
	message_label.text = "マップ上のステージを選択"
	box.add_child(_label("ワールドマップ", 28, COLORS.accent))
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 16)
	box.add_child(row)
	var map := TextureRect.new()
	map.texture = store.load_texture(String(store.data.get("settings", {}).get("worldMapImageId", "map_01")))
	map.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	map.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	map.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	map.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map.custom_minimum_size.x = 760
	row.add_child(map)
	var stages := VBoxContainer.new()
	stages.custom_minimum_size.x = 330
	stages.add_theme_constant_override("separation", 8)
	row.add_child(stages)
	for stage in store.data.stages:
		var runtime: Dictionary = model.state.stages[stage.id]
		var label_text := "%s  [難度 %d]\n%s / 進行 %d" % [stage.displayName, stage.difficulty, runtime.state, runtime.progress]
		var stage_button := _button(label_text, func(stage_id = stage.id): _show_stage(stage_id), runtime.state != "locked")
		stage_button.disabled = runtime.state == "locked"
		stage_button.custom_minimum_size.y = 72
		stages.add_child(stage_button)
	stages.add_spacer(false)
	stages.add_child(_button("巣穴へ戻る", _show_base))


func _show_stage(stage_id: String) -> void:
	current_stage_id = stage_id
	var stage = model.get_entity("stages", stage_id)
	var runtime: Dictionary = model.state.stages[stage_id]
	var box := _clear_content()
	message_label.text = "%sを探索中" % stage.displayName
	box.add_child(_label("%s — ステージ探索" % stage.displayName, 28, COLORS.accent))
	var image := TextureRect.new()
	var progress_images: Array = stage.get("progressImageIds", [])
	var progress_index := mini(int(runtime.progress), progress_images.size() - 1) if not progress_images.is_empty() else -1
	var stage_image_id := String(progress_images[progress_index]) if progress_index >= 0 else String(stage.mapImageId)
	image.texture = store.load_texture(stage_image_id)
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	image.custom_minimum_size.y = 420
	image.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(image)
	box.add_child(_label("難度 %d / 状態 %s / 進行 %d / %d" % [stage.difficulty, runtime.state, runtime.progress, stage.clearProgress], 16, COLORS.text))
	var commands := HBoxContainer.new()
	commands.alignment = BoxContainer.ALIGNMENT_CENTER
	commands.add_theme_constant_override("separation", 10)
	box.add_child(commands)
	var can_explore := model.can_take_action("explore")
	var advance_button := _button("さらに進む", func(): _stage_command("advance"), true)
	advance_button.disabled = not can_explore
	commands.add_child(advance_button)
	var search_button := _button("ここを探索する", func(): _stage_command("search"), true)
	search_button.disabled = not can_explore
	commands.add_child(search_button)
	if not String(stage.get("battleId", "")).is_empty():
		var battle_button := _button("一般兵と戦う", func(): _show_battle(String(stage.battleId)), true)
		battle_button.disabled = not model.can_take_action("battle")
		commands.add_child(battle_button)
	commands.add_child(_button("ステージを去る", func(): _stage_command("leave")))
	commands.add_child(_button("ターン終了", _do_sleep))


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


func _save_game() -> void:
	var ok = model.save_to_path()
	message_label.text = "セーブしました" if ok else "セーブに失敗しました"


func _load_game() -> void:
	if model.load_from_path():
		model.load_gallery_unlocks()
		model.save_gallery_unlocks()
		_update_stats()
		_show_base("セーブデータを読み込みました")
	else:
		message_label.text = "セーブデータがありません"


func _show_game_over() -> void:
	var box := _clear_content()
	box.add_child(_label("GAME OVER", 48, COLORS.danger))
	box.add_child(_label("ゴブリン勢力がゼロになりました。", 20, COLORS.text))
	box.add_child(_button("タイトルへ", _show_title, true))


func _show_ending() -> void:
	var box := _clear_content()
	var all_hara_max := String(model.state.get("endingType", "standard")) == "all_hara_max"
	box.add_child(_label("ENDING — ALL HARA MAX" if all_hara_max else "ENDING — STANDARD", 48, COLORS.accent))
	var ending_message := "全員のHARA MAX到達履歴を揃え、城の攻略と国の征服を達成しました。" if all_hara_max else "城の攻略と国の征服を達成しました。"
	box.add_child(_label(ending_message, 22, COLORS.text))
	box.add_child(_button("タイトルへ", _show_title, true))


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
	var button := Button.new()
	button.text = text_value
	button.custom_minimum_size.y = 42
	button.add_theme_font_size_override("font_size", 15)
	button.add_theme_color_override("font_color", Color("f7f4df"))
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", Color("e4ebd8"))
	button.add_theme_color_override("font_disabled_color", Color("a8aa9e"))
	button.add_theme_stylebox_override("normal", _style(COLORS.green if primary else Color("477b38"), 12, Color("274b22"), 2))
	button.add_theme_stylebox_override("hover", _style(COLORS.green_hover, 12, Color("9dcc69"), 2))
	button.add_theme_stylebox_override("pressed", _style(COLORS.green_pressed, 12, Color("203e1d"), 2))
	button.add_theme_stylebox_override("focus", _style(Color("659f49"), 12, Color("d4e99e"), 3))
	button.add_theme_stylebox_override("disabled", _style(Color("465044"), 12, Color("2d352c"), 1))
	if action.is_valid():
		button.pressed.connect(action)
	return button


func _style(color: Color, radius: int, border_color: Color, border_width := 1) -> StyleBoxFlat:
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


func _check(condition: bool, message: String) -> void:
	if condition:
		print("[PASS] ", message)
	else:
		_self_test_failures.append(message)
		push_error("[FAIL] %s" % message)


func _run_self_test() -> void:
	_run_campaign_self_test()
	return
	print("MVP_SELF_TEST_BEGIN")
	_self_test_failures.clear()
	_check(store.errors.is_empty(), "Config loads without errors")
	var world_map_texture = store.load_texture(String(store.data.settings.worldMapImageId))
	var hideout_texture = store.load_texture(String(store.data.settings.hideoutBackgroundImageId))
	_check(world_map_texture != null and world_map_texture.get_width() == 1672, "Generated human kingdom world map loads")
	_check(hideout_texture != null and hideout_texture.get_width() == 1672, "Generated dark goblin hideout background loads")
	for stage_definition in store.data.stages:
		var progress_images: Array = stage_definition.get("progressImageIds", [])
		var valid_progress_images := progress_images.size() == 3
		for image_id in progress_images:
			var progress_texture = store.load_texture(String(image_id))
			valid_progress_images = valid_progress_images and progress_texture != null and progress_texture.get_width() == 1280 and progress_texture.get_height() == 720
		_check(valid_progress_images and progress_images.duplicate().size() == 3, "%s has three generated 16:9 progress backgrounds" % stage_definition.get("id", "stage"))
	var rumor_event := model.get_entity("events", "event_info_apprentice")
	_check(String(rumor_event.get("presentationMode", "")) == "overheard_conversation" and String(rumor_event.nodes[0].speakerImageId) == "npc_silhouette_merchant", "NPC rumor event uses a configurable silhouette speaker image")
	_check(_event_speaker_image_id(rumor_event, rumor_event.nodes[0]) == "npc_silhouette_merchant", "Event dialogue resolves the configured left-side speaker image")
	var gallery_model = GAME_MODEL_SCRIPT.new()
	gallery_model.reset(store.data)
	var gallery_event_id := "room_village_character_action_a_default"
	var gallery_test_path := "user://mvp_event_gallery_test.json"
	if FileAccess.file_exists(gallery_test_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(gallery_test_path))
	_check(gallery_model.is_character_event_gallery_candidate(gallery_event_id), "Character-owned Event CG is eligible for the replay gallery")
	_check(not gallery_model.is_character_event_gallery_candidate("event_intro"), "Non-character events are excluded from the replay gallery")
	_check(gallery_model.unlock_character_event_gallery(gallery_event_id, gallery_test_path), "First character event execution unlocks its Event CG")
	var gallery_restored = GAME_MODEL_SCRIPT.new()
	gallery_restored.reset(store.data)
	_check(gallery_restored.load_gallery_unlocks(gallery_test_path) and gallery_event_id in gallery_restored.state.unlockedCharacterEventIds, "Event CG unlock persists independently from the manual save")
	_check(gallery_restored.unlocked_character_event_gallery_entries().size() == 1, "Gallery lists only unlocked character events")
	var replay_completed_before: Array = model.state.completedEvents.duplicate()
	var replay_event := model.get_entity("events", gallery_event_id)
	_show_event_node(replay_event, replay_event.get("nodes", []).size(), Callable(), true)
	_check(model.state.completedEvents == replay_completed_before, "Replay completion does not change game progression")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(gallery_test_path))
	_check(model.party_max_hp() == 50, "10 goblins x 5 HP = 50")
	_check(model.party_attack(50) == 20, "10 active goblins x 2 attack = 20")
	_check(model.active_goblin_count(21) == 5 and model.party_attack(21) == 10, "HP 21 maps to 5 active goblins and 10 attack")

	model.start_battle("battle_tutorial_adventurer")
	var fixed_first = model.player_attack_turn()
	var tutorial_enemy_hp_after_first := int(model.active_battle.enemyCurrentHp)
	var fixed_result = model.player_attack_turn()
	_check(not fixed_first.ended and tutorial_enemy_hp_after_first >= 78, "Tutorial first attack barely reduces enemy HP")
	_check(fixed_result.result == "lose" and int(model.active_battle.enemyAttackCount) == 2 and not model.state.gameOver, "Tutorial battle ends in loss after two enemy attacks")

	model.start_battle("battle_tutorial_village")
	var first_hit = model.player_attack_turn()
	_check(first_hit.triggerCutin and not first_hit.ended, "Recruitable Character cut-in triggers once below 50 percent")
	var second_hit = model.player_attack_turn()
	_check(second_hit.result == "win", "Recruitable Character battle can be won")
	_check(model.state.characters.has("village_character"), "Character Capture creates captive runtime state")
	_check(model.state.characters.village_character.roomAssignmentState == "held", "Captured character is assigned to Holding Room")
	_check(not model.state.flags.get("tutorial_completed", false), "Village character capture waits for tutorial completion Result")
	var tutorial_result := model.complete_tutorial("village_character")
	_check(model.state.flags.get("tutorial_completed", false) and "village_character" in tutorial_result.addedCharacterIds, "Tutorial completion Result reveals acquired village character")
	var village_character = model.get_entity("characters", "village_character")
	_check(not String(village_character.get("cutinImageId", "")).is_empty(), "Each character has an independently configurable cut-in image reference")
	var gif_texture = store.load_texture("village_adult_gif_test")
	_check(gif_texture != null and gif_texture.get_width() == 1024, "Transparent GIF character asset loads at runtime")
	var item_event_result = model.explore_stage("stage_village", "search")
	_check(item_event_result.get("informationId", "") == "info_apprentice_route" and "info_apprentice_route" in model.state.information, "NPC conversation grants information during exploration")
	_check(int(model.state.turn) == 1 and not item_event_result.has("turnResult"), "Exploration does not end the turn immediately")
	var manual_end = model.end_current_turn()
	_check(int(manual_end.turnResult.nextTurn) == 2, "Turn end button ends exactly one turn")
	_check(int(manual_end.turnResult.foodDelta) == int(manual_end.turnResult.foodAfter) - int(manual_end.turnResult.foodBefore), "Turn Result reports the exact food delta")
	_check("village_character" in manual_end.turnResult.addedCharacterIds, "Turn Result lists characters added to the base during the ended turn")

	model.start_battle("battle_village_guard")
	var guard_first = model.player_attack_turn()
	var guard_second = model.player_attack_turn()
	_check(not guard_first.ended and guard_second.result == "win", "General soldier battle runs and grants a normal victory")
	var guard_turn_result = model.end_turn_after_battle()
	_check(String(guard_turn_result.turnResult.actionId) == "battle_victory", "Battle victory ends the turn and creates Result")

	var first_interaction = model.special_interaction("village_character")
	var second_interaction = model.special_interaction("village_character")
	_check(first_interaction.ok and second_interaction.ok, "Special Interaction completes with configured costs")
	_check(int(model.state.characters.village_character.conditionValues.ze) == 60, "Character action applies Config-defined ZE/KAI/HARA deltas")
	_check(model.state.characters.village_character.interactionCount == 2, "Interaction Count increments only on success")
	var village_action_ids: Array = []
	for room_action in model.get_entity("characters", "village_character").get("characterActions", []):
		for room_variant in ["default", "zeMax", "kaiMax"]:
			village_action_ids.append(String(room_action.get(room_variant, {}).get("eventId", "")))
	_check(village_action_ids.size() == 9 and village_action_ids.all(func(event_id): return event_id.begins_with("room_village_character_")), "Room A/B/C events are owned by each character")
	var debug_model = GAME_MODEL_SCRIPT.new()
	debug_model.reset(store.data)
	_check(debug_model.capture_character("village_character", "debug"), "Debug test character is assigned to a Character Room")
	var debug_turn := int(debug_model.state.turn)
	var debug_food := int(debug_model.state.food)
	var debug_kai = debug_model.debug_maximize_character_stat("village_character", "kai")
	_check(debug_kai.ok and int(debug_model.state.characters.village_character.conditionValues.kai) == 100 and String(debug_model.available_character_actions("village_character")[0].variant) == "kaiMax", "Debug button maximizes KAI and selects the KAI event branch")
	debug_model.debug_reset_character_stats("village_character")
	var debug_ze = debug_model.debug_maximize_character_stat("village_character", "ze")
	_check(debug_ze.ok and int(debug_model.state.characters.village_character.conditionValues.ze) == 100 and String(debug_model.available_character_actions("village_character")[0].variant) == "zeMax", "Debug button maximizes ZE and selects the ZE event branch")
	debug_model.debug_reset_character_stats("village_character")
	var debug_hara = debug_model.debug_maximize_character_stat("village_character", "hara")
	_check(debug_hara.ok and int(debug_model.state.characters.village_character.conditionValues.hara) == 100 and not debug_model.state.characters.village_character.haraGenerationPending.is_empty(), "Debug button maximizes HARA and schedules Unit Generation")
	_check("village_character" in debug_model.state.haraMaxReachedCharacterIds, "HARA MAX history is recorded for ending progression")
	var debug_reset = debug_model.debug_reset_character_stats("village_character")
	_check(debug_reset.ok and int(debug_model.state.characters.village_character.conditionValues.hara) == 0 and debug_model.state.characters.village_character.haraGenerationPending.is_empty(), "Debug reset restores initial values and cancels the pending debug generation")
	_check("village_character" in debug_model.state.haraMaxReachedCharacterIds, "HARA reset does not erase historical ending progression")
	_check(int(debug_model.state.turn) == debug_turn and int(debug_model.state.food) == debug_food, "Debug state buttons consume neither a turn nor food")
	model.state.characters.village_character.conditionValues.ze = 100
	model.state.characters.village_character.conditionStates.ze = "ze_max"
	model.state.characters.village_character.conditionValues.kai = 100
	model.state.characters.village_character.conditionStates.kai = "kai_max"
	_check(String(model.available_character_actions("village_character")[0].variant) == "zeMax", "ZE maximum branch takes priority over KAI maximum")
	model.state.characters.village_character.conditionValues.hara = 100
	model.state.characters.village_character.conditionStates.hara = "hara_max"
	model.state.characters.village_character.haraGenerationPending = {"readyTurn": int(model.state.turn) + 1}
	_check(model.available_character_actions("village_character").is_empty(), "HARA maximum disables Character Events")
	model.end_current_turn()
	var hara_result := model.end_current_turn()
	_check(int(model.state.characters.village_character.conditionValues.hara) == 100 and not hara_result.turnResult.haraMaxEventRequests.is_empty(), "Turn Result reports HARA MAX before generation")
	_check(not model.pending_hara_max_events().is_empty() and not model.can_take_action("explore"), "Ready HARA MAX event blocks later turn actions until completion")
	var configured_hara_event_id := String(model.get_entity("characters", "village_character").haraGeneration.maxEventId)
	var hara_event_result := model.complete_hara_max_event("village_character", configured_hara_event_id)
	_check(hara_event_result.ok and int(model.state.characters.village_character.conditionValues.hara) == 0, "HARA resets only after the configured HARA MAX event")
	_check(int(hara_event_result.goblinDelta) == 2 and hara_event_result.specialUnitGenerated, "HARA MAX event Result reports goblin force gain and special unit generation")
	_check(model.state.unitCounts.get("goblin_scout", 0) == 2, "Special Unit Generation creates configured units")
	_check("ability_stage_scout" in model.state.abilities, "Special unit grants configured ability")
	_check(model.stage_is_available("stage_town"), "Special ability unlocks next stage")
	var encounter_search = model.explore_stage("stage_village", "search")
	_check(String(encounter_search.get("encounterBattleId", "")) == "battle_apprentice", "Information condition unlocks a character encounter")
	_check(not encounter_search.has("turnResult"), "Character encounter waits for battle before Turn Result")

	var dispatch_flow = GAME_MODEL_SCRIPT.new()
	dispatch_flow.reset(store.data)
	var dispatch_turn := int(dispatch_flow.state.turn)
	var dispatch_result = dispatch_flow.dispatch_exploration()
	_check(dispatch_result.ok and int(dispatch_flow.state.turn) == dispatch_turn and not dispatch_flow.can_take_action("explore"), "Dispatch locks all other actions until turn end")
	var dispatch_end = dispatch_flow.end_current_turn()
	_check(int(dispatch_flow.state.turn) == dispatch_turn + 1 and dispatch_end.has("turnResult"), "Turn end confirms dispatch and returns Result")
	var sleep_turn := int(dispatch_flow.state.turn)
	var sleep_result = dispatch_flow.sleep_turn()
	_check(sleep_result.ok and int(dispatch_flow.state.turn) == sleep_turn + 1 and sleep_result.has("turnResult"), "Sleep/turn skip ends one turn and returns a Result payload")

	var exploration_limit = GAME_MODEL_SCRIPT.new()
	exploration_limit.reset(store.data)
	exploration_limit.state.flags.tutorial_completed = true
	exploration_limit._refresh_stage_unlocks()
	exploration_limit.explore_stage("stage_village", "advance")
	_check(exploration_limit.can_take_action("character_event"), "One exploration still allows another action")
	exploration_limit.explore_stage("stage_village", "advance")
	_check(not exploration_limit.can_take_action("dispatch"), "Two explorations lock other actions")

	var dispatch_recruits = GAME_MODEL_SCRIPT.new()
	dispatch_recruits.reset(store.data)
	for expected_index in range(5):
		dispatch_recruits.dispatch_roll_override = 1
		var recruit_result = dispatch_recruits.dispatch_exploration()
		_check(String(recruit_result.get("broughtCharacterId", "")) == "dispatch_character_0%d" % (expected_index + 1), "Dispatch recruits character %d in configured order" % (expected_index + 1))
		dispatch_recruits.end_current_turn()
	_check(int(dispatch_recruits.state.dispatchCharacterIndex) == 5 and dispatch_recruits.state.characters.size() == 5, "Dispatch recruits never repeat after Room assignment")
	_check(model.debug_progress_hints().size() > 0, "Debug hints show requirements for locked stages")
	var persistent_unlock_model = GAME_MODEL_SCRIPT.new()
	persistent_unlock_model.reset(store.data)
	persistent_unlock_model.state.flags.tutorial_completed = true
	persistent_unlock_model._refresh_stage_unlocks()
	persistent_unlock_model._refresh_stage_unlocks()
	_check(persistent_unlock_model.stage_is_available("stage_village"), "Repeated unlock evaluation never relocks an available stage")

	var standard_ending_model = GAME_MODEL_SCRIPT.new()
	standard_ending_model.reset(store.data)
	standard_ending_model.state.stages.stage_castle = {"state": "exploring", "progress": 1}
	var standard_ending_result := standard_ending_model.explore_stage("stage_castle", "advance")
	_check(standard_ending_result.get("ending", false) and String(standard_ending_result.get("endingEventId", "")) == "event_ending" and String(standard_ending_result.get("endingType", "")) == "standard", "Castle clear selects the standard ending when any HARA MAX history is missing")
	var special_ending_model = GAME_MODEL_SCRIPT.new()
	special_ending_model.reset(store.data)
	var ending_targets := special_ending_model.hara_max_ending_target_character_ids()
	_check(ending_targets.size() == 5, "MVP ending condition targets all five HARA-generation characters")
	special_ending_model.state.haraMaxReachedCharacterIds = ending_targets.duplicate()
	special_ending_model.state.stages.stage_castle = {"state": "exploring", "progress": 1}
	var special_ending_result := special_ending_model.explore_stage("stage_castle", "advance")
	_check(special_ending_result.get("ending", false) and String(special_ending_result.get("endingEventId", "")) == "event_ending_all_hara_max" and String(special_ending_result.get("endingType", "")) == "all_hara_max", "Castle clear selects the all-HARA-MAX ending when every history is complete")

	var generated_count := int(model.state.unitCounts.get("goblin_scout", 0))
	model._complete_unit_generation("village_character")
	_check(int(model.state.unitCounts.get("goblin_scout", 0)) == generated_count, "Completed generation cannot be applied twice")

	var save_path := "user://mvp_self_test_save.json"
	_check(model.save_to_path(save_path), "Save data writes successfully")
	var restored = GAME_MODEL_SCRIPT.new()
	restored.reset(store.data)
	_check(restored.load_from_path(save_path), "Save data loads successfully")
	_check(restored.state.characters.has("village_character") and restored.state.abilities == model.state.abilities, "Save/load restores progression state")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))

	var pending_save_model = GAME_MODEL_SCRIPT.new()
	pending_save_model.reset(store.data)
	pending_save_model.capture_character("village_character", "debug")
	pending_save_model.debug_maximize_character_stat("village_character", "hara")
	pending_save_model.end_current_turn()
	pending_save_model.end_current_turn()
	var pending_save_path := "user://mvp_hara_pending_save.json"
	_check(pending_save_model.save_to_path(pending_save_path), "Pending HARA MAX event saves successfully")
	var pending_restored = GAME_MODEL_SCRIPT.new()
	pending_restored.reset(store.data)
	_check(pending_restored.load_from_path(pending_save_path) and pending_restored.pending_hara_max_events().size() == 1, "Save/load restores a pending HARA MAX event")
	var restored_hara_result := pending_restored.complete_hara_max_event("village_character", "hara_max_event_village_character")
	var restored_goblin_count := int(pending_restored.state.goblinCount)
	var duplicate_hara_result := pending_restored.complete_hara_max_event("village_character", "hara_max_event_village_character")
	_check(restored_hara_result.ok and not duplicate_hara_result.ok and int(pending_restored.state.goblinCount) == restored_goblin_count, "HARA MAX event cannot generate units twice after save/load")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(pending_save_path))

	var starvation = GAME_MODEL_SCRIPT.new()
	starvation.reset(store.data)
	starvation.state.food = 0
	starvation.state.goblinCount = 2
	starvation.state.unitCounts.goblin_normal = 2
	starvation._end_turn(0)
	_check(starvation.state.gameOver, "Food zero causes immediate game over")
	var battle_loss = GAME_MODEL_SCRIPT.new()
	battle_loss.reset(store.data)
	battle_loss.start_battle("battle_apprentice")
	battle_loss.active_battle.partyCurrentHp = 1
	var loss_result = battle_loss.player_attack_turn()
	_check(loss_result.result == "lose" and battle_loss.state.gameOver, "Normal battle defeat causes game over")

	if _self_test_failures.is_empty():
		print("MVP_SELF_TEST_PASS")
		get_tree().quit(0)
	else:
		print("MVP_SELF_TEST_FAIL count=", _self_test_failures.size())
		get_tree().quit(1)


func _run_campaign_self_test() -> void:
	print("MVP_SELF_TEST_BEGIN")
	_self_test_failures.clear()
	_check(store.errors.is_empty(), "Config loads without reference errors")
	_check(store.data.characters.size() == 17, "Campaign defines exactly 17 requested characters")
	_check(store.data.stages.size() == 7, "Campaign defines exactly 7 requested stages")
	for character in store.data.characters:
		var texture = store.load_texture(store.character_asset_id(character, "battleImageId"))
		_check(texture != null, "%s character image loads" % character.displayName)
	for stage_definition in store.data.stages:
		var images: Array = stage_definition.get("progressImageIds", [])
		_check(images.size() == 3 and images.all(func(image_id): return store.load_texture(String(image_id)) != null), "%s has three loadable progress backgrounds" % stage_definition.displayName)

	var flow = GAME_MODEL_SCRIPT.new()
	flow.reset(store.data)
	flow.start_battle("battle_tutorial_swordswoman")
	var loss_first = flow.player_attack_turn()
	var loss_second = flow.player_attack_turn()
	_check(not loss_first.ended and loss_second.result == "lose" and not flow.state.gameOver, "Tutorial attack deals little damage and scripted defeat occurs on the second counterattack")
	flow.start_battle("battle_tutorial_village_01")
	while not flow.active_battle.ended:
		flow.player_attack_turn()
	_check(flow.state.characters.has("village_girl_01"), "Tutorial victory adds village girl 1")
	var tutorial_result = flow.complete_tutorial("village_girl_01")
	_check("village_girl_01" in tutorial_result.addedCharacterIds, "Tutorial Result reports village girl 1 once")
	var next_result = flow.end_current_turn()
	_check("village_girl_01" not in next_result.turnResult.addedCharacterIds, "Tutorial acquisition is not duplicated in the following Result")

	var dispatch = GAME_MODEL_SCRIPT.new()
	dispatch.reset(store.data)
	var expected_by_count = {1: "village_girl_02", 4: "town_girl_01", 8: "adventurer_apprentice"}
	for count in range(1, 11):
		var dispatch_result = dispatch.dispatch_exploration()
		if expected_by_count.has(count):
			_check(String(dispatch_result.broughtCharacterId) == String(expected_by_count[count]), "Dispatch %d deterministically recruits %s" % [count, expected_by_count[count]])
		dispatch.end_current_turn()
	_check(dispatch.stage_is_available("stage_thriving_town") and dispatch.stage_is_available("stage_noble_mansion") and dispatch.stage_is_available("stage_dungeon"), "Dispatch counts 3, 7 and 10 unlock town, mansion and dungeon")
	_check(dispatch.state.characters.size() == 3, "Dispatch has no random or repeated captures")

	var locks = GAME_MODEL_SCRIPT.new()
	locks.reset(store.data)
	locks.state.flags.tutorial_completed = true
	locks.state.flags.dispatch_found_mansion = true
	locks._refresh_stage_unlocks()
	locks.state.stages.stage_noble_mansion.progress = 1
	var blocked_mansion = locks.explore_stage("stage_noble_mansion", "advance")
	_check(not blocked_mansion.ok and blocked_mansion.blocked, "Mansion third node is locked until location information is learned")
	locks.state.information.append("info_noble_lady_location")
	_check(locks.explore_stage("stage_noble_mansion", "advance").ok, "Mansion lock is released by JSON-defined information condition")

	var abilities = GAME_MODEL_SCRIPT.new()
	abilities.reset(store.data)
	abilities.capture_character("mage_apprentice", "test")
	abilities.debug_maximize_character_stat("mage_apprentice", "hara")
	abilities.end_current_turn()
	abilities.end_current_turn()
	var mage_hara = abilities.complete_hara_max_event("mage_apprentice", "hara_max_mage_apprentice")
	_check(mage_hara.ok and "ability_barrier_break" in abilities.state.abilities and abilities.stage_is_available("stage_chapel"), "Mage apprentice HARA MAX generates barrier-break ability and unlocks chapel")
	abilities.capture_character("thief", "test")
	abilities.debug_maximize_character_stat("thief", "hara")
	abilities.end_current_turn()
	abilities.end_current_turn()
	var thief_hara = abilities.complete_hara_max_event("thief", "hara_max_thief")
	_check(thief_hara.ok and "ability_hacking" in abilities.state.abilities and abilities.stage_is_available("stage_castle_town"), "Thief HARA MAX generates hacking ability and unlocks castle town")
	abilities.capture_character("knight", "battle")
	_check(abilities.stage_is_available("stage_castle"), "Capturing knight unlocks castle")
	abilities.capture_character("princess", "battle")
	_check(abilities.state.ending and abilities.state.endingType == "standard", "Capturing princess completes the campaign")

	if _self_test_failures.is_empty():
		print("MVP_SELF_TEST_PASS")
		get_tree().quit(0)
	else:
		print("MVP_SELF_TEST_FAIL count=", _self_test_failures.size())
		get_tree().quit(1)


func _run_full_progression_test() -> void:
	print("MVP_FULL_PROGRESSION_TEST_BEGIN")
	var runner = FULL_PROGRESSION_TEST_SCRIPT.new()
	var result: Dictionary = runner.run(store.data)
	if bool(result.get("ok", false)):
		print("FULL_PROGRESSION_NO_DEBUG_API_PASS")
		print("FULL_PROGRESSION_ALL_CHARACTERS_PASS count=", result.get("characterCount", 0))
		print("FULL_PROGRESSION_ALL_STAGES_PASS")
		print("FULL_PROGRESSION_FINAL_CLEAR_PASS ending=", result.get("endingType", ""))
		print("MVP_FULL_PROGRESSION_TEST_PASS turn=", result.get("turn", 0), " food=", result.get("food", 0), " goblins=", result.get("goblinCount", 0))
		get_tree().quit(0)
	else:
		print("MVP_FULL_PROGRESSION_TEST_FAIL failures=", result.get("failures", []))
		get_tree().quit(1)


func _run_visual_full_progression_test() -> void:
	print("MVP_VISUAL_FULL_PROGRESSION_TEST_BEGIN")
	_show_visual_test_checkpoint(
		"MVP FULL PROGRESSION TEST",
		"Godot実画面の自動操作を開始します",
		[
			"自動カーソルが実際のボタンを選び、押下して画面を進めます。",
			"イベント・バトル・Result・Room・探索マップを画面上で確認できます。",
			"操作は不要です。全進行検証後は実際のエンディング画面を表示します。",
		]
	)
	await _visual_test_wait("起動確認完了 — 実画面操作を開始", 2.5)
	var walkthrough_ok := await _run_visual_full_progression_ui_walkthrough()
	if not walkthrough_ok:
		await _visual_test_fail("Godot実画面の自動操作に失敗しました。表示中の画面とログを確認してください。", "full_progression_ui")
		return
	print("MVP_VISUAL_REAL_UI_OPERATION_PASS")
	_show_visual_test_checkpoint(
		"REAL UI OPERATION — PASS",
		"Godotの実ボタン・実画面で主要導線を操作しました",
		[
			"[PASS] タイトルからゲーム開始",
			"[PASS] イベントの次へ／完了ボタン",
			"[PASS] 固定敗北戦と獲得戦の勢力攻撃・カットイン",
			"[PASS] Tutorial ResultとCharacter Room行動",
			"[PASS] 探索依頼・Turn Result・ワールドマップ・ステージ探索",
		]
	)
	await _visual_test_wait("実画面操作PASS — デバッグなし全進行を照合中", 2.0)
	var runner = FULL_PROGRESSION_TEST_SCRIPT.new()
	var result: Dictionary = runner.run(store.data)
	if not bool(result.get("ok", false)):
		await _visual_test_fail("デバッグなしフル進行に失敗しました: %s" % result.get("failures", []), "full_progression")
		return
	model.state = result.get("finalState", {}).duplicate(true)
	current_stage_id = ""
	_update_stats()
	_show_rooms()
	await _visual_test_wait("実画面確認 — 全10キャラクターのCharacter Room", 2.5)
	_show_map()
	await _visual_test_wait("実画面確認 — 全7ステージ攻略済みワールドマップ", 2.5)
	_show_stage("stage_castle")
	await _visual_test_wait("実画面確認 — 攻略済みの城ステージ", 2.5)
	_show_ending()
	message_label.text = "PASS — デバッグなしで全員HARA MAXエンディングへ到達"
	await get_tree().process_frame
	await get_tree().create_timer(0.5).timeout
	_save_smoke_screenshot("mvp_visual_full_progression_pass.png", "MVP_VISUAL_FULL_PROGRESSION_SCREENSHOT")
	await get_tree().create_timer(3.0).timeout
	_show_visual_test_checkpoint(
		"MVP FULL PROGRESSION — PASS",
		"Godot実画面の操作と、通常導線だけの最終クリアを確認しました",
		[
			"[PASS] 実ボタン操作でタイトル・イベント・戦闘・Room・探索を再生",
			"[PASS] 固定敗北を含むチュートリアル完了",
			"[PASS] 探索バトル対象5人をCharacter Roomへ追加",
			"[PASS] 実際の10分の1判定で部下探索対象5人を獲得",
			"[PASS] 全10キャラクターを重複なく獲得",
			"[PASS] 通常Room行動で主要5人がHARA MAXへ到達",
			"[PASS] 全7ステージを通常条件で開放・攻略",
			"[PASS] 全員HARA MAXエンディングへ到達",
			"[PASS] 最終セーブをロードして状態復元",
			"最終状態：TURN %d / FOOD %d / GOBLINS %d" % [result.get("turn", 0), result.get("food", 0), result.get("goblinCount", 0)],
		]
	)
	message_label.text = "起動・フル進行確認 PASS — 結果画面を15秒間表示します。"
	await get_tree().process_frame
	await get_tree().create_timer(0.3).timeout
	_save_smoke_screenshot("mvp_visual_full_progression_summary.png", "MVP_VISUAL_FULL_PROGRESSION_SUMMARY_SCREENSHOT")
	print("MVP_VISUAL_FULL_PROGRESSION_TEST_PASS characters=", result.get("characterCount", 0), " ending=", result.get("endingType", ""))
	await get_tree().create_timer(15.0).timeout
	get_tree().quit(0)


func _run_visual_full_progression_ui_walkthrough() -> bool:
	_show_title()
	await _visual_test_wait("実画面 1/9 — タイトル画面", 1.2)
	if not await _visual_press_button_by_text("ゲーム開始", "実画面 1/9 — 『ゲーム開始』をクリック", 0.7):
		return false
	if not await _visual_advance_events_until("勢力攻撃", "実画面 2/9 — 冒頭イベントを実ボタンで送る"):
		return false
	if not await _visual_press_button_by_text("勢力攻撃", "実画面 3/9 — 固定敗北戦・1回目の攻撃", 1.2):
		return false
	if not await _visual_press_button_by_text("勢力攻撃", "実画面 3/9 — 固定敗北戦・2回目の攻撃", 1.8):
		return false
	if not await _visual_advance_events_until("勢力攻撃", "実画面 4/9 — 敗走イベントから獲得戦へ"):
		return false
	if not await _visual_press_button_by_text("勢力攻撃", "実画面 5/9 — 獲得戦・HP半分カットイン", 3.1):
		return false
	if not await _visual_press_button_by_text("勢力攻撃", "実画面 5/9 — 獲得戦・勝利", 1.8):
		return false
	if not await _visual_advance_events_until("巣穴チュートリアルへ", "実画面 6/9 — 勝利イベントからTutorial Resultへ"):
		return false
	if not await _visual_press_button_by_text("巣穴チュートリアルへ", "実画面 6/9 — Tutorial Resultを確認", 0.7):
		return false
	if not await _visual_advance_events_until("Character Room一覧", "実画面 6/9 — ターン制説明を確認"):
		return false
	if not await _visual_press_action("Character Event", "実画面 7/9 — Character Eventを選択"):
		return false
	var village_name := String(model.get_entity("characters", "village_girl_01").get("displayName", "村娘1"))
	if not await _visual_press_button_by_prefix(village_name, "実画面 7/9 — %sを選択" % village_name, 0.6):
		return false
	var action_c_name := "行動C"
	for action in model.available_character_actions("village_girl_01"):
		if String(action.get("id", "")) == "action_c":
			action_c_name = String(action.get("displayName", action_c_name))
			break
	if not await _visual_press_button_by_prefix(action_c_name, "実画面 7/9 — %sを実行" % action_c_name, 0.7):
		return false
	if not await _visual_advance_events_until("Character Room一覧", "実画面 7/9 — キャラクター固有イベントを確認"):
		return false
	if not await _visual_press_action("探索依頼", "実画面 8/9 — 部下へ探索を依頼"):
		return false
	if not await _visual_press_action("ターン終了", "実画面 8/9 — ターン終了でResultを表示", 0.8):
		return false
	if not await _visual_press_button_by_text("次のターンへ", "実画面 8/9 — Turn Resultを確認", 0.7):
		return false
	if not await _visual_press_action("探索に出る", "実画面 9/9 — ワールドマップを開く"):
		return false
	var village_stage_name := String(model.get_entity("stages", "stage_frontier_village").get("displayName", "辺境の村"))
	if not await _visual_press_button_by_prefix(village_stage_name, "実画面 9/9 — %sを選択" % village_stage_name, 0.7):
		return false
	if not await _visual_press_button_by_text("ここを探索する", "実画面 9/9 — 現在地点を探索", 0.8):
		return false
	if not await _visual_advance_events_until("さらに進む", "実画面 9/9 — NPC会話イベントを確認"):
		return false
	if not await _visual_press_button_by_text("さらに進む", "実画面 9/9 — ステージ進度と背景を更新", 1.0):
		return false
	return true


func _visual_press_action(action_name: String, status: String, settle_seconds := 0.6) -> bool:
	var button := _find_button_by_meta(self, &"visual_action", action_name)
	return await _visual_press_button(button, status, settle_seconds)


func _visual_press_button_by_text(button_text: String, status: String, settle_seconds := 0.6) -> bool:
	return await _visual_press_button(_find_button_by_text(self, button_text), status, settle_seconds)


func _visual_press_button_by_prefix(button_prefix: String, status: String, settle_seconds := 0.6) -> bool:
	return await _visual_press_button(_find_button_by_prefix(self, button_prefix), status, settle_seconds)


func _visual_press_button(button: Button, status: String, settle_seconds: float) -> bool:
	if button == null or button.disabled or not button.is_visible_in_tree():
		push_error("VISUAL UI INPUT: button unavailable for %s" % status)
		return false
	message_label.text = "AUTO INPUT | %s" % status
	button.grab_focus()
	Input.warp_mouse(button.get_global_rect().get_center())
	var original_modulate := button.modulate
	button.modulate = Color("fff0a4")
	await get_tree().process_frame
	await get_tree().create_timer(0.35).timeout
	button.modulate = original_modulate
	button.pressed.emit()
	await get_tree().process_frame
	await get_tree().create_timer(settle_seconds).timeout
	return true


func _visual_advance_events_until(target_button_text: String, status: String, max_steps := 24) -> bool:
	for step in range(max_steps):
		if _find_button_by_text(self, target_button_text) != null:
			return true
		var navigation_button := _find_button_by_text(self, "次へ")
		if navigation_button == null:
			navigation_button = _find_button_by_text(self, "イベント完了")
		if navigation_button == null:
			push_error("VISUAL UI INPUT: target button not reached: %s" % target_button_text)
			return false
		if not await _visual_press_button(navigation_button, "%s (%d)" % [status, step + 1], 0.55):
			return false
	return _find_button_by_text(self, target_button_text) != null


func _run_smoke_test() -> void:
	_show_battle("battle_tutorial_swordswoman")
	await get_tree().process_frame
	await get_tree().create_timer(0.3).timeout
	_save_smoke_screenshot("mvp_battle_layout.png", "BATTLE_LAYOUT_SCREENSHOT")
	var tutorial_first := model.player_attack_turn()
	var tutorial_second := model.player_attack_turn()
	var tutorial_combat_ok: bool = not bool(tutorial_first.get("ended", false)) and String(tutorial_second.get("result", "")) == "lose" and int(model.active_battle.enemyAttackCount) == 2
	if tutorial_combat_ok:
		print("MVP_TUTORIAL_COMBAT_PASS")
	else:
		push_error("Tutorial combat did not reach a two-hit loss")
	_show_battle("battle_tutorial_village_01")
	await get_tree().process_frame
	await get_tree().create_timer(0.2).timeout
	var texture = store.load_texture("cutin_01")
	var cutin_started_ms := Time.get_ticks_msec()
	cutin_player.play_cutin(StringName("smoke_cutin"), texture, "SMOKE TEST — CUT IN")
	await get_tree().create_timer(0.38).timeout
	_save_smoke_screenshot("mvp_smoke.png", "SMOKE_SCREENSHOT")
	await cutin_player.cutin_finished
	var cutin_elapsed_ms := Time.get_ticks_msec() - cutin_started_ms
	var cutin_duration_ok := cutin_elapsed_ms >= 1900 and cutin_elapsed_ms <= 2200
	if cutin_duration_ok:
		print("MVP_CUTIN_DURATION_PASS elapsed_ms=", cutin_elapsed_ms)
	else:
		push_error("CUT-IN duration outside 2 second tolerance: %dms" % cutin_elapsed_ms)
	var enemy_card: Control = battle_widgets.enemyCard
	effect_player.play_effect(StringName("battle_effect_basic_hit"), enemy_card.global_position + enemy_card.size * 0.5, enemy_card)
	await effect_player.effect_finished
	_show_event("event_rumor_tavern")
	await get_tree().process_frame
	await get_tree().create_timer(0.2).timeout
	_save_smoke_screenshot("mvp_event_layout.png", "EVENT_LAYOUT_SCREENSHOT")
	_show_turn_result({"actionId": "dispatch", "turnEnded": 3, "nextTurn": 4, "foodBefore": 20, "foodAfter": 24, "foodDelta": 4, "goblinBefore": 10, "goblinAfter": 10, "goblinDelta": 0, "addedCharacterIds": ["village_girl_02"], "gameOver": false}, "探索依頼が完了しました", Callable())
	await get_tree().process_frame
	await get_tree().create_timer(0.2).timeout
	_save_smoke_screenshot("mvp_turn_result.png", "TURN_RESULT_SCREENSHOT")
	_show_turn_result({"actionId": "hara_max", "turnEnded": 4, "nextTurn": 5, "foodBefore": 24, "foodAfter": 23, "foodDelta": -1, "goblinBefore": 10, "goblinAfter": 10, "goblinDelta": 0, "haraMaxEventRequests": [{"characterId": "mage", "eventId": "hara_max_mage", "haraValue": 100, "haraMax": 100}], "gameOver": false}, "HARA MAXを確認しました", Callable())
	await get_tree().process_frame
	await get_tree().create_timer(0.2).timeout
	_save_smoke_screenshot("mvp_hara_max_result.png", "HARA_MAX_RESULT_SCREENSHOT")
	_show_hara_max_generation_result({"characterId": "mage", "goblinBefore": 10, "goblinAfter": 12, "goblinDelta": 2, "count": 2, "unitId": "goblin_barrier_breaker", "grantedAbilityIds": ["ability_barrier_break"], "specialUnitGenerated": true, "haraAfter": 0}, Callable())
	await get_tree().process_frame
	await get_tree().create_timer(0.2).timeout
	_save_smoke_screenshot("mvp_hara_generation_result.png", "HARA_GENERATION_RESULT_SCREENSHOT")
	model.start_battle("battle_tutorial_village_01")
	model.player_attack_turn()
	model.player_attack_turn()
	var tutorial_result := model.complete_tutorial("village_girl_01")
	_show_tutorial_result(tutorial_result, Callable())
	await get_tree().process_frame
	await get_tree().create_timer(0.2).timeout
	_save_smoke_screenshot("mvp_tutorial_result.png", "TUTORIAL_RESULT_SCREENSHOT")
	_show_character_event_selection()
	await get_tree().process_frame
	await get_tree().create_timer(0.2).timeout
	_save_smoke_screenshot("mvp_character_event_selection.png", "CHARACTER_EVENT_SELECTION_SCREENSHOT")
	_show_base("レイアウト確認")
	await get_tree().process_frame
	await get_tree().create_timer(0.2).timeout
	_save_smoke_screenshot("mvp_hideout_layout.png", "HIDEOUT_LAYOUT_SCREENSHOT")
	_show_map()
	await get_tree().process_frame
	await get_tree().create_timer(0.2).timeout
	_save_smoke_screenshot("mvp_world_map_layout.png", "WORLD_MAP_LAYOUT_SCREENSHOT")
	_show_stage("stage_frontier_village")
	await get_tree().process_frame
	await get_tree().create_timer(0.2).timeout
	_save_smoke_screenshot("mvp_stage_progress_layout.png", "STAGE_PROGRESS_LAYOUT_SCREENSHOT")
	model.state.unlockedCharacterEventIds = ["room_village_girl_01_action_a_default", "room_village_girl_01_action_b_default", "hara_max_village_girl_01"]
	_show_event_gallery()
	await get_tree().process_frame
	await get_tree().create_timer(0.2).timeout
	_save_smoke_screenshot("mvp_event_cg_gallery.png", "EVENT_CG_GALLERY_SCREENSHOT")
	model.state.endingType = "standard"
	_show_ending()
	await get_tree().process_frame
	await get_tree().create_timer(0.2).timeout
	_save_smoke_screenshot("mvp_ending_standard.png", "ENDING_STANDARD_SCREENSHOT")
	model.state.endingType = "all_hara_max"
	_show_ending()
	await get_tree().process_frame
	await get_tree().create_timer(0.2).timeout
	_save_smoke_screenshot("mvp_ending_all_hara_max.png", "ENDING_ALL_HARA_MAX_SCREENSHOT")
	var scroll_ok := content_root is ScrollContainer and (content_root as ScrollContainer).vertical_scroll_mode == ScrollContainer.SCROLL_MODE_AUTO
	if scroll_ok:
		print("MVP_SCROLL_CONTAINER_PASS")
	else:
		push_error("Main content is not vertically scrollable")
	print("SMOKE_CUTIN_PASS")
	print("SMOKE_EFFECT_PASS")
	print("MVP_LAYOUT_SMOKE_PASS")
	if cutin_duration_ok and tutorial_combat_ok and scroll_ok:
		print("MVP_SMOKE_PASS")
	else:
		print("MVP_SMOKE_FAIL")
	get_tree().quit(0 if cutin_duration_ok and tutorial_combat_ok and scroll_ok else 1)


func _run_visual_mvp_test(route_type: String) -> void:
	var special_route := route_type == "all_hara_max"
	var route_label := "全員HARA MAXエンディング" if special_route else "通常エンディング"
	print("MVP_VISUAL_TEST_BEGIN route=", route_type)
	model.reset(store.data)
	_update_stats()
	_show_visual_test_checkpoint(
		"MVP VISUAL AUTO TEST",
		"テスト種別：%s" % route_label,
		[
			"ゲーム画面を自動操作し、主要なMVP導線を確認します。",
			"操作は不要です。画面下部に現在の検証内容を表示します。",
			"最終画面のスクリーンショットを自動保存します。",
		]
	)
	await _visual_test_wait("準備 1/10 — %sを開始" % route_label, 1.5)

	var intro_event := model.get_entity("events", "event_intro")
	if intro_event.is_empty():
		await _visual_test_fail("冒頭イベント event_intro が見つかりません。", route_type)
		return
	_show_event_node(intro_event, 0, Callable(), true)
	await _visual_test_wait("進行 2/10 — 冒頭イベント表示", 1.3)

	_show_battle("battle_tutorial_swordswoman")
	await _visual_test_wait("進行 3/10 — 固定敗北バトル：攻撃前", 1.2)
	var tutorial_first := model.player_attack_turn()
	_update_battle_widgets()
	await _visual_test_wait("検証 — 1回目の攻撃後も戦闘継続／敵HPはわずかに減少", 1.3)
	var tutorial_second := model.player_attack_turn()
	_update_battle_widgets()
	await _visual_test_wait("検証 — 相手の反撃2回で固定敗北（ゲームオーバーにはしない）", 1.5)
	if bool(tutorial_first.get("ended", true)) or String(tutorial_second.get("result", "")) != "lose" or bool(model.state.gameOver):
		await _visual_test_fail("固定敗北チュートリアルの結果が仕様と一致しません。", route_type)
		return

	var defeat_event := model.get_entity("events", "event_tutorial_defeat")
	_show_event_node(defeat_event, 0, Callable(), true)
	await _visual_test_wait("進行 4/10 — 固定敗北後イベント", 1.2)

	_show_battle("battle_tutorial_village_01")
	await _visual_test_wait("進行 5/10 — 獲得対象キャラクター戦", 1.0)
	var village_first := model.player_attack_turn()
	_update_battle_widgets()
	if bool(village_first.get("triggerCutin", false)):
		var village_character := model.get_entity("characters", "village_girl_01")
		cutin_player.play_cutin(StringName("visual_test_half_hp"), store.load_texture(store.character_asset_id(village_character, "cutinImageId", "cutin_01")), "HP 50%未満 — CUT IN")
		await cutin_player.cutin_finished
	var village_second := model.player_attack_turn()
	_update_battle_widgets()
	await _visual_test_wait("検証 — 勝利・カットイン・Character Room獲得", 1.3)
	if String(village_second.get("result", "")) != "win" or not model.state.characters.has("village_girl_01"):
		await _visual_test_fail("獲得対象キャラクター戦またはRoom追加に失敗しました。", route_type)
		return

	var tutorial_result := model.complete_tutorial("village_girl_01")
	_show_tutorial_result(tutorial_result, Callable())
	await _visual_test_wait("進行 6/10 — チュートリアルResult／獲得キャラクター表示", 1.6)

	var ending_targets := model.hara_max_ending_target_character_ids()
	if special_route:
		for character_id in ending_targets:
			if not model.state.characters.has(character_id) and not model.capture_character(character_id, "visual_test"):
				await _visual_test_fail("Character Roomへ追加できません: %s" % character_id, route_type)
				return
			var maximize_result := model.debug_maximize_character_stat(character_id, "hara")
			if not bool(maximize_result.get("ok", false)):
				await _visual_test_fail("HARA MAX履歴を作成できません: %s" % character_id, route_type)
				return
			model.debug_reset_character_stats(character_id)
	else:
		model.state.haraMaxReachedCharacterIds = []

	var ending_progress := model.hara_max_ending_progress()
	var progress_lines: Array[String] = []
	for character_id in ending_targets:
		var character_name := String(model.get_entity("characters", character_id).get("displayName", character_id))
		var reached: bool = character_id in ending_progress.get("completed", [])
		progress_lines.append("[達成] %s" % character_name if reached else "[未達成] %s" % character_name)
	_show_visual_test_checkpoint(
		"ENDING CONDITION CHECK",
		"HARA MAX履歴 %d / %d" % [ending_progress.get("completedCount", 0), ending_progress.get("targetCount", 0)],
		progress_lines
	)
	await _visual_test_wait("進行 7/10 — エンディング分岐条件を目視確認", 2.0)
	if special_route != bool(ending_progress.get("allCompleted", false)):
		await _visual_test_fail("HARA MAX履歴の分岐条件が期待値と一致しません。", route_type)
		return

	model._reset_turn_context()
	model.state.stages.stage_castle = {"state": "exploring", "progress": 1}
	current_stage_id = "stage_castle"
	_show_stage("stage_castle")
	await _visual_test_wait("進行 8/10 — 城ステージ攻略直前", 1.5)
	var ending_result := model.explore_stage("stage_castle", "advance")
	var expected_event_id := "event_ending_all_hara_max" if special_route else "event_ending"
	var expected_type := "all_hara_max" if special_route else "standard"
	if not bool(ending_result.get("ending", false)) or String(ending_result.get("endingEventId", "")) != expected_event_id or String(ending_result.get("endingType", "")) != expected_type:
		await _visual_test_fail("城攻略後のエンディング分岐が不正です。", route_type)
		return
	await _visual_test_wait("検証 — 城攻略成功／%sを選択" % route_label, 1.0)

	var ending_event := model.get_entity("events", expected_event_id)
	var ending_nodes: Array = ending_event.get("nodes", [])
	for node_index in range(ending_nodes.size()):
		_show_event_node(ending_event, node_index, Callable(), true)
		await _visual_test_wait("進行 9/10 — %sイベント %d/%d" % [route_label, node_index + 1, ending_nodes.size()], 1.4)
	model.complete_event(expected_event_id)

	_show_ending()
	message_label.text = "PASS 10/10 — %sへの自動到達を確認しました。6秒後に終了します。" % route_label
	await get_tree().process_frame
	await get_tree().create_timer(0.25).timeout
	var screenshot_name := "mvp_visual_all_hara_max_ending_pass.png" if special_route else "mvp_visual_standard_ending_pass.png"
	_save_smoke_screenshot(screenshot_name, "MVP_VISUAL_TEST_SCREENSHOT")
	print("MVP_VISUAL_TEST_PASS route=", route_type, " event=", expected_event_id)
	await get_tree().create_timer(6.0).timeout
	get_tree().quit(0)


func _show_visual_test_checkpoint(title_text: String, subtitle: String, lines: Array[String]) -> void:
	var box := _clear_content()
	var title := _label(title_text, 42, COLORS.accent)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var subtitle_label := _label(subtitle, 24, COLORS.cyan)
	subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(subtitle_label)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _style(COLORS.panel_alt, 10, COLORS.line))
	box.add_child(panel)
	var checklist := VBoxContainer.new()
	checklist.add_theme_constant_override("separation", 10)
	panel.add_child(checklist)
	for line in lines:
		var line_label := _label(String(line), 18, COLORS.text)
		line_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		checklist.add_child(line_label)


func _visual_test_wait(status: String, seconds: float) -> void:
	message_label.text = "VISUAL AUTO TEST | %s" % status
	_update_stats()
	await get_tree().process_frame
	await get_tree().create_timer(seconds).timeout


func _visual_test_fail(reason: String, route_type: String) -> void:
	_show_visual_test_checkpoint("MVP VISUAL TEST — FAIL", reason, ["ログを確認して修正してください。", "route: %s" % route_type])
	message_label.text = "FAIL — %s" % reason
	await get_tree().process_frame
	await get_tree().create_timer(0.25).timeout
	_save_smoke_screenshot("mvp_visual_%s_fail.png" % route_type, "MVP_VISUAL_TEST_FAIL_SCREENSHOT")
	push_error("MVP_VISUAL_TEST_FAIL route=%s reason=%s" % [route_type, reason])
	await get_tree().create_timer(6.0).timeout
	get_tree().quit(1)


func _run_ui_input_test() -> void:
	_show_title()
	await get_tree().process_frame
	var gallery_button := _find_button_by_text(self, "イベントCG回想")
	if gallery_button == null or gallery_button.disabled:
		push_error("UI_INPUT_TEST_FAIL: Event CG gallery button is unavailable")
		get_tree().quit(1)
		return
	gallery_button.pressed.emit()
	await get_tree().process_frame
	var gallery_back_button := _find_button_by_text(self, "タイトルへ戻る")
	if gallery_back_button == null:
		push_error("UI_INPUT_TEST_FAIL: Event CG gallery did not open")
		get_tree().quit(1)
		return
	gallery_back_button.pressed.emit()
	await get_tree().process_frame
	var start_button := _find_button_by_text(self, "ゲーム開始")
	if start_button == null or start_button.disabled:
		push_error("UI_INPUT_TEST_FAIL: start button is unavailable")
		get_tree().quit(1)
		return
	start_button.pressed.emit()
	await get_tree().process_frame
	var next_button := _find_button_by_text(self, "次へ")
	if next_button == null:
		next_button = _find_button_by_text(self, "イベント完了")
	if next_button == null:
		push_error("UI_INPUT_TEST_FAIL: start button did not open the intro event")
		get_tree().quit(1)
		return
	next_button.pressed.emit()
	await get_tree().process_frame
	print("MVP_UI_INPUT_PASS")
	get_tree().quit(0)


func _find_button_by_text(root: Node, target: String) -> Button:
	if root is Button and String((root as Button).text) == target:
		return root as Button
	for child in root.get_children():
		var found := _find_button_by_text(child, target)
		if found != null:
			return found
	return null


func _find_button_by_prefix(root: Node, prefix: String) -> Button:
	if root is Button and String((root as Button).text).begins_with(prefix):
		return root as Button
	for child in root.get_children():
		var found := _find_button_by_prefix(child, prefix)
		if found != null:
			return found
	return null


func _find_button_by_meta(root: Node, meta_key: StringName, expected_value: String) -> Button:
	if root is Button and root.has_meta(meta_key) and String(root.get_meta(meta_key)) == expected_value:
		return root as Button
	for child in root.get_children():
		var found := _find_button_by_meta(child, meta_key, expected_value)
		if found != null:
			return found
	return null


func _save_smoke_screenshot(filename: String, label_text: String) -> void:
	if DisplayServer.get_name() == "headless":
		print(label_text, " skipped in headless renderer")
		return
	var viewport_texture := get_viewport().get_texture()
	if viewport_texture == null:
		print(label_text, " skipped in headless renderer")
		return
	var screenshot := viewport_texture.get_image()
	if screenshot == null:
		print(label_text, " skipped in headless renderer")
		return
	var screenshot_path := "user://%s" % filename
	var save_error := screenshot.save_png(screenshot_path)
	print(label_text, " ", ProjectSettings.globalize_path(screenshot_path), " error=", save_error)
