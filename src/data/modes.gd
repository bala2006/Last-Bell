extends RefCounted
## Playable modes. Time-based balance values are authored for 10 minutes and
## scaled to each mode's duration so shorter matches keep the same pacing arc.

const ORDER := ["survival", "quick", "practice"]
const MODES := {
	"survival": {"name": "SURVIVAL RECESS", "short": "SURVIVAL", "players": 50, "duration": 600.0, "ranked": true, "color": "#ffc93c", "icon": "crown", "coins": 36, "desc": "50 players. 10 minutes. Last one standing wins."},
	"quick": {"name": "QUICK RECESS", "short": "QUICK", "players": 20, "duration": 240.0, "ranked": true, "color": "#4ee6ff", "icon": "timer", "coins": 22, "desc": "20 players. 4 minutes. Faster rules, faster ring."},
	"practice": {"name": "TRAINING YARD", "short": "TRAINING", "players": 12, "duration": 0.0, "ranked": false, "color": "#3ddc84", "icon": "flag", "coins": 20, "desc": "No timer, no rank. Press B to ring the bell and try every rule."},
}


static func get_mode(id: String) -> Dictionary:
	return MODES.get(id, MODES["survival"])
