extends RefCounted
## OFFICE PARK: a corporate campus. A marble plaza with a gold sculpture sits between
## a three-storey glass HQ (cubicle floors, roof helipad, bell on the roof), a two-deck
## parking garage, a glass cafe in the park, an amphitheater, lab and gym, and an outer
## ring of roads, parking lots, a warehouse with loading docks, annex offices and a
## solar farm inside a chain-link fence.

const VW = preload("res://src/world/voxel_world.gd")
const Tex = preload("res://src/world/voxel_textures.gd")
const Kit = preload("res://src/world/map_kit.gd")

const HQ_MIN := Vector2i(-15, -40)
const HQ_MAX := Vector2i(15, -18)


static func generate(w: VW) -> Dictionary:
	var rng = RandomNumberGenerator.new()
	rng.seed = 7311
	Kit.ground(w, VW.GRASS)
	_roads(w)
	_plaza(w, rng)
	_hq(w)
	_garage(w, rng)
	_park(w, rng)
	_campus(w)
	_outer(w, rng)
	var stoplight = Kit.stoplight(w, 13, 13, Vector2i(0, -1))
	for p in [Vector2i(-60, 10), Vector2i(60, -10), Vector2i(-46, 60), Vector2i(34, -60)]:
		w.set_block(p.x, 0, p.y, VW.IRON)
		w.add_fire(p.x, 1, p.y)
	Kit.scatter_plants(w, rng, -77, -77, 77, 77, 0.05)
	return {
		"stoplight": stoplight,
		"bell_pos": Vector3(0.5, 15.0, -20.5),
		"player_spawn": Vector3(-3.5, 0.0, 8.5),
		"showcase": Vector3(4.5, 0.02, -9.5), "showcase_yaw": PI,
		"menu_loop": {"center": Vector3(12.5, 0.0, -13.5), "radius": Vector2(4.5, 2.5)},
		"sign": {"text": "LAST BELL INC.", "position": Vector3(0.5, 13.6, -16.85), "color": "#e6f6ff", "outline": "#0f2236"},
		"board": {"position": Vector3(-8.5, 1.8, -16.85), "frame": "#2b2f3a", "slate": "#10202e"},
		"flag": Vector3(-13.5, 12.0, -38.5),
		"cones": [Vector2(20.5, 18.5), Vector2(22.5, 18.5), Vector2(-17.5, -16.5), Vector2(3.5, 42.5), Vector2(-3.5, 42.5), Vector2(44.5, 3.5)],
		"puddles": [Vector3(-6, 0, 16), Vector3(46, 0, 20), Vector3(-46, 0, -20), Vector3(20, 0, 46)],
		"safe_spots": [Vector3(0.5, 3.0, 0.5), Vector3(-6.5, 4.0, -26.5), Vector3(30.5, 4.0, -0.5), Vector3(30.5, 8.0, 6.5), Vector3(-31.0, 5.0, 0.5), Vector3(0.5, 5.0, 32.5), Vector3(30.5, 7.0, 29.5), Vector3(-30.5, 8.0, 29.5), Vector3(0.5, 1.0, -55.0)],
		"bunting": [[Vector3(-12, 3.6, 12.5), Vector3(12, 3.6, 12.5)]],
		"nets": [],
		"districts": [
			{"name": "PLAZA", "position": Vector3(0, 0, 0), "color": Color("#ffd166")},
			{"name": "HQ TOWER", "position": Vector3(0, 4, -29), "color": Color("#4ee6ff")},
			{"name": "GARAGE", "position": Vector3(30, 4, 0), "color": Color("#b693ff")},
			{"name": "PARK CAFE", "position": Vector3(-30, 0, 0), "color": Color("#7dff9a")},
			{"name": "CAMPUS", "position": Vector3(0, 0, 30), "color": Color("#ffb52e")},
		],
	}


## Neon logo on the HQ, garage signage, lamp posts, monitors and a rooftop beacon.
static func dress(p: Node3D) -> void:
	var logo: Label3D = p.facing_label("HQ", Vector3(0.5, 6.0, -16.9), 0.0, Color("#4ee6ff"), 0.03)
	logo.outline_modulate = Color("#0b2a3a")
	p.facing_label("P  PARKING", Vector3(19.9, 5.6, 0.5), -PI / 2.0, Color("#ffd166"), 0.014)
	p.facing_label("CAFE", Vector3(-25.9, 3.0, 0.5), PI / 2.0, Color("#ff9ad5"), 0.014)
	p.facing_label("GYM", Vector3(30.5, 5.0, 19.9), PI, Color("#7dff9a"), 0.014)
	p.facing_label("R&D LAB", Vector3(-30.5, 6.0, 19.9), PI, Color("#9be7ff"), 0.012)
	p.facing_label("WAREHOUSE", Vector3(0.5, 4.6, -55.85), 0.0, Color("#ffb52e"), 0.016)
	var post_mat: StandardMaterial3D = p.flat_mat(Color("#2b2f3a"), 0.0, 0.35)
	for at in [Vector2(-11.5, -11.5), Vector2(-11.5, 12.5), Vector2(12.5, 12.5), Vector2(-3.5, -14.5), Vector2(4.5, -14.5)]:
		p.box(Vector3(0.14, 3.6, 0.14), Vector3(at.x, 1.8, at.y), post_mat, Vector3.ZERO, true)
		p.light_panel(Vector3(0.7, 0.18, 0.7), Vector3(at.x, 3.65, at.y), Color("#fff1c9"), 2.2)
	# Dual monitors on every cubicle desk.
	var screen_mat: StandardMaterial3D = p.flat_mat(Color("#3a8bd8"), 1.6, 0.3)
	for floor_y in [4.0, 8.0]:
		for cx in [-9, -4, 4, 9]:
			for cz in [-37, -33, -25]:
				p.box(Vector3(0.9, 0.55, 0.06), Vector3(cx + 0.5, floor_y + 1.3, cz + 0.2), screen_mat)
	# Blinking aviation beacon on the HQ antenna.
	var beacon: MeshInstance3D = p.light_panel(Vector3(0.4, 0.4, 0.4), Vector3(12.5, 21.2, -36.5), Color("#ff3344"), 3.0)
	var beacon_mat = beacon.material_override as StandardMaterial3D
	p.animate(func(clock: float, _delta: float) -> void:
		beacon_mat.emission_energy_multiplier = 6.0 if fmod(clock, 1.6) < 0.25 else 0.4)

	preload("res://src/world/arena_dressing.gd").build(p, "office")


# --------------------------------------------------------------- roads ---

static func _roads(w: VW) -> void:
	for x in range(-77, 78):
		for z in range(-77, 78):
			var ax = absi(x)
			var az = absi(z)
			var m = maxi(ax, az)
			var along = x if az >= ax else z
			var block = -1
			if m >= 44 and m <= 48:
				block = VW.LINE_YELLOW if m == 46 and posmod(along, 6) < 3 else VW.ASPHALT
			elif m == 42 or m == 43 or m == 49 or m == 50:
				block = VW.CONCRETE_GREY
			elif ax <= 2 or az <= 2:
				var lane = ax if ax <= 2 else az
				var run = z if ax <= 2 else x
				block = VW.LINE_YELLOW if lane == 0 and posmod(run, 6) < 3 else VW.ASPHALT
			elif ax <= 4 or az <= 4:
				block = VW.CONCRETE_GREY
			if block >= 0:
				w.set_block(x, -1, z, block)
	# Perimeter chain-link with steel posts.
	for line in [[Vector2i(-79, -79), Vector2i(79, -79)], [Vector2i(-79, 79), Vector2i(79, 79)], [Vector2i(-79, -79), Vector2i(-79, 79)], [Vector2i(79, -79), Vector2i(79, 79)]]:
		Kit.fence(w, line[0], line[1], 3, VW.FENCE, VW.STEEL, 6)


static func _plaza(w: VW, rng: RandomNumberGenerator) -> void:
	for x in range(-12, 13):
		for z in range(-12, 13):
			var m = maxi(absi(x), absi(z))
			var block = VW.MARBLE
			if m == 12:
				block = VW.CONCRETE_WHITE
			elif absi(x) + absi(z) == 8 or absi(x) + absi(z) == 9:
				block = VW.DARK_STONE
			w.set_block(x, -1, z, block)
	# Marble walk up to the HQ doors.
	Kit.floor_rect(w, -4, -17, 4, -13, VW.MARBLE)
	# Stepped sculpture crowned with gold.
	Kit.pyramid(w, 0, 0, 3, VW.MARBLE, 0, VW.GOLD)
	for c in [Vector2i(-9, 9), Vector2i(9, 9)]:
		Kit.planter(w, c.x, c.y, 2, rng, VW.MARBLE)
	for b in [[-7, -7, true], [5, -7, true], [-10, -2, false], [10, -2, false], [-2, 10, true]]:
		Kit.bench(w, b[0], b[1], b[2], 3, VW.STEEL)


# ------------------------------------------------------------------ HQ ---

static func _hq(w: VW) -> void:
	var a = HQ_MIN
	var b = HQ_MAX
	Kit.building(w, a, b, 3, {
		"wall": VW.STEEL, "column": VW.STEEL, "curtain": true, "floor": VW.MARBLE, "upper_floor": VW.CARPET,
		"roof": VW.CONCRETE_GREY, "parapet": VW.STEEL, "stair": VW.MARBLE, "roof_stairs": true,
		"doors": [{"side": "s", "at": 0, "width": 7}, {"side": "w", "at": -29}, {"side": "e", "at": -29}, {"side": "n", "at": 0}],
	})
	# Lobby: reception desk, lift core and water coolers.
	w.fill(Vector3i(-5, 0, -24), Vector3i(5, 0, -24), VW.MARBLE)
	w.fill(Vector3i(-5, 0, -23), Vector3i(-5, 0, -22), VW.MARBLE)
	w.fill(Vector3i(5, 0, -23), Vector3i(5, 0, -22), VW.MARBLE)
	w.fill(Vector3i(-2, 0, -32), Vector3i(2, 10, -28), VW.STEEL)
	for d in [-1, 1]:
		w.fill(Vector3i(d * 3, 0, -30), Vector3i(d * 3, 2, -30), VW.CONCRETE_WHITE)
	# Cubicle clusters on both upper floors.
	for base in [4, 8]:
		for cx in [-9, -4, 4, 9]:
			for cz in [-37, -33, -25]:
				w.fill(Vector3i(cx - 1, base, cz), Vector3i(cx + 1, base, cz), VW.PLANKS)
				w.fill(Vector3i(cx - 2, base, cz - 1), Vector3i(cx + 2, base + 1, cz - 1), VW.DRYWALL)
				w.fill(Vector3i(cx - 2, base, cz), Vector3i(cx - 2, base + 1, cz + 1), VW.DRYWALL)
				w.fill(Vector3i(cx + 2, base, cz), Vector3i(cx + 2, base + 1, cz + 1), VW.DRYWALL)
		for cooler in [Vector2i(-13, -34), Vector2i(13, -34)]:
			w.set_block(cooler.x, base, cooler.y, VW.IRON)
			w.set_block(cooler.x, base + 1, cooler.y, VW.GLASS)
	# Roof: helipad, bell frame and antenna.
	var roof = 11
	for x in range(-6, 7):
		for z in range(-35, -22):
			var d = Vector2(x, z + 29).length()
			if d >= 4.5 and d < 5.5:
				w.set_block(x, roof, z, VW.HAZARD)
	for z in range(-31, -26):
		w.set_block(-2, roof, z, VW.CONCRETE_WHITE)
		w.set_block(2, roof, z, VW.CONCRETE_WHITE)
	w.fill(Vector3i(-1, roof, -29), Vector3i(1, roof, -29), VW.CONCRETE_WHITE)
	for d in [Vector2i(-1, -22), Vector2i(1, -22), Vector2i(-1, -20), Vector2i(1, -20)]:
		w.fill(Vector3i(d.x, roof + 1, d.y), Vector3i(d.x, roof + 3, d.y), VW.STEEL)
	w.fill(Vector3i(-1, roof + 4, -22), Vector3i(1, roof + 4, -20), VW.STEEL)
	w.fill(Vector3i(12, roof + 1, -37), Vector3i(12, roof + 9, -37), VW.STEEL)


# -------------------------------------------------------------- garage ---

static func _garage(w: VW, rng: RandomNumberGenerator) -> void:
	var x0 = 20
	var x1 = 40
	var z0 = -14
	var z1 = 14
	Kit.floor_rect(w, x0, z0, x1, z1, VW.ASPHALT)
	for deck_y in [3, 7]:
		w.fill(Vector3i(x0, deck_y, z0), Vector3i(x1, deck_y, z1), VW.CONCRETE_GREY)
		for x in range(x0 + 2, x1 - 1, 3):
			for z in [z0 + 2, z0 + 3, z0 + 4, z1 - 4, z1 - 3, z1 - 2]:
				w.set_block(x, deck_y, z, VW.LINE_YELLOW)
		for x in range(x0, x1 + 1):
			for z in [z0, z1]:
				if posmod(x, 5) != 0:
					w.set_block(x, deck_y + 1, z, VW.CONCRETE_GREY)
		for z in range(z0, z1 + 1):
			if posmod(z, 5) != 0:
				w.set_block(x1, deck_y + 1, z, VW.CONCRETE_GREY)
	for x in [x0, 26, 32, 38, x1]:
		for z in [z0, -8, -2, 4, 10, z1]:
			w.fill(Vector3i(x, 0, z), Vector3i(x, 6, z), VW.CONCRETE_GREY)
	# Ramps: ground -> deck along +z (west side), deck -> roof along -z (east side).
	Kit.stairs(w, 22, 6, Vector2i(0, 1), 4, 4, VW.CONCRETE_GREY)
	Kit.clear(w, Vector3i(22, 3, 6), Vector3i(25, 3, 8))
	Kit.stairs(w, 34, -6, Vector2i(0, -1), 4, 4, VW.CONCRETE_GREY, 4)
	Kit.clear(w, Vector3i(34, 7, -8), Vector3i(37, 7, -6))
	for c in [[28, -12, 0], [34, 0, 0], [28, 6, 4], [22, -12, 4], [34, 6, 8], [28, -12, 8], [22, -4, 8]]:
		Kit.car(w, c[0], c[1], false, Kit.CAR_COLORS[rng.randi_range(0, Kit.CAR_COLORS.size() - 1)], c[2])


# ---------------------------------------------------------------- park ---

static func _park(w: VW, rng: RandomNumberGenerator) -> void:
	Kit.building(w, Vector2i(-36, -6), Vector2i(-26, 6), 1, {
		"wall": VW.STEEL, "column": VW.STEEL, "curtain": true, "floor": VW.LINOLEUM, "roof": VW.CONCRETE_WHITE,
		"parapet": -1, "floor_h": 5, "doors": [{"side": "e", "at": 0}, {"side": "w", "at": 0}],
	})
	Kit.stairs(w, -32, -11, Vector2i(0, 1), 5, 3, VW.CONCRETE_GREY)
	w.fill(Vector3i(-34, 0, -4), Vector3i(-34, 0, 4), VW.MARBLE)
	for t in [Vector2i(-31, -3), Vector2i(-31, 3), Vector2i(-28, 0)]:
		w.set_block(t.x, 0, t.y, VW.PLANKS)
	Kit.bus(w, -23, -12, false, VW.WOOL_ORANGE, 6)
	for t in [Vector2i(-22, 6), Vector2i(-22, 10), Vector2i(-38, 10)]:
		w.fill(Vector3i(t.x, 0, t.y), Vector3i(t.x + 2, 0, t.y), VW.PLANKS)
	# Abstract sculpture of offset marble cubes.
	w.fill(Vector3i(-22, 0, -4), Vector3i(-21, 1, -3), VW.MARBLE)
	w.fill(Vector3i(-21, 2, -3), Vector3i(-20, 3, -2), VW.MARBLE)
	w.set_block(-20, 4, -2, VW.GOLD)
	for p in [Vector2i(-39, -12), Vector2i(-39, 7), Vector2i(-39, 12), Vector2i(-20, 13), Vector2i(-31, 12), Vector2i(-25, -16)]:
		Kit.oak(w, p.x, p.y, rng)


# -------------------------------------------------------------- campus ---

static func _campus(w: VW) -> void:
	# Amphitheater: stage to the north, seating rising south.
	w.fill(Vector3i(-10, 0, 18), Vector3i(10, 0, 21), VW.PLANKS)
	for t in 5:
		var z = 24 + t * 2
		w.fill(Vector3i(-14, 0, z), Vector3i(14, t, z + 1), VW.CONCRETE_GREY)
		w.fill(Vector3i(-14, t, z), Vector3i(14, t, z + 1), VW.SEAT_BLUE)
		w.fill(Vector3i(-1, t, z), Vector3i(1, t, z + 1), VW.CONCRETE_GREY)
	Kit.building(w, Vector2i(-40, 20), Vector2i(-20, 38), 2, {
		"wall": VW.CONCRETE_WHITE, "column": VW.CONCRETE_GREY, "floor": VW.LINOLEUM, "upper_floor": VW.LINOLEUM,
		"roof_stairs": true, "doors": [{"side": "n", "at": -30}, {"side": "e", "at": 29}],
	})
	for z in [24, 28, 32]:
		w.fill(Vector3i(-33, 0, z), Vector3i(-27, 0, z), VW.STEEL)
		w.fill(Vector3i(-33, 4, z), Vector3i(-27, 4, z), VW.STEEL)
	w.fill(Vector3i(-35, -1, 34), Vector3i(-25, -1, 35), VW.HAZARD)
	Kit.building(w, Vector2i(20, 20), Vector2i(40, 38), 1, {
		"wall": VW.CONCRETE_BLUE, "column": VW.CONCRETE_WHITE, "floor": VW.PLANKS, "floor_h": 7,
		"roof_stairs": true, "doors": [{"side": "n", "at": 30, "width": 5}, {"side": "w", "at": 29}],
	})
	for x in range(23, 38):
		w.set_block(x, -1, 24, VW.CONCRETE_WHITE)
		w.set_block(x, -1, 34, VW.CONCRETE_WHITE)
	w.fill(Vector3i(30, -1, 24), Vector3i(30, -1, 34), VW.CONCRETE_WHITE)
	# Climbing wall: staggered holds up the east wall.
	for k in 4:
		w.fill(Vector3i(39, k, 22 + k * 2), Vector3i(39, k, 23 + k * 2), [VW.WOOL_RED, VW.WOOL_YELLOW, VW.WOOL_LIME][k % 3])


# --------------------------------------------------------------- outer ---

static func _outer(w: VW, rng: RandomNumberGenerator) -> void:
	# Warehouse with loading dock behind the HQ.
	Kit.building(w, Vector2i(-28, -74), Vector2i(28, -56), 1, {
		"wall": VW.CONCRETE_GREY, "column": VW.STEEL, "floor": VW.CONCRETE_GREY, "floor_h": 6, "roof_stairs": true,
		"doors": [{"side": "s", "at": -18, "width": 5, "height": 4}, {"side": "s", "at": 0, "width": 5, "height": 4}, {"side": "s", "at": 18, "width": 5, "height": 4}],
	})
	w.fill(Vector3i(-28, 0, -55), Vector3i(28, 0, -53), VW.CONCRETE_GREY)
	w.fill(Vector3i(-28, 0, -53), Vector3i(28, 0, -53), VW.HAZARD)
	for c in [[-20, -70, true], [-8, -66, false], [8, -70, true], [20, -64, false], [-24, -62, false], [14, -60, true]]:
		Kit.crate_stack(w, c[0], c[1], c[2], 0)
	for x in [-14, 6]:
		w.fill(Vector3i(x, 0, -72), Vector3i(x + 5, 3, -72), VW.PLANKS)
	Kit.bus(w, -20, -52, false, VW.WOOL_WHITE, 7)
	Kit.bus(w, 16, -52, false, VW.WOOL_RED, 7)
	# Annex offices east and west.
	for sx in [-1, 1]:
		for zz in [[-36, -16], [16, 36]]:
			var xa = 54 if sx > 0 else -72
			Kit.building(w, Vector2i(xa, zz[0]), Vector2i(xa + 18, zz[1]), 2, {
				"wall": VW.CONCRETE_WHITE if zz[0] < 0 else VW.BRICK, "column": VW.CONCRETE_GREY, "floor": VW.CARPET,
				"upper_floor": VW.CARPET, "roof_stairs": true,
				"doors": [{"side": "w" if sx > 0 else "e", "at": int((zz[0] + zz[1]) / 2.0)}, {"side": "n", "at": xa + 9}],
			})
	# Parking lots south.
	Kit.parking(w, -40, 54, -6, 75, rng)
	Kit.parking(w, 6, 54, 40, 75, rng)
	# Solar farm north-east, radio mast north-west.
	for z in range(-74, -54, 3):
		w.fill(Vector3i(54, 0, z), Vector3i(74, 0, z), VW.CONCRETE_BLUE)
	for y in 20:
		var r = 1 if y < 12 else 0
		for d in [Vector2i(-r, -r), Vector2i(r, -r), Vector2i(-r, r), Vector2i(r, r)]:
			w.set_block(-64 + d.x, y, -64 + d.y, VW.STEEL)
	w.fill(Vector3i(-66, 5, -66), Vector3i(-62, 5, -62), VW.STEEL)
	Kit.stairs(w, -64, -57, Vector2i(0, -1), 5, 2, VW.STEEL)
	Kit.water_tower(w, 64, 64, VW.CONCRETE_WHITE)
	Kit.water_tower(w, -64, 64)
	# Hedge-lined trees along the outer road.
	for i in range(-36, 37, 12):
		for p in [Vector2i(i, 52), Vector2i(i, -52), Vector2i(52, i), Vector2i(-52, i)]:
			if w.top_surface(p.x, p.y) == 0 and w.get_block(p.x, -1, p.y) == VW.GRASS:
				Kit.oak(w, p.x, p.y, rng)
