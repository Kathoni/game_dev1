class_name EnemyRenderer
extends Node2D
## Batches every enemy into one canvas item.
##
## Instead of 30+ Sprite2D nodes (and their transform/texture updates), all
## baked frames are drawn from this node in a single pass. It also owns the
## pre-bake fallback and the health bars.

const ANIMATION_HZ := 10.0


func _ready() -> void:
	z_index = 5


func _process(_delta: float) -> void:
	if not Enemy.instances().is_empty():
		queue_redraw()


func _draw() -> void:
	var viewport := get_viewport()
	if viewport == null:
		return
	var canvas_transform := viewport.get_canvas_transform()
	var screen_rect := viewport.get_visible_rect().grow(EnemyArt.CELL)

	for node in Enemy.instances():
		var enemy := node as Enemy
		if enemy == null or not is_instance_valid(enemy) or enemy._dead:
			continue

		var screen_position := canvas_transform * enemy.global_position
		if not screen_rect.has_point(screen_position):
			continue

		_draw_enemy(enemy, to_local(enemy.global_position))


func _draw_enemy(enemy: Enemy, point: Vector2) -> void:
	var arch := int(enemy.archetype)
	var radius := enemy.body_radius
	var frames := EnemyArt.frames_for(arch)
	var flash := enemy._flash_timer > 0.0
	var tint := Color(2.6, 2.6, 2.6) if flash else Color.WHITE

	if frames.is_empty():
		# Fallback while the atlas is still baking (or on headless builds).
		var speed_ratio := clampf(enemy.velocity.length() / maxf(enemy.move_speed, 1.0), 0.0, 1.0)
		draw_set_transform(point, 0.0, Vector2.ONE)
		EnemyArt.paint(self, arch, radius, enemy._facing, enemy._anim_time * 12.0,
			speed_ratio, flash)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		var row := EnemyArt.direction_row(enemy._facing)
		var frame := 0
		if enemy.velocity.length_squared() > 25.0:
			frame = int((enemy._anim_time + enemy._anim_offset) * ANIMATION_HZ) \
				% EnemyArt.FRAMES
		var atlas := frames[row * EnemyArt.FRAMES + frame] as AtlasTexture
		var rect := Rect2(
			point - Vector2(EnemyArt.CELL, EnemyArt.CELL) * 0.5,
			Vector2(EnemyArt.CELL, EnemyArt.CELL)
		)
		draw_texture_rect_region(atlas.atlas, rect, atlas.region, tint)

	if enemy.current_hp < enemy.max_hp and enemy.current_hp > 0.0:
		var width := radius * 2.0
		var top := point.y - radius - 16.0
		draw_rect(Rect2(point.x - width * 0.5, top, width, 4.0),
			Color(0.0, 0.0, 0.0, 0.6))
		draw_rect(Rect2(point.x - width * 0.5, top,
			width * clampf(enemy.current_hp / enemy.max_hp, 0.0, 1.0), 4.0),
			Color("#ff5a67"))
