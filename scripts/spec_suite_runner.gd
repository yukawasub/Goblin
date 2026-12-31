extends SceneTree
## 単体スイート実行用ランナー (2026-12-31 仕様変更の検証用)。
## Usage: godot --path . -s scripts/spec_suite_runner.gd -- <suite>
##   suite = acceptance | adult | final | progression
const STORE := preload("res://scripts/data_store.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var suite := String(args[0]) if args.size() > 0 else "acceptance"
	var store = STORE.new()
	if not store.load_from_path():
		print("SUITE_RUNNER_FAIL: store load failed: ", store.errors)
		quit(1)
		return
	var started := Time.get_ticks_msec()
	var result: Dictionary = {}
	match suite:
		"acceptance":
			result = preload("res://scripts/campaign_v4_acceptance.gd").new().run(store.data)
		"adult":
			result = preload("res://scripts/adult_core_cycle_test.gd").new().run(store.data)
		"final":
			result = preload("res://scripts/final_completion_test.gd").new().run(store.data)
		"progression":
			result = preload("res://scripts/full_progression_test.gd").new().run(store.data)
		_:
			print("SUITE_RUNNER_FAIL: unknown suite ", suite)
			quit(1)
			return
	var elapsed := (Time.get_ticks_msec() - started) / 1000.0
	print("SUITE %s ok=%s checks=%s elapsed=%.1fs failures=%s" % [suite, str(result.get("ok", false)), str(result.get("checks", -1)), elapsed, str(result.get("failures", []))])
	quit(0 if bool(result.get("ok", false)) else 1)
