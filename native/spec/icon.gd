@tool
extends Control
## Vector icon set. Each icon is a list of primitive shapes in a 0..1 box, drawn live
## by _draw() or rasterised (with 4x supersampling) into cached textures for Buttons.

@export var kind = "star":
	set(value):
		kind = value
		queue_redraw()
@export var color = Color.WHITE:
	set(value):
		color = value
		queue_redraw()

static var _cache: Dictionary = {}


const INK := Color("#0b0718")


## Sticker style: a hard ink shadow, then an ink outline, then the artwork.
func _draw() -> void:
	var s = minf(size.x, size.y) * 0.86
	var o = (size - Vector2(s, s)) * 0.5
	var list = shapes(kind)
	var e = maxf(1.2, s * 0.055)
	var ink = Color(INK, color.a)
	var drop = Color(INK, 0.5 * color.a)
	for layer_index in 3:
		var grow = 0.0 if layer_index == 2 else e
		var shift = Vector2(0, s * 0.07) if layer_index == 0 else Vector2.ZERO
		for shape: Dictionary in list:
			var c = _shape_color(shape, color)
			if layer_index < 2:
				if c.a < 0.5:
					continue
				c = drop if layer_index == 0 else ink
			_draw_shape(shape, o + shift, s, c, grow)


func _draw_shape(shape: Dictionary, o: Vector2, s: float, c: Color, grow: float) -> void:
	match shape["t"]:
		"poly":
			var pts = PackedVector2Array()
			for p: Vector2 in shape["p"]:
				pts.append(o + p * s)
			if pts.size() >= 3:
				draw_colored_polygon(pts, c)
				if grow > 0.0:
					pts.append(pts[0])
					draw_polyline(pts, c, grow * 2.0, true)
		"circle":
			draw_circle(o + shape["c"] * s, shape["r"] * s + grow, c, true, -1.0, true)
		"ring":
			draw_arc(o + shape["c"] * s, (shape["r"] - shape["w"] * 0.5) * s, 0, TAU, 40, c, shape["w"] * s + grow * 2.0, true)
		"arc":
			draw_arc(o + shape["c"] * s, (shape["r"] - shape["w"] * 0.5) * s, shape["a0"], shape["a1"], 24, c, shape["w"] * s + grow * 2.0, true)
		"line":
			var w = shape["w"] * s + grow * 2.0
			draw_line(o + shape["a"] * s, o + shape["b"] * s, c, w, true)
			draw_circle(o + shape["a"] * s, w * 0.5, c, true, -1.0, true)
			draw_circle(o + shape["b"] * s, w * 0.5, c, true, -1.0, true)


## Every texture rasterised so far (saved by tools/arena_bake.gd).
static func cached_textures() -> Dictionary:
	return _cache


static func _shape_color(shape: Dictionary, base: Color) -> Color:
	if shape.has("col"):
		var fixed: Color = shape["col"]
		return Color(fixed, fixed.a * base.a)
	var shade: float = shape.get("shade", 1.0)
	return Color(base.r * shade, base.g * shade, base.b * shade, base.a * shape.get("alpha", 1.0))


## Cached ImageTexture for Button.icon and similar uses.
static func texture(kind_name: String, px := 64, tint := Color.WHITE) -> ImageTexture:
	var key = "ink_%s_%d_%s" % [kind_name, px, tint.to_html()]
	if _cache.has(key):
		return _cache[key]
	var baked = "res://assets/ui/icons/%s.res" % key
	if ResourceLoader.exists(baked):
		var saved = load(baked) as ImageTexture
		_cache[key] = saved
		return saved
	var image: Image = LastBellTextures.raster_icon(shapes(kind_name), px, tint)
	image = LastBellTextures.sticker(image, INK, maxi(2, px / 22), maxi(2, px / 18))
	var tex = ImageTexture.create_from_image(image)
	_cache[key] = tex
	return tex


static func _inside(shape: Dictionary, p: Vector2) -> bool:
	match shape["t"]:
		"circle":
			return p.distance_to(shape["c"]) <= shape["r"]
		"ring":
			var d = p.distance_to(shape["c"])
			return d <= shape["r"] and d >= shape["r"] - shape["w"]
		"arc":
			var d = p.distance_to(shape["c"])
			if d > shape["r"] or d < shape["r"] - shape["w"]:
				return false
			var a = fposmod((p - shape["c"]).angle() - shape["a0"], TAU)
			return a <= fposmod(shape["a1"] - shape["a0"], TAU) or is_equal_approx(shape["a1"] - shape["a0"], TAU)
		"line":
			var a: Vector2 = shape["a"]
			var b: Vector2 = shape["b"]
			var t = clampf((p - a).dot(b - a) / maxf((b - a).length_squared(), 0.00001), 0.0, 1.0)
			return p.distance_to(a.lerp(b, t)) <= shape["w"] * 0.5
		"poly":
			return Geometry2D.is_point_in_polygon(p, shape["p"])
	return false


# --------------------------------------------------------------- shapes ---

static func _poly(points: Array, extra := {}) -> Dictionary:
	var d = {"t": "poly", "p": PackedVector2Array(points)}
	d.merge(extra)
	return d


static func _rect(x: float, y: float, w: float, h: float, extra := {}) -> Dictionary:
	return _poly([Vector2(x, y), Vector2(x + w, y), Vector2(x + w, y + h), Vector2(x, y + h)], extra)


static func _circle(x: float, y: float, r: float, extra := {}) -> Dictionary:
	var d = {"t": "circle", "c": Vector2(x, y), "r": r}
	d.merge(extra)
	return d


static func _ring(x: float, y: float, r: float, w: float, extra := {}) -> Dictionary:
	var d = {"t": "ring", "c": Vector2(x, y), "r": r, "w": w}
	d.merge(extra)
	return d


static func _arc(x: float, y: float, r: float, w: float, a0: float, a1: float, extra := {}) -> Dictionary:
	var d = {"t": "arc", "c": Vector2(x, y), "r": r, "w": w, "a0": a0, "a1": a1}
	d.merge(extra)
	return d


static func _line(ax: float, ay: float, bx: float, by: float, w := 0.12, extra := {}) -> Dictionary:
	var d = {"t": "line", "a": Vector2(ax, ay), "b": Vector2(bx, by), "w": w}
	d.merge(extra)
	return d


static func _star_points(cx: float, cy: float, outer: float, inner: float, points := 5) -> Array:
	var pts = []
	for i in points * 2:
		var a = -PI / 2.0 + i * PI / points
		var r = outer if i % 2 == 0 else inner
		pts.append(Vector2(cx + cos(a) * r, cy + sin(a) * r))
	return pts


static func _heart_points(cx: float, cy: float, s: float) -> Array:
	var pts = []
	for i in 32:
		var t = TAU * i / 32.0
		var x = 16.0 * pow(sin(t), 3)
		var y = -(13.0 * cos(t) - 5.0 * cos(2 * t) - 2.0 * cos(3 * t) - cos(4 * t))
		pts.append(Vector2(cx + x * s, cy + y * s))
	return pts


static func shapes(name: String) -> Array:
	match name:
		"crown":
			return [_poly([Vector2(0.1, 0.76), Vector2(0.08, 0.3), Vector2(0.32, 0.5), Vector2(0.5, 0.18), Vector2(0.68, 0.5), Vector2(0.92, 0.3), Vector2(0.9, 0.76)]),
				_rect(0.1, 0.78, 0.8, 0.12, {"shade": 0.82}), _circle(0.08, 0.27, 0.06), _circle(0.5, 0.15, 0.065), _circle(0.92, 0.27, 0.06)]
		"coin":
			return [_circle(0.5, 0.5, 0.44), _ring(0.5, 0.5, 0.35, 0.06, {"shade": 0.72}),
				_poly([Vector2(0.5, 0.27), Vector2(0.6, 0.33), Vector2(0.63, 0.55), Vector2(0.7, 0.64), Vector2(0.3, 0.64), Vector2(0.37, 0.55), Vector2(0.4, 0.33)], {"shade": 0.72}), _circle(0.5, 0.7, 0.05, {"shade": 0.72})]
		"bell":
			return [_poly([Vector2(0.5, 0.12), Vector2(0.67, 0.2), Vector2(0.72, 0.42), Vector2(0.76, 0.62), Vector2(0.9, 0.75), Vector2(0.1, 0.75), Vector2(0.24, 0.62), Vector2(0.28, 0.42), Vector2(0.33, 0.2)]),
				_circle(0.5, 0.85, 0.09), _circle(0.5, 0.1, 0.06), _rect(0.12, 0.72, 0.76, 0.05, {"shade": 0.8})]
		"star":
			return [_poly(_star_points(0.5, 0.53, 0.46, 0.2))]
		"trophy":
			return [_poly([Vector2(0.24, 0.12), Vector2(0.76, 0.12), Vector2(0.72, 0.45), Vector2(0.5, 0.6), Vector2(0.28, 0.45)]), _arc(0.24, 0.3, 0.17, 0.07, PI * 0.5, PI * 1.5), _arc(0.76, 0.3, 0.17, 0.07, -PI * 0.5, PI * 0.5),
				_rect(0.44, 0.58, 0.12, 0.16), _rect(0.28, 0.74, 0.44, 0.12, {"shade": 0.82})]
		"cart":
			return [_poly([Vector2(0.22, 0.28), Vector2(0.9, 0.28), Vector2(0.8, 0.6), Vector2(0.3, 0.6)]), _line(0.06, 0.16, 0.2, 0.16, 0.08), _line(0.2, 0.16, 0.32, 0.66, 0.08), _line(0.32, 0.68, 0.82, 0.68, 0.08), _circle(0.36, 0.82, 0.08), _circle(0.76, 0.82, 0.08)]
		"shirt":
			return [_poly([Vector2(0.36, 0.14), Vector2(0.64, 0.14), Vector2(0.92, 0.3), Vector2(0.82, 0.48), Vector2(0.72, 0.42), Vector2(0.72, 0.88), Vector2(0.28, 0.88), Vector2(0.28, 0.42), Vector2(0.18, 0.48), Vector2(0.08, 0.3)]), _arc(0.5, 0.12, 0.13, 0.05, 0.0, PI, {"shade": 0.7})]
		"hat":
			return [_poly([Vector2(0.2, 0.62), Vector2(0.22, 0.38), Vector2(0.36, 0.22), Vector2(0.64, 0.22), Vector2(0.78, 0.38), Vector2(0.8, 0.62)]), _rect(0.08, 0.6, 0.84, 0.12, {"shade": 0.78}), _circle(0.5, 0.2, 0.06)]
		"backpack":
			return [_poly([Vector2(0.24, 0.3), Vector2(0.36, 0.18), Vector2(0.64, 0.18), Vector2(0.76, 0.3), Vector2(0.78, 0.88), Vector2(0.22, 0.88)]), _rect(0.32, 0.56, 0.36, 0.22, {"shade": 0.78}), _arc(0.5, 0.2, 0.12, 0.06, PI, TAU)]
		"trail":
			return [_poly(_star_points(0.7, 0.32, 0.22, 0.09)), _poly(_star_points(0.32, 0.6, 0.14, 0.06), {"alpha": 0.8}), _circle(0.16, 0.86, 0.06, {"alpha": 0.6}), _circle(0.52, 0.82, 0.05, {"alpha": 0.7})]
		"gear":
			var gear = []
			for i in 8:
				var a = TAU * i / 8.0
				var d = Vector2(cos(a), sin(a))
				var side = Vector2(-d.y, d.x) * 0.08
				gear.append(_poly([Vector2(0.5, 0.5) + d * 0.28 - side, Vector2(0.5, 0.5) + d * 0.46 - side, Vector2(0.5, 0.5) + d * 0.46 + side, Vector2(0.5, 0.5) + d * 0.28 + side]))
			gear.append(_circle(0.5, 0.5, 0.32))
			gear.append(_circle(0.5, 0.5, 0.12, {"col": Color(0, 0, 0, 0.45)}))
			return gear
		"play":
			return [_poly([Vector2(0.28, 0.14), Vector2(0.86, 0.5), Vector2(0.28, 0.86)])]
		"pause":
			return [_rect(0.24, 0.16, 0.18, 0.68), _rect(0.58, 0.16, 0.18, 0.68)]
		"users":
			return [_circle(0.34, 0.3, 0.14), _poly([Vector2(0.1, 0.84), Vector2(0.14, 0.58), Vector2(0.34, 0.5), Vector2(0.54, 0.58), Vector2(0.58, 0.84)]),
				_circle(0.68, 0.28, 0.12, {"shade": 0.8}), _poly([Vector2(0.62, 0.48), Vector2(0.82, 0.54), Vector2(0.9, 0.8), Vector2(0.64, 0.8)], {"shade": 0.8})]
		"person":
			return [_circle(0.5, 0.26, 0.16), _poly([Vector2(0.22, 0.9), Vector2(0.26, 0.56), Vector2(0.5, 0.46), Vector2(0.74, 0.56), Vector2(0.78, 0.9)])]
		"lock":
			return [_arc(0.5, 0.42, 0.24, 0.09, PI, TAU), _line(0.27, 0.42, 0.27, 0.48, 0.09), _line(0.73, 0.42, 0.73, 0.48, 0.09), _rect(0.2, 0.46, 0.6, 0.42), _circle(0.5, 0.64, 0.07, {"shade": 0.6})]
		"check":
			return [_line(0.16, 0.52, 0.4, 0.76, 0.16), _line(0.4, 0.76, 0.84, 0.26, 0.16)]
		"close":
			return [_line(0.22, 0.22, 0.78, 0.78, 0.15), _line(0.78, 0.22, 0.22, 0.78, 0.15)]
		"plus":
			return [_line(0.5, 0.18, 0.5, 0.82, 0.16), _line(0.18, 0.5, 0.82, 0.5, 0.16)]
		"gift":
			return [_rect(0.14, 0.42, 0.72, 0.46), _rect(0.08, 0.3, 0.84, 0.16, {"shade": 0.82}), _rect(0.44, 0.3, 0.12, 0.58, {"shade": 0.65}),
				_arc(0.38, 0.26, 0.12, 0.06, PI, TAU * 0.98), _arc(0.62, 0.26, 0.12, 0.06, PI * 1.02, TAU)]
		"bolt":
			return [_poly([Vector2(0.58, 0.06), Vector2(0.2, 0.56), Vector2(0.46, 0.56), Vector2(0.38, 0.94), Vector2(0.8, 0.42), Vector2(0.54, 0.42)])]
		"dash":
			return [_poly([Vector2(0.4, 0.22), Vector2(0.9, 0.5), Vector2(0.4, 0.78), Vector2(0.5, 0.5)]), _line(0.08, 0.32, 0.32, 0.32, 0.08, {"alpha": 0.8}), _line(0.04, 0.5, 0.36, 0.5, 0.08), _line(0.08, 0.68, 0.32, 0.68, 0.08, {"alpha": 0.8})]
		"pogo":
			return [_poly([Vector2(0.5, 0.06), Vector2(0.82, 0.38), Vector2(0.18, 0.38)]), _line(0.36, 0.48, 0.64, 0.56, 0.08), _line(0.64, 0.56, 0.36, 0.66, 0.08), _line(0.36, 0.66, 0.64, 0.76, 0.08), _rect(0.24, 0.84, 0.52, 0.08, {"shade": 0.8})]
		"shield":
			return [_ring(0.5, 0.5, 0.42, 0.1), _circle(0.5, 0.5, 0.32, {"alpha": 0.35}), _arc(0.5, 0.5, 0.28, 0.07, PI * 1.1, PI * 1.45), _circle(0.36, 0.34, 0.05)]
		"magnet":
			return [_arc(0.5, 0.46, 0.34, 0.16, 0.0, PI), _line(0.24, 0.46, 0.24, 0.16, 0.16), _line(0.76, 0.46, 0.76, 0.16, 0.16), _rect(0.16, 0.1, 0.16, 0.14, {"shade": 0.6}), _rect(0.68, 0.1, 0.16, 0.14, {"shade": 0.6})]
		"stomp":
			return [_poly([Vector2(0.34, 0.06), Vector2(0.66, 0.06), Vector2(0.66, 0.36), Vector2(0.8, 0.36), Vector2(0.5, 0.62), Vector2(0.2, 0.36), Vector2(0.34, 0.36)]), _arc(0.5, 0.92, 0.22, 0.06, PI * 1.1, PI * 1.9), _arc(0.5, 0.96, 0.4, 0.06, PI * 1.1, PI * 1.9, {"alpha": 0.7})]
		"sneak":
			var eye = []
			for i in 24:
				var a = TAU * i / 24.0
				eye.append(Vector2(0.5 + cos(a) * 0.4, 0.5 + sin(a) * 0.22))
			return [_poly(eye), _circle(0.5, 0.5, 0.13, {"col": Color(0.05, 0.07, 0.15, 0.9)}), _line(0.16, 0.84, 0.84, 0.16, 0.1)]
		"timer":
			return [_ring(0.5, 0.56, 0.38, 0.1), _rect(0.42, 0.06, 0.16, 0.1), _line(0.5, 0.56, 0.5, 0.36, 0.08), _line(0.5, 0.56, 0.64, 0.64, 0.08)]
		"heart":
			return [_poly(_heart_points(0.5, 0.5, 0.026))]
		"flag":
			return [_line(0.22, 0.1, 0.22, 0.9, 0.08), _poly([Vector2(0.26, 0.12), Vector2(0.84, 0.24), Vector2(0.64, 0.38), Vector2(0.84, 0.54), Vector2(0.26, 0.54)])]
		"home":
			return [_poly([Vector2(0.5, 0.12), Vector2(0.92, 0.5), Vector2(0.8, 0.5), Vector2(0.8, 0.88), Vector2(0.2, 0.88), Vector2(0.2, 0.5), Vector2(0.08, 0.5)]), _rect(0.42, 0.62, 0.16, 0.26, {"shade": 0.6})]
		"back":
			return [_poly([Vector2(0.12, 0.5), Vector2(0.48, 0.16), Vector2(0.48, 0.36), Vector2(0.88, 0.36), Vector2(0.88, 0.64), Vector2(0.48, 0.64), Vector2(0.48, 0.84)])]
		"box":
			return [_rect(0.1, 0.42, 0.8, 0.46), _poly([Vector2(0.06, 0.42), Vector2(0.14, 0.2), Vector2(0.86, 0.2), Vector2(0.94, 0.42)], {"shade": 0.85}), _rect(0.42, 0.36, 0.16, 0.2, {"shade": 0.6}),
				_poly([Vector2(0.3, 0.8), Vector2(0.3, 0.6), Vector2(0.4, 0.68), Vector2(0.5, 0.56), Vector2(0.6, 0.68), Vector2(0.7, 0.6), Vector2(0.7, 0.8)], {"shade": 0.7})]
		"rank":
			return [_poly([Vector2(0.5, 0.06), Vector2(0.88, 0.2), Vector2(0.84, 0.56), Vector2(0.5, 0.94), Vector2(0.16, 0.56), Vector2(0.12, 0.2)]), _poly(_star_points(0.5, 0.48, 0.24, 0.1), {"shade": 0.65})]
		"podium":
			return [_rect(0.36, 0.3, 0.28, 0.6), _rect(0.06, 0.5, 0.28, 0.4, {"shade": 0.82}), _rect(0.66, 0.6, 0.28, 0.3, {"shade": 0.7}), _poly(_star_points(0.5, 0.15, 0.12, 0.05))]
		"lava":
			return [_poly([Vector2(0.5, 0.06), Vector2(0.62, 0.3), Vector2(0.76, 0.22), Vector2(0.84, 0.56), Vector2(0.72, 0.84), Vector2(0.5, 0.94), Vector2(0.28, 0.84), Vector2(0.16, 0.56), Vector2(0.26, 0.34), Vector2(0.38, 0.42)]),
				_poly([Vector2(0.5, 0.48), Vector2(0.62, 0.66), Vector2(0.58, 0.84), Vector2(0.42, 0.84), Vector2(0.38, 0.66)], {"col": Color("#fff3a0")})]
		"ice":
			var flake = []
			for i in 3:
				var a = PI * i / 3.0
				var d = Vector2(cos(a), sin(a)) * 0.42
				flake.append(_line(0.5 - d.x, 0.5 - d.y, 0.5 + d.x, 0.5 + d.y, 0.08))
				for s: float in [-1.0, 1.0]:
					var tip: Vector2 = Vector2(0.5, 0.5) + d * s * 0.62
					var side = Vector2(-d.y, d.x).normalized() * 0.12
					flake.append(_line(tip.x, tip.y, tip.x + (d.x * s * 0.3 + side.x), tip.y + (d.y * s * 0.3 + side.y), 0.06))
					flake.append(_line(tip.x, tip.y, tip.x + (d.x * s * 0.3 - side.x), tip.y + (d.y * s * 0.3 - side.y), 0.06))
			return flake
		"potato":
			return [_circle(0.44, 0.58, 0.34), _rect(0.5, 0.2, 0.16, 0.14, {"shade": 0.7}), _line(0.6, 0.2, 0.74, 0.1, 0.06, {"shade": 0.8}), _poly(_star_points(0.8, 0.1, 0.1, 0.04), {"col": Color("#ffd166")}), _circle(0.32, 0.46, 0.07, {"alpha": 0.5})]
		"red_light":
			return [_rect(0.26, 0.04, 0.48, 0.92, {"col": Color("#1d2235")}), _circle(0.5, 0.22, 0.13, {"col": Color("#ff4d5e")}), _circle(0.5, 0.5, 0.13, {"col": Color("#ffc93c")}), _circle(0.5, 0.78, 0.13, {"col": Color("#3ddc84")})]
		"giant":
			return [_circle(0.4, 0.22, 0.13), _poly([Vector2(0.16, 0.92), Vector2(0.2, 0.46), Vector2(0.4, 0.38), Vector2(0.6, 0.46), Vector2(0.64, 0.92)]), _poly([Vector2(0.8, 0.08), Vector2(0.96, 0.3), Vector2(0.86, 0.3), Vector2(0.86, 0.6), Vector2(0.74, 0.6), Vector2(0.74, 0.3), Vector2(0.64, 0.3)])]
		"darkness":
			var outer = PackedVector2Array()
			var inner = PackedVector2Array()
			for i in 40:
				var a = TAU * i / 40.0
				outer.append(Vector2(0.46, 0.52) + Vector2(cos(a), sin(a)) * 0.4)
				inner.append(Vector2(0.64, 0.4) + Vector2(cos(a), sin(a)) * 0.34)
			var crescent: Array = Geometry2D.clip_polygons(outer, inner)
			var moon: Array = Array(crescent[0]) if not crescent.is_empty() else Array(outer)
			return [_poly(moon), _poly(_star_points(0.8, 0.22, 0.1, 0.04)), _poly(_star_points(0.82, 0.62, 0.07, 0.03), {"alpha": 0.8})]
		"tag":
			return [_rect(0.3, 0.42, 0.44, 0.46), _rect(0.3, 0.12, 0.1, 0.36), _rect(0.42, 0.06, 0.1, 0.4), _rect(0.54, 0.1, 0.1, 0.38), _rect(0.66, 0.18, 0.1, 0.34), _line(0.32, 0.58, 0.16, 0.42, 0.11)]
		"missions":
			return [_rect(0.18, 0.12, 0.64, 0.8), _rect(0.36, 0.06, 0.28, 0.12, {"shade": 0.7}), _line(0.3, 0.38, 0.38, 0.46, 0.06, {"shade": 0.5}), _line(0.38, 0.46, 0.5, 0.32, 0.06, {"shade": 0.5}), _rect(0.3, 0.58, 0.4, 0.06, {"shade": 0.5}), _rect(0.3, 0.72, 0.3, 0.06, {"shade": 0.5})]
		"eliminated":
			return [_ring(0.5, 0.5, 0.42, 0.1), _line(0.32, 0.32, 0.68, 0.68, 0.11), _line(0.68, 0.32, 0.32, 0.68, 0.11)]
		"up":
			return [_poly([Vector2(0.5, 0.08), Vector2(0.9, 0.5), Vector2(0.66, 0.5), Vector2(0.66, 0.9), Vector2(0.34, 0.9), Vector2(0.34, 0.5), Vector2(0.1, 0.5)])]
		"down":
			return [_poly([Vector2(0.5, 0.92), Vector2(0.9, 0.5), Vector2(0.66, 0.5), Vector2(0.66, 0.1), Vector2(0.34, 0.1), Vector2(0.34, 0.5), Vector2(0.1, 0.5)])]
		"run":
			return [_circle(0.62, 0.17, 0.10), _line(0.54, 0.34, 0.40, 0.57, 0.13), _line(0.52, 0.37, 0.75, 0.46, 0.09), _line(0.53, 0.36, 0.28, 0.30, 0.09), _line(0.43, 0.55, 0.67, 0.68, 0.11), _line(0.67, 0.68, 0.62, 0.88, 0.10), _line(0.42, 0.57, 0.20, 0.81, 0.11)]
		"jump":
			return [_line(0.2, 0.5, 0.5, 0.2, 0.13), _line(0.5, 0.2, 0.8, 0.5, 0.13), _line(0.2, 0.82, 0.5, 0.52, 0.13), _line(0.5, 0.52, 0.8, 0.82, 0.13)]
		"pass":
			return [_circle(0.26, 0.5, 0.16), _poly([Vector2(0.5, 0.26), Vector2(0.92, 0.5), Vector2(0.5, 0.74), Vector2(0.58, 0.5)]), _line(0.44, 0.5, 0.62, 0.5, 0.08)]
		"hand":
			return shapes("tag")
		"wifi":
			return [_arc(0.5, 0.82, 0.68, 0.09, PI * 1.25, PI * 1.75), _arc(0.5, 0.82, 0.46, 0.09, PI * 1.25, PI * 1.75), _arc(0.5, 0.82, 0.24, 0.09, PI * 1.25, PI * 1.75), _circle(0.5, 0.82, 0.06)]
		"sound":
			return [_poly([Vector2(0.1, 0.38), Vector2(0.28, 0.38), Vector2(0.5, 0.16), Vector2(0.5, 0.84), Vector2(0.28, 0.62), Vector2(0.1, 0.62)]), _arc(0.5, 0.5, 0.22, 0.07, -PI * 0.3, PI * 0.3), _arc(0.5, 0.5, 0.38, 0.07, -PI * 0.3, PI * 0.3)]
		"display":
			return [_rect(0.08, 0.16, 0.84, 0.54), _rect(0.14, 0.22, 0.72, 0.42, {"col": Color(0, 0, 0, 0.35)}), _rect(0.44, 0.7, 0.12, 0.12), _rect(0.28, 0.82, 0.44, 0.06)]
		"gamepad":
			return [_poly([Vector2(0.18, 0.3), Vector2(0.82, 0.3), Vector2(0.94, 0.72), Vector2(0.8, 0.8), Vector2(0.66, 0.64), Vector2(0.34, 0.64), Vector2(0.2, 0.8), Vector2(0.06, 0.72)]), _line(0.24, 0.47, 0.38, 0.47, 0.06, {"shade": 0.5}), _line(0.31, 0.4, 0.31, 0.54, 0.06, {"shade": 0.5}), _circle(0.68, 0.43, 0.04, {"shade": 0.5}), _circle(0.76, 0.52, 0.04, {"shade": 0.5})]
		"calendar":
			return [_rect(0.12, 0.2, 0.76, 0.7), _rect(0.12, 0.2, 0.76, 0.18, {"shade": 0.75}), _rect(0.26, 0.1, 0.08, 0.18), _rect(0.66, 0.1, 0.08, 0.18), _poly(_star_points(0.5, 0.64, 0.16, 0.07), {"shade": 0.6})]
		"swap":
			return [_poly([Vector2(0.62, 0.08), Vector2(0.9, 0.3), Vector2(0.62, 0.52)]), _rect(0.12, 0.24, 0.52, 0.12), _poly([Vector2(0.38, 0.48), Vector2(0.1, 0.7), Vector2(0.38, 0.92)]), _rect(0.36, 0.64, 0.52, 0.12)]
		"school":
			return [_rect(0.1, 0.44, 0.8, 0.46), _poly([Vector2(0.04, 0.46), Vector2(0.5, 0.2), Vector2(0.96, 0.46)], {"shade": 0.8}),
				_rect(0.44, 0.04, 0.12, 0.2, {"shade": 0.7}), _rect(0.42, 0.66, 0.16, 0.24, {"shade": 0.55}),
				_rect(0.18, 0.54, 0.14, 0.12, {"shade": 0.6}), _rect(0.68, 0.54, 0.14, 0.12, {"shade": 0.6})]
		"office":
			return [_rect(0.22, 0.08, 0.56, 0.84), _rect(0.08, 0.46, 0.18, 0.46, {"shade": 0.8}), _rect(0.74, 0.34, 0.18, 0.58, {"shade": 0.8}),
				_rect(0.32, 0.18, 0.12, 0.1, {"shade": 0.55}), _rect(0.56, 0.18, 0.12, 0.1, {"shade": 0.55}),
				_rect(0.32, 0.38, 0.12, 0.1, {"shade": 0.55}), _rect(0.56, 0.38, 0.12, 0.1, {"shade": 0.55}),
				_rect(0.32, 0.58, 0.12, 0.1, {"shade": 0.55}), _rect(0.56, 0.58, 0.12, 0.1, {"shade": 0.55}), _rect(0.42, 0.76, 0.16, 0.16, {"shade": 0.5})]
		"prison":
			return [_rect(0.08, 0.08, 0.84, 0.1), _rect(0.08, 0.82, 0.84, 0.1),
				_rect(0.14, 0.18, 0.09, 0.64), _rect(0.33, 0.18, 0.09, 0.64), _rect(0.52, 0.18, 0.09, 0.64), _rect(0.71, 0.18, 0.09, 0.64),
				_ring(0.5, 0.5, 0.1, 0.05, {"shade": 0.7})]
		"stadium":
			return [_poly([Vector2(0.04, 0.42), Vector2(0.96, 0.42), Vector2(0.86, 0.9), Vector2(0.14, 0.9)]),
				_poly([Vector2(0.24, 0.56), Vector2(0.76, 0.56), Vector2(0.7, 0.78), Vector2(0.3, 0.78)], {"shade": 0.55}),
				_rect(0.1, 0.1, 0.05, 0.32, {"shade": 0.8}), _rect(0.85, 0.1, 0.05, 0.32, {"shade": 0.8}),
				_rect(0.04, 0.06, 0.17, 0.08), _rect(0.79, 0.06, 0.17, 0.08)]
	return [_poly(_star_points(0.5, 0.5, 0.42, 0.18))]
