class_name XpGem
extends Node2D
## Color-coded XP pickup that homes in once the player is inside pickup range.

const COLOR_BLUE := Color("#3b82f6")
const COLOR_GREEN := Color("#22c55e")
const COLOR_GOLD := Color("#facc15")
const ANIMATION_INTERVAL := 1.0 / 24.0

var xp_value := 10
var gem_color := COLOR_BLUE

var _player: Node2D
var _speed := 0.0
var _magnetized := false
var _collected := false
var _phase := 0.0
var _anim_accum := 0.0


func setup(value: int) -> void:
	match value:
		25:
			xp_value = 25
			gem_color = COLOR_GREEN
		50:
			xp_value = 50
			gem_color = COLOR_GOLD
		_:
			xp_value = 10
			gem_color = COLOR_BLUE
	queue_redraw()


func _ready() -> void:
	add_to_group("xp_gems")
	_player = get_tree().get_first_node_in_group("player") as Node2D
	_phase = randf() * TAU
	scale = Vector2.ZERO
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector2.ONE, 0.22) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	queue_redraw()


func _process(delta: float) -> void:
	if _collected:
		return

	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node2D
		if _player == null:
			return

	var distance := global_position.distance_to(_player.global_position)
	var radius := 80.0
	if _player.has_method("get_pickup_radius"):
		radius = _player.get_pickup_radius()

	if not _magnetized and distance <= radius:
		_magnetized = true

	if _magnetized:
		_speed = minf(_speed + 1500.0 * delta, 1150.0)
		global_position = global_position.move_toward(_player.global_position, _speed * delta)
		if global_position.distance_to(_player.global_position) < 14.0:
			_collect()
	else:
		_phase += delta * 2.2
		_anim_accum += delta
		if _anim_accum >= ANIMATION_INTERVAL:
			_anim_accum = 0.0
			if _is_on_screen():
				queue_redraw()


func _is_on_screen() -> bool:
	var viewport := get_viewport()
	if viewport == null:
		return true
	return viewport.get_visible_rect().grow(48.0).has_point(
		get_global_transform_with_canvas().origin
	)


func _collect() -> void:
	if _collected:
		return
	_collected = true
	if _player != null and _player.has_method("add_xp"):
		_player.add_xp(xp_value)
	queue_free()


func _draw() -> void:
	var bob := Vector2(0.0, sin(_phase) * 2.5)
	var radius := 8.5
	if xp_value >= 50:
		radius = 11.0
	elif xp_value >= 25:
		radius = 9.5

	var points := PackedVector2Array([
		bob + Vector2(0.0, -radius),
		bob + Vector2(radius * 0.72, 0.0),
		bob + Vector2(0.0, radius),
		bob + Vector2(-radius * 0.72, 0.0),
	])
	draw_colored_polygon(points, gem_color)

	var closed := points.duplicate()
	closed.append(points[0])
	draw_polyline(closed, gem_color.lightened(0.45), 1.5, true)
	draw_circle(bob + Vector2(-radius * 0.2, -radius * 0.28), radius * 0.22,
		Color(1.0, 1.0, 1.0, 0.85))
