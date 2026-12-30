extends SceneTree
## assault-direct verification: capture the events that received the new
## direct assault CG (Rita, village_girl_02) through the game's own event
## reader, at the first node carrying cg_assault_direct_village_girl_02.
## Run non-headless (Xvfb):
##   xvfb-run -a godot --path . -s scripts/assault_direct_screenshots.gd
var game
var out_dir := ""
var reader_script: GDScript = preload("res://scripts/ui/event_reader.gd")

const TARGET_EVENTS := [
	"room_village_girl_02_action_a_zemax",
	"room_village_girl_02_action_c_kaimax",
]
const DIRECT_CG := "cg_assault_direct_village_girl_02"


func _initialize() -> void:
	call_deferred("_run")


func wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	image.save_png(path)
	print("SHOT ", path.get_file())


func _find_reader(node: Node) -> Control:
	if node.get_script() == reader_script:
		return node
	for child in node.get_children():
		var found := _find_reader(child)
		if found:
			return found
	return null


func _run() -> void:
	out_dir = ProjectSettings.globalize_path("res://docs/verification/assault-direct-2026-12-30")
	DirAccess.make_dir_recursive_absolute(out_dir)
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	await wait(0.6)
	var events := {}
	for event_data in game.store.data.get("events", []):
		events[String(event_data.get("id", ""))] = event_data
	for event_id in TARGET_EVENTS:
		var event_data: Dictionary = events[event_id]
		var nodes: Array = event_data.get("nodes", [])
		var target := 0
		for node_index in range(nodes.size()):
			if String(nodes[node_index].get("eventCgId", "")) == DIRECT_CG:
				target = node_index
				break
		game._show_event_node(event_data, target, Callable(), true)
		await process_frame
		await process_frame
		var reader := _find_reader(game)
		if reader:
			reader.set("reveal", 1000000.0)
		await process_frame
		await shot(out_dir.path_join(event_id + ".png"))
	print("ASSAULT_DIRECT_CAPTURE_DONE")
	quit(0)
