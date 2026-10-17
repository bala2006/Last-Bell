extends RefCounted
## Bell rules. TAG is always active; the others rotate in on each bell.

const ORDER := ["TAG", "RED LIGHT", "GIANT", "ICE FLOOR", "DARKNESS"]
const RULES := {
	"TAG": {"short": "TAG", "color": "#ffc93c", "icon": "tag", "desc": "Pass IT before the timer hits zero!", "tip": "Passing never resets the clock. Whoever is IT at zero is OUT."},
	"RED LIGHT": {"short": "RED LIGHT", "color": "#ff4d5e", "icon": "red_light", "desc": "Freeze when the light turns red!", "tip": "Amber means stop soon. Moving on red costs a point."},
	"GIANT": {"short": "GIANT", "color": "#b693ff", "icon": "giant", "desc": "Someone is HUGE. Huge knockback.", "tip": "Giants are slow. Use DASH to stay away."},
	"ICE FLOOR": {"short": "ICE", "color": "#8fdcff", "icon": "ice", "desc": "Everything is slippery!", "tip": "Start turning early. Knockback slides further."},
	"DARKNESS": {"short": "DARK", "color": "#8f97ff", "icon": "darkness", "desc": "Lights out. Follow the glow.", "tip": "Bells and checkpoints still glow."},
}


static func info(rule: String) -> Dictionary:
	return RULES.get(rule, {"short": rule, "color": "#ffffff", "icon": "bell", "desc": "", "tip": ""})


static func color(rule: String) -> Color:
	return Color(info(rule)["color"])
