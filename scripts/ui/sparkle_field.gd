class_name SparkleField
extends Node2D
## Ambient pastel sparkles and hearts drifting behind the HUD panels.
##
## Both shapes are pre-baked into tiny textures and drawn through a pair of
## MultiMeshes, so the whole field costs two draw calls instead of one per
## particle. That matters on low-end GPUs where each canvas primitive is
## surprisingly expensive.

const PALETTE: Array[Color] = [
	Color("#a9dcff"),
	Color("#d8f1ff"),
	Color("#ffbfd9"),
	Color("#ffe3f0"),
	Color("#c9c2ff"),
]
const ANIMATION_INTERVAL := 1.0 / 12.0
const PARTICLE_COUNT := 16
const HEART_RATIO := 0.34
const TEX_SIZE := 32

var _particles: Array[Dictionary] = []
var _sparkle_mesh: MultiMesh
var _heart_mesh: MultiMesh
var _sparkle_count := 0
var _heart_count := 0
var _initialized := false
var _anim_accum := 0.0


func _ready() -> void:
	_build_particles()
	_build_nodes()
	_initialized = true
	_refresh_instances(0.0)


func _build_particles() -> void:
	var view := get_viewport().get_visible_rect().size
	for i in PARTICLE_COUNT:
		var heart := randf() < HEART_RATIO
		if heart:
			_heart_count += 1
		else:
			_sparkle_count += 1
		_particles.append({
			"position": Vector2(randf() * view.x, randf() * view.y),
			"speed": randf_range(7.0, 24.0),
			"size": randf_range(1.6, 4.2),
			"phase": randf() * TAU,
			"drift": randf_range(-9.0, 9.0),
			"heart": heart,
			"color": PALETTE[randi() % PALETTE.size()],
			"alpha": randf_range(0.09, 0.2),
		})


func _build_nodes() -> void:
	_sparkle_mesh = _make_multimesh(_sparkle_count, _make_sparkle_texture())
	_heart_mesh = _make_multimesh(_heart_count, _make_heart_texture())


func _make_multimesh(count: int, texture: Texture2D) -> MultiMesh:
	if count <= 0:
		return null

	var mesh := QuadMesh.new()
	mesh.size = Vector2(TEX_SIZE, TEX_SIZE)

	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_2D
	multimesh.use_colors = true
	multimesh.mesh = mesh
	multimesh.instance_count = count

	var node := MultiMeshInstance2D.new()
	node.multimesh = multimesh
	node.texture = texture
	add_child(node)
	return multimesh


func _make_sparkle_texture() -> ImageTexture:
	var image := Image.create(TEX_SIZE, TEX_SIZE, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.0, 0.0, 0.0, 0.0))
	var center := TEX_SIZE * 0.5
	for y in TEX_SIZE:
		for x in TEX_SIZE:
			var dx := absf(float(x) + 0.5 - center)
			var dy := absf(float(y) + 0.5 - center)
			var distance := sqrt(dx * dx + dy * dy)
			var core := clampf(1.0 - distance / 3.4, 0.0, 1.0)
			var cross := clampf(1.0 - minf(dx, dy) / 1.15, 0.0, 1.0) \
				* clampf(1.0 - maxf(dx, dy) / (center - 1.0), 0.0, 1.0)
			image.set_pixel(x, y, Color(1.0, 1.0, 1.0, clampf(core + cross * 0.8, 0.0, 1.0)))
	return ImageTexture.create_from_image(image)


func _make_heart_texture() -> ImageTexture:
	var image := Image.create(TEX_SIZE, TEX_SIZE, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.0, 0.0, 0.0, 0.0))
	var center := TEX_SIZE * 0.5
	for y in TEX_SIZE:
		for x in TEX_SIZE:
			var cover := 0.0
			for sy in 2:
				for sx in 2:
					var px := (float(x) + 0.25 + 0.5 * float(sx) - center) / 11.0
					var py := (center - (float(y) + 0.25 + 0.5 * float(sy))) / 11.0
					var q := px * px + py * py - 1.0
					if q * q * q - px * px * py * py * py <= 0.0:
						cover += 0.25
			if cover > 0.0:
				image.set_pixel(x, y, Color(1.0, 1.0, 1.0, cover))
	return ImageTexture.create_from_image(image)


func _process(delta: float) -> void:
	if not _initialized:
		return

	_anim_accum += delta
	if _anim_accum < ANIMATION_INTERVAL:
		return

	var step := _anim_accum
	_anim_accum = 0.0
	_refresh_instances(step)


func _refresh_instances(step: float) -> void:
	var view := get_viewport().get_visible_rect().size
	var sparkle_index := 0
	var heart_index := 0

	for particle in _particles:
		var position: Vector2 = particle["position"]
		var drift: float = particle["drift"]
		var speed: float = particle["speed"]
		position += Vector2(drift * step, -speed * step)
		particle["phase"] = float(particle["phase"]) + step * 1.6

		if position.y < -24.0:
			position = Vector2(randf() * view.x, view.y + 24.0)
		if position.x < -24.0:
			position.x = view.x + 24.0
		elif position.x > view.x + 24.0:
			position.x = -24.0
		particle["position"] = position

		var base: Color = particle["color"]
		var size_px: float = particle["size"]
		var phase: float = particle["phase"]
		var alpha: float = float(particle["alpha"]) * (0.55 + 0.45 * sin(phase))
		var tint := Color(base.r, base.g, base.b, alpha)

		var heart: bool = particle["heart"]
		var drawn_size := size_px * (3.4 if heart else 5.6)
		var scale := drawn_size / float(TEX_SIZE)
		var transform := Transform2D(0.0, position).scaled_local(Vector2(scale, scale))

		if heart:
			if _heart_mesh != null and heart_index < _heart_count:
				_heart_mesh.set_instance_transform_2d(heart_index, transform)
				_heart_mesh.set_instance_color(heart_index, tint)
			heart_index += 1
		else:
			if _sparkle_mesh != null and sparkle_index < _sparkle_count:
				_sparkle_mesh.set_instance_transform_2d(sparkle_index, transform)
				_sparkle_mesh.set_instance_color(sparkle_index, tint)
			sparkle_index += 1
