extends RefCounted
## Kenney object rigs are attached to the established animation pivots. Their clips
## never move the CharacterBody; gameplay and network state remain authoritative.
const SHADER = preload("res://assets/shaders/imported_avatar.gdshader")
const MODELS := ["character-b", "character-e", "character-f", "character-j", "character-k", "character-p", "character-q"]
static var _materials := {}
static var _lods := {}
static var _palette: Dictionary = {}

static func model_for(look: Dictionary) -> String:
	return MODELS[posmod(hash(str(look.get("shirt", "")) + str(look.get("hair", ""))), MODELS.size())]

static func attach(parents: Dictionary, look: Dictionary) -> Array[MeshInstance3D]:
	var name := model_for(look)
	var scene: Node3D = load("res://assets/game/characters/" + name + ".glb").instantiate()
	var meshes: Array[MeshInstance3D] = []
	var builder := SurfaceTool.new()
	builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	_collect(scene, Transform3D.IDENTITY, parents, look, name, meshes, builder)
	if not _lods.has(name):
		builder.index()
		_lods[name] = builder.commit()
	scene.free()
	return meshes

static func _collect(node: Node3D, previous: Transform3D, parents: Dictionary, look: Dictionary, name: String, meshes: Array[MeshInstance3D], builder: SurfaceTool) -> void:
	var transform := previous * node.transform
	if node is MeshInstance3D and parents.has(String(node.name)):
		var parent: Node3D = parents[String(node.name)]
		var pose := Transform3D(Basis(Vector3.UP, PI).scaled(Vector3.ONE * 0.72), Vector3.ZERO) * transform
		var part := 3 if "head" in String(node.name) else (2 if "arm" in String(node.name) else (1 if "leg" in String(node.name) else 0))
		var material := _material(name, node.get_active_material(0))
		var mesh := MeshInstance3D.new()
		mesh.name = "Kenney_" + String(node.name)
		mesh.mesh = node.mesh
		mesh.material_override = material
		mesh.transform = pose
		mesh.position -= parent.position if String(node.name) != "torso" else Vector3.ZERO
		parent.add_child(mesh)
		_tint(mesh, look, part)
		meshes.append(mesh)
		if not _lods.has(name):
			var arrays: Array = node.mesh.surface_get_arrays(0)
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
			var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			for i in indices.size():
				var index := indices[i]
				builder.set_color(Color(float(part) / 3.0, 0, 0))
				builder.set_uv(uv[index])
				builder.set_normal((pose.basis * normals[index]).normalized())
				builder.add_vertex(pose * vertices[index])
	for child in node.get_children():
		if child is Node3D: _collect(child, transform, parents, look, name, meshes, builder)

static func _material(name: String, source: StandardMaterial3D) -> ShaderMaterial:
	if not _materials.has(name):
		var material := ShaderMaterial.new()
		material.shader = SHADER
		material.set_shader_parameter("atlas", source.albedo_texture)
		if _palette.is_empty():
			_palette = JSON.parse_string(FileAccess.get_file_as_string("res://assets/game/characters/palette.json"))
		material.set_shader_parameter("skin_key", Color(_palette[name]["skin"]))
		material.set_shader_parameter("hair_key", Color(_palette[name]["hair"]))
		_materials[name] = material
	return _materials[name]

static func _tint(mesh: MeshInstance3D, look: Dictionary, part: int) -> void:
	mesh.set_instance_shader_parameter("part", part)
	for key in ["shirt", "pants", "skin", "hair"]:
		mesh.set_instance_shader_parameter(key + "_color", Color(look.get(key, "#ffffff")))

static func distant(look: Dictionary) -> MeshInstance3D:
	var name := model_for(look)
	var instance := MeshInstance3D.new()
	instance.name = "KenneyDistant"
	instance.mesh = _lods[name]
	instance.material_override = _materials[name]
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_tint(instance, look, 4)
	if not str(look.get("hat", "")).is_empty():
		instance.set_instance_shader_parameter("hair_color", Color(look.get("hat_color", look.get("hair", "#ffffff"))))
	instance.visible = false
	return instance

static func clear_cache() -> void:
	_materials.clear()
	_lods.clear()
