extends SceneTree

const COUNT := 30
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

	await create_timer(1.0).timeout
	print("BENCH settled")

	var start := Time.get_ticks_usec()
	for i in FRAMES:
		await process_frame
		if i % 10 == 0:
			print("BENCH frame=%d fps=%.1f" % [i, Engine.get_frames_per_second()])
	var elapsed := float(Time.get_ticks_usec() - start) / 1_000_000.0
	print("BENCH count=%d fps=%.1f frame_ms=%.3f process_ms=%.3f physics_ms=%.3f" % [
		COUNT,
		float(FRAMES) / elapsed,
		elapsed * 1000.0 / float(FRAMES),
		Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
		Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
	])
	quit()
