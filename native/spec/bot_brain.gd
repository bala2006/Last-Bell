extends RefCounted
## Bot steering. Chooses goals (checkpoints, Bells, prey, escape, high ground) a few
## times per second, then follows voxel nav routes or direct lines across open ground.

const Actor = preload("res://src/game/actor.gd")
const Balance = preload("res://src/game/match_balance.gd")
const VoxelWorld = preload("res://src/world/voxel_world.gd")


static func wish(g: Node3D, a: Actor, delta: float) -> Vector3:
	var me := a.body.global_position
	var red_soon: bool = g.rules.has("RED LIGHT") and (g.red_light or g.red_timer <= 1.0)
	if red_soon and a.red_reaction <= 0.0:
		return Vector3.ZERO
	a.think_timer -= delta
	if a.think_timer <= 0.0:
		a.think_timer = g.rng.randf_range(0.3, 0.55) * lerpf(1.3, 0.85, a.skill)
		a.ai_target = _choose_goal(g, a, me)
	var goal := a.ai_target
	var offset := goal - me
	var hunting: bool = g.is_it(a.id) or g.potato_holder == a.id
	if offset.length() < 3.1 and hunting:
		a.rig.rotation.y = atan2(-offset.x, -offset.z)
		if g.potato_holder == a.id:
			g.try_pass_potato(a)
		if g.is_it(a.id):
			g.attack(a)
	a.repath -= delta
	if me.distance_to(a.previous_position) < 0.012 and a.move_vel.length() > 0.5:
		a.stuck += delta
	else:
		a.stuck = 0.0
	a.previous_position = me
	var lava_hot: bool = g.lava_hot()
	# Direct travel across flat open ground avoids unnecessary graph searches.
	a.direct_timer -= delta
	if a.direct_timer <= 0.0 or goal.distance_squared_to(a.direct_goal) > 4.0 or a.body.is_on_wall():
		a.direct_timer = 0.2 + float(a.id % 5) * 0.025
		a.direct_goal = goal
		a.direct_clear = false
		if absf(offset.y) < 0.35 and offset.length_squared() < 576.0 and not lava_hot:
			a.direct_clear = g.clear_line(me + Vector3(0, 0.8, 0), goal + Vector3(0, 0.8, 0))
	if a.direct_clear and absf(offset.y) < 0.35 and not lava_hot:
		offset.y = 0.0
		return offset.normalized() if offset.length_squared() > 0.1225 else Vector3.ZERO
	if (a.repath <= 0.0 or a.stuck > 0.8) and g.path_budget > 0:
		g.path_budget -= 1
		a.path = g.navigation.route(me, goal, a.giant)
		a.path_index = 0
		a.repath = g.rng.randf_range(1.5, 2.3)
		a.stuck = 0.0
	while a.path_index < a.path.size():
		var waypoint := a.path[a.path_index]
		if Vector2(waypoint.x - me.x, waypoint.z - me.z).length() > 0.5 or absf(waypoint.y - me.y) > 0.6:
			break
		a.path_index += 1
	if a.path_index >= a.path.size():
		return Vector3.ZERO
	var next := a.path[a.path_index]
	var steer := next - me
	var gap := false
	if a.body.is_on_floor() and steer.length() > 1.3:
		var ahead := me + Vector3(steer.x, 0, steer.z).normalized() * 0.8
		gap = g.world.get_block(floori(ahead.x), floori(me.y) - 1, floori(ahead.z)) == VoxelWorld.AIR
	if a.body.is_on_floor() and (next.y > me.y + 0.35 or gap or a.body.is_on_wall()):
		a.jump_buffer = 0.12
	steer.y = 0.0
	# Local separation keeps bots from stacking on the same line into a pickup.
	var separation := Vector3.ZERO
	for other: Actor in g.nearby(me, 1.2):
		if other == a:
			continue
		var away := me - other.body.global_position
		away.y = 0.0
		if away.length() > 0.05 and away.length() < 1.1:
			separation += away.normalized() * 0.35
	return (steer.normalized() + separation).limit_length(1.0) if steer.length() > 0.1 else Vector3.ZERO


static func _choose_goal(g: Node3D, a: Actor, me: Vector3) -> Vector3:
	var ring: float = g.ring_radius
	var target := Vector3(Balance.CENTER.x, 4.0, Balance.CENTER.y)
	var best_cost := INF
	var checkpoints: Array = g.pickups.checkpoints
	for i in checkpoints.size():
		if not checkpoints[i]["active"]:
			continue
		var spot: Vector3 = checkpoints[i]["position"]
		var cost := me.distance_to(spot) + float(posmod(i + a.id, 7)) * 2.0
		if cost < best_cost:
			best_cost = cost
			target = spot
	# Bells are worth a detour when close; greedier bots weigh them more.
	for coin: Dictionary in g.pickups.coins:
		if not coin["active"]:
			continue
		var p: Vector3 = coin["position"]
		var d := me.distance_to(p)
		if d > 14.0:
			continue
		var cost := d + lerpf(9.0, 3.0, a.skill) - (4.0 if coin["value"] > 1 else 0.0)
		if cost < best_cost:
			best_cost = cost
			target = p - Vector3(0, 0.75, 0)
	if g.rules.has("FLOOR IS LAVA") and me.y < 0.9:
		return g.navigation.nearest_safe(me, a.giant)
	if Vector2(me.x, me.z).distance_to(Balance.CENTER) > ring - 2.0:
		var inward := (Vector2(me.x, me.z) - Balance.CENTER).normalized() * maxf(0.0, ring - 5.0) + Balance.CENTER
		return Vector3(inward.x, me.y, inward.y)
	if g.potato_holder == a.id or g.is_it(a.id):
		var prey: Actor = g.nearest_target(a)
		if prey != null:
			return prey.body.global_position
		return target
	var threat: Actor = g.nearest_it(a, 6.0)
	if threat != null:
		var threat_distance := threat.body.global_position.distance_to(me)
		if threat_distance < 4.0 + a.skill * 1.5:
			var away := (me - threat.body.global_position).normalized()
			if threat_distance < 2.5:
				a.rig.rotation.y = atan2(away.x, away.z)
				g.attack(a)
			return me + away * 7.0
	if best_cost == INF and not g.match_state.sudden_death:
		var clock: float = g.round_clock
		target += Vector3(cos(a.id * 2.4 + clock * 0.15), 0, sin(a.id * 2.4 + clock * 0.15)) * minf(12.0, ring * 0.5)
	if Vector2(target.x, target.z).distance_to(Balance.CENTER) > ring - 1.0:
		target = Vector3(Balance.CENTER.x, 4.0, Balance.CENTER.y)
	return target
