extends SceneTree

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var fx = load("res://src/game/fx.gd").new()
	root.add_child(fx)
	fx.budget = 0.5
	for i in 100: fx.poof(Vector3.ZERO, Color.WHITE, 100)
	var passed: bool = fx._poof_pool.size() == 8
	await create_timer(0.8).timeout
	fx.queue_free()
	await process_frame
	print("GRAPHICS_FAILURES=", 0 if passed else 1)
	quit(0 if passed else 1)
