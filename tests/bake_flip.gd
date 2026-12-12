extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(64, 64)
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var marker := Marker.new()
	vp.add_child(marker)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var image := vp.get_texture().get_image()
	print("size=", image.get_size())
	var top := image.get_pixel(8, 8)
	var bottom := image.get_pixel(8, 56)
	print("top_pixel=", top, " bottom_pixel=", bottom)
	if top.r > 0.9:
		print("ORIENTATION=normal")
	elif bottom.r > 0.9:
		print("ORIENTATION=flipped")
	else:
		print("ORIENTATION=blank")
	quit()

class Marker extends Node2D:
	func _draw() -> void:
		draw_rect(Rect2(0, 0, 16, 16), Color(1, 0, 0))
