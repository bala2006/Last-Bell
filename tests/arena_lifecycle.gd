extends SceneTree
## Revisit all arenas after warming their shared caches; memory must settle.

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	root.get_node("Profile").suppress_save = true
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	while not game.arena_ready: await process_frame
	game.set_process(false)
	game.set_physics_process(false)
	var counts := {}
	var memory: Array[float] = []
	var failures := 0
	for cycle in 3:
		for arena in ["schoolyard", "office", "prison", "stadium"]:
			await game.load_arena(arena)
			await process_frame
			await process_frame
			var nodes: int = game.world.find_children("*", "Node", true, false).size() + game.props.find_children("*", "Node", true, false).size()
			if cycle == 0: counts[arena] = nodes
			elif counts[arena] != nodes: failures += 1
		memory.append(Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0)
	var growth := memory[2] - memory[1]
	if growth > 4.0: failures += 1
	print("GRAPHICS_LIFECYCLE memory_mb=", memory, " warm_growth_mb=", growth, " node_counts=", counts)
	game.queue_free()
	await process_frame
	await process_frame
	print("GRAPHICS_FAILURES=", failures)
	quit(0 if failures == 0 else 1)
