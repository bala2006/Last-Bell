extends SceneTree

var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func check(label: String, passed: bool) -> void:
	print("SURFACE ", label, ": ", "PASS" if passed else "FAIL")
	if not passed: failures += 1

func _run() -> void:
	var world = preload("res://src/world/voxel_world.gd").new()
	root.add_child(world)
	world.set_block(0, 0, 0, 11)
	world.set_block(1, 0, 0, 11)
	world.set_block(0, 1, 0, 11)
	var template := BoxMesh.new()
	var templates: Array = []
	templates.resize(45)
	templates[11] = template
	var mesh_root = world.build_asset_mesh(templates, StandardMaterial3D.new(), StandardMaterial3D.new(), {})
	var vertices := 0
	var levels := {}
	for node in mesh_root.get_children():
		var arrays: Array = node.mesh.surface_get_arrays(0)
		var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		var tags: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
		vertices += colors.size()
		check("material identity survives native face culling", tags.size() == colors.size() and tags[0] == Vector2(11, 0))
		for color in colors: levels[snappedf(color.r, 0.01)] = true
	check("internal faces are culled", vertices == 84)
	check("adjacent walls receive corner shading", levels.size() > 4)
	var surfaces = load("res://src/world/asset_surfaces.gd")
	var settings = root.get_node("Settings")
	# Use the actual shader material on native output to test live quality transitions.
	for node in mesh_root.get_children(): node.mesh.surface_set_material(0, surfaces._surface_material(true))
	surfaces.apply_quality(world, settings.profile_for(0, true))
	for node in mesh_root.get_children():
		check("mobile low uses unshaded material and no terrain shadow", node.mesh.surface_get_material(0).shader.code.contains("render_mode unshaded;") and node.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	surfaces.apply_quality(world, settings.profile_for(2, false))
	for node in mesh_root.get_children():
		check("desktop high restores lit material and shadows", not node.mesh.surface_get_material(0).shader.code.contains("render_mode unshaded;") and node.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
	world.free()
	print("SURFACE_FAILURES=", failures)
	quit(0 if failures == 0 else 1)
