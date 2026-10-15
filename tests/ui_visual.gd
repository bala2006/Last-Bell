extends SceneTree
## Render the actual screens in a separate process, leaving the editor preview alone.

var failures = 0
var captures: Array[Dictionary] = []
var suffix = "-phone" if "--phone" in OS.get_cmdline_user_args() else ""

func _initialize() -> void:
	_run.call_deferred()

func _capture(g: Node3D, id: String) -> void:
	for i in 24:
		await process_frame
	await RenderingServer.frame_post_draw
	var path = "res://.audit/ui-redesign/visual/" + id + suffix + ".png"
	var error = g.get_viewport().get_texture().get_image().save_png(path)
	var bounds = g.get_viewport().get_visible_rect()
	var outside: Array[String] = []
	for node in g.menu.root.find_children("*", "Button", true, false):
		if node.is_visible_in_tree() and not _inside_scroll(node) and not bounds.grow(2).encloses(node.get_global_rect()):
			outside.append(str(node.get_path()))
	var ok = error == OK and outside.is_empty()
	if not ok:
		failures += 1
	captures.append({"name": id, "saved": error == OK, "outside": outside})
	print("UI_VISUAL ", id, ": ", "PASS" if ok else "FAIL", " ", outside)

func _inside_scroll(node: Node) -> bool:
	var parent = node.get_parent()
	while parent != null:
		if parent is ScrollContainer:
			return true
		parent = parent.get_parent()
	return false

func _press(screen: Control, text: String) -> void:
	for button in screen.find_children("*", "Button", true, false):
		if button.text == text:
			if button.toggle_mode:
				button.button_pressed = not button.button_pressed
			button.pressed.emit()
			return
	failures += 1
	push_error("Missing UI button: " + text)

func _run() -> void:
	root.get_node("Profile").suppress_save = true
	DirAccess.make_dir_recursive_absolute("res://.audit/ui-redesign/visual")
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	while not g.arena_ready:
		await process_frame
	for id in ["home", "play", "shop", "locker", "ranks", "missions", "settings"]:
		g.menu.show_screen(id)
		await _capture(g, id)
	for spec in [["shop", 6], ["locker", 6], ["settings", 4]]:
		g.menu.show_screen(spec[0])
		var screen: Control = g.menu.screens[spec[0]]
		for tab in range(1, spec[1]):
			_press(screen, screen.TABS[tab])
			await _capture(g, "%s-tab-%d" % [spec[0], tab])
	g.menu.show_screen("play")
	_press(g.menu.screens["play"], "Network options")
	await _capture(g, "play-network-options")
	g.menu.show_screen("ranks")
	_press(g.menu.screens["ranks"], "Rank tiers")
	await _capture(g, "rank-tiers")
	g.menu.show_screen("shop")
	var shop: Control = g.menu.screens["shop"]
	_press(shop, "FEATURED")
	shop._grid.get_child(0).pressed.emit()
	await _capture(g, "shop-selection")
	g.menu.show_screen("lobby", {"code": "LB1-192.168.1.100-24567", "names": PackedStringArray(["MICA", "LONG PLAYER NAME"]), "capacity": 50, "host": true})
	await _capture(g, "lobby")
	await g.start_mode("survival", false, "schoolyard")
	g.set_physics_process(false)
	g.set_process(false)
	g.match_state.phase = g.MatchState.Phase.PLAYING
	g.hud.update(0.0)
	g.menu.show_screen("pause")
	await _capture(g, "pause")
	g.menu.show_standings()
	await _capture(g, "standings")
	g.rules.assign(["TAG", "RED LIGHT", "FLOOR IS LAVA", "GIANT", "ICE FLOOR", "DARKNESS"])
	g.menu.show_screen("pause")
	await _capture(g, "pause-six-rules")
	g.rules.assign(["TAG"])
	g.menu.hide_all()
	root.get_node("Settings").touch_mode = 1
	g.touch.set_active(true)
	g.hud.reset()
	for i in 20:
		g.hud.update(1.0 / 60.0)
		await process_frame
	await _capture(g, "touch")
	g.player.coins = 40
	g.player.last_penalty = "STILL IT AT ZERO!"
	g.match_state.eliminate(0)
	g._eliminate_actor(g.player)
	g.leave_after_elimination()
	await create_timer(3.0).timeout
	await _capture(g, "results")
	var file = FileAccess.open("res://.audit/ui-redesign/visual/results" + suffix + ".json", FileAccess.WRITE)
	file.store_string(JSON.stringify({"captures": captures, "failures": failures}, "\t"))
	print("UI_VISUAL_FAILURES=", failures)
	g.queue_free()
	await process_frame
	quit(0 if failures == 0 else 1)
