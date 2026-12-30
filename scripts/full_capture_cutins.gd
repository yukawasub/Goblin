extends SceneTree
## Full-capture Phase 2, cut-in displays re-shot over the base screen
## (the first pass ran while the ending event intercepted _show_base).
##   xvfb-run -a godot --path . -s scripts/full_capture_cutins.gd
var game
var base_dir := ""

const ALL_CHARACTERS := ["village_girl_01", "village_girl_02", "mage_apprentice", "town_girl_01", "town_girl_02", "adventurer_apprentice", "swordswoman", "sister", "mage", "knight", "maid", "thief", "princess"]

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

func _run() -> void:
	base_dir = ProjectSettings.globalize_path("res://docs/verification/full-capture-2026-12-30/cutins")
	DirAccess.make_dir_recursive_absolute(base_dir)
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	await wait(0.6)
	game.model.state["ending"] = false
	game.model.state["gameOver"] = false
	game._show_base("カットイン撮影")
	await wait(0.7)
	print("backdrop mode=", game.screen_mode)
	for character_id in ALL_CHARACTERS:
		var character: Dictionary = game.model.get_entity("characters", character_id)
		var texture: Texture2D = game._portrait_texture(game.store.character_asset_id(character, "cutinImageId", ""))
		game.cutin_player.play_cutin(StringName("recruitable_half_hp"), texture, String(character.get("displayName", "")))
		await wait(0.85)
		await shot(character_id + "_cutin")
		await game.cutin_player.cutin_finished
		await wait(0.2)
	print("CAPTURE_CUTINS_DONE")
	quit(0)
