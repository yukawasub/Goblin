extends Control
## Draws the expedition route (bone line + gold progress) under the map node markers.
## Positions are stored as fractions of this control's rect so resizing stays correct.
var fractions: Array = []  # Array of Vector2, 0..1 across the map image
var reached_count := 0  # how many leading points are on cleared/open ground

func set_route(points: Array, reached: int) -> void:
	fractions = points.duplicate()
	reached_count = reached
	queue_redraw()

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()

func _draw() -> void:
	if fractions.size() < 2 or size.x < 10.0:
		return
	var points: Array = []
	for fraction in fractions:
		points.append(Vector2(fraction.x * size.x, fraction.y * size.y))
	for index in range(points.size() - 1):
		var from: Vector2 = points[index]
		var to: Vector2 = points[index + 1]
		var cleared := index < reached_count
		draw_line(from + Vector2(2, 3), to + Vector2(2, 3), Color(0, 0, 0, 0.55), 7.0)
		draw_line(from, to, Color("c8ac70") if cleared else Color("8a7a5c"), 3.5 if cleared else 2.5)
	for index in range(points.size()):
		var point: Vector2 = points[index]
		var cleared := index <= reached_count
		draw_circle(point, 13.0, Color(0, 0, 0, 0.45))
		draw_arc(point, 11.0, 0.0, TAU, 24, Color("e8cf8f") if cleared else Color("6f6350"), 3.0)
		draw_circle(point, 5.0, Color("f4e8c5") if cleared else Color("57503f"))
