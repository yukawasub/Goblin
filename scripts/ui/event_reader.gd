extends Control
## Presentation only: advancing never applies game effects inside this component.
signal advance_requested
signal skip_requested

const UI = preload("res://scripts/ui/game_theme.gd")
var preferences: Dictionary = {}
var dialogue: PanelContainer
var toolbar: HBoxContainer
var heading: Label
var copy: Label
var history_panel: PanelContainer
var auto_button: Button
var reveal := 0.0
var elapsed := 0.0
var moving := false
var last_page := false
var history_open := false
var advance_mark: Label

func setup(store, event_data: Dictionary, node_index: int, history: Array, reader_preferences: Dictionary) -> void:
	preferences = reader_preferences
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	clip_contents = true
	var nodes: Array = event_data.get("nodes", [])
	var node: Dictionary = nodes[node_index]
	last_page = node_index + 1 >= nodes.size() and String(node.get("nextNodeId", "")).is_empty()
	var background := UI.art(store.load_texture(String(store.data.settings.get("hideoutBackgroundImageId", ""))), true)
	UI.anchor(background, 0, 0, 1, 1)
	background.modulate = Color(0.3, 0.34, 0.3)
	add_child(background)
	var image_id := String(node.get("eventCgId", ""))
	if image_id.is_empty(): image_id = String(node.get("speakerImageId", ""))
	if image_id.is_empty():
		var character: Dictionary = store.get_entity("characters", String(event_data.get("characterId", "")))
		if not character.is_empty():
			# Captured characters are never shown smiling in the lair: capture,
			# room and pregnancy story events fall back to the frightened portrait.
			var event_id := String(event_data.get("id", ""))
			if event_id.begins_with("capture_") or event_id.begins_with("room_") or event_id.begins_with("haru_") or event_id.begins_with("pregnancy_") or event_id.begins_with("postbirth_") or event_id.begins_with("hara_max_"):
				image_id = store.character_asset_id(character, "capturedImageId", "")
			if image_id.is_empty(): image_id = store.character_asset_id(character, "imageId", "")
	var illustration := UI.art(store.load_texture(image_id))
	illustration.name = "EventCG"
	UI.anchor(illustration, 0, 0, 1, 1)
	add_child(illustration)
	heading = UI.label("◆  %s     %02d / %02d" % [event_data.get("displayName", ""), node_index + 1, nodes.size()], 15, UI.GOLD)
	UI.anchor(heading, 0.025, 0.025, 0.83, 0.09)
	heading.add_theme_color_override("font_shadow_color", Color.BLACK)
	heading.add_theme_constant_override("shadow_offset_x", 2)
	heading.add_theme_constant_override("shadow_offset_y", 2)
	add_child(heading)
	dialogue = PanelContainer.new()
	dialogue.name = "Dialogue"
	UI.anchor(dialogue, 0.035, 0.69, 0.965, 0.91)
	dialogue.add_theme_stylebox_override("panel", UI.textwindow_style())
	add_child(dialogue)
	var speaker_name := String(node.get("speaker", ""))
	if not speaker_name.is_empty() and speaker_name != "地の文":
		var plate := PanelContainer.new()
		plate.name = "NamePlate"
		plate.add_theme_stylebox_override("panel", UI.name_plate())
		UI.anchor(plate, 0.055, 0.648, 0.42, 0.70)
		add_child(plate)
		var plate_label := UI.label(speaker_name, 19, Color("4a2436"))
		plate_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		plate.add_child(plate_label)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 7)
	dialogue.add_child(column)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	copy = UI.label(String(node.get("text", "")), int(preferences.get("fontSize", 22)))
	copy.add_theme_constant_override("line_spacing", 10)
	copy.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy.visible_characters = 0
	scroll.add_child(copy)
	dialogue.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			_forward()
			accept_event()
	)
	advance_mark = UI.label("▼", 16, UI.GOLD)
	advance_mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	UI.anchor(advance_mark, 0.90, 0.845, 0.955, 0.90)
	advance_mark.visible = false
	add_child(advance_mark)
	toolbar = HBoxContainer.new()
	UI.anchor(toolbar, 0.035, 0.925, 0.965, 0.985)
	toolbar.add_theme_constant_override("separation", 8)
	add_child(toolbar)
	var hint := UI.label("Space / Enter  文章送り", 13, UI.MUTED)
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	toolbar.add_child(hint)
	toolbar.add_child(UI.button("履歴", func(): _toggle_history()))
	auto_button = UI.button("自動", func():
		preferences.auto = not preferences.get("auto", false)
		elapsed = 0
		_update_auto()
	)
	toolbar.add_child(auto_button)
	toolbar.add_child(UI.button("文字 ＋", func():
		preferences.fontSize = 28 if int(preferences.get("fontSize", 22)) == 22 else 22
		copy.add_theme_font_size_override("font_size", int(preferences.fontSize))
	))
	toolbar.add_child(UI.button("セリフ表示切替", _toggle_art))
	toolbar.add_child(UI.button("イベントをスキップ", func():
		if moving: return
		moving = true
		skip_requested.emit()
	))
	var next := UI.button("イベント完了" if last_page else "次へ", _forward, true)
	next.custom_minimum_size.x = 136
	toolbar.add_child(next)
	# Returning from image-only mode is always visible and does not advance the story.
	var restore := UI.button("表示  [H]", _toggle_art)
	UI.anchor(restore, 0.855, 0.018, 0.975, 0.078)
	add_child(restore)
	history_panel = PanelContainer.new()
	UI.anchor(history_panel, 0.12, 0.10, 0.88, 0.88)
	history_panel.add_theme_stylebox_override("panel", UI.panel(Color("111811fa")))
	history_panel.visible = false
	add_child(history_panel)
	var history_box := VBoxContainer.new()
	history_panel.add_child(history_box)
	history_box.add_child(UI.button("会話履歴を閉じる", _toggle_history))
	var history_scroll := ScrollContainer.new()
	history_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	history_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	history_box.add_child(history_scroll)
	var history_lines := VBoxContainer.new()
	history_lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	history_lines.add_theme_constant_override("separation", 14)
	history_scroll.add_child(history_lines)
	for line in history:
		var entry := UI.label("%s\n%s" % [line.get("speaker", ""), line.get("text", "")], 19)
		entry.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		history_lines.add_child(entry)
	_update_auto()
	set_process(true)

func _process(delta: float) -> void:
	if moving or history_open or not dialogue.visible: return
	reveal += delta * 48.0
	copy.visible_characters = mini(int(reveal), copy.text.length())
	if advance_mark:
		var done := copy.visible_characters >= copy.text.length()
		advance_mark.visible = done and dialogue.visible
		if done:
			advance_mark.modulate.a = 0.45 + 0.55 * absf(sin(Time.get_ticks_msec() * 0.004))
	if copy.visible_characters >= copy.text.length():
		elapsed += delta
		# Event completion stays explicit: it may resolve a turn or start a battle.
		if preferences.get("auto", false) and not last_page and elapsed >= maxf(2.0, copy.text.length() * 0.045):
			_forward()

func _forward() -> void:
	if moving or history_open: return
	if not dialogue.visible:
		_toggle_art()
		return
	if reveal < copy.text.length():
		reveal = float(copy.text.length())
		copy.visible_characters = copy.text.length()
		return
	moving = true
	advance_requested.emit()

func _toggle_art() -> void:
	if history_open: _toggle_history()
	dialogue.visible = not dialogue.visible
	toolbar.visible = dialogue.visible
	heading.visible = dialogue.visible

func _toggle_history() -> void:
	history_open = not history_open
	history_panel.visible = history_open
	elapsed = 0

func _update_auto() -> void:
	auto_button.text = "自動 ON" if preferences.get("auto", false) else "自動 OFF"

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_SPACE, KEY_ENTER:
				_forward()
				accept_event()
			KEY_H:
				_toggle_art()
				accept_event()
			KEY_ESCAPE:
				if history_open: _toggle_history()
				elif not dialogue.visible: _toggle_art()
				accept_event()
