extends Node
## Renderer ablation harness.
##
## Measures one renderer feature disabled at a time so the frame budget is
## attributed by measurement instead of guesswork. Every ablation is paired with a
## baseline sample taken immediately after it, which cancels the thermal drift a
## Helio-class phone shows over a multi-minute run.
##
## Deltas come from GPU frame time when the renderer reports it (`forward_plus`,
## `mobile`) and from measured frame time when it does not (`gl_compatibility`
## accepts the measurement request and then reports 0.0 for every frame). The
## report records which of the two produced the numbers in `attribution_metric`,
## in `attribution_note` and per row in `attribution_metric` / `attribution_valid`.
##
## Driven by `tools/phone_check.py benchmark --harness ablate`, or on desktop with
## `--benchmark --harness ablate`.

var g: Node3D
var _report_path := "user://benchmark.json"
var _arena := "schoolyard"
var _mode := "quick"
var _quality := 1
var _settle := 0.4
var _sample := 3.0
var _probe := 1.0
## Which metric the per-ablation deltas are computed from: "gpu_ms" when the
## renderer exposes GPU frame time, "frame_ms" when it does not.
var _attribution := "frame_ms"
var _probe_report := {}


func configure(request: Dictionary) -> void:
	_report_path = request.get("report", "user://benchmark.json")
	_arena = request.get("arena", "schoolyard")
	_mode = request.get("mode", "quick")
	_quality = clampi(int(request.get("quality", 1)), -1, 3)
	_settle = clampf(float(request.get("settle", 0.4)), 0.1, 10.0)
	_sample = clampf(float(request.get("sample", 3.0)), 0.5, 60.0)
	_probe = clampf(float(request.get("probe", 1.0)), 0.2, 10.0)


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


func _voxel() -> Node3D:
	return g.find_child("VoxelMesh", true, false) as Node3D


func _rigs() -> Array[Node3D]:
	var found: Array[Node3D] = []
	for actor in g.actors:
		if actor.rig != null:
			found.append(actor.rig)
	return found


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

	# Decide the attribution metric before any ablation runs, so every row in the
	# report is computed the same way and the report can state which metric it used.
	_probe_report = await _detect_attribution_metric()

	var rows: Array = [await _measure("baseline")]
	for entry: Dictionary in _ablations():
		var snapshot := _snapshot()
		(entry["disable"] as Callable).call()
		await tree.create_timer(_settle).timeout
		rows.append(await _measure(entry["id"]))
		_restore(snapshot)
		await tree.create_timer(_settle).timeout
		rows.append(await _measure("baseline"))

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
		"attribution_metric": _attribution,
		"attribution_note": _attribution_note(),
		"attribution_probe": _probe_report,
		"rows": _fold_baselines(rows),
		"scene": _scene_stats(),
	}
	DirAccess.make_dir_recursive_absolute(_report_path.get_base_dir())
	var report = FileAccess.open(_report_path, FileAccess.WRITE)
	report.store_string(JSON.stringify(result, "\t"))
	report.close()
	print("ABLATION_METRIC ", _attribution, " ", _attribution_note())
	print("ABLATION ", JSON.stringify(result))
	profile.model.data = profile_copy
	profile.suppress_save = false
	tree.quit()


## Decides whether GPU frame time can be trusted as the attribution metric.
##
## `gl_compatibility` accepts `viewport_set_measure_render_time()` and then reports
## a flat 0.0 for every frame, which is what turned all 15 ablation deltas into
## `saved_ms = 0`. Rather than trusting the renderer name, this samples both metrics
## for a short window and checks that GPU time is actually non-zero on nearly every
## frame; a median of 0 means the timer is absent, not that the frame was free.
func _detect_attribution_metric() -> Dictionary:
	var tree = get_tree()
	var vid = tree.root.get_viewport_rid()
	for _i in range(6):
		await tree.process_frame
	var gpu: Array[float] = []
	var frames: Array[float] = []
	var started = Time.get_ticks_usec()
	var previous = started
	while Time.get_ticks_usec() - started < _probe * 1000000.0:
		await tree.process_frame
		var now = Time.get_ticks_usec()
		frames.append((now - previous) / 1000.0)
		previous = now
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(vid))
	var non_zero := 0
	for value in gpu:
		if value > 0.0:
			non_zero += 1
	var gpu_median := _median(gpu.duplicate())
	var frame_median := _median(frames)
	var method := RenderingServer.get_current_rendering_method()
	var trusted := gpu_median > 0.0 and non_zero >= maxi(1, int(gpu.size() * 0.9))
	_attribution = "gpu_ms" if trusted else "frame_ms"
	print("ABLATION_METRIC_PROBE method=", method, " gpu_median=", gpu_median, " frame_median=", frame_median, " nonzero=", non_zero, "/", gpu.size())
	return {
		"renderer": method,
		"trusted_metric": _attribution,
		"gpu_ms_median": gpu_median,
		"gpu_ms_non_zero_samples": non_zero,
		"gpu_ms_samples": gpu.size(),
		"frame_ms_median": frame_median,
		"probe_seconds": _probe,
	}


func _attribution_note() -> String:
	var method: String = String(_probe_report.get("renderer", ""))
	if _attribution == "gpu_ms":
		return "saved_ms/saved_pct are GPU frame time (gpu_ms) deltas; median gpu_ms during the probe was %s ms." % _number(_probe_report.get("gpu_ms_median", 0.0))
	return "GPU frame time is unavailable on this renderer (probe median gpu_ms = %s ms, %d/%d non-zero frames), so saved_ms/saved_pct are measured frame time (frame_ms) deltas against the paired baselines." % [
		_number(_probe_report.get("gpu_ms_median", 0.0)),
		int(_probe_report.get("gpu_ms_non_zero_samples", 0)),
		int(_probe_report.get("gpu_ms_samples", 0)),
	]


func _number(value) -> String:
	return "%.3f" % float(value)


## Pairs each ablation with the baselines measured immediately before and after it,
## so drift between consecutive samples cancels out. The deltas come from
## `_attribution`, which is whichever metric the probe found usable.
func _fold_baselines(rows: Array) -> Array:
	var folded: Array = []
	var metric := _attribution
	var index := 1
	while index + 1 < rows.size():
		var sample: Dictionary = rows[index]
		var before: Dictionary = rows[index - 1]
		var after: Dictionary = rows[index + 1]
		var value := float(sample[metric])
		var reference: float = (float(before[metric]) + float(after[metric])) * 0.5
		# A metric can go silent for one window even when the probe passed. Say so
		# rather than publishing a zero delta as if it were a real saving.
		var valid := metric == "frame_ms" or (value > 0.0 and reference > 0.0)
		folded.append({
			"id": sample["id"],
			"attribution_metric": metric,
			"attribution_valid": valid,
			"attribution_note": "" if valid else "%s unavailable for this window (value=%s, reference=%s)" % [metric, _number(value), _number(reference)],
			"gpu_ms": sample["gpu_ms"],
			"gpu_p95_ms": sample["gpu_p95_ms"],
			"frame_ms": sample["frame_ms"],
			"frame_p95_ms": sample["frame_p95_ms"],
			"measured_ms": value,
			"baseline_ms": reference,
			"saved_ms": reference - value,
			"saved_pct": (reference - value) / maxf(reference, 0.001) * 100.0,
			"baseline_gpu_ms": (float(before["gpu_ms"]) + float(after["gpu_ms"])) * 0.5,
			"baseline_frame_ms": (float(before["frame_ms"]) + float(after["frame_ms"])) * 0.5,
			"draw_calls": sample["draw_calls"],
			"samples": sample["samples"],
		})
		index += 2
	return folded


func _measure(id: String) -> Dictionary:
	var tree = get_tree()
	var vid = tree.root.get_viewport_rid()
	print("ABLATION_MEASURE_BEGIN ", id)
	# Let the GPU timer pipeline fill before trusting the first readings.
	for _i in range(6):
		await tree.process_frame
	var gpu: Array[float] = []
	var frames: Array[float] = []
	var draws: Array[float] = []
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
		"gpu_ms": _median(gpu.duplicate()),
		"gpu_p95_ms": _percentile(gpu, 0.95),
		"frame_ms": _median(frames.duplicate()),
		"frame_p95_ms": _percentile(frames, 0.95),
		"draw_calls": _median(draws.duplicate()),
		"samples": frames.size(),
	}


func _percentile(values: Array[float], quantile: float) -> float:
	if values.is_empty():
		return 0.0
	var sorted := values.duplicate()
	sorted.sort()
	return sorted[mini(sorted.size() - 1, int(sorted.size() * quantile))]


func _median(values: Array[float]) -> float:
	if values.is_empty():
		return 0.0
	values.sort()
	return values[values.size() / 2]


# ------------------------------------------------------- snapshot/restore ---

## Snapshots are keyed by node path: the match creates and frees lights and meshes
## while it plays, so holding object references here goes stale and corrupts every
## measurement taken after the first one.
func _snapshot() -> Dictionary:
	var meshes := {}
	for node in _meshes():
		meshes[str(g.get_path_to(node))] = node.cast_shadow
	var lights := {}
	for node in _lights():
		lights[str(g.get_path_to(node))] = [node.visible, node.shadow_enabled]
	var rigs := {}
	for node in _rigs():
		rigs[str(g.get_path_to(node))] = node.visible
	return {
		"meshes": meshes,
		"lights": lights,
		"rigs": rigs,
		"env": _env_state(),
		"view": _view_state(),
		"ink": g.ink_pass != null and g.ink_pass.visible,
		"clouds": g.sky.clouds != null and g.sky.clouds.visible,
		"details": g.details != null and g.details.visible,
		"voxel": _voxel() != null and _voxel().visible,
		"hud": g.hud != null and g.hud.visible,
	}


func _env_state() -> Dictionary:
	var env = _env()
	if env == null:
		return {}
	return {"glow": env.glow_enabled, "fog": env.fog_enabled, "background": env.background_mode}


func _view_state() -> Dictionary:
	return {"aa": _vp().screen_space_aa, "scale": _vp().scaling_3d_scale}


func _restore(snapshot: Dictionary) -> void:
	for path: String in snapshot["meshes"]:
		var node = g.get_node_or_null(NodePath(path))
		if node is MeshInstance3D:
			node.cast_shadow = snapshot["meshes"][path]
	for path: String in snapshot["lights"]:
		var node = g.get_node_or_null(NodePath(path))
		if node is Light3D:
			node.visible = snapshot["lights"][path][0]
			node.shadow_enabled = snapshot["lights"][path][1]
	for path: String in snapshot["rigs"]:
		var node = g.get_node_or_null(NodePath(path))
		if node is Node3D:
			node.visible = snapshot["rigs"][path]
	var env = _env()
	if env != null and not snapshot["env"].is_empty():
		env.glow_enabled = snapshot["env"]["glow"]
		env.fog_enabled = snapshot["env"]["fog"]
		env.background_mode = snapshot["env"]["background"]
	_vp().screen_space_aa = snapshot["view"]["aa"]
	_vp().scaling_3d_scale = snapshot["view"]["scale"]
	_set_visible(g.ink_pass, snapshot["ink"])
	_set_visible(g.sky.clouds, snapshot["clouds"])
	_set_visible(g.details, snapshot["details"])
	_set_visible(_voxel(), snapshot["voxel"])
	_set_visible(g.hud, snapshot["hud"])


# ---------------------------------------------------------------- ablations ---

func _set_visible(node: Node, on: bool) -> void:
	if node == null:
		return
	if node is CanvasItem or node is Node3D:
		node.visible = on


func _set_glow(on: bool) -> void:
	var env = _env()
	if env != null:
		env.glow_enabled = on


func _set_fog(on: bool) -> void:
	var env = _env()
	if env != null:
		env.fog_enabled = on


func _set_sky_background(on: bool) -> void:
	var env = _env()
	if env != null:
		env.background_mode = Environment.BG_SKY if on else Environment.BG_COLOR


func _set_rigs(on: bool) -> void:
	for node in _rigs():
		node.visible = on


func _ablations() -> Array:
	return [
		{"id": "no_sun_shadow", "disable": func() -> void:
			var sun = _sun()
			if sun != null:
				sun.shadow_enabled = false},
		{"id": "no_avatars", "disable": func() -> void: _set_rigs(false)},
		{"id": "no_voxel_world", "disable": func() -> void: _set_visible(_voxel(), false)},
		{"id": "no_hud", "disable": func() -> void: _set_visible(g.hud, false)},
		{"id": "no_foliage", "disable": func() -> void: _set_visible(g.details, false)},
		{"id": "no_lights", "disable": func() -> void:
			for light in _lights():
				if not (light is DirectionalLight3D):
					light.visible = false},
		{"id": "no_fog", "disable": func() -> void: _set_fog(false)},
		{"id": "no_sky_background", "disable": func() -> void: _set_sky_background(false)},
		{"id": "no_glow", "disable": func() -> void: _set_glow(false)},
		{"id": "no_ink_pass", "disable": func() -> void: _set_visible(g.ink_pass, false)},
		{"id": "no_clouds", "disable": func() -> void: _set_visible(g.sky.clouds, false)},
		{"id": "no_fxaa", "disable": func() -> void: _vp().screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED},
		{"id": "scale_060", "disable": func() -> void: _vp().scaling_3d_scale = 0.6},
		{"id": "scale_045", "disable": func() -> void: _vp().scaling_3d_scale = 0.45},
		{"id": "minimal", "disable": func() -> void:
			var sun = _sun()
			if sun != null:
				sun.shadow_enabled = false
			_set_glow(false)
			_set_fog(false)
			_set_sky_background(false)
			_set_visible(g.ink_pass, false)
			_set_visible(g.sky.clouds, false)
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


func _triangles(mesh: Mesh) -> int:
	if mesh is PrimitiveMesh:
		# Primitive surfaces are generated lazily; get_faces() still reports the topology.
		return mesh.get_faces().size() / 3
	var tris := 0
	for surface in range(mesh.get_surface_count()):
		var indices = mesh.surface_get_array_index_len(surface)
		tris += (indices if indices > 0 else mesh.surface_get_array_len(surface)) / 3
	return tris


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
		var tris := _triangles(mesh)
		triangles += tris
		var material = node.material_override
		if material == null and mesh.get_surface_count() > 0:
			material = mesh.surface_get_material(0)
		if material != null:
			materials[material] = true
		if node.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			casters += 1
		var placed: int = instances.get(node, 1)
		placed_triangles += tris * placed
		per_mesh.append({"name": node.name, "tris": tris, "instances": placed, "surfaces": mesh.get_surface_count(), "shadow": node.cast_shadow})
	per_mesh.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["tris"]) * int(a["instances"]) > int(b["tris"]) * int(b["instances"]))
	var lights := {"omni": 0, "spot": 0, "directional": 0, "visible_omnispot": 0, "shadow_casting": 0}
	for node in _lights():
		if node is OmniLight3D:
			lights["omni"] += 1
		elif node is SpotLight3D:
			lights["spot"] += 1
		elif node is DirectionalLight3D:
			lights["directional"] += 1
		if not (node is DirectionalLight3D) and node.visible:
			lights["visible_omnispot"] += 1
		if node.shadow_enabled:
			lights["shadow_casting"] += 1
	return {
		"mesh_instances": meshes.size(),
		"surfaces": surfaces,
		"unique_materials": materials.size(),
		"triangles": triangles,
		"placed_triangles": placed_triangles,
		"shadow_casters": casters,
		"multimesh_instances": multimesh_instances,
		"lights": lights,
		"heaviest": per_mesh.slice(0, 30),
	}
