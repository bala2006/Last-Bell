extends SceneTree

func _initialize() -> void:
	if not ClassDB.class_exists("LastBellActor"):
		push_error("Native extension did not load")
		quit(1)
		return
	var actor = ClassDB.instantiate("LastBellActor")
	actor.combo = 9
	assert(actor.combo_multiplier() == 4)
	actor.reset_match_state()
	assert(actor.combo == 0 and actor.protection == 2.0)
	var state = ClassDB.instantiate("LastBellMatchState")
	state.start(3, 240.0)
	assert(state.alive_count() == 3)
	assert(not state.collect_checkpoint(1))
	state.penalize(1)
	assert(state.scores[1] == 14)
	assert(state.collect_checkpoint(1))
	assert(state.scores[1] == 15)
	print("NATIVE_SMOKE_PASSED")
	quit(0)
