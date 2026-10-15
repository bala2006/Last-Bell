extends RefCounted
## Competitive tiers. Rank Points (RP) come from placement in ranked modes.

const TIERS := [
	{"name": "ROOKIE", "min": 0, "color": "#9fb3c8"},
	{"name": "BRONZE", "min": 100, "color": "#d08a4c"},
	{"name": "SILVER", "min": 300, "color": "#c9d6e3"},
	{"name": "GOLD", "min": 600, "color": "#ffc93c"},
	{"name": "PLATINUM", "min": 1000, "color": "#5fe0d0"},
	{"name": "DIAMOND", "min": 1500, "color": "#7cb8ff"},
	{"name": "CHAMPION", "min": 2200, "color": "#c77dff"},
	{"name": "LEGEND", "min": 3000, "color": "#ff6b6b"},
]
const DIVISIONS := ["III", "II", "I"]


static func tier_index(rp: int) -> int:
	var index = 0
	for i in TIERS.size():
		if rp >= int(TIERS[i]["min"]):
			index = i
	return index


## Full description of a rank: tier, division, colour and progress to the next step.
static func info(rp: int) -> Dictionary:
	rp = maxi(rp, 0)
	var index = tier_index(rp)
	var tier: Dictionary = TIERS[index]
	var low: int = tier["min"]
	var high: int = TIERS[index + 1]["min"] if index + 1 < TIERS.size() else low + 1000
	var division = ""
	var step_low = low
	var step_high = high
	if index > 0 and index < TIERS.size() - 1:
		var size = (high - low) / 3.0
		var d = clampi(int((rp - low) / size), 0, 2)
		division = DIVISIONS[d]
		step_low = low + roundi(size * d)
		step_high = low + roundi(size * (d + 1))
	var progress = clampf(float(rp - step_low) / maxf(1.0, float(step_high - step_low)), 0.0, 1.0)
	return {
		"tier": index, "tier_name": tier["name"], "division": division,
		"name": (tier["name"] + " " + division).strip_edges(), "color": Color(tier["color"]),
		"rp": rp, "floor": step_low, "next": step_high, "progress": progress,
	}


## Placement-based RP. Higher tiers gain less and lose more; Rookie cannot drop.
static func rp_change(place: int, players: int, rp: int, won: bool) -> int:
	var performance = 1.0 - float(place - 1) / float(maxi(1, players - 1))
	var delta = lerpf(-12.0, 34.0, performance)
	if won:
		delta += 18.0
	var tier = tier_index(rp)
	if delta > 0.0:
		delta *= 1.0 - 0.07 * tier
	else:
		delta *= 1.0 + 0.12 * tier
	if tier == 0:
		delta = maxf(delta, 0.0)
	return maxi(roundi(delta), -rp)
