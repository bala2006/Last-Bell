extends RefCounted
## Fit imported block silhouettes while preserving authored flags and live lamp materials.
const Library = preload("res://src/world/asset_library.gd")
const Tex = preload("res://src/world/voxel_textures.gd")
static var _fitted := {}

static func replace(root: Node, arena: String) -> void:
	if root.name in ["CuratedDressing", "ImportedInteriors"]: return
	var theme: Dictionary = preload("res://src/data/arenas.gd").get_arena(arena)["theme"]
	if root is MeshInstance3D and root.mesh != null:
		var old := root.material_override as StandardMaterial3D
		if old != null and old.albedo_texture == null and not old.emission_enabled:
			if root.mesh is BoxMesh and root.mesh.size.x >= 0.28 and root.mesh.size.y >= 0.28 and root.mesh.size.z >= 0.28:
				var bounds: AABB = root.mesh.get_aabb()
				var tint := old.albedo_color
				var key := str(bounds) + tint.to_html()
				if not _fitted.has(key):
					var source := Library.geometry("blocks", "colored_block_yellow")
					var source_bounds := source.get_aabb()
					var arrays: Array = source.surface_get_arrays(0)
					var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
					var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
					for index in vertices.size():
						vertices[index] = (vertices[index] - source_bounds.position) / source_bounds.size * bounds.size + bounds.position
						var brightness := maxf(colors[index].r, maxf(colors[index].g, colors[index].b))
						colors[index] = tint * brightness
					arrays[Mesh.ARRAY_VERTEX] = vertices
					arrays[Mesh.ARRAY_COLOR] = colors
					var mesh := ArrayMesh.new()
					mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
					_fitted[key] = mesh
				root.mesh = _fitted[key]
				root.material_override = Library.material("blocks", theme)
	for child in root.get_children(): replace(child, arena)

static func tile_material(tile: int, emission: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	match tile:
		Tex.T.GOLD: material.albedo_color = Color("#efc45b")
		Tex.T.PLANKS, Tex.T.LOG_SIDE, Tex.T.LOG_TOP: material.albedo_color = Color("#b98551")
		Tex.T.IRON, Tex.T.DARK_STONE: material.albedo_color = Color("#667782")
		_: material.albedo_color = Color("#e9dfca")
	material.roughness = 0.9
	if emission > 0.0:
		material.emission_enabled = true
		material.emission = material.albedo_color
		material.emission_energy_multiplier = emission
	return material

static func clear_cache() -> void:
	_fitted.clear()
