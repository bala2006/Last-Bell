extends RefCounted
## Active powers. Every player equips two; bots use the same set with the same cooldowns.

const MAX_LEVEL := 5
const ORDER := ["dash", "pogo", "shield", "magnet", "stomp", "sneak"]
const POWERS := {
	"dash": {"name": "DASH", "desc": "Burst forward. Escape IT or close the gap.", "cooldown": 7.0, "unlock": 1, "color": "#4ee6ff"},
	"pogo": {"name": "POGO", "desc": "Super jump onto roofs and high ground.", "cooldown": 9.0, "unlock": 1, "color": "#3ddc84"},
	"shield": {"name": "BUBBLE", "desc": "2.5s immune to tags, hits and the potato.", "cooldown": 16.0, "unlock": 3, "color": "#a66bff"},
	"magnet": {"name": "MAGNET", "desc": "Pull nearby Bells to you for 5s.", "cooldown": 18.0, "unlock": 5, "color": "#ffc93c"},
	"stomp": {"name": "STOMP", "desc": "Shockwave that knocks back everyone close.", "cooldown": 14.0, "unlock": 8, "color": "#ff8a3d"},
	"sneak": {"name": "SNEAK", "desc": "3s hidden from bots with +20% speed.", "cooldown": 20.0, "unlock": 12, "color": "#7f8cff"},
}

const DASH_SPEED := 17.0
const DASH_TIME := 0.22
const POGO_VELOCITY := 15.5
const SHIELD_TIME := 2.5
const MAGNET_TIME := 5.0
const MAGNET_RADIUS := 9.0
const STOMP_RADIUS := 4.5
const STOMP_FORCE := 13.0
const SNEAK_TIME := 3.0


static func info(id: String) -> Dictionary:
	return POWERS.get(id, {})


## Each upgrade level trims 8% from the base cooldown.
static func cooldown(id: String, level := 1) -> float:
	var base: float = POWERS.get(id, {"cooldown": 10.0})["cooldown"]
	return base * (1.0 - 0.08 * float(clampi(level, 1, MAX_LEVEL) - 1))


static func upgrade_cost(level: int) -> int:
	return 150 + level * 150


static func unlocked_at(level: int) -> Array[String]:
	var ids: Array[String] = []
	for id: String in ORDER:
		if int(POWERS[id]["unlock"]) <= level:
			ids.append(id)
	return ids
