extends Node2D
## Dim pickup-range ring. Lives on its own canvas item so the 48-segment arc is
## tessellated only when the radius changes, not on every player redraw.

const SEGMENTS := 48

var radius := 80.0
var _drawn_radius := -1.0


func set_radius(value: float) -> void:
	if is_equal_approx(value, _drawn_radius):
		return
	radius = value
	_drawn_radius = value
	queue_redraw()


func _draw() -> void:
	if radius <= 0.0:
		return
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, SEGMENTS,
		Color(0.55, 0.8, 1.0, 0.06), 1.0, true)
