extends Node2D

enum State { INTRO, PLAYING, PAUSED, LEVEL_UP, GAME_OVER }

const WAVE_DURATION := 30.0
const ENEMY_SCENE: PackedScene = preload("res://scenes/enemies/Enemy.tscn")
const XP_GEM_SCENE: PackedScene = preload("res://scenes/pickups/XpGem.tscn")
const DAMAGE_NUMBER_SCENE: PackedScene = preload("res://scenes/effects/DamageNumber.tscn")

const UPGRADE_NAMES := {
	"rapid_fire": "RAPID FIRE",
	"heavy_caliber": "HEAVY CALIBER",
	"multishot": "MULTISHOT",
	"piercing_rounds": "PIERCING ROUNDS",
	"magnet_field": "MAGNET FIELD",
	"vitality": "VITALITY",
	"swiftness": "SWIFTNESS",
}

@onready var world: Node2D = $World
@onready var player: Player = $World/Player
@onready var enemies_root: Node2D = $World/Enemies
@onready var pickups_root: Node2D = $World/Pickups
@onready var effects_root: Node2D = $World/Effects
@onready var hud: HUD = $HUD
@onready var level_up_modal: LevelUpModal = $LevelUpModal

var state: State = State.PLAYING
var survival_time := 0.0
var wave := 1
var kills := 0

var _spawn_timer := 1.0
var _pending_level_ups := 0
var _level_up_scheduled := false


func _ready() -> void:
	add_to_group("main")
	process_mode = Node.PROCESS_MODE_ALWAYS
	world.process_mode = Node.PROCESS_MODE_PAUSABLE
	hud.process_mode = Node.PROCESS_MODE_ALWAYS
	level_up_modal.process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = false

	player.health_changed.connect(_on_player_health_changed)
	player.xp_changed.connect(_on_player_xp_changed)
	player.level_changed.connect(_on_player_level_changed)
	player.level_up.connect(_on_player_level_up)
	player.stats_changed.connect(_refresh_stats)
	player.died.connect(_on_player_died)

	hud.restart_requested.connect(_on_restart_requested)
	hud.intro_dismissed.connect(_start_run)
	level_up_modal.upgrade_chosen.connect(_on_upgrade_chosen)

	hud.set_health(player.current_hp, player.max_hp)
	hud.set_xp(player.current_xp, player.xp_to_next_level)
	hud.set_level(player.level)
	hud.set_time(0.0)
	hud.set_wave(wave)
	hud.set_kills(0)
	_refresh_stats()

	state = State.INTRO
	hud.show_intro()
	get_tree().paused = true

	# Bake the tiny enemy and player sprite sheets during the intro so gameplay
	# only ever draws one textured quad per actor.
	EnemyArt.ensure_baked(self)
	PlayerArt.ensure_baked(self)


func _start_run() -> void:
	if state != State.INTRO:
		return
	state = State.PLAYING
	get_tree().paused = false
	get_viewport().gui_release_focus()
	hud.hide_intro()
	_spawn_timer = 1.1
	hud.show_wave_banner(wave)


func _process(delta: float) -> void:
	if state != State.PLAYING:
		return

	survival_time += delta
	hud.set_time(survival_time)

	var new_wave := int(survival_time / WAVE_DURATION) + 1
	if new_wave != wave:
		wave = new_wave
		hud.set_wave(wave)
		hud.show_wave_banner(wave)

	_spawn_timer -= delta
	if _spawn_timer <= 0.0:
		_spawn_group()
		_spawn_timer = _spawn_interval()


func _spawn_interval() -> float:
	return maxf(0.28, 1.45 - 0.075 * float(wave - 1))


func _spawn_group() -> void:
	var wave_float := float(wave)
	var brute_chance := minf(0.06 + 0.012 * (wave_float - 1.0), 0.24)
	var runner_chance := minf(0.16 + 0.02 * (wave_float - 1.0), 0.42)
	var roll := randf()
	var origin := _random_spawn_position()

	if roll < brute_chance:
		_spawn_enemy(Enemy.Archetype.BRUTE, origin, 0.0)
	elif roll < brute_chance + runner_chance:
		var runner_count := 1 + mini(2, int((wave - 1) / 5))
		for i in runner_count:
			_spawn_enemy(Enemy.Archetype.RUNNER, origin, 55.0)
	else:
		var swarmer_count := 2 + mini(4, int((wave - 1) / 3))
		for i in swarmer_count:
			_spawn_enemy(Enemy.Archetype.SWARMER, origin, 42.0)


func _spawn_enemy(type: Enemy.Archetype, origin: Vector2, spread: float) -> void:
	var enemy := ENEMY_SCENE.instantiate() as Enemy
	if enemy == null:
		return
	enemies_root.add_child(enemy)
	enemy.global_position = origin + Vector2(
		randf_range(-spread, spread),
		randf_range(-spread, spread)
	)
	enemy.configure(type, wave)
	enemy.died.connect(_on_enemy_died)


func _random_spawn_position() -> Vector2:
	var half := get_viewport().get_visible_rect().size * 0.5 + Vector2(90.0, 90.0)
	var origin := player.global_position
	match randi() % 4:
		0:
			return origin + Vector2(randf_range(-half.x, half.x), -half.y)
		1:
			return origin + Vector2(randf_range(-half.x, half.x), half.y)
		2:
			return origin + Vector2(-half.x, randf_range(-half.y, half.y))
		_:
			return origin + Vector2(half.x, randf_range(-half.y, half.y))


func spawn_damage_number(world_position: Vector2, amount: float) -> void:
	var number := DAMAGE_NUMBER_SCENE.instantiate() as DamageNumber
	if number == null:
		return
	number.setup(amount)
	number.position = world_position
	effects_root.add_child(number)


func _spawn_xp_gem(world_position: Vector2, xp_value: int) -> void:
	var gem := XP_GEM_SCENE.instantiate() as XpGem
	if gem == null:
		return
	gem.setup(xp_value)
	pickups_root.add_child(gem)
	gem.global_position = world_position + Vector2(
		randf_range(-7.0, 7.0),
		randf_range(-7.0, 7.0)
	)


func _on_enemy_died(_enemy: Enemy, death_position: Vector2, xp_value: int) -> void:
	kills += 1
	hud.set_kills(kills)
	_spawn_xp_gem(death_position, xp_value)


func _on_player_health_changed(current_hp: float, max_hp: float) -> void:
	hud.set_health(current_hp, max_hp)


func _on_player_xp_changed(current_xp: int, xp_to_next: int) -> void:
	hud.set_xp(current_xp, xp_to_next)


func _on_player_level_changed(new_level: int) -> void:
	hud.set_level(new_level)


func _refresh_stats() -> void:
	hud.set_stats(player)


func _on_player_level_up(_new_level: int) -> void:
	_pending_level_ups += 1
	if state == State.PLAYING and not _level_up_scheduled:
		_level_up_scheduled = true
		call_deferred("_enter_level_up")


func _enter_level_up() -> void:
	_level_up_scheduled = false
	if state != State.PLAYING or _pending_level_ups <= 0:
		return
	state = State.LEVEL_UP
	get_tree().paused = true
	level_up_modal.open(player.level, _pending_level_ups)


func _on_upgrade_chosen(upgrade_id: String) -> void:
	if state != State.LEVEL_UP:
		return

	player.apply_upgrade(upgrade_id)
	_pending_level_ups = maxi(0, _pending_level_ups - 1)
	_refresh_stats()

	var title: String = UPGRADE_NAMES.get(upgrade_id, "UPGRADE")
	hud.show_toast("ACQUIRED: %s" % title)

	if _pending_level_ups > 0:
		level_up_modal.open(player.level, _pending_level_ups)
	else:
		level_up_modal.close()
		state = State.PLAYING
		get_tree().paused = false


func _input(event: InputEvent) -> void:
	# Pause is read before the GUI so a focused button cannot swallow Tab with
	# Godot's built-in "ui_focus_next" action.
	if not event.is_action_pressed("pause"):
		return

	if state == State.PLAYING:
		state = State.PAUSED
		get_tree().paused = true
		hud.set_paused(true)
		get_viewport().set_input_as_handled()
	elif state == State.PAUSED:
		state = State.PLAYING
		get_tree().paused = false
		hud.set_paused(false)
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if state != State.INTRO:
		return

	var wants_start := false
	if event is InputEventKey:
		var key := event as InputEventKey
		wants_start = key.pressed and not key.echo
	elif event is InputEventMouseButton:
		wants_start = (event as InputEventMouseButton).pressed
	if wants_start:
		get_viewport().set_input_as_handled()
		_start_run()


func _on_player_died() -> void:
	if state == State.GAME_OVER:
		return
	state = State.GAME_OVER
	_pending_level_ups = 0
	level_up_modal.close()
	hud.set_paused(false)
	get_tree().paused = true
	hud.show_game_over(survival_time, player.level, kills)


func _on_restart_requested() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()
