extends SceneTree


func _initialize() -> void:
	_run.call_deferred()


func _wait_for(predicate: Callable, seconds := 30.0) -> bool:
	var deadline = Time.get_ticks_msec() + int(seconds * 1000.0)
	while not predicate.call() and Time.get_ticks_msec() < deadline:
		await process_frame
	return predicate.call()


func _report(path: String, data: Dictionary) -> void:
	var file = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()


func _run() -> void:
	root.get_node("Profile").suppress_save = true
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	while not game.arena_ready:
		await process_frame
	print("TEST_CLIENT_BOOT ", Time.get_ticks_msec(), " args=", OS.get_cmdline_user_args(), " mode=", game.network.mode)
	var started: bool = await _wait_for(func() -> bool: return game.network.mode == "client" and game.network.local_slot == 1 and game.match_state.phase == game.MatchState.Phase.PLAYING and game.last_snapshot >= 0)
	if not started:
		_report("res://.godot/verification/network-client.json", {"passed": false, "error": "Client did not join and start", "mode": game.network.mode, "message": game.menu.current})
		quit(1)
		return
	var profile = root.get_node("Profile")
	var wallet_before: int = profile.model.coins()
	await _wait_for(func() -> bool: return game.countdown <= 0.0)
	Input.action_press("move_forward")
	await create_timer(2.0).timeout
	Input.action_release("move_forward")
	_report("res://.godot/verification/network-client-moving.json", {"joined": true, "local_slot": game.player.id, "score": game.match_state.scores[1], "snapshot": game.last_snapshot, "seed": game.match_seed, "coins": game.player.coins, "tags": game.player.tags, "pot": game.prize_pool})
	var spectating: bool = await _wait_for(func() -> bool: return not game.match_state.is_alive(1))
	_report("res://.godot/verification/network-client-spectating.json", {"passed": spectating and game.camera_actor().id != 1, "score": game.match_state.scores[1], "phase": game.match_state.phase, "target": game.camera_actor().id})
	var finished: bool = await _wait_for(func() -> bool: return game.match_state.phase == game.MatchState.Phase.FINISHED)
	var report: Dictionary = game.menu.screens["results"]._report
	_report("res://.godot/verification/network-client-round-one.json", {"passed": finished and game.menu.current == "results" and game.match_state.winners() == [0], "standing": game.match_state.rank(1), "kept_earnings": report.get("coins", 0) == 73 and report.get("tags", 0) == 3 and profile.model.coins() >= wallet_before + 73})
	var rematch: bool = await _wait_for(func() -> bool: return game.match_state.phase == game.MatchState.Phase.PLAYING and game.match_state.is_alive(1) and game.match_state.scores[1] == 15)
	_report("res://.godot/verification/network-client-rematch.json", {"passed": rematch, "seed": game.match_seed})
	finished = await _wait_for(func() -> bool: return game.match_state.phase == game.MatchState.Phase.FINISHED)
	var passed: bool = finished and game.match_state.winners() == [1] and game.standings_rows().size() == 50 and game.match_state.scores[1] == 13
	report = game.menu.screens["results"]._report
	_report("res://.godot/verification/network-client.json", {"passed": passed and started and spectating and rematch, "local_slot": game.player.id, "winner": game.match_state.winners(), "points": game.match_state.scores[1], "results_rows": game.standings_rows().size(), "bots": game.actors.filter(func(a) -> bool: return a.peer_id == 0).size(), "paid_winner": report.get("coins", 0) == 101 and report.get("tags", 0) == 4 and report.get("won", false) and game.prize_pool == 4900})
	game.network.leave()
	quit(0 if passed else 1)
