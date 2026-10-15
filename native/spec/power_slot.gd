extends Control
const Icon = preload("res://src/ui/icon.gd")
const UiKit = preload("res://src/ui/ui_kit.gd")
var power_id := "dash"
var key_text := "Q"
var fraction := 1.0
var active := 0.0
var tint := Color("#4ee6ff")
var pressed_flash := 0.0
var denied_flash := 0.0
var _ready_flash := 0.0
var _was_ready := true
var _icon: ImageTexture

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(76, 76)

func setup(id: String, key: String, color: Color) -> void:
	power_id = id
	key_text = key
	tint = color
	_icon = Icon.texture(id, 96, Color.WHITE)
	queue_redraw()

func set_state(ready_fraction: float, active_time: float) -> void:
	var changed := not is_equal_approx(fraction, ready_fraction) or not is_equal_approx(active, active_time)
	var is_ready := ready_fraction >= 0.999
	if is_ready and not _was_ready:
		_ready_flash = 1.0
	_was_ready = is_ready
	fraction = ready_fraction
	active = active_time
	if changed:
		queue_redraw()

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	var animating := _ready_flash > 0.0 or pressed_flash > 0.0 or denied_flash > 0.0
	_ready_flash = maxf(0.0, _ready_flash - delta * 2.5)
	pressed_flash = maxf(0.0, pressed_flash - delta * 4.0)
	denied_flash = maxf(0.0, denied_flash - delta * 3.0)
	if animating:
		queue_redraw()

func _draw() -> void:
	var r := minf(size.x, size.y) * 0.5
	var c := size * 0.5 + Vector2(sin(denied_flash * 40.0) * denied_flash * 4.0, 0)
	var scale := 1.0 - pressed_flash * 0.1 + _ready_flash * 0.08
	r *= scale
	draw_circle(c + Vector2(0, 3), r, Color(UiKit.INK, 0.9))
	var ready := fraction >= 0.999
	draw_circle(c, r, UiKit.INK)
	if ready:
		draw_circle(c, r * 0.9, Color(tint, 0.95))
	else:
		draw_circle(c, r * 0.9, Color(tint.darkened(0.55), 0.85))
		var pts := PackedVector2Array([c])
		var steps := 32
		for i in steps + 1:
			var a := -PI / 2.0 + TAU * fraction * i / steps
			pts.append(c + Vector2(cos(a), sin(a)) * r * 0.9)
		if fraction > 0.01 and pts.size() >= 3:
			draw_colored_polygon(pts, Color(tint, 0.45))
	if active > 0.0:
		draw_arc(c, r * 0.97, 0, TAU, 40, Color.WHITE, 4.0, true)
	draw_arc(c, r * 0.9, 0, TAU, 48, Color(UiKit.PAPER, 0.9 if ready else 0.25), 2.5, true)
	if _ready_flash > 0.0:
		draw_arc(c, r * (1.0 + (1.0 - _ready_flash) * 0.4), 0, TAU, 48, Color(tint, _ready_flash), 4.0, true)
	if _icon != null:
		var s := r * 0.87
		draw_texture_rect(_icon, Rect2(c - Vector2(0, r * 0.18) - Vector2(s, s) * 0.5, Vector2(s, s)), false, Color(1, 1, 1, 1.0 if ready else 0.55))
	var title := "BIG JUMP" if power_id == "pogo" else power_id.to_upper()
	draw_string(UiKit.font(600), c + Vector2(-r, r * 0.62), title, HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, 12, UiKit.INK if ready else UiKit.TEXT)
	if key_text != "":
		var font := UiKit.font(700)
		var kp := c + Vector2(0, r * 0.98)
		draw_circle(kp, 14, UiKit.INK)
		draw_circle(kp, 11, UiKit.GOLD if ready else UiKit.PANEL_LIGHT)
		draw_string(font, kp + Vector2(-13, 6), key_text, HORIZONTAL_ALIGNMENT_CENTER, 26, 16, UiKit.INK if ready else UiKit.TEXT)


