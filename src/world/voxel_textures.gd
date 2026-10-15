extends RefCounted
## Procedural 16x16 pixel-art textures for LAST BELL's voxel playground.
## Everything is generated at runtime, so the art style needs no external image files.

const TILE := 16
const PAD := 4
const CELL := TILE + PAD * 2
const COLS := 8
const ROWS := 4

enum T {
	GRASS_TOP, GRASS_SIDE, DIRT, STONE, COBBLE, STONE_BRICK, PLANKS, LOG_SIDE,
	LOG_TOP, LEAVES, SAND, GRAVEL, BRICK, GLASS, CRATE_SIDE, CRATE_TOP,
	CRATE_BOTTOM, GOLD, PATH_TOP, IRON, CONCRETE_BLUE, CONCRETE_WHITE, WOOL_ORANGE, WOOL_WHITE,
	WOOL_BLACK, WOOL_RED, WOOL_BLUE, WOOL_YELLOW, WOOL_LIME, WOOL_PURPLE, WOOL_PINK, DARK_STONE,
}

enum P { TALL_GRASS, POPPY, DANDELION, FIRE }


## Atlas with 4px wrapped padding around every tile so mipmaps do not bleed between tiles.
static func build_atlas() -> Image:
	var atlas = Image.create_empty(CELL * COLS, CELL * ROWS, false, Image.FORMAT_RGBA8)
	for t in COLS * ROWS:
		var tile = paint_tile(t)
		var ox = (t % COLS) * CELL
		var oy = floori(t / float(COLS)) * CELL
		for py in CELL:
			for px in CELL:
				atlas.set_pixel(ox + px, oy + py, tile.get_pixel(posmod(px - PAD, TILE), posmod(py - PAD, TILE)))
	atlas.generate_mipmaps()
	return atlas


static func build_plant_atlas() -> Image:
	var atlas = Image.create_empty(TILE * 4, TILE, false, Image.FORMAT_RGBA8)
	for p in 4:
		atlas.blit_rect(paint_plant(p), Rect2i(0, 0, TILE, TILE), Vector2i(p * TILE, 0))
	return atlas


## Single tile (used for triplanar props like the slide, bell and crown).
static func tile_image(t: int) -> Image:
	var img = paint_tile(t)
	img.generate_mipmaps()
	return img


static func paint_tile(t: int) -> Image:
	var img = Image.create_empty(TILE, TILE, false, Image.FORMAT_RGBA8)
	var rng = RandomNumberGenerator.new()
	rng.seed = 7000 + t * 7919
	match t:
		T.GRASS_TOP:
			_speckle(img, rng, _grass())
		T.GRASS_SIDE:
			_speckle(img, rng, _dirt())
			for x in TILE:
				var depth = rng.randi_range(2, 4)
				for y in depth:
					img.set_pixel(x, y, _pick(rng, _grass()))
				if rng.randf() < 0.35:
					img.set_pixel(x, depth, _pick(rng, _grass()).darkened(0.1))
		T.DIRT:
			_speckle(img, rng, _dirt())
		T.STONE:
			_speckle(img, rng, [Color("#7f7f7f"), Color("#787878"), Color("#868686"), Color("#717171"), Color("#8d8d8d")])
			for i in 6:
				var sx = rng.randi_range(0, 12)
				var sy = rng.randi_range(0, 15)
				for k in rng.randi_range(2, 4):
					img.set_pixel(sx + k, sy, Color("#686868"))
		T.COBBLE:
			_paint_cobble(img, rng)
		T.STONE_BRICK:
			_paint_stone_brick(img, rng)
		T.PLANKS:
			_paint_planks(img, rng)
		T.LOG_SIDE:
			_paint_log_side(img, rng)
		T.LOG_TOP:
			_paint_log_top(img, rng)
		T.LEAVES:
			for y in TILE:
				for x in TILE:
					if rng.randf() < 0.13:
						img.set_pixel(x, y, Color(0, 0, 0, 0))
					else:
						img.set_pixel(x, y, _pick(rng, [Color("#2f5d33"), Color("#3a6c3d"), Color("#24492b"), Color("#467c45"), Color("#2a5430")]))
		T.SAND:
			_speckle(img, rng, [Color("#dccf9e"), Color("#d3c592"), Color("#e4d8a8"), Color("#cbbd88")])
		T.GRAVEL:
			_speckle(img, rng, [Color("#857f7c"), Color("#9a928e"), Color("#6f6966"), Color("#a8a09a"), Color("#7c6f63")])
			for i in 12:
				var c = _pick(rng, [Color("#5f5a57"), Color("#b3aba4"), Color("#8a7a6a")])
				var px = rng.randi_range(0, 15)
				var py = rng.randi_range(0, 15)
				for d in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
					img.set_pixel(posmod(px + d.x, TILE), posmod(py + d.y, TILE), c)
		T.BRICK:
			_paint_brick(img, rng)
		T.GLASS:
			_paint_glass(img)
		T.CRATE_SIDE:
			_paint_crate_side(img, rng)
		T.CRATE_TOP:
			_paint_crate_cap(img, rng, true)
		T.CRATE_BOTTOM:
			_paint_crate_cap(img, rng, false)
		T.GOLD:
			_paint_metal(img, rng, Color("#f6cf3a"), Color("#fff08a"), Color("#c99418"))
		T.PATH_TOP:
			_speckle(img, rng, [Color("#9b7b45"), Color("#8f6f3c"), Color("#a8884f"), Color("#82663a")])
		T.IRON:
			_paint_metal(img, rng, Color("#d6d6d6"), Color("#f2f2f2"), Color("#9e9e9e"))
		T.CONCRETE_BLUE:
			_paint_flat(img, rng, Color("#2d6cc0"), 0.03)
		T.CONCRETE_WHITE:
			_paint_flat(img, rng, Color("#e8ebee"), 0.03)
		T.WOOL_ORANGE:
			_paint_wool(img, rng, Color("#f07d1d"))
		T.WOOL_WHITE:
			_paint_wool(img, rng, Color("#ececec"))
		T.WOOL_BLACK:
			_paint_wool(img, rng, Color("#2b2b33"))
		T.WOOL_RED:
			_paint_wool(img, rng, Color("#b83a32"))
		T.WOOL_BLUE:
			_paint_wool(img, rng, Color("#3c52bd"))
		T.WOOL_YELLOW:
			_paint_wool(img, rng, Color("#f5c425"))
		T.WOOL_LIME:
			_paint_wool(img, rng, Color("#74c22a"))
		T.WOOL_PURPLE:
			_paint_wool(img, rng, Color("#8c3fb8"))
		T.WOOL_PINK:
			_paint_wool(img, rng, Color("#ee8cae"))
		T.DARK_STONE:
			_speckle(img, rng, [Color("#4a4a52"), Color("#3e3e46"), Color("#55555e"), Color("#45454d")])
			for y in [3, 8, 13]:
				for x in TILE:
					if rng.randf() < 0.7:
						img.set_pixel(x, y, Color("#33333a"))
	return img


static func paint_plant(p: int) -> Image:
	var img = Image.create_empty(TILE, TILE, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var rng = RandomNumberGenerator.new()
	rng.seed = 400 + p * 131
	match p:
		P.TALL_GRASS:
			for i in 10:
				var x = rng.randi_range(1, 14)
				var h = rng.randi_range(6, 13)
				var lean = rng.randf_range(-0.25, 0.25)
				var c = _pick(rng, _grass()).lightened(0.08)
				for k in h:
					var px = clampi(x + roundi(lean * k), 0, 15)
					img.set_pixel(px, 15 - k, c.lightened(0.18) if k > h - 3 else c)
		P.POPPY:
			_paint_flower(img, Color("#d6262e"), Color("#8f1b20"), Color("#2a2a2a"))
		P.DANDELION:
			_paint_flower(img, Color("#f7d42b"), Color("#d9a91b"), Color("#fff3a0"))
		P.FIRE:
			for x in TILE:
				var h = clampi(7 + int(6.0 * absf(sin(x * 0.9 + 0.7))) + rng.randi_range(-1, 2), 3, 15)
				for k in h:
					var f = float(k) / h
					var c = Color("#fff0a0").lerp(Color("#ff9a1f"), clampf(f * 1.7, 0.0, 1.0))
					if f > 0.68:
						c = c.lerp(Color("#d8381a"), (f - 0.68) / 0.32)
					img.set_pixel(x, 15 - k, c)
			for i in 9:
				img.set_pixel(rng.randi_range(0, 15), rng.randi_range(0, 7), Color(0, 0, 0, 0))
	return img


static func paint_lava() -> Image:
	var img = Image.create_empty(TILE, TILE, false, Image.FORMAT_RGBA8)
	var rng = RandomNumberGenerator.new()
	rng.seed = 999
	_speckle(img, rng, [Color("#ff6a00"), Color("#ff7f12"), Color("#e8520c"), Color("#ff9424")])
	for i in 7:
		var c = _pick(rng, [Color("#ffd54a"), Color("#ffb52e"), Color("#b8300a")])
		var cx = rng.randi_range(0, 15)
		var cy = rng.randi_range(0, 15)
		for dy in range(-1, 2):
			for dx in range(-2, 3):
				if absi(dx) + absi(dy) <= 2:
					img.set_pixel(posmod(cx + dx, TILE), posmod(cy + dy, TILE), c)
	return img


static func paint_ice() -> Image:
	var img = Image.create_empty(TILE, TILE, false, Image.FORMAT_RGBA8)
	var rng = RandomNumberGenerator.new()
	rng.seed = 4242
	_speckle(img, rng, [Color("#9fd3f5"), Color("#a9daf7"), Color("#93c8ee"), Color("#b4e1fa")])
	for i in 3:
		var x = rng.randi_range(0, 15)
		var y = rng.randi_range(0, 15)
		for k in 6:
			img.set_pixel(posmod(x + k, TILE), posmod(y - k / 2, TILE), Color("#e6f6ff"))
	return img


## Light grayscale fabric noise; multiplied by shirt/pants/skin colours on avatars.
static func paint_cloth() -> Image:
	var img = Image.create_empty(TILE, TILE, false, Image.FORMAT_RGBA8)
	var rng = RandomNumberGenerator.new()
	rng.seed = 31337
	for y in TILE:
		for x in TILE:
			var v = rng.randf_range(0.86, 1.0)
			img.set_pixel(x, y, Color(v, v, v))
	img.generate_mipmaps()
	return img


## Hand-drawn chalk doodles: "square", "circle", "star", "arrow", "crown".
static func paint_chalk(kind: String) -> Image:
	var s = 64
	var img = Image.create_empty(s, s, false, Image.FORMAT_RGBA8)
	img.fill(Color(1, 1, 1, 0))
	var rng = RandomNumberGenerator.new()
	rng.seed = kind.hash()
	var pts: Array[Vector2] = []
	match kind:
		"square":
			pts = [Vector2(6, 6), Vector2(58, 7), Vector2(57, 58), Vector2(7, 57), Vector2(6, 6)]
		"circle":
			for i in 33:
				var a = TAU * i / 32.0
				pts.append(Vector2(32, 32) + Vector2(cos(a), sin(a)) * (26.0 + rng.randf_range(-1.0, 1.0)))
		"star":
			for i in 11:
				var a = -PI / 2.0 + TAU * i / 10.0
				var r = 28.0 if i % 2 == 0 else 12.0
				pts.append(Vector2(32, 34) + Vector2(cos(a), sin(a)) * r)
		"arrow":
			pts = [Vector2(6, 32), Vector2(56, 32), Vector2(40, 16), Vector2(56, 32), Vector2(40, 48)]
		"crown":
			pts = [Vector2(8, 50), Vector2(8, 18), Vector2(20, 34), Vector2(32, 12), Vector2(44, 34), Vector2(56, 18), Vector2(56, 50), Vector2(8, 50)]
	for i in pts.size() - 1:
		_chalk_line(img, rng, pts[i], pts[i + 1], 2.4)
	img.generate_mipmaps()
	return img


static func _chalk_line(img: Image, rng: RandomNumberGenerator, a: Vector2, b: Vector2, thick: float) -> void:
	var steps = int(a.distance_to(b) * 1.5) + 1
	var r = ceili(thick)
	for i in steps + 1:
		var p = a.lerp(b, float(i) / steps) + Vector2(rng.randf_range(-0.6, 0.6), rng.randf_range(-0.6, 0.6))
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if Vector2(dx, dy).length() > thick or rng.randf() < 0.22:
					continue
				var x = int(p.x) + dx
				var y = int(p.y) + dy
				if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
					continue
				img.set_pixel(x, y, Color(1, 1, 1, rng.randf_range(0.6, 0.95)))


static func _grass() -> Array:
	return [Color("#5d9b3a"), Color("#6aab41"), Color("#518a33"), Color("#77b84a"), Color("#4a7f2e"), Color("#62a23d")]


static func _dirt() -> Array:
	return [Color("#8b5e3c"), Color("#7a5235"), Color("#966a45"), Color("#6b4529"), Color("#a07650")]


static func _pick(rng: RandomNumberGenerator, palette: Array) -> Color:
	return palette[rng.randi_range(0, palette.size() - 1)]


static func _speckle(img: Image, rng: RandomNumberGenerator, palette: Array) -> void:
	for y in img.get_height():
		for x in img.get_width():
			img.set_pixel(x, y, _pick(rng, palette))


static func _paint_flat(img: Image, rng: RandomNumberGenerator, base: Color, variance: float) -> void:
	for y in TILE:
		for x in TILE:
			img.set_pixel(x, y, base.darkened(rng.randf() * variance))


static func _paint_wool(img: Image, rng: RandomNumberGenerator, base: Color) -> void:
	for y in TILE:
		for x in TILE:
			var c = _pick(rng, [base, base, base.lightened(0.07), base.darkened(0.07)])
			if (x + y * 2) % 5 == 0:
				c = c.darkened(0.09)
			img.set_pixel(x, y, c)


static func _paint_metal(img: Image, rng: RandomNumberGenerator, base: Color, light: Color, dark: Color) -> void:
	for y in TILE:
		for x in TILE:
			var c = base.lightened(rng.randf() * 0.06)
			if x == 0 or y == 0:
				c = light
			elif x == 15 or y == 15:
				c = dark
			elif (x == 2 or y == 2) and x < 14 and y < 14:
				c = base.lightened(0.12)
			img.set_pixel(x, y, c)
	for i in 4:
		img.set_pixel(rng.randi_range(3, 12), rng.randi_range(3, 12), light)


static func _paint_cobble(img: Image, rng: RandomNumberGenerator) -> void:
	var points: Array[Vector2] = []
	var shades: Array[Color] = []
	for i in 7:
		points.append(Vector2(rng.randf() * TILE, rng.randf() * TILE))
		shades.append(_pick(rng, [Color("#8a8a8a"), Color("#7a7a7a"), Color("#969696"), Color("#6f6f6f")]))
	for y in TILE:
		for x in TILE:
			var p = Vector2(x + 0.5, y + 0.5)
			var d1 = 999.0
			var d2 = 999.0
			var id = 0
			for i in points.size():
				var d = _wrap_dist(p, points[i])
				if d < d1:
					d2 = d1
					d1 = d
					id = i
				elif d < d2:
					d2 = d
			var c: Color = shades[id]
			if d2 - d1 < 1.0:
				c = Color("#4d4d4d")
			elif d1 < 1.6:
				c = c.lightened(0.12)
			img.set_pixel(x, y, c.darkened(rng.randf() * 0.06))


static func _wrap_dist(a: Vector2, b: Vector2) -> float:
	var dx = absf(a.x - b.x)
	dx = minf(dx, TILE - dx)
	var dy = absf(a.y - b.y)
	dy = minf(dy, TILE - dy)
	return sqrt(dx * dx + dy * dy)


static func _paint_stone_brick(img: Image, rng: RandomNumberGenerator) -> void:
	for y in TILE:
		var row = floori(y / 8.0)
		var ly = y % 8
		var seam_x = 15 if row == 0 else 7
		for x in TILE:
			var c = _pick(rng, [Color("#7c7c7c"), Color("#858585"), Color("#747474")])
			if ly == 7 or x == seam_x:
				c = Color("#4f4f4f")
			elif ly == 0 or x == (seam_x + 1) % TILE:
				c = c.lightened(0.14)
			elif ly == 6:
				c = c.darkened(0.12)
			img.set_pixel(x, y, c)


static func _paint_planks(img: Image, rng: RandomNumberGenerator) -> void:
	var tint: Array[float] = [0.0, 0.05, -0.05, 0.03]
	for y in TILE:
		var board = floori(y / 4.0)
		var seam = (board * 5 + 3) % TILE
		for x in TILE:
			var c = _pick(rng, [Color("#a8875a"), Color("#9e7d51"), Color("#b08f61"), Color("#a38254")])
			c = c.lightened(tint[board]) if tint[board] >= 0.0 else c.darkened(-tint[board])
			if y % 4 == 3 or x == seam:
				c = Color("#6e5333")
			img.set_pixel(x, y, c)


static func _paint_log_side(img: Image, rng: RandomNumberGenerator) -> void:
	var cols: Array[Color] = []
	for x in TILE:
		cols.append(_pick(rng, [Color("#6a5133"), Color("#5c4529"), Color("#76603d"), Color("#4f3b23")]))
	for y in TILE:
		for x in TILE:
			var c = cols[x]
			if rng.randf() < 0.18:
				c = cols[(x + 1) % TILE]
			img.set_pixel(x, y, c)


static func _paint_log_top(img: Image, rng: RandomNumberGenerator) -> void:
	for y in TILE:
		for x in TILE:
			var d = Vector2(x + 0.5, y + 0.5).distance_to(Vector2(8, 8))
			var c: Color
			if d > 7.0:
				c = Color("#5c4529")
			elif int(d) % 2 == 0:
				c = Color("#b8955f")
			else:
				c = Color("#a37f4d")
			img.set_pixel(x, y, c.darkened(rng.randf() * 0.05))


static func _paint_brick(img: Image, rng: RandomNumberGenerator) -> void:
	var bases: Array[Color] = [Color("#9b4e3b"), Color("#a95b45"), Color("#8e4635"), Color("#b0644c")]
	for y in TILE:
		var row = floori(y / 4.0)
		var off = 0 if row % 2 == 0 else 4
		for x in TILE:
			var brick_id = floori(((x + off) % TILE) / 8.0) + row * 2
			var c = bases[(brick_id * 3 + row) % 4].darkened(rng.randf() * 0.08)
			if y % 4 == 3 or (x + off) % 8 == 7:
				c = Color("#b3aca3").darkened(rng.randf() * 0.08)
			img.set_pixel(x, y, c)


static func _paint_glass(img: Image) -> void:
	for y in TILE:
		for x in TILE:
			if x == 0 or y == 0 or x == 15 or y == 15:
				img.set_pixel(x, y, Color("#dff3fb"))
			else:
				img.set_pixel(x, y, Color(0.75, 0.9, 0.97, 0.18))
	for i in 4:
		img.set_pixel(3 + i, 7 - i, Color(1, 1, 1, 0.6))
		img.set_pixel(8 + i, 12 - i, Color(1, 1, 1, 0.5))


static func _paint_crate_side(img: Image, rng: RandomNumberGenerator) -> void:
	for y in TILE:
		for x in TILE:
			var c: Color
			if y >= 4 and y <= 11:
				c = Color("#ececec").darkened(rng.randf() * 0.05)
			else:
				c = _pick(rng, [Color("#db3b2e"), Color("#cf3529"), Color("#e4473a")])
				if x % 4 == 0:
					c = Color("#a92a20")
			img.set_pixel(x, y, c)
	var ink = Color("#1f1f1f")
	_draw_glyph(img, ["111", "010", "010", "010", "010"], 2, 6, ink)
	_draw_glyph(img, ["1001", "1101", "1011", "1001", "1001"], 6, 6, ink)
	_draw_glyph(img, ["111", "010", "010", "010", "010"], 11, 6, ink)


static func _paint_crate_cap(img: Image, rng: RandomNumberGenerator, top: bool) -> void:
	for y in TILE:
		for x in TILE:
			var c = Color("#c9c9c9").darkened(rng.randf() * 0.06)
			if x < 2 or y < 2 or x > 13 or y > 13:
				c = _pick(rng, [Color("#db3b2e"), Color("#cf3529")])
			elif top and x >= 6 and x <= 9 and y >= 6 and y <= 9:
				c = Color("#3a3a3a")
			img.set_pixel(x, y, c)
	if top:
		img.set_pixel(7, 7, Color("#7a5a3a"))
		img.set_pixel(8, 8, Color("#7a5a3a"))


static func _paint_flower(img: Image, petal: Color, petal_dark: Color, center: Color) -> void:
	var stem = Color("#3f7d2b")
	for y in range(8, 16):
		img.set_pixel(7, y, stem)
	img.set_pixel(6, 12, stem)
	img.set_pixel(5, 11, stem)
	img.set_pixel(8, 13, stem)
	img.set_pixel(9, 12, stem)
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			var d = dx * dx + dy * dy
			if d <= 5:
				img.set_pixel(7 + dx, 5 + dy, petal_dark if d >= 4 else petal)
	img.set_pixel(7, 5, center)


static func _draw_glyph(img: Image, rows: Array, ox: int, oy: int, color: Color) -> void:
	for r in rows.size():
		var line: String = rows[r]
		for c in line.length():
			if line[c] == "1":
				img.set_pixel(ox + c, oy + r, color)
