extends SceneTree
## Rework verification: genuine battle-triggered cut-in with the new design.
## 4 goblins deal 8 damage to Mina (12 HP), crossing the 50% cut-in
## threshold without ending the battle (same setup as full_capture_fixups).
## Run: xvfb-run -a godot --path . -s scripts/rework_battle_capture.gd
var game
var base_dir := ""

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

func _run() -> void:
	base_dir = ProjectSettings.globalize_path("res://docs/verification/text-cutin-rework-2026-12-30")
	DirAccess.make_dir_recursive_absolute(base_dir)
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	await wait(0.6)
	game.model.state["goblinCount"] = 4
	game._show_battle("battle_tutorial_village_01")
	await wait(0.9)
	var triggered := false
	for step in range(6):
		if game.screen_mode != "battle":
			break
		press("勢力攻撃")
		for poll in range(80):
			await wait(0.1)
			if game.cutin_player.is_playing():
				await wait(0.5)
				await shot("cutin_battle_triggered_mina")
				triggered = true
				break
			if not game.battle_busy and poll > 20:
				break
		if triggered:
			break
	print("CUTIN_TRIGGERED=", triggered)
	quit(0 if triggered else 1)
