extends RefCounted
## Shared voxel building helpers for the arena map scripts: trees, stairs, shells,
## vehicles, fences, block lettering, the red-light housing and plant scatter.
## Everything is deterministic for a given RandomNumberGenerator seed.

const VW = preload("res://src/world/voxel_world.gd")
const Tex = preload("res://src/world/voxel_textures.gd")

const MIN := -77 ## Inner edge of the boundary fence ring (fences sit at +-79).
const MAX := 77

const FONT := {
	"A": [".111.", "1...1", "1...1", "11111", "1...1", "1...1", "1...1"],
	"B": ["1111.", "1...1", "1...1", "1111.", "1...1", "1...1", "1111."],
	"C": [".1111", "1....", "1....", "1....", "1....", "1....", ".1111"],
	"D": ["1111.", "1...1", "1...1", "1...1", "1...1", "1...1", "1111."],
	"E": ["11111", "1....", "1....", "1111.", "1....", "1....", "11111"],
	"F": ["11111", "1....", "1....", "1111.", "1....", "1....", "1...."],
	"G": [".1111", "1....", "1....", "1.111", "1...1", "1...1", ".111."],
	"I": ["11111", "..1..", "..1..", "..1..", "..1..", "..1..", "11111"],
	"L": ["1....", "1....", "1....", "1....", "1....", "1....", "11111"],
	"M": ["1...1", "11.11", "1.1.1", "1.1.1", "1...1", "1...1", "1...1"],
	"N": ["1...1", "11..1", "1.1.1", "1..11", "1...1", "1...1", "1...1"],
	"O": [".111.", "1...1", "1...1", "1...1", "1...1", "1...1", ".111."],
	"P": ["1111.", "1...1", "1...1", "1111.", "1....", "1....", "1...."],
	"R": ["1111.", "1...1", "1...1", "1111.", "1.1..", "1..1.", "1...1"],
	"S": [".1111", "1....", "1....", ".111.", "....1", "....1", "1111."],
	"T": ["11111", "..1..", "..1..", "..1..", "..1..", "..1..", "..1.."],
	"U": ["1...1", "1...1", "1...1", "1...1", "1...1", "1...1", ".111."],
	" ": [".....", ".....", ".....", ".....", ".....", ".....", "....."],
}


# ------------------------------------------------------------- ground ---

static func ground(w: VW, block: int) -> void:
	w.fill(Vector3i(VW.ORIGIN.x, -1, VW.ORIGIN.z), Vector3i(VW.ORIGIN.x + VW.SIZE.x - 1, -1, VW.ORIGIN.z + VW.SIZE.z - 1), block)


## Paints a straight strip of ground blocks between two points.
static func strip(w: VW, a: Vector2, b: Vector2, width: float, block: int, replace: Array = []) -> void:
	var steps = int(a.distance_to(b) * 2.0) + 1
	var r = ceili(width) + 1
	for i in steps + 1:
		var p = a.lerp(b, float(i) / steps)
		for dx in range(-r, r + 1):
			for dz in range(-r, r + 1):
				var q = Vector2(floorf(p.x) + dx + 0.5, floorf(p.y) + dz + 0.5)
				if q.distance_to(p) > width:
					continue
				var bx = floori(q.x)
				var bz = floori(q.y)
				if replace.is_empty() or replace.has(w.get_block(bx, -1, bz)):
					w.set_block(bx, -1, bz, block)


static func floor_rect(w: VW, x0: int, z0: int, x1: int, z1: int, block: int, y := -1) -> void:
	w.fill(Vector3i(x0, y, z0), Vector3i(x1, y, z1), block)


## Hollow box: walls from y0 to y1 (inclusive) with an optional floor and roof slab.
static func shell(w: VW, a: Vector3i, b: Vector3i, wall: int, floor_block := -1, roof := -1) -> void:
	for y in range(a.y, b.y + 1):
		for x in range(a.x, b.x + 1):
			for z in range(a.z, b.z + 1):
				if x == a.x or x == b.x or z == a.z or z == b.z:
					w.set_block(x, y, z, wall)
	if floor_block >= 0:
		w.fill(Vector3i(a.x, a.y - 1, a.z), Vector3i(b.x, a.y - 1, b.z), floor_block)
	if roof >= 0:
		w.fill(Vector3i(a.x, b.y + 1, a.z), Vector3i(b.x, b.y + 1, b.z), roof)


static func clear(w: VW, a: Vector3i, b: Vector3i) -> void:
	w.fill(a, b, VW.AIR)


## Multi-storey building on footprint a..b (inclusive x/z). Storeys are `floor_h` blocks
## apart, so walkable floors sit at y = 0, floor_h, 2 * floor_h ... and the roof surface
## at floors * floor_h. Interior stair flights alternate west/east walls (3 wide, running
## north from the south interior row) with a hole cut in the slab above each flight.
## opts: wall, column, glass, floor, upper_floor, roof, parapet (-1 = none), stair,
##       floor_h, curtain (all-glass storeys), column_every, roof_stairs,
##       doors: [{side: "n"|"s"|"e"|"w", at: int, width: int, height: int, y: int}]
## Returns {"roof": roof surface y, "flights": [x of each flight's west column]}.
static func building(w: VW, a: Vector2i, b: Vector2i, floors: int, opts: Dictionary = {}) -> Dictionary:
	var fh: int = opts.get("floor_h", 4)
	var wall: int = opts.get("wall", VW.CONCRETE_GREY)
	var column: int = opts.get("column", wall)
	var glass: int = opts.get("glass", VW.GLASS)
	var roof: int = opts.get("roof", VW.CONCRETE_GREY)
	var parapet: int = opts.get("parapet", wall)
	var stair: int = opts.get("stair", VW.CONCRETE_GREY)
	var curtain: bool = opts.get("curtain", false)
	var col_every: int = opts.get("column_every", 4)
	var top = floors * fh - 1
	floor_rect(w, a.x, a.y, b.x, b.y, opts.get("floor", VW.LINOLEUM))
	clear(w, Vector3i(a.x, 0, a.y), Vector3i(b.x, top + 1, b.y))
	for y in range(0, top):
		var level = posmod(y, fh)
		for x in range(a.x, b.x + 1):
			for z in range(a.y, b.y + 1):
				var edge_x = x == a.x or x == b.x
				var edge_z = z == a.y or z == b.y
				if not (edge_x or edge_z):
					continue
				var along = (x - a.x) if edge_z else (z - a.y)
				var block = wall
				if (edge_x and edge_z) or posmod(along, col_every) == 0:
					block = column
				elif level == fh - 1:
					block = wall
				elif curtain or (level >= 1 and posmod(along, 3) != 0):
					block = glass
				w.set_block(x, y, z, block)
	for i in range(1, floors):
		w.fill(Vector3i(a.x + 1, i * fh - 1, a.y + 1), Vector3i(b.x - 1, i * fh - 1, b.y - 1), opts.get("upper_floor", opts.get("floor", VW.LINOLEUM)))
	w.fill(Vector3i(a.x, top, a.y), Vector3i(b.x, top, b.y), roof)
	if parapet >= 0:
		for x in range(a.x, b.x + 1):
			w.set_block(x, top + 1, a.y, parapet)
			w.set_block(x, top + 1, b.y, parapet)
		for z in range(a.y, b.y + 1):
			w.set_block(a.x, top + 1, z, parapet)
			w.set_block(b.x, top + 1, z, parapet)
	for door: Dictionary in opts.get("doors", []):
		var half = floori(int(door.get("width", 3)) / 2.0)
		var at: int = door["at"]
		var y0: int = door.get("y", 0)
		var y1: int = y0 + int(door.get("height", 3)) - 1
		match door["side"]:
			"n": clear(w, Vector3i(at - half, y0, a.y), Vector3i(at + half, y1, a.y))
			"s": clear(w, Vector3i(at - half, y0, b.y), Vector3i(at + half, y1, b.y))
			"w": clear(w, Vector3i(a.x, y0, at - half), Vector3i(a.x, y1, at + half))
			"e": clear(w, Vector3i(b.x, y0, at - half), Vector3i(b.x, y1, at + half))
	var flights: Array[int] = []
	var count = floors - 1 + (1 if opts.get("roof_stairs", false) else 0)
	for i in count:
		var sx = a.x + 1 if i % 2 == 0 else b.x - 3
		var start_z = b.y - 2
		var base = i * fh
		for k in fh:
			w.fill(Vector3i(sx, base, start_z - k), Vector3i(sx + 2, base + k, start_z - k), stair)
		w.fill(Vector3i(sx, (i + 1) * fh - 1, start_z - (fh - 2)), Vector3i(sx + 2, (i + 1) * fh - 1, start_z), VW.AIR)
		flights.append(sx)
	return {"roof": top + 1, "flights": flights}


## A solid staircase climbing `steps` blocks: step k is k blocks tall at distance k.
## `dir` points uphill; `width` blocks wide, extending along the perpendicular axis.
static func stairs(w: VW, x: int, z: int, dir: Vector2i, steps: int, width: int, block: int, base := 0) -> void:
	var side = Vector2i(dir.y, dir.x).abs()
	for k in steps:
		for s in width:
			var px = x + dir.x * k + side.x * s
			var pz = z + dir.y * k + side.y * s
			w.fill(Vector3i(px, base, pz), Vector3i(px, base + k, pz), block)


## Square tiered pyramid (cover + elevated escape route), `tiers` blocks tall.
static func pyramid(w: VW, cx: int, cz: int, tiers: int, block: int, base := 0, top_block := -1) -> void:
	for t in tiers:
		var r = tiers - 1 - t
		var b = top_block if (top_block >= 0 and t == tiers - 1) else block
		w.fill(Vector3i(cx - r, base + t, cz - r), Vector3i(cx + r, base + t, cz + r), b)


# --------------------------------------------------------------- props ---

## Crown-crate stack. y defaults to the column's top surface; pass 0 indoors.
static func crate_stack(w: VW, x: int, z: int, big: bool, y := -999) -> void:
	if y == -999:
		y = w.top_surface(x, z)
	for dx in 2:
		for dz in 2:
			w.set_block(x + dx, y, z + dz, VW.CRATE)
	w.set_block(x, y + 1, z, VW.CRATE)
	if big:
		w.set_block(x + 1, y + 1, z + 1, VW.CRATE)
		w.set_block(x + 2, y, z + 1, VW.CRATE)
		w.set_block(x, y + 2, z, VW.CRATE)


## Bus / van / truck: 3 blocks tall, 3 wide; the roof provides an elevated chase route.
static func bus(w: VW, x: int, z: int, along_x: bool, body: int = VW.WOOL_YELLOW, length := 7, base := 0) -> void:
	for i in length:
		for j in 3:
			var px = x + (i if along_x else j)
			var pz = z + (j if along_x else i)
			var end = i == 0 or i == length - 1
			var wheel = (i == 1 or i == length - 2) and j != 1
			w.set_block(px, base, pz, VW.WOOL_BLACK if wheel else body)
			w.set_block(px, base + 1, pz, body if (end or j == 1) else VW.GLASS)
			w.set_block(px, base + 2, pz, body)


## Parked car: bumpers and hood at height 1, cabin at height 2 (natural steps).
static func car(w: VW, x: int, z: int, along_x: bool, body: int, base := 0) -> void:
	for i in 4:
		for j in 2:
			var px = x + (i if along_x else j)
			var pz = z + (j if along_x else i)
			w.set_block(px, base, pz, VW.WOOL_BLACK if (i == 0 or i == 3) else body)
			if i == 1 or i == 2:
				w.set_block(px, base + 1, pz, VW.GLASS if i == 1 else body)


const CAR_COLORS: Array[int] = [VW.WOOL_RED, VW.WOOL_BLUE, VW.WOOL_WHITE, VW.WOOL_BLACK, VW.WOOL_YELLOW, VW.WOOL_LIME, VW.CONCRETE_BLUE]


## Parking lot: asphalt with yellow bay lines and a random mix of parked cars.
static func parking(w: VW, x0: int, z0: int, x1: int, z1: int, rng: RandomNumberGenerator, fill_rate := 0.6) -> void:
	floor_rect(w, x0, z0, x1, z1, VW.ASPHALT)
	for z in range(z0 + 1, z1 - 3, 7):
		for x in range(x0 + 1, x1 - 1, 3):
			w.set_block(x - 1, -1, z, VW.LINE_YELLOW)
			w.set_block(x - 1, -1, z + 1, VW.LINE_YELLOW)
			w.set_block(x - 1, -1, z + 2, VW.LINE_YELLOW)
			if rng.randf() < fill_rate and x + 1 <= x1:
				car(w, x, z, false, CAR_COLORS[rng.randi_range(0, CAR_COLORS.size() - 1)])


## Water tower on four steel legs; the tank is a high landmark (not a refuge).
static func water_tower(w: VW, cx: int, cz: int, body: int = VW.STEEL) -> void:
	for d in [Vector2i(-2, -2), Vector2i(2, -2), Vector2i(-2, 2), Vector2i(2, 2)]:
		w.fill(Vector3i(cx + d.x, 0, cz + d.y), Vector3i(cx + d.x, 9, cz + d.y), VW.STEEL)
	w.fill(Vector3i(cx - 2, 10, cz - 2), Vector3i(cx + 2, 10, cz + 2), VW.STEEL)
	for y in range(11, 16):
		var r = 2 if y < 15 else 1
		w.fill(Vector3i(cx - r, y, cz - r), Vector3i(cx + r, y, cz + r), body)


## Fence of `block` with sturdier posts every `post_every` blocks along a line.
static func fence(w: VW, a: Vector2i, b: Vector2i, height: int, block: int, post: int, post_every := 6, gaps: Array = []) -> void:
	var delta = b - a
	var n = maxi(absi(delta.x), absi(delta.y))
	var step = Vector2i(signi(delta.x), signi(delta.y))
	for i in n + 1:
		var p = a + step * i
		var skip = false
		for gap: Vector2i in gaps:
			if i >= gap.x and i <= gap.y:
				skip = true
		if skip:
			continue
		var base = w.top_surface(p.x, p.y) if w.get_block(p.x, 0, p.y) != VW.AIR else 0
		var is_post = i % post_every == 0 or i == n
		w.fill(Vector3i(p.x, base, p.y), Vector3i(p.x, base + height - 1 + (1 if is_post else 0), p.y), post if is_post else block)


static func bench(w: VW, x: int, z: int, along_x: bool, length := 3, block := VW.PLANKS) -> void:
	for i in length:
		w.set_block(x + (i if along_x else 0), 0, z + (0 if along_x else i), block)


static func planter(w: VW, cx: int, cz: int, r: int, rng: RandomNumberGenerator, edge := VW.STONE_BRICK, tree := true) -> void:
	for x in range(cx - r, cx + r + 1):
		for z in range(cz - r, cz + r + 1):
			var border = absi(x - cx) == r or absi(z - cz) == r
			w.set_block(x, 0, z, edge if border else VW.GRASS)
			w.set_block(x, -1, z, VW.DIRT)
			if not border and rng.randf() < 0.35:
				w.add_plant(x, 1, z, [Tex.P.TALL_GRASS, Tex.P.POPPY, Tex.P.DANDELION][rng.randi_range(0, 2)])
	if tree:
		oak(w, cx, cz, rng)


# --------------------------------------------------------------- trees ---

static func oak(w: VW, x: int, z: int, rng: RandomNumberGenerator) -> void:
	var y = w.top_surface(x, z)
	var th = rng.randi_range(4, 5)
	for i in th:
		w.set_block(x, y + i, z, VW.LOG)
		w.tree_logs[Vector3i(x, y + i, z)] = true
	w.trees.append({"position": Vector3(x + 0.5, y, z + 0.5), "height": th})
	var top = y + th
	for ly in range(top - 2, top + 2):
		var r = 2 if ly < top else 1
		for dx in range(-r, r + 1):
			for dz in range(-r, r + 1):
				if absi(dx) == r and absi(dz) == r and (r == 1 or rng.randf() < 0.5):
					continue
				if w.get_block(x + dx, ly, z + dz) == VW.AIR:
					w.set_block(x + dx, ly, z + dz, VW.LEAVES)


static func spruce(w: VW, x: int, z: int, rng: RandomNumberGenerator) -> void:
	var y = w.top_surface(x, z)
	var th = rng.randi_range(7, 10)
	for i in th:
		w.set_block(x, y + i, z, VW.LOG)
		w.tree_logs[Vector3i(x, y + i, z)] = true
	w.trees.append({"position": Vector3(x + 0.5, y, z + 0.5), "height": th})
	var radii = [0, 1, 1, 2, 1, 2, 3, 2, 3]
	var ytop = y + th + 1
	for i in radii.size():
		var ly = ytop - i
		if ly <= y + 1:
			break
		var r: int = radii[i]
		for dx in range(-r, r + 1):
			for dz in range(-r, r + 1):
				if r >= 2 and absi(dx) == r and absi(dz) == r:
					continue
				if w.get_block(x + dx, ly, z + dz) == VW.AIR:
					w.set_block(x + dx, ly, z + dz, VW.LEAVES)


## Tall grass and flowers on exposed grass in a rectangle.
static func scatter_plants(w: VW, rng: RandomNumberGenerator, x0: int, z0: int, x1: int, z1: int, density := 0.1) -> void:
	for x in range(x0, x1 + 1):
		for z in range(z0, z1 + 1):
			var y = w.top_surface(x, z)
			if w.get_block(x, y - 1, z) != VW.GRASS:
				continue
			var roll = rng.randf()
			if roll < density * 0.75:
				w.add_plant(x, y, z, Tex.P.TALL_GRASS)
			elif roll < density * 0.88:
				w.add_plant(x, y, z, Tex.P.POPPY)
			elif roll < density:
				w.add_plant(x, y, z, Tex.P.DANDELION)


# ------------------------------------------------------------- markers ---

## Red-light housing on a pole. Returns the stoplight descriptor the props need.
static func stoplight(w: VW, x: int, z: int, face: Vector2i) -> Dictionary:
	var base = w.top_surface(x, z)
	w.fill(Vector3i(x, base, z), Vector3i(x, base + 3, z), VW.WOOL_BLACK)
	var side = Vector2i(absi(face.y), absi(face.x))
	w.fill(Vector3i(x - side.x, base + 4, z - side.y), Vector3i(x + side.x, base + 8, z + side.y), VW.WOOL_BLACK)
	return {"x": x, "z": z, "base": base, "face": face}


## Giant 2x-scale block letters. `along` runs left to right, `back` is the outline offset.
static func word(w: VW, text: String, color: int, start: Vector3i, along: Vector3i, back: Vector3i, outline := VW.WOOL_BLACK) -> void:
	var cursor = 0
	for ch in text:
		var glyph: Array = FONT.get(ch, FONT[" "])
		for r in glyph.size():
			var line: String = glyph[r]
			for c in line.length():
				if line[c] != "1":
					continue
				for sy in 2:
					for sx in 2:
						var p = start + along * (cursor + c * 2 + sx) + Vector3i(0, (6 - r) * 2 + sy, 0)
						w.set_block(p.x, p.y, p.z, color)
						var q = p + back
						if outline >= 0:
							w.set_block(q.x, q.y, q.z, outline)
		cursor += 12


static func word_width(text: String) -> int:
	return text.length() * 12 - 2
