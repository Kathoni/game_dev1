extends SceneTree

var main: Node
var hud: Node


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
	hud = main.get_node("HUD")
	await create_timer(1.0).timeout

	await _measure("all")
	hud._sparkles.visible = false
	await _measure("no_sparkles")
	hud._top_bar.visible = false
	await _measure("no_sparkles_topbar")
	hud._hint_label.visible = false
	await _measure("no_sparkles_topbar_hint")
	hud.banner_label.visible = false
	hud.toast_label.visible = false
	await _measure("no_banner_toast")
	hud._root.visible = false
	await _measure("no_hud")
	quit()


func _measure(label: String) -> void:
	for i in 5:
		await process_frame
	var start := Time.get_ticks_usec()
	for i in 30:
		await process_frame
	var elapsed := float(Time.get_ticks_usec() - start) / 1_000_000.0
	print("PROBE %s fps=%.1f frame_ms=%.1f" % [label, 30.0 / elapsed, elapsed * 1000.0 / 30.0])
