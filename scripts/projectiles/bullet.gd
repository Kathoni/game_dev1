class_name Bullet
extends Node2D
## Auto-fired projectile with pierce support and off-screen cleanup.
##
## Hits are resolved with a direct distance check against the shared enemy
## list, so no physics body or broadphase is involved.

const SPEED := 820.0
const LIFETIME := 2.0

var direction := Vector2.RIGHT
var damage := 20.0
var pierce_remaining := 0
var lifetime := LIFETIME

var _hit_ids: Array[int] = []


func _ready() -> void:
	pass


func setup(p_direction: Vector2, p_damage: float, p_pierce: int) -> void:
	direction = p_direction.normalized()
	damage = p_damage
	pierce_remaining = p_pierce
	rotation = direction.angle()
	queue_redraw()


func _physics_process(delta: float) -> void:
	global_position += direction * SPEED * delta
	lifetime -= delta

	if lifetime <= 0.0:
		queue_free()
		return

	if _check_hits():
		return

	var viewport := get_viewport()
	if viewport != null:
		var screen_position := viewport.get_canvas_transform() * global_position
		if not viewport.get_visible_rect().grow(140.0).has_point(screen_position):
			queue_free()


## Manual overlap test against enemy instances. Enemies are plain Node2Ds, so
## there is no physics body to bounce off and one distance check replaces the
## whole physics broadphase for each bullet.
func _check_hits() -> bool:
	for node in Enemy.instances():
		var enemy := node as Enemy
		if enemy == null or enemy._dead or enemy.is_queued_for_deletion():
			continue
		if _hit_ids.has(enemy.get_instance_id()):
			continue
		var reach := enemy.body_radius + 5.0
		if global_position.distance_squared_to(enemy.global_position) > reach * reach:
			continue

		_hit_ids.append(enemy.get_instance_id())
		enemy.take_damage(damage, direction)
		pierce_remaining -= 1
		if pierce_remaining < 0:
			queue_free()
			return true
	return false


func _draw() -> void:
	draw_line(Vector2(-13.0, 0.0), Vector2(-2.0, 0.0),
		Color(1.0, 0.78, 0.36, 0.4), 2.0, true)
	draw_circle(Vector2.ZERO, 4.0, Color("#2a1f12"))
	draw_circle(Vector2.ZERO, 3.2, Color("#ffcf6e"))
	draw_circle(Vector2(-0.7, -0.7), 1.3, Color("#fff3c4"))
