extends SceneTree

const COUNT := 120
const FRAMES := 60


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	print("BENCH boot")
	var packed := load("res://scenes/main/Main.tscn") as PackedScene
	var main := packed.instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	main._start_run()
	main.set_process(false)

	var player := main.get_node("World/Player") as Node2D
	player._fire_cooldown = 1_000_000.0
	player.max_hp = 1_000_000.0
	player.current_hp = 1_000_000.0

	for i in COUNT:
		var angle := TAU * float(i) / float(COUNT)
		var position := player.global_position + Vector2.from_angle(angle) * randf_range(120.0, 600.0)
		main._spawn_enemy(Enemy.Archetype.SWARMER, position, 0.0)
	print("BENCH spawned")

	await create_timer(1.5).timeout
	print("BENCH settled")
	await _measure("enemies_visible", FRAMES)

	var enemies := main.get_node("World/Enemies")
	enemies.visible = false
	await _measure("enemies_hidden", 30)
	enemies.visible = true
	enemies.process_mode = Node.PROCESS_MODE_DISABLED
	await _measure("enemies_frozen", 30)
	enemies.visible = false
	await _measure("frozen_hidden", 30)
	quit()


func _measure(label: String, frames: int) -> void:
	for i in 5:
		await process_frame
	var start := Time.get_ticks_usec()
	for i in frames:
		await process_frame
	var elapsed := float(Time.get_ticks_usec() - start) / 1_000_000.0
	print("BENCH %s count=%d fps=%.1f frame_ms=%.1f process_ms=%.2f physics_ms=%.2f" % [
		label,
		COUNT,
		float(frames) / elapsed,
		elapsed * 1000.0 / float(frames),
		Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
		Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
	])
