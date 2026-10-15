extends Control
## 2D preview of a catalog item: a front-view blocky kid wearing the item, or a box.

const Catalog = preload("res://src/data/catalog.gd")
const Icon = preload("res://src/ui/icon.gd")

var item_id = "":
	set(value):
		item_id = value
		queue_redraw()
var box_id = ""
var base_look: Dictionary = {}
var _clock = 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(120, 120)


func _process(delta: float) -> void:
	_clock += delta
	if is_visible_in_tree():
		queue_redraw()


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
	var look = base_look.duplicate() if not base_look.is_empty() else Catalog.look_for(Catalog.DEFAULT_EQUIPPED)
	var slot: String = entry["slot"]
	match slot:
		"outfit":
			for key in ["shirt", "pants", "accent", "emblem"]:
				look[key] = entry[key]
		"hat":
			look["hat"] = entry["kind"]
			look["hat_color"] = entry["color"]
		"pack":
			look["pack"] = entry["kind"]
			look["pack_color"] = entry["color"]
		"trail":
			look["trail"] = entry["kind"]
			look["trail_colors"] = entry["colors"]
	if slot == "trail" and entry["kind"] != "":
		_draw_trail(o, s, entry["colors"])
	_draw_kid(o, s, look, slot)


func _r(o: Vector2, s: float, x: float, y: float, w: float, h: float, color: Color) -> void:
	draw_rect(Rect2(o + Vector2(x, y) * s, Vector2(w, h) * s), color)


func _draw_kid(o: Vector2, s: float, look: Dictionary, focus: String) -> void:
	var shirt = Color(look["shirt"])
	var pants = Color(look["pants"])
	var skin = Color(look["skin"])
	var hair = Color(look["hair"])
	var pack: String = look.get("pack", "")
	var pack_color = Color(look.get("pack_color", "#ffffff"))
	var bob = sin(_clock * 2.4) * 0.006
	o += Vector2(0, bob * s)
	if pack == "wings":
		for side in [-1.0, 1.0]:
			var flap = sin(_clock * 4.0) * 0.02
			var pts = PackedVector2Array()
			var base = Vector2(0.5 + side * 0.1, 0.42)
			for p in [Vector2(0, 0), Vector2(side * 0.3, -0.12 - flap), Vector2(side * 0.34, 0.06), Vector2(side * 0.12, 0.14)]:
				pts.append(o + (base + p) * s)
			draw_colored_polygon(pts, pack_color)
	elif pack != "":
		_r(o, s, 0.31, 0.36, 0.38, 0.3, pack_color.darkened(0.15))
	_r(o, s, 0.36, 0.66, 0.13, 0.22, pants)
	_r(o, s, 0.51, 0.66, 0.13, 0.22, pants)
	_r(o, s, 0.35, 0.86, 0.15, 0.05, Color("#2b2b30"))
	_r(o, s, 0.5, 0.86, 0.15, 0.05, Color("#2b2b30"))
	_r(o, s, 0.34, 0.4, 0.32, 0.28, shirt)
	_r(o, s, 0.24, 0.4, 0.1, 0.1, shirt.darkened(0.1))
	_r(o, s, 0.66, 0.4, 0.1, 0.1, shirt.darkened(0.1))
	_r(o, s, 0.24, 0.5, 0.1, 0.16, skin)
	_r(o, s, 0.66, 0.5, 0.1, 0.16, skin)
	var accent: String = look.get("accent", "")
	if accent != "":
		_r(o, s, 0.34, 0.4, 0.32, 0.035, Color(accent))
		_r(o, s, 0.24, 0.485, 0.1, 0.02, Color(accent))
		_r(o, s, 0.66, 0.485, 0.1, 0.02, Color(accent))
	var emblem: String = look.get("emblem", "")
	if emblem != "":
		var kind = "crown" if emblem == "crown" else ("bolt" if emblem == "bolt" else ("heart" if emblem == "heart" else ("bell" if emblem == "bell" else "star")))
		draw_texture_rect(Icon.texture(kind, 48, Color(accent) if accent != "" else Color("#ffc93c")), Rect2(o + Vector2(0.43, 0.47) * s, Vector2(0.14, 0.14) * s), false)
	if pack == "bag":
		_r(o, s, 0.33, 0.4, 0.04, 0.26, pack_color.darkened(0.3))
		_r(o, s, 0.63, 0.4, 0.04, 0.26, pack_color.darkened(0.3))
	_r(o, s, 0.34, 0.12, 0.32, 0.29, skin)
	var hat: String = look.get("hat", "")
	if hat in ["", "headphones", "halo", "cat", "bunny"]:
		_r(o, s, 0.33, 0.1, 0.34, 0.07, hair)
	_r(o, s, 0.33, 0.1, 0.035, 0.13, hair)
	_r(o, s, 0.635, 0.1, 0.035, 0.13, hair)
	var ink = Color("#1d1d24")
	_r(o, s, 0.405, 0.2, 0.045, 0.07, ink)
	_r(o, s, 0.55, 0.2, 0.045, 0.07, ink)
	_r(o, s, 0.44, 0.32, 0.12, 0.025, ink)
	_r(o, s, 0.38, 0.28, 0.05, 0.025, Color("#f29a9a"))
	_r(o, s, 0.57, 0.28, 0.05, 0.025, Color("#f29a9a"))
	_draw_hat(o, s, hat, Color(look.get("hat_color", "#ffffff")))


func _draw_hat(o: Vector2, s: float, kind: String, color: Color) -> void:
	match kind:
		"cap", "crown_cap":
			_r(o, s, 0.33, 0.06, 0.34, 0.09, color)
			_r(o, s, 0.3, 0.13, 0.42, 0.03, color.darkened(0.25))
			if kind == "crown_cap":
				_r(o, s, 0.43, 0.075, 0.14, 0.05, Color.WHITE)
				draw_texture_rect(Icon.texture("crown", 32, Color("#e04848")), Rect2(o + Vector2(0.445, 0.07) * s, Vector2(0.11, 0.06) * s), false)
		"beanie":
			_r(o, s, 0.32, 0.04, 0.36, 0.11, color)
			_r(o, s, 0.31, 0.12, 0.38, 0.04, color.darkened(0.25))
			draw_circle(o + Vector2(0.5, 0.03) * s, s * 0.035, Color.WHITE)
		"headphones":
			draw_arc(o + Vector2(0.5, 0.2) * s, s * 0.2, PI, TAU, 24, Color("#2b2b30"), s * 0.025, true)
			_r(o, s, 0.27, 0.19, 0.07, 0.11, color)
			_r(o, s, 0.66, 0.19, 0.07, 0.11, color)
		"propeller":
			_r(o, s, 0.33, 0.06, 0.34, 0.08, Color("#ffc93c"))
			_r(o, s, 0.495, 0.0, 0.01, 0.06, Color("#d9d9e6"))
			var spin = sin(_clock * 12.0)
			_r(o, s, 0.5 - 0.16 * absf(spin), -0.005, 0.32 * absf(spin), 0.02, color)
		"bunny":
			for x in [0.37, 0.56]:
				_r(o, s, x, -0.12, 0.07, 0.24, color)
				_r(o, s, x + 0.02, -0.09, 0.03, 0.17, Color("#ffb3c9"))
		"cat":
			for x in [0.34, 0.6]:
				draw_colored_polygon(PackedVector2Array([o + Vector2(x, 0.12) * s, o + Vector2(x + 0.06, 0.02) * s, o + Vector2(x + 0.06, 0.12) * s]), color)
		"wizard":
			draw_colored_polygon(PackedVector2Array([o + Vector2(0.28, 0.13) * s, o + Vector2(0.72, 0.13) * s, o + Vector2(0.55, -0.12) * s]), color)
			_r(o, s, 0.26, 0.11, 0.48, 0.04, color.darkened(0.2))
			draw_texture_rect(Icon.texture("star", 32, Color("#ffe066")), Rect2(o + Vector2(0.45, 0.0) * s, Vector2(0.08, 0.08) * s), false)
		"cone":
			draw_colored_polygon(PackedVector2Array([o + Vector2(0.32, 0.13) * s, o + Vector2(0.68, 0.13) * s, o + Vector2(0.5, -0.14) * s]), color)
			_r(o, s, 0.4, 0.02, 0.2, 0.03, Color.WHITE)
			_r(o, s, 0.3, 0.12, 0.4, 0.03, color.darkened(0.15))
		"crown":
			draw_texture_rect(Icon.texture("crown", 64, color), Rect2(o + Vector2(0.34, -0.03) * s, Vector2(0.32, 0.17) * s), false)
		"halo":
			draw_arc(o + Vector2(0.5, 0.03) * s, s * 0.14, 0, TAU, 32, Color(color, 0.95), s * 0.025, true)


func _draw_trail(o: Vector2, s: float, colors: Array) -> void:
	for i in 14:
		var t = fmod(_clock * 0.6 + i / 14.0, 1.0)
		var p = o + Vector2(0.15 + t * 0.7, 0.9 - sin(t * PI) * 0.12 + (i % 3) * 0.02) * s
		var c = Color(colors[i % colors.size()])
		draw_circle(p, s * (0.025 + 0.02 * (1.0 - t)), Color(c, 1.0 - t * 0.6))
