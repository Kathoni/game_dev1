extends SceneTree

var failures := 0


func _init() -> void:
	call_deferred("_run")


func _check(label: String, condition: bool) -> void:
	print(("PASS " if condition else "FAIL ") + label)
	if not condition:
		failures += 1


func _tap_key(code: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = true
	Input.parse_input_event(event)
	await process_frame
	var release := InputEventKey.new()
	release.physical_keycode = code
	release.keycode = code
	release.pressed = false
	Input.parse_input_event(release)
	await process_frame


func _run() -> void:
	var packed := load("res://scenes/main/Main.tscn") as PackedScene
	var main := packed.instantiate()
	root.add_child(main)
	await process_frame
	await process_frame

	_check("intro state", main.state == main.State.INTRO)
	await _tap_key(KEY_TAB)
	_check("tab starts run", main.state == main.State.PLAYING and not paused)

	var player := main.get_node("World/Player") as Player
	player.max_hp = 100_000.0
	player.current_hp = 100_000.0
	main.set_process(false)

	main._spawn_enemy(Enemy.Archetype.SWARMER, player.global_position + Vector2(110, 0), 0.0)
	await create_timer(2.5).timeout
	_check("auto-fire kills enemy", main.kills >= 1)
	_check("enemy list cleaned", Enemy.instances().is_empty())

	await _tap_key(KEY_TAB)
	_check("tab pauses", main.state == main.State.PAUSED and paused)
	await _tap_key(KEY_TAB)
	_check("tab resumes", main.state == main.State.PLAYING and not paused)

	player.add_xp(50)
	await process_frame
	await process_frame
	_check("level up opens modal", main.state == main.State.LEVEL_UP and paused)
	main._on_upgrade_chosen("rapid_fire")
	await process_frame
	_check("upgrade resumes play", main.state == main.State.PLAYING and not paused)
	_check("upgrade applied", player.get_upgrade_stacks("rapid_fire") == 1)

	print("SMOKE failures=%d" % failures)
	quit(1 if failures > 0 else 0)
