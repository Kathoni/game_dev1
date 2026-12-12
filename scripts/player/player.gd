class_name Player
extends CharacterBody2D
## Player controller: movement, auto-targeting weapon, XP and level-ups.

signal health_changed(current_hp: float, max_hp: float)
signal xp_changed(current_xp: int, xp_to_next: int)
signal level_changed(new_level: int)
signal level_up(new_level: int)
signal stats_changed
signal died

const BULLET_SCENE: PackedScene = preload("res://scenes/projectiles/Bullet.tscn")

const BASE_FIRE_INTERVAL := 0.45
const BASE_DAMAGE := 20.0
const TARGET_RANGE := 450.0
const INVULNERABILITY_TIME := 0.4
const XP_BASE := 50.0
const XP_GROWTH := 1.25
const SPREAD_STEP := deg_to_rad(8.0)

@export var max_hp: float = 100.0
@export var move_speed: float = 240.0
@export var pickup_radius: float = 80.0
@export var damage_multiplier: float = 1.0
@export var fire_rate_multiplier: float = 1.0
@export var projectile_count: int = 1
@export var pierce_count: int = 0
@export var projectile_parent_path: NodePath

var current_hp: float = 100.0
var level: int = 1
var current_xp: int = 0
var xp_to_next_level: int = 50
var upgrade_counts: Dictionary = {}

var _fire_cooldown := 0.0
var _invulnerability_timer := 0.0
var _hit_flash_timer := 0.0
var _muzzle_flash_timer := 0.0
var _aim_direction := Vector2.RIGHT
var _walk_time := 0.0
var _anim_time := 0.0
var _dead := false

@onready var _camera: Camera2D = $Camera2D


func _ready() -> void:
	add_to_group("player")
	current_hp = max_hp
	xp_to_next_level = xp_required_for_level(level)
	_fire_cooldown = 0.25
	queue_redraw()


func _physics_process(delta: float) -> void:
	if _dead:
		velocity = Vector2.ZERO
		return

	_tick_timers(delta)

	var input_dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var target_velocity := input_dir * move_speed
	velocity = velocity.lerp(target_velocity, 1.0 - exp(-18.0 * delta))
	move_and_slide()

	if input_dir.length_squared() > 0.01:
		_walk_time += delta

	var target := _find_nearest_enemy()
	if target != null:
		_aim_direction = (target.global_position - global_position).normalized()
	elif velocity.length_squared() > 100.0:
		_aim_direction = velocity.normalized()

	_fire_cooldown -= delta
	if _fire_cooldown <= 0.0 and target != null:
		_shoot()

	queue_redraw()


func _tick_timers(delta: float) -> void:
	_anim_time += delta
	_invulnerability_timer = maxf(_invulnerability_timer - delta, 0.0)
	_hit_flash_timer = maxf(_hit_flash_timer - delta, 0.0)
	_muzzle_flash_timer = maxf(_muzzle_flash_timer - delta, 0.0)

	if _invulnerability_timer > 0.0 and int(_invulnerability_timer * 24.0) % 2 == 0:
		modulate.a = 0.45
	else:
		modulate.a = 1.0

	if _camera != null:
		_camera.offset = _camera.offset.lerp(Vector2.ZERO, 1.0 - exp(-14.0 * delta))


func _find_nearest_enemy() -> Node2D:
	var nearest: Node2D = null
	var nearest_distance := TARGET_RANGE
	for node in get_tree().get_nodes_in_group("enemies"):
		var enemy := node as Node2D
		if enemy == null or enemy.is_queued_for_deletion():
			continue
		var distance := global_position.distance_to(enemy.global_position)
		if distance < nearest_distance:
			nearest_distance = distance
			nearest = enemy
	return nearest


func _shoot() -> void:
	if BULLET_SCENE == null:
		return

	var count := maxi(1, projectile_count)
	var base_angle := _aim_direction.angle()
	var start_angle := base_angle - SPREAD_STEP * float(count - 1) * 0.5
	var container := _get_projectile_container()

	for i in count:
		var angle := start_angle + SPREAD_STEP * float(i)
		var direction := Vector2.from_angle(angle)
		var bullet := BULLET_SCENE.instantiate() as Bullet
		if bullet == null:
			continue
		container.add_child(bullet)
		bullet.global_position = global_position + direction * 22.0
		bullet.setup(direction, BASE_DAMAGE * damage_multiplier, pierce_count)

	_fire_cooldown = BASE_FIRE_INTERVAL / maxf(fire_rate_multiplier, 0.1)
	_muzzle_flash_timer = 0.08


func _get_projectile_container() -> Node:
	if not projectile_parent_path.is_empty():
		var node := get_node_or_null(projectile_parent_path)
		if node != null:
			return node
	return get_parent()


func take_damage(amount: float) -> void:
	if _dead or _invulnerability_timer > 0.0:
		return

	current_hp = maxf(current_hp - amount, 0.0)
	_invulnerability_timer = INVULNERABILITY_TIME
	_hit_flash_timer = 0.12
	health_changed.emit(current_hp, max_hp)
	queue_redraw()

	if _camera != null:
		_camera.offset = Vector2(randf_range(-6.0, 6.0), randf_range(-6.0, 6.0))

	if current_hp <= 0.0:
		_die()


func _die() -> void:
	if _dead:
		return
	_dead = true
	velocity = Vector2.ZERO
	died.emit()


func add_xp(amount: int) -> void:
	if _dead or amount <= 0:
		return

	current_xp += amount
	while current_xp >= xp_to_next_level:
		current_xp -= xp_to_next_level
		level += 1
		xp_to_next_level = xp_required_for_level(level)
		level_changed.emit(level)
		level_up.emit(level)

	xp_changed.emit(current_xp, xp_to_next_level)


func xp_required_for_level(for_level: int) -> int:
	return roundi(XP_BASE * pow(XP_GROWTH, for_level - 1))


func apply_upgrade(upgrade_id: String) -> void:
	match upgrade_id:
		"rapid_fire":
			fire_rate_multiplier *= 1.2
		"heavy_caliber":
			damage_multiplier *= 1.25
		"multishot":
			projectile_count += 1
		"piercing_rounds":
			pierce_count += 1
		"magnet_field":
			pickup_radius *= 1.4
		"vitality":
			max_hp += 25.0
			current_hp = minf(current_hp + 25.0, max_hp)
			health_changed.emit(current_hp, max_hp)
		"swiftness":
			move_speed *= 1.15
		_:
			return

	upgrade_counts[upgrade_id] = get_upgrade_stacks(upgrade_id) + 1
	stats_changed.emit()
	queue_redraw()


func get_upgrade_stacks(upgrade_id: String) -> int:
	return int(upgrade_counts.get(upgrade_id, 0))


func get_pickup_radius() -> float:
	return pickup_radius


func _draw() -> void:
	# Subtle pickup-range indicator (kept dim and thin, not a glow).
	if pickup_radius > 0.0:
		draw_arc(Vector2.ZERO, pickup_radius, 0.0, TAU, 72,
			Color(0.55, 0.8, 1.0, 0.06), 1.0, true)

	var speed_ratio := clampf(velocity.length() / maxf(move_speed, 1.0), 0.0, 1.0)
	var walk := _walk_time * 13.0
	var bob := Vector2(0.0, sin(_anim_time * 2.4) * 0.45)
	if speed_ratio > 0.02:
		bob.y += sin(walk * 2.0) * 0.8 * speed_ratio

	var flash := _hit_flash_timer > 0.0
	var skin := Color.WHITE if flash else Color("#ffd6b8")
	var hair := Color.WHITE if flash else Color("#4b3552")
	var jacket := Color.WHITE if flash else Color("#8fd4ff")
	var jacket_dark := Color.WHITE if flash else Color("#5d9fc8")
	var pants := Color.WHITE if flash else Color("#2f4a6b")
	var outline := Color("#5b6b84") if flash else Color("#16243a")
	var pink := Color.WHITE if flash else Color("#ff9ec7")
	var pink_light := Color.WHITE if flash else Color("#ffd6e8")

	# Plain dark ground shadow.
	draw_set_transform(Vector2(0.0, 15.0), 0.0, Vector2(1.45, 0.5))
	draw_circle(Vector2.ZERO, 8.0, Color(0.0, 0.0, 0.0, 0.26))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	var aim := _aim_direction
	var perp := aim.orthogonal()
	var torso := bob + Vector2(0.0, 2.0)

	# Legs and shoes, alternating while walking.
	var swing := sin(walk) * 2.4 * speed_ratio
	var hip := torso + Vector2(0.0, 5.0)
	var foot_l := hip + Vector2(-3.2 + swing, 6.5)
	var foot_r := hip + Vector2(3.2 - swing, 6.5)
	draw_line(hip + Vector2(-3.0, 0.0), foot_l, pants, 3.4, true)
	draw_line(hip + Vector2(3.0, 0.0), foot_r, pants, 3.4, true)
	draw_circle(foot_l, 2.2, outline)
	draw_circle(foot_r, 2.2, outline)
	draw_circle(foot_l + Vector2(0.0, -0.4), 1.5, Color("#1d2a40"))
	draw_circle(foot_r + Vector2(0.0, -0.4), 1.5, Color("#1d2a40"))

	# Jacket / torso.
	_draw_capsule(torso, 7.2, 16.0, outline)
	_draw_capsule(torso, 6.2, 14.2, jacket)
	draw_rect(Rect2(torso.x - 4.8, torso.y + 2.4, 9.6, 2.6), jacket_dark)
	draw_line(Vector2(torso.x - 4.0, torso.y - 3.0),
		Vector2(torso.x + 4.0, torso.y - 3.0), pink, 2.4, true)

	# Arms and gun tracking the current target. When aiming upward the
	# weapon shifts beside the head so the character's face stays readable.
	var recoil := -aim * (3.0 * clampf(_muzzle_flash_timer / 0.08, 0.0, 1.0))
	var lift := maxf(0.0, -aim.y)
	var side_shift := Vector2.RIGHT * (10.5 * lift)
	var shoulder := torso + Vector2(0.0, -2.0)
	var hand := shoulder + aim * 9.0 + side_shift + recoil
	var support := shoulder + aim * 6.0 + side_shift + recoil

	draw_line(shoulder - perp * 2.2, support, jacket_dark, 3.0, true)
	draw_circle(support, 2.1, skin)
	draw_line(shoulder + perp * 2.2, hand, jacket, 3.2, true)

	var gun_tip := hand + aim * 15.0
	draw_line(hand - aim * 2.0, gun_tip, outline, 5.2, true)
	draw_line(hand - aim * 1.0, gun_tip - aim * 1.5, Color("#74839b"), 3.2, true)
	draw_line(hand + aim * 2.0, gun_tip - aim * 3.0, Color("#aebdd2"), 1.1, true)
	draw_line(hand + perp * 2.4, hand - perp * 2.4 + aim * 1.5, outline, 3.4, true)

	draw_circle(hand, 2.8, skin)
	draw_arc(hand, 2.8, 0.0, TAU, 14, outline, 1.0, true)

	# Head, hair, eyes and blush (drawn over the arms so the face stays clear).
	var head := torso + Vector2(0.0, -11.0)
	draw_circle(head, 7.2, outline)
	draw_circle(head, 6.4, skin)
	draw_circle(head + Vector2(0.0, -1.6), 6.3, hair)
	draw_circle(head + Vector2(-5.2, 0.2), 1.7, hair)
	draw_circle(head + Vector2(5.2, 0.2), 1.7, hair)
	draw_circle(head + Vector2(0.0, 1.3), 5.2, skin)
	draw_circle(head + Vector2(-3.4, -3.6), 2.3, hair)
	draw_circle(head + Vector2(3.0, -4.2), 1.9, hair)

	var eye_shift := aim * 1.2
	draw_circle(head + Vector2(-2.0, 0.4) + eye_shift, 1.0, outline)
	draw_circle(head + Vector2(2.0, 0.4) + eye_shift, 1.0, outline)
	draw_circle(head + Vector2(-3.7, 2.4), 1.2, Color(1.0, 0.55, 0.65, 0.25))
	draw_circle(head + Vector2(3.7, 2.4), 1.2, Color(1.0, 0.55, 0.65, 0.25))

	# Pink hair bow.
	var bow := head + Vector2(-4.4, -6.0)
	draw_circle(bow + Vector2(-2.4, 0.0), 2.6, pink)
	draw_circle(bow + Vector2(2.4, 0.0), 2.6, pink)
	draw_circle(bow + Vector2(-2.0, -0.8), 1.0, pink_light)
	draw_circle(bow + Vector2(2.0, -0.8), 1.0, pink_light)
	draw_circle(bow, 1.7, pink_light)

	# Muzzle flash.
	if _muzzle_flash_timer > 0.0:
		var t := clampf(_muzzle_flash_timer / 0.08, 0.0, 1.0)
		var muzzle := gun_tip + aim * 1.5
		draw_circle(muzzle, 4.6 * t, Color(1.0, 0.82, 0.36, 0.85))
		draw_circle(muzzle, 2.2 * t, Color(1.0, 0.98, 0.82))
		draw_line(muzzle, muzzle + aim * 9.0 * t,
			Color(1.0, 0.92, 0.6, 0.8), 1.6, true)
		draw_line(muzzle, muzzle + perp * 6.0 * t,
			Color(1.0, 0.92, 0.6, 0.7), 1.4, true)
		draw_line(muzzle, muzzle - perp * 6.0 * t,
			Color(1.0, 0.92, 0.6, 0.7), 1.4, true)


func _draw_capsule(center: Vector2, radius: float, height: float, color: Color) -> void:
	var straight := height * 0.5 - radius
	draw_circle(center + Vector2(0.0, -straight), radius, color)
	draw_circle(center + Vector2(0.0, straight), radius, color)
	draw_rect(Rect2(center.x - radius, center.y - straight,
		radius * 2.0, straight * 2.0), color)
