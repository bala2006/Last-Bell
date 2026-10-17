extends RefCounted
const Library = preload("res://src/world/asset_library.gd")
static var _fitted := {}

static func replace(root: Node, arena: String) -> void:
	if root.name in ["CuratedDressing", "ImportedInteriors"]: return
	var theme: Dictionary = preload("res://src/data/arenas.gd").get_arena(arena)["theme"]
	if root is MeshInstance3D and root.mesh != null:
		var old := root.material_override as StandardMaterial3D
		if old != null:
			old.albedo_texture = null
			old.normal_enabled = false
			old.normal_texture = null
			old.roughness_texture = null
			old.metallic_texture = null
			old.emission_texture = null
			old.metallic = 0.0
			old.roughness = 0.9
			if root.mesh is BoxMesh:
				var bounds: AABB = root.mesh.get_aabb()
				var tint := Color.WHITE if old.emission_enabled else old.albedo_color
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
				if not old.emission_enabled: root.material_override = Library.material("blocks", theme)
		elif root.material_override is ShaderMaterial:
			if root.material_override.get_shader_parameter("art") != null:
				root.material_override = tile_material(0, 0.0)
	for child in root.get_children(): replace(child, arena)

static func tile_material(tile: int, emission: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	var colors := [Color("#f3c653"), Color("#3a5668"), Color("#be8150"), Color("#e9dfca")]
	material.albedo_color = colors[posmod(tile, colors.size())]
	material.roughness = 0.9
	if emission > 0.0:
		material.emission_enabled = true
		material.emission = material.albedo_color
		material.emission_energy_multiplier = emission
	return material

static func clear_cache() -> void:
	_fitted.clear()
