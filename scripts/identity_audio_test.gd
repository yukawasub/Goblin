extends SceneTree
var checks := 0
var failures: Array[String] = []
func _initialize() -> void: call_deferred("_run")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures.append(message)
func squads(node: Node) -> int:
	var count := 1 if node.get_script() == preload("res://scripts/ui/goblin_squad.gd") else 0
	for child in node.get_children(): count += squads(child)
	return count
func _run() -> void:
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	var music = game.music_director
	check(music.tracks.size() == 5, "All five WAV themes load")
	for key in music.tracks:
		var stream: AudioStreamWAV = music.tracks[key]
		check(stream.stereo and stream.get_length() > 30, "Stereo theme contains the full composition")
		check(stream.loop_mode == AudioStreamWAV.LOOP_FORWARD and stream.loop_end > 0, "Theme has a valid sample loop")
	await create_timer(1).timeout
	check(music.active_track == "hideout" and music.players[music.current].playing, "Title starts hideout music")
	game._show_base()
	await process_frame
	check(squads(game) == 0, "Hideout has no goblin depiction")
	game._show_battle("battle_mage_apprentice")
	await create_timer(1).timeout
	check(squads(game) == 1 and game.battle_widgets.squad.sprite != null, "Battle uses the registered warrior sprite")
	check(music.active_track == "battle" and music.players[music.current].playing, "Battle crossfade starts the battle theme")
	check(not music.players[1-music.current].playing, "Outgoing theme stops after crossfade")
	var image: Image = game.battle_widgets.squad.sprite.get_image()
	check(image.get_pixel(0,0).a == 0 and image.get_pixel(500,400).a > .9, "Warrior has transparent background and opaque body")
	var before: float = music.volume
	music.set_volume(0, false)
	check(AudioServer.is_bus_mute(music.bus_index), "Zero volume mutes music")
	music.set_volume(before, false)
	check(not AudioServer.is_bus_mute(music.bus_index) if before > 0 else AudioServer.is_bus_mute(music.bus_index), "User volume is restored")
	for key in ["turn","food","goblins","abilities","explore","event","dispatch","attack","guard","focus","save","load","gallery","home","music"]:
		check(preload("res://scripts/ui/engraved_icons.gd").texture(key) != null, "Icon loads: " + key)
	game._show_title()
	await create_timer(1).timeout
	check(music.active_track == "hideout", "Leaving battle restores title theme")
	for pair in [["base","hideout"],["rooms","hideout"],["result","hideout"],["map","exploration"],["stage","exploration"],["event","event"],["gallery","event"],["game_over","event"],["ending","ending"]]:
		game.screen_mode = pair[0]
		await process_frame
		await process_frame
		check(music.active_track == pair[1], "Scene routes to correct BGM: " + pair[0])
	await create_timer(1).timeout
	check(not music.players[1-music.current].playing, "Rapid scene changes leave only one track playing")
	var sound = game.sound_director
	check(sound.clips.size() == 9, "All nine SE load")
	var original_se: float = sound.volume
	sound.set_volume(.5, false)
	for key in sound.clips:
		sound.play(key)
		check(sound.last_played == key and sound.voices[(sound.next_voice+5)%6].playing, "SE starts: " + key)
	var test_button := Button.new()
	game.add_child(test_button)
	await create_timer(.06).timeout
	test_button.pressed.emit()
	check(sound.last_played == "click", "New buttons automatically receive click SE")
	var music_volume: float = music.volume
	sound.set_volume(0, false)
	check(AudioServer.is_bus_mute(sound.bus_index) and music.volume == music_volume, "SE mute is independent of BGM")
	var count: int = sound.play_count
	sound.play("attack")
	check(count == sound.play_count, "Muted SE creates no playback")
	sound.set_volume(original_se, false)
	game.queue_free()
	await process_frame
	await create_timer(0.15).timeout
	for failure in failures: push_error(failure)
	print("IDENTITY_AUDIO_%s checks=%d" % ["PASS" if failures.is_empty() else "FAIL", checks])
	quit(0 if failures.is_empty() else 1)
