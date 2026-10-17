extends SceneTree

var results: Array[Dictionary] = []
var client_pid = -1


func _initialize() -> void:
	_run.call_deferred()


func _check(name: String, passed: bool) -> void:
	results.append({"name": name, "passed": passed})
	print("NETWORK ", name, ": ", "PASS" if passed else "FAIL")


func _wait_for(predicate: Callable, seconds := 30.0) -> bool:
	var deadline = Time.get_ticks_msec() + int(seconds * 1000.0)
	while not predicate.call() and Time.get_ticks_msec() < deadline:
		await process_frame
	return predicate.call()


func _read(name: String) -> Dictionary:
	var path = "res://.godot/verification/" + name + ".json"
	if not FileAccess.file_exists(path):
		return {}
	var value = JSON.parse_string(FileAccess.get_file_as_string(path))
	return value if value is Dictionary else {}


func _finish(game: Node3D) -> void:
	game.network.leave()
	if client_pid > 0 and OS.is_process_running(client_pid):
		OS.kill(client_pid)
	var failed = results.filter(func(r: Dictionary) -> bool: return not r["passed"])
	var file = FileAccess.open("res://.godot/verification/network-results.json", FileAccess.WRITE)
	file.store_string(JSON.stringify({"checks": results, "failures": failed.size()}, "\t"))
	file.close()
	quit(0 if failed.is_empty() else 1)


func _run() -> void:
	root.get_node("Profile").suppress_save = true
	for name in ["network-client", "network-client-moving", "network-client-spectating", "network-client-round-one", "network-client-rematch"]:
		var file = FileAccess.open("res://.godot/verification/" + name + ".json", FileAccess.WRITE)
		file.store_string("{}")
		file.close()
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	while not game.arena_ready:
		await process_frame
	await physics_frame
	print("TEST_HOST_BOOT ", Time.get_ticks_msec())
	game.host_room("HOST", "127.0.0.1", 26813, 50)
	_check("Host creates a 50-player room with a shareable code", game.network.mode == "host" and game.network.room_code.begins_with("LB1-") and game.menu.current == "lobby")
	client_pid = OS.create_process(OS.get_executable_path(), ["--headless", "--audio-driver", "Dummy", "--path", ProjectSettings.globalize_path("res://"), "--log-file", ProjectSettings.globalize_path("res://.godot/verification/network-client.log"), "--script", "res://tests/network_client_run.gd", "--", "--join-code=" + game.network.room_code])
	_check("A second game process launches", client_pid > 0)
	var joined: bool = await _wait_for(func() -> bool: return game.network.members.size() == 2)
	print("TEST_HOST_JOIN ", Time.get_ticks_msec(), " peers=", game.multiplayer.get_peers())
	_check("Room code joins the client to the lobby", joined)
	if not joined:
		_finish(game)
		return
	game.network.start_room(55501, game.arena_id)
	await _wait_for(func() -> bool: return not game.network.loading_round and game.network.started)
	for actor in game.actors:
		actor.protection = 8.0
	game.actors[1].body.global_position = Vector3(-4.5, 0.12, 15.5)
	game.actors[1].network_position = game.actors[1].body.global_position
	var start: Vector3 = game.actors[1].body.global_position
	game.actors[1].coins = 73
	game.actors[1].tags = 3
	game.actors[1].combo_max = 9
	game.prize_pool = 1707
	game.match_state.scores[1] = 11
	game.match_state.collect_checkpoint(1)
	game.match_state.penalize(1)
	_check("Host start fills 48 empty slots with bots", game.actors.filter(func(a) -> bool: return a.peer_id == 0).size() == 48 and game.match_state.alive_count() == 50)
	await _wait_for(func() -> bool: return _read("network-client-moving").has("joined"))
	_check("Remote input moves the server's human actor", game.actors[1].body.global_position.distance_to(start) > 2.0)
	_check("Remote camera pitch reaches the host avatar", absf(game.actors[1].control_pitch + 0.32) < 0.01 and absf(game.actors[1].rig.get_head_pitch() + 0.32) < 0.03)
	_check("Client receives host-authoritative points", _read("network-client-moving").get("score", -1) == 13)
	_check("Client receives the real pot and its own earned stats", _read("network-client-moving").get("coins", -1) == 73 and _read("network-client-moving").get("tags", -1) == 3 and _read("network-client-moving").get("pot", -1) == 1707)
	game.pause_match()
	var elapsed: float = game.match_state.elapsed
	await create_timer(0.3).timeout
	_check("Host's online menu does not pause other players", game.match_state.elapsed > elapsed and game.match_state.phase == game.MatchState.Phase.PLAYING)
	game.resume_match()
	game.match_state.scores[1] = 1
	game.actors[1].protection = 0.0
	game.actors[1].rule_cd = 0.0
	game._rule_break(game.actors[1], "TEST ELIMINATION", false)
	await _wait_for(func() -> bool: return _read("network-client-spectating").has("passed"))
	_check("Eliminated client spectates while the match continues", _read("network-client-spectating").get("passed", false) and game.match_state.alive_count() == 49)
	for id in range(2, 50):
		game.match_state.eliminate(id)
		game._eliminate_actor(game.actors[id])
	game.finish_match()
	await _wait_for(func() -> bool: return _read("network-client-round-one").has("passed"))
	_check("Final results reach the eliminated client", _read("network-client-round-one").get("passed", false))
	_check("Losing client keeps its authoritative earnings", _read("network-client-round-one").get("kept_earnings", false))
	game.network.start_room(55502, game.arena_id)
	await _wait_for(func() -> bool: return not game.network.loading_round and game.network.started)
	for actor in game.actors:
		actor.protection = 20.0
	await _wait_for(func() -> bool: return _read("network-client-rematch").has("passed"))
	_check("Host rematch restores the connected human and all bots", _read("network-client-rematch").get("passed", false) and game.match_state.alive_count() == 50)
	game.match_state.scores[1] = 11
	game.match_state.collect_checkpoint(1)
	game.match_state.penalize(1)
	game.actors[1].coins = 101
	game.actors[1].tags = 4
	for id in 50:
		if id != 1:
			game.match_state.eliminate(id)
			game._eliminate_actor(game.actors[id])
	game.finish_match()
	await _wait_for(func() -> bool: return _read("network-client").has("passed"))
	_check("Client sees its sole-survivor win and all 50 placements", _read("network-client").get("passed", false))
	_check("Winning client receives its personal earnings and full prize", _read("network-client").get("paid_winner", false))
	await _wait_for(func() -> bool: return game.network.members.size() == 1, 3.0)
	_check("Disconnected human slot returns to bot control", game.actors[1].peer_id == 0 and game.network.members.size() == 1)
	_finish(game)
