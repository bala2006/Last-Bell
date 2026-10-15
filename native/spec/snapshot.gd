extends RefCounted
## Compact authoritative match snapshot (host -> clients). 22 bytes per actor keeps a
## full 50-player state inside one unfragmented UDP packet.

const Actor = preload("res://src/game/actor.gd")
const Rules = preload("res://src/data/rules.gd")
const HEADER := 53
const PER_ACTOR := 22
const PER_CHECKPOINT := 7
const LOCAL_STATS := 21
const PENALTIES := ["", "TAGGED!", "MOVED ON RED LIGHT!", "TOUCHED THE LAVA!", "OUTSIDE THE RECESS RING!", "FELL OUT OF THE YARD!", "STILL IT AT ZERO!"]


static func pack(g: Node3D) -> PackedByteArray:
	var buffer = StreamPeerBuffer.new()
	buffer.put_u32(g.match_seed)
	g.snapshot_sequence += 1
	buffer.put_u32(g.snapshot_sequence)
	buffer.put_float(g.match_state.elapsed)
	buffer.put_u8(g.match_state.phase)
	buffer.put_u8(1 if g.match_state.sudden_death else 0)
	buffer.put_u8(g.match_state.scores.size())
	var rule_mask = 0
	for i in Rules.ORDER.size():
		if g.rules.has(Rules.ORDER[i]):
			rule_mask |= 1 << i
	buffer.put_u8(rule_mask)
	buffer.put_u8(1 if g.red_light else 0)
	for value in [g.red_timer, g.red_grace, g.hazard_recovery, g.bell_timer]:
		buffer.put_float(value)
	buffer.put_u8(Rules.ORDER.find(g.pending_rule) + 1)
	buffer.put_u8(Rules.ORDER.find(g.pending_remove) + 1)
	buffer.put_16(g.potato_holder)
	buffer.put_float(g.potato_timer)
	buffer.put_u32(g.prize_pool)
	buffer.put_float(g.tag_round_timer)
	buffer.put_u8(clampi(roundi(g.tag_break * 10.0), 0, 255))
	buffer.put_u16(clampi(g.bell_count, 0, 65535))
	for i in g.match_state.scores.size():
		var a: Actor = g.actors[i]
		var position = a.body.global_position
		for value in [position.x, position.y, position.z]:
			buffer.put_16(clampi(roundi(value * 100.0), -32768, 32767))
		buffer.put_u16(roundi(fposmod(a.rig.rotation.y, TAU) / TAU * 65535.0))
		buffer.put_u16(roundi(fposmod(a.control_yaw if a.is_player or a.peer_id > 1 else a.rig.rotation.y, TAU) / TAU * 65535.0))
		buffer.put_u8(clampi(roundi((a.control_pitch + 0.8) / 1.6 * 255.0), 0, 255))
		buffer.put_u16(mini(65535, g.match_state.scores[i]))
		buffer.put_u16(mini(65535, g.match_state.mistakes[i]))
		buffer.put_u16(mini(65535, g.match_state.checkpoints[i]))
		var flags = (1 if g.match_state.is_alive(i) else 0) | (2 if a.giant else 0) | (4 if g.is_it(i) else 0) | (8 if a.protection > 0.0 else 0) | (16 if a.attack_windup > 0.0 else 0) | (32 if a.shield_t > 0.0 else 0) | (64 if a.sneak_t > 0.0 else 0)
		buffer.put_u8(flags)
		buffer.put_u8(clampi(roundi(a.tag_timer * 10.0), 0, 255))
		buffer.put_u8(clampi(roundi(a.outside_time * 10.0), 0, 255))
		buffer.put_u16(65535 if g.match_state.eliminated_at[i] < 0.0 else clampi(roundi(g.match_state.eliminated_at[i] * 10.0), 0, 65534))
	buffer.put_u8(g.match_state.elimination_order.size())
	for id in g.match_state.elimination_order:
		buffer.put_u8(id)
	for pickup: Dictionary in g.pickups.checkpoints:
		buffer.put_u8(1 if pickup["active"] else 0)
		var position: Vector3 = pickup["position"]
		for value in [position.x, position.y, position.z]:
			buffer.put_16(clampi(roundi(value * 100.0), -32768, 32767))
	for i in LOCAL_STATS:
		buffer.put_u8(0)
	return for_player(buffer.data_array, g, g.player.id)


## Reuse the shared world body; only these 21 bytes differ between recipients.
static func for_player(bytes: PackedByteArray, g: Node3D, slot: int) -> PackedByteArray:
	var buffer = StreamPeerBuffer.new()
	buffer.data_array = bytes
	buffer.seek(bytes.size() - LOCAL_STATS)
	var a: Actor = g.actors[slot]
	buffer.put_u8(slot)
	buffer.put_u32(clampi(a.coins, 0, 0xffffffff))
	for value in [a.tags, a.powers_used, a.potato_passes, a.red_survived]:
		buffer.put_u16(clampi(value, 0, 65535))
	buffer.put_u8(clampi(a.combo, 0, 255))
	buffer.put_u8(clampi(roundi(a.combo_t * 10.0), 0, 255))
	buffer.put_u16(clampi(a.combo_max, 0, 65535))
	buffer.put_u16(clampi(a.tag_rounds, 0, 65535))
	buffer.put_u8(1 if a.opening_claimed else 0)
	buffer.put_u8(maxi(0, PENALTIES.find(a.last_penalty)))
	return buffer.data_array


## Applies a host snapshot on a client. Rejects stale, foreign-round and short packets.
static func apply(g: Node3D, bytes: PackedByteArray) -> void:
	if bytes.size() < HEADER + LOCAL_STATS or bytes.size() >= 1300 or g.match_state.scores.is_empty():
		return
	var buffer = StreamPeerBuffer.new()
	buffer.data_array = bytes
	if buffer.get_u32() != g.match_seed:
		return
	var sequence = buffer.get_u32()
	if sequence <= g.last_snapshot:
		return
	var elapsed = buffer.get_float()
	var phase = buffer.get_u8()
	var sudden = buffer.get_u8()
	var count = buffer.get_u8()
	var checkpoint_bytes: int = g.pickups.checkpoints.size() * PER_CHECKPOINT
	if count != g.match_state.scores.size() or bytes.size() < HEADER + count * PER_ACTOR + checkpoint_bytes + LOCAL_STATS or not is_finite(elapsed) or phase > g.MatchState.Phase.FINISHED:
		return
	# Validate the variable tail before advancing the sequence or changing the world.
	buffer.seek(HEADER - 1 + count * PER_ACTOR)
	var eliminated_count = buffer.get_u8()
	if eliminated_count > count or bytes.size() != HEADER + count * PER_ACTOR + eliminated_count + checkpoint_bytes + LOCAL_STATS:
		return
	var order: Array[int] = []
	for i in eliminated_count:
		var id = buffer.get_u8()
		if id >= count or order.has(id):
			return
		order.append(id)
	buffer.seek(bytes.size() - LOCAL_STATS)
	if buffer.get_u8() != g.player.id:
		return
	var local_coins = buffer.get_u32()
	var local_tags = buffer.get_u16()
	var local_powers = buffer.get_u16()
	var local_passes = buffer.get_u16()
	var local_red = buffer.get_u16()
	var local_combo = buffer.get_u8()
	var local_combo_t = buffer.get_u8() / 10.0
	var local_combo_max = buffer.get_u16()
	var local_rounds = buffer.get_u16()
	var opening = buffer.get_u8()
	var cause = buffer.get_u8()
	if opening > 1 or cause >= PENALTIES.size():
		return
	buffer.seek(17)
	for i in 4:
		if not is_finite(buffer.get_float()):
			return
	buffer.seek(45)
	if not is_finite(buffer.get_float()):
		return
	buffer.seek(15)
	g.last_snapshot = sequence
	var previous_phase: int = g.match_state.phase
	var old_rules: Array = g.rules.duplicate()
	g.match_state.elapsed = elapsed
	g.match_state.sudden_death = sudden == 1
	g.match_state.phase = phase
	var rule_mask = buffer.get_u8()
	g.rules.clear()
	for i in Rules.ORDER.size():
		if rule_mask & (1 << i):
			g.rules.append(Rules.ORDER[i])
	g.red_light = buffer.get_u8() == 1
	g.red_timer = buffer.get_float()
	g.red_grace = buffer.get_float()
	g.hazard_recovery = buffer.get_float()
	g.bell_timer = buffer.get_float()
	var pending_index = buffer.get_u8() - 1
	var remove_index = buffer.get_u8() - 1
	g.pending_rule = Rules.ORDER[pending_index] if pending_index >= 0 and pending_index < Rules.ORDER.size() else ""
	g.pending_remove = Rules.ORDER[remove_index] if remove_index >= 0 and remove_index < Rules.ORDER.size() else ""
	g.potato_holder = buffer.get_16()
	g.potato_timer = buffer.get_float()
	var old_pool: int = g.prize_pool
	g.prize_pool = buffer.get_u32()
	g.tag_round_timer = buffer.get_float()
	g.tag_break = buffer.get_u8() / 10.0
	g.bell_count = buffer.get_u16()
	g.player.coins = local_coins
	g.player.tags = local_tags
	g.player.powers_used = local_powers
	g.player.potato_passes = local_passes
	g.player.red_survived = local_red
	g.player.combo = local_combo
	g.player.combo_t = local_combo_t
	g.player.combo_max = local_combo_max
	g.player.tag_rounds = local_rounds
	g.rounds_survived = local_rounds
	g.player.opening_claimed = opening == 1
	g.player.last_penalty = PENALTIES[cause]
	g.match_state.elimination_order.assign(order)
	var newly_out: Array[Actor] = []
	g.it_ids.clear()
	for id in count:
		var a: Actor = g.actors[id]
		a.network_position = Vector3(buffer.get_16(), buffer.get_16(), buffer.get_16()) / 100.0
		a.network_yaw = buffer.get_u16() / 65535.0 * TAU
		a.control_yaw = buffer.get_u16() / 65535.0 * TAU
		a.control_pitch = buffer.get_u8() / 255.0 * 1.6 - 0.8
		var old_score: int = g.match_state.scores[id]
		var old_alive: bool = g.match_state.alive[id]
		g.match_state.scores[id] = buffer.get_u16()
		g.match_state.mistakes[id] = buffer.get_u16()
		g.match_state.checkpoints[id] = buffer.get_u16()
		a.checkpoints = g.match_state.checkpoints[id]
		var flags = buffer.get_u8()
		g.match_state.alive[id] = (flags & 1) != 0
		var giant = (flags & 2) != 0
		if giant != a.giant:
			g.set_giant(a, giant)
		if flags & 4:
			g.it_ids[id] = true
		a.protection = 0.2 if flags & 8 else 0.0
		if flags & 16 and a.attack_windup <= 0.0:
			a.rig.prepare_attack(0.12)
		a.attack_windup = 0.12 if flags & 16 else 0.0
		a.shield_t = 0.2 if flags & 32 else 0.0
		a.rig.set_bubble(a.shield_t > 0.0)
		a.rig.set_ghost(0.6 if flags & 64 else 0.0)
		buffer.get_u8()
		a.tag_timer = g.tag_round_timer if flags & 4 else 0.0
		a.outside_time = buffer.get_u8() / 10.0
		var eliminated_time = buffer.get_u16()
		g.match_state.eliminated_at[id] = -1.0 if eliminated_time == 65535 else eliminated_time / 10.0
		a.body.visible = g.match_state.is_alive(id)
		a.shape.set_deferred("disabled", not g.match_state.is_alive(id))
		if old_alive and not g.match_state.is_alive(id):
			newly_out.append(a)
		if a.is_player and g.match_state.scores[id] < old_score:
			a.rig.hurt()
			Sfx.play("penalty")
		elif a.is_player and g.match_state.scores[id] > old_score:
			Sfx.play("score")
	buffer.seek(HEADER + count * PER_ACTOR + eliminated_count)
	for pickup: Dictionary in g.pickups.checkpoints:
		pickup["active"] = buffer.get_u8() == 1
		pickup["position"] = Vector3(buffer.get_16(), buffer.get_16(), buffer.get_16()) / 100.0
		pickup["node"].position = pickup["position"] + Vector3(0, 0.06, 0)
		pickup["node"].reset_physics_interpolation()
		pickup["node"].visible = pickup["active"]
	var lava: bool = g.rules.has("FLOOR IS LAVA")
	g.lava_level = 0.12 if lava and g.hazard_recovery <= 0.0 else -0.6
	g.props.set_lava_level(g.lava_level, lava)
	g.props.ice_plane.visible = g.rules.has("ICE FLOOR")
	g.props.potato.visible = g.rules.has("HOT POTATO") and g.potato_holder >= 0
	if old_pool != g.prize_pool:
		g.props.add_prize(g.prize_pool, float(count - g.match_state.alive_count()) / float(maxi(count - 1, 1)))
	for a in newly_out:
		g.on_remote_elimination(a)
	if old_rules != g.rules:
		var added = ""
		var removed = ""
		for rule in g.rules:
			if not old_rules.has(rule):
				added = rule
		for rule in old_rules:
			if not g.rules.has(rule):
				removed = rule
		g.hud.bell_rang(added, removed)
		Sfx.play("bell")
	if phase == g.MatchState.Phase.FINISHED and previous_phase != phase:
		g.finish_match()
