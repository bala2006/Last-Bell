extends LastBellPowerSystem
## Active powers for players and bots: activation rules, timers, effects and bot heuristics.

const Powers = preload("res://src/data/powers.gd")
const Actor = preload("res://src/game/actor.gd")



## Lightweight bot decisions, re-evaluated a few times per second.

func _init(game: Node3D) -> void:
	g = game
