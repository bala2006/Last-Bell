extends RefCounted
## Cosmetic catalog for the Recess Shop. Everything is bought with in-game Bells
## earned by playing; there is no real-money store in this build.

const SLOTS := ["outfit", "hat", "pack", "trail"]
const SLOT_NAMES := {"outfit": "OUTFITS", "hat": "HATS", "pack": "BACKPACKS", "trail": "TRAILS"}
const RARITY_ORDER := ["common", "rare", "epic", "legendary"]
const RARITY := {
	"common": {"name": "COMMON", "color": "#9fb3c8", "refund": 40},
	"rare": {"name": "RARE", "color": "#4aa3ff", "refund": 100},
	"epic": {"name": "EPIC", "color": "#b26bff", "refund": 250},
	"legendary": {"name": "LEGENDARY", "color": "#ffb52e", "refund": 600},
}

const SKIN_TONES := ["#f1c27d", "#ffdbac", "#e0ac69", "#c68642", "#8d5524", "#5c3a21"]
const HAIR_COLORS := ["#3b2a1a", "#1c1c1c", "#e0b040", "#b5452b", "#7a4f2a", "#d9d9e6", "#ff7eb6", "#4aa3ff"]

const ITEMS := {
	# Outfits: shirt / pants / accent band / chest emblem.
	"outfit_teal": {"slot": "outfit", "name": "Recess Teal", "rarity": "common", "price": 0, "shirt": "#2fb6a3", "pants": "#30407a", "accent": "", "emblem": ""},
	"outfit_varsity": {"slot": "outfit", "name": "Varsity Red", "rarity": "common", "price": 160, "shirt": "#d94845", "pants": "#2b2b40", "accent": "#f4f1e8", "emblem": ""},
	"outfit_sky": {"slot": "outfit", "name": "Sky Day", "rarity": "common", "price": 160, "shirt": "#5aa9ff", "pants": "#34406e", "accent": "#ffd166", "emblem": ""},
	"outfit_lime": {"slot": "outfit", "name": "Lime Sprout", "rarity": "common", "price": 160, "shirt": "#8bd346", "pants": "#3a2d1f", "accent": "", "emblem": "star"},
	"outfit_sunset": {"slot": "outfit", "name": "Sunset Hoodie", "rarity": "rare", "price": 420, "shirt": "#ff8a3d", "pants": "#5b2a86", "accent": "#ffd166", "emblem": "star"},
	"outfit_crown_red": {"slot": "outfit", "name": "Crown Captain", "rarity": "rare", "price": 460, "shirt": "#d94845", "pants": "#263043", "accent": "#ffffff", "emblem": "crown"},
	"outfit_midnight": {"slot": "outfit", "name": "Midnight Bolt", "rarity": "rare", "price": 420, "shirt": "#263b6b", "pants": "#1b1f2e", "accent": "#4ee6ff", "emblem": "bolt"},
	"outfit_bubblegum": {"slot": "outfit", "name": "Bubblegum", "rarity": "rare", "price": 440, "shirt": "#ff7eb6", "pants": "#6b3fa0", "accent": "#ffffff", "emblem": "heart"},
	"outfit_galaxy": {"slot": "outfit", "name": "Galaxy Jumper", "rarity": "epic", "price": 950, "shirt": "#3b2a7a", "pants": "#151530", "accent": "#b26bff", "emblem": "star"},
	"outfit_lava": {"slot": "outfit", "name": "Lava Runner", "rarity": "epic", "price": 980, "shirt": "#ff5a1f", "pants": "#3a1210", "accent": "#ffd166", "emblem": "bolt"},
	"outfit_frost": {"slot": "outfit", "name": "Frost Byte", "rarity": "epic", "price": 950, "shirt": "#bfeaff", "pants": "#4060a0", "accent": "#ffffff", "emblem": "star"},
	"outfit_golden": {"slot": "outfit", "name": "Golden Ticket", "rarity": "legendary", "price": 2200, "shirt": "#ffc93c", "pants": "#7a4b12", "accent": "#fff3b0", "emblem": "crown"},
	"outfit_principal": {"slot": "outfit", "name": "The Principal", "rarity": "legendary", "price": 2400, "shirt": "#2c2c3a", "pants": "#1a1a24", "accent": "#ffc93c", "emblem": "bell"},
	# Hats
	"hat_none": {"slot": "hat", "name": "No Hat", "rarity": "common", "price": 0, "kind": "", "color": "#ffffff"},
	"hat_cap_blue": {"slot": "hat", "name": "Blue Cap", "rarity": "common", "price": 180, "kind": "cap", "color": "#3d8bff"},
	"hat_beanie_yellow": {"slot": "hat", "name": "Sunny Beanie", "rarity": "common", "price": 180, "kind": "beanie", "color": "#ffc93c"},
	"hat_beanie_blue": {"slot": "hat", "name": "Ocean Beanie", "rarity": "common", "price": 180, "kind": "beanie", "color": "#3a6fd8"},
	"hat_cap_red": {"slot": "hat", "name": "Crown Cap", "rarity": "rare", "price": 380, "kind": "crown_cap", "color": "#e04848"},
	"hat_headphones": {"slot": "hat", "name": "Beat Phones", "rarity": "rare", "price": 400, "kind": "headphones", "color": "#ff4d5e"},
	"hat_propeller": {"slot": "hat", "name": "Propeller", "rarity": "rare", "price": 420, "kind": "propeller", "color": "#4ee6ff"},
	"hat_bunny": {"slot": "hat", "name": "Bunny Ears", "rarity": "epic", "price": 820, "kind": "bunny", "color": "#ffffff"},
	"hat_cat": {"slot": "hat", "name": "Cat Ears", "rarity": "epic", "price": 800, "kind": "cat", "color": "#2b2b30"},
	"hat_wizard": {"slot": "hat", "name": "Detention Wizard", "rarity": "epic", "price": 900, "kind": "wizard", "color": "#5b3fd0"},
	"hat_cone": {"slot": "hat", "name": "Cone Head", "rarity": "epic", "price": 860, "kind": "cone", "color": "#ff7a1a"},
	"hat_crown": {"slot": "hat", "name": "Recess Crown", "rarity": "legendary", "price": 2000, "kind": "crown", "color": "#ffc93c"},
	"hat_halo": {"slot": "hat", "name": "Hall Monitor Halo", "rarity": "legendary", "price": 2200, "kind": "halo", "color": "#fff3a0"},
	# Backpacks
	"pack_none": {"slot": "pack", "name": "No Backpack", "rarity": "common", "price": 0, "kind": "", "color": "#ffffff"},
	"pack_school": {"slot": "pack", "name": "School Bag", "rarity": "common", "price": 200, "kind": "bag", "color": "#26324f"},
	"pack_red": {"slot": "pack", "name": "Cherry Bag", "rarity": "common", "price": 200, "kind": "bag", "color": "#d94845"},
	"pack_turtle": {"slot": "pack", "name": "Turtle Shell", "rarity": "rare", "price": 460, "kind": "turtle", "color": "#4f9a3a"},
	"pack_jetpack": {"slot": "pack", "name": "Toy Jetpack", "rarity": "epic", "price": 1000, "kind": "jetpack", "color": "#c9d6e3"},
	"pack_wings": {"slot": "pack", "name": "Paper Wings", "rarity": "epic", "price": 1100, "kind": "wings", "color": "#fffaf0"},
	"pack_bell": {"slot": "pack", "name": "Last Bell", "rarity": "legendary", "price": 2400, "kind": "bell", "color": "#ffc93c"},
	# Trails
	"trail_none": {"slot": "trail", "name": "No Trail", "rarity": "common", "price": 0, "kind": "", "colors": []},
	"trail_dust": {"slot": "trail", "name": "Chalk Dust", "rarity": "common", "price": 160, "kind": "dust", "colors": ["#ffffff", "#e8e0d0"]},
	"trail_leaves": {"slot": "trail", "name": "Leaf Kick", "rarity": "rare", "price": 400, "kind": "leaves", "colors": ["#7dc24b", "#d9a43a"]},
	"trail_bubbles": {"slot": "trail", "name": "Bubbles", "rarity": "rare", "price": 420, "kind": "bubbles", "colors": ["#9be7ff", "#ffffff"]},
	"trail_sparkle": {"slot": "trail", "name": "Gold Sparkle", "rarity": "epic", "price": 920, "kind": "sparkle", "colors": ["#fff3a0", "#ffc93c"]},
	"trail_fire": {"slot": "trail", "name": "Hot Feet", "rarity": "epic", "price": 950, "kind": "fire", "colors": ["#ffd166", "#ff4d1a"]},
	"trail_rainbow": {"slot": "trail", "name": "Rainbow Run", "rarity": "legendary", "price": 2200, "kind": "rainbow", "colors": ["#ff4d5e", "#ffc93c", "#3ddc84", "#4ea8ff", "#a66bff"]},
}

const DEFAULT_EQUIPPED := {"outfit": "outfit_teal", "hat": "hat_none", "pack": "pack_none", "trail": "trail_none"}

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


## Merges equipped items into the look dictionary consumed by the avatar builder.
static func look_for(equipped: Dictionary, skin := 0, hair := 0) -> Dictionary:
	var outfit = item(equipped.get("outfit", "outfit_teal"))
	if outfit.is_empty():
		outfit = ITEMS["outfit_teal"]
	var hat = item(equipped.get("hat", "hat_none"))
	var pack = item(equipped.get("pack", "pack_none"))
	var trail = item(equipped.get("trail", "trail_none"))
	return {
		"shirt": outfit["shirt"], "pants": outfit["pants"], "accent": outfit["accent"], "emblem": outfit["emblem"],
		"skin": SKIN_TONES[clampi(skin, 0, SKIN_TONES.size() - 1)],
		"hair": HAIR_COLORS[clampi(hair, 0, HAIR_COLORS.size() - 1)],
		"hat": hat.get("kind", ""), "hat_color": hat.get("color", "#ffffff"),
		"pack": pack.get("kind", ""), "pack_color": pack.get("color", "#ffffff"),
		"trail": trail.get("kind", ""), "trail_colors": trail.get("colors", []),
	}


## Bots get varied, catalogue-consistent looks so the yard reads like a real lobby.
static func random_look(rng: RandomNumberGenerator) -> Dictionary:
	var equipped = {}
	for slot: String in SLOTS:
		var ids = items_for_slot(slot)
		var chance = 1.0 if slot == "outfit" else (0.55 if slot == "hat" else (0.35 if slot == "pack" else 0.0))
		equipped[slot] = ids[rng.randi_range(0, ids.size() - 1)] if rng.randf() < chance else DEFAULT_EQUIPPED[slot]
	var look = look_for(equipped, rng.randi_range(0, SKIN_TONES.size() - 1), rng.randi_range(0, 5))
	if rng.randf() < 0.6:
		look["shirt"] = Color.from_hsv(rng.randf(), rng.randf_range(0.45, 0.75), rng.randf_range(0.7, 0.95)).to_html(false)
	return look
