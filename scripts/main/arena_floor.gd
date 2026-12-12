extends Node2D
## Draws a soft, star-flecked grid arena that snaps to the player.
##
## The grid itself is baked once into a small tiling texture, so the whole
## floor is a single textured quad instead of ~150 canvas commands per frame.

const GRID_SIZE := 64.0
const HALF_EXTENT := Vector2(1400.0, 900.0)
const TILE_SIZE := 512
const ANIMATION_INTERVAL := 1.0 / 10.0

const BG_COLOR := Color(0.038, 0.085, 0.145, 1.0)
const LINE_COLOR := Color(0.42, 0.68, 0.95)
const MAJOR_LINE_COLOR := Color(0.56, 0.81, 1.0)

var _player: Node2D
var _time := 0.0
var _anim_accum := 0.0
var _floor_texture: ImageTexture
var _twinkles: Array[Vector2] = []


func _ready() -> void:
	z_index = -10
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_player = get_tree().get_first_node_in_group("player") as Node2D
	_floor_texture = _build_floor_texture()
	_build_twinkles()
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta

	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node2D
		if _player == null:
			return

	var snapped := (_player.global_position / GRID_SIZE).floor() * GRID_SIZE
	var moved := global_position != snapped
	if moved:
		global_position = snapped

	_anim_accum += delta
	if moved or _anim_accum >= ANIMATION_INTERVAL:
		_anim_accum = 0.0
		queue_redraw()


func _build_floor_texture() -> ImageTexture:
	var image := Image.create(TILE_SIZE, TILE_SIZE, false, Image.FORMAT_RGBA8)
	image.fill(BG_COLOR)

	var minor := BG_COLOR.lerp(LINE_COLOR, 0.085)
	var major := BG_COLOR.lerp(MAJOR_LINE_COLOR, 0.16)

	var offset := 0
	while offset < TILE_SIZE:
		var color := major if offset % (TILE_SIZE / 2) == 0 else minor
		image.fill_rect(Rect2i(offset, 0, 1, TILE_SIZE), color)
		image.fill_rect(Rect2i(0, offset, TILE_SIZE, 1), color)
		offset += int(GRID_SIZE)

	return ImageTexture.create_from_image(image)


func _build_twinkles() -> void:
	# A handful of major grid intersections, scattered around the arena.
	for i in 12:
		var ix := (i * 7) % 9 - 4
		var iy := (i * 5) % 6 - 3
		_twinkles.append(Vector2(ix * GRID_SIZE * 4.0, iy * GRID_SIZE * 4.0))


func _draw() -> void:
	if _floor_texture != null:
		draw_texture_rect(_floor_texture, Rect2(-HALF_EXTENT, HALF_EXTENT * 2.0), true)

	var twinkle_color := Color(0.78, 0.93, 1.0)
	for i in _twinkles.size():
		var seed := float(i * 31)
		var twinkle := 0.5 + 0.5 * sin(_time * 1.7 + seed)
		var tint := Color(twinkle_color.r, twinkle_color.g, twinkle_color.b,
			0.03 + 0.11 * twinkle)
		var point := _twinkles[i]
		draw_circle(point, 2.2, tint)
		if twinkle > 0.86:
			var ray := Color(tint.r, tint.g, tint.b, tint.a * 0.8)
			draw_line(point + Vector2(-5.0, 0.0), point + Vector2(5.0, 0.0), ray, 1.0)
			draw_line(point + Vector2(0.0, -5.0), point + Vector2(0.0, 5.0), ray, 1.0)
