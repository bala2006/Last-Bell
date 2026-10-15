extends Control
const Icon = preload("res://src/ui/icon.gd")
const UiKit = preload("res://src/ui/ui_kit.gd")
var color := Color(1, 1, 1, 0.85)
var it_fraction := -1.0
var chevrons: Array = [] ## [{angle, color, strength}]

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	var c := size * 0.5
	draw_circle(c, 3.5, Color(0, 0, 0, 0.5))
	draw_circle(c, 2.5, color)
	if it_fraction >= 0.0:
		draw_arc(c, 26, 0, TAU, 40, Color(0, 0, 0, 0.35), 6.0, true)
		draw_arc(c, 26, -PI / 2.0, -PI / 2.0 + TAU * it_fraction, 40, UiKit.RED if it_fraction < 0.35 else UiKit.GOLD, 5.0, true)
	for chevron: Dictionary in chevrons:
		var a: float = chevron["angle"]
		var col: Color = chevron["color"]
		var dir := Vector2(sin(a), -cos(a))
		var side := Vector2(-dir.y, dir.x)
		var radius := 62.0
		for k in 2:
			var tip := c + dir * (radius + k * 12.0)
			var pts := PackedVector2Array([tip + dir * 10.0, tip - dir * 2.0 + side * 12.0, tip - dir * 6.0 + side * 12.0, tip + dir * 4.0, tip - dir * 6.0 - side * 12.0, tip - dir * 2.0 - side * 12.0])
			draw_colored_polygon(pts, Color(col, col.a * (1.0 - k * 0.4) * float(chevron.get("strength", 1.0))))


