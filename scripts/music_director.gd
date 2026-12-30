extends CanvasLayer
## Scene-specific looping themes with interruptible crossfades and independent volume.
var host: Node
var players: Array[AudioStreamPlayer] = []
var tracks: Dictionary = {}
var active_track := ""
var current := 0
var fade: Tween
var volume := 0.45
var bus_index := -1
var panel: PanelContainer
var slider: HSlider

static func _external_roots() -> Array[String]:
	var roots: Array[String] = []
	var exe_dir := OS.get_executable_path().get_base_dir()
	if not exe_dir.is_empty():
		roots.append(exe_dir.path_join("data_user"))
	var res_dir := ProjectSettings.globalize_path("res://")
	if not res_dir.is_empty():
		var dev_root := res_dir.path_join("data_user")
		if not roots.has(dev_root):
			roots.append(dev_root)
	return roots


static func _resolve_audio(rel_path: String) -> String:
	for root in _external_roots():
		var candidate := root.path_join(rel_path)
		if FileAccess.file_exists(candidate):
			return candidate
	return "res://" + rel_path


static func _load_wav(path: String) -> AudioStreamWAV:
	# res:// audio only exists as an imported .sample inside exported builds,
	# so it must go through the resource loader; real filesystem paths (the
	# data_user override) are decoded directly from the file.
	if path.begins_with("res://"):
		return load(path) as AudioStreamWAV
	return AudioStreamWAV.load_from_file(path)


func setup(game: Node) -> void:
	host = game
	layer = 30
	bus_index = AudioServer.get_bus_index("GoblinMusic")
	if bus_index < 0:
		AudioServer.add_bus()
		bus_index = AudioServer.bus_count - 1
		AudioServer.set_bus_name(bus_index, "GoblinMusic")
	var settings: Dictionary = host.store.data.settings.get("audio", {})
	var defaults := {"hideout":"hollow_lantern", "exploration":"winding_paths", "battle":"iron_march", "event":"embers_and_echoes", "ending":"fallen_crown"}
	for key in defaults:
		var fallback := "assets/audio/%s.wav" % defaults[key]
		var path := String(settings.get(key + "Path", fallback))
		if not path.begins_with("assets/") or ".." in path or not path.ends_with(".wav"): continue
		var stream := _load_wav(_resolve_audio(path))
		if stream != null:
			stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
			stream.loop_begin = 0
			stream.loop_end = roundi(stream.get_length() * stream.mix_rate)
			tracks[key] = stream
	for index in range(2):
		var player := AudioStreamPlayer.new()
		player.bus = "GoblinMusic"
		add_child(player)
		players.append(player)
	var preferences := ConfigFile.new()
	preferences.load("user://audio.cfg")
	set_volume(float(preferences.get_value("music", "volume", settings.get("volume", 0.45))), false)
	_build_controls()

func _process(_delta: float) -> void:
	if host == null: return
	var theme := theme_for_screen(String(host.screen_mode))
	if host.screen_mode == "event" and host.model.state.get("ending", false): theme = "ending"
	play_theme(theme)

func theme_for_screen(mode: String) -> String:
	match mode:
		"battle": return "battle"
		"map", "stage": return "exploration"
		"event", "gallery", "game_over": return "event"
		"ending": return "ending"
		_: return "hideout"

func _exit_tree() -> void:
	if fade and fade.is_valid(): fade.kill()
	for player in players:
		player.stop()
		player.stream = null
	tracks.clear()

func play_theme(key: String) -> void:
	if key == active_track or not tracks.has(key): return
	active_track = key
	if fade and fade.is_valid(): fade.kill()
	var outgoing := players[current]
	current = 1 - current
	var incoming := players[current]
	incoming.stop()
	incoming.stream = tracks[key]
	incoming.volume_linear = 0.0
	incoming.play()
	fade = create_tween().set_parallel(true)
	fade.tween_property(outgoing, "volume_linear", 0.0, 0.8)
	fade.tween_property(incoming, "volume_linear", 1.0, 0.8)
	fade.chain().tween_callback(outgoing.stop)

func set_volume(value: float, persist := true) -> void:
	volume = clampf(value, 0.0, 1.0)
	AudioServer.set_bus_volume_db(bus_index, linear_to_db(volume) if volume > 0 else -80.0)
	AudioServer.set_bus_mute(bus_index, volume == 0)
	if persist:
		var preferences := ConfigFile.new()
		preferences.load("user://audio.cfg")
		preferences.set_value("music", "volume", volume)
		preferences.save("user://audio.cfg")

func _build_controls() -> void:
	var screen := Control.new()
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(screen)
	var button := Button.new()
	button.text = "音量"
	button.icon = preload("res://scripts/ui/engraved_icons.gd").texture("music")
	button.expand_icon = true
	button.add_theme_constant_override("icon_max_width", 20)
	button.tooltip_text = "音量を調整・消音"
	# Same torn-plate button language as every other button in the game.
	var theme_ui := preload("res://scripts/ui/game_theme.gd")
	button.add_theme_stylebox_override("normal", theme_ui.plate_button_style("stone_dark"))
	button.add_theme_stylebox_override("hover", theme_ui.plate_button_style("stone_dark", "hover"))
	button.add_theme_stylebox_override("pressed", theme_ui.plate_button_style("stone_dark", "pressed"))
	button.add_theme_stylebox_override("focus", theme_ui.focus_style())
	button.add_theme_color_override("font_color", theme_ui.BTN_TEXT)
	button.add_theme_color_override("font_hover_color", theme_ui.BTN_TEXT)
	button.add_theme_color_override("font_pressed_color", theme_ui.BTN_TEXT)
	button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	button.position = Vector2(-112, 8)
	button.size = Vector2(100, 32)
	screen.add_child(button)
	panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", preload("res://scripts/ui/game_theme.gd").panel())
	panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	panel.position = Vector2(-270, 45)
	panel.custom_minimum_size = Vector2(250, 95)
	panel.visible = false
	screen.add_child(panel)
	var box := VBoxContainer.new()
	panel.add_child(box)
	var label := Label.new()
	label.text = "BGM音量（左端で消音）"
	box.add_child(label)
	slider = HSlider.new()
	slider.min_value = 0
	slider.max_value = 1
	slider.step = 0.01
	slider.value = volume
	slider.custom_minimum_size = Vector2(200, 30)
	box.add_child(slider)
	slider.value_changed.connect(set_volume)
	var se_label := Label.new()
	se_label.text = "SE音量（左端で消音）"
	box.add_child(se_label)
	var se_slider := HSlider.new()
	se_slider.name = "SEVolume"
	se_slider.min_value = 0
	se_slider.max_value = 1
	se_slider.step = .01
	se_slider.value = host.sound_director.volume
	se_slider.custom_minimum_size = Vector2(200,30)
	box.add_child(se_slider)
	se_slider.value_changed.connect(host.sound_director.set_volume)
	button.pressed.connect(func(): panel.visible = not panel.visible)
