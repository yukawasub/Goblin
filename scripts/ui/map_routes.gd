extends Control
## Draws the expedition route as a dotted line under the map node markers:
## bright cream dots over ground already reached, grey dots beyond it, with
## a small pin at each region position.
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
		# A segment is lit when its destination region has been reached.
		var lit := index + 1 < reached_count or reached_count >= points.size()
		var dot_color := Color("f2e3bb") if lit else Color("6e675c")
		var steps := maxi(2, int(from.distance_to(to) / 15.0))
		for step in range(1, steps):
			var point := from.lerp(to, float(step) / float(steps))
			draw_circle(point + Vector2(1, 2), 3.4, Color(0, 0, 0, 0.35))
			draw_circle(point, 3.4, dot_color)
	for index in range(points.size()):
		var point: Vector2 = points[index]
		var reached := index < reached_count
		draw_circle(point, 7.0, Color(0, 0, 0, 0.5))
		draw_circle(point, 5.0, Color("f4e8c5") if reached else Color("8a8172"))
