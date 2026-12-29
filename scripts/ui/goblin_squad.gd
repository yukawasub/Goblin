extends Control
## Representative battle formation. Exact troop strength remains in the HUD.
var active_count := 1
var total_count := 1
var pose := "idle"
var clock := 0.0
var motion := 0.0
var sprite: Texture2D

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func configure(active: int, total: int, focused: bool) -> void:
	active_count = maxi(0, active)
	total_count = maxi(1, total)
	pose = "focus" if focused else "idle"
	queue_redraw()

func _process(delta: float) -> void:
	clock += delta
	queue_redraw()

func perform(action: String) -> void:
	pose = action
	var tween := create_tween()
	tween.tween_property(self, "motion", 28.0 if action == "attack" else 7.0, 0.15).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(self, "motion", 0.0, 0.22)
	await tween.finished

func _draw() -> void:
	if sprite == null: return
	var shown := mini(total_count, 4)
	var standing := int(ceil(float(active_count) / total_count * shown))
	var height := minf(size.y * .96, size.x / (shown * .52 + .2) * 1.5)
	var width := height * 2.0 / 3.0
	for index in range(shown):
		var alive := index < standing
		var origin := Vector2(index * width * .78 + motion, size.y - height + round(sin(clock * 2.6 + index) * 1.4))
		var tint := Color.WHITE if alive else Color(.36, .36, .32, .5)
		draw_texture_rect(sprite, Rect2(origin, Vector2(width, height)), false, tint)
		if pose == "focus" and alive:
			draw_arc(origin + Vector2(width*.5,height*.55), width*.48, clock, clock + 4.7, 20, Color("d6d77e"), 1.5)
		elif pose == "guard" and alive:
			draw_arc(origin + Vector2(width*.66,height*.5), width*.38, -1.2, 1.2, 12, Color("88c6d0"), 3)
