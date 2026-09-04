class_name BattleEffectPlayer
extends CanvasLayer

signal effect_finished(effect_id: StringName)

@onready var overlay: Control = $Overlay
@onready var flash: ColorRect = $Overlay/Flash
@onready var impact_root: Node2D = $Overlay/ImpactRoot

var _playing := false
var _original_target_position := Vector2.ZERO
var _target: CanvasItem


func _ready() -> void:
	layer = 15
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash.modulate.a = 0.0


func play_effect(effect_id: StringName, world_position: Vector2, target: CanvasItem) -> void:
	if _playing:
		return
	_playing = true
	_target = target
	if is_instance_valid(_target):
		_target.modulate = Color.WHITE
		if _target is Control:
			_original_target_position = _target.position
	_build_impact(world_position)
	flash.color = Color("fff4b0")
	flash.modulate.a = 0.0
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(flash, "modulate:a", 0.26, 0.06)
	tween.tween_property(impact_root, "scale", Vector2(1.35, 1.35), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(impact_root, "modulate:a", 0.0, 0.24).set_delay(0.08)
	if is_instance_valid(_target):
		tween.tween_property(_target, "modulate", Color("fff4b0"), 0.06)
		if _target is Control:
			tween.tween_property(_target, "position", _original_target_position + Vector2(8, -2), 0.04)
	await tween.finished
	var return_tween := create_tween()
	return_tween.set_parallel(true)
	return_tween.tween_property(flash, "modulate:a", 0.0, 0.10)
	if is_instance_valid(_target):
		return_tween.tween_property(_target, "modulate", Color.WHITE, 0.10)
		if _target is Control:
			return_tween.tween_property(_target, "position", _original_target_position, 0.10).set_trans(Tween.TRANS_ELASTIC)
	await return_tween.finished
	reset()
	effect_finished.emit(effect_id)


func reset() -> void:
	flash.modulate.a = 0.0
	impact_root.scale = Vector2.ONE
	impact_root.modulate = Color.WHITE
	for child in impact_root.get_children():
		child.queue_free()
	if is_instance_valid(_target):
		_target.modulate = Color.WHITE
		if _target is Control:
			_target.position = _original_target_position
	_target = null
	_playing = false


func is_playing() -> bool:
	return _playing


func _build_impact(world_position: Vector2) -> void:
	impact_root.position = world_position
	impact_root.scale = Vector2(0.35, 0.35)
	impact_root.modulate = Color.WHITE
	var polygon := Polygon2D.new()
	polygon.polygon = PackedVector2Array([
		Vector2(0, -58), Vector2(13, -17), Vector2(56, -31), Vector2(24, 2),
		Vector2(58, 19), Vector2(15, 20), Vector2(4, 62), Vector2(-10, 21),
		Vector2(-55, 34), Vector2(-23, 2), Vector2(-61, -12), Vector2(-17, -18),
	])
	polygon.color = Color("86e65a")
	impact_root.add_child(polygon)
	var inner := Polygon2D.new()
	inner.polygon = PackedVector2Array([Vector2(0, -27), Vector2(22, 0), Vector2(0, 27), Vector2(-22, 0)])
	inner.color = Color("fff4b0")
	impact_root.add_child(inner)
