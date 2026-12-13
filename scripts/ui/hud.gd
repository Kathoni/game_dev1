class_name HUD
extends CanvasLayer
## Soft baby-blue "starlight" interface: readouts, intro guide, pause and game over.
## All visuals are built procedurally so the project stays asset-free.

signal restart_requested
signal intro_dismissed

const HeartIconScript = preload("res://scripts/ui/heart_icon.gd")
const SparkleFieldScript = preload("res://scripts/ui/sparkle_field.gd")

const INK := Color("#eef9ff")
const INK_SOFT := Color("#a9cbe6")
const BABY := Color("#a9dcff")
const BABY_LIGHT := Color("#dff4ff")
const BABY_DEEP := Color("#6fc4f2")
const PINK := Color("#ff9ec7")
const PINK_LIGHT := Color("#ffd6e8")
const MAGENTA := Color("#ff6fb2")
const GOLD := Color("#ffe08a")
const PANEL_BG := Color(0.035, 0.086, 0.145, 0.93)
const PANEL_BG_SOFT := Color(0.055, 0.12, 0.195, 0.94)
const PANEL_BORDER := Color(0.66, 0.86, 1.0, 0.55)
const PANEL_GLOW := Color(0.55, 0.8, 1.0, 0.2)
const SHADOW := Color(0.008, 0.03, 0.06, 0.8)
const SHADOW_BLUE := Color(0.01, 0.07, 0.13, 0.95)
const SHADOW_PINK := Color(0.24, 0.05, 0.15, 0.95)

var health_bar: ProgressBar
var health_label: Label
var xp_bar: ProgressBar
var level_label: Label
var timer_label: Label
var wave_label: Label
var kills_label: Label
var stats_label: Label
var banner_label: Label
var toast_label: Label
var pause_panel: Control
var game_over_panel: Control
var restart_button: Button
var game_over_time: Label
var game_over_level: Label
var game_over_kills: Label

var _root: Control
var _top_bar: PanelContainer
var _heart
var _xp_label: Label
var _hint_label: Label
var _pause_box: PanelContainer
var _game_box: PanelContainer
var _intro_layer: Control
var _intro_box: PanelContainer
var _intro_button: Button
var _sparkles

var _level := 1
var _xp := 0
var _xp_next := 50
var _low_hp := false
var _time := 0.0
var _last_second := -1
var _hp_tween: Tween
var _xp_tween: Tween
var _banner_tween: Tween
var _toast_tween: Tween
var _restart_tween: Tween
var _intro_hiding := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	_root.modulate.a = 0.0
	var fade := create_tween()
	fade.tween_property(_root, "modulate:a", 1.0, 0.5)


func _process(delta: float) -> void:
	_time += delta

	if _hint_label != null:
		_hint_label.modulate.a = 0.55 + 0.2 * sin(_time * 2.0)

	if _low_hp and health_bar != null:
		health_bar.modulate.a = 0.78 + 0.22 * sin(_time * 6.0)
	elif health_bar != null:
		health_bar.modulate.a = 1.0


# ---------------------------------------------------------------------------
# Public API used by Main and Player signals.
# ---------------------------------------------------------------------------

func set_health(current_hp: float, max_hp: float) -> void:
	if health_bar == null:
		return

	health_bar.max_value = maxf(1.0, max_hp)
	var target := clampf(current_hp, 0.0, max_hp)
	if _hp_tween != null and _hp_tween.is_valid():
		_hp_tween.kill()
	_hp_tween = create_tween()
	_hp_tween.tween_property(health_bar, "value", target, 0.2) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	health_label.text = "HP  %d / %d" % [ceili(current_hp), ceili(max_hp)]
	_low_hp = current_hp <= max_hp * 0.3
	health_label.modulate = PINK_LIGHT if _low_hp else INK


func set_xp(current_xp: int, xp_to_next: int) -> void:
	if xp_bar == null:
		return

	_xp = current_xp
	_xp_next = maxi(1, xp_to_next)
	xp_bar.max_value = _xp_next
	if _xp_tween != null and _xp_tween.is_valid():
		_xp_tween.kill()
	_xp_tween = create_tween()
	_xp_tween.tween_property(xp_bar, "value", float(clampi(_xp, 0, _xp_next)), 0.28) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_refresh_level_text()


func set_level(new_level: int) -> void:
	_level = new_level
	_refresh_level_text()


func set_time(seconds: float) -> void:
	if timer_label == null:
		return
	var total := maxi(0, int(seconds))
	var minutes := total / 60
	var remainder := total % 60
	timer_label.text = "%02d:%02d" % [minutes, remainder]

	if total != _last_second:
		_last_second = total
		timer_label.pivot_offset = timer_label.size * 0.5
		timer_label.scale = Vector2(1.06, 1.06)
		var pulse := create_tween()
		pulse.tween_property(timer_label, "scale", Vector2.ONE, 0.22) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func set_wave(new_wave: int) -> void:
	if wave_label != null:
		wave_label.text = "WAVE %d" % new_wave


func set_kills(total_kills: int) -> void:
	if kills_label != null:
		kills_label.text = "KILLS  %d" % total_kills


func set_stats(player: Player) -> void:
	if stats_label == null:
		return
	stats_label.text = "DMG x%.2f    RATE x%.2f    SHOTS %d    PIERCE %d    SPEED %d    PICKUP %d" % [
		player.damage_multiplier,
		player.fire_rate_multiplier,
		player.projectile_count,
		player.pierce_count,
		roundi(player.move_speed),
		roundi(player.pickup_radius),
	]


func show_wave_banner(new_wave: int) -> void:
	if banner_label == null:
		return

	banner_label.text = "WAVE %d" % new_wave
	banner_label.modulate = Color(1.0, 1.0, 1.0, 0.0)
	banner_label.scale = Vector2(0.86, 0.86)
	banner_label.pivot_offset = Vector2(520.0, 55.0)

	if _banner_tween != null and _banner_tween.is_valid():
		_banner_tween.kill()
	_banner_tween = create_tween()
	_banner_tween.tween_property(banner_label, "modulate:a", 1.0, 0.2)
	_banner_tween.parallel().tween_property(banner_label, "scale", Vector2.ONE, 0.38) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_banner_tween.tween_interval(0.85)
	_banner_tween.tween_property(banner_label, "modulate:a", 0.0, 0.5)


func show_toast(message: String) -> void:
	if toast_label == null:
		return

	toast_label.text = message
	toast_label.modulate.a = 0.0
	toast_label.scale = Vector2(0.94, 0.94)
	toast_label.pivot_offset = Vector2(500.0, 20.0)

	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_property(toast_label, "modulate:a", 1.0, 0.15)
	_toast_tween.parallel().tween_property(toast_label, "scale", Vector2.ONE, 0.24) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_toast_tween.tween_interval(1.25)
	_toast_tween.tween_property(toast_label, "modulate:a", 0.0, 0.4)


func set_paused(is_paused: bool) -> void:
	if pause_panel == null:
		return

	if is_paused:
		pause_panel.visible = true
		pause_panel.modulate.a = 0.0
		_pause_box.scale = Vector2(0.94, 0.94)
		var tween := create_tween()
		tween.tween_property(pause_panel, "modulate:a", 1.0, 0.2)
		tween.parallel().tween_property(_pause_box, "scale", Vector2.ONE, 0.3) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		pause_panel.visible = false


func show_game_over(survival_seconds: float, level_reached: int, total_kills: int) -> void:
	if game_over_panel == null:
		return

	var total := maxi(0, int(survival_seconds))
	game_over_time.text = "%02d:%02d" % [total / 60, total % 60]
	game_over_level.text = str(level_reached)
	game_over_kills.text = str(total_kills)

	pause_panel.visible = false
	game_over_panel.visible = true
	game_over_panel.modulate.a = 0.0
	_game_box.scale = Vector2(0.9, 0.9)

	var tween := create_tween()
	tween.tween_property(game_over_panel, "modulate:a", 1.0, 0.3)
	tween.parallel().tween_property(_game_box, "scale", Vector2.ONE, 0.5) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	restart_button.pivot_offset = Vector2(140.0, 29.0)
	if _restart_tween != null and _restart_tween.is_valid():
		_restart_tween.kill()
	_restart_tween = create_tween().set_loops()
	_restart_tween.tween_property(restart_button, "scale", Vector2(1.035, 1.035), 0.7) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_restart_tween.tween_property(restart_button, "scale", Vector2.ONE, 0.7) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	restart_button.grab_focus()


func show_intro() -> void:
	if _intro_layer == null:
		return

	_intro_hiding = false
	_intro_layer.visible = true
	_intro_layer.modulate.a = 0.0
	_intro_box.scale = Vector2(0.92, 0.92)
	_intro_box.pivot_offset = Vector2(410.0, 300.0)

	var tween := create_tween()
	tween.tween_property(_intro_layer, "modulate:a", 1.0, 0.35)
	tween.parallel().tween_property(_intro_box, "scale", Vector2.ONE, 0.5) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func hide_intro() -> void:
	if _intro_layer == null or not _intro_layer.visible or _intro_hiding:
		return

	_intro_hiding = true
	var tween := create_tween()
	tween.tween_property(_intro_layer, "modulate:a", 0.0, 0.25)
	tween.parallel().tween_property(_intro_box, "scale", Vector2(0.96, 0.96), 0.25)
	tween.chain().tween_callback(_on_intro_hidden)


# ---------------------------------------------------------------------------
# UI construction.
# ---------------------------------------------------------------------------

func _build_ui() -> void:
	_root = Control.new()
	_root.name = "Root"
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_sparkles = SparkleFieldScript.new()
	_root.add_child(_sparkles)

	_build_top_bar()
	_build_bottom_bar()
	_build_banner_and_toast()
	_build_pause_panel()
	_build_game_over_panel()
	_build_intro()


func _build_top_bar() -> void:
	_top_bar = PanelContainer.new()
	_top_bar.name = "TopBar"
	_top_bar.anchor_left = 0.0
	_top_bar.anchor_right = 1.0
	_top_bar.offset_left = 18.0
	_top_bar.offset_right = -18.0
	_top_bar.offset_top = 14.0
	_top_bar.offset_bottom = 136.0
	_top_bar.add_theme_stylebox_override("panel",
		_panel_style(PANEL_BG, PANEL_BORDER, 1, 22, PANEL_GLOW, 18))
	_root.add_child(_top_bar)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 26)
	margin.add_theme_constant_override("margin_right", 26)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_bottom", 10)
	_top_bar.add_child(margin)

	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 30)
	margin.add_child(columns)

	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(400.0, 0.0)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 5)
	columns.add_child(left)

	var hp_row := HBoxContainer.new()
	hp_row.add_theme_constant_override("separation", 9)
	left.add_child(hp_row)

	_heart = HeartIconScript.new()
	_heart.custom_minimum_size = Vector2(22.0, 22.0)
	hp_row.add_child(_heart)

	health_label = _make_label("HP  100 / 100", 15, INK)
	health_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hp_row.add_child(health_label)

	health_bar = ProgressBar.new()
	health_bar.custom_minimum_size = Vector2(0.0, 14.0)
	health_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	health_bar.show_percentage = false
	health_bar.max_value = 100.0
	health_bar.value = 100.0
	health_bar.add_theme_stylebox_override("background",
		_panel_style(Color(0.04, 0.085, 0.14, 0.95), Color(0.42, 0.65, 0.85, 0.3), 1, 7))
	health_bar.add_theme_stylebox_override("fill",
		_panel_style(PINK, PINK_LIGHT, 1, 7, Color(1.0, 0.55, 0.75, 0.35), 6))
	left.add_child(health_bar)

	var xp_row := HBoxContainer.new()
	xp_row.add_theme_constant_override("separation", 8)
	left.add_child(xp_row)

	level_label = _make_label("LV 1", 15, BABY_LIGHT)
	xp_row.add_child(level_label)

	_xp_label = _make_label("0 / 50 XP", 12, INK_SOFT)
	_xp_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_xp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	xp_row.add_child(_xp_label)

	xp_bar = ProgressBar.new()
	xp_bar.custom_minimum_size = Vector2(0.0, 10.0)
	xp_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	xp_bar.show_percentage = false
	xp_bar.max_value = 50.0
	xp_bar.value = 0.0
	xp_bar.add_theme_stylebox_override("background",
		_panel_style(Color(0.04, 0.085, 0.14, 0.95), Color(0.42, 0.65, 0.85, 0.25), 1, 5))
	xp_bar.add_theme_stylebox_override("fill",
		_panel_style(BABY_DEEP, BABY_LIGHT, 1, 5, Color(0.45, 0.8, 1.0, 0.4), 6))
	left.add_child(xp_bar)

	var center := VBoxContainer.new()
	center.custom_minimum_size = Vector2(280.0, 0.0)
	center.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_theme_constant_override("separation", 3)
	columns.add_child(center)

	timer_label = _make_label("00:00", 40, INK, HORIZONTAL_ALIGNMENT_CENTER)
	_block_shadow(timer_label, SHADOW_BLUE, 4)
	center.add_child(timer_label)

	var wave_pill := PanelContainer.new()
	wave_pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	wave_pill.add_theme_stylebox_override("panel",
		_panel_style(Color(0.55, 0.82, 1.0, 0.13), Color(0.66, 0.88, 1.0, 0.4), 1, 11))
	center.add_child(wave_pill)

	var wave_margin := MarginContainer.new()
	wave_margin.add_theme_constant_override("margin_left", 12)
	wave_margin.add_theme_constant_override("margin_right", 12)
	wave_margin.add_theme_constant_override("margin_top", 1)
	wave_margin.add_theme_constant_override("margin_bottom", 1)
	wave_pill.add_child(wave_margin)

	wave_label = _make_label("WAVE 1", 13, BABY_LIGHT, HORIZONTAL_ALIGNMENT_CENTER)
	wave_margin.add_child(wave_label)

	var right := VBoxContainer.new()
	right.custom_minimum_size = Vector2(400.0, 0.0)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	right.add_theme_constant_override("separation", 4)
	columns.add_child(right)

	kills_label = _make_label("KILLS  0", 22, PINK_LIGHT, HORIZONTAL_ALIGNMENT_RIGHT)
	_block_shadow(kills_label, SHADOW_PINK, 3)
	right.add_child(kills_label)

	var auto_hint := _make_label("AUTO-FIRE ENGAGED",
		11, INK_SOFT, HORIZONTAL_ALIGNMENT_RIGHT)
	auto_hint.modulate.a = 0.9
	right.add_child(auto_hint)


func _build_bottom_bar() -> void:
	var stats_panel := PanelContainer.new()
	stats_panel.anchor_top = 1.0
	stats_panel.anchor_bottom = 1.0
	stats_panel.offset_left = 20.0
	stats_panel.offset_top = -50.0
	stats_panel.offset_right = 830.0
	stats_panel.offset_bottom = -16.0
	stats_panel.add_theme_stylebox_override("panel",
		_panel_style(Color(0.035, 0.08, 0.14, 0.8), Color(0.55, 0.78, 0.96, 0.3), 1, 12))
	_root.add_child(stats_panel)

	var stats_margin := MarginContainer.new()
	stats_margin.add_theme_constant_override("margin_left", 14)
	stats_margin.add_theme_constant_override("margin_right", 14)
	stats_margin.add_theme_constant_override("margin_top", 5)
	stats_margin.add_theme_constant_override("margin_bottom", 5)
	stats_panel.add_child(stats_margin)

	stats_label = _make_label(
		"DMG x1.00    RATE x1.00    SHOTS 1    PIERCE 0    SPEED 240    PICKUP 80",
		12, INK_SOFT)
	stats_margin.add_child(stats_label)

	_hint_label = _make_label(
		"Collect the gems  |  Survive the waves  |  Tab to pause",
		15, Color(0.76, 0.9, 1.0, 0.85), HORIZONTAL_ALIGNMENT_CENTER)
	_hint_label.anchor_left = 0.0
	_hint_label.anchor_right = 1.0
	_hint_label.anchor_top = 1.0
	_hint_label.anchor_bottom = 1.0
	_hint_label.offset_left = 20.0
	_hint_label.offset_top = -92.0
	_hint_label.offset_right = -20.0
	_hint_label.offset_bottom = -60.0
	_root.add_child(_hint_label)


func _build_banner_and_toast() -> void:
	banner_label = _make_label("WAVE 1", 66, INK, HORIZONTAL_ALIGNMENT_CENTER)
	banner_label.anchor_left = 0.5
	banner_label.anchor_right = 0.5
	banner_label.anchor_top = 0.5
	banner_label.anchor_bottom = 0.5
	banner_label.offset_left = -520.0
	banner_label.offset_top = -150.0
	banner_label.offset_right = 520.0
	banner_label.offset_bottom = -40.0
	_block_shadow(banner_label, SHADOW_BLUE, 9)
	banner_label.modulate.a = 0.0
	_root.add_child(banner_label)

	toast_label = _make_label("", 20, PINK_LIGHT, HORIZONTAL_ALIGNMENT_CENTER)
	toast_label.anchor_left = 0.5
	toast_label.anchor_right = 0.5
	toast_label.anchor_top = 1.0
	toast_label.anchor_bottom = 1.0
	toast_label.offset_left = -500.0
	toast_label.offset_top = -136.0
	toast_label.offset_right = 500.0
	toast_label.offset_bottom = -100.0
	_block_shadow(toast_label, SHADOW_PINK, 3)
	toast_label.modulate.a = 0.0
	_root.add_child(toast_label)


func _build_pause_panel() -> void:
	pause_panel = Control.new()
	pause_panel.name = "PausePanel"
	pause_panel.anchor_right = 1.0
	pause_panel.anchor_bottom = 1.0
	pause_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pause_panel.visible = false
	_root.add_child(pause_panel)

	var dim := ColorRect.new()
	dim.color = Color(0.015, 0.055, 0.1, 0.6)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pause_panel.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_pause_box = PanelContainer.new()
	_pause_box.anchor_left = 0.5
	_pause_box.anchor_right = 0.5
	_pause_box.anchor_top = 0.5
	_pause_box.anchor_bottom = 0.5
	_pause_box.offset_left = -290.0
	_pause_box.offset_top = -150.0
	_pause_box.offset_right = 290.0
	_pause_box.offset_bottom = 150.0
	_pause_box.pivot_offset = Vector2(290.0, 150.0)
	_pause_box.add_theme_stylebox_override("panel",
		_panel_style(PANEL_BG_SOFT, PANEL_BORDER, 2, 26, PANEL_GLOW, 26))
	pause_panel.add_child(_pause_box)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 40)
	margin.add_theme_constant_override("margin_right", 40)
	margin.add_theme_constant_override("margin_top", 30)
	margin.add_theme_constant_override("margin_bottom", 30)
	_pause_box.add_child(margin)

	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 12)
	margin.add_child(box)

	var title := _make_label("PAUSED", 54, INK, HORIZONTAL_ALIGNMENT_CENTER)
	_block_shadow(title, SHADOW_BLUE, 7)
	box.add_child(title)

	var divider := ColorRect.new()
	divider.color = Color(0.66, 0.86, 1.0, 0.3)
	divider.custom_minimum_size = Vector2(0.0, 2.0)
	box.add_child(divider)

	var hint := _make_label("Press Tab to resume", 19, BABY_LIGHT,
		HORIZONTAL_ALIGNMENT_CENTER)
	box.add_child(hint)

	var soft := _make_label("The horde will wait. Probably.", 14, INK_SOFT,
		HORIZONTAL_ALIGNMENT_CENTER)
	box.add_child(soft)


func _build_game_over_panel() -> void:
	game_over_panel = Control.new()
	game_over_panel.name = "GameOverPanel"
	game_over_panel.anchor_right = 1.0
	game_over_panel.anchor_bottom = 1.0
	game_over_panel.visible = false
	_root.add_child(game_over_panel)

	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.07, 0.74)
	game_over_panel.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_game_box = PanelContainer.new()
	_game_box.anchor_left = 0.5
	_game_box.anchor_right = 0.5
	_game_box.anchor_top = 0.5
	_game_box.anchor_bottom = 0.5
	_game_box.offset_left = -330.0
	_game_box.offset_top = -270.0
	_game_box.offset_right = 330.0
	_game_box.offset_bottom = 270.0
	_game_box.pivot_offset = Vector2(330.0, 270.0)
	_game_box.add_theme_stylebox_override("panel",
		_panel_style(PANEL_BG_SOFT, Color(1.0, 0.62, 0.78, 0.6), 2, 28,
			Color(1.0, 0.6, 0.78, 0.2), 30))
	game_over_panel.add_child(_game_box)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 46)
	margin.add_theme_constant_override("margin_right", 46)
	margin.add_theme_constant_override("margin_top", 34)
	margin.add_theme_constant_override("margin_bottom", 34)
	_game_box.add_child(margin)

	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 10)
	margin.add_child(box)

	var tag := _make_label("RUN COMPLETE", 13, INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER)
	tag.add_theme_constant_override("letter_spacing", 3)
	box.add_child(tag)

	var title := _make_label("GAME OVER", 56, MAGENTA, HORIZONTAL_ALIGNMENT_CENTER)
	_block_shadow(title, SHADOW_PINK, 7)
	box.add_child(title)

	var subtitle := _make_label("The horde got you. Ready for another run?",
		16, INK, HORIZONTAL_ALIGNMENT_CENTER)
	box.add_child(subtitle)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0.0, 12.0)
	box.add_child(spacer)

	var stats_grid := GridContainer.new()
	stats_grid.columns = 2
	stats_grid.add_theme_constant_override("h_separation", 44)
	stats_grid.add_theme_constant_override("v_separation", 8)
	stats_grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(stats_grid)

	var names := ["SURVIVED", "LEVEL REACHED", "ENEMIES KILLED"]
	game_over_time = _make_label("00:00", 20, PINK_LIGHT, HORIZONTAL_ALIGNMENT_RIGHT)
	game_over_level = _make_label("1", 20, PINK_LIGHT, HORIZONTAL_ALIGNMENT_RIGHT)
	game_over_kills = _make_label("0", 20, PINK_LIGHT, HORIZONTAL_ALIGNMENT_RIGHT)
	var values: Array[Label] = [game_over_time, game_over_level, game_over_kills]
	for i in 3:
		stats_grid.add_child(_make_label(names[i], 20, BABY_LIGHT))
		stats_grid.add_child(values[i])

	var spacer_b := Control.new()
	spacer_b.custom_minimum_size = Vector2(0.0, 16.0)
	box.add_child(spacer_b)

	restart_button = Button.new()
	restart_button.text = "TRY AGAIN"
	restart_button.custom_minimum_size = Vector2(280.0, 58.0)
	restart_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	restart_button.focus_mode = Control.FOCUS_ALL
	restart_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	restart_button.add_theme_font_size_override("font_size", 24)
	restart_button.add_theme_color_override("font_color", INK)
	restart_button.add_theme_color_override("font_hover_color", Color.WHITE)
	restart_button.add_theme_color_override("font_pressed_color", INK)
	restart_button.add_theme_color_override("font_focus_color", Color.WHITE)
	restart_button.add_theme_color_override("font_shadow_color", SHADOW_PINK)
	restart_button.add_theme_constant_override("shadow_offset_x", 3)
	restart_button.add_theme_constant_override("shadow_offset_y", 3)
	restart_button.add_theme_stylebox_override("normal",
		_panel_style(Color(1.0, 0.55, 0.72, 0.32), Color(1.0, 0.78, 0.88, 0.9), 2, 16,
			Color(1.0, 0.45, 0.68, 0.25), 14))
	restart_button.add_theme_stylebox_override("hover",
		_panel_style(Color(1.0, 0.63, 0.79, 0.5), Color(1.0, 0.9, 0.95, 1.0), 2, 16,
			Color(1.0, 0.55, 0.75, 0.4), 20))
	restart_button.add_theme_stylebox_override("pressed",
		_panel_style(Color(0.9, 0.42, 0.6, 0.6), Color.WHITE, 2, 16))
	restart_button.add_theme_stylebox_override("focus",
		_panel_style(Color(1.0, 0.63, 0.79, 0.5), Color(1.0, 0.9, 0.95, 1.0), 3, 16,
			Color(1.0, 0.55, 0.75, 0.4), 20))
	restart_button.pressed.connect(_on_restart_pressed)
	box.add_child(restart_button)

	var restart_hint := _make_label("Click the button or press R to restart",
		13, INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER)
	box.add_child(restart_hint)


func _build_intro() -> void:
	_intro_layer = Control.new()
	_intro_layer.name = "IntroPanel"
	_intro_layer.anchor_right = 1.0
	_intro_layer.anchor_bottom = 1.0
	_intro_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(_intro_layer)

	var dim := ColorRect.new()
	dim.color = Color(0.015, 0.045, 0.085, 0.68)
	_intro_layer.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_intro_box = PanelContainer.new()
	_intro_box.anchor_left = 0.5
	_intro_box.anchor_right = 0.5
	_intro_box.anchor_top = 0.5
	_intro_box.anchor_bottom = 0.5
	_intro_box.offset_left = -410.0
	_intro_box.offset_top = -260.0
	_intro_box.offset_right = 410.0
	_intro_box.offset_bottom = 340.0
	_intro_box.add_theme_stylebox_override("panel",
		_panel_style(PANEL_BG_SOFT, PANEL_BORDER, 2, 28, PANEL_GLOW, 32))
	_intro_layer.add_child(_intro_box)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 52)
	margin.add_theme_constant_override("margin_right", 52)
	margin.add_theme_constant_override("margin_top", 30)
	margin.add_theme_constant_override("margin_bottom", 26)
	_intro_box.add_child(margin)

	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 9)
	margin.add_child(box)

	var kicker := _make_label("A COZY SURVIVAL GUIDE", 12, BABY,
		HORIZONTAL_ALIGNMENT_CENTER)
	kicker.add_theme_constant_override("letter_spacing", 3)
	box.add_child(kicker)

	var title := _make_label("STARLIGHT SURVIVOR", 42, MAGENTA,
		HORIZONTAL_ALIGNMENT_CENTER)
	_block_shadow(title, SHADOW_PINK, 7)
	box.add_child(title)

	var subtitle := _make_label("The horde is coming. Stay sparkly.",
		16, INK, HORIZONTAL_ALIGNMENT_CENTER)
	box.add_child(subtitle)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0.0, 10.0)
	box.add_child(spacer)

	var guide := VBoxContainer.new()
	guide.add_theme_constant_override("separation", 9)
	box.add_child(guide)

	_add_guide_row(guide, "MOVE", "WASD or Arrow Keys")
	_add_guide_row(guide, "FIRE", "Automatic - targets the nearest enemy")
	_add_guide_row(guide, "GROW", "Collect gems, then pick a blessing")
	_add_guide_row(guide, "SURVIVE", "Waves grow tougher every 30 seconds")
	_add_guide_row(guide, "PAUSE", "Press Tab at any time")

	var spacer_b := Control.new()
	spacer_b.custom_minimum_size = Vector2(0.0, 14.0)
	box.add_child(spacer_b)

	_intro_button = Button.new()
	_intro_button.text = "START GAME"
	_intro_button.custom_minimum_size = Vector2(320.0, 58.0)
	_intro_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_intro_button.focus_mode = Control.FOCUS_ALL
	_intro_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_intro_button.add_theme_font_size_override("font_size", 24)
	_intro_button.add_theme_color_override("font_color", PINK_LIGHT)
	_intro_button.add_theme_color_override("font_hover_color", Color.WHITE)
	_intro_button.add_theme_color_override("font_pressed_color", PINK_LIGHT)
	_intro_button.add_theme_color_override("font_focus_color", Color.WHITE)
	_intro_button.add_theme_color_override("font_shadow_color", SHADOW_PINK)
	_intro_button.add_theme_constant_override("shadow_offset_x", 3)
	_intro_button.add_theme_constant_override("shadow_offset_y", 3)
	_intro_button.add_theme_stylebox_override("normal",
		_panel_style(Color(0.48, 0.78, 1.0, 0.4), Color(0.82, 0.94, 1.0, 0.95), 2, 16,
			Color(0.45, 0.8, 1.0, 0.3), 16))
	_intro_button.add_theme_stylebox_override("hover",
		_panel_style(Color(0.6, 0.86, 1.0, 0.55), Color.WHITE, 2, 16,
			Color(0.55, 0.86, 1.0, 0.45), 22))
	_intro_button.add_theme_stylebox_override("pressed",
		_panel_style(Color(0.38, 0.65, 0.9, 0.7), Color.WHITE, 2, 16))
	_intro_button.add_theme_stylebox_override("focus",
		_panel_style(Color(0.6, 0.86, 1.0, 0.55), Color(1.0, 0.9, 0.96, 1.0), 3, 16,
			Color(0.55, 0.86, 1.0, 0.45), 22))
	_intro_button.pressed.connect(_on_intro_pressed)
	box.add_child(_intro_button)

	var start_hint := _make_label("Click the button or press any key to start",
		13, INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER)
	box.add_child(start_hint)


func _add_guide_row(parent: VBoxContainer, tag_text: String, description: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	parent.add_child(row)

	var tag_panel := PanelContainer.new()
	tag_panel.custom_minimum_size = Vector2(110.0, 30.0)
	tag_panel.add_theme_stylebox_override("panel",
		_panel_style(Color(0.55, 0.82, 1.0, 0.12), Color(0.66, 0.88, 1.0, 0.38), 1, 9))
	row.add_child(tag_panel)

	var tag := _make_label(tag_text, 12, BABY_LIGHT, HORIZONTAL_ALIGNMENT_CENTER)
	tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tag_panel.add_child(tag)

	var description_label := _make_label(description, 16, INK, HORIZONTAL_ALIGNMENT_LEFT)
	description_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	description_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(description_label)


# ---------------------------------------------------------------------------
# Helpers.
# ---------------------------------------------------------------------------

func _make_label(text: String, font_size: int, color: Color,
		alignment: int = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = alignment
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", SHADOW)
	label.add_theme_constant_override("shadow_offset_x", 0)
	label.add_theme_constant_override("shadow_offset_y",
		maxi(1, roundi(float(font_size) / 12.0)))
	label.add_theme_constant_override("shadow_outline_size", 0)
	return label


## Gives a display label the chunky offset "extrusion" shadow.
func _block_shadow(label: Label, color: Color, offset: int) -> void:
	label.add_theme_color_override("font_shadow_color", color)
	label.add_theme_constant_override("shadow_offset_x", offset)
	label.add_theme_constant_override("shadow_offset_y", offset)
	label.add_theme_constant_override("shadow_outline_size", 0)


func _panel_style(background: Color, border: Color, border_width: int = 1,
		radius: int = 12, _shadow: Color = Color(0.0, 0.0, 0.0, 0.0),
		_shadow_size: int = 0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(radius)
	return style


func _refresh_level_text() -> void:
	if level_label != null:
		level_label.text = "LV %d" % _level
	if _xp_label != null:
		_xp_label.text = "%d / %d XP" % [_xp, _xp_next]


func _on_intro_pressed() -> void:
	hide_intro()
	intro_dismissed.emit()


func _on_intro_hidden() -> void:
	_intro_layer.visible = false
	_intro_layer.modulate.a = 1.0
	_intro_hiding = false


func _on_restart_pressed() -> void:
	restart_requested.emit()


func _unhandled_input(event: InputEvent) -> void:
	if game_over_panel == null or not game_over_panel.visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var key := event as InputEventKey
		if key.keycode in [KEY_R, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			get_viewport().set_input_as_handled()
			restart_requested.emit()
