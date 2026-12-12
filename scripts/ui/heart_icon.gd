class_name HeartIcon
extends Control
## Small procedurally drawn heart that gently pulses.

@export var color := Color("#ff9ec7")
@export var outline_color := Color("#c9739a")

var _time := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(22.0, 22.0)
	pivot_offset = custom_minimum_size * 0.5
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var extent := minf(size.x, size.y)
	if extent <= 0.0:
		return

	var center := size * 0.5
	var pulse := 1.0 + sin(_time * 3.2) * 0.055
	var unit := extent / 24.0 * pulse

	var glow := outline_color
	glow.a = 0.9
	_draw_heart(center, unit * 1.12, glow)

	_draw_heart(center, unit, color)

	var shine := Color.WHITE
	shine.a = 0.55
	draw_circle(center + Vector2(-4.0, -4.0) * unit, 2.1 * unit, shine)


func _draw_heart(center: Vector2, unit: float, tint: Color) -> void:
	var top := center + Vector2(0.0, -2.0) * unit
	draw_circle(top + Vector2(-4.0, 0.0) * unit, 4.7 * unit, tint)
	draw_circle(top + Vector2(4.0, 0.0) * unit, 4.7 * unit, tint)
	draw_colored_polygon(PackedVector2Array([
		top + Vector2(-8.7, 1.4) * unit,
		top + Vector2(8.7, 1.4) * unit,
		center + Vector2(0.0, 9.8) * unit,
	]), tint)
