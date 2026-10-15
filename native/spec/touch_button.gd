extends Control
const UiKit = preload("res://src/ui/ui_kit.gd")
const Widgets = preload("res://src/ui/widgets.gd")
const Icon = preload("res://src/ui/icon.gd")
const Powers = preload("res://src/data/powers.gd")
var action := ""
var icon_kind := "jump"
var tint := Color.WHITE
var down := false
var dimmed := false
var _texture: ImageTexture

func setup(act: String, kind: String, color: Color) -> void:
	action = act
	icon_kind = kind
	tint = color
	_texture = Icon.texture(kind, 96, Color.WHITE)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	var r := size.x * 0.5
	var c := size * 0.5
	var alpha := 0.35 if dimmed else 1.0
	draw_circle(c + Vector2(0, 4), r, Color(0, 0, 0, 0.25 * alpha))
	draw_circle(c, r * (0.92 if down else 1.0), Color(tint.darkened(0.2) if down else tint, 0.78 * alpha))
	draw_arc(c, r * (0.92 if down else 1.0), 0, TAU, 40, Color(1, 1, 1, 0.8 * alpha), 3.0, true)
	var s := r * 1.0
	draw_texture_rect(_texture, Rect2(c - Vector2(s, s) * 0.5, Vector2(s, s)), false, Color(1, 1, 1, alpha))


