extends SceneTree

var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func check(label: String, passed: bool) -> void:
	print("GEOMETRY ", label, ": ", "PASS" if passed else "FAIL")
	if not passed: failures += 1

func _run() -> void:
	var fixture := Node3D.new()
	fixture.position.x = 2.0
	var box := BoxMesh.new()
	var red := StandardMaterial3D.new()
	red.albedo_color = Color.RED
	var blue := StandardMaterial3D.new()
	blue.albedo_color = Color.BLUE
	for index in 2:
		var child := MeshInstance3D.new()
		child.mesh = box
		child.material_override = red if index == 0 else blue
		child.position.x = index * 3.0
		fixture.add_child(child)
	var builder := SurfaceTool.new()
	builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	AssetLibrary._append(fixture, Transform3D.IDENTITY, builder)
	var baked := builder.commit()
	var arrays: Array = baked.surface_get_arrays(0)
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var bounds := baked.get_aabb()
	check("all mesh nodes and colors retained", colors.size() == 72 and colors.has(Color.RED) and colors.has(Color.BLUE))
	check("nested transforms retained", absf(bounds.position.x - 1.5) < 0.001 and absf(bounds.end.x - 5.5) < 0.001)
	check("source resources unchanged", box.material == null and fixture.get_child(0).material_override == red)
	fixture.free()
	var warm := {"props": {"stone": "#ffcc99"}}
	var cool := {"props": {"stone": "#6688cc"}}
	check("theme cache independent of load order", AssetLibrary.material("city", warm) != AssetLibrary.material("city", cool))
	check("families share the palette material", AssetLibrary.material("nature", warm) == AssetLibrary.material("furniture", warm))
	for family: String in AssetLibrary.FAMILIES:
		for model_name: String in AssetLibrary.models(family):
			var geometry := AssetLibrary.geometry(family, model_name)
			check(family + "/" + model_name + " single surface", geometry != null and geometry.get_surface_count() == 1)
			var cached := AssetLibrary.geometry(family, model_name)
			check(family + "/" + model_name + " shared geometry", geometry == cached)
	check("no missing assets", AssetLibrary.missing().is_empty())
	check("runtime meshes need no texture readback", AssetLibrary._images.is_empty() and AssetLibrary._scenes.is_empty())
	AssetLibrary.clear_cache()
	print("GEOMETRY_FAILURES=", failures)
	quit(0 if failures == 0 else 1)
