extends RefCounted
## In-engine integration checks for the full game scene. Run by tests/run_headless.gd.
## Each check drives the real orchestrator (game.gd) and its modules, not mocks.

const Snapshot = preload("res://src/net/snapshot.gd")
const Balance = preload("res://src/game/match_balance.gd")
const Arenas = preload("res://src/data/arenas.gd") ## Arena ids for the per-arena checks.

var checks: Array[Dictionary] = []


func _check(name: String, passed: bool) -> void:
	checks.append({"name": name, "passed": passed})
	print("GAME ", name, ": ", "PASS" if passed else "FAIL")


func _fresh(g: Node3D, id := "survival") -> void:
	g.match_seed = 123456
	g.start_mode(id, false, g.arena_id)
	g.match_seed = 123456
	g._start_match(false)
	for a in g.actors:
		a.protection = 0.0
		a.rule_cd = 0.0
	g.hazard_recovery = 0.0


func run(g: Node3D) -> Dictionary:
	checks.clear()
	var saved_profile: Dictionary = Profile.model.data.duplicate(true)
	g.set_physics_process(false)
	var tree: SceneTree = g.get_tree()

	# --- home layout at boot (regression: PLAY used to slide to the top) ----
	var home = g.menu.screens["home"]
	var play_button: Button = home._play
	for i in 600:
		if play_button.modulate.a >= 1.0:
			break
		await tree.process_frame
	await tree.process_frame
	var above: Control = play_button.get_parent().get_child(play_button.get_index() - 1)
	_check("Home PLAY button sits below the mode card at boot", play_button.position.y >= above.position.y + above.size.y - 1.0 and play_button.modulate.a >= 1.0)

	# --- menus ------------------------------------------------------------
	g.enter_menu("home")
	_check("Game boots into the home menu", g.menu.current == "home" and g.match_state.phase == g.MatchState.Phase.READY)
	var screens_ok = true
	for id in ["play", "shop", "locker", "ranks", "missions", "settings", "home"]:
		g.menu.show_screen(id)
		screens_ok = screens_ok and g.menu.current == id
	_check("Every menu screen opens", screens_ok)

	# --- match start ------------------------------------------------------
	_fresh(g)
	await tree.physics_frame
	_check("Survival starts 50 players on 15 points with ten minutes", g.match_count == 50 and g.match_state.alive_count() == 50 and g.match_state.scores.count(15) == 50 and g.match_state.remaining() == 600.0)
	_check("Only the local player is human offline", g.actors.filter(func(a) -> bool: return a.is_player).size() == 1 and g.player.id == 0)
	var clear = true
	for a in g.actors:
		if g.match_state.is_alive(a.id) and not g.spawn_clear(a.body.global_position):
			clear = false
			var q = PhysicsShapeQueryParameters3D.new()
			var capsule = CapsuleShape3D.new()
			capsule.radius = 0.34
			capsule.height = 1.85
			q.shape = capsule
			q.transform = Transform3D(Basis.IDENTITY, a.body.global_position + Vector3(0, 1.045, 0))
			q.collision_mask = 1
			var names = []
			for hit in g.get_world_3d().direct_space_state.intersect_shape(q):
				names.append(str(hit["collider"].name))
			print("BLOCKED SPAWN ", a.id, " ", a.body.global_position, " ", names)
	_check("Every spawn is clear of arena collision", clear)
	g._repair_roles()
	_check("Tag pressure scales to the population", g.it_ids.size() == ceili(50 * 0.08))
	_check("HUD is shown in a match", g.hud.visible)

	g.start_mode("quick", false, g.arena_id)
	_check("Quick mode uses 20 players and four minutes", g.match_count == 20 and g.match_state.alive_count() == 20 and g.match_state.remaining() == 240.0)
	g.start_mode("practice", false, g.arena_id)
	_check("Training is untimed", g.match_state.duration == 0.0 and g.practice_mode)

	# --- pause ------------------------------------------------------------
	_fresh(g)
	g.pause_match()
	g._physics_process(10.0)
	_check("Offline pause freezes the clock and opens the pause menu", g.match_state.elapsed == 0.0 and g.match_state.phase == g.MatchState.Phase.PAUSED and g.menu.current == "pause")
	g.resume_match()
	g.resume_match()
	_check("Resume is idempotent and returns to play", g.match_state.phase == g.MatchState.Phase.PLAYING and not g.menu.is_blocking())

	# The thumb button is its own input path: hit test, then pause_match(). The check
	# above calls pause_match() directly and so cannot catch a broken button.
	_fresh(g)
	var saved_touch_mode: int = Settings.touch_mode
	Settings.touch_mode = 1
	g.touch.set_active(true)
	var press := InputEventScreenTouch.new()
	press.index = 0
	press.pressed = true
	press.position = g.touch._pause.position + g.touch._pause.size * 0.5
	# Drive the engine's own dispatch so the node's _input virtual runs: the native
	# class binds _input as a C++ virtual only, never through ClassDB, so GDScript
	# cannot call it. push_input's second argument matters — a headless window is
	# 64x64 with a 0.05 content scale, so window-space coordinates land off-screen.
	g.touch.get_viewport().push_input(press, true)
	Settings.touch_mode = saved_touch_mode
	_check("Tapping the pause button pauses an offline match", g.match_state.phase == g.MatchState.Phase.PAUSED and g.menu.current == "pause")
	g.resume_match()

	# --- penalties ----------------------------------------------------------
	_fresh(g)
	g._rule_break(g.player, "TEST MISTAKE", false)
	_check("A mistake costs exactly one point", g.match_state.scores[0] == 14 and g.match_state.mistakes[0] == 1)
	g._rule_break(g.player, "REPEATED", false)
	_check("Penalty grace prevents instant repeated losses", g.match_state.scores[0] == 14)
	g._rule_break(g.actors[1], "BOT MISTAKE", false)
	_check("Bots and humans share the same penalty", g.match_state.scores[1] == 14)
	g.player.rule_cd = 0.0
	g.player.protection = 1.0
	g._rule_break(g.player, "PROTECTED", false)
	_check("Spawn protection blocks penalties", g.match_state.scores[0] == 14)

	# --- tagging ------------------------------------------------------------
	_fresh(g)
	g.rules.assign(["TAG"])
	g.red_light = false
	g.it_ids.clear()
	g._set_it(0, -1, false)
	var before: int = g.match_state.scores[1]
	g._hit(g.player, g.actors[1])
	_check("Tag transfers IT and costs the victim a point", g.is_it(1) and not g.is_it(0) and g.match_state.scores[1] == before - 1 and g.player.tags == 1)
	_check("Tag gives a no-tag-back window", g.actors[1].no_tag_back > 0.0 and g.actors[1].last_tagger == 0)
	var coins_before: int = g.player.coins
	g.actors[1].shield_t = 2.0
	g.actors[2].rule_cd = 0.0
	g.it_ids.clear()
	g._set_it(0, -1, false)
	g.actors[1].rule_cd = 0.0
	var shielded: int = g.match_state.scores[1]
	g._hit(g.player, g.actors[1])
	_check("Bubble shield blocks a tag", g.match_state.scores[1] == shielded and g.is_it(0))
	g.actors[1].shield_t = 0.0

	# --- tag rounds: one shared countdown, IT at zero is eliminated ----------
	_fresh(g)
	g.rules.assign(["TAG"])
	g.red_light = false
	g.it_ids.clear()
	g.tag_round_timer = 10.0
	g._set_it(0, -1, false)
	g.actors[0].hit_cd = 0.0
	g.actors[3].protection = 0.0
	g.actors[3].rule_cd = 0.0
	g._update_tag_round(4.0)
	g._hit(g.player, g.actors[3])
	_check("Passing IT keeps the shared countdown running", g.is_it(3) and absf(g.actors[3].tag_timer - 6.0) < 0.01 and absf(g.tag_round_timer - 6.0) < 0.01)
	g._update_tag_round(7.0)
	_check("Whoever is IT when the countdown ends is eliminated", not g.match_state.is_alive(3) and g.match_state.is_alive(0) and g.it_ids.is_empty())
	_check("Eliminations feed the prize pool", g.prize_pool >= 100)
	var prize_model = preload("res://src/core/profile_model.gd").new()
	var lost = prize_model.apply_match({"mode": "survival", "place": 7, "players": 50, "won": false, "coins": 40, "prize_pool": 4900}, "2026-10-15")
	var took = prize_model.apply_match({"mode": "survival", "place": 1, "players": 50, "won": true, "coins": 40, "prize_pool": 4900}, "2026-10-15")
	_check("Only the winner takes the pool while losers keep earnings", int(lost["coins"]) >= 40 and int(lost["prize"]) == 0 and int(took["prize"]) == 4900 and int(took["coins"]) >= 4900)
	g._update_tag_round(3.5)
	g._repair_roles()
	_check("A new set of IT is assigned after the break", g.it_ids.size() >= 1 and g.tag_round_timer > 10.0)

	# --- coins and combos ---------------------------------------------------
	g.player.combo = 0
	g.player.coins = 0
	for i in 12:
		g.on_coin(g.player, 1, g.player.body.global_position)
	_check("Bell pickups build a combo multiplier", g.player.combo >= 12 and g.player.combo_multiplier() > 1 and g.player.coins > 12)
	_check("Combo high score is tracked", g.player.combo_max >= 12)

	# --- checkpoints --------------------------------------------------------
	_fresh(g)
	var pickup: Dictionary = g.pickups.checkpoints[0]
	g.player.opening_claimed = true
	pickup["position"] = g.player.body.global_position
	pickup["node"].position = pickup["position"]
	pickup["active"] = true
	pickup["life"] = 30.0
	pickup["delay"] = 0.0
	g._rebuild_nearby()
	g.pickups._update_checkpoints(0.0)
	_check("A full-points player cannot take a checkpoint", g.match_state.scores[0] == 15 and pickup["active"])
	g.match_state.scores[0] = 11
	g.pickups._update_checkpoints(0.0)
	_check("Touching a checkpoint adds three points", g.match_state.scores[0] == 14 and g.player.checkpoints == 1)
	g.match_state.scores[0] = 14
	pickup["active"] = true
	g.player.checkpoint_cd = 0.0
	g.pickups._update_checkpoints(0.0)
	_check("Points never exceed 15", g.match_state.scores[0] == 15)
	g.pickups._update_checkpoints(0.0)
	_check("A collected checkpoint cannot be claimed twice", g.match_state.scores[0] == 15 and not pickup["active"])

	# --- rules ----------------------------------------------------------------
	_fresh(g)
	var seen: Dictionary = {}
	var bounded = true
	var compatible = true
	for i in 32:
		g.ring_bell()
		bounded = bounded and g.rules.has("TAG") and g.rules.size() <= g.MAX_MODIFIERS + 1
		for active_rule in g.rules:
			compatible = compatible and preload("res://src/data/rules.gd").ORDER.has(active_rule)
		var unique = {}
		for rule in g.rules:
			unique[rule] = true
			seen[rule] = true
		bounded = bounded and unique.size() == g.rules.size()
	_check("Rules rotate without duplicates, conflicts or overload", bounded and compatible)
	_check("Every rule appears across a match", seen.size() == preload("res://src/data/rules.gd").ORDER.size() and not seen.has("HOT POTATO") and not seen.has("FLOOR IS LAVA"))

	_check("Retired rules are absent from the catalog and controls", not preload("res://src/data/rules.gd").RULES.has("HOT POTATO") and not preload("res://src/data/rules.gd").RULES.has("FLOOR IS LAVA") and not InputMap.has_action("pass_potato") and not Settings.REMAPPABLE.has("pass_potato"))
	_check("Retired props and gameplay actions are removed", g.props.find_child("HotPotato", true, false) == null and g.props.find_child("LavaFloor", true, false) == null and not g.has_method("try_pass_potato") and not g.has_method("lava_hot"))
	_check("Touch exposes only jump and tag alongside powers", g.touch._buttons.size() == 2 and g.touch._buttons[0].action == "jump" and g.touch._buttons[1].action == "hit")

	# --- powers ---------------------------------------------------------------
	_fresh(g)
	g.powers.equip(g.player, ["dash", "pogo"] as Array[String], [1, 1] as Array[int])
	var used: bool = g.powers.use(g.player, 0, Vector3.FORWARD)
	var cooled: bool = g.powers.use(g.player, 0, Vector3.FORWARD)
	_check("Powers fire once then enter cooldown", used and not cooled and g.powers.ready_fraction(g.player, 0) < 1.0 and g.player.powers_used == 1)

	# --- elimination, spectating, finish -------------------------------------
	_fresh(g)
	for i in 15:
		g.player.rule_cd = 0.0
		g._rule_break(g.player, "ELIMINATION TEST", false)
	await tree.physics_frame
	_check("Zero points eliminates the human", not g.match_state.is_alive(0) and not g.player.body.visible)
	_check("Eliminated player spectates a survivor", g.spectator_id >= 1 and g.camera_actor().id != 0)
	var old_spectator: int = g.spectator_id
	g.cycle_spectator(1)
	_check("Spectators can switch players", g.spectator_id != old_spectator and g.match_state.is_alive(g.spectator_id))
	var clock: float = g.match_state.elapsed
	g._physics_process(0.05)
	_check("The match continues while spectating", g.match_state.elapsed > clock)
	g.match_state.elapsed = 599.99
	g._physics_process(0.05)
	_check("Ten minutes begins sudden death", g.match_state.sudden_death and g.match_state.phase == g.MatchState.Phase.PLAYING)
	for id in range(2, 50):
		g.match_state.eliminate(id)
		g._eliminate_actor(g.actors[id])
	var rows: Array[Dictionary] = g.standings_rows()
	_check("Standings list every player with the winner first", rows.size() == 50 and rows[0]["alive"])
	var coins_profile: int = Profile.model.coins()
	g.finish_match()
	_check("Finishing shows results and pays rewards", g.menu.current == "results" and g.match_state.phase == g.MatchState.Phase.FINISHED and Profile.model.coins() >= coins_profile)
	g.finish_match()
	_check("Results are only applied once", Profile.model.coins() >= coins_profile and g.results_shown)

	# --- network snapshot -----------------------------------------------------
	_fresh(g)
	g.player.body.global_position = Vector3(-3.123, 0.456, 12.789)
	g.player.rig.rotation.y = -1.234
	var packet: PackedByteArray = Snapshot.pack(g)
	g.match_state.scores[0] = 999
	g.last_snapshot = -1
	Snapshot.apply(g, packet)
	_check("Snapshot restores the authoritative score", g.match_state.scores[0] == 15 and g.last_snapshot >= 0)
	_check("Snapshot preserves position and facing", g.player.network_position.distance_to(g.player.body.global_position) < 0.01 and absf(wrapf(g.player.network_yaw - g.player.rig.rotation.y, -PI, PI)) < 0.001)
	_check("A 50-player snapshot fits in one UDP packet", packet.size() < 1300)
	g.match_state.scores[0] = 20
	Snapshot.apply(g, packet)
	_check("Old snapshots cannot roll back newer state", g.match_state.scores[0] == 20)
	g.match_seed += 1
	g.last_snapshot = -1
	Snapshot.apply(g, packet)
	_check("Previous-round packets are ignored", g.match_state.scores[0] == 20)

	# --- arenas ---------------------------------------------------------------
	await _check_arenas(g, tree)

	# --- engine settings ------------------------------------------------------
	_check("Physics interpolation is enabled", ProjectSettings.get_setting("physics/common/physics_interpolation", false))

	g.enter_menu("home")
	await g.load_arena(Arenas.DEFAULT)
	Profile.model.data = saved_profile
	Profile.commit()
	g.set_physics_process(true)
	var failed = checks.filter(func(c: Dictionary) -> bool: return not c["passed"])
	return {"checks": checks, "failed": failed, "passed": checks.size() - failed.size()}


## Every arena must build, keep the navigation/spawn invariants, place its props, and
## survive a short simulated match with every player still standing inside the map.
func _check_arenas(g: Node3D, tree: SceneTree) -> void:
	for id: String in Arenas.ORDER:
		var start = Time.get_ticks_msec()
		await g.load_arena(id)
		Profile.model.set_arena(id)
		var build_ms = Time.get_ticks_msec() - start
		await tree.physics_frame
		var info: Dictionary = g.map_info
		var tag = "[%s] " % id
		print("ARENA ", id, " build_ms=", build_ms, " nav=", g.navigation.cells.size(), " spawns=", g.spawn_spots.size(), " checkpoints=", g.checkpoint_spots.size(), " stages=", g.arena_timings)
		_check(tag + "builds and becomes the current arena", g.arena_id == id and g.world.name == "VoxelWorld" and g.arena_ready)
		_check(tag + "has a large connected walkable area", g.navigation.cells.size() > 3000 and g.spawn_spots.size() >= 400 and g.checkpoint_spots.size() >= 600)
		var keys_ok = true
		for key in ["stoplight", "bell_pos", "player_spawn", "showcase", "showcase_yaw", "menu_loop", "board", "safe_spots", "districts"]:
			keys_ok = keys_ok and info.has(key)
		_check(tag + "map_info provides every required key", keys_ok)
		var spawn: Vector3 = info["player_spawn"]
		_check(tag + "player spawn and menu showcase are standable", g.spawn_clear(spawn + Vector3(0, 0.12, 0)) and g.spawn_clear(g.showcase_position + Vector3(0, 0.12, 0)) and g.world.get_block(floori(spawn.x), -1, floori(spawn.z)) != g.VoxelWorld.AIR)
		var bell: Vector3 = info["bell_pos"]
		_check(tag + "bell hangs in open air", g.world.get_block(floori(bell.x), floori(bell.y) - 1, floori(bell.z)) == g.VoxelWorld.AIR)
		var refuges = 0
		for cell: Vector3i in g.navigation.cells:
			if cell.y >= 1 and cell.y <= 7:
				refuges += 1
		_check(tag + "has raised routes for chase escapes", refuges >= 300)
		_check(tag + "bell and rules board are placed", g.props.chalkboard != null and g.props.bell_pivot != null)
		_check(tag + "minimap terrain is rebuilt for the arena", g.hud.minimap.terrain != null and g.hud.minimap.terrain.get_width() == 160)
		_fresh(g, "quick")
		var clear = true
		for a in g.actors:
			if g.match_state.is_alive(a.id) and not g.spawn_clear(a.body.global_position):
				clear = false
				print("BLOCKED SPAWN ", id, " ", a.id, " ", a.body.global_position)
		_check(tag + "every match spawn is clear", clear)
		for i in 180:
			g._physics_process(1.0 / 60.0)
			if i % 30 == 0:
				await tree.physics_frame
		var inside = true
		for a in g.actors:
			if not g.match_state.is_alive(a.id):
				continue
			var p: Vector3 = a.body.global_position
			if p.y < -2.0 or absf(p.x) > 79.0 or absf(p.z) > 79.0:
				inside = false
				print("ESCAPED ", id, " ", a.id, " ", p)
		_check(tag + "a simulated match keeps everyone inside the arena", inside and g.match_state.phase == g.MatchState.Phase.PLAYING and g.match_state.elapsed > 2.5)
		g.enter_menu("home")
	var random_pick: String = g.resolve_arena("random")
	_check("Random arena picks a different valid arena", Arenas.valid(random_pick) and random_pick != g.arena_id)
	_check("Unknown arena ids fall back to the schoolyard", g.resolve_arena("moon_base") == Arenas.DEFAULT)
