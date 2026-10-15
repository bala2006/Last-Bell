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
	var ink := Color(UiKit.INK, 0.92 * alpha)
	var lift := 1.0 if down else 3.0
	var face := c + Vector2(0, 5.0 - lift)
	draw_circle(c + Vector2(0, 5), r, ink)
	draw_circle(face, r - 3.0, Color(tint.darkened(0.25) if down else tint, 0.9 * alpha))
	draw_arc(face, r - 1.5, 0, TAU, 40, ink, 2.0, true)
	draw_arc(face + Vector2(0, -r * 0.12), r * 0.7, PI * 1.15, PI * 1.85, 16, Color(1, 1, 1, 0.35 * alpha), 3.0, true)
	c = face
	var s := r * 0.85
	var named := action in ["hit", "jump"]
	var icon_center := c - Vector2(0, r * 0.12 if named else 0.0)
	draw_texture_rect(_texture, Rect2(icon_center - Vector2(s, s) * 0.5, Vector2(s, s)), false, Color(1, 1, 1, alpha))
	if named:
		var text := "TAG / PUSH" if action == "hit" else "JUMP"
		draw_string(UiKit.font(600), c + Vector2(-r, r * 0.56), text, HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, 14, Color(UiKit.INK, alpha))


