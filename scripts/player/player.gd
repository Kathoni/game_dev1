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
const PICKUP_RING_SCRIPT: Script = preload("res://scripts/player/pickup_ring.gd")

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
var _redraw_accum := 0.0
var _pickup_ring: Node2D
var _body_sprite: Sprite2D
var _body_flash := false
var _muzzle_was_active := false

@onready var _camera: Camera2D = $Camera2D


func _ready() -> void:
	add_to_group("player")
	current_hp = max_hp
	xp_to_next_level = xp_required_for_level(level)
	_fire_cooldown = 0.25
	_pickup_ring = PICKUP_RING_SCRIPT.new() as Node2D
	_pickup_ring.name = "PickupRing"
	_pickup_ring.show_behind_parent = true
	add_child(_pickup_ring)
	_pickup_ring.call("set_radius", pickup_radius)

	_body_sprite = get_node_or_null("Body") as Sprite2D
	if _body_sprite != null:
		_body_sprite.visible = false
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

	_redraw_accum += delta
	if _redraw_accum >= 1.0 / 30.0:
		_redraw_accum = 0.0
		_refresh_body()
		var muzzle_active := _muzzle_flash_timer > 0.0
		if (_body_sprite == null or not _body_sprite.visible) \
				or muzzle_active or _muzzle_was_active:
			queue_redraw()
		_muzzle_was_active = muzzle_active


func _tick_timers(delta: float) -> void:
	_anim_time += delta
	_invulnerability_timer = maxf(_invulnerability_timer - delta, 0.0)
	_hit_flash_timer = maxf(_hit_flash_timer - delta, 0.0)
	_muzzle_flash_timer = maxf(_muzzle_flash_timer - delta, 0.0)

	var flashing := _hit_flash_timer > 0.0
	if flashing != _body_flash:
		_body_flash = flashing
		if _body_sprite != null:
			_body_sprite.self_modulate = Color(2.6, 2.6, 2.6) if flashing else Color.WHITE

	if _invulnerability_timer > 0.0 and int(_invulnerability_timer * 24.0) % 2 == 0:
		modulate.a = 0.45
	else:
		modulate.a = 1.0

	if _camera != null:
		_camera.offset = _camera.offset.lerp(Vector2.ZERO, 1.0 - exp(-14.0 * delta))


## Swaps the baked pose frame and applies the idle bob / recoil kick.
func _refresh_body() -> void:
	if _body_sprite == null:
		return

	var frames := PlayerArt.frames()
	if frames.is_empty():
		_body_sprite.visible = false
		return

	var speed_ratio := clampf(velocity.length() / maxf(move_speed, 1.0), 0.0, 1.0)
	var row := PlayerArt.direction_row(_aim_direction)
	var frame := 0
	if speed_ratio > 0.02:
		frame = int(_walk_time * PlayerArt.WALK_HZ) % PlayerArt.FRAMES

	_body_sprite.visible = true
	_body_sprite.texture = frames[row * PlayerArt.FRAMES + frame]

	var bob := 0.0
	if speed_ratio <= 0.02:
		bob = sin(_anim_time * 2.4) * 0.45
	var kick := -_aim_direction * (1.2 * clampf(_muzzle_flash_timer / 0.08, 0.0, 1.0))
	_body_sprite.position = Vector2(0.0, bob) + kick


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
			if _pickup_ring != null:
				_pickup_ring.call("set_radius", pickup_radius)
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
	var baked := _body_sprite != null and _body_sprite.visible
	if not baked:
		var speed_ratio := clampf(velocity.length() / maxf(move_speed, 1.0), 0.0, 1.0)
		PlayerArt.paint(self, _aim_direction, _walk_time * 13.0, speed_ratio,
			_hit_flash_timer > 0.0, _muzzle_flash_timer / 0.08)
		return

	if _muzzle_flash_timer <= 0.0:
		return

	var aim := _aim_direction
	if not PlayerArt.frames().is_empty():
		aim = PlayerArt.aim_for_row(PlayerArt.direction_row(_aim_direction))
	var perp := aim.orthogonal()
	var lift := maxf(0.0, -aim.y)
	var hand := aim * 9.0 + Vector2.RIGHT * (10.5 * lift)
	var gun_tip := hand + aim * 15.0
	PlayerArt.draw_muzzle(self, aim, perp, gun_tip, _muzzle_flash_timer / 0.08)
