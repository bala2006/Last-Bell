extends RefCounted
## Align imported tree silhouettes with the existing authoritative tree locations.
## Voxel logs, leaves, collision and navigation remain in VoxelWorld.

const Library = preload("res://src/world/asset_library.gd")

static func build(world: Node3D) -> Node3D:
	var placements: Array = []
	for tree: Dictionary in world.trees:
		var height: float = tree["height"]
		var tall := height >= 7.0
		var model := "tree_cone" if tall else "tree_blocks"
		var mesh := Library.geometry("nature", model)
		if mesh == null: continue
		var bounds := mesh.get_aabb()
		# The source models are toy-sized. Match the established 5/7 m canopy width
		# and total height; a fixed trunk anchor keeps existing collision readable.
		var width := 6.5 if tall else 4.8
		var scale := Vector3(width / bounds.size.x, (height + 2.0) / bounds.size.y, width / bounds.size.z)
		var basis := Basis.IDENTITY.scaled(scale)
		var center := Vector3(bounds.get_center().x, bounds.position.y, bounds.get_center().z)
		var origin: Vector3 = tree["position"] - basis * center
		placements.append([model, Transform3D(basis, origin)])
	for index in world.plants.size():
		if index % 7 != 0: continue
		var plant: Array = world.plants[index]
		var model: String = ["grass_large", "flower_yellowA", "plant_bushSmall"][index % 3]
		var mesh := Library.geometry("nature", model)
		var bounds := mesh.get_aabb()
		var height := 0.28 if model != "plant_bushSmall" else 0.48
		var scale := height / bounds.size.y
		var basis := Basis(Vector3.UP, float(index % 17) * 0.37).scaled(Vector3.ONE * scale)
		var anchor := Vector3(bounds.get_center().x, bounds.position.y, bounds.get_center().z)
		var position: Vector3 = plant[0]
		placements.append([model, Transform3D(basis, position - basis * anchor)])
	var theme: Dictionary = preload("res://src/data/arenas.gd").get_arena(world.get_parent().arena_id)["theme"]
	return Library.scatter("nature", placements, theme, "ImportedForest")
