extends SceneTree

const FAMILIES := ["nature", "street", "containers"]

## Largest allowed per-axis difference between the measured and the published
## scale-free shape of a model. See _shape_error().
const SHAPE_TOLERANCE := 0.03


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var failures := 0
	var baked := 0
	var shape_deviations := 0
	for family: String in FAMILIES:
		var family_path := "res://assets/game/props/" + family
		var family_dir := DirAccess.open(family_path)
		if family_dir == null: continue
		for asset_id: String in family_dir.get_directories():
			var asset_dir := family_path.path_join(asset_id)
			var source_path := asset_dir.path_join(asset_id + ".gltf")
			var provenance_path := asset_dir.path_join("provenance.json")
			if not FileAccess.file_exists(source_path) or not FileAccess.file_exists(provenance_path): continue
			var source := load(source_path) as PackedScene
			if source == null:
				push_error("Cannot load Poly Haven scene: " + source_path)
				failures += 1
				continue
			var instance := source.instantiate() as Node3D
			if instance == null:
				push_error("Poly Haven scene root is not Node3D: " + source_path)
				failures += 1
				continue
			var bounds := _bounds(instance, Transform3D.IDENTITY)
			if bounds.size.x <= 0.0 or bounds.size.y <= 0.0 or bounds.size.z <= 0.0:
				push_error("Empty model bounds: " + source_path)
				instance.free()
				failures += 1
				continue
			var metadata: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(provenance_path))
			var dimensions: Array = metadata.get("dimensions", [])
			if dimensions.size() != 3 or metadata.get("dimensions_unit") != "mm":
				push_error("Missing metric dimensions: " + provenance_path)
				instance.free()
				failures += 1
				continue
			if metadata.get("dimensions_coordinate_system", "Poly Haven XYZ, Z-up") != "Poly Haven XYZ, Z-up":
				push_error("Unsupported Poly Haven dimension axes: " + provenance_path)
				instance.free()
				failures += 1
				continue
			# Poly Haven measures in Blender Z-up millimetres; the glTF carries the
			# same metres in Y-up.
			var published := Vector3(float(dimensions[0]), float(dimensions[1]), float(dimensions[2])) / 1000.0
			published = Vector3(published.x, published.z, published.y)
			# Poly Haven publishes dimensions and polycount over a wider object set
			# than the game-ready glTF for a few models, so the published triple is
			# compared as a scale-free shape first. A shape match sets the real-metre
			# scale from the published size; a shape mismatch keeps the glTF's own
			# metres (glTF units are metres by spec) and is reported instead of
			# resizing the model to a size its geometry does not have.
			var scale_factor := 1.0
			var shape_error := _shape_error(bounds.size, published)
			if shape_error <= SHAPE_TOLERANCE:
				scale_factor = _max_component(published) / _max_component(bounds.size)
			if scale_factor <= 0.0 or not is_finite(scale_factor):
				push_error("Invalid real-metre scale: " + source_path)
				instance.free()
				failures += 1
				continue
			var baked_size := bounds.size * scale_factor
			var root := Node3D.new()
			root.name = asset_id
			# Godot generates the LOD chain during scene import from
			# meshes/generate_lods, and exposes no runtime API to read it back, so the
			# committed import request is the pipeline's LOD contract. The legacy
			# KayKit/Kenney models in assets/game/ ship with the same setting.
			var import_path := asset_dir.path_join(asset_id + ".gltf.import")
			if not FileAccess.get_file_as_string(import_path).contains("meshes/generate_lods=true"):
				push_error("Import settings do not request generated LODs: " + import_path)
				instance.free()
				failures += 1
				continue
			root.set_meta("visual_bounds", {"type": "box", "size": baked_size, "center": Vector3(0.0, baked_size.y * 0.5, 0.0)})
			var visual_bounds := BoxShape3D.new()
			visual_bounds.size = baked_size
			root.set_meta("visual_bounds_shape", visual_bounds)
			root.set_meta("polyhaven_id", asset_id)
			var original_transform := instance.transform
			var pivot_offset := Vector3(-bounds.get_center().x, -bounds.position.y, -bounds.get_center().z) * scale_factor
			instance.transform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * scale_factor) * original_transform.basis, pivot_offset)
			root.add_child(instance)
			instance.owner = root
			var triangles := _triangles(instance)
			var texture_max := _texture_max_resolution(asset_dir)
			var budget_class: String = metadata.get("budget_class", "repeated")
			var triangle_budget := int(metadata.get("triangle_budget", 5000))
			var texture_budget := int(metadata.get("texture_budget", 1024))
			if budget_class == "tree":
				push_warning("Tree LOD budget needs a measured LOD count: " + asset_id)
			if shape_error > SHAPE_TOLERANCE:
				shape_deviations += 1
				push_warning("Published dimensions describe a wider object set than the game-ready glTF: %s baked_m=%s published_m=%s shape_error=%.3f" % [asset_id, baked_size, published, shape_error])
			if triangles > triangle_budget:
				push_warning("Triangle budget exceeded: %s triangles=%d budget=%d class=%s" % [asset_id, triangles, triangle_budget, budget_class])
			if texture_max > texture_budget:
				push_warning("Texture budget exceeded: %s max_dimension=%d budget=%d class=%s" % [asset_id, texture_max, texture_budget, budget_class])
			var output_path := asset_dir.path_join(asset_id + ".scn")
			var packed := PackedScene.new()
			var pack_error := packed.pack(root)
			var save_error := ResourceSaver.save(packed, output_path, ResourceSaver.FLAG_COMPRESS) if pack_error == OK else pack_error
			root.free()
			if save_error != OK:
				push_error("Cannot save baked model %s: %s" % [asset_id, error_string(save_error)])
				failures += 1
				continue
			baked += 1
			print("PROP_BAKED family=%s id=%s triangles_lod0=%d lods=generate_lods baked_m=%s published_m=%s scale=%.4f max_texture=%d textures=%s" % [family, asset_id, triangles, baked_size, published, scale_factor, texture_max, _texture_summary(asset_dir)])
	print("PROP_BAKE_FAILURES=%d models=%d dimension_deviations=%d" % [failures, baked, shape_deviations])
	quit(0 if failures == 0 and baked > 0 else 1)


func _bounds(node: Node, parent: Transform3D) -> AABB:
	var local_transform: Transform3D = parent * (node as Node3D).transform if node is Node3D else parent
	var result := AABB()
	var has_bounds := false
	if node is MeshInstance3D and node.mesh != null:
		var mesh_bounds: AABB = node.get_aabb()
		for x: float in [mesh_bounds.position.x, mesh_bounds.end.x]:
			for y: float in [mesh_bounds.position.y, mesh_bounds.end.y]:
				for z: float in [mesh_bounds.position.z, mesh_bounds.end.z]:
					var point: Vector3 = local_transform * Vector3(x, y, z)
					if not has_bounds:
						result = AABB(point, Vector3.ZERO)
						has_bounds = true
					else:
						result = result.expand(point)
	for child in node.get_children():
		var child_bounds := _bounds(child, local_transform)
		if child_bounds.has_volume():
			if has_bounds:
				result = result.merge(child_bounds)
			else:
				result = child_bounds
				has_bounds = true
	return result


func _triangles(node: Node) -> int:
	var result := 0
	if node is MeshInstance3D and node.mesh != null:
		for surface in node.mesh.get_surface_count():
			var arrays: Array = node.mesh.surface_get_arrays(surface)
			var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var count := indices.size() if not indices.is_empty() else vertices.size()
			match node.mesh.surface_get_primitive_type(surface):
				Mesh.PRIMITIVE_TRIANGLES:
					result += count / 3
				Mesh.PRIMITIVE_TRIANGLE_STRIP:
					for index in range(2, count):
						var first := indices[index - 2] if not indices.is_empty() else index - 2
						var second := indices[index - 1] if not indices.is_empty() else index - 1
						var third := indices[index] if not indices.is_empty() else index
						if first != second and first != third and second != third: result += 1
	for child in node.get_children(): result += _triangles(child)
	return result


func _texture_summary(asset_dir: String) -> String:
	var sizes: PackedStringArray = []
	var directory := DirAccess.open(asset_dir)
	if directory == null: return "none"
	for path in _image_files(directory, asset_dir):
		var image := _load_source_image(path)
		if image != null: sizes.append("%s:%dx%d" % [path.get_file(), image.get_width(), image.get_height()])
	return ",".join(sizes)


func _texture_max_resolution(asset_dir: String) -> int:
	var maximum := 0
	var directory := DirAccess.open(asset_dir)
	if directory == null: return maximum
	for path in _image_files(directory, asset_dir):
		var image := _load_source_image(path)
		if image != null: maximum = maxi(maximum, maxi(image.get_width(), image.get_height()))
	return maximum


func _load_source_image(path: String) -> Image:
	var bytes := FileAccess.get_file_as_bytes(path)
	var image := Image.new()
	var error := image.load_jpg_from_buffer(bytes) if path.get_extension().to_lower() == "jpg" else image.load_png_from_buffer(bytes)
	return image if error == OK else null


func _max_component(value: Vector3) -> float:
	return maxf(value.x, maxf(value.y, value.z))


## Per-axis distance between two bounding boxes after normalising both by their
## largest axis, so the comparison is blind to axis order and to uniform scale.
func _shape_error(measured: Vector3, published: Vector3) -> float:
	var a := _shape(measured)
	var b := _shape(published)
	return maxf(absf(a.x - b.x), maxf(absf(a.y - b.y), absf(a.z - b.z)))


## Bounding box size as a shape signature: sorted largest first, divided by the
## largest axis.
func _shape(extent: Vector3) -> Vector3:
	var sides: Array[float] = [extent.x, extent.y, extent.z]
	sides.sort()
	if sides[2] <= 0.0:
		return Vector3.ZERO
	return Vector3(sides[2], sides[1], sides[0]) / sides[2]


func _image_files(directory: DirAccess, root: String) -> PackedStringArray:
	var result: PackedStringArray = []
	for file in directory.get_files():
		if file.get_extension().to_lower() in ["jpg", "png"]: result.append(root.path_join(file))
	for subdir in directory.get_directories():
		var nested_root := root.path_join(subdir)
		var nested := DirAccess.open(nested_root)
		if nested != null: result.append_array(_image_files(nested, nested_root))
	return result
