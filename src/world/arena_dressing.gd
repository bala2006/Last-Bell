extends RefCounted
## Presentation only. All structural trim sits on existing walls or above head height.
## No collision, navigation, random gameplay state or save data is created here.

const Library = preload("res://src/world/asset_library.gd")
const Arenas = preload("res://src/data/arenas.gd")

static func build(props: Node3D, arena: String) -> void:
	var theme: Dictionary = Arenas.get_arena(arena)["theme"]
	var kit := LastBellMeshKit.new()
	var batches := {"city": [], "furniture": [], "nature": [], "blocks": []}
	match arena:
		"schoolyard": _school(kit, batches)
		"office": _office(kit, batches)
		"prison": _prison(kit, batches)
		"stadium": _stadium(kit, batches)
	var root := Node3D.new()
	root.name = "CuratedDressing"
	props.add_child(root)
	var unit := BoxMesh.new()
	unit.size = Vector3.ONE
	var trim: MeshInstance3D = kit.commit(root, false, unit.get_faces())
	if trim != null:
		trim.name = "ArchitecturalTrim"
		trim.material_override = Library.material("blocks", theme)
		trim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for family: String in batches:
		if not batches[family].is_empty():
			root.add_child(Library.scatter(family, batches[family], theme))

static func _box(kit: LastBellMeshKit, size: Vector3, at: Vector3, color: String) -> void:
	kit.box(size, at, Color(color), false, Vector3.ZERO)

static func _place(batches: Dictionary, family: String, model: String, at: Vector3, size := 1.0, yaw := 0.0) -> void:
	batches[family].append([model, Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * size), at)])

static func _school(kit: LastBellMeshKit, batches: Dictionary) -> void:
	# Cream cornices and blue window frames clarify the original brick silhouette.
	for y in [1.1, 5.65, 6.85]:
		_box(kit, Vector3(13.0, 0.18, 0.12), Vector3(-18.5, y, -7.94), "#f6dfb0")
	for x in [-24.85, -12.05]:
		_box(kit, Vector3(0.22, 5.7, 0.12), Vector3(x, 2.85, -7.94), "#f6dfb0")
	for x in [-23, -20, -17, -14]:
		for side in [-0.53, 0.53]:
			_box(kit, Vector3(0.12, 2.2, 0.12), Vector3(x + 0.5 + side, 3.0, -7.91), "#315a82")
		for y in [1.94, 4.06]:
			_box(kit, Vector3(1.18, 0.12, 0.16), Vector3(x + 0.5, y, -7.9), "#f6dfb0")
	# Tower cornices and a crown-shaped finial, all inside its existing cap.
	for y in [10.9, 11.9]:
		_box(kit, Vector3(3.25, 0.16, 3.25), Vector3(-18.5, y, -15.5), "#ffca55")
	for x in [-19.3, -18.5, -17.7]:
		_box(kit, Vector3(0.3, 0.65, 0.3), Vector3(x, 12.3, -15.5), "#ffca55")
	# Books and furniture overlay the authoritative desk blocks.
	for x in [-22, -19, -16]:
		for z in [-18, -15, -12]:
			_place(batches, "furniture", "book_set", Vector3(x + 0.5, 1.03, z + 0.5), 0.65)
	for x in [-24, -14]:
		_place(batches, "furniture", "shelf_A_small", Vector3(x + 0.5, 0.02, -20.5), 0.75)
	# Nature is outside the playable wall. No new pass-through obstacles in the yard.
	for x in [-30, -15, 0, 15, 30]:
		_place(batches, "nature", "tree_blocks", Vector3(x, 0, -82), 3.5)
	for x in [-22, -15]:
		_place(batches, "nature", "flower_yellowA", Vector3(x, 6.08, -9.5), 0.7)
		_place(batches, "city", "box_A", Vector3(x, 6.0, -9.5), 0.6)

static func _office(kit: LastBellMeshKit, batches: Dictionary) -> void:
	for y in [0.15, 3.95, 7.95, 11.95]:
		_box(kit, Vector3(31.0, 0.16, 0.1), Vector3(0.5, y, -16.96), "#d9e4ea")
	for x in [-14.9, -9.5, -4.5, 5.5, 10.5, 15.9]:
		_box(kit, Vector3(0.12, 11.7, 0.1), Vector3(x, 6.0, -16.94), "#203c55")
	# Cyan address bands stay on the solid fascia, leaving the entrance clear.
	for x in [-11, 11]:
		_box(kit, Vector3(6.0, 0.22, 0.12), Vector3(x, 11.6, -16.9), "#4ed9e8")
	for y in [4.0, 8.0]:
		for x in [-9, -4, 4, 9]:
			for z in [-37, -33, -25]:
				_place(batches, "furniture", "book_set", Vector3(x + 0.5, y + 1.02, z + 0.6), 0.55)
	# Lobby art and seating occupy existing raised marble planters.
	for x in [-10.5, 10.5]:
		_place(batches, "nature", "plant_bushSmall", Vector3(x, 1.0, -10.5), 1.4)
		_place(batches, "city", "bench", Vector3(x, 1.0, 10.5), 1.3, PI)
	for x in [-18, 18]:
		_place(batches, "city", "streetlight", Vector3(x, 0, 45), 2.5)
	# A distant skyline sits outside the 160 m collision grid.
	for i in 7:
		_place(batches, "city", ["building_A", "building_C", "building_F"][i % 3], Vector3(-54 + i * 18, -1, -87), 5.0)
	for x in [-11, 11]:
		_place(batches, "blocks", "metal", Vector3(x, 12.05, -34), 1.3)

static func _prison(kit: LastBellMeshKit, batches: Dictionary) -> void:
	# Orange security bands and buttress caps sit on existing block faces.
	for side in [-1.0, 1.0]:
		var front: float = -24.94 if side < 0 else 25.94
		for y in [3.8, 7.8]:
			_box(kit, Vector3(61.0, 0.18, 0.1), Vector3(0.5, y, front), "#e9a55c")
		for x in [-28, -20, -12, 12, 20, 28]:
			_box(kit, Vector3(0.3, 7.9, 0.16), Vector3(x + 0.5, 4.0, front), "#4c5860")
		# Bedding is layered on existing cell bunks, never across cell doors.
		for x in [-26, -16, 16, 26]:
			_place(batches, "furniture", "pillow_A", Vector3(x, 1.05, side * 48), 0.85)
			_place(batches, "furniture", "book_set", Vector3(x, 4.08, side * 48), 0.6)
	for x in [-58, 58]:
		for z in [-58, 58]:
			_box(kit, Vector3(5.3, 0.3, 5.3), Vector3(x + 0.5, 10.1, z + 0.5), "#e9a55c")
	# Utility silhouettes and vegetation outside the playable perimeter.
	_place(batches, "city", "watertower", Vector3(-67, 0, -65), 4.5)
	_place(batches, "city", "dumpster", Vector3(67, 0, -65), 2.0)
	for x in [-50, -30, 30, 50]:
		_place(batches, "nature", "cactus_short", Vector3(x, 0, -83), 3.0)
		_place(batches, "nature", "rock_largeA", Vector3(x + 6, 0, -84), 2.8)

static func _stadium(kit: LastBellMeshKit, batches: Dictionary) -> void:
	# Team bands follow the existing stand faces without covering the pitch.
	for side in [-1.0, 1.0]:
		var color := "#ec616b" if side < 0 else "#4c9ee5"
		for y in [5.05, 9.05]:
			_box(kit, Vector3(78, 0.28, 0.12), Vector3(0.5, y, side * 41.0), color)
		for x in [-28, -14, 14, 28]:
			_box(kit, Vector3(2.8, 2.6, 0.08), Vector3(x, 10.4, side * 41.0), color)
			_box(kit, Vector3(0.3, 2.2, 0.1), Vector3(x, 10.4, side * 40.94), "#ffe5ab")
		# Sculpted fixtures on the existing dugout roofs.
		for x in [-21, 21]:
			_place(batches, "city", "box_A", Vector3(x, 3.0, side * 29.5), 0.8)
			_place(batches, "furniture", "book_set", Vector3(x, 3.8, side * 29.5), 0.6)
	# Trophy plaza pedestal accents, within the existing solid trophy base.
	for y in [0.4, 0.8]:
		_box(kit, Vector3(4.4, 0.12, 4.4), Vector3(0.5, y, 65.5), "#ffd166")
	for x in [-62, -48, 48, 62]:
		_place(batches, "city", "streetlight", Vector3(x, 0, 67), 3.5)
		_place(batches, "city", "trash_A", Vector3(x + 1.4, 0, 67), 1.3)
	# Seat-back crowd cards: one merged mesh, no animation nodes or transparent quads.
	for side in [-1.0, 1.0]:
		for row in 3:
			for column in 28:
				var x := -38.0 + column * 2.8
				if absf(x) < 5.0: continue
				var y := 4.4 + row * 1.2
				var z: float = side * (37.0 + row * 1.4)
				_box(kit, Vector3(0.32, 0.34, 0.32), Vector3(x, y + 0.55, z), "#e8b98d")
				_box(kit, Vector3(0.6, 0.55, 0.3), Vector3(x, y + 0.12, z), ["#344870", "#d95364", "#f6d17a", "#4bada7"][column % 4])
