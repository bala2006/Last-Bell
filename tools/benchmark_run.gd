extends Node

var g: Node3D
var _report_path = "res://.audit/results/desktop-benchmark.json"
var _seconds = 15.0
var _arena = "schoolyard"
var _mode = "quick"
var _quality = 1
var _sample = 3.0
var _settle = 0.4
var _harness = "run"

func configure(request: Dictionary) -> void:
	_report_path = request.get("report", "user://benchmark.json")
	_seconds = clampf(float(request.get("seconds", 30)), 5, 1200)
	_arena = request.get("arena", "schoolyard")
	_mode = request.get("mode", "quick")
	_quality = clampi(int(request.get("quality", 1)), -1, 3)


func _ready() -> void:
	var user_args := OS.get_cmdline_user_args()
	for index in user_args.size():
		var arg: String = user_args[index]
		if arg == "--harness" and index + 1 < user_args.size():
			_harness = user_args[index + 1]
		elif arg.begins_with("--harness="):
			_harness = arg.trim_prefix("--harness=")
		elif arg.begins_with("--report="):
			_report_path = arg.trim_prefix("--report=")
		elif arg.begins_with("--seconds="):
			_seconds = float(arg.trim_prefix("--seconds="))
		elif arg.begins_with("--sample="):
			_sample = float(arg.trim_prefix("--sample="))
		elif arg.begins_with("--settle="):
			_settle = float(arg.trim_prefix("--settle="))
		elif arg.begins_with("--arena="):
			_arena = arg.trim_prefix("--arena=")
		elif arg.begins_with("--mode="):
			_mode = arg.trim_prefix("--mode=")
		elif arg.begins_with("--quality="):
			_quality = clampi(arg.trim_prefix("--quality=").to_int(), -1, 3)
	# game.gd always instantiates this harness for `--benchmark`, so `--harness
	# ablate` is honoured here and the ablation harness takes over.
	if _harness == "ablate":
		print("BENCHMARK_DISPATCH harness=ablate arena=", _arena, " quality=", _quality)
		var fixture: Node = load("res://tools/benchmark_ablate.gd").new()
		fixture.configure({
			"report": _report_path,
			"arena": _arena,
			"mode": _mode,
			"quality": _quality,
			"sample": _sample,
			"settle": _settle,
		})
		get_parent().add_child(fixture)
		queue_free()
		return
	_run.call_deferred()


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
	var boot_ms = Time.get_ticks_msec()
	await g.start_mode(_mode, false, _arena)
	g.match_seed = 90210
	g._start_match(false)
	g.cam.yaw = 0.0
	g.cam.pitch = 0.25
	g.bell_timer = 1000.0
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	await tree.create_timer(2.0).timeout
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(_report_path.get_base_dir())
	root.get_texture().get_image().save_png(_report_path.get_basename() + ".png")
	g.benchmark_cpu_ms.clear()
	g.benchmark_sampling = true
	var frames: Array[float] = []
	var physics: Array[float] = []
	var gpu: Array[float] = []
	var draws: Array[float] = []
	var started = Time.get_ticks_usec()
	var previous = started
	var peak_memory = 0.0
	while Time.get_ticks_usec() - started < _seconds * 1000000.0:
		if g.match_state.phase == g.MatchState.Phase.FINISHED:
			g.match_seed = 90210
			g._start_match(false)
			g.bell_timer = 1000.0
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
	DirAccess.make_dir_recursive_absolute(_report_path.get_base_dir())
	var report = FileAccess.open(_report_path, FileAccess.WRITE)
	g.benchmark_sampling = false
	result["cpu_tick_ms"] = _stats(g.benchmark_cpu_ms)
	result["cpu_tick_ms"]["mean"] = _mean(g.benchmark_cpu_ms)
	result["quality"] = settings.effective_quality()
	result["msaa"] = root.msaa_3d
	result["screen_space_aa"] = root.screen_space_aa
	result["viewport"] = root.get_visible_rect().size
	result["seed"] = 90210
	result["alive_at_end"] = g.match_state.alive_count()
	# gl_compatibility accepts the measurement request and then reports 0.0 every
	# frame, so say outright whether the gpu_ms column holds anything.
	var gpu_median: float = float((result["gpu_ms"] as Dictionary).get("median", 0.0))
	result["gpu_timing_available"] = gpu_median > 0.0
	result["gpu_timing_note"] = "gpu_ms is measured GPU frame time." if gpu_median > 0.0 else "gpu_ms is unavailable on this renderer (median 0.0); read frame_ms instead."
	if g.has_method("native_profile"):
		result["native_profile"] = g.native_profile()
	report.store_string(JSON.stringify(result, "\t"))
	print("BENCHMARK ", JSON.stringify(result))
	profile.model.data = profile_copy
	profile.suppress_save = false
	g.queue_free()
	tree.quit()


func _stats(values: Array[float]) -> Dictionary:
	values.sort()
	if values.is_empty():
		return {}
	return {"median": values[values.size() / 2], "p95": values[mini(values.size() - 1, int(values.size() * 0.95))], "p99": values[mini(values.size() - 1, int(values.size() * 0.99))], "max": values[-1]}


func _mean(values: Array[float]) -> float:
	var total = 0.0
	for value in values:
		total += value
	return total / max(1, values.size())
