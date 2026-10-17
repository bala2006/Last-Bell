extends LastBellSnapshot
## Logic is compiled from native/spec/snapshot.gd.
const Actor = preload("res://src/game/actor.gd")
const Rules = preload("res://src/data/rules.gd")
const WIRE_VERSION := 0x4c420002
const HEADER := 51
const PER_ACTOR := 22
const PER_CHECKPOINT := 7
const LOCAL_STATS := 19
const PENALTIES := ["", "TAGGED!", "MOVED ON RED LIGHT!", "OUTSIDE THE RECESS RING!", "FELL OUT OF THE YARD!", "STILL IT AT ZERO!"]
