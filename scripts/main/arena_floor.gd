extends Node2D
## Draws a soft, star-flecked grid arena that snaps to the player.

const GRID_SIZE := 64.0
const HALF_EXTENT := Vector2(1400.0, 900.0)
const ANIMATION_INTERVAL := 1.0 / 20.0

var _player: Node2D
var _time := 0.0
var _anim_accum := 0.0


func _ready() -> void:
	z_index = -10
	_player = get_tree().get_first_node_in_group("player") as Node2D


func _process(delta: float) -> void:
	_time += delta

	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node2D
		if _player == null:
			return

	var snapped := (_player.global_position / GRID_SIZE).floor() * GRID_SIZE
	if global_position != snapped:
		global_position = snapped

	_anim_accum += delta
	if _anim_accum >= ANIMATION_INTERVAL:
		_anim_accum = 0.0
		queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(-HALF_EXTENT, HALF_EXTENT * 2.0), Color(0.038, 0.085, 0.145, 1.0))

	var minor := Color(0.42, 0.68, 0.95, 0.085)
	var major := Color(0.56, 0.81, 1.0, 0.16)

	var x := -HALF_EXTENT.x
	while x <= HALF_EXTENT.x:
		var cell := int(round(x / GRID_SIZE))
		var color := major if cell % 4 == 0 else minor
		draw_line(Vector2(x, -HALF_EXTENT.y), Vector2(x, HALF_EXTENT.y), color, 1.0)
		x += GRID_SIZE

	var y := -HALF_EXTENT.y
	while y <= HALF_EXTENT.y:
		var cell := int(round(y / GRID_SIZE))
		var color := major if cell % 4 == 0 else minor
		draw_line(Vector2(-HALF_EXTENT.x, y), Vector2(HALF_EXTENT.x, y), color, 1.0)
		y += GRID_SIZE

	# Twinkling starlight on the major intersections.
	for ix in range(-5, 6):
		for iy in range(-3, 4):
			var point := Vector2(ix * GRID_SIZE * 4.0, iy * GRID_SIZE * 4.0)
			var seed := float(ix * 31 + iy * 17)
			var twinkle := 0.5 + 0.5 * sin(_time * 1.7 + seed)
			var alpha := 0.025 + 0.1 * twinkle
			var tint := Color(0.78, 0.93, 1.0, alpha)
			draw_circle(point, 2.2, tint)
			if twinkle > 0.82:
				var ray := Color(0.85, 0.96, 1.0, alpha * 0.8)
				draw_line(point + Vector2(-5.0, 0.0), point + Vector2(5.0, 0.0), ray, 1.0, true)
				draw_line(point + Vector2(0.0, -5.0), point + Vector2(0.0, 5.0), ray, 1.0, true)
