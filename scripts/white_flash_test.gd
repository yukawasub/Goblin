extends SceneTree
## White-flash演出の検証:
##  - データ側: whiteFlash フラグが想定件数 (部屋195 + 捕獲13 = 208) 立っている
##  - 再生側: フラグ付きノードで EventReader に WhiteFlash が生成され
##    flash_triggered が立つ / フラグなしノードでは生成されない
## Run: xvfb-run -a godot --path . -s scripts/white_flash_test.gd
const READER := preload("res://scripts/ui/event_reader.gd")
const STORE := preload("res://scripts/data_store.gd")

var failures: Array[String] = []

func check(cond: bool, label: String) -> void:
	if cond:
		print("  ok: ", label)
	else:
		failures.append(label)
		print("  FAIL: ", label)

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var store = STORE.new()
	if not store.load_from_path():
		print("WHITE_FLASH_TEST_FAIL: store load failed: ", store.errors)
		quit(1)
		return
	var flagged := 0
	var flagged_event: Dictionary = {}
	var plain_event: Dictionary = {}
	for event_data in store.data.get("events", []):
		for node in event_data.get("nodes", []):
			if bool(node.get("whiteFlash", false)):
				flagged += 1
				if flagged_event.is_empty():
					flagged_event = event_data
		if plain_event.is_empty() and String(event_data.get("id", "")).begins_with("haru_"):
			plain_event = event_data
	check(flagged == 208, "whiteFlash flags == 208 (got %d)" % flagged)
	# Flagged node: reader must create the flash overlay.
	var host := Control.new()
	host.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(host)
	var reader = READER.new()
	host.add_child(reader)
	var nodes: Array = flagged_event.get("nodes", [])
	var flagged_index := -1
	for i in range(nodes.size()):
		if bool(nodes[i].get("whiteFlash", false)):
			flagged_index = i
			break
	reader.setup(store, flagged_event, flagged_index, [], {})
	await process_frame
	await process_frame
	check(reader.flash_triggered, "reader.flash_triggered on flagged node")
	check(reader.find_child("WhiteFlash", true, false) != null, "WhiteFlash overlay exists on flagged node")
	reader.queue_free()
	await process_frame
	# Unflagged node: no flash.
	var reader2 = READER.new()
	host.add_child(reader2)
	reader2.setup(store, plain_event, 0, [], {})
	await process_frame
	await process_frame
	check(not reader2.flash_triggered, "no flash on unflagged node")
	check(reader2.find_child("WhiteFlash", true, false) == null, "no WhiteFlash overlay on unflagged node")
	if failures.is_empty():
		print("WHITE_FLASH_TEST_PASS")
		quit(0)
	else:
		print("WHITE_FLASH_TEST_FAIL: ", failures)
		quit(1)
