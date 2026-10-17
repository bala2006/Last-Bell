extends Control
## 2D preview of a catalog item: a rendered portrait of the character, with the trail
## drawn across it for trail items, or a bobbing box icon.

const Catalog = preload("res://src/data/catalog.gd")
const Icon = preload("res://src/ui/icon.gd")

var item_id = "":
	set(value):
		item_id = value
		queue_redraw()
var box_id = ""
var base_look: Dictionary = {}
var _clock = 0.0
var _portraits: Dictionary = {}


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(120, 120)


func _process(delta: float) -> void:
	_clock += delta
	if is_visible_in_tree() and (box_id != "" or Catalog.item(item_id).get("slot", "") == "trail"):
		queue_redraw()


func _portrait(avatar: String) -> Texture2D:
	if not _portraits.has(avatar):
		var path = "res://assets/game/humans/%s/portrait.png" % avatar
		_portraits[avatar] = load(path) if ResourceLoader.exists(path) else null
	return _portraits[avatar]


func _draw() -> void:
	var s = minf(size.x, size.y)
	var o = (size - Vector2(s, s)) * 0.5
	if box_id != "":
		var color = Color(Catalog.BOXES[box_id]["color"])
		var tex = Icon.texture("box", 128, color)
		var bob = sin(_clock * 3.0) * s * 0.02
		draw_texture_rect(tex, Rect2(o + Vector2(s * 0.1, s * 0.1 + bob), Vector2(s * 0.8, s * 0.8)), false)
		return
	var entry = Catalog.item(item_id)
	if entry.is_empty():
		return
	var look = base_look if not base_look.is_empty() else Catalog.look_for(Catalog.DEFAULT_EQUIPPED)
	var avatar: String = entry["avatar"] if entry["slot"] == "outfit" else str(look.get("avatar", ""))
	var portrait = _portrait(avatar)
	if portrait != null:
		draw_texture_rect(portrait, Rect2(o, Vector2(s, s)), false)
	if entry["slot"] == "trail" and entry["kind"] != "":
		_draw_trail(o, s, entry["colors"])


func _draw_trail(o: Vector2, s: float, colors: Array) -> void:
	for i in 14:
		var t = fmod(_clock * 0.6 + i / 14.0, 1.0)
		var p = o + Vector2(0.15 + t * 0.7, 0.9 - sin(t * PI) * 0.12 + (i % 3) * 0.02) * s
		var c = Color(colors[i % colors.size()])
		draw_circle(p, s * (0.025 + 0.02 * (1.0 - t)), Color(c, 1.0 - t * 0.6))
