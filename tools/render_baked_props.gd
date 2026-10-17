extends SceneTree

## Renders every baked Poly Haven prop to its own PNG plus a measured index, so
## the contact sheet shows the geometry that actually shipped rather than the
## vendor's preview image. Framing comes from the visual_bounds metadata the bake
## wrote, which turns the render into a check of that metadata as well.

const FAMILIES := ["nature", "street", "containers"]
const OUTPUT_DIR := "res://.audit/baked-props"
const INDEX_PATH := "res://.audit/baked-props/index.json"
const TILE_SIZE := Vector2i(360, 270)
const FOV_DEGREES := 35.0
const FRAME_MARGIN := 1.18


func _initialize() -> void:
	_render.call_deferred()


func _render() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT_DIR))
	var viewport := _make_viewport()
	var entries: Array[Dictionary] = []
	var failures := 0
	var rendered := 0
	for family: String in FAMILIES:
		var family_dir := DirAccess.open("res://assets/game/props/" + family)
		if family_dir == null: continue
		for asset_id: String in family_dir.get_directories():
			var scene_path := "res://assets/game/props/%s/%s/%s.scn" % [family, asset_id, asset_id]
			if not FileAccess.file_exists(scene_path): continue
			var entry := await _render_model(viewport, family, asset_id, scene_path)
			if entry.is_empty():
				failures += 1
				continue
			entries.append(entry)
			rendered += 1
	var index := FileAccess.open(INDEX_PATH, FileAccess.WRITE)
	index.store_string(JSON.stringify(entries, "  "))
	index.close()
	print("PROP_RENDER_FAILURES=%d models=%d" % [failures, rendered])
	quit(0 if failures == 0 and rendered > 0 else 1)


func _make_viewport() -> SubViewport:
	var viewport := SubViewport.new()
	viewport.size = TILE_SIZE
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.transparent_bg = false
	viewport.own_world_3d = true
	root.add_child(viewport)
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.11, 0.12, 0.14)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.75, 0.78, 0.85)
	environment.ambient_light_energy = 1.1
	var world := WorldEnvironment.new()
	world.environment = environment
	viewport.add_child(world)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-42.0, 128.0, 0.0)
	key.light_energy = 1.5
	key.shadow_enabled = false
	viewport.add_child(key)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-18.0, -52.0, 0.0)
	fill.light_energy = 0.6
	fill.shadow_enabled = false
	viewport.add_child(fill)
	var camera := Camera3D.new()
	camera.name = "FramingCamera"
	camera.fov = FOV_DEGREES
	camera.near = 0.01
	camera.far = 2000.0
	camera.current = true
	viewport.add_child(camera)
	return viewport


func _render_model(viewport: SubViewport, family: String, asset_id: String, scene_path: String) -> Dictionary:
	var scene := load(scene_path) as PackedScene
	if scene == null:
		push_error("Cannot load baked model: " + scene_path)
		return {}
	var instance := scene.instantiate() as Node3D
	if instance == null:
		push_error("Baked model root is not Node3D: " + scene_path)
		return {}
	var meshes := _mesh_instances(instance)
	if meshes == 0:
		push_error("Baked model has no mesh geometry: " + scene_path)
		instance.free()
		return {}
	var bounds: Dictionary = instance.get_meta("visual_bounds", {})
	var size: Vector3 = bounds.get("size", Vector3.ONE)
	var center: Vector3 = bounds.get("center", Vector3.ZERO)
	if size.x <= 0.0 or size.y <= 0.0 or size.z <= 0.0:
		push_error("Baked model has no visual bounds: " + scene_path)
		instance.free()
		return {}
	viewport.add_child(instance)
	var camera := viewport.get_node("FramingCamera") as Camera3D
	camera.position = center + _view_direction() * _framing_distance(size, camera)
	camera.look_at(center, Vector3.UP)
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var triangles := _triangles(instance)
	var texture := viewport.get_texture()
	var image := texture.get_image() if texture != null else null
	if image == null:
		push_error("Cannot read the rendered image of " + scene_path)
		instance.free()
		return {}
	var file_name := "%s_%s.png" % [family, asset_id]
	var save_error := image.save_png(OUTPUT_DIR.path_join(file_name))
	instance.free()
	if save_error != OK:
		push_error("Cannot save render %s: %s" % [file_name, error_string(save_error)])
		return {}
	print("PROP_RENDERED family=%s id=%s baked_m=%s triangles_lod0=%d meshes=%d file=%s" % [family, asset_id, size, triangles, meshes, file_name])
	return {"family": family, "id": asset_id, "baked_m": [size.x, size.y, size.z], "triangles_lod0": triangles, "meshes": meshes, "render": file_name}


func _view_direction() -> Vector3:
	return Vector3(1.0, 0.55, 1.0).normalized()


## Distance at which the bounding box fits the frustum, so an elongated model
## fills the frame instead of shrinking to its diagonal.
func _framing_distance(size: Vector3, camera: Camera3D) -> float:
	var direction := _view_direction()
	var basis := Basis.looking_at(-direction, Vector3.UP)
	var vertical := tan(deg_to_rad(camera.fov) * 0.5)
	var horizontal := vertical * float(TILE_SIZE.x) / float(TILE_SIZE.y)
	var needed := 0.0
	for corner in 8:
		var point := Vector3(
			size.x * (0.5 if corner & 1 else -0.5),
			size.y * (0.5 if corner & 2 else -0.5),
			size.z * (0.5 if corner & 4 else -0.5))
		var depth := point.dot(direction)
		needed = maxf(needed, absf(point.dot(basis.x)) / horizontal + depth)
		needed = maxf(needed, absf(point.dot(basis.y)) / vertical + depth)
	return needed * FRAME_MARGIN


func _mesh_instances(node: Node) -> int:
	var count := 1 if node is MeshInstance3D and node.mesh != null else 0
	for child in node.get_children():
		count += _mesh_instances(child)
	return count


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
						result += 1
	for child in node.get_children(): result += _triangles(child)
	return result
