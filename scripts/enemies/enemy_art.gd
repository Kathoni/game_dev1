class_name EnemyArt
extends RefCounted
## Procedural enemy art, plus a one-time sprite-sheet bake.
##
## Drawing each creature from primitives costs dozens of canvas commands.
## On weaker GPUs that dominates the frame, so the walk cycle is rendered once
## into a tiny atlas (3 facings x 6 frames) and enemies then draw a single
## textured quad. The same paint routines remain as a fallback when baking is
## unavailable (headless runs, missing renderer).

const DIRS := 3
const FRAMES := 6
const CELL := 128
const SHEET_WIDTH := FRAMES * CELL
const SHEET_HEIGHT := DIRS * CELL
const WALK_HZ := 10.0

const RADII := [13.0, 10.0, 24.0]
const COLORS := [
	Color("#ff4d5e"),
	Color("#ffd84d"),
	Color("#a855f7"),
]

const FLASH_SHADER := """
shader_type canvas_item;
uniform float flash : hint_range(0.0, 1.0) = 0.0;
void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	vec3 rgb = mix(tex.rgb * COLOR.rgb, vec3(1.0), flash);
	COLOR = vec4(rgb, tex.a * COLOR.a);
}
"""

## Per-archetype array of AtlasTextures (row * FRAMES + frame), or null.
static var _sheets: Array = []
static var _baking := false
static var _baked := false
static var _flash_shader: Shader


static func radius_for(archetype: int) -> float:
	return RADII[clampi(archetype, 0, RADII.size() - 1)]


static func frames_for(archetype: int) -> Array:
	if archetype < 0 or archetype >= _sheets.size() or _sheets[archetype] == null:
		return []
	return _sheets[archetype] as Array


static func direction_row(facing: Vector2) -> int:
	if absf(facing.x) > absf(facing.y):
		return 2
	return 0 if facing.y >= 0.0 else 1


static func is_side_row(row: int) -> bool:
	return row == 2


static func flash_shader() -> Shader:
	if _flash_shader == null:
		_flash_shader = Shader.new()
		_flash_shader.code = FLASH_SHADER
	return _flash_shader


## Renders every archetype into a sheet. Safe to call more than once.
## Runs asynchronously; enemies keep using the fallback draw until it finishes.
static func ensure_baked(host: Node) -> void:
	if _baking or _baked or host == null or not host.is_inside_tree():
		return
	if DisplayServer.get_name() == "headless":
		return
	_baking = true
	_sheets.resize(3)
	for archetype in 3:
		await _bake_sheet(host, archetype)
	_baked = true
	_baking = false


static func _bake_sheet(host: Node, archetype: int) -> void:
	var viewport := SubViewport.new()
	viewport.name = "EnemyArtBake%d" % archetype
	viewport.size = Vector2i(SHEET_WIDTH, SHEET_HEIGHT)
	viewport.transparent_bg = true
	viewport.disable_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	host.add_child(viewport)

	var painter := _SheetPainter.new()
	painter.archetype = archetype
	painter.rows = DIRS
	painter.frames = FRAMES
	painter.cell = CELL
	viewport.add_child(painter)

	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw

	var image := viewport.get_texture().get_image()
	viewport.queue_free()
	if image == null or image.is_empty() or image.is_invisible():
		return

	var texture := ImageTexture.create_from_image(image)
	var list: Array = []
	for index in DIRS * FRAMES:
		var atlas := AtlasTexture.new()
		atlas.atlas = texture
		var column := index % FRAMES
		var row := index / FRAMES
		atlas.region = Rect2(column * CELL, row * CELL, CELL, CELL)
		atlas.filter_clip = true
		list.append(atlas)
	_sheets[archetype] = list


## Draws a single creature frame. Used by both the baker and the fallback.
static func paint(
	canvas: CanvasItem,
	archetype: int,
	radius: float,
	facing: Vector2,
	walk: float,
	speed_ratio: float,
	flash: bool
) -> void:
	var r := radius
	var swing := sin(walk) * speed_ratio
	var bob := Vector2(0.0, sin(walk * 2.0) * 0.9 * speed_ratio)
	var draw_color: Color = COLORS[clampi(archetype, 0, COLORS.size() - 1)]
	if flash:
		draw_color = Color.WHITE

	canvas.draw_set_transform(Vector2(0.0, r * 0.92), 0.0, Vector2(1.0, 0.4))
	canvas.draw_circle(Vector2.ZERO, r * 0.86, Color(0.0, 0.0, 0.0, 0.26))
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	match archetype:
		0:
			_draw_swarmer(canvas, r, facing, swing, bob, draw_color)
		1:
			_draw_runner(canvas, r, facing, swing, bob, draw_color)
		_:
			_draw_brute(canvas, r, facing, swing, bob, draw_color)


static func _draw_swarmer(
	canvas: CanvasItem, r: float, dir: Vector2, swing: float, bob: Vector2, draw_color: Color
) -> void:
	var perp := dir.orthogonal()
	var outline := Color("#3a1820")
	var dark := draw_color.darkened(0.4)
	var belly := draw_color.lightened(0.28)

	# Stubby waddling legs.
	var hip := bob + Vector2(0.0, r * 0.3)
	var foot_l := hip + Vector2(-r * 0.32 + swing * r * 0.4, r * 0.62)
	var foot_r := hip + Vector2(r * 0.32 - swing * r * 0.4, r * 0.62)
	canvas.draw_line(hip + Vector2(-r * 0.24, 0.0), foot_l, dark, r * 0.2, true)
	canvas.draw_line(hip + Vector2(r * 0.24, 0.0), foot_r, dark, r * 0.2, true)
	canvas.draw_circle(foot_l, r * 0.15, outline)
	canvas.draw_circle(foot_r, r * 0.15, outline)

	# Round imp body.
	canvas.draw_circle(bob + Vector2(0.0, r * 0.02), r * 0.74, outline)
	canvas.draw_circle(bob + Vector2(0.0, -r * 0.02), r * 0.68, draw_color)
	canvas.draw_circle(bob + Vector2(-r * 0.18, -r * 0.16), r * 0.3, belly)

	# Little swinging arms.
	var shoulder_l := bob + Vector2(-r * 0.55, -r * 0.05)
	var shoulder_r := bob + Vector2(r * 0.55, -r * 0.05)
	var hand_l := shoulder_l + Vector2(-r * 0.22, r * 0.4 + swing * r * 0.2)
	var hand_r := shoulder_r + Vector2(r * 0.22, r * 0.4 - swing * r * 0.2)
	canvas.draw_line(shoulder_l, hand_l, dark, r * 0.17, true)
	canvas.draw_line(shoulder_r, hand_r, dark, r * 0.17, true)
	canvas.draw_circle(hand_l, r * 0.12, draw_color)
	canvas.draw_circle(hand_r, r * 0.12, draw_color)

	# Horns.
	canvas.draw_line(bob + Vector2(-r * 0.4, -r * 0.45),
		bob + Vector2(-r * 0.66, -r * 0.92), outline, r * 0.16, true)
	canvas.draw_line(bob + Vector2(r * 0.4, -r * 0.45),
		bob + Vector2(r * 0.66, -r * 0.92), outline, r * 0.16, true)
	canvas.draw_circle(bob + Vector2(-r * 0.66, -r * 0.92), r * 0.1, Color("#ffe6a8"))
	canvas.draw_circle(bob + Vector2(r * 0.66, -r * 0.92), r * 0.1, Color("#ffe6a8"))

	# Face looking toward the player.
	var face := bob + dir * r * 0.16 + Vector2(0.0, -r * 0.2)
	var eye_gap := perp * r * 0.24
	canvas.draw_circle(face - eye_gap, r * 0.19, Color.WHITE)
	canvas.draw_circle(face + eye_gap, r * 0.19, Color.WHITE)
	canvas.draw_circle(face - eye_gap + dir * r * 0.05, r * 0.1, outline)
	canvas.draw_circle(face + eye_gap + dir * r * 0.05, r * 0.1, outline)
	canvas.draw_arc(face + Vector2(0.0, r * 0.3), r * 0.22, 0.15, PI - 0.15,
		10, outline, r * 0.09, true)


static func _draw_runner(
	canvas: CanvasItem, r: float, dir: Vector2, swing: float, bob: Vector2, draw_color: Color
) -> void:
	var perp := dir.orthogonal()
	var outline := Color("#453a14")
	var dark := draw_color.darkened(0.38)

	# Long sprinting legs.
	var hip := bob + Vector2(0.0, r * 0.35)
	var foot_l := hip + Vector2(-r * 0.3 + swing * r * 0.85, r * 0.85)
	var foot_r := hip + Vector2(r * 0.3 - swing * r * 0.85, r * 0.85)
	canvas.draw_line(hip + Vector2(-r * 0.2, 0.0), foot_l, dark, r * 0.16, true)
	canvas.draw_line(hip + Vector2(r * 0.2, 0.0), foot_r, dark, r * 0.16, true)
	canvas.draw_circle(foot_l, r * 0.13, outline)
	canvas.draw_circle(foot_r, r * 0.13, outline)

	# Slender body and head.
	canvas.draw_rect(Rect2(bob.x - r * 0.34, bob.y - r * 0.55, r * 0.68, r * 1.05), outline)
	canvas.draw_rect(Rect2(bob.x - r * 0.26, bob.y - r * 0.55, r * 0.52, r * 1.0), draw_color)
	canvas.draw_circle(bob + Vector2(0.0, -r * 0.5), r * 0.36, draw_color)

	# Pumping arms.
	var arm_y := bob.y - r * 0.15
	canvas.draw_line(Vector2(bob.x - r * 0.3, arm_y),
		Vector2(bob.x - r * 0.45, arm_y + r * 0.35 + swing * r * 0.3), dark, r * 0.14, true)
	canvas.draw_line(Vector2(bob.x + r * 0.3, arm_y),
		Vector2(bob.x + r * 0.45, arm_y + r * 0.35 - swing * r * 0.3), dark, r * 0.14, true)

	# Twitchy antennae.
	var crown := bob + Vector2(0.0, -r * 0.82)
	canvas.draw_line(crown + Vector2(-r * 0.14, 0.0), crown + Vector2(-r * 0.32, -r * 0.4),
		outline, r * 0.08, true)
	canvas.draw_line(crown + Vector2(r * 0.14, 0.0), crown + Vector2(r * 0.32, -r * 0.4),
		outline, r * 0.08, true)
	canvas.draw_circle(crown + Vector2(-r * 0.32, -r * 0.4), r * 0.1, Color("#fff2b0"))
	canvas.draw_circle(crown + Vector2(r * 0.32, -r * 0.4), r * 0.1, Color("#fff2b0"))

	# Wide eyes.
	var face := bob + dir * r * 0.15 + Vector2(0.0, -r * 0.52)
	var eye_gap := perp * r * 0.17
	canvas.draw_circle(face - eye_gap, r * 0.2, Color.WHITE)
	canvas.draw_circle(face + eye_gap, r * 0.2, Color.WHITE)
	canvas.draw_circle(face - eye_gap + dir * r * 0.06, r * 0.11, outline)
	canvas.draw_circle(face + eye_gap + dir * r * 0.06, r * 0.11, outline)


static func _draw_brute(
	canvas: CanvasItem, r: float, dir: Vector2, swing: float, bob: Vector2, draw_color: Color
) -> void:
	var outline := Color("#2e1440")
	var dark := draw_color.darkened(0.42)
	var light := draw_color.lightened(0.22)

	# Heavy stomping legs.
	var hip := bob + Vector2(0.0, r * 0.3)
	var foot_l := hip + Vector2(-r * 0.38 + swing * r * 0.45, r * 0.72)
	var foot_r := hip + Vector2(r * 0.38 - swing * r * 0.45, r * 0.72)
	canvas.draw_line(hip + Vector2(-r * 0.3, 0.0), foot_l, dark, r * 0.26, true)
	canvas.draw_line(hip + Vector2(r * 0.3, 0.0), foot_r, dark, r * 0.26, true)
	canvas.draw_circle(foot_l, r * 0.18, outline)
	canvas.draw_circle(foot_r, r * 0.18, outline)

	# Bulky torso.
	canvas.draw_circle(bob + Vector2(0.0, r * 0.05), r * 0.78, outline)
	canvas.draw_circle(bob + Vector2(0.0, r * 0.02), r * 0.7, draw_color)
	canvas.draw_arc(bob + Vector2(0.0, r * 0.14), r * 0.48, 0.35, PI - 0.35,
		18, light, r * 0.08, true)

	# Broad shoulders and arms.
	canvas.draw_circle(bob + Vector2(-r * 0.62, -r * 0.28), r * 0.3, dark)
	canvas.draw_circle(bob + Vector2(r * 0.62, -r * 0.28), r * 0.3, dark)
	canvas.draw_line(bob + Vector2(-r * 0.66, -r * 0.22),
		bob + Vector2(-r * 0.82, r * 0.32) + Vector2(0.0, swing * r * 0.22),
		dark, r * 0.22, true)
	canvas.draw_line(bob + Vector2(r * 0.66, -r * 0.22),
		bob + Vector2(r * 0.82, r * 0.32) - Vector2(0.0, swing * r * 0.22),
		dark, r * 0.22, true)

	# Small head with tusks.
	var head := bob + Vector2(dir.x * r * 0.12, -r * 0.66)
	canvas.draw_circle(head, r * 0.34, outline)
	canvas.draw_circle(head, r * 0.28, draw_color)
	canvas.draw_line(head + Vector2(-r * 0.16, r * 0.12),
		head + Vector2(-r * 0.24, r * 0.34), Color("#fff4d6"), r * 0.06, true)
	canvas.draw_line(head + Vector2(r * 0.16, r * 0.12),
		head + Vector2(r * 0.24, r * 0.34), Color("#fff4d6"), r * 0.06, true)

	# Glowing eyes.
	var eye_gap := dir.orthogonal() * r * 0.13
	var face := head + dir * r * 0.08
	canvas.draw_circle(face - eye_gap, r * 0.1, Color("#ffe45e"))
	canvas.draw_circle(face + eye_gap, r * 0.1, Color("#ffe45e"))
	canvas.draw_circle(face - eye_gap + dir * r * 0.03, r * 0.05, outline)
	canvas.draw_circle(face + eye_gap + dir * r * 0.03, r * 0.05, outline)


class _SheetPainter extends Node2D:
	var archetype := 0
	var rows := 3
	var frames := 6
	var cell := 128

	func _ready() -> void:
		for row in rows:
			var facing := _row_facing(row)
			for frame in frames:
				var item := _FramePainter.new()
				item.position = Vector2(
					frame * cell + cell * 0.5,
					row * cell + cell * 0.5
				)
				item.archetype = archetype
				item.facing = facing
				item.walk = TAU * float(frame) / float(frames)
				add_child(item)

	func _row_facing(row: int) -> Vector2:
		match row:
			0:
				return Vector2.DOWN
			1:
				return Vector2.UP
			_:
				return Vector2.RIGHT


class _FramePainter extends Node2D:
	var archetype := 0
	var facing := Vector2.DOWN
	var walk := 0.0

	func _draw() -> void:
		EnemyArt.paint(self, archetype, EnemyArt.radius_for(archetype), facing, walk, 1.0, false)
