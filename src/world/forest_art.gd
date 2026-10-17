extends RefCounted
## Align imported tree silhouettes with the existing authoritative tree locations.
## Voxel logs, leaves, collision and navigation remain in VoxelWorld.

const Library = preload("res://src/world/asset_library.gd")
const MAX_PLANT_INSTANCES := 1200

static func build(world: Node3D) -> Node3D:
	var records := layout(world)
	var theme: Dictionary = preload("res://src/data/arenas.gd").get_arena(world.get_parent().arena_id)["theme"]
	var root := Library.scatter("nature", records["placements"], theme, "ImportedForest")
	root.set_meta("ground_instances", records["ground_count"])
	root.set_meta("tree_instances", world.trees.size())
	for batch in root.get_children():
		var tree := String(batch.name).begins_with("tree_")
		batch.set_meta("foliage_layer", "tree" if tree else "ground")
		if not tree: batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return root

## Placement records are also usable by headless checks, without GPU readback.
static func layout(world: Node3D) -> Dictionary:
	var placements: Array = []
	for index in world.trees.size():
		var tree: Dictionary = world.trees[index]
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
		var basis := Basis(Vector3.UP, index * 0.83).scaled(scale)
		var center := Vector3(bounds.get_center().x, bounds.position.y, bounds.get_center().z)
		var origin: Vector3 = tree["position"] - basis * center
		placements.append([model, Transform3D(basis, origin)])
	var ground_count := 0
	var stride := maxi(1, ceili(world.plants.size() / 900.0))
	for index in range(0, world.plants.size(), stride):
		var plant: Array = world.plants[index]
		var position: Vector3 = plant[0] + Vector3(0.5, 0, 0.5)
		var block: int = world.get_block(floori(position.x), floori(position.y - 0.05), floori(position.z))
		# Baked source plants can predate later map structures. Do not draw them through floors.
		if block not in [1, 2] or world.get_block(floori(position.x), floori(position.y), floori(position.z)) != 0: continue
		var flower: bool = int(plant[1]) in [1, 2]
		var model := "flower_yellowA" if flower else ("plant_bushSmall" if index % 11 == 0 else "grass_large")
		var height := 0.36 if flower else (0.3 if model == "plant_bushSmall" else 0.25 + (index % 4) * 0.025)
		_ground(placements, model, position, height, index * 0.71)
		ground_count += 1
		if flower and index % 3 == 0 and ground_count < MAX_PLANT_INSTANCES:
			_ground(placements, "grass_large", position + Vector3(0.19, 0, -0.17), 0.22, index * 0.39)
			ground_count += 1
		if ground_count >= MAX_PLANT_INSTANCES: break
	return {"placements": placements, "ground_count": ground_count}

static func _ground(placements: Array, model: String, position: Vector3, height: float, yaw: float) -> void:
	var mesh := Library.geometry("nature", model)
	if mesh == null: return
	var bounds := mesh.get_aabb()
	var basis := Basis(Vector3.UP, yaw).scaled(Vector3.ONE * (height / bounds.size.y))
	var anchor := Vector3(bounds.get_center().x, bounds.position.y, bounds.get_center().z)
	placements.append([model, Transform3D(basis, position - basis * anchor)])
