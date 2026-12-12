extends SceneTree

var main: Node

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var packed := load("res://scenes/main/Main.tscn") as PackedScene
	main = packed.instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	main._start_run()
	main.set_process(false)
	var player := main.get_node("World/Player")
	player._fire_cooldown = 1_000_000.0
	await create_timer(2.0).timeout

	await _measure("all")
	main.get_node("HUD")._root.visible = false
	await _measure("no_hud")
	main.get_node("World").visible = false
	await _measure("no_world")
	main.get_node("World").visible = true
	main.get_node("HUD")._root.visible = true
	main.get_node("World/ArenaFloor").visible = false
	await _measure("no_floor")
	main.get_node("World/ArenaFloor").visible = true
	main.get_node("World/Player").visible = false
	await _measure("no_player")
	main.get_node("World/Player").visible = true
	main.get_node("LevelUpModal").queue_free()
	await _measure("no_modal")
	quit()

func _measure(label: String) -> void:
	for i in 5:
		await process_frame
	var start := Time.get_ticks_usec()
	for i in 30:
		await process_frame
	var elapsed := float(Time.get_ticks_usec() - start) / 1_000_000.0
	print("ISOLATE %s fps=%.1f frame_ms=%.1f" % [label, 30.0 / elapsed, elapsed * 1000.0 / 30.0])
