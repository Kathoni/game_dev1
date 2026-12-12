class_name Enemy
extends CharacterBody2D
## Data-driven enemy with three archetypes and simple crowd separation.
##
## Walking creatures are pre-rendered by EnemyArt into a tiny atlas, so each
## enemy is a single Sprite2D quad at runtime. The procedural paint routines
## remain as a fallback until (or unless) the bake finishes.

signal died(enemy: Enemy, death_position: Vector2, xp_value: int)

enum Archetype { SWARMER, RUNNER, BRUTE }

const ANIMATION_INTERVAL := 1.0 / 30.0
const ANIMATION_MARGIN := 72.0

## Shared list so separation does not allocate a group query per enemy per frame.
static var _instances: Array = []

var archetype: Archetype = Archetype.SWARMER

var max_hp := 24.0
var current_hp := 24.0
var move_speed := 95.0
var contact_damage := 8.0
var body_radius := 13.0
var xp_value := 10
var body_color := Color("#ff4d5e")

var _player: Node2D
var _flash_timer := 0.0
var _damage_cooldown := 0.0
var _knockback := Vector2.ZERO
var _facing := Vector2.RIGHT
var _dead := false
var _anim_time := 0.0
var _anim_accum := 0.0
var _anim_offset := 0.0
var _flash_active := false
var _sprite: Sprite2D


func _ready() -> void:
	add_to_group("enemies")
	_instances.append(self)
	_player = get_tree().get_first_node_in_group("player") as Node2D
	_anim_offset = randf() * 10.0
	_sprite = get_node_or_null("Sprite2D") as Sprite2D
	if _sprite != null:
		var material := ShaderMaterial.new()
		material.shader = EnemyArt.flash_shader()
		_sprite.material = material
		_sprite.visible = false
	queue_redraw()


func _exit_tree() -> void:
	_instances.erase(self)


## Called by Main immediately after the enemy is added to the tree.
func configure(p_archetype: Archetype, wave: int) -> void:
	archetype = p_archetype

	var hp_scale := 1.0 + 0.22 * float(wave - 1)
	var speed_scale := minf(1.0 + 0.035 * float(wave - 1), 1.55)
	var damage_scale := 1.0 + 0.12 * float(wave - 1)

	match archetype:
		Archetype.SWARMER:
			max_hp = 24.0 * hp_scale
			move_speed = 95.0 * speed_scale
			contact_damage = 8.0 * damage_scale
			body_radius = 13.0
			body_color = Color("#ff4d5e")
			xp_value = 10
		Archetype.RUNNER:
			max_hp = 14.0 * hp_scale
			move_speed = 180.0 * speed_scale
			contact_damage = 6.0 * damage_scale
			body_radius = 10.0
			body_color = Color("#ffd84d")
			xp_value = 25
		Archetype.BRUTE:
			max_hp = 140.0 * hp_scale
			move_speed = 62.0 * speed_scale
			contact_damage = 18.0 * damage_scale
			body_radius = 24.0
			body_color = Color("#a855f7")
			xp_value = 50
		_:
			pass

	current_hp = max_hp
	_apply_collision_radius()
	_refresh_sprite()
	queue_redraw()


func _apply_collision_radius() -> void:
	var shape := CircleShape2D.new()
	shape.radius = body_radius
	var collision := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if collision != null:
		collision.shape = shape


func _physics_process(delta: float) -> void:
	if _dead:
		return

	_flash_timer = maxf(_flash_timer - delta, 0.0)
	if _flash_active and _flash_timer <= 0.0:
		_set_flash(false)
	_damage_cooldown = maxf(_damage_cooldown - delta, 0.0)
	_anim_time += delta

	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node2D
		if _player == null:
			return

	var to_player := _player.global_position - global_position
	var distance := to_player.length()
	if distance > 0.001:
		_facing = to_player / distance

	var separation := _compute_separation()
	var desired := _facing * move_speed + separation * 75.0 + _knockback
	velocity = velocity.lerp(desired, 1.0 - exp(-9.0 * delta))
	move_and_slide()
	_knockback = _knockback.move_toward(Vector2.ZERO, 620.0 * delta)

	_tick_animation(delta)

	if distance <= body_radius + 18.0 and _damage_cooldown <= 0.0:
		if _player.has_method("take_damage"):
			_player.take_damage(contact_damage)
			_damage_cooldown = 0.8


func _tick_animation(delta: float) -> void:
	_anim_accum += delta
	if _anim_accum < ANIMATION_INTERVAL:
		return
	_anim_accum = 0.0

	if not _is_on_screen():
		return

	if EnemyArt.frames_for(int(archetype)).is_empty():
		queue_redraw()
	else:
		_refresh_sprite()


## Swaps the atlas frame; cheap property change compared to a full redraw.
func _refresh_sprite() -> void:
	if _sprite == null:
		return

	var frames := EnemyArt.frames_for(int(archetype))
	if frames.is_empty():
		_sprite.visible = false
		queue_redraw()
		return

	var row := EnemyArt.direction_row(_facing)
	var frame := 0
	if velocity.length_squared() > 25.0:
		frame = int((_anim_time + _anim_offset) * EnemyArt.WALK_HZ) % EnemyArt.FRAMES
	_sprite.visible = true
	_sprite.texture = frames[row * EnemyArt.FRAMES + frame]
	_sprite.flip_h = EnemyArt.is_side_row(row) and _facing.x < 0.0


func _set_flash(active: bool) -> void:
	_flash_active = active
	if _sprite == null:
		return
	var material := _sprite.material as ShaderMaterial
	if material != null:
		material.set_shader_parameter("flash", 1.0 if active else 0.0)
	elif active:
		_sprite.modulate = Color(2.2, 2.2, 2.2)
	else:
		_sprite.modulate = Color.WHITE


func _is_on_screen() -> bool:
	var viewport := get_viewport()
	if viewport == null:
		return true
	var screen_rect := viewport.get_visible_rect().grow(body_radius + ANIMATION_MARGIN)
	return screen_rect.has_point(get_global_transform_with_canvas().origin)


func _compute_separation() -> Vector2:
	var push := Vector2.ZERO
	var radius := body_radius + 26.0
	var radius_sq := radius * radius
	for node in _instances:
		var other := node as Enemy
		if other == null or not is_instance_valid(other) or other == self or other._dead:
			continue
		var offset := global_position - other.global_position
		var distance_sq := offset.length_squared()
		if distance_sq > 0.001 and distance_sq < radius_sq:
			var distance := sqrt(distance_sq)
			push += (offset / distance) * (1.0 - distance / radius)
	return push


func take_damage(amount: float, hit_direction: Vector2 = Vector2.ZERO) -> void:
	if _dead:
		return

	current_hp -= amount
	_flash_timer = 0.09
	_set_flash(true)

	if hit_direction.length_squared() > 0.001:
		var strength := 40.0 if archetype == Archetype.BRUTE else 110.0
		_knockback = hit_direction.normalized() * strength

	_spawn_damage_number(amount)
	queue_redraw()

	if current_hp <= 0.0:
		_die()


func _spawn_damage_number(amount: float) -> void:
	var main := get_tree().get_first_node_in_group("main")
	if main != null and main.has_method("spawn_damage_number"):
		main.spawn_damage_number(global_position + Vector2(0.0, -body_radius), amount)


func _die() -> void:
	if _dead:
		return
	_dead = true
	died.emit(self, global_position, xp_value)
	queue_free()


func _draw() -> void:
	if _sprite == null or not _sprite.visible:
		var speed_ratio := clampf(velocity.length() / maxf(move_speed, 1.0), 0.0, 1.0)
		EnemyArt.paint(
			self,
			int(archetype),
			body_radius,
			_facing,
			_anim_time * 12.0,
			speed_ratio,
			_flash_timer > 0.0
		)

	# Small health bar once damaged. Drawn under the sprite child, but sits
	# above the head so it stays readable.
	if current_hp < max_hp and current_hp > 0.0:
		var width := body_radius * 2.0
		var top := -body_radius - 16.0
		draw_rect(Rect2(-width * 0.5, top, width, 4.0), Color(0.0, 0.0, 0.0, 0.6))
		draw_rect(Rect2(-width * 0.5, top,
			width * clampf(current_hp / max_hp, 0.0, 1.0), 4.0),
			Color("#ff5a67"))
