extends RefCounted
## Cosmetic catalog for the Recess Shop. Everything is bought with in-game Bells
## earned by playing; there is no real-money store in this build. Outfits select a
## complete realistic character; trails add a particle effect behind the feet.

const SLOTS := ["outfit", "trail"]
const SLOT_NAMES := {"outfit": "OUTFITS", "trail": "TRAILS"}
const RARITY_ORDER := ["common", "rare", "epic", "legendary"]
const RARITY := {
	"common": {"name": "COMMON", "color": "#9fb3c8", "refund": 40},
	"rare": {"name": "RARE", "color": "#4aa3ff", "refund": 100},
	"epic": {"name": "EPIC", "color": "#b26bff", "refund": 250},
	"legendary": {"name": "LEGENDARY", "color": "#ffb52e", "refund": 600},
}

const ITEMS := {
	# Outfits are complete characters (Microsoft Rocketbox, MIT). Free outfits are owned by everyone.
	"outfit_maya": {"slot": "outfit", "name": "MAYA", "rarity": "common", "price": 0, "avatar": "Female_Adult_01", "color": "#e86fa0"},
	"outfit_priya": {"slot": "outfit", "name": "PRIYA", "rarity": "common", "price": 0, "avatar": "Female_Adult_03", "color": "#9a4fd0"},
	"outfit_amara": {"slot": "outfit", "name": "AMARA", "rarity": "common", "price": 0, "avatar": "Female_Adult_11", "color": "#7a4a2e"},
	"outfit_jess": {"slot": "outfit", "name": "JESS", "rarity": "common", "price": 0, "avatar": "Female_Adult_12", "color": "#4b5a7a"},
	"outfit_lena": {"slot": "outfit", "name": "LENA", "rarity": "common", "price": 0, "avatar": "Female_Adult_15", "color": "#3f62b8"},
	"outfit_zoe": {"slot": "outfit", "name": "ZOE", "rarity": "common", "price": 0, "avatar": "Female_Adult_17", "color": "#3fbf8f"},
	"outfit_nina": {"slot": "outfit", "name": "NINA", "rarity": "common", "price": 0, "avatar": "Female_Party_02", "color": "#c9a079"},
	"outfit_kim": {"slot": "outfit", "name": "KIM", "rarity": "common", "price": 0, "avatar": "Sports_Female_02", "color": "#d8d8d8"},
	"outfit_sam": {"slot": "outfit", "name": "SAM", "rarity": "common", "price": 0, "avatar": "Male_Adult_01", "color": "#e9e2d2"},
	"outfit_leo": {"slot": "outfit", "name": "LEO", "rarity": "common", "price": 0, "avatar": "Male_Adult_06", "color": "#d23a3a"},
	"outfit_tom": {"slot": "outfit", "name": "TOM", "rarity": "common", "price": 0, "avatar": "Male_Adult_08", "color": "#8cc4ea"},
	"outfit_ravi": {"slot": "outfit", "name": "RAVI", "rarity": "common", "price": 0, "avatar": "Male_Adult_10", "color": "#a8312f"},
	"outfit_kofi": {"slot": "outfit", "name": "KOFI", "rarity": "common", "price": 0, "avatar": "Male_Adult_12", "color": "#3a4458"},
	"outfit_ben": {"slot": "outfit", "name": "BEN", "rarity": "common", "price": 0, "avatar": "Male_Adult_13", "color": "#5a5a66"},
	"outfit_dan": {"slot": "outfit", "name": "DAN", "rarity": "common", "price": 0, "avatar": "Male_Adult_16", "color": "#4f86c6"},
	"outfit_marcus": {"slot": "outfit", "name": "MARCUS", "rarity": "common", "price": 0, "avatar": "Male_Adult_17", "color": "#1f3f9a"},
	"outfit_striker": {"slot": "outfit", "name": "STRIKER", "rarity": "common", "price": 420, "avatar": "Sports_Male_02", "color": "#f2f2f2"},
	"outfit_sprinter": {"slot": "outfit", "name": "SPRINTER", "rarity": "common", "price": 420, "avatar": "Sports_Male_04", "color": "#2a5bd7"},
	"outfit_party_night": {"slot": "outfit", "name": "PARTY NIGHT", "rarity": "rare", "price": 950, "avatar": "Female_Party_01", "color": "#f4f0ea"},
	"outfit_head_chef": {"slot": "outfit", "name": "HEAD CHEF", "rarity": "rare", "price": 950, "avatar": "Chef_Female_01", "color": "#ffffff"},
	"outfit_site_boss": {"slot": "outfit", "name": "SITE BOSS", "rarity": "rare", "price": 950, "avatar": "Construction_Male_07", "color": "#f27a1f"},
	"outfit_the_principal": {"slot": "outfit", "name": "THE PRINCIPAL", "rarity": "epic", "price": 1700, "avatar": "Business_Male_01", "color": "#22232c"},
	"outfit_hall_monitor": {"slot": "outfit", "name": "HALL MONITOR", "rarity": "epic", "price": 1700, "avatar": "Police_Male_01", "color": "#2e4a7a"},
	"outfit_fire_drill": {"slot": "outfit", "name": "FIRE DRILL", "rarity": "legendary", "price": 2600, "avatar": "Fire_Male_01", "color": "#e8c020"},
	# Trails
	"trail_none": {"slot": "trail", "name": "No Trail", "rarity": "common", "price": 0, "kind": "", "colors": []},
	"trail_dust": {"slot": "trail", "name": "Chalk Dust", "rarity": "common", "price": 160, "kind": "dust", "colors": ["#ffffff", "#e8e0d0"]},
	"trail_leaves": {"slot": "trail", "name": "Leaf Kick", "rarity": "rare", "price": 400, "kind": "leaves", "colors": ["#7dc24b", "#d9a43a"]},
	"trail_bubbles": {"slot": "trail", "name": "Bubbles", "rarity": "rare", "price": 420, "kind": "bubbles", "colors": ["#9be7ff", "#ffffff"]},
	"trail_sparkle": {"slot": "trail", "name": "Gold Sparkle", "rarity": "epic", "price": 920, "kind": "sparkle", "colors": ["#fff3a0", "#ffc93c"]},
	"trail_fire": {"slot": "trail", "name": "Hot Feet", "rarity": "epic", "price": 950, "kind": "fire", "colors": ["#ffd166", "#ff4d1a"]},
	"trail_rainbow": {"slot": "trail", "name": "Rainbow Run", "rarity": "legendary", "price": 2200, "kind": "rainbow", "colors": ["#ff4d5e", "#ffc93c", "#3ddc84", "#4ea8ff", "#a66bff"]},
}

const DEFAULT_EQUIPPED := {"outfit": "outfit_sam", "trail": "trail_none"}

const BOXES := {
	"box_bell": {"name": "BELL BOX", "price": 300, "color": "#ffc93c", "odds": {"common": 60, "rare": 28, "epic": 10, "legendary": 2}},
	"box_golden": {"name": "GOLDEN BOX", "price": 800, "color": "#ff8a3d", "odds": {"common": 0, "rare": 55, "epic": 35, "legendary": 10}},
}


static func item(id: String) -> Dictionary:
	return ITEMS.get(id, {})


static func rarity_color(rarity: String) -> Color:
	return Color(RARITY.get(rarity, RARITY["common"])["color"])


static func items_for_slot(slot: String) -> Array[String]:
	var ids: Array[String] = []
	for id: String in ITEMS:
		if ITEMS[id]["slot"] == slot:
			ids.append(id)
	ids.sort_custom(func(a: String, b: String) -> bool:
		var ra = RARITY_ORDER.find(ITEMS[a]["rarity"])
		var rb = RARITY_ORDER.find(ITEMS[b]["rarity"])
		if ra != rb:
			return ra < rb
		return int(ITEMS[a]["price"]) < int(ITEMS[b]["price"]))
	return ids


## Items that can drop from boxes or appear in the daily featured row (free defaults excluded).
static func shop_items() -> Array[String]:
	var ids: Array[String] = []
	for id: String in ITEMS:
		if int(ITEMS[id]["price"]) > 0:
			ids.append(id)
	ids.sort()
	return ids


static func roll_rarity(box_id: String, rng: RandomNumberGenerator) -> String:
	var odds: Dictionary = BOXES[box_id]["odds"]
	var total = 0
	for rarity: String in RARITY_ORDER:
		total += int(odds.get(rarity, 0))
	var roll = rng.randi_range(1, total)
	for rarity: String in RARITY_ORDER:
		roll -= int(odds.get(rarity, 0))
		if roll <= 0:
			return rarity
	return "common"


static func roll_box(box_id: String, rng: RandomNumberGenerator) -> String:
	var rarity = roll_rarity(box_id, rng)
	var pool: Array[String] = []
	for id in shop_items():
		if ITEMS[id]["rarity"] == rarity:
			pool.append(id)
	return pool[rng.randi_range(0, pool.size() - 1)]


## Every free outfit, owned by all profiles from the start.
static func free_items() -> Array[String]:
	var ids: Array[String] = []
	for id: String in ITEMS:
		if int(ITEMS[id]["price"]) == 0:
			ids.append(id)
	ids.sort()
	return ids


## Merges equipped items into the look dictionary consumed by the avatar builder.
## "shirt" carries the outfit's identity colour for markers, minimap and UI accents.
static func look_for(equipped: Dictionary) -> Dictionary:
	var outfit = item(equipped.get("outfit", DEFAULT_EQUIPPED["outfit"]))
	if outfit.is_empty() or outfit["slot"] != "outfit":
		outfit = ITEMS[DEFAULT_EQUIPPED["outfit"]]
	var trail = item(equipped.get("trail", "trail_none"))
	if trail.is_empty() or trail["slot"] != "trail":
		trail = ITEMS["trail_none"]
	return {
		"avatar": outfit["avatar"], "shirt": outfit["color"],
		"trail": trail.get("kind", ""), "trail_colors": trail.get("colors", []),
	}


## Bots wear the whole roster, premium outfits included, so the yard looks like a real lobby.
static func random_look(rng: RandomNumberGenerator) -> Dictionary:
	var outfits := items_for_slot("outfit")
	var trails := items_for_slot("trail")
	var equipped := {"outfit": outfits[rng.randi_range(0, outfits.size() - 1)], "trail": "trail_none"}
	if rng.randf() < 0.2:
		equipped["trail"] = trails[rng.randi_range(0, trails.size() - 1)]
	return look_for(equipped)