extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _capture(path: String) -> void:
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	image.save_png(path)
	print("SHOT ", path)

func _run() -> void:
	var packed := load("res://scenes/main/Main.tscn") as PackedScene
	var main := packed.instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	await create_timer(1.5).timeout
	await _capture("res://tests/intro.png")

	main._start_run()
	main.set_process(false)
	var player := main.get_node("World/Player") as Player
	player._fire_cooldown = 1_000_000.0
	player.max_hp = 1_000_000.0
	player.current_hp = 1_000_000.0

	var swarmer := Enemy.instances()
	main._spawn_enemy(Enemy.Archetype.SWARMER, player.global_position + Vector2(-130, -80), 0.0)
	main._spawn_enemy(Enemy.Archetype.RUNNER, player.global_position + Vector2(130, -60), 0.0)
	main._spawn_enemy(Enemy.Archetype.BRUTE, player.global_position + Vector2(20, 150), 0.0)
	main._spawn_enemy(Enemy.Archetype.SWARMER, player.global_position + Vector2(-80, 120), 0.0)
	for node in Enemy.instances():
		var enemy := node as Enemy
		enemy.take_damage(enemy.max_hp * 0.45)
	await create_timer(0.3).timeout
	await _capture("res://tests/gameplay.png")

	var event := InputEventKey.new()
	event.physical_keycode = KEY_TAB
	event.pressed = true
	Input.parse_input_event(event)
	await create_timer(0.6).timeout
	await _capture("res://tests/pause.png")
	quit()
