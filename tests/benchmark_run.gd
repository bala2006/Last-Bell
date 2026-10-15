extends Node

var g: Node3D
var _report_path = "res://.audit/results/desktop-benchmark.json"
var _seconds = 15.0
var _arena = "schoolyard"
var _mode = "quick"
var _mobile_renderer = false


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--report="):
			_report_path = arg.trim_prefix("--report=")
		elif arg.begins_with("--seconds="):
			_seconds = float(arg.trim_prefix("--seconds="))
		elif arg.begins_with("--arena="):
			_arena = arg.trim_prefix("--arena=")
		elif arg.begins_with("--mode="):
			_mode = arg.trim_prefix("--mode=")
	_run.call_deferred()


func _run() -> void:
	var tree = get_tree()
	var root = tree.root
	var settings = root.get_node("Settings")
	var profile = root.get_node("Profile")
	var profile_copy: Dictionary = profile.model.data.duplicate(true)
	settings.quality = 1
	settings.dynamic_resolution = false
	settings.fps_limit = 0
	settings.touch_mode = 1
	settings.show_fps = false
	settings.apply()
	g = get_parent()
	var boot_ms = Time.get_ticks_msec()
	await g.start_mode(_mode, false, _arena)
	g.match_seed = 90210
	g._start_match(false)
	g.cam.yaw = 0.0
	g.cam.pitch = 0.25
	g.bell_timer = 1000.0
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	await tree.create_timer(2.0).timeout
	var frames: Array[float] = []
	var physics: Array[float] = []
	var gpu: Array[float] = []
	var draws: Array[float] = []
	var started = Time.get_ticks_usec()
	var previous = started
	var peak_memory = 0.0
	while Time.get_ticks_usec() - started < _seconds * 1000000.0:
		if g.match_state.phase == g.MatchState.Phase.PAUSED:
			g.resume_match()
		await tree.process_frame
		var now = Time.get_ticks_usec()
		frames.append((now - previous) / 1000.0)
		previous = now
		physics.append(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
		draws.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		peak_memory = maxf(peak_memory, Performance.get_monitor(Performance.MEMORY_STATIC))
	var result = {"platform": OS.get_name(), "renderer": RenderingServer.get_current_rendering_method(), "adapter": RenderingServer.get_video_adapter_name(), "arena": _arena, "mode": _mode, "players": g.match_count, "scale": root.scaling_3d_scale, "quality": 1, "fps_cap": 0, "samples": frames.size(), "fps": frames.size() / ((Time.get_ticks_usec() - started) / 1000000.0), "frame_ms": _stats(frames), "physics_ms": _stats(physics), "gpu_ms": _stats(gpu), "draw_calls": _stats(draws), "memory_static_mb": peak_memory / 1048576.0, "boot_ms": boot_ms, "arena_timings": g.arena_timings, "native": ClassDB.class_exists("LastBellSimulation")}
	var report = FileAccess.open(_report_path, FileAccess.WRITE)
	if g.has_method("native_profile"):
		result["native_profile"] = g.native_profile()
	report.store_string(JSON.stringify(result, "\t"))
	print("BENCHMARK ", JSON.stringify(result))
	profile.model.data = profile_copy
	g.queue_free()
	await tree.process_frame
	tree.quit()


func _stats(values: Array[float]) -> Dictionary:
	values.sort()
	if values.is_empty():
		return {}
	return {"median": values[values.size() / 2], "p95": values[mini(values.size() - 1, int(values.size() * 0.95))], "p99": values[mini(values.size() - 1, int(values.size() * 0.99))], "max": values[-1]}
