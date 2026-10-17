extends RefCounted
## SCHOOLYARD: the original Last Bell arena. A terraced grass bowl around a stone
## fountain, a brick school with a bell tower, playground, sports court, hiding huts,
## giant LAST / BELL lettering, a bus loop and four outer districts in a spruce ring.

const VW = preload("res://src/world/voxel_world.gd")
const Tex = preload("res://src/world/voxel_textures.gd")
const Kit = preload("res://src/world/map_kit.gd")

const SCHOOL_MIN := Vector3i(-25, 0, -22)
const SCHOOL_MAX := Vector3i(-13, 5, -9)
const BELL_TOWER := Vector2i(-19, -16)


static func generate(w: VW) -> Dictionary:
	var rng = RandomNumberGenerator.new()
	rng.seed = 2026
	_terrain(w)
	_paths(w)
	_fountain(w)
	_school(w)
	_playground(w)
	_court(w)
	_benches(w)
	_hut(w, -24, 1, Vector2i(1, 0))
	_hut(w, 17, 10, Vector2i(-1, 0))
	for c in [[-22, 10, true], [22, 2, false], [4, -24, true], [-8, 24, false], [24, -24, true], [-26, 22, false]]:
		Kit.crate_stack(w, c[0], c[1], c[2])
	var stoplight = Kit.stoplight(w, 26, -28, Vector2i(0, 1))
	for p in [Vector2i(-6, -16), Vector2i(5, -17), Vector2i(-18, 16), Vector2i(20, 19), Vector2i(-19, -3), Vector2i(23, -10)]:
		Kit.oak(w, p.x, p.y, rng)
	_lettering(w)
	_bus_loop(w)
	_forest(w, rng)
	for p in [Vector2i(-28, 14), Vector2i(-29, -6), Vector2i(28, 30), Vector2i(-14, 29), Vector2i(14, 29), Vector2i(25, -25), Vector2i(-27, 23)]:
		w.add_fire(p.x, w.top_surface(p.x, p.y), p.y)
	Kit.scatter_plants(w, rng, -35, -35, 34, 34, 0.1)
	_expansion(w, rng)
	_outer_gardens(w, rng)
	return {
		"stoplight": stoplight,
		"bell_pos": Vector3(BELL_TOWER.x + 0.5, 11.0, BELL_TOWER.y + 0.5),
		"player_spawn": Vector3(-3.5, 0.0, 12.5),
		"showcase": Vector3(-15.0, 0.02, -1.5), "showcase_yaw": PI,
		"menu_loop": {"center": Vector3(-7.0, 0.0, -1.0), "radius": Vector2(5.5, 3.5)},
		"sign": {"text": "LAST BELL SCHOOL", "position": Vector3(-19.0, 8.75, -8.65)},
		"board": {"position": Vector3(-15.6, 2.6, -8.82)},
		"flag": Vector3(-24.0, 7.0, -21.0),
		"cones": [Vector2(-4.5, 6.8), Vector2(-3.2, 7.4), Vector2(6.0, -6.5), Vector2(7.2, -7.6), Vector2(-9.5, -4.6), Vector2(3.5, 24.5), Vector2(-14.5, 4.5), Vector2(10.5, 12.0), Vector2(18.5, 6.5), Vector2(-6.5, 25.0)],
		"puddles": [Vector3(-5.5, 0, 9.5), Vector3(4.5, 0, 4.5), Vector3(-12.0, 0, -4.2), Vector3(9.0, 0, -6.5), Vector3(-1.0, 0, 26.0), Vector3(15.0, 0, 13.0)],
		"safe_spots": [Vector3(0.5, 4.0, 0.5), Vector3(0.5, 1.0, -8.5), Vector3(-8.5, 1.0, -0.5), Vector3(8.5, 1.0, -0.5), Vector3(19.0, 4.0, -13.0), Vector3(14.0, 3.0, -21.0), Vector3(-19.0, 7.0, -12.0), Vector3(-12.5, 2.0, 15.0), Vector3(13.5, 2.0, 15.0), Vector3(2.5, 2.3, -13.0), Vector3(19.5, 3.0, 25.5)],
		"bunting": [[Vector3(-25, 4.3, -8.6), Vector3(-12, 4.3, -8.6)], [Vector3(17, 5.0, -18), Vector3(24, 5.0, -18)]],
		"nets": [Vector3(0.5, 4.1, 8.45), Vector3(0.5, 4.1, 22.55)],
		"districts": [
			{"name": "SCHOOLYARD", "position": Vector3(0, 0, 8), "color": Color("#ffd166")},
			{"name": "ORCHARD", "position": Vector3(-42, 2, -42), "color": Color("#7dff9a")},
			{"name": "SKY STEPS", "position": Vector3(43, 3, -43), "color": Color("#b693ff")},
			{"name": "SAND COURT", "position": Vector3(43, 1, 39), "color": Color("#ffb52e")},
			{"name": "TIMBER TRAILS", "position": Vector3(-42, 2, 40), "color": Color("#5ce1ff")},
		],
	}


## Slide, swings, crawl tunnel, hoops, sideline banners and chalk art.
static func dress(p: Node3D) -> void:
	# Slide ramp from the tower top (x=18, y=4) to the ground (x=12).
	var angle = atan2(4.0, 6.0)
	var length = sqrt(52.0)
	var normal = Vector3(-sin(angle), cos(angle), 0.0)
	var mid = Vector3(15.0, 2.0, -13.0)
	p.box(Vector3(length, 0.3, 2.0), mid - normal * 0.15, p.flat_mat(Color("#ff5a4e"), 0.0, 0.35), Vector3(0, 0, rad_to_deg(angle)), true)
	for side in [-0.95, 0.95]:
		p.box(Vector3(length, 0.22, 0.16), mid + normal * 0.35 + Vector3(0, 0, side), p.flat_mat(Color("#ffc93c"), 0.0, 0.35), Vector3(0, 0, rad_to_deg(angle)), true)
	for sx in [21.6, 23.4]:
		var pivot = Node3D.new()
		pivot.position = Vector3(sx, 4.0, -4.5)
		p.add_child(pivot)
		for cx in [-0.38, 0.38]:
			p.box(Vector3(0.05, 3.2, 0.05), Vector3(cx, -1.6, 0), p.flat_mat(Color("#9aa0a6"), 0.0, 0.3), Vector3.ZERO, false, pivot)
		p.box(Vector3(0.95, 0.12, 0.45), Vector3(0, -3.25, 0), p.flat_mat(Color("#3d8bff")), Vector3.ZERO, false, pivot)
		p.swings.append(pivot)
	_tunnel(p, Vector3(2.5, 1.12, -13.0))
	# Backboards with an orange target square; rims sit just in front.
	for z_info in [[8.45, 7.55, 1.0], [22.55, 23.45, -1.0]]:
		var rim_z: float = z_info[0]
		var board_z: float = z_info[1]
		var facing: float = z_info[2]
		p.box(Vector3(3.2, 2.2, 0.16), Vector3(0.5, 5.0, board_z + facing * 0.1), p.flat_mat(Color("#eef2f5"), 0.0, 0.5))
		var front = board_z + facing * 0.2
		var orange: StandardMaterial3D = p.flat_mat(Color("#ff6a1a"))
		p.box(Vector3(1.2, 0.08, 0.04), Vector3(0.5, 5.25, front), orange)
		p.box(Vector3(1.2, 0.08, 0.04), Vector3(0.5, 4.45, front), orange)
		p.box(Vector3(0.08, 0.88, 0.04), Vector3(-0.06, 4.85, front), orange)
		p.box(Vector3(0.08, 0.88, 0.04), Vector3(1.06, 4.85, front), orange)
		var rim = MeshInstance3D.new()
		var torus = TorusMesh.new()
		torus.inner_radius = 0.3
		torus.outer_radius = 0.37
		rim.mesh = torus
		rim.material_override = p.flat_mat(Color("#ff6a1a"), 0.0, 0.35)
		rim.position = Vector3(0.5, 4.1, rim_z)
		p.add_child(rim)
	var colors = [[Color("#e04848"), Color("#ffc93c")], [Color("#3d6fd8"), Color("#ffc93c")], [Color("#ffc93c"), Color("#ffffff")]]
	var i = 0
	for z in [10.0, 15.5, 21.0]:
		for x in [-11.0, 12.0]:
			var pair: Array = colors[i % colors.size()]
			p.banner(Vector3(x, 0.0, z), pair[0], pair[1], 1.0 if x < 0 else -1.0)
			i += 1
	_chalk(p)
	# Bus stop sign by the loop.
	p.box(Vector3(0.1, 2.6, 0.1), Vector3(14.5, 1.3, 23.5), p.flat_mat(Color("#9aa0a6"), 0.0, 0.3))
	var stop: Label3D = p.label3d("BUS", Vector3(14.5, 2.75, 23.5), Color("#ffc93c"), 0.01, true, 64)
	stop.outline_modulate = Color("#1b2a4a")
	preload("res://src/world/arena_dressing.gd").build(p, "schoolyard")


static func _tunnel(p: Node3D, at: Vector3) -> void:
	var tube = MeshInstance3D.new()
	var mesh = CylinderMesh.new()
	mesh.top_radius = 1.15
	mesh.bottom_radius = 1.15
	mesh.height = 4.2
	mesh.radial_segments = 24
	mesh.cap_top = false
	mesh.cap_bottom = false
	tube.mesh = mesh
	var tube_mat: StandardMaterial3D = p.flat_mat(Color("#3a7bd5"), 0.0, 0.45)
	tube_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	tube.material_override = tube_mat
	tube.position = at
	tube.rotation_degrees = Vector3(0, 0, 90)
	p.add_child(tube)
	for x in [at.x - 2.08, at.x + 2.08]:
		var ring = MeshInstance3D.new()
		var torus = TorusMesh.new()
		torus.inner_radius = 1.08
		torus.outer_radius = 1.3
		ring.mesh = torus
		ring.material_override = p.flat_mat(Color("#ffc93c"), 0.0, 0.4)
		ring.position = Vector3(x, at.y, at.z)
		ring.rotation_degrees = Vector3(0, 0, 90)
		p.add_child(ring)
	var body = StaticBody3D.new()
	body.position = tube.position
	body.rotation_degrees = tube.rotation_degrees
	p.add_child(body)
	var shape = CollisionShape3D.new()
	shape.shape = mesh.create_trimesh_shape()
	body.add_child(shape)


static func _chalk(p: Node3D) -> void:
	var chalk = Color("#fffbe8")
	var hop_colors = [Color("#ffd166"), Color("#9be7ff"), Color("#ff9ad5"), Color("#a6f08a"), Color("#c9a6ff"), Color("#ffd166")]
	for i in 6:
		var at = Vector3(-7.5 - i * 1.25, 0.0, 3.0)
		p.chalk_decal("square", at, 1.2, hop_colors[i])
		p.chalk_text(str(i + 1), at, chalk, 0.025, PI / 2.0)
	p.chalk_text("HOP", Vector3(-15.5, 0, 3.0), Color("#ffd166"), 0.03, PI / 2.0)
	p.chalk_decal("star", Vector3(9.5, 0, -10.5), 2.2, Color("#ffd166"))
	p.chalk_decal("crown", Vector3(0, 4.0, 0), 1.6, Color("#fff2a0"))
	p.chalk_decal("crown", Vector3(-6.0, 0, 16.0), 2.6, Color("#ffd166"))
	p.chalk_decal("arrow", Vector3(-9.5, 0, -6.5), 2.4, Color("#9be7ff"), PI * 0.82)
	p.chalk_text("SCHOOL", Vector3(-11.5, 0, -6.0), Color("#9be7ff"), 0.025, PI * 0.82)
	p.chalk_decal("circle", Vector3(0.5, 0, 15.5), 4.0, Color("#ffd166"))
	p.chalk_text("TAG ZONE", Vector3(0.5, 0, 15.5), Color("#ffd166"), 0.03)
	p.chalk_decal("arrow", Vector3(9.5, 0, -1.5), 2.4, Color("#ff9ad5"), -PI * 0.25)
	p.chalk_text("SLIDE", Vector3(11.5, 0, -3.5), Color("#ff9ad5"), 0.025, -PI * 0.25)
	p.chalk_decal("arrow", Vector3(3.0, 0, 5.0), 2.0, Color("#ffd166"), PI)


# ------------------------------------------------------------- terrain ---

static func terrace_height(x: int, z: int, noise: FastNoiseLite) -> int:
	var fx = absf(x + 0.5)
	var fz = absf(z + 0.5)
	var d = pow(pow(fx, 4.0) + pow(fz, 4.0), 0.25)
	if d < 26.0:
		return 0
	return clampi(floori((d - 26.0) * 0.12 + noise.get_noise_2d(x, z) * 1.4), 0, 3)


static func _terrain(w: VW) -> void:
	var noise = FastNoiseLite.new()
	noise.seed = 1987
	noise.frequency = 0.09
	var rock = FastNoiseLite.new()
	rock.seed = 77
	rock.frequency = 0.2
	for x in range(VW.ORIGIN.x, VW.ORIGIN.x + VW.SIZE.x):
		for z in range(VW.ORIGIN.z, VW.ORIGIN.z + VW.SIZE.z):
			w.set_block(x, -1, z, VW.GRASS)
			var h = terrace_height(x, z, noise)
			for y in h:
				var b = VW.DIRT
				if y < h - 2 and rock.get_noise_3d(x, y, z) > 0.15:
					b = VW.STONE
				w.set_block(x, y, z, b)
			if h > 0:
				w.set_block(x, h - 1, z, VW.GRASS)


static func _paths(w: VW) -> void:
	var c = Vector2(0, 0)
	for route in [[Vector2(-19.5, -7.5), 1.6], [Vector2(13.0, -11.0), 1.6], [Vector2(0.0, 8.0), 1.6], [Vector2(-20.0, 3.5), 1.2], [Vector2(16.0, 12.5), 1.2]]:
		_path(w, c, route[0], route[1])
	for i in 72:
		var a = TAU * i / 72.0
		_path(w, Vector2(cos(a), sin(a)) * 6.5, Vector2(cos(a), sin(a)) * 6.5, 1.1)
	# Bus loop: a gravel turnaround south-east of the court.
	Kit.strip(w, Vector2(14.0, 25.5), Vector2(24.0, 25.5), 1.8, VW.GRAVEL, [VW.GRASS])


static func _path(w: VW, a: Vector2, b: Vector2, width: float) -> void:
	var steps = int(a.distance_to(b) * 2.0) + 1
	for i in steps + 1:
		var p = a.lerp(b, float(i) / steps)
		for dx in range(-2, 3):
			for dz in range(-2, 3):
				var q = Vector2(floorf(p.x) + dx + 0.5, floorf(p.y) + dz + 0.5)
				if q.distance_to(p) > width:
					continue
				var bx = floori(q.x)
				var bz = floori(q.y)
				if w.get_block(bx, -1, bz) == VW.GRASS and w.get_block(bx, 0, bz) == VW.AIR:
					w.set_block(bx, -1, bz, VW.PATH)


# ----------------------------------------------------------- buildings ---

static func _fountain(w: VW) -> void:
	for x in range(-5, 5):
		for z in range(-5, 5):
			var cx = absf(x + 0.5)
			var cz = absf(z + 0.5)
			if cx <= 4.5 and cz <= 4.5 and cx + cz <= 7.5:
				w.set_block(x, 0, z, VW.STONE_BRICK)
			if cx <= 3.5 and cz <= 3.5 and cx + cz <= 5.5:
				w.fill(Vector3i(x, 0, z), Vector3i(x, 1, z), VW.COBBLE)
			if cx <= 1.5 and cz <= 1.5:
				w.fill(Vector3i(x, 0, z), Vector3i(x, 2, z), VW.STONE_BRICK)
			if cx <= 0.5 and cz <= 0.5:
				w.set_block(x, 3, z, VW.GOLD)


static func _school(w: VW) -> void:
	var a = SCHOOL_MIN
	var b = SCHOOL_MAX
	w.fill(Vector3i(a.x, -1, a.z), Vector3i(b.x, -1, b.z), VW.PLANKS)
	for y in range(0, 6):
		for x in range(a.x, b.x + 1):
			for z in range(a.z, b.z + 1):
				var edge_x = x == a.x or x == b.x
				var edge_z = z == a.z or z == b.z
				if not (edge_x or edge_z):
					continue
				var block = VW.BRICK
				if edge_x and edge_z:
					block = VW.STONE_BRICK
				elif y == 0:
					block = VW.STONE_BRICK
				elif y == 2 or y == 3:
					var along = x if edge_z else z
					if posmod(along, 3) == 1:
						block = VW.GLASS
				w.set_block(x, y, z, block)
	w.fill(Vector3i(a.x, 6, a.z), Vector3i(b.x, 6, b.z), VW.STONE_BRICK)
	for x in range(a.x, b.x + 1):
		for z in range(a.z, b.z + 1):
			if not (x == a.x or x == b.x or z == a.z or z == b.z):
				continue
			if x == b.x and z >= -16 and z <= -13:
				continue
			w.set_block(x, 7, z, VW.WOOL_WHITE)
	# Doors (south + east) and an outside staircase up to the roof.
	w.fill(Vector3i(-20, 0, b.z), Vector3i(-19, 2, b.z), VW.AIR)
	w.fill(Vector3i(b.x, 0, -20), Vector3i(b.x, 2, -19), VW.AIR)
	for k in range(1, 8):
		var z = b.z - (k - 1)
		for x in [b.x + 1, b.x + 2]:
			for y in k:
				w.set_block(x, y, z, VW.STONE_BRICK if y == k - 1 else VW.COBBLE)
	# Classroom desks and a checker-tile hallway.
	for x in range(a.x + 1, b.x):
		for z in range(a.z + 1, a.z + 3):
			w.set_block(x, -1, z, VW.LINOLEUM)
	for row in 3:
		for col in 3:
			var dx = a.x + 3 + col * 3
			var dz = a.z + 4 + row * 3
			w.fill(Vector3i(dx, 0, dz), Vector3i(dx + 1, 0, dz), VW.PLANKS)
	w.fill(Vector3i(-21, 0, -20), Vector3i(-18, 0, -20), VW.LOG)
	# Bell tower on the roof.
	var c = BELL_TOWER
	for d in [Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)]:
		w.fill(Vector3i(c.x + d.x, 7, c.y + d.y), Vector3i(c.x + d.x, 10, c.y + d.y), VW.STONE_BRICK)
	w.fill(Vector3i(c.x - 1, 11, c.y - 1), Vector3i(c.x + 1, 11, c.y + 1), VW.STONE_BRICK)
	w.set_block(c.x, 12, c.y, VW.WOOL_RED)
	w.set_block(c.x, 13, c.y, VW.GOLD)


static func _playground(w: VW) -> void:
	# Slide tower with yellow steps (the ramp itself is a sloped prop).
	w.fill(Vector3i(18, 0, -14), Vector3i(19, 3, -13), VW.PLANKS)
	for i in 3:
		w.fill(Vector3i(20 + i, 0, -14), Vector3i(20 + i, 2 - i, -13), VW.WOOL_YELLOW)
	# Stepped climbing pyramid.
	var c = Vector2i(14, -21)
	for x in range(c.x - 3, c.x + 3):
		for z in range(c.y - 3, c.y + 3):
			var r = maxf(absf(x - c.x + 0.5), absf(z - c.y + 0.5))
			if r > 2.0:
				w.set_block(x, 0, z, VW.WOOL_BLUE)
			elif r > 1.0:
				w.fill(Vector3i(x, 0, z), Vector3i(x, 1, z), VW.WOOL_LIME)
			else:
				w.fill(Vector3i(x, 0, z), Vector3i(x, 2, z), VW.WOOL_RED)
	for d in [Vector2i(-3, -3), Vector2i(2, -3), Vector2i(-3, 2), Vector2i(2, 2)]:
		w.fill(Vector3i(c.x + d.x, 1, c.y + d.y), Vector3i(c.x + d.x, 3, c.y + d.y), VW.WOOL_PURPLE)
	# Swing set.
	w.fill(Vector3i(20, 0, -5), Vector3i(20, 3, -5), VW.LOG)
	w.fill(Vector3i(24, 0, -5), Vector3i(24, 3, -5), VW.LOG)
	w.fill(Vector3i(20, 4, -5), Vector3i(24, 4, -5), VW.LOG)
	# Sandbox.
	for x in range(11, 17):
		for z in range(-9, -5):
			var border = x == 11 or x == 16 or z == -9 or z == -6
			w.set_block(x, -1, z, VW.SAND)
			w.set_block(x, 0, z, VW.PLANKS if border else VW.SAND)


static func _court(w: VW) -> void:
	for x in range(-10, 10):
		for z in range(8, 23):
			var line = x == -10 or x == 9 or z == 8 or z == 22 or z == 15
			var d = Vector2(x + 0.5, z + 0.5).distance_to(Vector2(0.0, 15.5))
			if d >= 2.5 and d < 3.5:
				line = true
			w.set_block(x, -1, z, VW.CONCRETE_WHITE if line else VW.CONCRETE_BLUE)
	for z in [7, 23]:
		w.fill(Vector3i(0, 0, z), Vector3i(0, 3, z), VW.IRON)
	w.fill(Vector3i(-1, 4, 7), Vector3i(1, 5, 7), VW.WOOL_WHITE)
	w.fill(Vector3i(-1, 4, 23), Vector3i(1, 5, 23), VW.WOOL_WHITE)
	for z in range(9, 22):
		w.set_block(-12, 0, z, VW.PLANKS)
		w.fill(Vector3i(-13, 0, z), Vector3i(-13, 1, z), VW.PLANKS)
		w.set_block(12, 0, z, VW.PLANKS)
		w.fill(Vector3i(13, 0, z), Vector3i(13, 1, z), VW.PLANKS)


static func _benches(w: VW) -> void:
	w.fill(Vector3i(-2, 0, -9), Vector3i(1, 0, -9), VW.PLANKS)
	w.fill(Vector3i(-9, 0, -2), Vector3i(-9, 0, 1), VW.PLANKS)
	w.fill(Vector3i(8, 0, -2), Vector3i(8, 0, 1), VW.PLANKS)
	w.fill(Vector3i(-6, 0, 5), Vector3i(-4, 0, 5), VW.LOG)
	w.fill(Vector3i(4, 0, 5), Vector3i(6, 0, 5), VW.LOG)
	# Picnic tables on the lawn west of the court: a 3x2 top with bench rails.
	for t in [Vector2i(-23, 13), Vector2i(-23, 18)]:
		w.fill(Vector3i(t.x, 1, t.y), Vector3i(t.x + 2, 1, t.y + 1), VW.PLANKS)
		w.fill(Vector3i(t.x, 0, t.y - 1), Vector3i(t.x + 2, 0, t.y - 1), VW.LOG)
		w.fill(Vector3i(t.x, 0, t.y + 2), Vector3i(t.x + 2, 0, t.y + 2), VW.LOG)


static func _hut(w: VW, x0: int, z0: int, door_dir: Vector2i) -> void:
	for x in range(x0, x0 + 5):
		for z in range(z0, z0 + 5):
			var edge = x == x0 or x == x0 + 4 or z == z0 or z == z0 + 4
			var corner = (x == x0 or x == x0 + 4) and (z == z0 or z == z0 + 4)
			if edge and not corner:
				w.fill(Vector3i(x, 0, z), Vector3i(x, 2, z), VW.DARK_STONE)
			elif corner:
				w.fill(Vector3i(x, 0, z), Vector3i(x, 1, z), VW.DARK_STONE)
			if not corner:
				w.set_block(x, 3, z, VW.DARK_STONE)
	w.fill(Vector3i(x0 + 1, 4, z0 + 1), Vector3i(x0 + 3, 4, z0 + 3), VW.DARK_STONE)
	var dx = x0 + 4 if door_dir.x > 0 else x0
	w.fill(Vector3i(dx, 0, z0 + 2), Vector3i(dx, 1, z0 + 2), VW.AIR)


## Giant LAST letters on the north rim and a BELL billboard on the east rim, raised on
## log stilts so runners pass underneath.
static func _lettering(w: VW) -> void:
	var north_base = 99
	for x in range(-23, 23):
		north_base = mini(north_base, w.top_surface(x, -31))
	Kit.word(w, "LAST", VW.WOOL_YELLOW, Vector3i(-23, north_base, -31), Vector3i(1, 0, 0), Vector3i(0, 0, -1))
	var east_base = w.top_surface(31, 0) + 4
	Kit.word(w, "BELL", VW.WOOL_RED, Vector3i(31, east_base, -23), Vector3i(0, 0, 1), Vector3i(1, 0, 0), VW.WOOL_WHITE)
	for z in [-24, -12, 0, 12, 23]:
		var ground = w.top_surface(32, z)
		w.fill(Vector3i(32, ground, z), Vector3i(32, east_base - 1, z), VW.LOG)
	w.fill(Vector3i(32, east_base - 1, -24), Vector3i(32, east_base - 1, 23), VW.LOG)


static func _bus_loop(w: VW) -> void:
	Kit.bus(w, 16, 24, true)
	# Bike rack beside the stop: iron hoops runners can vault.
	for x in range(10, 14, 2):
		w.fill(Vector3i(x, 0, 27), Vector3i(x, 0, 28), VW.IRON)


static func _forest(w: VW, rng: RandomNumberGenerator) -> void:
	var count = 46
	for i in count:
		var a = TAU * i / count + rng.randf_range(-0.05, 0.05)
		var r = rng.randf_range(32.5, 34.5)
		var x = clampi(roundi(cos(a) * r * 1.08), -34, 33)
		var z = clampi(roundi(sin(a) * r * 1.08), -34, 33)
		if z <= -28 and absi(x) <= 28:
			continue
		if x >= 28 and absi(z) <= 28:
			continue
		if absi(x - 26) <= 2 and absi(z + 28) <= 2:
			continue
		if x >= 9 and x <= 25 and z >= 21 and z <= 30:
			continue
		Kit.spruce(w, x, z, rng)


# ----------------------------------------------------------- districts ---

static func _expansion(w: VW, rng: RandomNumberGenerator) -> void:
	# Broad routes connect the outer districts through the original schoolyard.
	for axis in [0, 1]:
		for step in range(-77, 78):
			for width in range(-2, 3):
				var x: int = step if axis == 0 else width
				var z: int = width + 12 if axis == 0 else step
				var top = w.top_surface(x, z)
				if top <= 4:
					w.set_block(x, top - 1, z, VW.PATH)
	# Orchard, tower terraces, sand court, and timber platforms.
	for center in [Vector2i(-43, -43), Vector2i(43, -43), Vector2i(43, 40), Vector2i(-43, 40)]:
		var ground = 1 if center.y > 0 else 2
		for x in range(center.x - 14, center.x + 15):
			for z in range(center.y - 13, center.y + 14):
				w.fill(Vector3i(x, 0, z), Vector3i(x, 9, z), VW.AIR)
				w.fill(Vector3i(x, -1, z), Vector3i(x, ground - 1, z), VW.SAND if center.x > 0 and center.y > 0 else VW.GRASS)
		for offset in [Vector2i(-7, -7), Vector2i(7, 7), Vector2i(-7, 7), Vector2i(7, -7)]:
			var cx: int = center.x + offset.x
			var cz: int = center.y + offset.y
			var block = VW.PLANKS if center.x < 0 else VW.STONE_BRICK
			for tier in 3:
				var radius = 3 - tier
				w.fill(Vector3i(cx - radius, ground + tier, cz - radius), Vector3i(cx + radius, ground + tier, cz + radius), block)
		for x in range(center.x - 4, center.x + 5):
			for z in range(center.y - 4, center.y + 5):
				w.set_block(x, ground - 1, z, VW.PATH)
		for dx in [-10, 10]:
			w.fill(Vector3i(center.x + dx, ground, center.y - 2), Vector3i(center.x + dx, ground, center.y + 2), VW.LOG)
		if center.x < 0 and center.y < 0:
			for offset in [Vector2i(-11, 0), Vector2i(11, 0), Vector2i(0, -10), Vector2i(0, 10)]:
				Kit.oak(w, center.x + offset.x, center.y + offset.y, rng)
	# Climbable stepping shelters along every long route.
	for x in [-48, -32, -16, 16, 32, 48]:
		for z in [-24, 24]:
			var base = mini(3, w.top_surface(x, z))
			w.fill(Vector3i(x - 2, base, z - 2), Vector3i(x + 2, base, z + 2), VW.COBBLE)
			w.fill(Vector3i(x - 1, base + 1, z - 1), Vector3i(x + 1, base + 1, z + 1), VW.STONE_BRICK)
	# Boundary fence is a visible physical limit, with a walkable inner route.
	for i in range(-79, 80):
		for p in [Vector2i(i, -79), Vector2i(i, 79), Vector2i(-79, i), Vector2i(79, i)]:
			var top = w.top_surface(p.x, p.y)
			w.fill(Vector3i(p.x, top, p.y), Vector3i(p.x, top + 2, p.y), VW.LOG)


static func _outer_gardens(w: VW, rng: RandomNumberGenerator) -> void:
	for center in [Vector2i(-65, -61), Vector2i(65, -61), Vector2i(65, 62), Vector2i(-65, 62)]:
		var ground = 2
		w.fill(Vector3i(center.x - 9, -1, center.y - 9), Vector3i(center.x + 9, ground - 1, center.y + 9), VW.GRASS)
		w.fill(Vector3i(center.x - 9, ground, center.y - 9), Vector3i(center.x + 9, 12, center.y + 9), VW.AIR)
		w.fill(Vector3i(center.x - 5, ground - 1, center.y - 5), Vector3i(center.x + 5, ground - 1, center.y + 5), VW.PATH)
		for dx in [-5, 5]:
			for dz in [-5, 5]:
				w.fill(Vector3i(center.x + dx, ground, center.y + dz), Vector3i(center.x + dx, ground + 3, center.y + dz), VW.LOG)
		w.fill(Vector3i(center.x - 6, ground + 4, center.y - 6), Vector3i(center.x + 6, ground + 4, center.y + 6), VW.PLANKS)
		for dx in [-3, 3]:
			w.fill(Vector3i(center.x + dx, ground, center.y - 2), Vector3i(center.x + dx, ground, center.y + 2), VW.PLANKS)
			w.fill(Vector3i(center.x + dx - 1, ground + 1, center.y - 2), Vector3i(center.x + dx + 1, ground + 1, center.y + 2), VW.PLANKS)
		for offset in [Vector2i(-9, 0), Vector2i(9, 0), Vector2i(0, -9), Vector2i(0, 9)]:
			Kit.oak(w, center.x + offset.x, center.y + offset.y, rng)
		for tier in 3:
			w.fill(Vector3i(center.x - 3 + tier, ground + tier, center.y + 7), Vector3i(center.x + 3 - tier, ground + tier, center.y + 8), VW.STONE_BRICK)
	# Smaller garden beds, stone edging and seating by the original school and court.
	for center in [Vector2i(-11, -11), Vector2i(-27, -5), Vector2i(7, 18), Vector2i(-8, 20)]:
		var top = mini(2, w.top_surface(center.x, center.y))
		w.fill(Vector3i(center.x - 2, top, center.y - 1), Vector3i(center.x + 2, top, center.y + 1), VW.STONE_BRICK)
		w.fill(Vector3i(center.x - 1, top, center.y), Vector3i(center.x + 1, top, center.y), VW.GRASS)
