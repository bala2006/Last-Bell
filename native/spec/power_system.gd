extends RefCounted
## Active powers for players and bots: activation rules, timers, effects and bot heuristics.

const Powers = preload("res://src/data/powers.gd")
const Actor = preload("res://src/game/actor.gd")

var g: Node3D


func _init(game: Node3D) -> void:
	g = game


func equip(a: Actor, ids: Array[String], levels: Array[int]) -> void:
	a.powers = ids.duplicate()
	a.power_levels = levels.duplicate()
	while a.powers.size() < 2:
		a.powers.append("dash")
	while a.power_levels.size() < 2:
		a.power_levels.append(1)
	a.power_cd = [0.0, 0.0]


func ready_fraction(a: Actor, slot: int) -> float:
	var total := Powers.cooldown(a.powers[slot], a.power_levels[slot])
	return 1.0 - clampf(a.power_cd[slot] / total, 0.0, 1.0)


func blocked_reason(a: Actor, slot: int) -> String:
	if g.match_state.phase != g.MatchState.Phase.PLAYING or not g.match_state.is_alive(a.id):
		return "offline"
	if slot < 0 or slot >= a.powers.size():
		return "slot"
	if a.power_cd[slot] > 0.0:
		return "cooldown"
	if g.is_frozen():
		return "red light"
	var id: String = a.powers[slot]
	if id == "pogo" and not (a.body.is_on_floor() or a.coyote > 0.0):
		return "airborne"
	if id == "stomp" and a.protection > 0.0:
		return "protected"
	return ""


func use(a: Actor, slot: int, direction := Vector3.ZERO) -> bool:
	var reason := blocked_reason(a, slot)
	if reason != "":
		if a.is_player and reason in ["cooldown", "red light", "airborne", "protected"]:
			Sfx.play("denied")
			g.hud.power_denied(slot, reason)
		return false
	var id: String = a.powers[slot]
	var pos: Vector3 = a.body.global_position
	var near_camera: bool = g.camera.global_position.distance_to(pos) < 20.0
	match id:
		"dash":
			var dir := direction
			if dir.length_squared() < 0.01:
				dir = Vector3(a.move_vel.x, 0, a.move_vel.z)
			if dir.length_squared() < 0.5:
				dir = g.cam_forward() if a.is_player else a.forward()
			dir.y = 0.0
			dir = dir.normalized()
			a.knock = dir * Powers.DASH_SPEED * (0.8 if a.giant else 1.0)
			a.dash_t = Powers.DASH_TIME
			if a.body.is_on_floor():
				a.body.velocity.y = maxf(a.body.velocity.y, 3.0)
			a.rig.rotation.y = atan2(-dir.x, -dir.z)
			if near_camera:
				g.fx.poof(pos + Vector3(0, 0.6, 0), Color("#d6f6ff"), 10)
		"pogo":
			a.body.velocity.y = Powers.POGO_VELOCITY * (1.1 if a.giant else 1.0)
			a.coyote = 0.0
			a.jump_buffer = 0.0
			if near_camera:
				g.fx.ring_wave(pos + Vector3(0, 0.08, 0), Color("#3ddc84"), 1.6, 0.35)
		"shield":
			a.shield_t = Powers.SHIELD_TIME
			a.rig.set_bubble(true)
		"magnet":
			a.magnet_t = Powers.MAGNET_TIME
			if near_camera:
				g.fx.ring_wave(pos + Vector3(0, 0.6, 0), Color("#ffc93c"), Powers.MAGNET_RADIUS, 0.5)
		"stomp":
			for o: Actor in g.nearby(pos, Powers.STOMP_RADIUS):
				if o == a or not g.match_state.is_alive(o.id) or o.protection > 0.0 or o.shield_t > 0.0:
					continue
				var d: Vector3 = o.body.global_position - pos
				d.y = 0.0
				var distance := d.length()
				if distance > Powers.STOMP_RADIUS:
					continue
				var push: Vector3 = (d / maxf(distance, 0.1)) if distance > 0.1 else -o.forward()
				var force := Powers.STOMP_FORCE * (1.0 - distance / Powers.STOMP_RADIUS * 0.5) * (2.0 if a.giant else 1.0) * (0.5 if o.giant else 1.0)
				o.knock = (o.knock + push * force).limit_length(22.0)
				o.body.velocity.y = maxf(o.body.velocity.y, 6.5)
				o.stun = 0.35
				o.rig.hurt()
			if near_camera:
				g.fx.ring_wave(pos + Vector3(0, 0.08, 0), Color("#ff8a3d"), Powers.STOMP_RADIUS, 0.4)
				g.fx.poof(pos + Vector3(0, 0.3, 0), Color("#c9b48a"), 18)
				g.cam.add_shake(0.35)
		"sneak":
			a.sneak_t = Powers.SNEAK_TIME
			a.rig.set_ghost(0.6)
	a.power_cd[slot] = Powers.cooldown(id, a.power_levels[slot])
	a.powers_used += 1
	if near_camera:
		Sfx.play(id, 1.0, 0.0 if a.is_player else -8.0)
	if a.is_player:
		g.hud.power_used(slot)
		Settings.vibrate(25)
		g.add_combo(a, 1)
	return true


func tick(a: Actor, delta: float) -> void:
	for i in a.power_cd.size():
		a.power_cd[i] = maxf(0.0, a.power_cd[i] - delta)
	a.dash_t = maxf(0.0, a.dash_t - delta)
	a.magnet_t = maxf(0.0, a.magnet_t - delta)
	if a.shield_t > 0.0:
		a.shield_t = maxf(0.0, a.shield_t - delta)
		if a.shield_t <= 0.0:
			a.rig.set_bubble(false)
	if a.sneak_t > 0.0:
		a.sneak_t = maxf(0.0, a.sneak_t - delta)
		if a.sneak_t <= 0.0:
			a.rig.set_ghost(0.0)


func clear(a: Actor) -> void:
	a.dash_t = 0.0
	a.shield_t = 0.0
	a.magnet_t = 0.0
	a.sneak_t = 0.0
	a.rig.set_bubble(false)
	a.rig.set_ghost(0.0)


## Lightweight bot decisions, re-evaluated a few times per second.
func bot_think(a: Actor, delta: float) -> void:
	a.power_think -= delta
	if a.power_think > 0.0:
		return
	a.power_think = g.rng.randf_range(0.35, 0.8) * lerpf(1.4, 0.8, a.skill)
	if g.rng.randf() > lerpf(0.45, 0.9, a.skill):
		return
	var pos: Vector3 = a.body.global_position
	var it_actor: Actor = null if g.is_it(a.id) else g.nearest_it(a, 8.0)
	var it_distance: float = INF if it_actor == null else it_actor.body.global_position.distance_to(pos)
	for slot in 2:
		if a.power_cd[slot] > 0.0:
			continue
		var id: String = a.powers[slot]
		var away := Vector3.ZERO
		if it_actor != null:
			away = pos - it_actor.body.global_position
			away.y = 0.0
		var fire := false
		match id:
			"dash":
				if it_distance < 4.5:
					fire = true
				elif g.is_it(a.id):
					var prey: Actor = g.nearest_target(a)
					if prey != null:
						var gap: float = prey.body.global_position.distance_to(pos)
						if gap > 2.6 and gap < 7.0:
							away = prey.body.global_position - pos
							fire = true
			"pogo":
				fire = (g.lava_hot() and pos.y < 0.9) or (a.stuck > 0.4) or (it_distance < 3.0)
			"shield":
				fire = it_distance < 3.2 or (g.potato_holder >= 0 and g.potato_holder != a.id and g.actors[g.potato_holder].body.global_position.distance_to(pos) < 3.0)
			"magnet":
				fire = g.pickups.coins_near(pos, 9.0) >= 2
			"stomp":
				fire = it_distance < 2.8 or g.nearby_count(pos, 3.0) >= 3
			"sneak":
				fire = it_distance < 7.0
		if fire and use(a, slot, away):
			return
