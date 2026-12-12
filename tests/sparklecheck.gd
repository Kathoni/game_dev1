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
	await create_timer(1.2).timeout

	var hud := main.get_node("HUD")
	var sparkles = hud._sparkles
	print("SPARKLE children=", sparkles.get_child_count(), " parts=", sparkles._particles.size(),
		" sparkle_count=", sparkles._sparkle_count, " heart_count=", sparkles._heart_count)
	for child in sparkles.get_children():
		print("SPARKLE node=", child, " tex=", child.texture, " mm_count=",
			child.multimesh.instance_count if child.multimesh != null else -1)
	for particle in sparkles._particles:
		particle["alpha"] = 0.9
	sparkles._refresh_instances(0.0)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tests/sparkles.png")
	print("SPARKLE shot saved")
	quit()
