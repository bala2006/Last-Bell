extends SceneTree

const Network = preload("res://src/net/match_network.gd")

var failures := 0
var host: Node
var ready_client: Node
var stalled_client: Node
var host_rounds: Array[Dictionary] = []
var ready_rounds: Array[Dictionary] = []
var stalled_errors: Array[String] = []
var acknowledge_ready := true


func _initialize() -> void:
	_run.call_deferred()


func _check(label: String, passed: bool) -> void:
	print("NETWORK_TIMEOUT ", label, ": ", "PASS" if passed else "FAIL")
	if not passed:
		failures += 1


func _wait_for(predicate: Callable) -> bool:
	var deadline := Time.get_ticks_msec() + 5000
	while not predicate.call() and Time.get_ticks_msec() < deadline:
		await process_frame
	return predicate.call()


func _peer(label: String) -> Node:
	var branch := Node.new()
	branch.name = label
	root.add_child(branch)
	set_multiplayer(SceneMultiplayer.new(), branch.get_path())
	var network := Network.new()
	network.name = "Network"
	branch.add_child(network)
	return network


func _finish() -> void:
	for network in [host, ready_client, stalled_client]:
		network.leave()
		network.get_parent().queue_free()
	await process_frame
	print("NETWORK_TIMEOUT_FAILURES=", failures)
	quit(0 if failures == 0 else 1)


func _run() -> void:
	root.get_node("Profile").suppress_save = true
	host = _peer("TimeoutHost")
	ready_client = _peer("ReadyClient")
	stalled_client = _peer("StalledClient")
	host.arena_requested.connect(func(round_id: int, _arena: String) -> void: host.arena_loaded(round_id))
	ready_client.arena_requested.connect(func(round_id: int, _arena: String) -> void:
		if acknowledge_ready:
			ready_client.arena_loaded(round_id))
	host.match_requested.connect(func(roster: Dictionary, seed_value: int, _arena: String) -> void:
		host_rounds.append({"roster": roster.duplicate(), "seed": seed_value}))
	ready_client.match_requested.connect(func(roster: Dictionary, seed_value: int, _arena: String) -> void:
		ready_rounds.append({"roster": roster.duplicate(), "seed": seed_value}))
	stalled_client.problem.connect(func(message: String) -> void: stalled_errors.append(message))
	var opened: int = host.create_room("HOST", "127.0.0.1", 50, 26814)
	_check("Host opens an isolated ENet room", opened == OK)
	if opened != OK:
		await _finish()
		return
	ready_client.join_room("READY", host.room_code)
	var joined: bool = await _wait_for(func() -> bool: return host.members.size() == 2 and not ready_client._awaiting_room)
	_check("Ready client joins before the stalled client", joined)
	if not joined:
		await _finish()
		return
	stalled_client.join_room("STALLED", host.room_code)
	joined = await _wait_for(func() -> bool: return host.members.size() == 3 and not stalled_client._awaiting_room)
	_check("Stalled client joins the same room", joined)
	if not joined:
		await _finish()
		return
	var stalled_slot: int = stalled_client.local_slot
	var stalled_id: int = host.peer_for_slot(stalled_slot)
	host.start_room(90210, "schoolyard")
	var waiting: bool = await _wait_for(func() -> bool:
		return stalled_client.loading_round and host._waiting_for_arena.size() == 1 and host._waiting_for_arena.has(stalled_id))
	_check("Loaded peers wait while the stalled client has not acknowledged", waiting and host.loading_round and host_rounds.is_empty())
	var previous_round: int = host._round_id
	host._arena_load_deadline = Time.get_ticks_msec() / 1000.0 - 0.001
	host._process(0.0)
	var began: bool = await _wait_for(func() -> bool:
		return host_rounds.size() == 1 and ready_rounds.size() == 1 and not stalled_errors.is_empty())
	_check("Expiry starts the ready peers and gives the stalled client an error", began)
	_check("Stalled slot becomes bot allocation in both start rosters", began and host.peer_for_slot(stalled_slot) == 0 and not host_rounds[0]["roster"].has(stalled_slot) and not ready_rounds[0]["roster"].has(stalled_slot))
	_check("Client error explains the arena loading timeout", not stalled_errors.is_empty() and stalled_errors[0].contains("Arena loading took too long"))
	_check("Timed-out client cannot enter the match", stalled_client.mode == "offline" and not stalled_client.started and not stalled_client.loading_round)
	stalled_client.arena_loaded(previous_round)
	host._process(0.0)
	_check("Late completion cannot restart the expired round", host_rounds.size() == 1 and ready_rounds.size() == 1)
	acknowledge_ready = false
	host.start_room(90211, "office")
	var preparing: bool = await _wait_for(func() -> bool: return ready_client._round_id == host._round_id and ready_client.loading_round)
	_check("Remaining peers can prepare another round", preparing)
	ready_client.arena_loaded(previous_round)
	host.arena_loaded(previous_round)
	await process_frame
	_check("Old round completion cannot release the new barrier", host.loading_round and host_rounds.size() == 1)
	ready_client.arena_loaded(host._round_id)
	var rematched: bool = await _wait_for(func() -> bool: return host_rounds.size() == 2 and ready_rounds.size() == 2)
	_check("Current completion starts the rematch once", rematched and host_rounds[1]["seed"] == 90211)
	await _finish()
