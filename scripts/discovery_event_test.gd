extends SceneTree
const MODEL = preload("res://scripts/game_model.gd")
var failures: Array[String] = []
var checks := 0
func _initialize() -> void: call_deferred("run")
func check(ok: bool, detail: String) -> void:
	checks += 1
	if not ok: failures.append(detail)
func run() -> void:
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	var model = game.model
	model.capture_character("village_girl_01", "fixture")
	model.complete_tutorial("village_girl_01")
	game._do_dispatch()
	check(game.screen_mode == "base", "Dispatch button must not open event")
	check(model.pending_discovery_events().is_empty(), "Arrival not ready before end turn")
	check(model.state.get("discoveryEventQueue", []).size() == 1, "Village arrival queued")
	var path := "user://discovery_event_test.json"
	model.save_to_path(path)
	var restored = MODEL.new()
	restored.reset(model.content)
	check(restored.load_from_path(path), "Waiting arrival loads")
	check(restored.pending_discovery_events().is_empty(), "Load does not show arrival early")
	game._do_sleep()
	check(game.screen_mode == "event", "End turn automatically opens arrival")
	check(model.pending_discovery_events().size() == 1, "Ready arrival retained until completion")
	model.save_to_path(path)
	restored.load_from_path(path)
	check(restored.pending_discovery_events().size() == 1, "Unfinished arrival survives reload")
	var eid: String = restored.pending_discovery_events()[0].eventId
	restored.complete_event(eid)
	restored.complete_event(eid)
	check(restored.pending_discovery_events().is_empty(), "Completed arrival is not repeated")
	restored.capture_character("town_girl_01", "fixture")
	restored.state.dispatchCount = 3
	restored.dispatch_exploration()
	check(restored.pending_discovery_events().is_empty(), "Town arrival waits for end turn")
	restored.end_current_turn()
	check(restored.pending_discovery_events().size() == 1 and restored.pending_discovery_events()[0].eventId != eid, "Town girl has a separate arrival event")
	model.reset(game.store.data)
	model.capture_character("village_girl_01", "fixture")
	model.complete_tutorial("village_girl_01")
	model.capture_character("village_girl_02", "fixture")
	model.capture_character("mage_apprentice", "fixture")
	model.state.stages.stage_thriving_town.progress = 1
	game.current_stage_id = "stage_thriving_town"
	game._stage_command("search")
	check(game.screen_mode == "stage", "Nonbattle stage recruitment must not open event immediately")
	check(model.state.characters.has("town_girl_01"), "Stage search recruits town girl")
	check(model.pending_discovery_events().is_empty(), "Stage arrival waits")
	game._do_sleep()
	check(game.screen_mode == "event" and model.pending_discovery_events().size() == 1, "Stage arrival opens on end turn")
	var multi: Dictionary = game.store.data.duplicate(true)
	for milestone in multi.dispatchCharacters:
		milestone.dispatchCount = 1
		milestone.condition = {}
	restored.reset(multi)
	restored.dispatch_exploration()
	restored.end_current_turn()
	check(restored.pending_discovery_events().size() == 2, "Multiple character arrivals are retained")
	restored.complete_event(String(restored.pending_discovery_events()[0].eventId))
	check(restored.pending_discovery_events().size() == 1, "Completing one arrival preserves the next")
	DirAccess.remove_absolute(path)
	print("DISCOVERY_EVENT_%s checks=%d failures=%s" % ["PASS" if failures.is_empty() else "FAIL", checks, failures])
	game.queue_free()
	await process_frame
	await create_timer(0.15).timeout
	quit(0 if failures.is_empty() else 1)
