extends RefCounted
## IRON GATE PRISON: a walled desert prison at sunset. A gravel yard (court, weights,
## control tower with the bell) is ringed by two-tier cell blocks with barred cells and
## catwalks, a mess hall, a laundry, a garden and workshop. The 3-thick perimeter wall has
## a walkway, corner guard towers with sweeping searchlights, and gates to the desert
## outskirts: a bus depot, checkpoint, cacti, rocks and the outer fence.

const VW = preload("res://src/world/voxel_world.gd")
const Tex = preload("res://src/world/voxel_textures.gd")
const Kit = preload("res://src/world/map_kit.gd")

const WALL_IN := 57 ## Inner face of the perimeter wall (Chebyshev distance).
const WALL_OUT := 59
const WALL_TOP := 5 ## Top wall block; the walkway surface is WALL_TOP + 1.
const TOWERS: Array[Vector2i] = [Vector2i(-58, -58), Vector2i(58, -58), Vector2i(-58, 58), Vector2i(58, 58)]


static func generate(w: VW) -> Dictionary:
	var rng = RandomNumberGenerator.new()
	rng.seed = 4242
	Kit.ground(w, VW.SAND)
	_grounds(w)
	_yard(w)
	_cell_block(w, -1)
	_cell_block(w, 1)
	_mess_hall(w)
	_laundry(w)
	_corners(w, rng)
	_wall(w)
	_outskirts(w, rng)
	var stoplight = Kit.stoplight(w, 19, 0, Vector2i(-1, 0))
	for p in [Vector2i(-19, 19), Vector2i(19, -19), Vector2i(-30, -54), Vector2i(30, 54), Vector2i(0, 66), Vector2i(-66, 0), Vector2i(66, -20)]:
		w.set_block(p.x, 0, p.y, VW.IRON)
		w.add_fire(p.x, 1, p.y)
	return {
		"stoplight": stoplight,
		"bell_pos": Vector3(-14.5, 15.0, -14.5),
		"player_spawn": Vector3(-3.5, 0.0, 8.5),
		"showcase": Vector3(6.5, 0.02, -12.0), "showcase_yaw": PI,
		"menu_loop": {"center": Vector3(13.5, 0.0, -15.0), "radius": Vector2(4.0, 2.5)},
		"sign": {"text": "IRON GATE PRISON", "position": Vector3(0.5, 9.4, -25.2), "color": "#ffd9a8", "outline": "#2a1608"},
		"board": {"position": Vector3(8.5, 2.2, -24.85), "frame": "#3a3f47", "slate": "#1d2a22"},
		"flag": Vector3(-17.5, 5.0, -17.5),
		"cones": [Vector2(2.5, 54.5), Vector2(-2.5, 54.5), Vector2(4.5, 63.5), Vector2(-4.5, 63.5)],
		"puddles": [Vector3(-8, 0, 2), Vector3(10, 0, -4), Vector3(-40, 0, 30)],
		"safe_spots": [Vector3(0.5, 3.0, 0.5), Vector3(-13.5, 5.0, -12.5), Vector3(0.5, 4.0, -38.5), Vector3(0.5, 4.0, 38.5), Vector3(-38.5, 6.0, 0.5), Vector3(38.5, 6.0, 0.5), Vector3(0.5, 6.0, -58.0), Vector3(-58.0, 6.0, 0.5), Vector3(44.5, 3.0, -48.5), Vector3(8.5, 3.0, 72.5)],
		"bunting": [],
		"nets": [],
		"districts": [
			{"name": "THE YARD", "position": Vector3(0, 0, 0), "color": Color("#ffd166")},
			{"name": "BLOCK A", "position": Vector3(0, 0, -38), "color": Color("#ff8a3d")},
			{"name": "BLOCK B", "position": Vector3(0, 0, 38), "color": Color("#ff8a3d")},
			{"name": "MESS HALL", "position": Vector3(-38, 0, 0), "color": Color("#7dff9a")},
			{"name": "LAUNDRY", "position": Vector3(38, 0, 0), "color": Color("#5ce1ff")},
		],
	}


## Sweeping tower searchlights, wall signs, a court hoop and the mess hall menu.
static func dress(p: Node3D) -> void:
	for i in TOWERS.size():
		var t = TOWERS[i]
		var head = Node3D.new()
		head.position = Vector3(t.x + 0.5, 11.2, t.y + 0.5)
		p.add_child(head)
		p.box(Vector3(0.9, 0.7, 1.1), Vector3.ZERO, p.flat_mat(Color("#2b2f3a"), 0.0, 0.4), Vector3.ZERO, false, head)
		p.light_panel(Vector3(0.7, 0.55, 0.06), Vector3(0, 0, 0.56), Color("#fff6d8"), 5.0, head)
		var beam = SpotLight3D.new()
		beam.light_color = Color("#fff1c4")
		beam.light_energy = 7.0
		beam.spot_range = 85.0
		beam.spot_angle = 11.0
		beam.spot_attenuation = 0.6
		beam.shadow_enabled = false
		beam.rotation.y = PI
		beam.position.z = 0.6
		head.add_child(beam)
		var aim = atan2(-t.x, -t.y)
		var phase = i * 1.7
		p.animate(func(clock: float, _delta: float) -> void:
			head.rotation = Vector3(0.3 + sin(clock * 0.37 + phase) * 0.08, aim + sin(clock * 0.45 + phase) * 0.7, 0.0))
	p.facing_label("BLOCK A", Vector3(-15.5, 5.0, -24.9), 0.0, Color("#ffb070"), 0.014)
	p.facing_label("BLOCK B", Vector3(-15.5, 5.0, 25.9), PI, Color("#ffb070"), 0.014)
	p.facing_label("MESS HALL", Vector3(-24.9, 4.2, 6.5), PI / 2.0, Color("#7dff9a"), 0.012)
	p.facing_label("LAUNDRY", Vector3(25.9, 4.2, -6.5), -PI / 2.0, Color("#5ce1ff"), 0.012)
	p.facing_label("NO RUNNING", Vector3(-40.0, 3.0, -14.9), 0.0, Color("#ff5a4e"), 0.01)
	var orange: StandardMaterial3D = p.flat_mat(Color("#ff6a1a"), 0.0, 0.35)
	p.box(Vector3(2.6, 1.8, 0.14), Vector3(12.5, 4.4, 18.75), p.flat_mat(Color("#d9dde3"), 0.0, 0.5))
	var rim = MeshInstance3D.new()
	var torus = TorusMesh.new()
	torus.inner_radius = 0.3
	torus.outer_radius = 0.37
	rim.mesh = torus
	rim.material_override = orange
	rim.position = Vector3(12.5, 3.6, 18.1)
	p.add_child(rim)
	# Siren lamp on the control tower that spins while a rule is about to change.
	var siren: MeshInstance3D = p.light_panel(Vector3(0.5, 0.35, 0.5), Vector3(-14.5, 16.4, -14.5), Color("#ff3344"), 1.0)
	var siren_mat = siren.material_override as StandardMaterial3D
	p.animate(func(clock: float, _delta: float) -> void:
		var warn: bool = p.g.preview_announced
		siren.rotation.y = clock * (8.0 if warn else 1.5)
		siren_mat.emission_energy_multiplier = (4.0 + sin(clock * 12.0) * 2.0) if warn else 0.8)

	preload("res://src/world/arena_dressing.gd").build(p, "prison")


# ------------------------------------------------------------- grounds ---

static func _grounds(w: VW) -> void:
	var noise = FastNoiseLite.new()
	noise.seed = 51
	noise.frequency = 0.08
	for x in range(-79, 80):
		for z in range(-79, 80):
			var m = maxi(absi(x), absi(z))
			if m < WALL_IN:
				w.set_block(x, -1, z, VW.GRAVEL if noise.get_noise_2d(x, z) > -0.25 else VW.COBBLE)
			elif m > WALL_OUT and noise.get_noise_2d(x * 0.5, z * 0.5) > 0.35:
				w.set_block(x, -1, z, VW.GRAVEL)
	# Concrete walks linking every building to the yard.
	for seg in [[Vector2(0, -25), Vector2(0, 25)], [Vector2(-25, 0), Vector2(25, 0)], [Vector2(0, 50), Vector2(0, 58)], [Vector2(0, -50), Vector2(0, -58)]]:
		Kit.strip(w, seg[0], seg[1], 2.4, VW.CONCRETE_GREY)


static func _yard(w: VW) -> void:
	# Half court with lines and a hoop pole.
	Kit.floor_rect(w, 6, 6, 18, 18, VW.CONCRETE_GREY)
	for x in range(6, 19):
		w.set_block(x, -1, 6, VW.CONCRETE_WHITE)
	for z in range(6, 19):
		w.set_block(6, -1, z, VW.CONCRETE_WHITE)
		w.set_block(18, -1, z, VW.CONCRETE_WHITE)
	for x in range(10, 15):
		w.set_block(x, -1, 13, VW.CONCRETE_WHITE)
	w.fill(Vector3i(12, 0, 19), Vector3i(12, 3, 19), VW.IRON)
	# Weights corner: benches and racks.
	for b in [Vector2i(-16, 8), Vector2i(-12, 8), Vector2i(-16, 12), Vector2i(-12, 12)]:
		w.fill(Vector3i(b.x, 0, b.y), Vector3i(b.x + 2, 0, b.y), VW.STEEL)
		w.set_block(b.x, 1, b.y, VW.IRON)
		w.set_block(b.x + 2, 1, b.y, VW.IRON)
	w.fill(Vector3i(-17, 0, 15), Vector3i(-11, 1, 15), VW.IRON)
	# Bleachers facing the court.
	for t in 3:
		w.fill(Vector3i(20 - t, 0, 6), Vector3i(20 - t, 2 - t, 18), VW.PLANKS)
	# Central workout platform (elevated chase route).
	Kit.pyramid(w, 0, 0, 3, VW.CONCRETE_GREY, 0, VW.STEEL)
	# Steel picnic tables.
	for t in [Vector2i(-8, -8), Vector2i(6, -8), Vector2i(-8, 4)]:
		w.fill(Vector3i(t.x, 0, t.y), Vector3i(t.x + 2, 0, t.y + 1), VW.STEEL)
	# Control tower: stepped base, window band, bell frame on top.
	w.fill(Vector3i(-18, 0, -18), Vector3i(-12, 4, -12), VW.STONE_BRICK)
	Kit.stairs(w, -16, -7, Vector2i(0, -1), 5, 2, VW.STONE_BRICK)
	w.fill(Vector3i(-16, 5, -16), Vector3i(-14, 11, -14), VW.STONE_BRICK)
	for y in [9, 10]:
		for d in [Vector2i(-15, -16), Vector2i(-15, -14), Vector2i(-16, -15), Vector2i(-14, -15)]:
			w.set_block(d.x, y, d.y, VW.GLASS)
	for d in [Vector2i(-16, -16), Vector2i(-14, -16), Vector2i(-16, -14), Vector2i(-14, -14)]:
		w.fill(Vector3i(d.x, 12, d.y), Vector3i(d.x, 14, d.y), VW.STEEL)
	w.fill(Vector3i(-16, 15, -16), Vector3i(-14, 15, -14), VW.STEEL)


# ---------------------------------------------------------- cell block ---

## Two-tier cell block. s = -1 builds Block A (north), s = 1 Block B (south); local
## depth d runs from the yard wall (26) to the outer wall (50).
static func _cell_block(w: VW, s: int) -> void:
	var zw = func(d: int) -> int: return s * d
	var x0 = -30
	var x1 = 30
	Kit.floor_rect(w, x0, zw.call(26), x1, zw.call(50), VW.CONCRETE_GREY)
	for x in range(x0, x1 + 1):
		for d in range(26, 51):
			var z: int = zw.call(d)
			var edge = x == x0 or x == x1 or d == 26 or d == 50
			if not edge:
				continue
			var long_side = d == 26 or d == 50
			var corner = long_side and (x == x0 or x == x1)
			var along = x if long_side else d
			for y in 8:
				var slit = (y == 1 or y == 5) and posmod(along, 4) == 2 and not corner
				w.set_block(x, y, z, VW.GLASS if slit else VW.CONCRETE_GREY)
	# Roof with an atrium skylight over the corridor.
	w.fill(Vector3i(x0, 7, zw.call(26)), Vector3i(x1, 7, zw.call(50)), VW.CONCRETE_GREY)
	w.fill(Vector3i(x0 + 4, 7, zw.call(35)), Vector3i(x1 - 4, 7, zw.call(41)), VW.GLASS)
	# Cell rows: outer row at depth 46..49 (bars at 45), yard row at 27..30 (bars at 31).
	for row: Array in [[46, 49, 45], [27, 30, 31]]:
		for tier: int in [0, 4]:
			for x in range(x0 + 1, x1):
				var divider = posmod(x - x0, 5) == 0
				var hall = absi(x) <= 4
				for d in range(row[0], row[1] + 1):
					for y in range(tier, tier + 3):
						if hall:
							continue
						if divider:
							w.set_block(x, y, zw.call(d), VW.CONCRETE_GREY)
				if hall:
					continue
				var door = posmod(x - x0, 5) == 3
				for y in range(tier, tier + 3):
					var open_door: bool = door and y < tier + 2
					if not divider and not open_door:
						w.set_block(x, y, zw.call(row[2]), VW.BARS)
					elif divider:
						w.set_block(x, y, zw.call(row[2]), VW.STEEL)
				# Bunk and toilet inside each cell.
				if posmod(x - x0, 5) == 1:
					var bunk_d: int = row[1] if row[0] == 46 else row[0]
					w.set_block(x, tier, zw.call(bunk_d), VW.WOOL_WHITE)
					w.set_block(x + 1, tier, zw.call(bunk_d), VW.WOOL_WHITE)
				if posmod(x - x0, 5) == 4:
					var loo_d: int = row[1] if row[0] == 46 else row[0]
					w.set_block(x, tier, zw.call(loo_d), VW.IRON)
	# Upper tier floors with catwalks and barred railings.
	w.fill(Vector3i(x0 + 1, 3, zw.call(43)), Vector3i(x1 - 1, 3, zw.call(49)), VW.STEEL)
	w.fill(Vector3i(x0 + 1, 3, zw.call(27)), Vector3i(x1 - 1, 3, zw.call(33)), VW.STEEL)
	for x in range(x0 + 1, x1):
		if absi(x) > 1 and x > x0 + 2 and x < x1 - 2:
			w.set_block(x, 4, zw.call(42), VW.BARS)
			w.set_block(x, 4, zw.call(34), VW.BARS)
	# Bridge across the atrium.
	w.fill(Vector3i(-1, 3, zw.call(34)), Vector3i(1, 3, zw.call(42)), VW.STEEL)
	# Stairs from the corridor up to each catwalk.
	Kit.stairs(w, x0 + 1, zw.call(37), Vector2i(0, s), 4, 2, VW.STEEL)
	w.fill(Vector3i(x0 + 1, 3, zw.call(41)), Vector3i(x0 + 2, 3, zw.call(42)), VW.STEEL)
	Kit.stairs(w, x1 - 2, zw.call(39), Vector2i(0, -s), 4, 2, VW.STEEL)
	w.fill(Vector3i(x1 - 2, 3, zw.call(35)), Vector3i(x1 - 1, 3, zw.call(34)), VW.STEEL)
	# Doors: yard side and both ends; Block B also opens to the south gate.
	Kit.clear(w, Vector3i(-2, 0, zw.call(26)), Vector3i(2, 2, zw.call(26)))
	Kit.clear(w, Vector3i(x0, 0, zw.call(37)), Vector3i(x0, 2, zw.call(39)))
	Kit.clear(w, Vector3i(x1, 0, zw.call(37)), Vector3i(x1, 2, zw.call(39)))
	Kit.clear(w, Vector3i(-2, 0, zw.call(50)), Vector3i(2, 2, zw.call(50)))


# ------------------------------------------------------------ services ---

static func _mess_hall(w: VW) -> void:
	Kit.building(w, Vector2i(-50, -16), Vector2i(-26, 16), 1, {
		"wall": VW.CONCRETE_GREY, "column": VW.STONE_BRICK, "floor": VW.LINOLEUM, "floor_h": 6, "roof_stairs": true,
		"doors": [{"side": "e", "at": 0, "width": 5}, {"side": "n", "at": -38}, {"side": "s", "at": -38}],
	})
	for z in [-12, -7, 5, 10]:
		w.fill(Vector3i(-44, 0, z), Vector3i(-30, 0, z), VW.PLANKS)
	w.fill(Vector3i(-47, 0, -6), Vector3i(-47, 0, 6), VW.STEEL)
	for z in range(-6, 7, 3):
		w.fill(Vector3i(-49, 0, z), Vector3i(-49, 1, z), VW.IRON)


static func _laundry(w: VW) -> void:
	Kit.building(w, Vector2i(26, -16), Vector2i(50, 16), 1, {
		"wall": VW.BRICK, "column": VW.STONE_BRICK, "floor": VW.LINOLEUM, "floor_h": 6, "roof_stairs": true,
		"doors": [{"side": "w", "at": 0, "width": 5}, {"side": "n", "at": 38}],
	})
	for x in range(31, 48, 4):
		for z in [-14, 13]:
			w.fill(Vector3i(x, 0, z), Vector3i(x + 1, 1, z + 1), VW.IRON)
			var front: int = z + 1 if z < 0 else z
			w.set_block(x, 1, front, VW.GLASS)
	for c in [Vector2i(34, -4), Vector2i(42, 4)]:
		Kit.crate_stack(w, c.x, c.y, false, 0)
	w.fill(Vector3i(36, 0, -1), Vector3i(44, 0, 1), VW.PLANKS)


static func _corners(w: VW, rng: RandomNumberGenerator) -> void:
	# Garden plots (south-west) with a greenhouse.
	for z in range(28, 52, 3):
		Kit.floor_rect(w, -54, z, -36, z, VW.DIRT)
		for x in range(-54, -35, 2):
			w.add_plant(x, 0, z, [Tex.P.TALL_GRASS, Tex.P.POPPY, Tex.P.DANDELION][rng.randi_range(0, 2)])
	Kit.building(w, Vector2i(-54, -54), Vector2i(-36, -36), 1, {
		"wall": VW.STONE_BRICK, "column": VW.DARK_STONE, "floor": VW.PLANKS, "floor_h": 5, "roof_stairs": true,
		"doors": [{"side": "e", "at": -45}, {"side": "s", "at": -45}],
	})
	for c in [[-50, -50, true], [-42, -48, false], [-48, -42, false]]:
		Kit.crate_stack(w, c[0], c[1], c[2], 0)
	w.fill(Vector3i(-45, 0, -44), Vector3i(-40, 0, -44), VW.PLANKS)
	# Infirmary (south-east) and a water tower (north-east).
	Kit.building(w, Vector2i(36, 30), Vector2i(54, 50), 1, {
		"wall": VW.CONCRETE_WHITE, "column": VW.CONCRETE_GREY, "floor": VW.LINOLEUM, "floor_h": 5, "roof_stairs": true,
		"doors": [{"side": "w", "at": 40}, {"side": "n", "at": 45}],
	})
	for z in [34, 38, 42, 46]:
		w.fill(Vector3i(46, 0, z), Vector3i(48, 0, z), VW.WOOL_WHITE)
	Kit.water_tower(w, 44, -44, VW.IRON)
	w.fill(Vector3i(40, 0, -48), Vector3i(48, 2, -48), VW.CRATE)
	Kit.stairs(w, 44, -51, Vector2i(0, 1), 3, 2, VW.PLANKS)
	# Greenhouse beside the garden.
	Kit.building(w, Vector2i(-34, 52), Vector2i(-24, 55), 1, {"wall": VW.GLASS, "column": VW.STEEL, "curtain": true, "floor": VW.DIRT, "roof": VW.GLASS, "parapet": -1, "doors": [{"side": "e", "at": 53}]})


# ---------------------------------------------------------------- wall ---

static func _wall(w: VW) -> void:
	for x in range(-WALL_OUT, WALL_OUT + 1):
		for z in range(-WALL_OUT, WALL_OUT + 1):
			var m = maxi(absi(x), absi(z))
			if m < WALL_IN:
				continue
			w.fill(Vector3i(x, 0, z), Vector3i(x, WALL_TOP, z), VW.STONE_BRICK)
			w.set_block(x, 0, z, VW.DARK_STONE)
			var along = x if absi(z) >= absi(x) else z
			if m == WALL_OUT and posmod(along, 2) == 0:
				w.set_block(x, WALL_TOP + 1, z, VW.STONE_BRICK)
	# Gates (south main gate, north service gate, east sally port).
	Kit.clear(w, Vector3i(-3, 0, WALL_IN), Vector3i(3, 3, WALL_OUT))
	Kit.clear(w, Vector3i(-2, 0, -WALL_OUT), Vector3i(2, 2, -WALL_IN))
	Kit.clear(w, Vector3i(WALL_IN, 0, -1), Vector3i(WALL_OUT, 2, 1))
	for x in range(-3, 4):
		w.set_block(x, 3, WALL_OUT, VW.BARS)
	# Stairs up to the walkway on every side.
	Kit.stairs(w, 20, -51, Vector2i(0, -1), 6, 2, VW.STONE_BRICK)
	Kit.stairs(w, -21, 51, Vector2i(0, 1), 6, 2, VW.STONE_BRICK)
	Kit.stairs(w, 51, 20, Vector2i(1, 0), 6, 2, VW.STONE_BRICK)
	Kit.stairs(w, -51, -21, Vector2i(-1, 0), 6, 2, VW.STONE_BRICK)
	# Corner guard towers: solid to y 8 with a railed platform and roof.
	for t in TOWERS:
		w.fill(Vector3i(t.x - 2, 0, t.y - 2), Vector3i(t.x + 2, 8, t.y + 2), VW.STONE_BRICK)
		for dx in range(-2, 3):
			for dz in range(-2, 3):
				if absi(dx) == 2 or absi(dz) == 2:
					if (absi(dx) == 2 and absi(dz) == 2):
						w.fill(Vector3i(t.x + dx, 9, t.y + dz), Vector3i(t.x + dx, 11, t.y + dz), VW.STEEL)
					elif dx != 0 and dz != 0:
						w.set_block(t.x + dx, 9, t.y + dz, VW.BARS)
		w.fill(Vector3i(t.x - 2, 12, t.y - 2), Vector3i(t.x + 2, 12, t.y + 2), VW.STEEL)
		# Steps from both walkways up onto the tower.
		var sx = signi(t.x)
		var sz = signi(t.y)
		Kit.stairs(w, t.x - sx * 5, t.y + sz * 0 - (1 if sz > 0 else 0), Vector2i(sx, 0), 3, 2, VW.STONE_BRICK, WALL_TOP + 1)
		Kit.stairs(w, t.x - (1 if sx > 0 else 0), t.y - sz * 5, Vector2i(0, sz), 3, 2, VW.STONE_BRICK, WALL_TOP + 1)


# ----------------------------------------------------------- outskirts ---

static func _outskirts(w: VW, rng: RandomNumberGenerator) -> void:
	# Perimeter road and outer fence.
	for x in range(-77, 78):
		for z in range(-77, 78):
			var m = maxi(absi(x), absi(z))
			if m >= 66 and m <= 69:
				w.set_block(x, -1, z, VW.ASPHALT)
	for line in [[Vector2i(-79, -79), Vector2i(79, -79)], [Vector2i(-79, 79), Vector2i(79, 79)], [Vector2i(-79, -79), Vector2i(-79, 79)], [Vector2i(79, -79), Vector2i(79, 79)]]:
		Kit.fence(w, line[0], line[1], 4, VW.FENCE, VW.STEEL, 5)
	# Bus depot and checkpoint outside the main gate.
	Kit.strip(w, Vector2(0, 59), Vector2(0, 66), 3.4, VW.ASPHALT)
	Kit.bus(w, -12, 71, true, VW.WOOL_ORANGE, 8)
	Kit.bus(w, 5, 71, true, VW.WOOL_WHITE, 7)
	Kit.building(w, Vector2i(8, 61), Vector2i(13, 65), 1, {"wall": VW.CONCRETE_WHITE, "column": VW.STEEL, "floor": VW.LINOLEUM, "roof": VW.HAZARD, "parapet": -1, "doors": [{"side": "w", "at": 63}]})
	w.fill(Vector3i(-6, 0, 61), Vector3i(-6, 0, 64), VW.HAZARD)
	# Cacti and boulders scattered over the desert strip.
	for i in 70:
		var x = rng.randi_range(-76, 76)
		var z = rng.randi_range(-76, 76)
		var m = maxi(absi(x), absi(z))
		if m < 61 or (m >= 65 and m <= 70) or w.get_block(x, 0, z) != VW.AIR:
			continue
		if rng.randf() < 0.6:
			var h = rng.randi_range(2, 4)
			w.fill(Vector3i(x, 0, z), Vector3i(x, h - 1, z), VW.TURF_DARK)
			if h >= 3:
				var arm = Vector2i(1, 0) if rng.randf() < 0.5 else Vector2i(0, 1)
				w.set_block(x + arm.x, 1, z + arm.y, VW.TURF_DARK)
				w.set_block(x + arm.x, 2, z + arm.y, VW.TURF_DARK)
		else:
			w.fill(Vector3i(x, 0, z), Vector3i(x + 1, rng.randi_range(0, 1), z + 1), VW.STONE if rng.randf() < 0.6 else VW.DARK_STONE)
