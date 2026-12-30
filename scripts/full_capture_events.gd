extends SceneTree
## Full-capture Phase 2, part 1: every event in game_data, captured through
## the game's own event reader (the same display the gallery replay uses).
## For each event: node 0, plus the first node carrying a dedicated CG
## (asset type "event_cg" or a birth_* CG) when one exists.
## Chunking via env CAPTURE_FROM / CAPTURE_TO (indices into the sorted
## event id list). Run non-headless (Xvfb):
##   xvfb-run -a godot --path . -s scripts/full_capture_events.gd
var game
var out_dir := ""
var reader_script: GDScript = preload("res://scripts/ui/event_reader.gd")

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
	out_dir = ProjectSettings.globalize_path("res://docs/verification/full-capture-2026-12-30/events")
	DirAccess.make_dir_recursive_absolute(out_dir)
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	await wait(0.6)
	# Dedicated-CG asset ids: full scene CGs, not character portraits.
	var dedicated := {}
	for asset in game.store.data.get("assets", []):
		var asset_id := String(asset.get("id", ""))
		if String(asset.get("type", "")) == "event_cg" or asset_id.begins_with("birth_"):
			dedicated[asset_id] = true
	var events: Array = game.store.data.get("events", []).duplicate()
	events.sort_custom(func(a: Dictionary, b: Dictionary): return String(a.get("id", "")) < String(b.get("id", "")))
	var from_index := int(OS.get_environment("CAPTURE_FROM")) if OS.has_environment("CAPTURE_FROM") else 0
	var to_index := int(OS.get_environment("CAPTURE_TO")) if OS.has_environment("CAPTURE_TO") else events.size()
	to_index = mini(to_index, events.size())
	print("CAPTURE_EVENTS range=", from_index, "..", to_index, " of ", events.size())
	for index in range(from_index, to_index):
		var event_data: Dictionary = events[index]
		var event_id := String(event_data.get("id", ""))
		var nodes: Array = event_data.get("nodes", [])
		if nodes.is_empty():
			print("NO_NODES ", event_id)
			continue
		var targets: Array = [0]
		for node_index in range(nodes.size()):
			if dedicated.has(String(nodes[node_index].get("eventCgId", ""))):
				if node_index != 0:
					targets.append(node_index)
				break
		for target in targets:
			game._show_event_node(event_data, int(target), Callable(), true)
			await process_frame
			await process_frame
			var reader := _find_reader(game)
			if reader:
				reader.set("reveal", 1000000.0)
			await process_frame
			var suffix := "" if int(target) == 0 else "__cg"
			await shot(out_dir.path_join(event_id + suffix + ".png"))
		if index % 25 == 0:
			print("PROGRESS ", index, "/", events.size())
	print("CAPTURE_EVENTS_DONE ", from_index, "..", to_index)
	quit(0)
