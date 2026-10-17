extends RefCounted
## Rebuild the visible arena from optimized KayKit block meshes. The collision grid
## remains authoritative; no legacy atlas or baked visual scene enters this path.

const Library = preload("res://src/world/asset_library.gd")
const BLOCK_MODELS := {
	1: "grass", 2: "dirt", 3: "stone", 4: "stone", 5: "stone", 6: "wood", 7: "wood",
	9: "sand_A", 10: "gravel", 11: "bricks_A", 12: "glass", 13: "wood", 14: "colored_block_yellow",
	15: "sand_A", 16: "metal", 17: "colored_block_blue", 18: "stone", 19: "colored_block_red",
	20: "stone", 21: "metal", 22: "colored_block_red", 23: "colored_block_blue", 24: "colored_block_yellow",
	25: "colored_block_green", 26: "colored_block_blue", 27: "colored_block_red", 28: "metal",
	29: "metal", 30: "colored_block_yellow", 31: "colored_block_blue", 32: "stone", 33: "stone",
	34: "metal", 35: "metal", 36: "metal", 37: "stone", 38: "grass", 39: "colored_block_green",
	40: "colored_block_red", 41: "colored_block_red", 42: "colored_block_blue", 43: "stone", 44: "colored_block_yellow",
}
static var _optimized := {}
static var _palettes := {}
static var _surface_materials := {}

static func _surface_material(lit: bool) -> ShaderMaterial:
	if not _surface_materials.has(lit):
		var shader := Shader.new()
		var source: Shader = preload("res://assets/shaders/arena_surface.gdshader")
		shader.code = source.code if lit else "#define SIMPLE_SURFACE\n" + source.code.replace("render_mode diffuse_burley, specular_schlick_ggx;", "render_mode unshaded;")
		var material := ShaderMaterial.new()
		material.shader = shader
		_surface_materials[lit] = material
	return _surface_materials[lit]

static func build(world: Node3D, arena: String) -> Node3D:
	var templates: Array = []
	templates.resize(45)
	for block: int in BLOCK_MODELS:
		var name: String = BLOCK_MODELS[block]
		if not _optimized.has(name): _optimized[name] = _simplify(Library.geometry("blocks", name))
		templates[block] = _palette(_optimized[name], block, arena)
	templates[35] = _bars(templates[35])
	templates[36] = templates[35]
	var material := _surface_material(Settings.quality_profile()["terrain_lit"])
	var glass := StandardMaterial3D.new()
	glass.vertex_color_use_as_albedo = true
	glass.vertex_color_is_srgb = true
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = Color(0.75, 0.94, 1.0, 0.3)
	var records := preload("res://src/world/imported_interiors.gd").plan(world, arena)
	return world.build_asset_mesh(templates, material, glass, records["hidden"])

static func _simplify(source: ArrayMesh) -> ArrayMesh:
	# Keep the pack's gradient colors, reduce a 500-1200 triangle decorative cube
	# to 12 triangles for structural repetition. Hero assets retain their geometry.
	var arrays: Array = source.surface_get_arrays(0)
	var positions: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var bounds := source.get_aabb()
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	var faces := box.get_faces()
	var builder := SurfaceTool.new()
	builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(0, faces.size(), 3):
		var normal := -(faces[i + 1] - faces[i]).cross(faces[i + 2] - faces[i]).normalized()
		for corner in 3:
			var target := faces[i + corner] + Vector3.ONE * 0.5
			var distance := INF
			var nearest := 0
			for vertex in positions.size():
				var delta := ((positions[vertex] - bounds.position) / bounds.size).distance_squared_to(target)
				delta += (1.0 - normals[vertex].dot(normal)) * 0.5
				if delta < distance:
					distance = delta
					nearest = vertex
			builder.set_color(colors[nearest])
			builder.set_normal(normal)
			builder.add_vertex(target)
	return builder.commit()

static func _palette(source: ArrayMesh, block: int, arena: String) -> ArrayMesh:
	var key := arena + str(block)
	if not _palettes.has(key):
		var props: Dictionary = preload("res://src/data/arenas.gd").get_arena(arena)["theme"]["props"]
		var stone := Color(props["stone"])
		var wood := Color(props["wood"])
		var turf := Color(props["turf"])
		var metal := Color(props["metal"])
		var tone := stone
		match block:
			1, 38: tone = turf
			39: tone = turf.darkened(0.12)
			2, 6, 7, 13: tone = wood
			9, 10, 15: tone = Color(props["path"])
			11: tone = Color(props["brick"])
			12: tone = Color("#9bc8da")
			14, 24, 30, 44: tone = Color("#eec65c")
			16, 34, 35, 36: tone = metal
			28: tone = stone.darkened(0.48)
			29: tone = Color("#425261")
			17, 23, 31, 42: tone = Color("#598cb7")
			18, 20, 32, 33, 37, 43: tone = Color("#e3e0d3")
			19: tone = Color("#da9a5b")
			21: tone = Color("#3d4857")
			22, 40, 41: tone = Color("#ce7277")
			25: tone = Color("#93b26e")
			26: tone = Color("#9c8dbc")
			27: tone = Color("#d4a1b4")
		var arrays: Array = source.surface_get_arrays(0)
		var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		for index in colors.size():
			var value := maxf(colors[index].r, maxf(colors[index].g, colors[index].b))
			colors[index] = tone * (0.7 + value * 0.3)
		arrays[Mesh.ARRAY_COLOR] = colors
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		_palettes[key] = mesh
	return _palettes[key]

static func _bars(source: ArrayMesh) -> ArrayMesh:
	var builder := SurfaceTool.new()
	builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x in [0.04, 0.45, 0.86]:
		builder.append_from(source, 0, Transform3D(Basis.IDENTITY.scaled(Vector3(0.1, 1.0, 0.1)), Vector3(x, 0, 0.45)))
	for y in [0.0, 0.92]:
		builder.append_from(source, 0, Transform3D(Basis.IDENTITY.scaled(Vector3(1.0, 0.08, 0.1)), Vector3(0, y, 0.45)))
	return builder.commit()

static func apply_quality(world: Node, profile: Dictionary) -> void:
	for instance in world.find_children("*", "MeshInstance3D", true, false):
		for surface in instance.mesh.get_surface_count():
			var material: Material = instance.mesh.surface_get_material(surface)
			if material is ShaderMaterial:
				instance.mesh.surface_set_material(surface, _surface_material(profile["terrain_lit"]))
			elif material is StandardMaterial3D:
				material.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL if profile["terrain_lit"] else BaseMaterial3D.SHADING_MODE_UNSHADED
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if profile["shadows"] and profile["terrain_lit"] and instance.name != "Glass" else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func clear_cache() -> void:
	_optimized.clear()
	_palettes.clear()
	_surface_materials.clear()
