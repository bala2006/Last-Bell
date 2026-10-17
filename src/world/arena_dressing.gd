extends RefCounted
## Detail follows solid arena surfaces. Gameplay cells, collision and RNG are untouched.

const Library = preload("res://src/world/asset_library.gd")
const Arenas = preload("res://src/data/arenas.gd")

static func build(props: Node3D, arena: String) -> void:
	var theme: Dictionary = Arenas.get_arena(arena)["theme"]
	var game: Node3D = props.get("g")
	var world: Node3D = game.get("world")
	var kit := LastBellMeshKit.new()
	var batches := {"city": [], "furniture": [], "nature": [], "blocks": []}
	match arena:
		"schoolyard": _school(kit, batches, world)
		"office": _office(kit, batches, world)
		"prison": _prison(kit, batches)
		"stadium": _stadium(kit, batches)
	var root := Node3D.new()
	root.name = "CuratedDressing"
	props.add_child(root)
	var info: Dictionary = game.get("map_info")
	_pennants(root, kit, info.get("bunting", []), arena)
	for center: Vector3 in info.get("nets", []): _basket_net(kit, center)
	if arena == "prison": _basket_net(kit, Vector3(12.5, 3.6, 18.1))
	var unit := BoxMesh.new()
	unit.size = Vector3.ONE
	var trim: MeshInstance3D = kit.commit(root, false, unit.get_faces())
	if trim != null:
		trim.name = "ArchitecturalTrim"
		trim.material_override = Library.material("blocks", theme)
		trim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.set_meta("detail_boxes", kit.box_count())
	for family: String in batches:
		if not batches[family].is_empty(): root.add_child(Library.scatter(family, batches[family], theme))

static func _box(kit: LastBellMeshKit, size: Vector3, at: Vector3, color: String) -> void:
	kit.box(size, at, Color(color), false, Vector3.ZERO)

## Base is the bottom centre in metres, independent of the pack's modelling scale.
static func _fit(batches: Dictionary, family: String, model: String, base: Vector3, dimensions: Vector3, yaw := 0.0) -> void:
	var mesh := Library.geometry(family, model)
	if mesh == null: return
	var bounds := mesh.get_aabb()
	var basis := Basis(Vector3.UP, yaw) * Basis.from_scale(dimensions / bounds.size)
	var anchor := Vector3(bounds.get_center().x, bounds.position.y, bounds.get_center().z)
	batches[family].append([model, Transform3D(basis, base - basis * anchor)])

static func _plant(batches: Dictionary, model: String, base: Vector3, height: float, yaw := 0.0) -> void:
	var mesh := Library.geometry("nature", model)
	if mesh == null: return
	_fit(batches, "nature", model, base, mesh.get_aabb().size * (height / mesh.get_aabb().size.y), yaw)

static func _garden(batches: Dictionary, world: Node3D, center: Vector2i, radius: Vector2i) -> void:
	for x in range(center.x - radius.x, center.x + radius.x + 1):
		for z in range(center.y - radius.y, center.y + radius.y + 1):
			var pattern := posmod(x * 19 + z * 31, 7)
			if pattern > 3: continue
			for y in range(4, -2, -1):
				if world.get_block(x, y, z) != 1: continue
				if world.get_block(x, y + 1, z) != 0: break
				_plant(batches, "flower_yellowA" if pattern == 0 else "grass_large", Vector3(x + 0.5, y + 1.0, z + 0.5), 0.38 if pattern == 0 else 0.27, x * 0.71 + z * 0.39)
				break

static func _school(kit: LastBellMeshKit, batches: Dictionary, world: Node3D) -> void:
	for y in [5.72, 6.88, 7.86]:
		_box(kit, Vector3(13.08, 0.16, 0.13), Vector3(-18.5, y, -7.96), "#f6dfb0")
		_box(kit, Vector3(0.13, 0.16, 14.05), Vector3(-25.04, y, -15.0), "#f6dfb0")
	for x in [-24.87, -12.13]:
		_box(kit, Vector3(0.22, 5.7, 0.13), Vector3(x, 2.85, -7.95), "#f6dfb0")
	# The low plinth stops at the school doorway.
	for run: Array in [[-22.5, 4.9], [-15.0, 5.9]]:
		_box(kit, Vector3(run[1], 0.28, 0.1), Vector3(run[0], 0.22, -7.95), "#b8a789")
	for x in [-23, -17, -14]:
		for side in [-0.49, 0.49]:
			_box(kit, Vector3(0.08, 2.06, 0.13), Vector3(x + 0.5 + side, 3.0, -7.91), "#315a82")
		for y in [1.96, 3.01, 4.05]:
			_box(kit, Vector3(1.12, 0.1, 0.17), Vector3(x + 0.5, y, -7.9), "#f6dfb0")
	for z in [-20.5, -17.5, -14.5, -11.5]:
		for y in [1.96, 4.05]:
			_box(kit, Vector3(0.13, 0.1, 1.08), Vector3(-25.05, y, z), "#f6dfb0")
	_box(kit, Vector3(2.2, 0.18, 0.22), Vector3(-19.0, 3.12, -7.94), "#f6dfb0")
	for x in [-20.08, -17.92]:
		_box(kit, Vector3(0.12, 3.0, 0.18), Vector3(x, 1.5, -7.94), "#315a82")
	for y in [10.9, 11.88]:
		_box(kit, Vector3(3.12, 0.16, 3.12), Vector3(-18.5, y, -15.5), "#ffca55")
	_box(kit, Vector3(1.05, 0.82, 0.06), Vector3(-18.5, 11.4, -13.96), "#fff0cc")
	_box(kit, Vector3(0.065, 0.25, 0.035), Vector3(-18.5, 11.51, -13.91), "#315a82")
	_box(kit, Vector3(0.28, 0.06, 0.035), Vector3(-18.39, 11.4, -13.91), "#315a82")
	for x in [-22, -19, -16]:
		for z in [-18, -15, -12]:
			_fit(batches, "furniture", "book_set", Vector3(x + 1.0, 1.015, z + 0.5), Vector3(0.78, 0.18, 0.48), 0.12)
	for z in [13.5, 18.5]:
		_fit(batches, "furniture", "book_set", Vector3(-21.5, 2.015, z), Vector3(0.72, 0.15, 0.46), -0.2)
	for center in [Vector2i(-11, -11), Vector2i(-27, -5), Vector2i(7, 18), Vector2i(-8, 20)]:
		_garden(batches, world, center, Vector2i(3, 2))
	for i in 7:
		_plant(batches, "tree_blocks" if i % 2 == 0 else "tree_cone", Vector3(-57 + i * 19, -0.2, -88), 9.0 + (i % 3) * 2.0, i * 0.7)
	for x in [20.5, 24.5]:
		for y in [0.18, 3.85]:
			_box(kit, Vector3(1.04, 0.12, 1.04), Vector3(x, y, -4.5), "#68756b")
	for x in range(20, 25):
		_box(kit, Vector3(0.8, 0.07, 0.04), Vector3(x + 0.5, 4.72, -3.97), "#e9bd75")
	for x in [-12.5, 13.5]:
		for y in [0.35, 0.72, 1.3, 1.72]:
			_box(kit, Vector3(0.045, 0.07, 13.0), Vector3(x + (0.53 if x < 0 else -0.53), y, 15.5), "#e2b27b")

static func _office(kit: LastBellMeshKit, batches: Dictionary, world: Node3D) -> void:
	for y in [3.92, 7.92, 11.92]:
		_box(kit, Vector3(31.05, 0.18, 0.12), Vector3(0.5, y, -16.95), "#d9e4ea")
		for x in [-15.05, 16.05]:
			_box(kit, Vector3(0.12, 0.18, 23.1), Vector3(x, y, -28.5), "#d9e4ea")
	for x in [-14.5, -10.5, -6.5, 5.5, 9.5, 13.5, 15.5]:
		_box(kit, Vector3(0.1, 11.75, 0.1), Vector3(x, 6.0, -16.94), "#203c55")
	for y in [5.9, 9.9]:
		_box(kit, Vector3(30.0, 0.055, 0.08), Vector3(0.5, y, -16.91), "#91b7cf")
	for x in [-11, 11]:
		_box(kit, Vector3(6.0, 0.22, 0.12), Vector3(x, 11.58, -16.9), "#4ed9e8")
	for y in [4.0, 8.0]:
		for x in [-9, -4, 4, 9]:
			for z in [-37, -33, -25]:
				_fit(batches, "furniture", "book_set", Vector3(x + 0.7, y + 1.015, z + 0.6), Vector3(0.65, 0.14, 0.4), 0.08)
	for x in [-4, 0, 4]:
		_fit(batches, "furniture", "book_set", Vector3(x + 0.5, 1.015, -23.5), Vector3(0.8, 0.16, 0.5))
	for center in [Vector2i(-9, 9), Vector2i(9, 9)]:
		_garden(batches, world, center, Vector2i(1, 1))
	for y in [3.82, 7.82]:
		for z in [-14.04, 15.04]:
			_box(kit, Vector3(21.0, 0.18, 0.1), Vector3(30.5, y, z), "#324d66")
		_box(kit, Vector3(0.1, 0.18, 29.0), Vector3(41.04, y, 0.5), "#324d66")
	for z in [-13.5, -7.5, -1.5, 4.5, 10.5, 14.5]:
		_box(kit, Vector3(0.08, 0.34, 0.82), Vector3(41.04, 1.25, z), "#efd476")
	for y in [13.2, 15.2, 17.2, 19.2]:
		_box(kit, Vector3(1.04, 0.08, 1.04), Vector3(12.5, y, -36.5), "#d4e1e7")
	for i in 7:
		_fit(batches, "city", ["building_A", "building_C", "building_F"][i % 3], Vector3(-57 + i * 19, -0.5, -90), Vector3(13, 16 + (i % 3) * 6, 11))

static func _prison(kit: LastBellMeshKit, batches: Dictionary) -> void:
	for side in [-1.0, 1.0]:
		var front: float = -24.95 if side < 0 else 25.95
		for y in [3.8, 7.78]:
			_box(kit, Vector3(61.05, 0.18, 0.1), Vector3(0.5, y, front), "#e9a55c")
		for x in [-29.5, -24.5, -19.5, -14.5, -9.5, 10.5, 15.5, 20.5, 25.5, 30.5]:
			_box(kit, Vector3(0.18, 7.75, 0.12), Vector3(x, 3.9, front), "#657078")
		for x in range(-26, 31, 4):
			if absi(x) < 4: continue
			for y in [1.0, 2.0, 5.0, 6.0]:
				_box(kit, Vector3(1.12, 0.08, 0.15), Vector3(x + 0.5, y, front), "#59646a")
		for tier in [0.0, 4.0]:
			for x in range(-29, 30, 5):
				if absi(x) <= 4: continue
				_fit(batches, "furniture", "pillow_A", Vector3(x + 0.5, tier + 1.015, side * 49 + 0.5), Vector3(0.65, 0.13, 0.66))
		_box(kit, Vector3(114.0, 0.18, 0.12), Vector3(0.5, 4.85, side * 57 + (1.05 if side < 0 else -0.05)), "#ae8f66")
	for x in [-58, 58]:
		for z in [-58, 58]:
			_box(kit, Vector3(5.12, 0.18, 5.12), Vector3(x + 0.5, 12.86, z + 0.5), "#e9a55c")
			for offset in [-1.5, 1.5]:
				_box(kit, Vector3(0.14, 3.9, 0.08), Vector3(x + 0.5 + offset, 10.9, z + 3.04), "#77868b")
	for x in [-16, -12]:
		for z in [8, 12]:
			_box(kit, Vector3(2.8, 0.09, 0.09), Vector3(x + 1.5, 1.6, z + 0.5), "#c6cccd")
			for end in [0.35, 2.65]:
				_box(kit, Vector3(0.16, 0.5, 0.5), Vector3(x + end, 1.6, z + 0.5), "#404d55")
	_fit(batches, "city", "watertower", Vector3(-48, 0, -88), Vector3(9, 18, 9))
	_fit(batches, "city", "dumpster", Vector3(51, 0, -86), Vector3(4, 2.8, 2.8))
	for x in [-65, -28, 22, 65]:
		_plant(batches, "cactus_short", Vector3(x, 0, -85), 4.5, x * 0.17)
		_fit(batches, "nature", "rock_largeA", Vector3(x + 6, 0, -87), Vector3(4, 2.2, 3.3), x * 0.3)

static func _stadium(kit: LastBellMeshKit, batches: Dictionary) -> void:
	for side in [-1.0, 1.0]:
		var color := "#e2606b" if side < 0 else "#4c9ee5"
		var rear: float = -49.95 if side < 0 else 50.95
		for y in [8.2, 11.7]:
			_box(kit, Vector3(100.0, 0.22, 0.1), Vector3(0.5, y, rear), color)
		for x in [-35, -21, 21, 35]:
			_box(kit, Vector3(2.8, 2.45, 0.09), Vector3(x, 9.85, rear), color)
			_box(kit, Vector3(0.26, 1.95, 0.04), Vector3(x, 9.85, rear - side * 0.07), "#ffe5ab")
		for x in [-8.5, 9.5]:
			_box(kit, Vector3(10.8, 0.12, 0.08), Vector3(x, 0.22, side * 32 + (1.05 if side < 0 else -0.05)), color)
		# Fans are shallow relief on solid tier risers, with gaps at tunnels and aisles.
		for row in 4:
			var depth: float = 37.0 + row * 2.0
			var front: float = side * depth + (1.035 if side < 0 else -0.035)
			var top: float = 3.0 + row
			for column in 53:
				var x := -39.0 + column * 1.5
				if absf(x) < 4.0 or posmod(floori(x), 10) == 5: continue
				var shirt: String = [color, "#f3d386", "#506c91", "#74b1a1"][posmod(column + row, 4)]
				_box(kit, Vector3(0.31, 0.29, 0.055), Vector3(x, top - 0.19, front), ["#e8b98d", "#b98062", "#f1ccaa"][column % 3])
				_box(kit, Vector3(0.62, 0.48, 0.05), Vector3(x, top - 0.58, front), shirt)
		var booth_front: float = -51.95 if side < 0 else 52.95
		for x in [-7.5, 8.5]:
			_box(kit, Vector3(5.06, 0.2, 0.13), Vector3(x, 3.78, booth_front), color)
			for dx in [-2.38, 2.38]:
				_box(kit, Vector3(0.12, 3.6, 0.1), Vector3(x + dx, 1.8, booth_front), "#e3d9bb")
	# The trophy is at z=55, on seven- and five-metre pedestal tiers.
	_box(kit, Vector3(7.04, 0.12, 7.04), Vector3(0.5, 0.82, 55.5), "#d9b96c")
	_box(kit, Vector3(5.04, 0.12, 5.04), Vector3(0.5, 1.84, 55.5), "#ffd166")
	for x in [-57, -27, 27, 57]:
		_fit(batches, "city", "streetlight", Vector3(x, 0, 86), Vector3(2, 10, 2), PI)
		_fit(batches, "city", "trash_A", Vector3(x + 3, 0, 85), Vector3(0.9, 1.4, 0.9))
	for side in [-1.0, 1.0]:
		var x: float = side * 39 + (1.02 if side < 0 else -0.02)
		for z in range(-3, 4):
			_beam(kit, Vector3(x, 0.15, z + 0.5), Vector3(x, 3.84, z + 0.5), 0.025, "#cad8d0")
		for y in [0.55, 1.3, 2.05, 2.8, 3.55]:
			_beam(kit, Vector3(x, y, -2.95), Vector3(x, y, 3.95), 0.025, "#cad8d0")

static func _beam(kit: LastBellMeshKit, a: Vector3, b: Vector3, thickness: float, color: String) -> void:
	var direction := b - a
	var rotation := Basis(Quaternion(Vector3.UP, direction.normalized())).get_euler() * (180.0 / PI)
	kit.box(Vector3(thickness, direction.length(), thickness), (a + b) * 0.5, Color(color), false, rotation)

static func _basket_net(kit: LastBellMeshKit, center: Vector3) -> void:
	for i in 12:
		var angle := i * TAU / 12.0
		var next := (i + 1) * TAU / 12.0
		_beam(kit, center + Vector3(cos(angle) * 0.31, -0.03, sin(angle) * 0.31), center + Vector3(cos(next) * 0.18, -0.55, sin(next) * 0.18), 0.018, "#e6e5d6")
		for ring in [1, 2, 3]:
			var radius := lerpf(0.31, 0.18, ring / 3.0)
			_beam(kit, center + Vector3(cos(angle) * radius, -ring * 0.18, sin(angle) * radius), center + Vector3(cos(next) * radius, -ring * 0.18, sin(next) * radius), 0.012, "#e6e5d6")

static func _pennants(root: Node3D, kit: LastBellMeshKit, spans: Array, arena: String) -> void:
	if spans.is_empty(): return
	var builder := SurfaceTool.new()
	builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	var palette := [Color("#e7ac52"), Color("#68b3c7"), Color("#b184be"), Color("#93ad65")]
	if arena == "stadium": palette = [Color("#e2606b"), Color("#f6d788"), Color("#4c9ee5"), Color("#e5e4d6")]
	for span: Array in spans:
		var a: Vector3 = span[0]
		var b: Vector3 = span[1]
		var count := maxi(8, floori(a.distance_to(b) / 0.8))
		var previous := a
		for i in range(1, count + 1):
			var p := a.lerp(b, float(i) / count) - Vector3(0, sin(float(i) / count * PI) * 0.4, 0)
			_beam(kit, previous, p, 0.018, "#665b4c")
			var middle := (previous + p) * 0.5
			var half := (p - previous).normalized() * 0.27
			for vertex in [middle - half, middle + half, middle + Vector3(0.06, -0.53, 0.025)]:
				builder.set_color(palette[i % palette.size()])
				builder.add_vertex(vertex)
			previous = p
	builder.generate_normals()
	var flags := MeshInstance3D.new()
	flags.name = "ArenaPennants"
	flags.mesh = builder.commit()
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.roughness = 0.95
	flags.material_override = material
	flags.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(flags)
