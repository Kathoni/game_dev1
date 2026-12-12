extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var packed := load("res://scenes/main/Main.tscn") as PackedScene
	var main := packed.instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	main._start_run()
	main.set_process(false)
	var player := main.get_node("World/Player") as Player
	player._fire_cooldown = 1_000_000.0
	player.max_hp = 1_000_000.0
	player.current_hp = 1_000_000.0

	await create_timer(1.5).timeout
	main._spawn_enemy(Enemy.Archetype.SWARMER, player.global_position + Vector2(-120, -60), 0.0)
	main._spawn_enemy(Enemy.Archetype.RUNNER, player.global_position + Vector2(120, -70), 0.0)
	main._spawn_enemy(Enemy.Archetype.BRUTE, player.global_position + Vector2(0, 150), 0.0)
	main._spawn_enemy(Enemy.Archetype.SWARMER, player.global_position + Vector2(-70, 110), 0.0)
	player._aim_direction = Vector2(1.0, -0.35).normalized()
	player.velocity = Vector2(180, 0)
	await create_timer(0.4).timeout
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	image.save_png("res://tests/shot.png")
	print("SHOT saved ", image.get_size())
	quit()
