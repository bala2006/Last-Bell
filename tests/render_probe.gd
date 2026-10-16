extends SceneTree
## Render-side probe: scene census (draw-call pressure, triangles, materials) plus the
## wall-clock cost of the render-side per-frame updates. Runs headless.
## godot --headless --path . -s res://tests/render_probe.gd -- --arena=schoolyard --ticks=300

var _arena := "schoolyard"
var _ticks := 300
var _mode := "quick"
var _players := 50


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--arena="):
			_arena = arg.trim_prefix("--arena=")
		elif arg.begins_with("--ticks="):
			_ticks = int(arg.trim_prefix("--ticks="))
		elif arg.begins_with("--mode="):
			_mode = arg.trim_prefix("--mode=")
		elif arg.begins_with("--players="):
			_players = int(arg.trim_prefix("--players="))
	_run.call_deferred()


func _per_call(body: Callable, repeats: int) -> float:
	var started := Time.get_ticks_usec()
	for i in repeats:
		body.call()
	return (Time.get_ticks_usec() - started) / 1000.0 / float(repeats)


func _run() -> void:
	var profile = root.get_node("Profile")
	profile.suppress_save = true
	var settings = root.get_node("Settings")
	settings.quality = 1
	settings.fps_limit = 0
	settings.touch_mode = 1
	settings.apply()
	var scene = load("res://main.tscn").instantiate()
	root.add_child(scene)
	while not scene.arena_ready:
		await process_frame
	scene.network.leave()
	scene.match_seed = 90210
	scene.start_mode(_mode, false, _arena)
	await physics_frame
	scene.match_seed = 90210
	scene.match_count = _players
	scene._start_match(false)
	scene.cam.yaw = 0.0
	scene.cam.pitch = 0.25
	scene.bell_timer = 1000.0
	var dt := 1.0 / 60.0
	for i in 30:
		scene._physics_process(dt)
		if i % 10 == 0:
			await physics_frame

	var report := {
		"arena": _arena,
		"mode": _mode,
		"quality": settings.effective_quality(),
		"renderer": RenderingServer.get_current_rendering_method(),
		"players": scene.match_count,
		"census": _census(scene),
		"ms": {
			"update_actor_visuals": _per_call(func() -> void: scene.cam._update_actor_visuals(), 200),
			"avatar_animate_50": _per_call(func() -> void:
				for a in scene.actors:
					a.rig.animate(dt, 6.0, true, false), 200),
			"sky_set_mood": _per_call(func() -> void: scene.sky.set_mood(0.4, 0.2, dt), 200),
			"hud_update": _per_call(func() -> void: scene.hud.update(dt), 200),
			"minimap_draw": _per_call(func() -> void: scene.hud.minimap._draw_map(), 60),
			"minimap_overlay": _per_call(func() -> void: scene.hud.minimap._draw_overlay(), 60),
			"pickups_update": _per_call(func() -> void: scene.pickups._update_coins(dt), 200),
			"props_update": _per_call(func() -> void: scene.props._process(dt), 200),
			"cross_mesh": _per_call(func() -> void: scene.world.build_cross_mesh(scene.world.plants, null, 0.95, 4), 3),
			"avatar_build": _per_call(func() -> void: scene.actors[0].rig.build_look(scene.actors[0].look, scene.cloth_tex), 3),
		},
		"tick_ms_median": _tick_ms(scene, dt),
	}
	print("RENDER ", JSON.stringify(report, "\t"))
	profile.model.data = {}
	quit(0)


func _tick_ms(scene: Node3D, dt: float) -> float:
	var samples: Array[float] = []
	for i in _ticks:
		var started := Time.get_ticks_usec()
		scene._physics_process(dt)
		samples.append((Time.get_ticks_usec() - started) / 1000.0)
	samples.sort()
	return samples[samples.size() / 2]


# ------------------------------------------------------------------- census ---

func _blank() -> Dictionary:
	return {
		"nodes": 0, "canvas_items": 0, "mesh_instances": 0, "multimesh_nodes": 0,
		"multimesh_instances": 0, "labels_3d": 0, "particles": 0,
		"surfaces": 0, "triangles": 0, "shadow_casters": 0, "draws": 0,
		"unique_meshes": {}, "unique_materials": {}, "lights": {}, "multimesh": {},
	}


func _census(scene: Node) -> Dictionary:
	var acc := _blank()
	var by_owner: Dictionary = {}
	for child in scene.get_children():
		var owner := "actor" if String(child.name).begins_with("Actor") else String(child.name)
		var tally: Dictionary = by_owner.get(owner, {"draws": 0, "nodes": 0, "tris": 0})
		var start_draws: int = int(acc["draws"])
		var start_tris: int = int(acc["triangles"])
		_walk(child, acc)
		tally["draws"] = int(tally["draws"]) + int(acc["draws"]) - start_draws
		tally["tris"] = int(tally["tris"]) + int(acc["triangles"]) - start_tris
		tally["nodes"] = int(tally["nodes"]) + 1
		by_owner[owner] = tally
	var multimesh: Array = []
	for name: String in (acc["multimesh"] as Dictionary):
		var entry: Dictionary = acc["multimesh"][name]
		multimesh.append({"name": name, "nodes": entry["nodes"], "visible": entry["visible"], "instances": entry["instances"], "tris": entry["tris"], "draws": entry["draws"]})
	multimesh.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["draws"]) > int(b["draws"]))
	var owners: Array = []
	for name: String in by_owner:
		var tally: Dictionary = by_owner[name]
		owners.append({"name": name, "draws": tally["draws"], "tris": tally["tris"], "nodes": tally["nodes"]})
	owners.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["draws"]) > int(b["draws"]))
	return {
		"nodes": acc["nodes"],
		"canvas_items": acc["canvas_items"],
		"mesh_instances": acc["mesh_instances"],
		"multimesh_nodes": acc["multimesh_nodes"],
		"multimesh_instances": acc["multimesh_instances"],
		"labels_3d": acc["labels_3d"],
		"particles": acc["particles"],
		"surfaces": acc["surfaces"],
		"draw_calls_estimate": acc["draws"],
		"triangles": acc["triangles"],
		"shadow_casters": acc["shadow_casters"],
		"unique_meshes": (acc["unique_meshes"] as Dictionary).size(),
		"unique_materials": (acc["unique_materials"] as Dictionary).size(),
		"lights": acc["lights"],
		"by_owner": owners,
		"multimesh_top": multimesh.slice(0, 30),
	}


func _walk(node: Node, acc: Dictionary) -> void:
	acc["nodes"] = acc["nodes"] + 1
	if node is CanvasItem:
		acc["canvas_items"] = acc["canvas_items"] + 1
	if node is Label3D:
		acc["labels_3d"] = acc["labels_3d"] + 1
	if node is GPUParticles3D or node is CPUParticles3D:
		acc["particles"] = acc["particles"] + 1
	if node is Light3D:
		var key := "directional" if node is DirectionalLight3D else ("omni" if node is OmniLight3D else "spot")
		if node.shadow_enabled:
			key += "_shadow"
		if not node.visible or not node.is_visible_in_tree():
			key += "_hidden"
		acc["lights"][key] = int(acc["lights"].get(key, 0)) + 1
	var mesh: Mesh = null
	var instances := 1
	if node is MultiMeshInstance3D:
		if node.multimesh != null:
			mesh = node.multimesh.mesh
			acc["multimesh_nodes"] = acc["multimesh_nodes"] + 1
			instances = node.multimesh.visible_instance_count if node.multimesh.visible_instance_count >= 0 else node.multimesh.instance_count
			acc["multimesh_instances"] = acc["multimesh_instances"] + instances
			var slot: String = node.get_meta("foliage_kind", node.name)
			var entry: Dictionary = acc["multimesh"].get(slot, {"nodes": 0, "instances": 0, "tris": 0, "surfaces": 0, "draws": 0, "visible": 0})
			entry["nodes"] = int(entry["nodes"]) + 1
			entry["instances"] = int(entry["instances"]) + instances
			entry["surfaces"] = int(entry["surfaces"]) + mesh.get_surface_count()
			entry["draws"] = int(entry["draws"]) + mesh.get_surface_count()
			if node.is_visible_in_tree():
				entry["visible"] = int(entry["visible"]) + 1
			if mesh != null:
				entry["tris"] = int(entry["tris"]) + _triangles(mesh) * instances
			acc["multimesh"][slot] = entry
	elif node is MeshInstance3D:
		mesh = node.mesh
		if mesh != null:
			acc["mesh_instances"] = acc["mesh_instances"] + 1
	if mesh != null:
		acc["unique_meshes"][mesh.get_instance_id()] = true
		var surfaces := mesh.get_surface_count()
		acc["surfaces"] = acc["surfaces"] + surfaces
		acc["draws"] = acc["draws"] + surfaces
		acc["triangles"] = acc["triangles"] + _triangles(mesh) * instances
		if node.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			acc["shadow_casters"] = acc["shadow_casters"] + 1
		var material: Material = node.material_override
		if material == null and surfaces > 0:
			material = mesh.surface_get_material(0)
		if material != null:
			acc["unique_materials"][material.get_instance_id()] = true
	for child in node.get_children():
		_walk(child, acc)


func _triangles(mesh: Mesh) -> int:
	if mesh is PrimitiveMesh:
		# Primitive surfaces are generated lazily; get_faces() still reports the topology.
		return mesh.get_faces().size() / 3
	var tris := 0
	for surface in range(mesh.get_surface_count()):
		var indices: int = mesh.surface_get_array_index_len(surface)
		tris += (indices if indices > 0 else mesh.surface_get_array_len(surface)) / 3
	return tris
