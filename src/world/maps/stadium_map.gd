extends RefCounted
## LAST BELL STADIUM: a floodlit football ground at dusk. A striped pitch with full
## markings and walk-on goal frames sits inside a running track, ringed by a continuous
## seating bowl (seven tiers, aisles, a top concourse, a cantilever roof and four
## tunnels), LED ad boards, dugouts and a live scoreboard carrying the bell. Outside:
## a concourse plaza, a golden trophy, kiosks, ticket booths, parking and floodlights.

const VW = preload("res://src/world/voxel_world.gd")
const Tex = preload("res://src/world/voxel_textures.gd")
const Kit = preload("res://src/world/map_kit.gd")

const PITCH := Vector2i(36, 24)
const STAND_X := 45 ## First seating tier east/west of the pitch (|x|).
const STAND_Z := 33
const FLOODLIGHTS: Array[Vector2i] = [Vector2i(-67, -55), Vector2i(67, -55), Vector2i(-67, 55), Vector2i(67, 55)]


static func generate(w: VW) -> Dictionary:
	var rng = RandomNumberGenerator.new()
	rng.seed = 1966
	Kit.ground(w, VW.GRASS)
	_pitch(w)
	_track(w)
	_goals(w)
	_bowl(w)
	_pitchside(w)
	_scoreboard(w)
	_outside(w, rng)
	var stoplight = Kit.stoplight(w, 16, 30, Vector2i(0, -1))
	for p in [Vector2i(-70, 0), Vector2i(70, 0), Vector2i(-20, 58), Vector2i(20, -58)]:
		w.set_block(p.x, 0, p.y, VW.IRON)
		w.add_fire(p.x, 1, p.y)
	return {
		"stoplight": stoplight,
		"bell_pos": Vector3(0.5, 23.0, -46.5),
		"player_spawn": Vector3(0.5, 0.0, 14.5),
		"showcase": Vector3(-6.5, 0.02, 8.5), "showcase_yaw": PI,
		"menu_loop": {"center": Vector3(1.5, 0.0, 6.5), "radius": Vector2(5.0, 3.0)},
		"sign": {"text": "LAST BELL STADIUM", "position": Vector3(0.5, 10.6, 41.8), "yaw": PI, "size": Vector2(13.5, 1.7), "color": "#fff3d6", "outline": "#14183a"},
		"board": {"position": Vector3(-8.5, 1.6, -30.9), "frame": "#1a1d26", "slate": "#0c1830"},
		"flag": Vector3(24.5, 0.0, 55.5),
		"cones": [Vector2(-38.5, 27.5), Vector2(38.5, 27.5), Vector2(-38.5, -27.5), Vector2(38.5, -27.5), Vector2(2.5, 50.5), Vector2(-2.5, 50.5)],
		"puddles": [Vector3(-55, 0, 56), Vector3(56, 0, -54), Vector3(-30, 0, 66)],
		"safe_spots": [Vector3(20.5, 4.0, -40.5), Vector3(-20.5, 4.0, 40.5), Vector3(52.5, 4.0, 15.5), Vector3(-52.5, 4.0, -15.5), Vector3(30.5, 8.0, -48.5), Vector3(-8.5, 3.0, -31.5), Vector3(37.5, 4.0, 0.5), Vector3(-7.5, 3.0, 28.5), Vector3(0.5, 5.0, 55.5)],
		"bunting": [[Vector3(-12, 10.5, -40.9), Vector3(12, 10.5, -40.9)], [Vector3(-12, 10.5, 41.9), Vector3(12, 10.5, 41.9)]],
		"nets": [],
		"districts": [
			{"name": "THE PITCH", "position": Vector3(0, 0, 0), "color": Color("#3ddc84")},
			{"name": "HOME END", "position": Vector3(0, 4, -40), "color": Color("#ff5a4e")},
			{"name": "AWAY END", "position": Vector3(0, 4, 40), "color": Color("#4e8bff")},
			{"name": "CONCOURSE", "position": Vector3(-56, 8, 0), "color": Color("#ffd166")},
		],
	}


## Floodlights, a live scoreboard, LED ad boards and team crests.
static func dress(p: Node3D) -> void:
	for f in FLOODLIGHTS:
		var head = Node3D.new()
		head.position = Vector3(f.x + 0.5, 22.6, f.y + 0.5)
		head.rotation.y = atan2(-f.x, -f.y)
		p.add_child(head)
		for i in 4:
			p.light_panel(Vector3(1.0, 0.8, 0.12), Vector3(-1.65 + i * 1.1, 0.0, 0.62), Color("#f4f8ff"), 6.0, head)
		var beam = SpotLight3D.new()
		beam.light_color = Color("#eef4ff")
		beam.light_energy = 9.0
		beam.spot_range = 120.0
		beam.spot_angle = 26.0
		beam.spot_attenuation = 0.45
		beam.shadow_enabled = false
		beam.rotation = Vector3(-0.38, PI, 0.0)
		beam.position.z = 0.8
		head.add_child(beam)
	# Live scoreboard: players left and bells rung.
	var title: Label3D = p.facing_label("LAST BELL", Vector3(0.5, 18.4, -45.9), 0.0, Color("#ffd166"), 0.03)
	title.outline_modulate = Color("#000000")
	var score: Label3D = p.facing_label("ALIVE 50   BELLS 0", Vector3(0.5, 15.6, -45.9), 0.0, Color("#7dff9a"), 0.026)
	score.outline_modulate = Color("#000000")
	var shown = [-1, -1]
	p.animate(func(_clock: float, _delta: float) -> void:
		var alive: int = p.g.match_state.alive_count()
		var bells: int = p.g.bell_count
		if alive != shown[0] or bells != shown[1]:
			shown[0] = alive
			shown[1] = bells
			score.text = "ALIVE %d   BELLS %d" % [alive, bells])
	# Scrolling-colour LED ad boards around the track.
	var ads: Array[Label3D] = []
	var colors = [Color("#ffd166"), Color("#4ee6ff"), Color("#ff5a4e"), Color("#7dff9a")]
	# [text, position, yaw] for each LED wall face that points at the pitch.
	for ad: Array in [["RING IT!", Vector3(9.5, 1.5, -30.9), 0.0], ["LAST BELL", Vector3(-8.5, 1.5, 31.9), PI], ["RING IT!", Vector3(9.5, 1.5, 31.9), PI],
			["LAST BELL", Vector3(-42.9, 1.5, -8.5), PI / 2.0], ["RING IT!", Vector3(-42.9, 1.5, 9.5), PI / 2.0],
			["LAST BELL", Vector3(43.9, 1.5, -8.5), -PI / 2.0], ["RING IT!", Vector3(43.9, 1.5, 9.5), -PI / 2.0]]:
		ads.append(p.facing_label(ad[0], ad[1], ad[2], colors[ads.size() % colors.size()], 0.016))
	p.animate(func(clock: float, _delta: float) -> void:
		var step = int(clock * 1.5)
		for i in ads.size():
			ads[i].modulate = colors[(i + step) % colors.size()])
	p.facing_label("HOME", Vector3(-30.5, 10.0, -40.9), 0.0, Color("#ff5a4e"), 0.02)
	p.facing_label("AWAY", Vector3(30.5, 10.0, 41.9), PI, Color("#4e8bff"), 0.02)

	preload("res://src/world/arena_dressing.gd").build(p, "stadium")


# --------------------------------------------------------------- pitch ---

static func _pitch(w: VW) -> void:
	for x in range(-PITCH.x, PITCH.x + 1):
		for z in range(-PITCH.y, PITCH.y + 1):
			var band = posmod(floori((x + PITCH.x) / 6.0), 2)
			var block = VW.TURF_LIGHT if band == 0 else VW.TURF_DARK
			var ax = absi(x)
			var az = absi(z)
			var line = ax == PITCH.x or az == PITCH.y or x == 0
			var r = Vector2(x, z).length()
			if r >= 6.5 and r < 7.5:
				line = true
			if (ax == 22 and az <= 15) or (az == 15 and ax >= 22):
				line = true
			if (ax == 31 and az <= 7) or (az == 7 and ax >= 31):
				line = true
			if (ax == 28 and z == 0) or (x == 0 and z == 0):
				line = true
			w.set_block(x, -1, z, VW.CONCRETE_WHITE if line else block)


static func _track(w: VW) -> void:
	for x in range(-STAND_X + 1, STAND_X):
		for z in range(-STAND_Z + 1, STAND_Z):
			if absi(x) <= PITCH.x and absi(z) <= PITCH.y:
				continue
			var lane = maxi(absi(x) - PITCH.x - 1, absi(z) - PITCH.y - 1)
			w.set_block(x, -1, z, VW.CONCRETE_WHITE if lane == 0 or lane == 3 or lane == 5 else VW.TRACK)


## Walk-on goal frames: posts, a crossbar you can stand on, and chain-link nets.
static func _goals(w: VW) -> void:
	for s: int in [-1, 1]:
		var gx = s * (PITCH.x + 1)
		var back = s * (PITCH.x + 3)
		for z: int in [-4, 4]:
			w.fill(Vector3i(gx, 0, z), Vector3i(gx, 2, z), VW.CONCRETE_WHITE)
			w.fill(Vector3i(gx + s, 0, z), Vector3i(back, 3, z), VW.FENCE)
		w.fill(Vector3i(gx, 3, -4), Vector3i(gx, 3, 4), VW.CONCRETE_WHITE)
		w.fill(Vector3i(back, 0, -3), Vector3i(back, 3, 3), VW.FENCE)
		w.fill(Vector3i(gx + s, 3, -3), Vector3i(back, 3, 3), VW.FENCE)


# ---------------------------------------------------------------- bowl ---

static func _bowl(w: VW) -> void:
	for x in range(-STAND_X - 18, STAND_X + 19):
		for z in range(-STAND_Z - 18, STAND_Z + 19):
			var dx = absi(x) - STAND_X
			var dz = absi(z) - STAND_Z
			var e = maxi(dx, dz)
			if e < 0 or e > 18:
				continue
			var ew = dx >= dz
			if e <= 13:
				var h = floori(e / 2.0) + 1
				w.fill(Vector3i(x, 0, z), Vector3i(x, h - 2, z), VW.CONCRETE_GREY)
				var home = (x > 0) if ew else (z < 0)
				var seat = VW.SEAT_RED if home else VW.SEAT_BLUE
				var along = z if ew else x
				if posmod(along, 10) == 5:
					seat = VW.CONCRETE_GREY
				w.set_block(x, h - 1, z, seat)
			elif e <= 17:
				w.fill(Vector3i(x, 0, z), Vector3i(x, 7, z), VW.CONCRETE_GREY)
			else:
				w.fill(Vector3i(x, 0, z), Vector3i(x, 11, z), VW.CONCRETE_WHITE)
				w.set_block(x, 9, z, VW.WOOL_RED)
				w.set_block(x, 10, z, VW.WOOL_BLUE)
				w.set_block(x, 8, z, VW.CONCRETE_WHITE)
			if e >= 9:
				w.set_block(x, 12, z, VW.STEEL)
			# Concourse railing along the top tier.
			if e == 14 and posmod(x if not ew else z, 3) != 0:
				w.set_block(x, 8, z, VW.STEEL)
	# Four tunnels through the stands with white portal frames.
	for axis: int in [0, 1]:
		for s: int in [-1, 1]:
			for depth in range(0, 19):
				for wv in range(-2, 3):
					var x: int = wv if axis == 0 else s * (STAND_X + depth)
					var z: int = s * (STAND_Z + depth) if axis == 0 else wv
					w.fill(Vector3i(x, 0, z), Vector3i(x, 2, z), VW.AIR)
			for wv: int in [-3, 3]:
				var x: int = wv if axis == 0 else s * STAND_X
				var z: int = s * STAND_Z if axis == 0 else wv
				w.fill(Vector3i(x, 0, z), Vector3i(x, 3, z), VW.CONCRETE_WHITE)


# ----------------------------------------------------------- pitchside ---

static func _pitchside(w: VW) -> void:
	# LED ad walls in front of each stand (gaps leave the tunnels and aisles open).
	for s: int in [-1, 1]:
		for seg: Array in [[-14, -4], [4, 14]]:
			w.fill(Vector3i(seg[0], 0, s * (STAND_Z - 1)), Vector3i(seg[1], 2, s * (STAND_Z - 1)), VW.WOOL_BLACK)
			w.fill(Vector3i(s * (STAND_X - 1), 0, seg[0]), Vector3i(s * (STAND_X - 1), 2, seg[1]), VW.WOOL_BLACK)
	# Dugouts with glass roofs on the south touchline.
	for d: Array in [[-10, -5], [5, 10]]:
		w.fill(Vector3i(d[0], 0, 29), Vector3i(d[1], 0, 29), VW.PLANKS)
		w.fill(Vector3i(d[0], 0, 30), Vector3i(d[1], 1, 30), VW.STEEL)
		for x in [d[0], d[1]]:
			w.fill(Vector3i(x, 0, 27), Vector3i(x, 1, 27), VW.STEEL)
		w.fill(Vector3i(d[0], 2, 27), Vector3i(d[1], 2, 30), VW.GLASS)
	# Corner flags as thin posts.
	for c in [Vector2i(-PITCH.x, -PITCH.y), Vector2i(PITCH.x, -PITCH.y), Vector2i(-PITCH.x, PITCH.y), Vector2i(PITCH.x, PITCH.y)]:
		w.set_block(c.x, 0, c.y, VW.WOOL_YELLOW)


static func _scoreboard(w: VW) -> void:
	w.fill(Vector3i(-10, 13, -47), Vector3i(10, 19, -47), VW.WOOL_BLACK)
	w.fill(Vector3i(-11, 13, -47), Vector3i(-11, 20, -47), VW.STEEL)
	w.fill(Vector3i(11, 13, -47), Vector3i(11, 20, -47), VW.STEEL)
	w.fill(Vector3i(-11, 20, -47), Vector3i(11, 20, -47), VW.STEEL)
	for x: int in [-1, 1]:
		w.fill(Vector3i(x, 21, -47), Vector3i(x, 22, -47), VW.STEEL)
	w.fill(Vector3i(-1, 23, -47), Vector3i(1, 23, -47), VW.STEEL)


# ------------------------------------------------------------- outside ---

static func _outside(w: VW, rng: RandomNumberGenerator) -> void:
	for x in range(-77, 78):
		for z in range(-77, 78):
			var outside_bowl = absi(x) > STAND_X + 18 or absi(z) > STAND_Z + 18
			if outside_bowl and absi(x) <= 72 and absi(z) <= 59:
				w.set_block(x, -1, z, VW.CONCRETE_GREY)
	Kit.parking(w, -60, 61, -8, 76, rng, 0.55)
	Kit.parking(w, 8, 61, 60, 76, rng, 0.55)
	Kit.parking(w, -60, -76, -8, -61, rng, 0.45)
	Kit.parking(w, 8, -76, 60, -61, rng, 0.45)
	Kit.bus(w, -6, -75, false, VW.WOOL_RED, 8)
	Kit.bus(w, 3, -75, false, VW.WOOL_BLUE, 8)
	# Golden trophy on a stepped plinth outside the away end.
	w.fill(Vector3i(-3, 0, 52), Vector3i(3, 0, 58), VW.STONE_BRICK)
	w.fill(Vector3i(-2, 1, 53), Vector3i(2, 1, 57), VW.STONE_BRICK)
	w.fill(Vector3i(0, 2, 55), Vector3i(0, 3, 55), VW.GOLD)
	w.fill(Vector3i(-1, 4, 54), Vector3i(1, 4, 56), VW.GOLD)
	for d in [Vector2i(-2, 0), Vector2i(2, 0)]:
		w.set_block(d.x, 5, 55, VW.GOLD)
	# Ticket booths beside both main tunnels and kiosks along the side plazas.
	for s: int in [-1, 1]:
		for bx: Array in [[-10, -6], [6, 10]]:
			var z0 = 53 if s > 0 else -56
			Kit.building(w, Vector2i(bx[0], z0), Vector2i(bx[1], z0 + 3), 1, {
				"wall": VW.CONCRETE_WHITE, "column": VW.SEAT_RED if s < 0 else VW.SEAT_BLUE, "floor": VW.LINOLEUM,
				"roof": VW.SEAT_RED if s < 0 else VW.SEAT_BLUE, "parapet": -1,
				"doors": [{"side": "n" if s > 0 else "s", "at": bx[0] + 2}],
			})
		for kz: int in [-30, -12, 12, 30]:
			var kx = s * 67
			w.fill(Vector3i(kx - 1, 0, kz - 1), Vector3i(kx + 1, 0, kz + 1), VW.PLANKS)
			for c in [Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)]:
				w.fill(Vector3i(kx + c.x, 1, kz + c.y), Vector3i(kx + c.x, 2, kz + c.y), VW.STEEL)
			for x in range(kx - 1, kx + 2):
				for z in range(kz - 1, kz + 2):
					w.set_block(x, 3, z, VW.WOOL_RED if posmod(x + z, 2) == 0 else VW.WOOL_WHITE)
	# Floodlight masts.
	for f in FLOODLIGHTS:
		w.fill(Vector3i(f.x, 0, f.y), Vector3i(f.x, 21, f.y), VW.STEEL)
		w.fill(Vector3i(f.x - 1, 0, f.y - 1), Vector3i(f.x + 1, 0, f.y + 1), VW.CONCRETE_GREY)
	# Lawns and trees on the east/west edges, then the perimeter fence.
	for i in range(-48, 49, 12):
		for x in [-75, 75]:
			Kit.oak(w, x, i, rng)
	for line in [[Vector2i(-79, -79), Vector2i(79, -79)], [Vector2i(-79, 79), Vector2i(79, 79)], [Vector2i(-79, -79), Vector2i(-79, 79)], [Vector2i(79, -79), Vector2i(79, 79)]]:
		Kit.fence(w, line[0], line[1], 3, VW.FENCE, VW.STEEL, 6)
	Kit.scatter_plants(w, rng, -77, -60, -73, 60, 0.15)
	Kit.scatter_plants(w, rng, 73, -60, 77, 60, 0.15)
