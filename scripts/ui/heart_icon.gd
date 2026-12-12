class_name HeartIcon
extends Control
## Small baby-blue/pink heart that gently pulses.
##
## The heart is baked once into a tiny texture instead of being rebuilt from
## circles and polygons every frame, and the pulse is a transform scale, so a
## redraw never happens during gameplay.

@export var color := Color("#ff9ec7")
@export var outline_color := Color("#c9739a")

const TEX_SIZE := 32
const UNIT := 9.6

var _time := 0.0
var _texture: ImageTexture


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(22.0, 22.0)
	pivot_offset = custom_minimum_size * 0.5
	_texture = _bake_heart()
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	var pulse := 1.0 + sin(_time * 3.2) * 0.055
	scale = Vector2(pulse, pulse)


func _draw() -> void:
	if _texture != null:
		draw_texture_rect(_texture, Rect2(Vector2.ZERO, size), false)


func _inside_heart(nx: float, ny: float, grow: float) -> bool:
	var px := nx / grow
	var py := ny / grow
	var q := px * px + py * py - 1.0
	return q * q * q - px * px * py * py * py <= 0.0


func _bake_heart() -> ImageTexture:
	var image := Image.create(TEX_SIZE, TEX_SIZE, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.0, 0.0, 0.0, 0.0))
	var center := TEX_SIZE * 0.5
	var shine_center := Vector2(-0.38, 0.38)
	var shine_radius := 0.21

	for y in TEX_SIZE:
		for x in TEX_SIZE:
			var accumulated := Color(0.0, 0.0, 0.0, 0.0)
			for sy in 2:
				for sx in 2:
					var px := float(x) + 0.25 + 0.5 * float(sx)
					var py := float(y) + 0.25 + 0.5 * float(sy)
					var nx := (px - center) / UNIT
					var ny := (center - py) / UNIT

					var sample := Color(0.0, 0.0, 0.0, 0.0)
					if _inside_heart(nx, ny, 1.0):
						sample = color
						if Vector2(nx, ny).distance_to(shine_center) <= shine_radius:
							sample = color.lerp(Color.WHITE, 0.6)
					elif _inside_heart(nx, ny, 1.16):
						sample = outline_color
					accumulated += sample * 0.25

			if accumulated.a > 0.001:
				image.set_pixel(x, y, accumulated)

	return ImageTexture.create_from_image(image)
