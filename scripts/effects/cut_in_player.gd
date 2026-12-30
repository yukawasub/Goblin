class_name CutInPlayer
extends CanvasLayer

signal cutin_finished(cutin_id: StringName)

const TOTAL_DURATION_SECONDS := 2.0
const SLIDE_IN_SECONDS := 0.35
const HOLD_SECONDS := 1.30
const SLIDE_OUT_SECONDS := 0.35

@onready var overlay: Control = $Overlay
@onready var backdrop: ColorRect = $Overlay/Backdrop
@onready var texture_rect: TextureRect = $Overlay/CutInTexture
@onready var label: Label = $Overlay/CutInLabel
@onready var animation_player: AnimationPlayer = $Overlay/AnimationPlayer

var _playing := false
var _active_tween: Tween
var _frame_top: Polygon2D
var _frame_top_shadow: Polygon2D
var _frame_bottom: Polygon2D
var _frame_bottom_shadow: Polygon2D
var _name_plate: Polygon2D

const FRAME_COLOR := Color("7a1424")
const FRAME_SHADOW := Color("05070a")
const BAND_HEIGHT := 360.0


func _ready() -> void:
	layer = 20
	_build_frame()
	_apply_layout()
	overlay.visible = false
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_create_fixed_animation()


func _build_frame() -> void:
	# Slanted dark-crimson frame bars (with black underlay) cap the cut-in
	# band diagonally, plus a slanted name plate. No ornament motifs: the
	# design is carried by the slant, the crimson/black palette and the
	# speed lines baked into the artwork itself.
	_frame_top_shadow = Polygon2D.new()
	_frame_top_shadow.color = FRAME_SHADOW
	_frame_top_shadow.z_index = 3
	overlay.add_child(_frame_top_shadow)
	_frame_top = Polygon2D.new()
	_frame_top.color = FRAME_COLOR
	_frame_top.z_index = 4
	overlay.add_child(_frame_top)
	_frame_bottom_shadow = Polygon2D.new()
	_frame_bottom_shadow.color = FRAME_SHADOW
	_frame_bottom_shadow.z_index = 3
	overlay.add_child(_frame_bottom_shadow)
	_frame_bottom = Polygon2D.new()
	_frame_bottom.color = FRAME_COLOR
	_frame_bottom.z_index = 4
	overlay.add_child(_frame_bottom)
	_name_plate = Polygon2D.new()
	_name_plate.color = FRAME_COLOR
	_name_plate.z_index = 2
	overlay.add_child(_name_plate)


func play_cutin(cutin_id: StringName, texture: Texture2D, label_text: String) -> void:
	if _playing:
		return
	_playing = true
	_apply_layout()
	texture_rect.texture = texture
	label.text = label_text
	_layout_name_plate()
	overlay.visible = true
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.modulate = Color.WHITE
	var width := get_viewport().get_visible_rect().size.x
	overlay.position = Vector2(width, 0.0)
	var started_ms := Time.get_ticks_msec()
	animation_player.play("fixed_pulse")
	_active_tween = create_tween()
	_active_tween.set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
	_active_tween.tween_property(overlay, "position:x", 0.0, SLIDE_IN_SECONDS)
	await _active_tween.finished
	var elapsed_seconds := float(Time.get_ticks_msec() - started_ms) / 1000.0
	var corrected_hold := maxf(0.0, TOTAL_DURATION_SECONDS - SLIDE_OUT_SECONDS - elapsed_seconds)
	await get_tree().create_timer(corrected_hold).timeout
	_active_tween = create_tween()
	_active_tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_active_tween.tween_property(overlay, "position:x", -width, SLIDE_OUT_SECONDS)
	await _active_tween.finished
	var remaining_seconds := TOTAL_DURATION_SECONDS - float(Time.get_ticks_msec() - started_ms) / 1000.0
	if remaining_seconds > 0.0:
		await get_tree().create_timer(remaining_seconds).timeout
	reset()
	cutin_finished.emit(cutin_id)


func is_playing() -> bool:
	return _playing


func reset() -> void:
	if _active_tween and _active_tween.is_valid():
		_active_tween.kill()
	animation_player.stop()
	overlay.position = Vector2.ZERO
	overlay.modulate = Color.WHITE
	overlay.visible = false
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_playing = false


func _create_fixed_animation() -> void:
	if animation_player.has_animation("fixed_pulse"):
		return
	var library := AnimationLibrary.new()
	var animation := Animation.new()
	animation.length = TOTAL_DURATION_SECONDS
	var track := animation.add_track(Animation.TYPE_VALUE)
	animation.track_set_path(track, NodePath("Backdrop:color"))
	animation.track_insert_key(track, 0.0, Color("0a0508e6"))
	animation.track_insert_key(track, SLIDE_IN_SECONDS, Color("4a0d16e6"))
	animation.track_insert_key(track, SLIDE_IN_SECONDS + HOLD_SECONDS, Color("0a0508e6"))
	animation.track_insert_key(track, TOTAL_DURATION_SECONDS, Color("0a050800"))
	library.add_animation("fixed_pulse", animation)
	animation_player.add_animation_library("", library)


func _apply_layout() -> void:
	var viewport_size := get_viewport().get_visible_rect().size
	overlay.position = Vector2.ZERO
	texture_rect.set_anchors_preset(Control.PRESET_TOP_LEFT, false)
	texture_rect.position = Vector2(0.0, (viewport_size.y - 360.0) * 0.5)
	texture_rect.size = Vector2(viewport_size.x, 360.0)
	texture_rect.z_index = 1
	var band_top := (viewport_size.y - BAND_HEIGHT) * 0.5
	var band_bottom := band_top + BAND_HEIGHT
	var w := viewport_size.x
	if _frame_top:
		_frame_top.polygon = PackedVector2Array([Vector2(0, band_top - 14), Vector2(w, band_top - 42), Vector2(w, band_top - 8), Vector2(0, band_top + 20)])
		_frame_top_shadow.polygon = PackedVector2Array([Vector2(0, band_top - 6), Vector2(w, band_top - 34), Vector2(w, band_top + 2), Vector2(0, band_top + 28)])
		_frame_bottom.polygon = PackedVector2Array([Vector2(0, band_bottom - 20), Vector2(w, band_bottom + 8), Vector2(w, band_bottom + 42), Vector2(0, band_bottom + 14)])
		_frame_bottom_shadow.polygon = PackedVector2Array([Vector2(0, band_bottom - 28), Vector2(w, band_bottom - 2), Vector2(w, band_bottom + 32), Vector2(0, band_bottom + 6)])
	label.set_anchors_preset(Control.PRESET_TOP_LEFT, false)
	label.position = Vector2(64.0, band_bottom - 96.0)
	label.size = Vector2(viewport_size.x - 128.0, 48.0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.z_index = 5
	backdrop.z_index = 0
	_layout_name_plate()


func _layout_name_plate() -> void:
	if not _name_plate or not label:
		return
	var viewport_size := get_viewport().get_visible_rect().size
	var band_bottom := (viewport_size.y + BAND_HEIGHT) * 0.5
	var font := label.get_theme_font("font")
	var text_w := 120.0
	if font:
		text_w = font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.get_theme_font_size("font_size")).x
	var x0 := 44.0
	var x1 := x0 + text_w + 72.0
	_name_plate.polygon = PackedVector2Array([Vector2(x0, band_bottom - 104), Vector2(x1, band_bottom - 118), Vector2(x1 - 14, band_bottom - 44), Vector2(x0 - 14, band_bottom - 30)])
