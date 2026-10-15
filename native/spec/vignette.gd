extends Control
const Icon = preload("res://src/ui/icon.gd")
const UiKit = preload("res://src/ui/ui_kit.gd")
var it := 0.0
var red := 0.0
var amber := 0.0
var lava := 0.0
var ice := 0.0
var hurt := 0.0
var flash := 0.0
var flash_color := Color.WHITE
var _clock := 0.0
var _had_effect := false

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(delta: float) -> void:
	_clock += delta
	hurt = maxf(0.0, hurt - delta * 2.2)
	flash = maxf(0.0, flash - delta * 2.0)
	var effect := it + red + amber + lava + ice + hurt + flash > 0.0
	if visible and (effect or _had_effect):
		queue_redraw()
	_had_effect = effect

func _edges(color: Color, width: float) -> void:
	var w := size.x
	var h := size.y
	var clear := Color(color, 0.0)
	var quads := [
		[Vector2(0, 0), Vector2(w, 0), Vector2(w, width), Vector2(0, width), [color, color, clear, clear]],
		[Vector2(0, h - width), Vector2(w, h - width), Vector2(w, h), Vector2(0, h), [clear, clear, color, color]],
		[Vector2(0, 0), Vector2(width, 0), Vector2(width, h), Vector2(0, h), [color, clear, clear, color]],
		[Vector2(w - width, 0), Vector2(w, 0), Vector2(w, h), Vector2(w - width, h), [clear, color, color, clear]],
	]
	for q in quads:
		draw_polygon(PackedVector2Array([q[0], q[1], q[2], q[3]]), PackedColorArray(q[4]))

func _draw() -> void:
	if flash > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(flash_color, flash * 0.35))
	if it > 0.0:
		var pulse := 0.6 + 0.4 * sin(_clock * 6.0)
		_edges(Color(1.0, 0.18, 0.26, 0.42 * it * pulse), size.y * 0.22)
	if red > 0.0:
		_edges(Color(1.0, 0.1, 0.16, 0.55 * red), size.y * 0.16)
		draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 0.1, 0.15, 0.06 * red))
	if amber > 0.0:
		var blink := 1.0 if fmod(_clock, 0.4) < 0.24 else 0.35
		_edges(Color(1.0, 0.75, 0.15, 0.45 * amber * blink), size.y * 0.12)
	if lava > 0.0:
		var h := size.y * 0.32
		var hot := Color(1.0, 0.42, 0.08, 0.45 * lava * (0.8 + 0.2 * sin(_clock * 3.0)))
		draw_polygon(PackedVector2Array([Vector2(0, size.y - h), Vector2(size.x, size.y - h), Vector2(size.x, size.y), Vector2(0, size.y)]), PackedColorArray([Color(hot, 0.0), Color(hot, 0.0), hot, hot]))
	if ice > 0.0:
		_edges(Color(0.75, 0.93, 1.0, 0.3 * ice), size.y * 0.1)
	if hurt > 0.0:
		_edges(Color(1.0, 0.3, 0.6, 0.5 * hurt), size.y * 0.2)
