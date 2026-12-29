extends SceneTree
var game
var failures: Array[String] = []
var checks := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures.append(message)

func _capture(name: String) -> void:
	if DisplayServer.get_name() != "headless":
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://%s.png" % name)

func _run() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	var original_se: float = game.sound_director.volume
	game.sound_director.set_volume(.5, false)
	game._show_battle("battle_mage_apprentice")
	game.model.state.goblinCount = 20
	game.model.active_battle.partyCurrentHp = 100
	game.model.active_battle.partyMaxHp = 100
	game.model.active_battle.enemyCurrentHp = 999
	game.model.active_battle.enemyMaxHp = 999
	game.model.active_battle.cutinShown = true
	game._update_battle_widgets()
	await process_frame
	_check(game.battle_widgets.squad.active_count == game.model.active_goblin_count(game.model.active_battle.partyCurrentHp), "Formation reflects current troop count")
	await _capture("v31_battle_orders")
	for action in ["attack", "guard", "focus", "attack"]:
		var predicted: Dictionary = game.model.get_battle_forecast(action)
		var counters: int = game.model.active_battle.enemyAttackCount
		game._battle_attack(action)
		game._battle_attack(action)
		_check(game.battle_busy, "Commands lock during playback")
		await create_timer(0.45).timeout
		await _capture("v31_effect_" + action)
		var deadline := Time.get_ticks_msec() + 10000
		while game.battle_busy and Time.get_ticks_msec() < deadline: await process_frame
		_check(not game.battle_busy, "Playback completes")
		_check(game.model.active_battle.enemyAttackCount == counters + 1, "Double click resolves only one command")
		_check(game.model.active_battle.partyCurrentHp == predicted.partyHpAfter, "Animated counter matches forecast")
		_check(game.model.active_battle.enemyCurrentHp == predicted.enemyHpAfter, "Animated attack matches forecast")
		_check(not game.effect_player.is_playing(), "Effect playback releases its lock")
		_check(game.sound_director.last_played == ("counter" if action == "attack" else "block"), "Counter animation plays the corresponding SE")
		_check(game.battle_widgets.squad.motion == 0.0, "Formation returns to origin")
	game.model.capture_character("village_girl_01", "test")
	game.model.complete_tutorial("village_girl_01")
	game._show_base()
	game.sound_director.set_volume(original_se, false)
	await _capture("v31_hideout")
	for failure in failures: push_error(failure)
	print("BATTLE_PRESENTATION_%s checks=%d" % ["PASS" if failures.is_empty() else "FAIL", checks])
	quit(0 if failures.is_empty() else 1)
