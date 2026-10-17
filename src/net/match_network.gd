extends Node

signal lobby_changed
signal problem(message: String)
signal match_requested(roster: Dictionary, seed_value: int, arena: String) ## arena = Arenas id.
signal arena_requested(round_id: int, arena: String)
signal snapshot_received(bytes: PackedByteArray)
signal feedback_received(title: String, detail: String, color: Color)

const Code = preload("res://src/net/room_code.gd")
const Snapshot = preload("res://src/net/snapshot.gd")
const PORT := 26731
const INPUT_RATE := 30.0
const PROTOCOL_VERSION := 2
const ARENA_LOAD_TIMEOUT := 30.0

var mode = "offline"
var room_code = ""
var local_slot = 0
var capacity = 50
var started = false
var members: Dictionary = {}
var inputs: Dictionary = {}
var _nonce = 0
var _name = "YOU"
var _sequence = 0
var _input_budget = 0.0
var _connect_deadline = 0.0
var _awaiting_room = false
var loading_round = false
var _round_id = 0
var _round_data: Dictionary = {}
var _waiting_for_arena: Dictionary = {}
var _arena_load_deadline = 0.0


func _ready() -> void:
	multiplayer.peer_disconnected.connect(_disconnected)
	multiplayer.connected_to_server.connect(_connected)
	multiplayer.connection_failed.connect(_connection_failed)
	multiplayer.server_disconnected.connect(_server_left)


static func local_address() -> String:
	var addresses = IP.get_local_addresses()
	# Prefer a home LAN address over virtual adapters with private 172.x addresses.
	for prefix in ["192.168.", "10."]:
		for address in addresses:
			if address.begins_with(prefix):
				return address
	for address in addresses:
		var parts: PackedStringArray = address.split(".")
		if parts.size() == 4 and parts[0] == "172" and int(parts[1]) >= 16 and int(parts[1]) <= 31:
			return address
	return "127.0.0.1"


func create_room(display_name: String, address: String, room_capacity: int, port := PORT) -> Error:
	leave()
	_nonce = int(Time.get_unix_time_from_system()) ^ randi()
	room_code = Code.encode(address.strip_edges(), port, _nonce)
	if room_code == "":
		problem.emit("Enter a valid IPv4 room address and port.")
		return ERR_INVALID_PARAMETER
	var peer = ENetMultiplayerPeer.new()
	capacity = clampi(room_capacity, 2, preload("res://src/game/match_state.gd").MAX_PLAYERS)
	var error = peer.create_server(port, capacity - 1, 3)
	if error != OK:
		room_code = ""
		problem.emit("Could not open the room on port %d. Try another port." % port)
		return error
	multiplayer.multiplayer_peer = peer
	mode = "host"
	local_slot = 0
	_name = _clean_name(display_name)
	members[1] = {"slot": 0, "name": _name}
	lobby_changed.emit()
	return OK


func join_room(display_name: String, code: String) -> Error:
	var decoded = Code.decode(code)
	if decoded.has("error"):
		problem.emit(decoded["error"])
		return ERR_INVALID_PARAMETER
	leave()
	var peer = ENetMultiplayerPeer.new()
	var error = peer.create_client(decoded["address"], decoded["port"], 3)
	if error != OK:
		problem.emit("Could not connect to that room.")
		return error
	_nonce = decoded["nonce"]
	_name = _clean_name(display_name)
	room_code = code.strip_edges().to_upper()
	mode = "client"
	_awaiting_room = true
	_connect_deadline = Time.get_ticks_msec() / 1000.0 + 12.0
	multiplayer.multiplayer_peer = peer
	lobby_changed.emit()
	return OK


func leave() -> void:
	if multiplayer.multiplayer_peer is ENetMultiplayerPeer:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	mode = "offline"
	room_code = ""
	local_slot = 0
	started = false
	_awaiting_room = false
	members.clear()
	inputs.clear()
	_sequence = 0
	loading_round = false
	_round_id = 0
	_round_data.clear()
	_waiting_for_arena.clear()
	_arena_load_deadline = 0.0


func _process(_delta: float) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if _awaiting_room and now >= _connect_deadline:
		_connection_failed()
	if mode == "host" and loading_round and _arena_load_deadline > 0.0 and now >= _arena_load_deadline:
		_expire_arena_waiters()


func _expire_arena_waiters() -> void:
	_arena_load_deadline = 0.0
	for id in _waiting_for_arena.keys():
		var peer_id := int(id)
		if peer_id == 1:
			continue
		if peer_id in multiplayer.get_peers():
			_rejected.rpc_id(peer_id, "Arena loading took too long. Rejoin the room to try again.")
			var transport := multiplayer.multiplayer_peer as ENetMultiplayerPeer
			transport.get_peer(peer_id).peer_disconnect_later()
		_disconnected(peer_id)


func start_room(seed_value: int, arena: String) -> void:
	if mode != "host" or loading_round:
		return
	loading_round = true
	_arena_load_deadline = Time.get_ticks_msec() / 1000.0 + ARENA_LOAD_TIMEOUT
	_round_id += 1
	_waiting_for_arena.clear()
	for peer_id in members:
		_waiting_for_arena[int(peer_id)] = true
	var roster = roster_by_slot()
	_round_data = {"roster": roster, "seed": seed_value, "arena": arena}
	_prepare_round.rpc(_round_id, arena)
	arena_requested.emit(_round_id, arena)


func arena_loaded(round_id: int) -> void:
	if not loading_round or round_id != _round_id:
		return
	if mode == "host":
		_waiting_for_arena.erase(1)
		_commit_when_ready()
	elif mode == "client":
		_arena_loaded.rpc_id(1, round_id)


func _commit_when_ready() -> void:
	if not loading_round or not _waiting_for_arena.is_empty():
		return
	loading_round = false
	_arena_load_deadline = 0.0
	started = true
	inputs.clear()
	var data = _round_data
	_round_data = {}
	for peer_id in members:
		if int(peer_id) > 1:
			_begin_round.rpc_id(int(peer_id), data["roster"], capacity, data["seed"], data["arena"])
	match_requested.emit(data["roster"], data["seed"], data["arena"])


func roster_by_slot() -> Dictionary:
	var roster: Dictionary = {}
	for info in members.values():
		roster[int(info["slot"])] = info["name"]
	return roster


func peer_for_slot(slot: int) -> int:
	for peer_id in members:
		if int(members[peer_id]["slot"]) == slot:
			return int(peer_id)
	return 0


func send_input(delta: float, wish: Vector2, yaw: float, jump: bool, hit: bool, pitch := 0.0, jump_held := false) -> void:
	if mode != "client" or not started:
		return
	_input_budget += delta
	var pending: Dictionary = inputs.get(-1, {"jump": false, "hit": false})
	pending["jump"] = pending["jump"] or jump
	pending["hit"] = pending["hit"] or hit
	inputs[-1] = pending
	if _input_budget < 1.0 / INPUT_RATE:
		return
	_input_budget = 0.0
	_sequence += 1
	_submit_input.rpc_id(1, _sequence, wish, yaw, pending["jump"], pending["hit"], pitch, jump_held)
	inputs.erase(-1)


func consume_input(slot: int) -> Dictionary:
	var data: Dictionary = inputs.get(slot, {})
	if data.is_empty():
		return {"wish": Vector2.ZERO, "yaw": 0.0, "pitch": 0.0, "jump": false, "hit": false, "jump_held": false}
	var result = data.duplicate()
	if Time.get_ticks_msec() - int(data["time"]) > 350:
		result["wish"] = Vector2.ZERO
		result["jump"] = false
		result["hit"] = false
		result["jump_held"] = false
	data["jump"] = false
	data["hit"] = false
	return result


func send_snapshot(bytes: PackedByteArray, final := false) -> void:
	if mode != "host" or not started:
		return
	for peer_id in members:
		if int(peer_id) <= 1:
			continue
		var personal = Snapshot.for_player(bytes, get_parent(), int(members[peer_id]["slot"]))
		if final:
			_final_snapshot.rpc_id(int(peer_id), personal)
		else:
			_snapshot.rpc_id(int(peer_id), personal)


func send_feedback(slot: int, title: String, detail: String, color: Color) -> void:
	if mode != "host":
		return
	var peer_id = peer_for_slot(slot)
	if peer_id > 1:
		_feedback.rpc_id(peer_id, title, detail, color)


func _connected() -> void:
	_register.rpc_id(1, _name, _nonce, PROTOCOL_VERSION)


@rpc("any_peer", "call_remote", "reliable", 0)
func _register(display_name: String, nonce: int, protocol: int) -> void:
	if mode != "host":
		return
	var peer_id = multiplayer.get_remote_sender_id()
	if members.has(peer_id):
		return
	if protocol != PROTOCOL_VERSION:
		_rejected.rpc_id(peer_id, "Game versions differ. Update both players to the same version.")
		return
	if nonce != _nonce or started or loading_round or members.size() >= capacity:
		_rejected.rpc_id(peer_id, "This room has started, is full, or the code has expired.")
		return
	var taken: Array = members.values().map(func(info: Dictionary) -> int: return int(info["slot"]))
	var slot = 1
	while slot in taken:
		slot += 1
	members[peer_id] = {"slot": slot, "name": _clean_name(display_name)}
	_welcome.rpc_id(peer_id, slot, capacity)
	_broadcast_lobby()


@rpc("authority", "call_remote", "reliable", 0)
func _welcome(slot: int, size: int) -> void:
	local_slot = slot
	capacity = size
	_awaiting_room = false


func _broadcast_lobby() -> void:
	for peer_id in members:
		if int(peer_id) != 1:
			_lobby.rpc_id(int(peer_id), members)
	lobby_changed.emit()


@rpc("authority", "call_remote", "reliable", 0)
func _lobby(roster: Dictionary) -> void:
	members = roster
	lobby_changed.emit()


@rpc("authority", "call_remote", "reliable", 0)
func _prepare_round(round_id: int, arena: String) -> void:
	if mode != "client" or round_id <= _round_id:
		return
	_round_id = round_id
	loading_round = true
	arena_requested.emit(round_id, arena)


@rpc("any_peer", "call_remote", "reliable", 0)
func _arena_loaded(round_id: int) -> void:
	var peer_id = multiplayer.get_remote_sender_id()
	if mode != "host" or not loading_round or round_id != _round_id or not members.has(peer_id):
		return
	_waiting_for_arena.erase(peer_id)
	_commit_when_ready()


@rpc("authority", "call_remote", "reliable", 0)
func _begin_round(roster: Dictionary, size: int, seed_value: int, arena: String) -> void:
	if mode != "client" or not loading_round:
		return
	loading_round = false
	started = true
	capacity = size
	inputs.clear()
	_sequence = 0
	match_requested.emit(roster, seed_value, arena)


@rpc("any_peer", "call_remote", "unreliable_ordered", 1)
func _submit_input(sequence: int, wish: Vector2, yaw: float, jump: bool, hit: bool, pitch := 0.0, jump_held := false) -> void:
	if mode != "host" or not started or not wish.is_finite() or not is_finite(yaw) or not is_finite(pitch):
		return
	var peer_id = multiplayer.get_remote_sender_id()
	if not members.has(peer_id):
		return
	var slot = int(members[peer_id]["slot"])
	var old: Dictionary = inputs.get(slot, {})
	if sequence <= int(old.get("sequence", -1)):
		return
	inputs[slot] = {"sequence": sequence, "wish": wish.limit_length(1.45), "yaw": wrapf(yaw, -PI, PI), "pitch": clampf(pitch, -0.8, 0.8), "jump": jump or old.get("jump", false), "hit": hit or old.get("hit", false), "jump_held": jump_held, "time": Time.get_ticks_msec()}


@rpc("authority", "call_remote", "unreliable_ordered", 2)
func _snapshot(bytes: PackedByteArray) -> void:
	if mode == "client" and started:
		snapshot_received.emit(bytes)


@rpc("authority", "call_remote", "reliable", 0)
func _final_snapshot(bytes: PackedByteArray) -> void:
	if mode == "client" and started:
		snapshot_received.emit(bytes)


@rpc("authority", "call_remote", "reliable", 0)
func _feedback(title: String, detail: String, color: Color) -> void:
	feedback_received.emit(title, detail, color)


@rpc("authority", "call_remote", "reliable", 0)
func _rejected(message: String) -> void:
	leave()
	problem.emit(message)


func _disconnected(peer_id: int) -> void:
	if mode == "host" and members.has(peer_id):
		var slot = int(members[peer_id]["slot"])
		members.erase(peer_id)
		inputs.erase(slot)
		_waiting_for_arena.erase(peer_id)
		if loading_round:
			_round_data["roster"].erase(slot)
			_commit_when_ready()
		# The game returns the disconnected human's slot to its bot controller.
		lobby_changed.emit()
		if not started:
			_broadcast_lobby()


func _connection_failed() -> void:
	leave()
	problem.emit("Room unreachable. Check the code and use the same network or a reachable host address.")


func _server_left() -> void:
	leave()
	problem.emit("The host closed the room. You can start an offline match or join another room.")


static func _clean_name(value: String) -> String:
	var result = value.strip_edges().replace("\n", " ").replace("\r", " ").replace("\t", " ").left(16)
	return "PLAYER" if result == "" else result
