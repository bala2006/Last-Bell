extends SceneTree
## Verifies the curated asset library loads and batches correctly.
##
## Catches the three ways this can break without anyone noticing: a model name that the
## pack did not actually ship, a glTF whose mesh is not where we look for it, and a
## batch that silently produces zero instances.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var failures := 0
	var theme := {
		"id": "schoolyard",
		"props": {"foliage": "#7fb04a", "stone": "#b9b2a4", "wood": "#b98a5a"},
	}

	for family: String in AssetLibrary.FAMILIES:
		var names := AssetLibrary.models(family)
		print("FAMILY ", family, " models=", names.size())
		if names.is_empty():
			print("  FAIL empty family")
			failures += 1
			continue

		# Load one model and confirm it carries real geometry.
		var probe_name: String = names[0]
		var packed := AssetLibrary.model(family, probe_name)
		if packed == null:
			print("  FAIL cannot load ", probe_name)
			failures += 1
			continue
		var scene := packed.instantiate()
		var mesh_instance := _find_mesh(scene)
		if mesh_instance == null or mesh_instance.mesh == null:
			print("  FAIL no mesh in ", probe_name)
			failures += 1
			scene.free()
			continue
		var tris := 0
		for surface in mesh_instance.mesh.get_surface_count():
			var arrays := mesh_instance.mesh.surface_get_arrays(surface)
			if arrays[Mesh.ARRAY_INDEX] != null:
				tris += arrays[Mesh.ARRAY_INDEX].size() / 3
			elif arrays[Mesh.ARRAY_VERTEX] != null:
				tris += arrays[Mesh.ARRAY_VERTEX].size() / 3
		print("  probe ", probe_name, " surfaces=", mesh_instance.mesh.get_surface_count(), " tris=", tris)
		scene.free()

		# Batch three placements of that model into a MultiMesh.
		var placements: Array = []
		for i in 3:
			placements.append([probe_name, Transform3D(Basis(), Vector3(i * 4.0, 0.0, 0.0))])
		var batch := AssetLibrary.scatter(family, placements, theme)
		var instances := 0
		for child in batch.get_children():
			var node := child as MultiMeshInstance3D
			if node != null and node.multimesh != null:
				instances += node.multimesh.instance_count
		print("  batch children=", batch.get_child_count(), " instances=", instances)
		if instances != 3:
			print("  FAIL expected 3 instances, got ", instances)
			failures += 1
		batch.free()

	# Every model in every family must resolve and must carry geometry. A miss here is
	# a wrong file name or an extension we do not look for, and it would otherwise show
	# up in game as an invisible piece of dressing.
	var unresolved := 0
	var empty := 0
	for family: String in AssetLibrary.FAMILIES:
		for name: String in AssetLibrary.models(family):
			var packed := AssetLibrary.model(family, name)
			if packed == null:
				unresolved += 1
				continue
			var probe := packed.instantiate()
			var mi := _find_mesh(probe)
			if mi == null or mi.mesh == null or mi.mesh.get_surface_count() == 0:
				empty += 1
			probe.free()
	print("sweep: unresolved=", unresolved, " no_geometry=", empty)
	failures += unresolved + empty

	var missing := AssetLibrary.missing()
	if not missing.is_empty():
		print("MISSING (", missing.size(), "): ", ", ".join(missing))
	else:
		print("no missing models")

	print("ASSET_FAILURES=", failures)
	quit(0 if failures == 0 else 1)


func _find_mesh(node: Node) -> MeshInstance3D:
	if node is MeshInstance3D:
		return node
	for child in node.get_children():
		var hit := _find_mesh(child)
		if hit != null:
			return hit
	return null