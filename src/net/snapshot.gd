extends LastBellSnapshot
## Logic is compiled from native/spec/snapshot.gd.
const Actor = preload("res://src/game/actor.gd")
const Rules = preload("res://src/data/rules.gd")
const HEADER := 53
const PER_ACTOR := 22
const PER_CHECKPOINT := 7
const LOCAL_STATS := 21
const PENALTIES := ["", "TAGGED!", "MOVED ON RED LIGHT!", "TOUCHED THE LAVA!", "OUTSIDE THE RECESS RING!", "FELL OUT OF THE YARD!", "STILL IT AT ZERO!"]
