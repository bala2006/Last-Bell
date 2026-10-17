extends RefCounted
class_name AssetLibrary
## Flatten static imports without mutating their source resources.
const FAMILIES := ["blocks", "furniture", "city", "nature"]
static var _scenes := {}
static var _geometry := {}
static var _materials := {}
static var _images := {}
static var _misses := {}
static var prefer_baked := true

static func model(family: String, model_name: String) -> PackedScene:
	var key := family + "/" + model_name
	if not _scenes.has(key):
		var packed: PackedScene
		for extension in [".gltf", ".glb"]:
			var path := "res://assets/game/%s/%s%s" % [family, model_name, extension]
			if ResourceLoader.exists(path):
				packed = load(path)
				break
		_scenes[key] = packed
		if packed == null: _misses[key] = true
	return _scenes[key]

static func models(family: String) -> PackedStringArray:
	var directory := DirAccess.open("res://assets/game/" + family)
	var result := PackedStringArray()
	if directory != null:
		for file in directory.get_files():
			if file.ends_with(".gltf") or file.ends_with(".glb"): result.append(file.get_basename())
	result.sort()
	return result

static func material(_family: String, theme: Dictionary, key := "") -> StandardMaterial3D:
	var props: Dictionary = theme.get("props", {})
	var tint := Color.WHITE.lerp(Color(props.get("stone", "#ffffff")), 0.12)
	var cache_key := tint.to_html() + key
	if not _materials.has(cache_key):
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.vertex_color_is_srgb = true
		mat.albedo_color = tint
		mat.roughness = 0.9
		_materials[cache_key] = mat
	return _materials[cache_key]

static func geometry(family: String, model_name: String) -> ArrayMesh:
	var key := family + "/" + model_name
	if not _geometry.has(key):
		var baked := "res://assets/game/cache/%s/%s.res" % [family, model_name]
		if prefer_baked and ResourceLoader.exists(baked):
			_geometry[key] = load(baked)
			return _geometry[key]
		var packed := model(family, model_name)
		if packed == null: return null
		var scene := packed.instantiate()
		var builder := SurfaceTool.new()
		builder.begin(Mesh.PRIMITIVE_TRIANGLES)
		_append(scene, Transform3D.IDENTITY, builder)
		builder.index()
		_geometry[key] = builder.commit()
		scene.free()
	return _geometry[key]

static func _append(node: Node, parent: Transform3D, builder: SurfaceTool) -> void:
	var transform: Transform3D = parent * node.transform if node is Node3D else parent
	if node is MeshInstance3D and node.mesh != null:
		for surface in node.mesh.get_surface_count():
			var arrays: Array = node.mesh.surface_get_arrays(surface)
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			var colors = arrays[Mesh.ARRAY_COLOR]
			var uv = arrays[Mesh.ARRAY_TEX_UV]
			var source := node.get_active_material(surface) as StandardMaterial3D
			var base := source.albedo_color if source != null else Color.WHITE
			var image: Image
			if source != null and source.albedo_texture != null:
				var texture: Texture2D = source.albedo_texture
				if not _images.has(texture.get_instance_id()):
					var pixels := texture.get_image()
					if pixels.is_compressed(): pixels.decompress()
					_images[texture.get_instance_id()] = pixels
				image = _images[texture.get_instance_id()]
			var normal_basis: Basis = transform.basis.inverse().transposed()
			for corner in (indices.size() if not indices.is_empty() else vertices.size()):
				var index := indices[corner] if not indices.is_empty() else corner
				var color := base
				if source != null and source.vertex_color_use_as_albedo and colors != null and not colors.is_empty(): color *= colors[index]
				if image != null and uv != null and not uv.is_empty():
					var texel: Vector2 = uv[index] * Vector2(image.get_width(), image.get_height())
					color *= image.get_pixel(clampi(int(texel.x), 0, image.get_width() - 1), clampi(int(texel.y), 0, image.get_height() - 1))
				builder.set_color(color)
				builder.set_normal((normal_basis * normals[index]).normalized())
				builder.add_vertex(transform * vertices[index])
	for child in node.get_children(): _append(child, transform, builder)

static func scatter(family: String, placements: Array, theme: Dictionary, node_name := "") -> Node3D:
	var root := Node3D.new()
	root.name = node_name if not node_name.is_empty() else family.capitalize() + "Batch"
	var groups := {}
	for placement: Array in placements:
		var origin: Vector3 = placement[1].origin
		var key := "%s_%d_%d" % [placement[0], floori(origin.x / 32.0), floori(origin.z / 32.0)]
		if not groups.has(key): groups[key] = []
		groups[key].append(placement)
	for key: String in groups:
		var entries: Array = groups[key]
		var mesh := themed_geometry(family, entries[0][0], theme)
		if mesh == null: continue
		var multimesh := MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.mesh = mesh
		multimesh.instance_count = entries.size()
		for index in entries.size(): multimesh.set_instance_transform(index, entries[index][1])
		var instance := MultiMeshInstance3D.new()
		instance.name = key
		instance.multimesh = multimesh
		instance.material_override = material(family, theme)
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		instance.visibility_range_end = 90.0
		root.add_child(instance)
	return root

static func themed_geometry(family: String, model_name: String, theme: Dictionary) -> ArrayMesh:
	var mesh := geometry(family, model_name)
	if family != "nature" or mesh == null: return mesh
	var props: Dictionary = theme.get("props", {})
	var foliage := Color(props.get("foliage", "#76a84c"))
	var key := family + "/" + model_name + "|" + foliage.to_html()
	if not _geometry.has(key):
		var arrays: Array = mesh.surface_get_arrays(0)
		var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		for index in colors.size():
			var color := colors[index]
			# Kenney uses teal leaf/cactus materials. Preserve warm bark and flowers.
			if color.g > color.r * 1.25 and color.g > color.b:
				colors[index] = foliage * clampf(color.g / 0.9, 0.7, 1.1)
		arrays[Mesh.ARRAY_COLOR] = colors
		var variant := ArrayMesh.new()
		variant.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		_geometry[key] = variant
	return _geometry[key]

static func apply_quality(root: Node, profile: Dictionary) -> void:
	if root == null: return
	for instance in root.find_children("*", "GeometryInstance3D", true, false):
		instance.visibility_range_end = float(profile["prop_distance"])
		if root.name == "ImportedForest":
			var ground: bool = instance.get_meta("foliage_layer", "tree") == "ground"
			if ground: instance.visibility_range_end = float(profile["foliage"])
			instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if not ground and profile["shadows"] and profile["prop_lit"] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat := instance.material_override as StandardMaterial3D
		if mat != null: mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL if profile["prop_lit"] else BaseMaterial3D.SHADING_MODE_UNSHADED

static func clear_cache() -> void:
	_scenes.clear()
	_geometry.clear()
	_materials.clear()
	_images.clear()
	_misses.clear()

static func missing() -> PackedStringArray:
	var result := PackedStringArray(_misses.keys())
	result.sort()
	return result
