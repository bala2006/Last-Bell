extends SceneTree


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var seed_value = 90210
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--seed="):
			seed_value = int(arg.trim_prefix("--seed="))
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	while not game.arena_ready:
		await process_frame
	await physics_frame
	game.match_seed = seed_value
	game.match_count = 50
	game.roster = {0: "BOT 001"}
	game._start_match(false)
	game.player.is_player = false
	game.player.peer_id = 0
	# Keep the original game timestep while running an accelerated bot playtest.
	Engine.physics_ticks_per_second = 180
	Engine.max_physics_steps_per_frame = 16
	Engine.time_scale = 3.0
	var started = Time.get_ticks_msec()
	var samples: Array[Dictionary] = []
	var next_sample = 30.0
	var deadline = Time.get_ticks_msec() + 450000
	while game.match_state.phase == game.MatchState.Phase.PLAYING and Time.get_ticks_msec() < deadline:
		await process_frame
		if game.match_state.elapsed >= next_sample:
			var total_points = 0
			var total_mistakes = 0
			var total_pickups = 0
			for score in game.match_state.scores:
				total_points += score
			for mistakes in game.match_state.mistakes:
				total_mistakes += mistakes
			for pickups in game.match_state.checkpoints:
				total_pickups += pickups
			var sample = {"seconds": snappedf(game.match_state.elapsed, 0.1), "alive": game.match_state.alive_count(), "points": total_points, "mistakes": total_mistakes, "pickups": total_pickups, "rules": game.rules.duplicate()}
			samples.append(sample)
			print("BALANCE ", JSON.stringify(sample))
			next_sample += 30.0
	var report = {"seed": seed_value, "players": 50, "physics_timestep": 1.0 / 60.0, "time_scale": 3.0, "finished": game.match_state.phase == game.MatchState.Phase.FINISHED, "elapsed": game.match_state.elapsed, "wall_seconds": (Time.get_ticks_msec() - started) / 1000.0, "winner": game.match_state.winners(), "first_elimination": game.match_state.eliminated_at[game.match_state.elimination_order[0]] if not game.match_state.elimination_order.is_empty() else -1.0, "samples": samples, "scores": game.match_state.scores, "mistakes": game.match_state.mistakes, "checkpoints": game.match_state.checkpoints}
	var file = FileAccess.open("res://.godot/verification/balance-%d.json" % seed_value, FileAccess.WRITE)
	file.store_string(JSON.stringify(report, "\t"))
	file.close()
	Engine.time_scale = 1.0
	print("BALANCE_FINISHED=", report["finished"], " ELAPSED=", report["elapsed"])
	quit(0 if report["finished"] else 1)
