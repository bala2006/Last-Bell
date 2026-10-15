extends RefCounted
## Procedural 64px PBR tiles for the arena-specific blocks (atlas slots 32-47).
## The original 32 tiles come from assets/materials/terrain_*.png; these are painted at
## load time so new arenas need no extra image files. All patterns tile seamlessly.

const SIZE := 64
const FIRST := 32
const COUNT := 16

enum { ASPHALT = 32, LINE_YELLOW, CARPET, DRYWALL, MARBLE, STEEL, BARS, FENCE,
	CONCRETE_GREY, TURF_LIGHT, TURF_DARK, TRACK, SEAT_RED, SEAT_BLUE, LINOLEUM, HAZARD }

static var _cache: Dictionary = {}


## Returns {"albedo": Image, "normal": Image, "orm": Image} for an extra atlas slot.
static func tile(index: int) -> Dictionary:
	if not _cache.has(index):
		_cache[index] = _paint(index)
	return _cache[index]


static func _paint(index: int) -> Dictionary:
	var rng = RandomNumberGenerator.new()
	rng.seed = 91000 + index * 7919
	var albedo = Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	var height = PackedFloat32Array()
	height.resize(SIZE * SIZE)
	var rough = 0.88
	var metal = 0.0
	var mottle = _wrap_noise(rng, 4)
	var grain = _wrap_noise(rng, 16)
	for y in SIZE:
		for x in SIZE:
			var i = y * SIZE + x
			var m: float = mottle[i] - 0.5
			var gr: float = grain[i] - 0.5
			var f = rng.randf() - 0.5
			var c = Color.BLACK
			var h = m * 0.03 + gr * 0.03 + f * 0.015
			match index:
				ASPHALT, LINE_YELLOW:
					c = Color("#3d3f45").lightened(m * 0.2 + gr * 0.25 + f * 0.18)
					if rng.randf() < 0.06:
						c = Color("#7a7770").lerp(Color("#54514c"), rng.randf())
						h += 0.03
					if index == LINE_YELLOW:
						var paint = Color("#f2c230").darkened(absf(m) * 0.3 + f * 0.08)
						var worn = gr + f * 0.6 > 0.32
						c = c if worn else paint
						h += 0.0 if worn else 0.012
				CARPET:
					var diamond = (absi(posmod(x, 16) - 8) + absi(posmod(y, 16) - 8)) <= 2
					c = Color("#4b5a74").lightened(gr * 0.18 + f * 0.22)
					if diamond:
						c = Color("#7c8cae").lightened(f * 0.1)
					h = f * 0.03 + gr * 0.02
				DRYWALL:
					c = Color("#e9e3d6").lightened(m * 0.06 + f * 0.04)
					h *= 0.4
					rough = 0.82
				MARBLE:
					var vein: float = absf(sin((x + y * 0.6) * 0.09 + m * 9.0 + gr * 2.0))
					c = Color("#f1efe9").lerp(Color("#9ea3ab"), pow(1.0 - vein, 14.0) * 0.8).lightened(f * 0.03)
					h *= 0.15
					rough = 0.22
				STEEL:
					var lx = posmod(x + (posmod(floori(y / 8.0), 2)) * 4, 8)
					var ly = posmod(y, 8)
					var bump = absf(lx - 4) + absf(ly - 4) * 0.4 < 2.2 and (lx - ly) != 0
					c = Color("#8a9096").lightened(m * 0.15 + f * 0.08)
					if bump:
						c = c.lightened(0.18)
						h += 0.05
					rough = 0.38
					metal = 0.75
				BARS:
					var bar = posmod(x, 21) <= 4 or y <= 4 or y >= 59
					if bar:
						var shade: float = 1.0 - absf(posmod(x, 21) - 2.0) * 0.12 if posmod(x, 21) <= 4 else 0.85
						c = Color("#3a3f47").lightened(shade * 0.25 + f * 0.05)
						h = 0.06 * shade
					else:
						c = Color(0, 0, 0, 0)
					rough = 0.42
					metal = 0.7
				FENCE:
					var a = posmod(x + y, 16)
					var b = posmod(x - y, 16)
					var wire = a <= 1 or b <= 1 or y <= 1
					c = Color("#b9c0c6").darkened(f * 0.15) if wire else Color(0, 0, 0, 0)
					h = 0.04 if wire else 0.0
					rough = 0.45
					metal = 0.6
				CONCRETE_GREY:
					c = Color("#9ea0a1").lightened(m * 0.14 + gr * 0.08 + f * 0.06)
					if rng.randf() < 0.01:
						c = c.darkened(0.35)
						h -= 0.04
					if posmod(y, 32) == 0:
						c = c.darkened(0.12)
						h -= 0.03
				TURF_LIGHT, TURF_DARK:
					var base = Color("#5fae3c") if index == TURF_LIGHT else Color("#3f8a30")
					c = base.lightened(gr * 0.2 + f * 0.25)
					h = f * 0.05
					rough = 0.95
				TRACK:
					c = Color("#b4472f").lightened(m * 0.1 + f * 0.2)
					if rng.randf() < 0.08:
						c = c.darkened(0.25)
					h = f * 0.025
					rough = 0.92
				SEAT_RED, SEAT_BLUE:
					var base = Color("#d63a32") if index == SEAT_RED else Color("#2f66c8")
					var groove = posmod(y, 32) <= 2 or posmod(x, 32) <= 1
					var shine = clampf(1.0 - absf(posmod(y, 32) - 12.0) / 10.0, 0.0, 1.0)
					c = base.lightened(shine * 0.18 + f * 0.04)
					if groove:
						c = base.darkened(0.45)
						h = -0.04
					else:
						h = shine * 0.03
					rough = 0.45
				LINOLEUM:
					var check = (floori(x / 32.0) + floori(y / 32.0)) % 2 == 0
					c = (Color("#e8e4d8") if check else Color("#5d8f8a")).lightened(m * 0.06 + f * 0.04)
					if posmod(x, 32) == 0 or posmod(y, 32) == 0:
						c = c.darkened(0.2)
						h -= 0.02
					rough = 0.5
				HAZARD:
					var stripe = posmod(x + y, 32) < 16
					c = (Color("#f4c21b") if stripe else Color("#26262b")).lightened(f * 0.06).darkened(absf(m) * 0.25)
					h *= 0.4
					rough = 0.6
			albedo.set_pixel(x, y, c)
			height[i] = h
	return {"albedo": albedo, "normal": _normal(height), "orm": _orm(mottle, rough, metal)}


## Value noise on a wrapped lattice so the result tiles at SIZE.
static func _wrap_noise(rng: RandomNumberGenerator, cells: int) -> PackedFloat32Array:
	var lattice = PackedFloat32Array()
	lattice.resize(cells * cells)
	for i in lattice.size():
		lattice[i] = rng.randf()
	var out = PackedFloat32Array()
	out.resize(SIZE * SIZE)
	var step = float(SIZE) / cells
	for y in SIZE:
		var gy = y / step
		var y0 = floori(gy)
		var ty = gy - y0
		ty = ty * ty * (3.0 - 2.0 * ty)
		for x in SIZE:
			var gx = x / step
			var x0 = floori(gx)
			var tx = gx - x0
			tx = tx * tx * (3.0 - 2.0 * tx)
			var a = lattice[posmod(y0, cells) * cells + posmod(x0, cells)]
			var b = lattice[posmod(y0, cells) * cells + posmod(x0 + 1, cells)]
			var c = lattice[posmod(y0 + 1, cells) * cells + posmod(x0, cells)]
			var d = lattice[posmod(y0 + 1, cells) * cells + posmod(x0 + 1, cells)]
			out[y * SIZE + x] = lerpf(lerpf(a, b, tx), lerpf(c, d, tx), ty)
	return out


static func _normal(height: PackedFloat32Array) -> Image:
	var image = Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	for y in SIZE:
		for x in SIZE:
			var dx = (height[y * SIZE + posmod(x + 1, SIZE)] - height[y * SIZE + posmod(x - 1, SIZE)]) * 5.0
			var dy = (height[posmod(y + 1, SIZE) * SIZE + x] - height[posmod(y - 1, SIZE) * SIZE + x]) * 5.0
			var n = Vector3(-dx, dy, 1.0).normalized() * 0.5 + Vector3(0.5, 0.5, 0.5)
			image.set_pixel(x, y, Color(n.x, n.y, n.z))
	return image


static func _orm(mottle: PackedFloat32Array, rough: float, metal: float) -> Image:
	var image = Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	for y in SIZE:
		for x in SIZE:
			image.set_pixel(x, y, Color(1.0, clampf(rough + (mottle[y * SIZE + x] - 0.5) * 0.12, 0.1, 1.0), metal))
	return image
