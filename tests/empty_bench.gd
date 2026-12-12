extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var node := Node2D.new()
	root.add_child(node)
	var label := Label.new()
	label.text = "hello"
	root.add_child(label)
	for i in 10:
		await process_frame
	var start := Time.get_ticks_usec()
	for i in 60:
		await process_frame
	var elapsed := float(Time.get_ticks_usec() - start) / 1_000_000.0
	print("EMPTY fps=%.1f frame_ms=%.2f" % [60.0 / elapsed, elapsed * 1000.0 / 60.0])
	quit()
