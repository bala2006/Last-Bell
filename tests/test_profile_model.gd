@tool
extends "res://addons/godot_ai/testing/test_suite.gd"
## Progression rules: economy, cosmetics, Bell Boxes, powers, missions, login calendar and rewards.

const ProfileModel = preload("res://src/core/profile_model.gd")
const Catalog = preload("res://src/data/catalog.gd")
const Missions = preload("res://src/data/missions.gd")
const Powers = preload("res://src/data/powers.gd")


func suite_name() -> String:
	return "last_bell_progression"


func _rng(seed_value := 7) -> RandomNumberGenerator:
	var rng = RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


func test_new_profile_starts_with_defaults() -> void:
	var m = ProfileModel.new()
	assert_eq(m.coins(), ProfileModel.START_COINS)
	assert_eq(m.level(), 1)
	assert_eq(m.rp(), 0)
	assert_eq(m.loadout(), ["dash", "pogo"] as Array[String])
	for slot: String in Catalog.DEFAULT_EQUIPPED:
		assert_true(m.owns(Catalog.DEFAULT_EQUIPPED[slot]))


func test_buying_spends_bells_and_refuses_duplicates() -> void:
	var m = ProfileModel.new()
	var id: String = Catalog.shop_items()[0]
	var price = int(Catalog.ITEMS[id]["price"])
	m.data["coins"] = price + 10
	assert_eq(m.buy("nope"), "unknown")
	assert_eq(m.buy(id), "")
	assert_eq(m.coins(), 10)
	assert_true(m.owns(id))
	assert_eq(m.buy(id), "owned")
	m.data["coins"] = 0
	var other: String = Catalog.shop_items()[1]
	assert_eq(m.buy(other), "coins")
	assert_false(m.owns(other))
	assert_eq(m.coins(), 0)


func test_equip_requires_ownership() -> void:
	var m = ProfileModel.new()
	var id: String = Catalog.shop_items()[0]
	assert_false(m.equip(id))
	m.data["coins"] = 99999
	m.buy(id)
	assert_true(m.equip(id))
	assert_eq(m.data["equipped"][Catalog.ITEMS[id]["slot"]], id)


func test_boxes_cost_bells_and_turn_duplicates_into_refunds() -> void:
	var m = ProfileModel.new()
	m.data["coins"] = 0
	assert_eq(m.open_box("box_bell", _rng())["error"], "coins")
	assert_eq(m.open_box("bogus", _rng())["error"], "unknown")
	m.data["coins"] = 300
	var first = m.open_box("box_bell", _rng(3))
	assert_true(first["ok"])
	assert_true(m.owns(first["item"]))
	assert_eq(m.coins(), 0)
	var again = m.open_box("box_bell", _rng(3), true)
	assert_true(again["duplicate"])
	assert_true(int(again["refund"]) > 0)
	assert_eq(m.coins(), int(again["refund"]))
	assert_eq(int(m.data["stats"]["boxes"]), 2)


func test_levels_pay_bells_and_unlock_powers() -> void:
	var m = ProfileModel.new()
	var start = m.coins()
	var needed = ProfileModel.xp_needed(1) + ProfileModel.xp_needed(2)
	var gained = m.add_xp(needed)
	assert_eq(m.level(), 3)
	assert_eq(m.xp(), 0)
	assert_eq(gained.size(), 2)
	assert_eq(m.coins(), start + Missions.level_reward(2) + Missions.level_reward(3))
	assert_true(gained[1]["unlocks"].has("shield"))
	assert_true(m.unlocked_powers().has("shield"))


func test_power_upgrades_and_loadout_swaps() -> void:
	var m = ProfileModel.new()
	assert_eq(m.upgrade_power("stomp"), "locked")
	m.data["coins"] = 0
	assert_eq(m.upgrade_power("dash"), "coins")
	m.data["coins"] = 999999
	for i in Powers.MAX_LEVEL - 1:
		assert_eq(m.upgrade_power("dash"), "")
	assert_eq(m.power_level("dash"), Powers.MAX_LEVEL)
	assert_eq(m.upgrade_power("dash"), "max")
	assert_false(m.set_loadout(0, "shield"))
	m.data["level"] = 3
	assert_true(m.set_loadout(0, "shield"))
	assert_eq(m.loadout(), ["shield", "pogo"] as Array[String])
	assert_true(m.set_loadout(1, "shield"))
	assert_eq(m.loadout(), ["pogo", "shield"] as Array[String])


func test_daily_streak_continues_and_resets_after_a_gap() -> void:
	var m = ProfileModel.new()
	var start = m.coins()
	assert_true(m.daily_state("2025-03-01")["can_claim"])
	var r1 = m.claim_daily("2025-03-01", _rng())
	assert_eq(r1["coins"], 50)
	assert_false(m.daily_state("2025-03-01")["can_claim"])
	assert_true(m.claim_daily("2025-03-01", _rng()).is_empty())
	var r2 = m.claim_daily("2025-03-02", _rng())
	assert_eq(r2["coins"], 75)
	assert_eq(int(m.data["daily"]["streak"]), 2)
	assert_eq(m.coins(), start + 125)
	var after_gap = m.daily_state("2025-03-05")
	assert_eq(after_gap["streak"], 1)
	assert_eq(after_gap["index"], 0)


func test_seventh_day_opens_a_free_box() -> void:
	var m = ProfileModel.new()
	m.data["daily"] = {"last": "2025-03-06", "streak": 6}
	var coins = m.coins()
	var result = m.claim_daily("2025-03-07", _rng())
	assert_true(result["ok"])
	assert_eq(result["box"], "box_bell")
	assert_true(m.coins() >= coins)


func test_missions_progress_cap_and_pay_once() -> void:
	var m = ProfileModel.new()
	m.ensure_day("2025-03-01")
	var list = m.missions()
	assert_eq(list.size(), 3)
	assert_eq(m.claim_mission(0), 0)
	var t: Dictionary = list[0]
	m.track(t["event"], int(t["goal"]) * 5)
	var row = m.missions()[0]
	assert_true(row["done"])
	assert_eq(row["progress"], int(t["goal"]))
	var coins = m.coins()
	assert_eq(m.claim_mission(0), int(t["reward"]))
	assert_eq(m.coins(), coins + int(t["reward"]))
	assert_eq(m.claim_mission(0), 0)
	assert_eq(m.claim_mission(99), 0)


func test_ranked_win_pays_more_than_last_place() -> void:
	var winner = ProfileModel.new()
	var loser = ProfileModel.new()
	var base = {"mode": "survival", "players": 50, "tags": 2, "coins": 20, "checkpoints": 3, "survived": 300.0}
	var win_report = base.duplicate()
	win_report.merge({"place": 1, "won": true})
	var lose_report = base.duplicate()
	lose_report.merge({"place": 50, "won": false})
	var w = winner.apply_match(win_report, "2025-03-01")
	var l = loser.apply_match(lose_report, "2025-03-01")
	assert_true(w["coins"] > l["coins"])
	assert_true(w["xp"] > l["xp"])
	assert_true(w["rp_delta"] > l["rp_delta"])
	assert_true(winner.rp() > 0)
	assert_eq(loser.rp(), 0)
	assert_eq(int(winner.data["stats"]["wins"]), 1)
	assert_eq(int(winner.data["stats"]["best_place"]), 1)


func test_practice_is_unranked_and_capped() -> void:
	var m = ProfileModel.new()
	var r = m.apply_match({"mode": "practice", "players": 12, "place": 1, "won": true, "coins": 500, "tags": 9}, "2025-03-01")
	assert_false(r["ranked"])
	assert_eq(r["rp_delta"], 0)
	assert_eq(r["coins"], 30)
	assert_eq(m.rp(), 0)
	assert_eq(int(m.data["stats"]["wins"]), 0)


func test_saved_profile_is_sanitised_on_load() -> void:
	var m = ProfileModel.new()
	m.load_from({"version": 2, "coins": 1234.0, "level": "bad", "owned": ["outfit_striker", "fake_item", "outfit_striker"],
		"equipped": {"outfit": "fake_item", "trail": "outfit_striker"}, "loadout": ["stomp", "dash"]})
	assert_eq(m.coins(), 1234)
	assert_eq(typeof(m.data["coins"]), TYPE_INT)
	assert_eq(m.level(), 1)
	assert_false(m.owns("fake_item"))
	assert_eq(m.data["owned"].count("outfit_striker"), 1)
	assert_eq(m.data["equipped"]["outfit"], Catalog.DEFAULT_EQUIPPED["outfit"])
	assert_eq(m.data["equipped"]["trail"], Catalog.DEFAULT_EQUIPPED["trail"])
	assert_eq(m.loadout(), ["dash", "pogo"] as Array[String])


func test_version_one_profile_migrates_with_refunds() -> void:
	var m = ProfileModel.new()
	m.load_from({"version": 1, "coins": 100.0, "skin": 2, "hair": 3,
		"owned": ["outfit_teal", "outfit_galaxy", "hat_crown", "pack_school", "trail_dust"],
		"equipped": {"outfit": "outfit_galaxy", "hat": "hat_crown", "pack": "pack_school", "trail": "trail_dust"}})
	assert_eq(m.coins(), 100 + 950 + 2000 + 200)
	assert_eq(int(m.data["version"]), ProfileModel.VERSION)
	assert_false(m.owns("hat_crown"))
	assert_true(m.owns("trail_dust"))
	assert_eq(m.data["equipped"]["trail"], "trail_dust")
	assert_eq(m.data["equipped"]["outfit"], Catalog.DEFAULT_EQUIPPED["outfit"])
	assert_false(m.data["equipped"].has("hat"))
	assert_false(m.data.has("skin"))
	for id in Catalog.free_items():
		assert_true(m.owns(id))
	# A migrated profile is not refunded twice.
	var saved: Dictionary = m.data.duplicate(true)
	var again = ProfileModel.new()
	again.load_from(saved)
	assert_eq(again.coins(), m.coins())
	assert_true(LastBellHuman.roster().has(again.look()["avatar"]))


func test_arena_choice_persists_and_rejects_unknown_ids() -> void:
	var m = ProfileModel.new()
	assert_eq(m.arena_choice(), "schoolyard")
	assert_true(m.set_arena("prison"))
	assert_eq(m.arena_choice(), "prison")
	assert_true(m.set_arena("random"))
	assert_eq(m.arena_choice(), "random")
	assert_false(m.set_arena("moon_base"))
	assert_eq(m.arena_choice(), "random")
	var loaded = ProfileModel.new()
	loaded.load_from({"arena": "stadium"})
	assert_eq(loaded.arena_choice(), "stadium")
	loaded.load_from({"arena": "deleted_arena"})
	assert_eq(loaded.arena_choice(), "schoolyard")


func test_retired_mission_migration_preserves_progress_and_claims() -> void:
	var m = ProfileModel.new()
	var saved = m.data.duplicate(true)
	saved["coins"] = 740
	saved["missions"] = {"date": "2026-10-17", "list": [{"id": "potato_3", "progress": 2, "claimed": false}]}
	m.load_from(saved)
	assert_eq(m.coins(), 740)
	assert_eq(m.missions()[0]["id"], "tag_rounds_3")
	assert_eq(m.missions()[0]["progress"], 2)
	m.track("tag_round", 1)
	assert_true(m.missions()[0]["done"])
	assert_true(m.claim_mission(0))
	var claimed = m.data.duplicate(true)
	claimed["missions"]["list"][0]["id"] = "potato_3"
	m.load_from(claimed)
	assert_true(m.missions()[0]["claimed"])
	assert_false(m.claim_mission(0))
