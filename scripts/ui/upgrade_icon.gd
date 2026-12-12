class_name UpgradeIcon
extends Control
## Procedural pictogram for each level-up blessing. No texture assets required.

var upgrade_id := ""
var accent := Color("#a9dcff")

var _time := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(76.0, 76.0)
	queue_redraw()


func setup(p_id: String, p_accent: Color) -> void:
	upgrade_id = p_id
	accent = p_accent
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var center := size * 0.5
	var radius := minf(size.x, size.y) * 0.5
	if radius <= 0.0:
		return

	var pulse := 0.94 + 0.06 * sin(_time * 2.2)
	var badge := Color(0.08, 0.14, 0.23, 0.55)
	draw_circle(center, radius * 0.96 * pulse, badge)
	draw_arc(center, radius * 0.96 * pulse, 0.0, TAU, 32,
		Color(accent.r, accent.g, accent.b, 0.35), 1.5, true)

	var ink := accent.lightened(0.2)
	var white := Color(1.0, 1.0, 1.0, 0.85)

	match upgrade_id:
		"rapid_fire":
			_draw_bolt(center, radius, ink, white)
		"heavy_caliber":
			_draw_bullet(center, radius, ink, white)
		"multishot":
			_draw_multishot(center, radius, ink, white)
		"piercing_rounds":
			_draw_pierce(center, radius, ink, white)
		"magnet_field":
			_draw_magnet(center, radius, ink, white)
		"vitality":
			_draw_heart(center, radius, ink, white)
		"swiftness":
			_draw_chevrons(center, radius, ink, white)
		_:
			draw_circle(center, radius * 0.4, ink)


func _draw_bolt(center: Vector2, radius: float, ink: Color, _white: Color) -> void:
	var points := PackedVector2Array([
		center + Vector2(0.18, -0.82) * radius,
		center + Vector2(-0.38, 0.06) * radius,
		center + Vector2(-0.04, 0.06) * radius,
		center + Vector2(-0.18, 0.82) * radius,
		center + Vector2(0.42, -0.12) * radius,
		center + Vector2(0.08, -0.12) * radius,
	])
	draw_colored_polygon(points, ink)
	draw_polyline(PackedVector2Array([
		points[0], points[1], points[2], points[3], points[4], points[5], points[0],
	]), ink.lightened(0.35), 2.0, true)


func _draw_bullet(center: Vector2, radius: float, ink: Color, white: Color) -> void:
	draw_circle(center + Vector2(0.0, -0.42) * radius, 0.3 * radius, ink)
	draw_rect(Rect2(center + Vector2(-0.3, -0.42) * radius,
		Vector2(0.6, 0.95) * radius), ink)
	draw_rect(Rect2(center + Vector2(-0.3, 0.38) * radius,
		Vector2(0.6, 0.16) * radius), ink.darkened(0.18))
	var shine := Color(white.r, white.g, white.b, 0.55)
	draw_rect(Rect2(center + Vector2(-0.16, -0.3) * radius,
		Vector2(0.1, 0.52) * radius), shine)


func _draw_multishot(center: Vector2, radius: float, ink: Color, _white: Color) -> void:
	var origin := center + Vector2(0.0, 0.55) * radius
	for angle in [-0.42, 0.0, 0.42]:
		var direction := Vector2.UP.rotated(angle)
		var tip := origin + direction * 1.05 * radius
		_draw_arrow(origin, tip, ink, maxf(2.0, radius * 0.06))


func _draw_pierce(center: Vector2, radius: float, ink: Color, white: Color) -> void:
	draw_arc(center + Vector2(0.15, 0.0) * radius, 0.46 * radius, 0.0, TAU, 40,
		ink, maxf(2.0, radius * 0.075), true)
	_draw_arrow(center + Vector2(-0.85, 0.0) * radius,
		center + Vector2(0.85, 0.0) * radius, ink.lightened(0.15),
		maxf(2.0, radius * 0.07))
	var spark := Color(white.r, white.g, white.b, 0.75)
	draw_circle(center + Vector2(-0.6, -0.28) * radius, radius * 0.05, spark)


func _draw_magnet(center: Vector2, radius: float, ink: Color, white: Color) -> void:
	var body_center := center + Vector2(0.0, -0.08) * radius
	draw_arc(body_center, 0.5 * radius, PI, TAU, 40, ink,
		maxf(2.0, radius * 0.22), true)
	draw_line(body_center + Vector2(-0.5, 0.0) * radius,
		body_center + Vector2(-0.5, 0.58) * radius, ink,
		maxf(2.0, radius * 0.22), true)
	draw_line(body_center + Vector2(0.5, 0.0) * radius,
		body_center + Vector2(0.5, 0.58) * radius, ink,
		maxf(2.0, radius * 0.22), true)
	var tip := Color(white.r, white.g, white.b, 0.9)
	draw_line(body_center + Vector2(-0.5, 0.42) * radius,
		body_center + Vector2(-0.5, 0.58) * radius, tip,
		maxf(2.0, radius * 0.22), true)
	draw_line(body_center + Vector2(0.5, 0.42) * radius,
		body_center + Vector2(0.5, 0.58) * radius, tip,
		maxf(2.0, radius * 0.22), true)


func _draw_heart(center: Vector2, radius: float, ink: Color, white: Color) -> void:
	var unit := radius * 0.072
	var top := center + Vector2(0.0, -6.0) * unit
	draw_circle(top + Vector2(-4.4, 0.0) * unit, 5.0 * unit, ink)
	draw_circle(top + Vector2(4.4, 0.0) * unit, 5.0 * unit, ink)
	draw_colored_polygon(PackedVector2Array([
		top + Vector2(-9.4, 1.5) * unit,
		top + Vector2(9.4, 1.5) * unit,
		center + Vector2(0.0, 10.5) * unit,
	]), ink)
	var shine := Color(white.r, white.g, white.b, 0.6)
	draw_circle(center + Vector2(-3.6, -5.0) * unit, 2.0 * unit, shine)


func _draw_chevrons(center: Vector2, radius: float, ink: Color, _white: Color) -> void:
	var width := maxf(2.0, radius * 0.09)
	for i in 3:
		var offset := (float(i) - 1.0) * 0.34 * radius
		draw_polyline(PackedVector2Array([
			center + Vector2(-0.42, -0.42) * radius + Vector2(offset, 0.0),
			center + Vector2(0.02, 0.0) * radius + Vector2(offset, 0.0),
			center + Vector2(-0.42, 0.42) * radius + Vector2(offset, 0.0),
		]), ink, width, true)


func _draw_arrow(from: Vector2, to: Vector2, tint: Color, width: float) -> void:
	draw_line(from, to, tint, width, true)
	var direction := (to - from).normalized()
	var head := maxf(4.0, width * 2.6)
	draw_colored_polygon(PackedVector2Array([
		to,
		to - direction.rotated(0.55) * head,
		to - direction.rotated(-0.55) * head,
	]), tint)
