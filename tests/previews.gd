extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _capture(path: String) -> void:
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	image.save_png(path)
	print("PREVIEW ", path)

func _run() -> void:
	var packed := load("res://scenes/main/Main.tscn") as PackedScene
	var main := packed.instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	await create_timer(1.8).timeout
	await _capture("res://docs/preview_intro.png")

	main._start_run()
	main.set_process(false)
	main.hud.set_time(83.0)
	main.hud.set_kills(37)
	main.hud.set_level(6)
	main.hud.set_xp(118, 191)
	main.hud.set_wave(3)
	var player := main.get_node("World/Player") as Player
	player.max_hp = 100_000.0
	player.current_hp = 100_000.0
	player.level = 6
	player.xp_to_next_level = 1_000_000
	player.damage_multiplier = 1.5
	player.fire_rate_multiplier = 1.4
	player._fire_cooldown = 1_000_000.0

	main._spawn_enemy(Enemy.Archetype.SWARMER, player.global_position + Vector2(-170, -90), 0.0)
	main._spawn_enemy(Enemy.Archetype.SWARMER, player.global_position + Vector2(170, 90), 0.0)
	main._spawn_enemy(Enemy.Archetype.RUNNER, player.global_position + Vector2(180, -110), 0.0)
	main._spawn_enemy(Enemy.Archetype.BRUTE, player.global_position + Vector2(-40, 190), 0.0)
	for node in Enemy.instances():
		var enemy := node as Enemy
		enemy.move_speed = 0.0
		enemy.velocity = Vector2.ZERO
		enemy.take_damage(enemy.max_hp * 0.35)
	var gem_scene := load("res://scenes/pickups/XpGem.tscn") as PackedScene
	for i in 6:
		var angle := TAU * float(i) / 6.0
		var gem := gem_scene.instantiate() as XpGem
		gem.setup(10 if i % 2 == 0 else 25)
		main.pickups_root.add_child(gem)
		gem.global_position = player.global_position + Vector2.from_angle(angle) * 130.0
	await create_timer(2.7).timeout
	await _capture("res://docs/preview_hud.png")

	player.xp_to_next_level = 50
	player.current_xp = 0
	player.add_xp(50)
	main.hud.set_level(player.level)
	await create_timer(0.9).timeout
	await _capture("res://docs/preview_levelup.png")

	main.level_up_modal.close()
	main.state = main.State.PLAYING
	paused = false
	player._invulnerability_timer = 0.0
	player.take_damage(999_999.0)
	await create_timer(0.9).timeout
	await _capture("res://docs/preview_gameover.png")
	quit()
