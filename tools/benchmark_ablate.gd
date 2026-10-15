extends Node
## Renderer ablation harness.
##
## Measures GPU milliseconds with one renderer feature disabled at a time, so the
## frame budget is attributed by measurement instead of guesswork. Run it with
## `tools/phone_check.py benchmark --harness ablate`; it writes an ordered list of
## {id, gpu_ms, frame_ms, draw_calls} rows plus a scene inventory.

var g: Node3D
var _report_path := "user://ablation.json"
var _arena := "schoolyard"
var _mode := "quick"
var _quality := 1
var _settle := 0.4
var _sample := 3.0


func configure(request: Dictionary) -> void:
	_report_path = request.get("report", "user://ablation.json")
	_arena = request.get("arena", "schoolyard")
	_mode = request.get("mode", "quick")
	_quality = clampi(int(request.get("quality", 1)), -1, 3)
	_settle = clampf(float(request.get("settle", 0.4)), 0.1, 10.0)
	_sample = clampf(float(request.get("sample", 3.0)), 0.5, 60.0)


func _ready() -> void:
	_run.call_deferred()


# ------------------------------------------------------------------- nodes ---

func _sun() -> DirectionalLight3D:
	return g.sky.get_node_or_null("Sun") as DirectionalLight3D


func _env() -> Environment:
	if g.sky.env != null:
		return g.sky.env
	var holder = g.sky.get_node_or_null("WorldEnvironment") as WorldEnvironment
	return holder.environment if holder != null else null


func _vp() -> Viewport:
	return get_tree().root.get_viewport()


func _meshes() -> Array[MeshInstance3D]:
	var found: Array[MeshInstance3D] = []
	_collect(g, found)
	return found


func _collect(node: Node, found: Array[MeshInstance3D]) -> void:
	if node is MeshInstance3D:
		found.append(node)
	for child in node.get_children():
		_collect(child, found)


func _lights() -> Array[Light3D]:
	var found: Array[Light3D] = []
	for node in g.find_children("*", "", true, false):
		if node is Light3D:
			found.append(node)
	return found


# ------------------------------------------------------------------- runner ---

func _run() -> void:
	var tree = get_tree()
	var root = tree.root
	var settings = root.get_node("Settings")
	var profile = root.get_node("Profile")
	profile.suppress_save = true
	var profile_copy: Dictionary = profile.model.data.duplicate(true)
	settings.quality = _quality
	settings.dynamic_resolution = false
	settings.fps_limit = 0
	settings.touch_mode = 1
	settings.show_fps = false
	settings.apply()
	g = get_parent()
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	await g.start_mode(_mode, false, _arena)
	g.match_seed = 90210
	g._start_match(false)
	g.cam.yaw = 0.0
	g.cam.pitch = 0.25
	g.bell_timer = 1000.0
	await tree.create_timer(2.0).timeout

	var rows: Array = []
	for entry: Dictionary in _ablations():
		var snapshot := _snapshot()
		var disable: Callable = entry["disable"]
		if disable.is_valid():
			disable.call()
			await tree.create_timer(_settle).timeout
		rows.append(await _measure(entry["id"]))
		_restore(snapshot)
		await tree.create_timer(_settle).timeout

	var result := {
		"kind": "ablation",
		"platform": OS.get_name(),
		"renderer": RenderingServer.get_current_rendering_method(),
		"adapter": RenderingServer.get_video_adapter_name(),
		"arena": _arena,
		"quality": settings.effective_quality(),
		"viewport": root.get_visible_rect().size,
		"scale": root.scaling_3d_scale,
		"msaa": root.msaa_3d,
		"screen_space_aa": root.screen_space_aa,
		"sample_seconds": _sample,
		"rows": rows,
		"scene": _scene_stats(),
	}
	DirAccess.make_dir_recursive_absolute(_report_path.get_base_dir())
	var report = FileAccess.open(_report_path, FileAccess.WRITE)
	report.store_string(JSON.stringify(result, "\t"))
	report.close()
	print("ABLATION ", JSON.stringify(result))
	profile.model.data = profile_copy
	profile.suppress_save = false
	tree.quit()


func _measure(id: String) -> Dictionary:
	var tree = get_tree()
	var vid = tree.root.get_viewport_rid()
	# Let the GPU timer pipeline fill before trusting the first readings.
	for _i in range(6):
		await tree.process_frame
	var gpu: Array[float] = []
	var frames: Array[float] = []
	var draws: Array[float] = []
	var lights_off := 0
	for light in _lights():
		if not light.visible:
			lights_off += 1
	var started = Time.get_ticks_usec()
	var previous = started
	while Time.get_ticks_usec() - started < _sample * 1000000.0:
		await tree.process_frame
		var now = Time.get_ticks_usec()
		frames.append((now - previous) / 1000.0)
		previous = now
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(vid))
		draws.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	return {
		"id": id,
		"gpu_ms": _median(gpu),
		"frame_ms": _median(frames),
		"draw_calls": _median(draws),
		"samples": frames.size(),
		"lights_off": lights_off,
	}


func _median(values: Array[float]) -> float:
	if values.is_empty():
		return 0.0
	values.sort()
	return values[values.size() / 2]


# ---------------------------------------------------------------- ablations ---

func _set_glow(on: bool) -> void:
	var env = _env()
	if env != null:
		env.glow_enabled = on


func _set_fog(on: bool) -> void:
	var env = _env()
	if env != null:
		env.fog_enabled = on


func _set_adjustment(on: bool) -> void:
	var env = _env()
	if env != null:
		env.adjustment_enabled = on


func _set_background_sky(on: bool) -> void:
	var env = _env()
	if env != null:
		env.background_mode = Environment.BG_SKY if on else Environment.BG_COLOR


func _set_ink(on: bool) -> void:
	if g.ink_pass != null:
		g.ink_pass.visible = on


func _set_clouds(on: bool) -> void:
	if g.sky.clouds != null:
		g.sky.clouds.visible = on


func _set_visible(node: Node, on: bool) -> void:
	if node == null:
		return
	if node is CanvasItem or node is Node3D:
		node.visible = on


func _meshes_state() -> Dictionary:
	var state: Dictionary = {}
	for mesh in _meshes():
		state[mesh] = mesh.cast_shadow
	return state


func _lights_state() -> Dictionary:
	var state: Dictionary = {}
	for light in _lights():
		state[light] = {"visible": light.visible, "shadow": light.shadow_enabled}
	return state


func _env_state() -> Dictionary:
	var env = _env()
	if env == null:
		return {}
	return {"glow": env.glow_enabled, "fog": env.fog_enabled, "adjustment": env.adjustment_enabled, "background": env.background_mode}


func _view_state() -> Dictionary:
	return {"aa": _vp().screen_space_aa, "scale": _vp().scaling_3d_scale}



# ------------------------------------------------------- snapshot/restore ---

func _snapshot() -> Dictionary:
	return {
		"meshes": _meshes_state(),
		"lights": _lights_state(),
		"env": _env_state(),
		"view": _view_state(),
		"ink": g.ink_pass != null and g.ink_pass.visible,
		"clouds": g.sky.clouds != null and g.sky.clouds.visible,
		"details": g.details != null and g.details.visible,
		"voxel": _voxel_visible(),
		"hud": g.hud != null and g.hud.visible,
	}


func _voxel_visible() -> bool:
	var voxel = g.find_child("VoxelMesh", true, false)
	return voxel != null and voxel.visible


func _restore(snapshot: Dictionary) -> void:
	for mesh: MeshInstance3D in snapshot["meshes"]:
		if is_instance_valid(mesh):
			mesh.cast_shadow = snapshot["meshes"][mesh]
	for light: Light3D in snapshot["lights"]:
		if is_instance_valid(light):
			light.visible = snapshot["lights"][light]["visible"]
			light.shadow_enabled = snapshot["lights"][light]["shadow"]
	var env = _env()
	if env != null and not snapshot["env"].is_empty():
		env.glow_enabled = snapshot["env"]["glow"]
		env.fog_enabled = snapshot["env"]["fog"]
		env.adjustment_enabled = snapshot["env"]["adjustment"]
		env.background_mode = snapshot["env"]["background"]
	_vp().screen_space_aa = snapshot["view"]["aa"]
	_vp().scaling_3d_scale = snapshot["view"]["scale"]
	_set_visible(g.ink_pass, snapshot["ink"])
	_set_visible(g.sky.clouds, snapshot["clouds"])
	_set_visible(g.details, snapshot["details"])
	_set_visible(g.find_child("VoxelMesh", true, false), snapshot["voxel"])
	_set_visible(g.hud, snapshot["hud"])


# ---------------------------------------------------------------- ablations ---

func _ablations() -> Array:
	return [
		{"id": "baseline", "disable": Callable()},
		{"id": "no_sun_shadow", "disable": func() -> void:
			var sun = _sun()
			if sun != null:
				sun.shadow_enabled = false},
		{"id": "no_shadow_casters", "disable": func() -> void:
			for mesh in _meshes():
				mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF},
		{"id": "no_ink_pass", "disable": func() -> void: _set_visible(g.ink_pass, false)},
		{"id": "no_glow", "disable": func() -> void: _set_glow(false)},
		{"id": "no_adjustment", "disable": func() -> void: _set_adjustment(false)},
		{"id": "no_fog", "disable": func() -> void: _set_fog(false)},
		{"id": "no_fxaa", "disable": func() -> void: _vp().screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED},
		{"id": "no_sky_background", "disable": func() -> void: _set_background_sky(false)},
		{"id": "no_clouds", "disable": func() -> void: _set_clouds(false)},
		{"id": "no_foliage", "disable": func() -> void: _set_visible(g.details, false)},
		{"id": "no_voxel_world", "disable": func() -> void: _set_visible(g.find_child("VoxelMesh", true, false), false)},
		{"id": "no_lights", "disable": func() -> void:
			for light in _lights():
				if not (light is DirectionalLight3D):
					light.visible = false},
		{"id": "no_hud", "disable": func() -> void: _set_visible(g.hud, false)},
		{"id": "scale_050", "disable": func() -> void: _vp().scaling_3d_scale = 0.5},
		{"id": "scale_035", "disable": func() -> void: _vp().scaling_3d_scale = 0.35},
		{"id": "minimal", "disable": func() -> void:
			var sun = _sun()
			if sun != null:
				sun.shadow_enabled = false
			_set_glow(false)
			_set_fog(false)
			_set_adjustment(false)
			_set_ink(false)
			_set_clouds(false)
			_vp().screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
			_vp().scaling_3d_scale = 0.5},
	]



# ------------------------------------------------------------ scene census ---

func _instance_counts() -> Dictionary:
	var counts: Dictionary = {}
	for node in g.find_children("*", "MultiMeshInstance3D", true, false):
		if node is MultiMeshInstance3D and node.multimesh != null:
			var multimesh = node.multimesh
			counts[node] = multimesh.visible_instance_count if multimesh.visible_instance_count >= 0 else multimesh.instance_count
	return counts


func _scene_stats() -> Dictionary:
	var meshes: Array[MeshInstance3D] = _meshes()
	var instances := _instance_counts()
	var surfaces := 0
	var triangles := 0
	var placed_triangles := 0
	var casters := 0
	var multimesh_instances := 0
	for count: int in instances.values():
		multimesh_instances += count
	var materials: Dictionary = {}
	var per_mesh: Array = []
	for node in meshes:
		var mesh = node.mesh
		surfaces += mesh.get_surface_count()
		var tris := 0
		for s in range(mesh.get_surface_count()):
			var material = node.material_override if node.material_override != null else mesh.surface_get_material(s)
			if material != null:
				materials[material] = true
			var indices = mesh.surface_get_array_index_len(s)
			tris += (indices if indices > 0 else mesh.surface_get_array_len(s)) / 3
		triangles += tris
		if node.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			casters += 1
		var placed: int = instances.get(node, 1)
		placed_triangles += tris * placed
		per_mesh.append({"name": node.name, "tris": tris, "instances": placed, "surfaces": mesh.get_surface_count(), "shadow": node.cast_shadow})
	per_mesh.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["tris"]) * int(a["instances"]) > int(b["tris"]) * int(b["instances"]))
	var lights := {"omni": 0, "spot": 0, "directional": 0, "directional_shadow": 0}
	for node in _lights():
		if node is OmniLight3D:
			lights["omni"] += 1
		elif node is SpotLight3D:
			lights["spot"] += 1
		elif node is DirectionalLight3D:
			lights["directional"] += 1
		if node is DirectionalLight3D and node.shadow_enabled:
			lights["directional_shadow"] += 1
	return {
		"mesh_instances": meshes.size(),
		"surfaces": surfaces,
		"unique_materials": materials.size(),
		"triangles": triangles,
		"placed_triangles": placed_triangles,
		"shadow_casters": casters,
		"multimesh_instances": multimesh_instances,
		"lights": lights,
		"heaviest": per_mesh.slice(0, 25),
	}
