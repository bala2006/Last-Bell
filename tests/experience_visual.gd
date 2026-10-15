extends SceneTree

var failures = 0
var captures: Array[Dictionary] = []


func _initialize() -> void:
	_run.call_deferred()


func _capture(g: Node3D, name: String) -> void:
	for i in 20:
		g.hud.update(1.0 / 60.0)
		await process_frame
	await RenderingServer.frame_post_draw
	var path = "res://.audit/experience-package/visual/" + name + ".png"
	var error = g.get_viewport().get_texture().get_image().save_png(path)
	var inside = true
	var bounds = g.get_viewport().get_visible_rect()
	for panel in [g.hud._status_card, g.hud._rules_panel, g.hud._objective, g.hud._eliminated]:
		if panel.is_visible_in_tree():
			inside = inside and bounds.grow(1.0).encloses(panel.get_global_rect())
	captures.append({"name": name, "saved": error == OK, "panels_inside_viewport": inside, "elimination_size": g.hud._eliminated.size, "elimination_minimum": g.hud._eliminated.get_combined_minimum_size(), "elimination_rect": g.hud._eliminated.get_global_rect()})
	if error != OK or not inside:
		failures += 1
	print("VISUAL ", name, ": ", "PASS" if error == OK and inside else "FAIL")


func _run() -> void:
	root.get_node("Profile").suppress_save = true
	DirAccess.make_dir_recursive_absolute("res://.audit/experience-package/visual")
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	while not g.arena_ready:
		await process_frame
	for mode in [[2, "desktop"], [1, "touch"]]:
		root.get_node("Settings").touch_mode = mode[0]
		await g.start_mode("survival", false, "schoolyard")
		g.set_physics_process(false)
		g.set_process(false)
		g.match_state.phase = g.MatchState.Phase.PLAYING
		g.menu.hide_all()
		g.player.protection = 0.0
		g.it_ids.clear()
		g._set_it(8, -1, false)
		g.actors[8].body.global_position = g.player.body.global_position + Vector3(20, 0, 0)
		g.hud.reset()
		g.hud.update(0.0)
		await _capture(g, "opening-" + mode[1])
		g.rules.assign(["TAG", "RED LIGHT", "FLOOR IS LAVA"])
		g.red_light = false
		g.red_timer = 0.5
		g.hazard_recovery = 0.0
		g.hud.refresh_rules()
		g.hud.update(0.0)
		await _capture(g, "warning-" + mode[1])
		g.player.coins = 40
		g.player.last_penalty = "STILL IT AT ZERO!"
		g.match_state.eliminate(0)
		g._eliminate_actor(g.player)
		g.hud.update(0.0)
		await _capture(g, "elimination-" + mode[1])
		g.leave_after_elimination()
		if g.menu.screens["results"]._again.disabled:
			failures += 1
		await create_timer(2.5).timeout
		await _capture(g, "results-" + mode[1])
	var file = FileAccess.open("res://.audit/experience-package/visual/results.json", FileAccess.WRITE)
	file.store_string(JSON.stringify({"captures": captures, "failures": failures}, "\t"))
	file.close()
	print("VISUAL_FAILURES=", failures)
	g.queue_free()
	await process_frame
	quit(0 if failures == 0 else 1)
