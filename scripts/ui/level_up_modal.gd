class_name LevelUpModal
extends CanvasLayer
## Animated, baby-blue level-up draft. Cards pop in and lift on hover.

signal upgrade_chosen(upgrade_id: String)

const UpgradeIconScript = preload("res://scripts/ui/upgrade_icon.gd")
const SparkleFieldScript = preload("res://scripts/ui/sparkle_field.gd")

const INK := Color("#eef9ff")
const INK_SOFT := Color("#a9cbe6")
const BABY := Color("#a9dcff")
const BABY_LIGHT := Color("#dff4ff")
const PINK_LIGHT := Color("#ffd6e8")
const MAGENTA := Color("#ff6fb2")
const PANEL_BG := Color(0.035, 0.086, 0.15, 0.985)
const PANEL_BORDER := Color(0.66, 0.86, 1.0, 0.6)
const SHADOW := Color(0.008, 0.03, 0.06, 0.8)
const SHADOW_BLUE := Color(0.01, 0.07, 0.13, 0.95)
const SHADOW_PINK := Color(0.24, 0.05, 0.15, 0.95)

var level_label: Label
var cards_container: HBoxContainer

var _root: Control
var _panel: PanelContainer
var _choices: Array[UpgradeData] = []
var _accepting := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	visible = false


func open(new_level: int, queued_levels: int = 1) -> void:
	visible = true
	_accepting = true

	if queued_levels > 1:
		level_label.text = "LEVEL %d  -  %d blessings queued" % [new_level, queued_levels]
	else:
		level_label.text = "LEVEL %d  -  choose one blessing" % new_level

	_choices = _pick_three()
	_populate_cards()

	_root.modulate.a = 0.0
	_panel.scale = Vector2(0.93, 0.93)
	var tween := create_tween()
	tween.tween_property(_root, "modulate:a", 1.0, 0.2)
	tween.parallel().tween_property(_panel, "scale", Vector2.ONE, 0.42) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func close() -> void:
	visible = false
	_accepting = false
	_choices.clear()
	_clear_cards()


func _pick_three() -> Array[UpgradeData]:
	var pool := UpgradeData.get_pool()
	pool.shuffle()
	var picks: Array[UpgradeData] = []
	for i in mini(3, pool.size()):
		picks.append(pool[i])
	return picks


func _populate_cards() -> void:
	_clear_cards()

	for i in _choices.size():
		var upgrade := _choices[i]
		var card := _make_card(upgrade, i)
		cards_container.add_child(card)

		card.modulate.a = 0.0
		card.scale = Vector2(0.82, 0.82)
		var tween := create_tween()
		tween.tween_property(card, "modulate:a", 1.0, 0.24) \
			.set_delay(0.04 + 0.07 * float(i))
		tween.parallel().tween_property(card, "scale", Vector2.ONE, 0.4) \
			.set_delay(0.04 + 0.07 * float(i)) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	if cards_container.get_child_count() > 0:
		var first := cards_container.get_child(0) as Button
		first.grab_focus()


func _clear_cards() -> void:
	for child in cards_container.get_children():
		cards_container.remove_child(child)
		child.queue_free()


func _make_card(upgrade: UpgradeData, index: int) -> Button:
	var accent := upgrade.accent
	var card := Button.new()
	card.text = ""
	card.custom_minimum_size = Vector2(316.0, 352.0)
	card.focus_mode = Control.FOCUS_ALL
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	card.pivot_offset = Vector2(150.0, 176.0)

	card.add_theme_stylebox_override("normal",
		_card_style(Color(0.055, 0.115, 0.19, 0.97), accent.darkened(0.15), 2,
			Color(accent.r, accent.g, accent.b, 0.18), 12))
	card.add_theme_stylebox_override("hover",
		_card_style(Color(0.09, 0.17, 0.265, 0.99), accent.lightened(0.25), 3,
			Color(accent.r, accent.g, accent.b, 0.32), 22))
	card.add_theme_stylebox_override("pressed",
		_card_style(Color(0.04, 0.09, 0.155, 1.0), accent.lightened(0.45), 3,
			Color(accent.r, accent.g, accent.b, 0.2), 10))
	card.add_theme_stylebox_override("focus",
		_card_style(Color(0.08, 0.16, 0.25, 0.99), accent.lightened(0.4), 3,
			Color(accent.r, accent.g, accent.b, 0.3), 20))

	var strip := ColorRect.new()
	strip.color = accent
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(strip)
	strip.set_anchors_preset(Control.PRESET_TOP_WIDE)
	strip.offset_bottom = 6.0

	var content := VBoxContainer.new()
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_theme_constant_override("separation", 8)
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(content)
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	content.offset_left = 22.0
	content.offset_top = 24.0
	content.offset_right = -22.0
	content.offset_bottom = -18.0

	var icon = UpgradeIconScript.new()
	icon.custom_minimum_size = Vector2(78.0, 78.0)
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	icon.setup(upgrade.id, accent)
	content.add_child(icon)

	var title := _label(upgrade.title, 22, INK, HORIZONTAL_ALIGNMENT_CENTER)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(title)

	var divider := ColorRect.new()
	divider.color = Color(accent.r, accent.g, accent.b, 0.4)
	divider.custom_minimum_size = Vector2(0.0, 2.0)
	divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(divider)

	var description := _label(upgrade.description, 15, INK_SOFT,
		HORIZONTAL_ALIGNMENT_CENTER)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.custom_minimum_size = Vector2(272.0, 0.0)
	content.add_child(description)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0.0, 6.0)
	content.add_child(spacer)

	var key_label := _label("[ %d ]" % (index + 1), 14,
		accent.lightened(0.4), HORIZONTAL_ALIGNMENT_CENTER)
	content.add_child(key_label)

	card.pressed.connect(_on_card_pressed.bind(upgrade.id))
	card.mouse_entered.connect(_animate_card.bind(card, true))
	card.mouse_exited.connect(_animate_card.bind(card, false))
	card.focus_entered.connect(_animate_card.bind(card, true))
	card.focus_exited.connect(_animate_card.bind(card, false))
	return card


func _animate_card(card: Button, hovered: bool) -> void:
	if not is_instance_valid(card):
		return
	var target := Vector2(1.045, 1.045) if hovered else Vector2.ONE
	var tween := create_tween()
	tween.tween_property(card, "scale", target, 0.14) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _on_card_pressed(upgrade_id: String) -> void:
	_choose(upgrade_id)


func _choose(upgrade_id: String) -> void:
	if not _accepting:
		return
	_accepting = false
	for child in cards_container.get_children():
		child.set("disabled", true)
	upgrade_chosen.emit(upgrade_id)


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not _accepting:
		return
	if not (event is InputEventKey):
		return

	var key := event as InputEventKey
	if not key.pressed or key.echo:
		return

	var code := key.keycode
	if code == 0:
		code = key.physical_keycode

	var index := -1
	match code:
		KEY_1, KEY_KP_1:
			index = 0
		KEY_2, KEY_KP_2:
			index = 1
		KEY_3, KEY_KP_3:
			index = 2

	if index < 0 or index >= _choices.size():
		return

	get_viewport().set_input_as_handled()
	_choose(_choices[index].id)


# ---------------------------------------------------------------------------
# UI construction.
# ---------------------------------------------------------------------------

func _build_ui() -> void:
	_root = Control.new()
	_root.name = "Root"
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var dim := ColorRect.new()
	dim.color = Color(0.012, 0.035, 0.07, 0.78)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var sparkles = SparkleFieldScript.new()
	_root.add_child(sparkles)

	_panel = PanelContainer.new()
	_panel.anchor_left = 0.5
	_panel.anchor_right = 0.5
	_panel.anchor_top = 0.5
	_panel.anchor_bottom = 0.5
	_panel.offset_left = -540.0
	_panel.offset_top = -300.0
	_panel.offset_right = 540.0
	_panel.offset_bottom = 300.0
	_panel.pivot_offset = Vector2(540.0, 300.0)
	_panel.add_theme_stylebox_override("panel",
		_panel_style(PANEL_BG, PANEL_BORDER, 2, 30, Color(0.5, 0.78, 1.0, 0.24), 34))
	_root.add_child(_panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 34)
	margin.add_theme_constant_override("margin_right", 34)
	margin.add_theme_constant_override("margin_top", 24)
	margin.add_theme_constant_override("margin_bottom", 20)
	_panel.add_child(margin)

	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 8)
	margin.add_child(box)

	var kicker := _label("A NEW BLESSING", 12, BABY, HORIZONTAL_ALIGNMENT_CENTER)
	kicker.add_theme_constant_override("letter_spacing", 4)
	box.add_child(kicker)

	var title := _label("LEVEL UP!", 54, MAGENTA, HORIZONTAL_ALIGNMENT_CENTER)
	_block_shadow(title, SHADOW_PINK, 6)
	box.add_child(title)

	level_label = _label("LEVEL 1  -  choose one blessing", 17, BABY_LIGHT,
		HORIZONTAL_ALIGNMENT_CENTER)
	box.add_child(level_label)

	var divider := ColorRect.new()
	divider.color = Color(0.66, 0.86, 1.0, 0.28)
	divider.custom_minimum_size = Vector2(0.0, 2.0)
	box.add_child(divider)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0.0, 6.0)
	box.add_child(spacer)

	cards_container = HBoxContainer.new()
	cards_container.custom_minimum_size = Vector2(0.0, 352.0)
	cards_container.alignment = BoxContainer.ALIGNMENT_CENTER
	cards_container.add_theme_constant_override("separation", 20)
	box.add_child(cards_container)

	var spacer_b := Control.new()
	spacer_b.custom_minimum_size = Vector2(0.0, 6.0)
	box.add_child(spacer_b)

	var hint := _label("Click a card or press 1 / 2 / 3", 14, INK_SOFT,
		HORIZONTAL_ALIGNMENT_CENTER)
	box.add_child(hint)


func _label(text: String, font_size: int, color: Color,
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


func _card_style(background: Color, border: Color, border_width: int,
		_shadow: Color, _shadow_size: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(18)
	style.content_margin_left = 0.0
	style.content_margin_right = 0.0
	style.content_margin_top = 0.0
	style.content_margin_bottom = 0.0
	return style


func _panel_style(background: Color, border: Color, border_width: int,
		radius: int, _shadow: Color, _shadow_size: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(radius)
	return style
