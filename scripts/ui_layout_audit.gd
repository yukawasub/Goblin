extends SceneTree
## Layout audit probe (phase 1, 2026-12-30): visits every main screen and
## measures visible controls against the text they carry.
## Flags:
##  - LABEL_UNDER: label allocated size smaller than its text minimum size
##  - BTN_UNDER:   button text wider than the button content box
##  - THIN_BAR:    progress bar rendered thinner than 8px (stray line look)
##  - OVERLAP:     label rect intersecting a progress bar / another label
##  - OFFSCREEN:   control extending beyond the viewport (scroll content
##                 and full-bleed art excluded)
## Run: xvfb-run -a ~/godot/godot --path . -s scripts/ui_layout_audit.gd
var game
var findings: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")

func wait(seconds: float) -> void:
	await create_timer(seconds).timeout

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

func _in_scroll(node: Node) -> bool:
	var n := node.get_parent()
	while n != null:
		if n is ScrollContainer:
			return true
		n = n.get_parent()
	return false

func _collect(node: Node, out: Array) -> void:
	if node is Control and (node as Control).is_visible_in_tree():
		out.append(node)
	for child in node.get_children():
		_collect(child, out)

func _path(node: Node) -> String:
	var parts: Array[String] = []
	var n := node
	while n != null and n != root:
		parts.push_front(n.name)
		n = n.get_parent()
	return "/".join(parts)

func audit(screen: String) -> void:
	await process_frame
	await process_frame
	var controls: Array = []
	_collect(root, controls)
	var labels: Array = []
	var bars: Array = []
	var viewport := Rect2(Vector2.ZERO, root.size)
	for c in controls:
		var rect: Rect2 = c.get_global_rect()
		if c is Label:
			labels.append(c)
			var min_size: Vector2 = c.get_combined_minimum_size()
			if c.text.strip_edges() != "":
				if rect.size.x < min_size.x - 2.0 and c.autowrap_mode == TextServer.AUTOWRAP_OFF:
					findings.append("[%s] LABEL_UNDER_X %s text='%s' size=%s min=%s" % [screen, _path(c), c.text.left(24), rect.size, min_size])
				if rect.size.y < min_size.y - 2.0:
					findings.append("[%s] LABEL_UNDER_Y %s text='%s' size=%s min=%s" % [screen, _path(c), c.text.left(24), rect.size, min_size])
		if c is Button:
			var b := c as Button
			if b.text.strip_edges() != "":
				var font: Font = b.get_theme_font("font")
				var fs: int = b.get_theme_font_size("font_size")
				var tw := font.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
				var style: StyleBox = b.get_theme_stylebox("normal")
				var content_w := rect.size.x
				if style:
					content_w -= style.content_margin_left + style.content_margin_right
				if tw > content_w + 2.0:
					findings.append("[%s] BTN_UNDER %s text='%s' textw=%.0f content=%.0f" % [screen, _path(c), b.text.left(24), tw, content_w])
		if c is ProgressBar:
			bars.append(c)
			if rect.size.y >= 1.0 and rect.size.y < 8.0:
				findings.append("[%s] THIN_BAR %s rect=%s" % [screen, _path(c), rect])
		if not _in_scroll(c) and not (c is TextureRect) and not (c is ColorRect):
			if rect.position.x < -2 or rect.position.y < -2 or rect.end.x > viewport.end.x + 2 or rect.end.y > viewport.end.y + 2:
				if rect.size.x > 0 and rect.size.y > 0 and rect.intersects(viewport):
					findings.append("[%s] OFFSCREEN %s rect=%s" % [screen, _path(c), rect])
	for l in labels:
		var lr: Rect2 = l.get_global_rect()
		if lr.size.x <= 0 or lr.size.y <= 0:
			continue
		for b in bars:
			if b == l:
				continue
			var br: Rect2 = b.get_global_rect()
			var inter := lr.intersection(br)
			if inter.size.x > 4 and inter.size.y > 3:
				findings.append("[%s] OVERLAP label<->bar '%s' %s x bar %s inter=%s" % [screen, l.text.left(18), _path(l), _path(b), inter.size])
		for l2 in labels:
			if l2 == l:
				continue
			# Report each pair once (by instance id order).
			if l.get_instance_id() > l2.get_instance_id():
				continue
			if l.is_ancestor_of(l2) or l2.is_ancestor_of(l):
				continue
			var l2r: Rect2 = l2.get_global_rect()
			var inter2 := lr.intersection(l2r)
			if inter2.size.x > 6 and inter2.size.y > 5:
				findings.append("[%s] OVERLAP label<->label '%s' x '%s' inter=%s" % [screen, l.text.left(14), l2.text.left(14), inter2.size])
	print("AUDIT_SCREEN_DONE ", screen, " controls=", controls.size())

func _run() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	await wait(0.6)
	await audit("title")
	press("ゲーム開始")
	await wait(1.2)
	await audit("event_intro")
	for step in range(60):
		if game.screen_mode == "battle":
			break
		if not press("次へ"):
			press("イベント完了")
		await wait(0.2)
	await wait(0.6)
	await audit("battle")
	for character_id in ["village_girl_01", "village_girl_02", "mage_apprentice", "town_girl_01", "town_girl_02", "adventurer_apprentice", "swordswoman", "sister"]:
		game.model.capture_character(character_id, "audit_fixture")
	for request in game.model.pending_story_events():
		game.model.complete_story_event(String(request.eventId))
	var roster: Dictionary = game.model.state.characters
	if roster.has("village_girl_02"):
		roster["village_girl_02"]["totalBirths"] = 1
		roster["village_girl_02"]["childrenBorn"] = 2
		roster["village_girl_02"]["conditionValues"]["hara"] = 25
	game.selected_cell_character_id = "village_girl_02"
	game._show_character_event_selection()
	await wait(0.7)
	await audit("nest")
	game._start_character_event("village_girl_02")
	await wait(0.7)
	await audit("character_detail")
	game._show_base()
	await wait(0.7)
	await audit("base")
	game._show_stage("stage_frontier_village")
	await wait(0.7)
	await audit("stage")
	game._show_turn_result({
		"turnEnded": 5, "nextTurn": 6, "actionId": "sleep",
		"foodBefore": 30, "foodAfter": 35, "foodDelta": 5,
		"goblinBefore": 5, "goblinAfter": 5, "goblinDelta": 0,
		"addedCharacterIds": ["village_girl_02"],
	}, "休息してターンを終えました。", func(): pass)
	await wait(0.7)
	await audit("turn_result")
	game.model.record_event_seen("event_intro")
	game.model.record_event_seen("capture_village_girl_01")
	game.model.save_gallery_unlocks()
	game._show_event_gallery()
	await wait(0.7)
	await audit("gallery")
	for character_id in ["mage", "knight", "maid", "thief"]:
		game.model.capture_character(character_id, "audit_fixture")
	for request in game.model.pending_story_events():
		game.model.complete_story_event(String(request.eventId))
	game._show_map()
	await wait(0.7)
	await audit("map")
	game.model.state["endingType"] = "standard"
	game._show_ending()
	await wait(0.7)
	await audit("ending")
	game._show_game_over()
	await wait(0.7)
	await audit("game_over")
	print("=== FINDINGS (", findings.size(), ") ===")
	for f in findings:
		print("AUDIT ", f)
	print("AUDIT_DONE")
	quit(0)
