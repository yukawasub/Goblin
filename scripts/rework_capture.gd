extends SceneTree
## Verification capture for the 2026-12-30 text/cutin rework:
##  - sample rewritten events (pleasure-max / force-max / capture / hara)
##  - white-flash mid-flash shot on a flagged node
##  - new cut-in displays for all 13 characters + one activation-style shot
## Run: xvfb-run -a godot --path . -s scripts/rework_capture.gd
var game
var base_dir := ""
var reader_script: GDScript = preload("res://scripts/ui/event_reader.gd")

const ALL_CHARACTERS := ["village_girl_01", "village_girl_02", "mage_apprentice", "town_girl_01", "town_girl_02", "adventurer_apprentice", "swordswoman", "sister", "mage", "knight", "maid", "thief", "princess"]
const SAMPLE_EVENTS := [
	["room_village_girl_02_action_b_kai_max", 0, "event_pleasure_kai_max"],
	["room_knight_action_a_ze_max", 0, "event_force_ze_max"],
	["room_princess_action_c_default", 0, "event_hara_default"],
	["capture_sister", 0, "event_capture_open"],
	["capture_sister", 2, "event_capture_climax"],
]

func _initialize() -> void:
	call_deferred("_run")

func wait(seconds: float) -> void:
	await create_timer(seconds).timeout

func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	image.save_png(base_dir.path_join(name + ".png"))
	print("SHOT ", name)

func _find_reader(node: Node) -> Control:
	if node.get_script() == reader_script:
		return node
	for child in node.get_children():
		var found := _find_reader(child)
		if found:
			return found
	return null

func _run() -> void:
	base_dir = ProjectSettings.globalize_path("res://docs/verification/text-cutin-rework-2026-12-30")
	DirAccess.make_dir_recursive_absolute(base_dir)
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	await wait(0.6)
	var events := {}
	for event_data in game.store.data.get("events", []):
		events[String(event_data.get("id", ""))] = event_data
	for spec in SAMPLE_EVENTS:
		var event_data: Dictionary = events[spec[0]]
		game._show_event_node(event_data, int(spec[1]), Callable(), true)
		await process_frame
		await process_frame
		var reader := _find_reader(game)
		if reader:
			reader.set("reveal", 1000000.0)
		if spec[0] == "capture_sister" and int(spec[1]) == 2:
			await wait(0.10)
			await shot("event_capture_climax_flash")
			await wait(1.2)
		await shot(spec[2])
	# Cut-ins over the base screen.
	game.model.state["ending"] = false
	game.model.state["gameOver"] = false
	game._show_base("カットイン撮影")
	await wait(0.7)
	for character_id in ALL_CHARACTERS:
		var character: Dictionary = game.model.get_entity("characters", character_id)
		var texture: Texture2D = game._portrait_texture(game.store.character_asset_id(character, "cutinImageId", ""))
		game.cutin_player.play_cutin(StringName("recruitable_half_hp"), texture, String(character.get("displayName", "")))
		await wait(0.85)
		await shot("cutin_" + character_id)
		await game.cutin_player.cutin_finished
		await wait(0.2)
	print("REWORK_CAPTURE_DONE")
	quit(0)
