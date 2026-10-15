extends RefCounted
## Daily missions, the 7-day login calendar and level rewards.

const TEMPLATES := [
	{"id": "play_2", "text": "Play 2 matches", "event": "match", "goal": 2, "reward": 100},
	{"id": "tag_3", "text": "Tag 3 players while IT", "event": "tag", "goal": 3, "reward": 120},
	{"id": "coins_40", "text": "Collect 40 Bells in matches", "event": "coins", "goal": 40, "reward": 120},
	{"id": "checkpoint_6", "text": "Grab 6 checkpoints", "event": "checkpoint", "goal": 6, "reward": 130},
	{"id": "top10", "text": "Finish in the top 10", "event": "top10", "goal": 1, "reward": 150},
	{"id": "powers_8", "text": "Use powers 8 times", "event": "power", "goal": 8, "reward": 100},
	{"id": "red_4", "text": "Survive 4 red lights", "event": "red_light", "goal": 4, "reward": 110},
	{"id": "potato_3", "text": "Pass the hot potato 3 times", "event": "potato", "goal": 3, "reward": 110},
	{"id": "survive_180", "text": "Survive 3 minutes in one match", "event": "survive", "goal": 180, "reward": 140, "best": true},
	{"id": "win_1", "text": "Win a match", "event": "win", "goal": 1, "reward": 300},
]

const DAILY := [
	{"coins": 50}, {"coins": 75}, {"coins": 100}, {"coins": 150},
	{"coins": 200}, {"coins": 250}, {"box": "box_bell"},
]


static func template(id: String) -> Dictionary:
	for t: Dictionary in TEMPLATES:
		if t["id"] == id:
			return t
	return {}


## Three distinct missions chosen deterministically from the date.
static func daily_ids(date: String) -> Array[String]:
	var rng = RandomNumberGenerator.new()
	rng.seed = hash("missions:" + date)
	var pool: Array = TEMPLATES.duplicate()
	var ids: Array[String] = []
	while ids.size() < 3 and not pool.is_empty():
		var pick: Dictionary = pool.pop_at(rng.randi_range(0, pool.size() - 1))
		ids.append(pick["id"])
	return ids


static func level_reward(level: int) -> int:
	return 60 + level * 10
