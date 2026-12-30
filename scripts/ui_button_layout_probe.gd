extends SceneTree
## Probe: render the shared button variants at fixed sizes on a bright
## background so the plate bounds and glyph bounds can be measured in
## pixels. Run: xvfb-run -a ~/godot/godot --path . -s scripts/ui_button_layout_probe.gd
const GAME_UI = preload("res://scripts/ui/game_theme.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.85, 0.2, 0.85) # magenta: neither plate nor text colour
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	var col := VBoxContainer.new()
	col.position = Vector2(60, 40)
	col.add_theme_constant_override("separation", 24)
	bg.add_child(col)

	var primary := GAME_UI.button("ゲーム開始", Callable())
	col.add_child(primary)
	var normal := GAME_UI.button("巣穴へ戻る", Callable())
	col.add_child(normal)
	var long_btn := GAME_UI.button("イベントを開く", Callable())
	col.add_child(long_btn)
	var small := GAME_UI.small_button("自動 ON", Callable())
	col.add_child(small)
	var icon_btn := GAME_UI.icon_button("volume", Callable(), "音量")
	col.add_child(icon_btn)
	# Theme-default button (no factory): relies on goblin_theme.tres only.
	var themed := Button.new()
	themed.text = "テーマ既定ボタン"
	themed.custom_minimum_size = Vector2(240, 46)
	col.add_child(themed)
	# Restyled plate button (restyle_button_as_plate path).
	var restyled := Button.new()
	restyled.text = "再スタイル適用"
	col.add_child(restyled)
	GAME_UI.restyle_button_as_plate(restyled, "stone_dark")
	# Name plate style used as a label panel (plate_style red).
	var plate_label := GAME_UI.label("ミナ", 16, GAME_UI.BTN_TEXT)
	var plate_panel := PanelContainer.new()
	plate_panel.add_theme_stylebox_override("panel", GAME_UI.plate_style("red"))
	plate_panel.add_child(plate_label)
	col.add_child(plate_panel)

	await process_frame
	await process_frame
	for b in [primary, normal, long_btn, small, icon_btn, themed, restyled]:
		var font: Font = GAME_UI.FONT_REGULAR
		print("PROBE ", b.text, " rect=", b.get_global_rect(),
			" font_ascent=", font.get_ascent(16), " font_descent=", font.get_descent(16),
			" font_height=", font.get_height(16))
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var out := ProjectSettings.globalize_path("res://docs/verification/ui-button-layout-2026-12-30")
	DirAccess.make_dir_recursive_absolute(out)
	image.save_png(out.path_join("probe_buttons.png"))
	print("PROBE_SHOT ", out.path_join("probe_buttons.png"), " ", image.get_size())
	quit()
