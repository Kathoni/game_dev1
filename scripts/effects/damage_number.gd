class_name DamageNumber
extends Node2D
## Short-lived floating combat number.

var _amount := 0.0
var _tint := Color.WHITE
var _ready_done := false

@onready var _label: Label = $Label


func setup(amount: float, tint: Color = Color.WHITE) -> void:
	_amount = amount
	_tint = tint
	if _ready_done:
		_apply_visuals()


func _ready() -> void:
	_ready_done = true
	z_index = 30
	_apply_visuals()
	_animate()


func _apply_visuals() -> void:
	if _amount >= 10.0:
		_label.text = str(roundi(_amount))
	else:
		_label.text = "%.1f" % _amount
	_label.modulate = _tint


func _animate() -> void:
	position += Vector2(randf_range(-10.0, 10.0), randf_range(-4.0, 4.0))
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "position", position + Vector2(0.0, -46.0), 0.7) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(_label, "modulate:a", 0.0, 0.7).set_delay(0.25)
	tween.chain().tween_callback(queue_free)
