extends SceneTree
## Direct CPU probe: drives the simulation at a fixed timestep and reports
## wall-clock cost per tick plus the native subsystem profile. Runs headless.
## godot --headless --path . -s res://tests/perf_probe.gd -- --ticks=600 --arena=schoolyard

var _ticks := 600
var _arena := "schoolyard"
var _warm := 120
var _mode := "survival"


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--ticks="):
			_ticks = int(arg.trim_prefix("--ticks="))
		elif arg.begins_with("--arena="):
			_arena = arg.trim_prefix("--arena=")
		elif arg.begins_with("--warm="):
			_warm = int(arg.trim_prefix("--warm="))
		elif arg.begins_with("--mode="):
			_mode = arg.trim_prefix("--mode=")
	_run.call_deferred()


func _time_call(body: Callable) -> float:
	var started := Time.get_ticks_usec()
	body.call()
	return (Time.get_ticks_usec() - started) / 1000.0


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
	await physics_frame
	scene.network.leave()
	scene.match_seed = 90210
	scene.start_mode(_mode, false, _arena)
	await physics_frame
	scene.match_seed = 90210
	scene._start_match(false)
	scene.cam.yaw = 0.0
	scene.cam.pitch = 0.25
	scene.bell_timer = 1000.0
	var dt := 1.0 / 60.0
	for i in _warm:
		scene._physics_process(dt)
		if i % 20 == 0:
			await physics_frame
	var samples: Array[float] = []
	var whole_start := Time.get_ticks_usec()
	for i in _ticks:
		var t := Time.get_ticks_usec()
		scene._physics_process(dt)
		samples.append((Time.get_ticks_usec() - t) / 1000.0)
		if i % 20 == 0:
			await physics_frame
	var total_ms := (Time.get_ticks_usec() - whole_start) / 1000.0
	samples.sort()
	var median := samples[samples.size() / 2]
	var p95 := samples[mini(samples.size() - 1, int(samples.size() * 0.95))]
	var p99 := samples[mini(samples.size() - 1, int(samples.size() * 0.99))]
	# Rule toggles walk the whole navigation graph; time one so a hitch here is visible.
	var lava_on := _time_call(func() -> void: scene.navigation.set_lava(true))
	var lava_off := _time_call(func() -> void: scene.navigation.set_lava(false))
	scene.navigation.set_lava(false)
	var report := {
		"arena": _arena,
		"mode": _mode,
		"lava_toggle_ms": {"on": lava_on, "off": lava_off},
		"ticks": _ticks,
		"players": scene.match_count,
		"tick_ms_median": median,
		"tick_ms_p95": p95,
		"tick_ms_p99": p99,
		"tick_ms_max": samples[-1],
		"tick_ms_mean": total_ms / float(_ticks),
		"sim_fps_equivalent": 1000.0 / median,
		"arena_timings": scene.arena_timings,
	}
	if scene.has_method("native_profile"):
		report["native_profile"] = scene.native_profile()
	print("PERF ", JSON.stringify(report, "\t"))
	profile.model.data = {}
	quit(0)
