class_name SparkleField
extends Control
## Ambient pastel sparkles and hearts drifting behind the HUD panels.

const PALETTE: Array[Color] = [
	Color("#a9dcff"),
	Color("#d8f1ff"),
	Color("#ffbfd9"),
	Color("#ffe3f0"),
	Color("#c9c2ff"),
]
const ANIMATION_INTERVAL := 1.0 / 24.0

var _particles: Array[Dictionary] = []
var _initialized := false
var _anim_accum := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_init_particles.call_deferred()


func _init_particles() -> void:
	var view := get_viewport_rect().size
	for i in 30:
		_particles.append({
			"position": Vector2(randf() * view.x, randf() * view.y),
			"speed": randf_range(7.0, 24.0),
			"size": randf_range(1.6, 4.2),
			"phase": randf() * TAU,
			"drift": randf_range(-9.0, 9.0),
			"heart": randf() < 0.34,
			"color": PALETTE[randi() % PALETTE.size()],
			"alpha": randf_range(0.05, 0.14),
		})
	_initialized = true


func _process(delta: float) -> void:
	if not _initialized:
		return

	_anim_accum += delta
	if _anim_accum < ANIMATION_INTERVAL:
		return

	var step := _anim_accum
	_anim_accum = 0.0
	var view := get_viewport_rect().size
	for particle in _particles:
		var position: Vector2 = particle["position"]
		var drift: float = particle["drift"]
		var speed: float = particle["speed"]
		position += Vector2(drift * step, -speed * step)
		particle["phase"] = float(particle["phase"]) + step * 1.6

		if position.y < -24.0:
			position = Vector2(randf() * view.x, view.y + 24.0)
		if position.x < -24.0:
			position.x = view.x + 24.0
		elif position.x > view.x + 24.0:
			position.x = -24.0
		particle["position"] = position

	queue_redraw()


func _draw() -> void:
	if not _initialized:
		return

	for particle in _particles:
		var position: Vector2 = particle["position"]
		var base: Color = particle["color"]
		var size_px: float = particle["size"]
		var phase: float = particle["phase"]
		var alpha: float = float(particle["alpha"]) * (0.55 + 0.45 * sin(phase))
		var tint := Color(base.r, base.g, base.b, alpha)

		if bool(particle["heart"]):
			_draw_heart(position, size_px, tint)
			continue

		draw_circle(position, size_px, tint)
		var ray := Color(tint.r, tint.g, tint.b, tint.a * 0.55)
		draw_line(position + Vector2(-size_px * 2.2, 0.0),
			position + Vector2(size_px * 2.2, 0.0), ray, 1.0, true)
		draw_line(position + Vector2(0.0, -size_px * 2.2),
			position + Vector2(0.0, size_px * 2.2), ray, 1.0, true)


func _draw_heart(center: Vector2, unit: float, tint: Color) -> void:
	draw_circle(center + Vector2(-unit * 0.55, 0.0), unit * 0.72, tint)
	draw_circle(center + Vector2(unit * 0.55, 0.0), unit * 0.72, tint)
	draw_colored_polygon(PackedVector2Array([
		center + Vector2(-unit * 1.23, unit * 0.22),
		center + Vector2(unit * 1.23, unit * 0.22),
		center + Vector2(0.0, unit * 1.5),
	]), tint)
