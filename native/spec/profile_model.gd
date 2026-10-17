extends RefCounted
## Pure progression model: Bells, XP/levels, rank points, owned/equipped cosmetics,
## power upgrades, Bell Boxes, daily missions, login calendar and match rewards.
## Persistence lives in the Profile autoload; this class never touches disk.

const Catalog = preload("res://src/data/catalog.gd")
const Powers = preload("res://src/data/powers.gd")
const Ranks = preload("res://src/data/ranks.gd")
const Missions = preload("res://src/data/missions.gd")
const Modes = preload("res://src/data/modes.gd")
const Arenas = preload("res://src/data/arenas.gd")

const VERSION := 2
## Version 2 replaced block cosmetics with realistic characters. Retired items owned by
## a version 1 profile are refunded at their full shop price.
const LEGACY_REFUNDS := {"outfit_varsity": 160, "outfit_sky": 160, "outfit_lime": 160, "outfit_sunset": 420, "outfit_crown_red": 460, "outfit_midnight": 420, "outfit_bubblegum": 440, "outfit_galaxy": 950, "outfit_lava": 980, "outfit_frost": 950, "outfit_golden": 2200, "outfit_principal": 2400, "hat_cap_blue": 180, "hat_beanie_yellow": 180, "hat_beanie_blue": 180, "hat_cap_red": 380, "hat_headphones": 400, "hat_propeller": 420, "hat_bunny": 820, "hat_cat": 800, "hat_wizard": 900, "hat_cone": 860, "hat_crown": 2000, "hat_halo": 2200, "pack_school": 200, "pack_red": 200, "pack_turtle": 460, "pack_jetpack": 1000, "pack_wings": 1100, "pack_bell": 2400}
const START_COINS := 300

var data: Dictionary = {}


func _init() -> void:
	data = default_data()


static func default_data() -> Dictionary:
	return {
		"version": VERSION, "name": "YOU", "coins": START_COINS, "xp": 0, "level": 1, "rp": 0, "best_rp": 0,
		"owned": Catalog.free_items(),
		"equipped": Catalog.DEFAULT_EQUIPPED.duplicate(),
		"loadout": ["dash", "pogo"],
		"power_levels": {},
		"stats": {"matches": 0, "wins": 0, "top3": 0, "top10": 0, "tags": 0, "coins": 0, "checkpoints": 0, "best_place": 0, "boxes": 0, "time": 0.0},
		"missions": {"date": "", "list": []},
		"daily": {"last": "", "streak": 0},
		"history": [],
		"arena": "schoolyard",
	}


## Merges saved JSON over defaults, coercing JSON floats back to ints and dropping bad values.
func load_from(saved: Dictionary) -> void:
	var fresh = default_data()
	for key: String in fresh:
		if saved.has(key):
			fresh[key] = _coerce(fresh[key], saved[key])
	for key: String in default_data()["stats"]:
		if not fresh["stats"].has(key):
			fresh["stats"][key] = default_data()["stats"][key]
	var saved_version = int(saved.get("version", 1))
	var owned: Array = []
	var refund = 0
	for id in fresh["owned"]:
		if Catalog.ITEMS.has(str(id)) and not owned.has(str(id)):
			owned.append(str(id))
		elif saved_version < 2 and LEGACY_REFUNDS.has(str(id)):
			refund += int(LEGACY_REFUNDS[str(id)])
	fresh["coins"] = int(fresh["coins"]) + refund
	fresh["version"] = VERSION
	for id: String in Catalog.free_items():
		if not owned.has(id):
			owned.append(id)
	for id: String in Catalog.DEFAULT_EQUIPPED.values():
		if not owned.has(id):
			owned.append(id)
	fresh["owned"] = owned
	var equipped = {}
	for slot: String in Catalog.SLOTS:
		var id = str(fresh["equipped"].get(slot, ""))
		equipped[slot] = id if owned.has(id) and Catalog.item(id).get("slot", "") == slot else Catalog.DEFAULT_EQUIPPED[slot]
	fresh["equipped"] = equipped
	# Migrate the retired rule mission without losing progress or claimed rewards.
	for entry in fresh["missions"]["list"]:
		if entry.get("id", "") == "potato_3":
			entry["id"] = "tag_rounds_3"
	data = fresh
	data["loadout"] = loadout()


static func _coerce(default_value: Variant, value: Variant) -> Variant:
	match typeof(default_value):
		TYPE_INT:
			return int(value) if typeof(value) in [TYPE_INT, TYPE_FLOAT] else default_value
		TYPE_FLOAT:
			return float(value) if typeof(value) in [TYPE_INT, TYPE_FLOAT] else default_value
		TYPE_DICTIONARY:
			if typeof(value) != TYPE_DICTIONARY:
				return default_value
			var merged: Dictionary = default_value.duplicate(true)
			for key in value:
				merged[key] = _coerce(merged[key], value[key]) if merged.has(key) else value[key]
			return merged
	return value if typeof(value) == typeof(default_value) else default_value


# ------------------------------------------------------------ accessors ---

## Saved arena pick: an arena id or "random" (unknown values read as the default).
func arena_choice() -> String:
	var id = str(data.get("arena", Arenas.DEFAULT))
	return id if id == "random" or Arenas.valid(id) else Arenas.DEFAULT


func set_arena(id: String) -> bool:
	if id != "random" and not Arenas.valid(id):
		return false
	data["arena"] = id
	return true


func coins() -> int:
	return int(data["coins"])


func level() -> int:
	return int(data["level"])


func xp() -> int:
	return int(data["xp"])


func rp() -> int:
	return int(data["rp"])


func rank() -> Dictionary:
	return Ranks.info(rp())


func look() -> Dictionary:
	return Catalog.look_for(data["equipped"])


static func xp_needed(at_level: int) -> int:
	return 120 + (at_level - 1) * 45


# ------------------------------------------------------------- economy ---

func add_coins(amount: int) -> void:
	data["coins"] = maxi(0, coins() + amount)


func spend(amount: int) -> bool:
	if amount < 0 or coins() < amount:
		return false
	data["coins"] = coins() - amount
	return true


## Returns the levels gained, each with its Bell reward and newly unlocked powers.
func add_xp(amount: int) -> Array[Dictionary]:
	var gained: Array[Dictionary] = []
	data["xp"] = xp() + maxi(0, amount)
	while xp() >= xp_needed(level()):
		data["xp"] = xp() - xp_needed(level())
		data["level"] = level() + 1
		var reward = Missions.level_reward(level())
		add_coins(reward)
		var unlocks: Array[String] = []
		for id: String in Powers.ORDER:
			if int(Powers.POWERS[id]["unlock"]) == level():
				unlocks.append(id)
		gained.append({"level": level(), "coins": reward, "unlocks": unlocks})
	return gained


func owns(id: String) -> bool:
	return data["owned"].has(id)


## Returns "" on success, otherwise an error key: unknown / owned / coins.
func buy(id: String, price := -1) -> String:
	var entry = Catalog.item(id)
	if entry.is_empty():
		return "unknown"
	if owns(id):
		return "owned"
	var cost = int(entry["price"]) if price < 0 else price
	if not spend(cost):
		return "coins"
	data["owned"].append(id)
	return ""


func equip(id: String) -> bool:
	var entry = Catalog.item(id)
	if entry.is_empty() or not owns(id):
		return false
	data["equipped"][entry["slot"]] = id
	return true


## Opens a Bell Box. Duplicates are converted to Bells so a box is never wasted.
func open_box(box_id: String, rng: RandomNumberGenerator, free := false) -> Dictionary:
	if not Catalog.BOXES.has(box_id):
		return {"ok": false, "error": "unknown"}
	if not free and not spend(int(Catalog.BOXES[box_id]["price"])):
		return {"ok": false, "error": "coins"}
	var id = Catalog.roll_box(box_id, rng)
	var rarity: String = Catalog.ITEMS[id]["rarity"]
	var duplicate = owns(id)
	var refund = 0
	if duplicate:
		refund = int(Catalog.RARITY[rarity]["refund"])
		add_coins(refund)
	else:
		data["owned"].append(id)
	data["stats"]["boxes"] = int(data["stats"]["boxes"]) + 1
	return {"ok": true, "item": id, "rarity": rarity, "duplicate": duplicate, "refund": refund, "box": box_id}


# --------------------------------------------------------------- powers ---

func power_level(id: String) -> int:
	return int(data["power_levels"].get(id, 1))


func unlocked_powers() -> Array[String]:
	return Powers.unlocked_at(level())


func upgrade_power(id: String) -> String:
	if not unlocked_powers().has(id):
		return "locked"
	var current = power_level(id)
	if current >= Powers.MAX_LEVEL:
		return "max"
	if not spend(Powers.upgrade_cost(current)):
		return "coins"
	data["power_levels"][id] = current + 1
	return ""


func loadout() -> Array[String]:
	var unlocked = unlocked_powers()
	var result: Array[String] = []
	for id in data.get("loadout", []):
		if unlocked.has(str(id)) and not result.has(str(id)):
			result.append(str(id))
	for id in unlocked:
		if result.size() >= 2:
			break
		if not result.has(id):
			result.append(id)
	return result


## Puts a power into slot 0 or 1, swapping if it is already in the other slot.
func set_loadout(slot: int, id: String) -> bool:
	if slot < 0 or slot > 1 or not unlocked_powers().has(id):
		return false
	var current = loadout()
	var other = 1 - slot
	if current[other] == id:
		current[other] = current[slot]
	current[slot] = id
	data["loadout"] = current
	return true


# ------------------------------------------------------------- missions ---

func ensure_day(today: String) -> void:
	if data["missions"]["date"] == today:
		return
	var list: Array = []
	for id in Missions.daily_ids(today):
		list.append({"id": id, "progress": 0, "claimed": false})
	data["missions"] = {"date": today, "list": list}


func missions() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for entry: Dictionary in data["missions"]["list"]:
		var t = Missions.template(entry["id"])
		if t.is_empty():
			continue
		var row = t.duplicate()
		row["progress"] = int(entry["progress"])
		row["claimed"] = bool(entry["claimed"])
		row["done"] = int(entry["progress"]) >= int(t["goal"])
		result.append(row)
	return result


func track(event: String, amount: int) -> void:
	if amount <= 0:
		return
	for entry: Dictionary in data["missions"]["list"]:
		var t = Missions.template(entry["id"])
		if t.get("event", "") != event:
			continue
		var value = maxi(int(entry["progress"]), amount) if t.get("best", false) else int(entry["progress"]) + amount
		entry["progress"] = mini(value, int(t["goal"]))


func claim_mission(index: int) -> int:
	var list: Array = data["missions"]["list"]
	if index < 0 or index >= list.size():
		return 0
	var entry: Dictionary = list[index]
	var t = Missions.template(entry["id"])
	if bool(entry["claimed"]) or int(entry["progress"]) < int(t["goal"]):
		return 0
	entry["claimed"] = true
	add_coins(int(t["reward"]))
	return int(t["reward"])


# ---------------------------------------------------------------- daily ---

static func day_number(date: String) -> int:
	return floori(Time.get_unix_time_from_datetime_string(date + "T00:00:00") / 86400.0)


## index is the calendar slot (0-6) that is claimable today, or the last one claimed.
func daily_state(today: String) -> Dictionary:
	var last: String = data["daily"]["last"]
	var streak = int(data["daily"]["streak"])
	if last == today:
		return {"can_claim": false, "index": posmod(streak - 1, 7), "streak": streak}
	var gap = 9999 if last == "" else day_number(today) - day_number(last)
	if gap < 1:
		return {"can_claim": false, "index": posmod(streak - 1, 7), "streak": streak}
	var next = streak + 1 if gap == 1 else 1
	return {"can_claim": true, "index": posmod(next - 1, 7), "streak": next}


func claim_daily(today: String, rng: RandomNumberGenerator) -> Dictionary:
	var state = daily_state(today)
	if not state["can_claim"]:
		return {}
	data["daily"] = {"last": today, "streak": int(state["streak"])}
	var reward: Dictionary = Missions.DAILY[int(state["index"])]
	if reward.has("coins"):
		add_coins(int(reward["coins"]))
		return {"coins": int(reward["coins"]), "index": state["index"]}
	var box = open_box(reward["box"], rng, true)
	box["index"] = state["index"]
	return box


## Four unowned items a day at 20% off.
func featured(today: String) -> Array[Dictionary]:
	var rng = RandomNumberGenerator.new()
	rng.seed = hash("featured:" + today)
	var pool = Catalog.shop_items()
	var picks: Array[Dictionary] = []
	while picks.size() < 4 and not pool.is_empty():
		var id: String = pool.pop_at(rng.randi_range(0, pool.size() - 1))
		var price = int(round(int(Catalog.ITEMS[id]["price"]) * 0.8 / 10.0)) * 10
		picks.append({"id": id, "price": price})
	return picks


# ---------------------------------------------------------- match rewards ---

## Converts a finished match into Bells, XP, RP and mission progress.
func apply_match(report: Dictionary, today: String) -> Dictionary:
	ensure_day(today)
	var mode = Modes.get_mode(str(report.get("mode", "survival")))
	var ranked: bool = mode["ranked"]
	var players = maxi(2, int(report.get("players", 2)))
	var place = clampi(int(report.get("place", players)), 1, players)
	var won: bool = report.get("won", false) and place == 1
	var tags = int(report.get("tags", 0))
	var collected = int(report.get("coins", 0))
	var checkpoints = int(report.get("checkpoints", 0))
	var survived = float(report.get("survived", 0.0))
	var performance = 1.0 - float(place - 1) / float(players - 1)
	var placement_bonus = roundi(90.0 * pow(performance, 1.5)) if ranked else 0
	var win_bonus = 150 if won and ranked else 0
	var tag_bonus = tags * 5 if ranked else 0
	if not ranked:
		collected = mini(collected, 30)
	var prize = 0
	var participation = 10 if ranked and survived >= 10.0 else 0
	if report.has("prize_pool") and ranked:
		# Personal earnings are retained. The separate match-funded pot goes to the winner.
		prize = int(report["prize_pool"]) if won else 0
	var coin_total = collected + participation + placement_bonus + win_bonus + tag_bonus + prize
	var xp_gain = 40 + int(survived / 6.0) + tags * 10 + checkpoints * 6
	if ranked:
		xp_gain += (30 if place <= 10 else 0) + (100 if won else 0)
	else:
		xp_gain = int(xp_gain * 0.4)
	var rank_before = rank()
	var rp_delta = Ranks.rp_change(place, players, rp(), won) if ranked else 0
	data["rp"] = maxi(0, rp() + rp_delta)
	data["best_rp"] = maxi(int(data["best_rp"]), rp())
	var rank_after = rank()
	var level_before = level()
	var xp_before = xp()
	add_coins(coin_total)
	var levelups = add_xp(xp_gain)
	var stats: Dictionary = data["stats"]
	stats["matches"] = int(stats["matches"]) + 1
	stats["tags"] = int(stats["tags"]) + tags
	stats["coins"] = int(stats["coins"]) + collected
	stats["checkpoints"] = int(stats["checkpoints"]) + checkpoints
	stats["time"] = float(stats["time"]) + survived
	if ranked:
		stats["wins"] = int(stats["wins"]) + (1 if won else 0)
		stats["top3"] = int(stats["top3"]) + (1 if place <= 3 else 0)
		stats["top10"] = int(stats["top10"]) + (1 if place <= 10 else 0)
		if int(stats["best_place"]) == 0 or place < int(stats["best_place"]):
			stats["best_place"] = place
	var done_before: Array = missions().map(func(m: Dictionary) -> bool: return m["done"])
	track("match", 1)
	track("tag", tags)
	track("coins", collected)
	track("checkpoint", checkpoints)
	track("power", int(report.get("powers_used", 0)))
	track("red_light", int(report.get("red_lights", 0)))
	track("tag_round", int(report.get("tag_rounds", 0)))
	track("survive", int(survived))
	if ranked:
		track("top10", 1 if place <= 10 else 0)
		track("win", 1 if won else 0)
	var completed: Array[String] = []
	var after = missions()
	for i in after.size():
		if after[i]["done"] and i < done_before.size() and not done_before[i]:
			completed.append(after[i]["text"])
	var history: Array = data["history"]
	history.push_front({"mode": mode["short"], "place": place, "players": players, "date": today})
	while history.size() > 20:
		history.pop_back()
	return {
		"coins": coin_total, "breakdown": [["Bells kept", collected], ["Participation", participation], ["Placement", placement_bonus], ["Victory", win_bonus], ["Tag bonus", tag_bonus], ["Winner's pool", prize]],
		"xp": xp_gain, "xp_before": xp_before, "level_before": level_before, "levelups": levelups,
		"ranked": ranked, "rp_delta": rp_delta, "rank_before": rank_before, "rank_after": rank_after,
		"prize": prize, "prize_pool": int(report.get("prize_pool", 0)), "missions_done": completed, "place": place, "players": players, "won": won,
	}
