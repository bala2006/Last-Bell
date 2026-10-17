extends RefCounted
## Builds the visible arena from the authoritative voxel grid with physically based
## surfaces (src/world/surface_materials.gd). The native mesher culls hidden faces, bakes
## contact occlusion and chunks the result; the collision grid is untouched.

const Surfaces = preload("res://src/world/surface_materials.gd")
static var _cube: ArrayMesh
static var _bars: ArrayMesh

static func build(world: Node3D, arena: String) -> Node3D:
	var templates: Array = []
	templates.resize(45)
	for block in range(1, 45):
		templates[block] = _unit_cube()
	templates[35] = _bar_grid()
	templates[36] = templates[35]
	var records := preload("res://src/world/imported_interiors.gd").plan(world, arena)
	return world.build_asset_mesh(templates, Surfaces.material(), Surfaces.glass(), records["hidden"])

static func _unit_cube() -> ArrayMesh:
	if _cube == null:
		var box := BoxMesh.new()
		box.size = Vector3.ONE
		var arrays := box.get_mesh_arrays()
		var colors := PackedColorArray()
		colors.resize((arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
		colors.fill(Color.WHITE)
		arrays[Mesh.ARRAY_COLOR] = colors
		_cube = ArrayMesh.new()
		_cube.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return _cube

## Prison bars and fences: three posts and two rails per cell instead of a solid cube.
static func _bar_grid() -> ArrayMesh:
	if _bars == null:
		var builder := SurfaceTool.new()
		builder.begin(Mesh.PRIMITIVE_TRIANGLES)
		for x in [0.04, 0.45, 0.86]:
			builder.append_from(_unit_cube(), 0, Transform3D(Basis.IDENTITY.scaled(Vector3(0.08, 1.0, 0.08)), Vector3(x - 0.5 + 0.04, 0, 0)))
		for y in [-0.46, 0.46]:
			builder.append_from(_unit_cube(), 0, Transform3D(Basis.IDENTITY.scaled(Vector3(1.0, 0.06, 0.08)), Vector3(0, y, 0)))
		_bars = builder.commit()
	return _bars

static func apply_quality(world: Node, profile: Dictionary) -> void:
	for instance in world.find_children("*", "MeshInstance3D", true, false):
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if profile["shadows"] and instance.name != "Glass" else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func clear_cache() -> void:
	_cube = null
	_bars = null
	Surfaces.clear_cache()
