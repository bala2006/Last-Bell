extends RefCounted
const Library = preload("res://src/world/asset_library.gd")

static func plan(world: Node3D, arena: String) -> Dictionary:
	if world.has_meta("imported_interiors"): return world.get_meta("imported_interiors")
	var result := {"hidden": world.tree_logs.duplicate(), "furniture": [], "city": []}
	if arena == "schoolyard":
		for x in [-22, -19, -16]:
			for z in [-18, -15, -12]:
				_hide(result, Vector3i(x, 0, z), Vector3i(2, 1, 1))
				_fit(result, "furniture", "table_small", Vector3(x + 1, 0, z + 0.5), Vector3(2, 1, 1))
				_fit(result, "furniture", "chair_A", Vector3(x + 1, 0, z + 1.4), Vector3(0.65, 1, 0.65))
	if arena == "office":
		for y in [4, 8]:
			for x in [-9, -4, 4, 9]:
				for z in [-37, -33, -25]:
					_hide(result, Vector3i(x - 1, y, z), Vector3i(3, 1, 1))
					_fit(result, "furniture", "table_medium_long", Vector3(x + 0.5, y, z + 0.5), Vector3(3, 1, 1))
					_fit(result, "furniture", "chair_A", Vector3(x + 0.5, y, z + 1.7), Vector3(0.8, 1.2, 0.8))
	if arena == "prison":
		for side in [-1, 1]:
			for y in [0, 4]:
				for depth in [27, 49]:
					for x in range(-29, 30, 5):
						if absi(x) <= 4: continue
						_hide(result, Vector3i(x, y, side * depth), Vector3i(2, 1, 1))
						_fit(result, "furniture", "bed_single_A", Vector3(x + 1, y, side * depth + 0.5), Vector3(2, 1, 1))
	if arena == "stadium":
		for x in [-10, 5]:
			_hide(result, Vector3i(x, 0, 29), Vector3i(6, 1, 1))
			_fit(result, "city", "bench", Vector3(x + 3, 0, 29.5), Vector3(6, 1, 1))
	if arena in ["office", "prison"]:
		# The exact tire/glass signature identifies cars placed by MapKit, including
		# randomized parking rows, without consuming the authoritative RNG.
		for y in [0, 4, 8]:
			for x in range(-78, 77):
				for z in range(-78, 75):
					if world.get_block(x, y, z) == 21 and world.get_block(x + 1, y, z) == 21 and world.get_block(x, y, z + 3) == 21 and world.get_block(x + 1, y, z + 3) == 21 and world.get_block(x, y + 1, z + 1) == 12 and world.get_block(x + 1, y + 1, z + 1) == 12:
						_hide(result, Vector3i(x, y, z), Vector3i(2, 2, 4))
						_fit(result, "city", "car_police" if arena == "prison" else "car_sedan", Vector3(x + 1, y, z + 2), Vector3(2, 2, 4))
	world.set_meta("imported_interiors", result)
	return result

static func _hide(result: Dictionary, corner: Vector3i, size: Vector3i) -> void:
	for x in size.x:
		for y in size.y:
			for z in size.z:
				result["hidden"][corner + Vector3i(x, y, z)] = true

static func _fit(result: Dictionary, family: String, name: String, anchor: Vector3, size: Vector3) -> void:
	var bounds := Library.geometry(family, name).get_aabb()
	var basis := Basis.IDENTITY.scaled(size / bounds.size)
	var center := Vector3(bounds.get_center().x, bounds.position.y, bounds.get_center().z)
	result[family].append([name, Transform3D(basis, anchor - basis * center)])

static func build(props: Node3D, world: Node3D, arena: String) -> void:
	var records := plan(world, arena)
	var theme: Dictionary = preload("res://src/data/arenas.gd").get_arena(arena)["theme"]
	var root := Node3D.new()
	root.name = "ImportedInteriors"
	props.add_child(root)
	for family in ["furniture", "city"]:
		if not records[family].is_empty(): root.add_child(Library.scatter(family, records[family], theme))
