extends Control
const UiKit = preload("res://src/ui/ui_kit.gd")
const Widgets = preload("res://src/ui/widgets.gd")
const Icon = preload("res://src/ui/icon.gd")
const Powers = preload("res://src/data/powers.gd")
var origin := Vector2.ZERO
var knob := Vector2.ZERO
var active := false
var radius := 70.0
var rest := Vector2.ZERO

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	var c := origin if active else rest
	var k := knob if active else rest
	draw_circle(c, radius, Color(0.05, 0.08, 0.17, 0.35 if active else 0.18))
	draw_arc(c, radius, 0, TAU, 48, Color(1, 1, 1, 0.5 if active else 0.25), 3.0, true)
	draw_circle(k, radius * 0.42, Color(1, 1, 1, 0.75 if active else 0.3))


