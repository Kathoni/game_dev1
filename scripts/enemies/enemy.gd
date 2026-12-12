class_name Enemy
extends Node2D
## Data-driven enemy with three archetypes and simple crowd separation.
##
## Enemies only simulate; EnemyRenderer batches their baked sprite frames into a
## single canvas item, which keeps large waves cheap on weaker GPUs.

signal died(enemy: Enemy, death_position: Vector2, xp_value: int)

enum Archetype { SWARMER, RUNNER, BRUTE }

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
var velocity := Vector2.ZERO

var _player: Node2D
var _flash_timer := 0.0
var _damage_cooldown := 0.0
var _knockback := Vector2.ZERO
var _facing := Vector2.RIGHT
var _dead := false
var _anim_time := 0.0
var _anim_offset := 0.0
var _separation := Vector2.ZERO
var _separation_slot := 0

## Crowd separation is a soft force, so each enemy refreshes it only every
## fourth frame. The O(n^2) neighbour scan is therefore spread across frames
## instead of running for every enemy on every frame.
const SEPARATION_SLOTS := 4


static func instances() -> Array:
	return _instances


func _ready() -> void:
	add_to_group("enemies")
	_instances.append(self)
	_player = get_tree().get_first_node_in_group("player") as Node2D
	_anim_offset = randf() * 10.0
	_separation_slot = randi() % SEPARATION_SLOTS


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


func _process(delta: float) -> void:
	if _dead:
		return

	_flash_timer = maxf(_flash_timer - delta, 0.0)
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

	if (Engine.get_process_frames() + _separation_slot) % SEPARATION_SLOTS == 0:
		_separation = _compute_separation()
	var desired := _facing * move_speed + _separation * 75.0 + _knockback
	velocity = velocity.lerp(desired, 1.0 - exp(-9.0 * delta))
	global_position += velocity * delta
	_knockback = _knockback.move_toward(Vector2.ZERO, 620.0 * delta)

	if distance <= body_radius + 18.0 and _damage_cooldown <= 0.0:
		if _player.has_method("take_damage"):
			_player.take_damage(contact_damage)
			_damage_cooldown = 0.8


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

	if hit_direction.length_squared() > 0.001:
		var strength := 40.0 if archetype == Archetype.BRUTE else 110.0
		_knockback = hit_direction.normalized() * strength

	_spawn_damage_number(amount)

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
