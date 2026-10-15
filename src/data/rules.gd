extends RefCounted
## Bell rules. TAG is always active; the others rotate in on each bell.

const ORDER := ["TAG", "RED LIGHT", "FLOOR IS LAVA", "GIANT", "ICE FLOOR", "DARKNESS"]
const RULES := {
	"TAG": {"short": "TAG", "color": "#ffc93c", "icon": "tag", "desc": "Pass IT before the timer hits zero!", "tip": "Passing never resets the clock. Whoever is IT at zero is OUT."},
	"RED LIGHT": {"short": "RED LIGHT", "color": "#ff4d5e", "icon": "red_light", "desc": "Freeze when the light turns red!", "tip": "Amber means stop soon. Moving on red costs a point."},
	"FLOOR IS LAVA": {"short": "LAVA", "color": "#ff7b2e", "icon": "lava", "desc": "Get off the ground. Climb anything!", "tip": "Benches, roofs, crates and the slide are safe.", "conflicts": ["ICE FLOOR"]},
	"HOT POTATO": {"short": "POTATO", "color": "#f7b32b", "icon": "potato", "desc": "Pass the glowing block before it pops!", "tip": "Aim at someone close and press PASS."},
	"GIANT": {"short": "GIANT", "color": "#b693ff", "icon": "giant", "desc": "Someone is HUGE. Huge knockback.", "tip": "Giants are slow. Use DASH to stay away."},
	"ICE FLOOR": {"short": "ICE", "color": "#8fdcff", "icon": "ice", "desc": "Everything is slippery!", "tip": "Start turning early. Knockback slides further.", "conflicts": ["FLOOR IS LAVA"]},
	"DARKNESS": {"short": "DARK", "color": "#8f97ff", "icon": "darkness", "desc": "Lights out. Follow the glow.", "tip": "Bells and checkpoints still glow."},
}


static func info(rule: String) -> Dictionary:
	return RULES.get(rule, {"short": rule, "color": "#ffffff", "icon": "bell", "desc": "", "tip": ""})


static func color(rule: String) -> Color:
	return Color(info(rule)["color"])
