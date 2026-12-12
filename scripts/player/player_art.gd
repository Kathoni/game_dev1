class_name PlayerArt
extends RefCounted
## Procedural chibi survivor art, plus a one-time sprite-sheet bake.
##
## The player pose depends on aim direction and walk phase, which used to mean
## ~50 canvas commands every redraw. The pose is now baked into an 8-direction
## atlas; at runtime the player is one textured quad with a tiny muzzle flash.

const DIRS := 8
const FRAMES := 6
const CELL := 96
const SHEET_WIDTH := FRAMES * CELL
const SHEET_HEIGHT := DIRS * CELL
const WALK_HZ := 10.0

static var _frames: Array = []
static var _baking := false
static var _baked := false


static func frames() -> Array:
	return _frames


static func direction_row(aim: Vector2) -> int:
	var angle := aim.angle()
	var step := TAU / float(DIRS)
	return int(round(angle / step)) % DIRS


static func aim_for_row(row: int) -> Vector2:
	return Vector2.from_angle(float(row) * TAU / float(DIRS))


static func ensure_baked(host: Node) -> void:
	if _baking or _baked or host == null or not host.is_inside_tree():
		return
	if DisplayServer.get_name() == "headless":
		return
	_baking = true

	var viewport := SubViewport.new()
	viewport.name = "PlayerArtBake"
	viewport.size = Vector2i(SHEET_WIDTH, SHEET_HEIGHT)
	viewport.transparent_bg = true
	viewport.disable_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	host.add_child(viewport)

	var painter := _SheetPainter.new()
	painter.rows = DIRS
	painter.frames = FRAMES
	painter.cell = CELL
	viewport.add_child(painter)

	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw

	var image := viewport.get_texture().get_image()
	viewport.queue_free()
	_baking = false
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
	_frames = list
	_baked = true


## Draws the survivor for one aim direction and walk phase.
static func paint(
	canvas: CanvasItem,
	aim: Vector2,
	walk: float,
	speed_ratio: float,
	flash: bool,
	muzzle: float
) -> void:
	var direction := aim.normalized()
	if direction.length_squared() < 0.001:
		direction = Vector2.RIGHT
	var perp := direction.orthogonal()

	var skin := Color.WHITE if flash else Color("#ffd6b8")
	var hair := Color.WHITE if flash else Color("#4b3552")
	var jacket := Color.WHITE if flash else Color("#8fd4ff")
	var jacket_dark := Color.WHITE if flash else Color("#5d9fc8")
	var pants := Color.WHITE if flash else Color("#2f4a6b")
	var outline := Color("#5b6b84") if flash else Color("#16243a")
	var pink := Color.WHITE if flash else Color("#ff9ec7")
	var pink_light := Color.WHITE if flash else Color("#ffd6e8")

	# Plain dark ground shadow.
	canvas.draw_set_transform(Vector2(0.0, 15.0), 0.0, Vector2(1.45, 0.5))
	canvas.draw_circle(Vector2.ZERO, 8.0, Color(0.0, 0.0, 0.0, 0.26))
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	var bob := Vector2(0.0, sin(walk * 2.0) * 0.8 * speed_ratio)
	var torso := bob + Vector2(0.0, 2.0)

	# Legs and shoes, alternating while walking.
	var swing := sin(walk) * 2.4 * speed_ratio
	var hip := torso + Vector2(0.0, 5.0)
	var foot_l := hip + Vector2(-3.2 + swing, 6.5)
	var foot_r := hip + Vector2(3.2 - swing, 6.5)
	canvas.draw_line(hip + Vector2(-3.0, 0.0), foot_l, pants, 3.4, true)
	canvas.draw_line(hip + Vector2(3.0, 0.0), foot_r, pants, 3.4, true)
	canvas.draw_circle(foot_l, 2.2, outline)
	canvas.draw_circle(foot_r, 2.2, outline)
	canvas.draw_circle(foot_l + Vector2(0.0, -0.4), 1.5, Color("#1d2a40"))
	canvas.draw_circle(foot_r + Vector2(0.0, -0.4), 1.5, Color("#1d2a40"))

	# Jacket / torso.
	_draw_capsule(canvas, torso, 7.2, 16.0, outline)
	_draw_capsule(canvas, torso, 6.2, 14.2, jacket)
	canvas.draw_rect(Rect2(torso.x - 4.8, torso.y + 2.4, 9.6, 2.6), jacket_dark)
	canvas.draw_line(Vector2(torso.x - 4.0, torso.y - 3.0),
		Vector2(torso.x + 4.0, torso.y - 3.0), pink, 2.4, true)

	# Arms and gun tracking the current target. When aiming upward the weapon
	# shifts beside the head so the character's face stays readable.
	var recoil := -direction * (3.0 * muzzle)
	var lift := maxf(0.0, -direction.y)
	var side_shift := Vector2.RIGHT * (10.5 * lift)
	var shoulder := torso + Vector2(0.0, -2.0)
	var hand := shoulder + direction * 9.0 + side_shift + recoil
	var support := shoulder + direction * 6.0 + side_shift + recoil

	canvas.draw_line(shoulder - perp * 2.2, support, jacket_dark, 3.0, true)
	canvas.draw_circle(support, 2.1, skin)
	canvas.draw_line(shoulder + perp * 2.2, hand, jacket, 3.2, true)

	var gun_tip := hand + direction * 15.0
	canvas.draw_line(hand - direction * 2.0, gun_tip, outline, 5.2, true)
	canvas.draw_line(hand - direction * 1.0, gun_tip - direction * 1.5,
		Color("#74839b"), 3.2, true)
	canvas.draw_line(hand + direction * 2.0, gun_tip - direction * 3.0,
		Color("#aebdd2"), 1.1, true)
	canvas.draw_line(hand + perp * 2.4, hand - perp * 2.4 + direction * 1.5,
		outline, 3.4, true)

	canvas.draw_circle(hand, 2.8, skin)
	canvas.draw_arc(hand, 2.8, 0.0, TAU, 14, outline, 1.0, true)

	# Head, hair, eyes and blush (drawn over the arms so the face stays clear).
	var head := torso + Vector2(0.0, -11.0)
	canvas.draw_circle(head, 7.2, outline)
	canvas.draw_circle(head, 6.4, skin)
	canvas.draw_circle(head + Vector2(0.0, -1.6), 6.3, hair)
	canvas.draw_circle(head + Vector2(-5.2, 0.2), 1.7, hair)
	canvas.draw_circle(head + Vector2(5.2, 0.2), 1.7, hair)
	canvas.draw_circle(head + Vector2(0.0, 1.3), 5.2, skin)
	canvas.draw_circle(head + Vector2(-3.4, -3.6), 2.3, hair)
	canvas.draw_circle(head + Vector2(3.0, -4.2), 1.9, hair)

	var eye_shift := direction * 1.2
	canvas.draw_circle(head + Vector2(-2.0, 0.4) + eye_shift, 1.0, outline)
	canvas.draw_circle(head + Vector2(2.0, 0.4) + eye_shift, 1.0, outline)
	canvas.draw_circle(head + Vector2(-3.7, 2.4), 1.2, Color(1.0, 0.55, 0.65, 0.25))
	canvas.draw_circle(head + Vector2(3.7, 2.4), 1.2, Color(1.0, 0.55, 0.65, 0.25))

	# Pink hair bow.
	var bow := head + Vector2(-4.4, -6.0)
	canvas.draw_circle(bow + Vector2(-2.4, 0.0), 2.6, pink)
	canvas.draw_circle(bow + Vector2(2.4, 0.0), 2.6, pink)
	canvas.draw_circle(bow + Vector2(-2.0, -0.8), 1.0, pink_light)
	canvas.draw_circle(bow + Vector2(2.0, -0.8), 1.0, pink_light)
	canvas.draw_circle(bow, 1.7, pink_light)

	if muzzle > 0.0:
		draw_muzzle(canvas, direction, perp, gun_tip, muzzle)


static func draw_muzzle(
	canvas: CanvasItem, aim: Vector2, perp: Vector2, gun_tip: Vector2, amount: float
) -> void:
	var t := clampf(amount, 0.0, 1.0)
	var muzzle := gun_tip + aim * 1.5
	canvas.draw_circle(muzzle, 4.6 * t, Color(1.0, 0.82, 0.36, 0.85))
	canvas.draw_circle(muzzle, 2.2 * t, Color(1.0, 0.98, 0.82))
	canvas.draw_line(muzzle, muzzle + aim * 9.0 * t,
		Color(1.0, 0.92, 0.6, 0.8), 1.6, true)
	canvas.draw_line(muzzle, muzzle + perp * 6.0 * t,
		Color(1.0, 0.92, 0.6, 0.7), 1.4, true)
	canvas.draw_line(muzzle, muzzle - perp * 6.0 * t,
		Color(1.0, 0.92, 0.6, 0.7), 1.4, true)


static func _draw_capsule(
	canvas: CanvasItem, center: Vector2, radius: float, height: float, color: Color
) -> void:
	var straight := height * 0.5 - radius
	canvas.draw_circle(center + Vector2(0.0, -straight), radius, color)
	canvas.draw_circle(center + Vector2(0.0, straight), radius, color)
	canvas.draw_rect(Rect2(center.x - radius, center.y - straight,
		radius * 2.0, straight * 2.0), color)


class _SheetPainter extends Node2D:
	var rows := 8
	var frames := 6
	var cell := 96

	func _ready() -> void:
		for row in rows:
			var aim := PlayerArt.aim_for_row(row)
			for frame in frames:
				var item := _FramePainter.new()
				item.position = Vector2(
					frame * cell + cell * 0.5,
					row * cell + cell * 0.5
				)
				item.aim = aim
				item.walk = TAU * float(frame) / float(frames)
				add_child(item)


class _FramePainter extends Node2D:
	var aim := Vector2.RIGHT
	var walk := 0.0

	func _draw() -> void:
		PlayerArt.paint(self, aim, walk, 1.0, false, 0.0)
