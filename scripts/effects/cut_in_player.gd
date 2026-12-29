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


func _ready() -> void:
	layer = 20
	_apply_layout()
	overlay.visible = false
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_create_fixed_animation()


func play_cutin(cutin_id: StringName, texture: Texture2D, label_text: String) -> void:
	if _playing:
		return
	_playing = true
	_apply_layout()
	texture_rect.texture = texture
	label.text = label_text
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
	animation.track_insert_key(track, 0.0, Color("182c3bcc"))
	animation.track_insert_key(track, SLIDE_IN_SECONDS, Color("2b6a4fd9"))
	animation.track_insert_key(track, SLIDE_IN_SECONDS + HOLD_SECONDS, Color("182c3bcc"))
	animation.track_insert_key(track, TOTAL_DURATION_SECONDS, Color("182c3b00"))
	library.add_animation("fixed_pulse", animation)
	animation_player.add_animation_library("", library)


func _apply_layout() -> void:
	var viewport_size := get_viewport().get_visible_rect().size
	overlay.position = Vector2.ZERO
	texture_rect.set_anchors_preset(Control.PRESET_TOP_LEFT, false)
	texture_rect.position = Vector2(0.0, (viewport_size.y - 360.0) * 0.5)
	texture_rect.size = Vector2(viewport_size.x, 360.0)
	texture_rect.z_index = 1
	label.set_anchors_preset(Control.PRESET_TOP_LEFT, false)
	label.position = Vector2(50.0, (viewport_size.y + 360.0) * 0.5 + 8.0)
	label.size = Vector2(viewport_size.x - 100.0, 48.0)
	label.z_index = 2
	backdrop.z_index = 0
