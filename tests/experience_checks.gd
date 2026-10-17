extends RefCounted

const Snapshot = preload("res://src/net/snapshot.gd")
const ProfileModel = preload("res://src/core/profile_model.gd")
var checks: Array[Dictionary] = []


func _check(name: String, passed: bool) -> void:
	checks.append({"name": name, "passed": passed})
	print("EXPERIENCE ", name, ": ", "PASS" if passed else "FAIL")


func _fresh(g: Node3D) -> void:
	g.start_mode("survival", false, g.arena_id)
	g.match_seed = 123456
	g._start_match(false)
	g.set_physics_process(false)
	for a in g.actors:
		a.protection = 0.0
		a.rule_cd = 0.0
	g.hazard_recovery = 0.0


func _checkpoint_at_player(g: Node3D) -> void:
	var pickup: Dictionary = g.pickups.checkpoints[0]
	pickup["position"] = g.player.body.global_position
	pickup["node"].position = pickup["position"]
	pickup["active"] = true
	pickup["life"] = 30.0
	pickup["delay"] = 0.0
	g._rebuild_nearby()
	g.pickups._update_checkpoints(0.0)


func run(g: Node3D) -> Dictionary:
	var saved: Dictionary = Profile.model.data.duplicate(true)
	_fresh(g)
	_check("Opening checkpoints are visible immediately", g.pickups.checkpoints.filter(func(p): return p["active"]).size() == 5)
	_checkpoint_at_player(g)
	_check("Full-health opening checkpoint pays 15 Bells without exceeding 15 points", g.player.opening_claimed and g.player.coins == 15 and g.match_state.scores[0] == 15 and g.player.checkpoints == 1)
	g.player.checkpoint_cd = 0.0
	_checkpoint_at_player(g)
	_check("Full-health opening claim cannot be repeated", g.player.coins == 15 and g.player.checkpoints == 1)
	g.match_state.scores[0] = 12
	_checkpoint_at_player(g)
	_check("Later checkpoint heals normally without a second opening bonus", g.match_state.scores[0] == 15 and g.player.coins == 15 and g.player.checkpoints == 2)
	_fresh(g)
	g.match_state.elapsed = 60.0
	_checkpoint_at_player(g)
	_check("Opening full-health exception expires after 60 seconds", not g.player.opening_claimed and g.player.coins == 0 and g.player.checkpoints == 0)

	_fresh(g)
	g.tag_break = 99.0
	g.tag_round = 99
	g.player.opening_claimed = true
	g.player.it_assignments = 99
	g._start_match(false)
	_check("Rematch resets TAG timers, histories and opening state", g.tag_break == 0.0 and g.tag_round == 1 and g.tag_round_timer == 32.0 and g.player.it_assignments <= 1 and not g.player.opening_claimed)
	for a in g.actors:
		a.protection = 0.0
		a.it_assignments = 0
		a.last_it_round = -1
	for i in 13:
		g.it_ids.clear()
		g._start_tag_round()
	var counts: Array = g.actors.map(func(a): return a.it_assignments)
	_check("All 50 players receive IT before any receives a third initial assignment", counts.min() == 1 and counts.max() == 2)
	g.it_ids.clear()
	var exposures: int = g.actors[4].it_assignments
	g._set_it(4, 3, false)
	_check("Transferred IT counts toward selection fairness", g.actors[4].it_assignments == exposures + 1)

	_fresh(g)
	g.it_ids.clear()
	g.match_state.elapsed = 10.0
	g._set_it(0, -1, false)
	g._hit(g.player, g.actors[1])
	_check("First TAG charges one point and rewards a successful tag", g.match_state.scores[1] == 14 and g.player.tags == 1 and g.is_it(1))
	g.match_state.elapsed = 14.0
	g.actors[1].rule_cd = 0.0
	g._set_it(2, 1, false)
	g._set_it(0, 2, false)
	var earned: int = g.player.coins
	g._hit(g.player, g.actors[1])
	_check("Repeat TAG still transfers IT without farming points or rewards", g.is_it(1) and not g.is_it(0) and g.match_state.scores[1] == 14 and g.player.tags == 1 and g.player.coins == earned)
	g.match_state.elapsed = 21.0
	g._set_it(2, 1, false)
	g._set_it(0, 2, false)
	g._hit(g.player, g.actors[1])
	_check("A later TAG can charge again after the protection interval", g.match_state.scores[1] == 13 and g.player.tags == 2)
	_check("No-tag-back window lasts 3.5 seconds", g.actors[1].no_tag_back == 3.5)

	var losing = ProfileModel.new().apply_match({"mode": "survival", "players": 50, "place": 50, "won": false, "coins": 40, "tags": 2, "survived": 60.0, "prize_pool": 4900}, "2026-10-15")
	_check("Losing keeps 40 collected Bells plus 10 participation and 10 tag Bells", losing["coins"] == 60 and losing["prize"] == 0)
	var winning = ProfileModel.new().apply_match({"mode": "survival", "players": 50, "place": 1, "won": true, "coins": 40, "tags": 2, "survived": 60.0, "prize_pool": 4900}, "2026-10-15")
	_check("Winner additionally receives the 4900 Bell pool", winning["coins"] == 5200 and winning["prize"] == 4900)
	var training = ProfileModel.new().apply_match({"mode": "practice", "players": 12, "place": 1, "won": true, "coins": 500, "survived": 60.0}, "2026-10-15")
	_check("Training remains capped at 30 Bells with no ranked bonus", training["coins"] == 30 and training["rp_delta"] == 0)
	_fresh(g)
	g.actors[1].coins = 500
	g.match_state.eliminate(1)
	g._eliminate_actor(g.actors[1])
	g._eliminate_actor(g.actors[1])
	_check("Elimination funds the pot once without taking personal earnings", g.prize_pool == 100 and g.actors[1].coins == 500)
	g.rules.assign(["TAG", "RED LIGHT"])
	g.match_state.scores[0] = 7
	g.match_state.scores[2] = 8
	g.bell_count = 3
	g._plan_next_rule()
	g.ring_bell()
	_check("Recess Bell removes a hazard and restores one point below eight", g.rules == ["TAG"] and g.match_state.scores[0] == 8 and g.match_state.scores[2] == 8)

	_fresh(g)
	g.rules.assign(["TAG", "RED LIGHT"])
	g.red_timer = 0.5
	g.hud._update_objective(g.player, true, false)
	_check("Amber instruction takes priority over the opening goal", g.hud._objective_label.text.contains("STOP SOON"))
	g.rules.assign(["TAG", "ICE FLOOR"])
	g._set_it(g.player.id, -1, false)
	g.player.tag_timer = 12.0
	g.hazard_recovery = 3.0
	g.hud._update_objective(g.player, true, false)
	_check("IT stays the objective while a bell modifier recovers", g.hud._objective_label.text == "PASS IT!  12.0s")
	g.hud.penalty("STILL IT AT ZERO!", 0)
	var expiry = g.hud._alert_items.filter(func(item): return item["title"] == "STILL IT AT ZERO!")
	var expiry_text = ""
	if not expiry.is_empty():
		for label in expiry[0]["node"].find_children("*", "Label", true, false):
			expiry_text += label.text
	_check("TAG expiry explains elimination without claiming a one-point loss", expiry_text.contains("Eliminated.") and not expiry_text.contains("-1 point"))

	_fresh(g)
	for id in range(1, 50):
		g.match_state.eliminate(id)
		g._eliminate_actor(g.actors[id])
	g.prize_pool = 98765
	g.player.coins = 123456
	g.player.tags = 17
	g.player.combo_max = 19
	g.player.opening_claimed = true
	var packet: PackedByteArray = Snapshot.pack(g)
	_check("Worst-case 50-player packet with 49 eliminations is exactly 1289 bytes", packet.size() == 1289)
	g.prize_pool = 0
	g.player.coins = 0
	g.player.tags = 0
	g.last_snapshot = -1
	Snapshot.apply(g, packet)
	_check("Snapshot restores real pool and recipient earnings before settlement", g.prize_pool == 98765 and g.player.coins == 123456 and g.player.tags == 17 and g.player.combo_max == 19 and g.player.opening_claimed)
	g.prize_pool = 77
	g.last_snapshot = -1
	g.match_state.scores[0] = 2
	Snapshot.apply(g, packet.slice(0, packet.size() - 1))
	_check("Truncated tail leaves all match state and sequence untouched", g.prize_pool == 77 and g.last_snapshot == -1 and g.match_state.scores[0] == 2)
	Snapshot.apply(g, Snapshot.for_player(packet, g, 1))
	_check("Another recipient's packet cannot change this player's state", g.prize_pool == 77 and g.last_snapshot == -1 and g.match_state.scores[0] == 2)

	var obsolete = packet.duplicate()
	obsolete[0] = 0
	Snapshot.apply(g, obsolete)
	_check("Incompatible wire versions cannot alter the match", g.prize_pool == 77 and g.last_snapshot == -1 and g.match_state.scores[0] == 2)

	_fresh(g)
	g.player.coins = 40
	g.player.last_penalty = "STILL IT AT ZERO!"
	g.match_state.eliminate(0)
	g._eliminate_actor(g.player)
	var matches: int = Profile.model.data["stats"]["matches"]
	var arena: String = g.arena_id
	var replay: Button = g.hud._eliminated.find_child("Replay", true, false)
	_check("Elimination shows cause and an immediate replay button", replay.visible and not replay.disabled and (g.hud._eliminated.find_child("Cause", true, false) as Label).text == "STILL IT AT ZERO!")
	replay.pressed.emit()
	_check("Replay settles once and starts the loaded arena immediately", Profile.model.data["stats"]["matches"] == matches + 1 and g.arena_id == arena and g.match_state.alive_count() == 50 and g.countdown == 3.0 and not g.results_shown)
	g.play_again()
	_check("Replay cannot settle a living match twice", Profile.model.data["stats"]["matches"] == matches + 1)
	g.set_physics_process(false)
	g.match_state.eliminate(0)
	g._eliminate_actor(g.player)
	g.leave_after_elimination()
	_check("Results replay is usable while reward animation is running", not g.menu.screens["results"]._again.disabled and g.menu.screens["results"]._sequence.is_valid())
	_check("Early results keep the remaining players alive without declaring winners", g.standings_rows().filter(func(row): return row["status"] == "WINNER").is_empty() and g.menu.screens["results"]._place_sub.text.contains("Match still in progress"))
	g.enter_menu("home")
	Profile.model.data = saved
	var failed = checks.filter(func(c): return not c["passed"])
	return {"checks": checks, "failed": failed, "passed": checks.size() - failed.size()}
