extends SceneTree

func _initialize() -> void:
	_run.call_deferred()

func _meshes(node: Node, found: Array[MeshInstance3D]) -> void:
	if node is MeshInstance3D:
		if node.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			found.append(node)
	for child in node.get_children():
		_meshes(child, found)

func _triangles(world: Node) -> Array[String]:
	var nodes: Array[MeshInstance3D] = []
	_meshes(world, nodes)
	var triangles: Array[String] = []
	for node in nodes:
		for surface in node.mesh.get_surface_count():
			var arrays = node.mesh.surface_get_arrays(surface)
			var indices = arrays[Mesh.ARRAY_INDEX]
			var vertices = arrays[Mesh.ARRAY_VERTEX]
			var normals = arrays[Mesh.ARRAY_NORMAL]
			var uv = arrays[Mesh.ARRAY_TEX_UV]
			var colors = arrays[Mesh.ARRAY_COLOR]
			var tangents = arrays[Mesh.ARRAY_TANGENT]
			for i in range(0, indices.size(), 3):
				var records: Array[String] = []
				for corner in 3:
					var index = indices[i + corner]
					var p: Vector3 = vertices[index]
					var n: Vector3 = normals[index]
					var t: Vector2 = uv[index]
					var c: Color = colors[index]
					var values = [p.x, p.y, p.z, n.x, n.y, n.z, t.x, t.y, c.r, c.g, c.b, c.a]
					for k in 4:
						values.append(tangents[index * 4 + k])
					var record = PackedFloat32Array(values).to_byte_array().hex_encode()
					records.append(record)
				triangles.append("|".join(records))
	triangles.sort()
	return triangles

func _run() -> void:
	var original = load("res://.audit/baseline/src/world/voxel_world.gd")
	var native = load("res://src/world/voxel_world.gd")
	var arenas = load("res://src/data/arenas.gd")
	var failures = 0
	for id in arenas.ORDER:
		var before = original.new()
		var after = native.new()
		var generator = load(arenas.get_arena(id)["script"])
		generator.generate(after)
		before.cells = after.cells.duplicate()
		before.tree_logs = after.tree_logs.duplicate()
		before.build_mesh(StandardMaterial3D.new(), StandardMaterial3D.new())
		after.build_mesh(StandardMaterial3D.new(), StandardMaterial3D.new())
		var a = _triangles(before)
		var b = _triangles(after)
		var same = a == b
		print("TERRAIN ", id, " triangles=", a.size(), "/", b.size(), " parity=", same)
		if not same:
			failures += 1
			for i in mini(a.size(), b.size()):
				if a[i] != b[i]:
					print("FIRST MISMATCH ", a[i], "\n", b[i])
					break
		before.free()
		after.free()
	print("TERRAIN_FAILURES=", failures)
	quit(0 if failures == 0 else 1)
