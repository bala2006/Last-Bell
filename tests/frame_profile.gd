extends RefCounted


func measure(game: Node3D, label: String, seconds := 12.0) -> Dictionary:
	game.network.leave()
	game.match_count = 50
	game.match_seed = 90210
	game._start_match(false)
	game.cam.yaw = 0.0
	game.cam.pitch = 0.25
	if label == "hazards":
		game._activate_rule("FLOOR IS LAVA")
		game._activate_rule("GIANT")
		game.rules.assign(["TAG", "FLOOR IS LAVA", "GIANT"])
		game.hazard_recovery = 0.0
	game.bell_timer = 1000.0
	await game.get_tree().create_timer(2.0).timeout
	var frames: Array[float] = []
	var physics: Array[float] = []
	var draw_calls: Array[float] = []
	var started = Time.get_ticks_usec()
	var previous = started
	while Time.get_ticks_usec() - started < seconds * 1000000.0:
		await game.get_tree().process_frame
		var now = Time.get_ticks_usec()
		frames.append((now - previous) / 1000.0)
		previous = now
		physics.append(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
		draw_calls.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	frames.sort()
	physics.sort()
	draw_calls.sort()
	return {"scenario": label, "samples": frames.size(), "players": game.match_state.alive_count(), "adapter": RenderingServer.get_video_adapter_name(), "frame_ms": _stats(frames), "physics_ms": _stats(physics), "draw_calls": _stats(draw_calls)}


func _stats(values: Array[float]) -> Dictionary:
	return {"median": snappedf(values[values.size() / 2], 0.01), "p95": snappedf(values[int(values.size() * 0.95)], 0.01), "p99": snappedf(values[int(values.size() * 0.99)], 0.01), "max": snappedf(values[-1], 0.01)}
