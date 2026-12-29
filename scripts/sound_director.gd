extends Node
var clips: Dictionary = {}
var voices: Array[AudioStreamPlayer] = []
var next_voice := 0
var bus_index := -1
var volume := 0.55
var last_click := -1000
var last_played := ""
var play_count := 0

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


func setup(default_volume: float) -> void:
	bus_index = AudioServer.get_bus_index("GoblinSE")
	if bus_index < 0:
		AudioServer.add_bus()
		bus_index = AudioServer.bus_count - 1
		AudioServer.set_bus_name(bus_index, "GoblinSE")
	for key in ["click","attack","power","block","focus","counter","win","lose","page"]:
		var stream := _load_wav(_resolve_audio("assets/audio/se/%s.wav" % key))
		if stream != null: clips[key] = stream
	for index in range(6):
		var voice := AudioStreamPlayer.new()
		voice.bus = "GoblinSE"
		add_child(voice)
		voices.append(voice)
	var preferences := ConfigFile.new()
	preferences.load("user://audio.cfg")
	set_volume(float(preferences.get_value("se", "volume", default_volume)), false)
	_bind_tree(get_tree().root)
	get_tree().node_added.connect(_bind_button)

func _bind_tree(node: Node) -> void:
	_bind_button(node)
	for child in node.get_children(): _bind_tree(child)

func _bind_button(node: Node) -> void:
	if node is BaseButton and not node.has_meta("se_bound"):
		node.set_meta("se_bound", true)
		node.pressed.connect(play.bind("click"))

func play(key: String) -> void:
	if not clips.has(key) or volume <= 0: return
	if key == "click":
		if Time.get_ticks_msec() - last_click < 45: return
		last_click = Time.get_ticks_msec()
	var voice := voices[next_voice]
	next_voice = (next_voice + 1) % voices.size()
	voice.stream = clips[key]
	voice.play()
	last_played = key
	play_count += 1

func set_volume(value: float, persist := true) -> void:
	volume = clampf(value,0,1)
	AudioServer.set_bus_volume_db(bus_index, linear_to_db(volume) if volume > 0 else -80.0)
	AudioServer.set_bus_mute(bus_index, volume == 0)
	if persist:
		var preferences := ConfigFile.new()
		preferences.load("user://audio.cfg")
		preferences.set_value("se","volume",volume)
		preferences.save("user://audio.cfg")

func _exit_tree() -> void:
	for voice in voices:
		voice.stop()
		voice.stream = null
	clips.clear()
