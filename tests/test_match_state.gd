@tool
extends "res://addons/godot_ai/testing/test_suite.gd"

const Match = preload("res://src/game/match_state.gd")
const Balance = preload("res://src/game/match_balance.gd")
const Code = preload("res://src/net/room_code.gd")
const VW = preload("res://src/world/voxel_world.gd")
const Navigation = preload("res://src/world/schoolyard_navigation.gd")


func suite_name() -> String:
	return "last_bell_survival"


func test_50_players_start_with_15_points() -> void:
	var state = Match.new()
	state.start(50)
	assert_eq(state.scores.size(), 50)
	assert_eq(state.alive_count(), 50)
	assert_eq(state.remaining(), 600.0)
	for points in state.scores:
		assert_eq(points, 15)
	state.start(120)
	assert_eq(state.scores.size(), 50)


func test_each_mistake_costs_one_point() -> void:
	var state = Match.new()
	state.start(50)
	assert_false(state.penalize(0))
	assert_eq(state.scores[0], 14)
	assert_eq(state.mistakes[0], 1)
	for i in 13:
		state.penalize(0)
	assert_true(state.is_alive(0))
	assert_eq(state.scores[0], 1)
	assert_true(state.penalize(0))
	assert_false(state.is_alive(0))
	assert_eq(state.scores[0], 0)
	assert_eq(state.alive_count(), 49)


func test_checkpoint_adds_three_and_extends_survival() -> void:
	var state = Match.new()
	state.start(3)
	assert_false(state.collect_checkpoint(0)) # already at the 15-point cap
	for i in 4:
		state.penalize(0)
	assert_true(state.collect_checkpoint(0))
	assert_eq(state.scores[0], 14)
	assert_true(state.collect_checkpoint(0))
	assert_eq(state.scores[0], 15) # capped, never above 15
	assert_eq(state.checkpoints[0], 2)
	for i in 14:
		state.penalize(0)
	assert_true(state.is_alive(0))
	state.penalize(0)
	assert_false(state.is_alive(0))


func test_eliminated_players_cannot_recover_or_lose_more() -> void:
	var state = Match.new()
	state.start(3)
	for i in 15:
		state.penalize(0)
	assert_false(state.collect_checkpoint(0))
	state.penalize(0)
	state.eliminate(0)
	assert_eq(state.mistakes[0], 15)
	assert_eq(state.elimination_order, [0])


func test_ten_minutes_enters_sudden_death_without_score_winner() -> void:
	var state = Match.new()
	state.start(50)
	state.collect_checkpoint(0)
	state.tick(600.0)
	assert_true(state.sudden_death)
	assert_eq(state.phase, Match.Phase.PLAYING)
	assert_eq(state.winners(), [])
	assert_false(state.collect_checkpoint(0))
	state.tick(30.0)
	assert_eq(state.elapsed, 630.0)
	assert_eq(state.remaining(), 0.0)


func test_one_survivor_finishes_and_freezes_every_score() -> void:
	var state = Match.new()
	state.start(3)
	state.eliminate(1)
	state.eliminate(2)
	assert_eq(state.phase, Match.Phase.FINISHED)
	assert_eq(state.winners(), [0])
	state.penalize(0)
	state.eliminate(0)
	assert_false(state.collect_checkpoint(0))
	state.tick(300.0)
	assert_eq(state.alive_count(), 1)
	assert_eq(state.scores[0], 15)
	assert_eq(state.elapsed, 0.0)


func test_standings_rank_survival_above_score() -> void:
	var state = Match.new()
	state.start(4)
	for i in 4:
		state.collect_checkpoint(0)
	state.tick(30.0)
	state.eliminate(0)
	state.tick(60.0)
	state.eliminate(2)
	state.tick(60.0)
	state.eliminate(1)
	assert_eq(state.standings(), [3, 1, 2, 0])
	assert_eq(state.rank(0), 4)
	assert_eq(state.eliminated_at[2], 90.0)


func test_offline_pause_stops_scoring_and_clocks() -> void:
	var state = Match.new()
	state.start(50)
	state.pause()
	state.tick(60.0)
	state.penalize(0)
	assert_false(state.collect_checkpoint(0))
	assert_eq(state.elapsed, 0.0)
	assert_eq(state.scores[0], 15)
	state.resume()
	state.tick(1.0)
	assert_eq(state.elapsed, 1.0)


func test_rematch_resets_eliminations_and_sudden_death() -> void:
	var state = Match.new()
	state.start(50)
	state.collect_checkpoint(0)
	state.eliminate(1)
	state.tick(610.0)
	state.start(50)
	assert_eq(state.alive_count(), 50)
	assert_eq(state.elimination_order, [])
	assert_false(state.sudden_death)
	assert_eq(state.scores[0], 15)
	assert_eq(state.checkpoints[0], 0)
	assert_eq(state.eliminated_at[1], -1.0)


func test_invalid_actor_cannot_change_the_match() -> void:
	var state = Match.new()
	state.start(3)
	assert_false(state.collect_checkpoint(-1))
	assert_false(state.penalize(100))
	state.eliminate(-10)
	state.tick(-20.0)
	assert_eq(state.alive_count(), 3)
	assert_eq(state.elapsed, 0.0)


func test_ring_closes_and_checkpoint_supply_scales_down() -> void:
	assert_eq(Balance.checkpoint_count(50), 5)
	assert_eq(Balance.checkpoint_count(20), 2)
	assert_eq(Balance.radius(0.0), 112.0)
	assert_true(Balance.radius(420.0) < Balance.radius(120.0))
	assert_true(Balance.radius(720.0) < Balance.radius(600.0))
	assert_true(Balance.checkpoint_delay(500.0) > Balance.checkpoint_delay(100.0))
	assert_true(Balance.bell_interval(500.0) < Balance.bell_interval(100.0))


func test_room_code_round_trips_and_checks_typoes() -> void:
	for address in ["127.0.0.1", "192.168.1.20", "10.2.3.254", "255.255.255.255"]:
		var code = Code.encode(address, 26731, 0xDEADBEEF)
		var decoded = Code.decode(code.to_lower())
		assert_eq(decoded["address"], address)
		assert_eq(decoded["port"], 26731)
		assert_eq(decoded["nonce"], 0xDEADBEEF)
		var typo = code.left(code.length() - 1) + ("A" if code[-1] != "A" else "B")
		assert_true(Code.decode(typo).has("error"))
	assert_eq(Code.encode("999.1.1.1", 26731, 2), "")
	assert_eq(Code.encode("127.0.0.1", 0, 2), "")
	assert_true(Code.decode("HELLO").has("error"))


func test_navigation_avoids_walls_and_lava_ground() -> void:
	var world = VW.new()
	track(world)
	world.fill(Vector3i(-4, -1, -4), Vector3i(4, -1, 4), VW.STONE)
	world.fill(Vector3i(0, 0, -2), Vector3i(0, 4, 2), VW.BRICK)
	world.fill(Vector3i(-3, 0, 3), Vector3i(3, 0, 3), VW.STONE)
	var nav = Navigation.new()
	nav.build(world)
	var route = nav.route(Vector3(-2.5, 0, 0.5), Vector3(2.5, 0, 0.5))
	assert_true(route.size() > 2)
	for point in route:
		assert_false(floori(point.x) == 0 and point.y < 5.0 and absf(point.z) < 2.5)
	nav.set_lava(true)
	var safe_route = nav.route(Vector3(-2.5, 1, 3.5), Vector3(2.5, 1, 3.5))
	assert_true(safe_route.size() > 1)
	for point in safe_route:
		assert_true(point.y >= 0.9)
