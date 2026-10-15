extends Node
## `--hud-capture=<dir>` starts a real match, layers several rules and a bell change, then
## saves gameplay screenshots for the desktop layout and the touch (mobile) layout.

var out_dir = "user://hud"


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--hud-capture="):
			out_dir = arg.trim_prefix("--hud-capture=")
	DirAccess.make_dir_recursive_absolute(out_dir)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _run() -> void:
	var g = get_parent()
	var touch_before = Settings.touch_mode
	var shots = [["desktop", 2, Vector2i(1600, 900)], ["mobile", 1, Vector2i(1600, 740)]]
	for shot in shots:
		Settings.touch_mode = shot[1]
		get_window().size = shot[2]
		await _frames(4)
		g.start_mode("quick", false, "schoolyard")
		while g.match_state.phase != g.MatchState.Phase.PLAYING:
			await _frames(1)
		await _frames(20)
		g.match_state.elapsed = 200.0
		g.player.protection = 0.0
		for rule in ["RED LIGHT", "FLOOR IS LAVA"]:
			g.pending_rule = rule
			g.pending_remove = ""
			g.ring_bell()
			await _frames(2)
		for id in range(5, 12):
			g.actors[id].protection = 0.0
			g.match_state.eliminate(id)
			g._eliminate_actor(g.actors[id])
		g.hazard_recovery = 0.0
		g.lava_level = 0.12
		g.props.set_lava_level(0.12, true)
		g.pending_rule = "DARKNESS"
		g.bell_timer = 4.0
		g.player.coins = 37
		g.hud.feed("Mika tagged Jun", Color("#ff7eb6"))
		g.hud.feed("+3 checkpoint", Color("#4ee6ff"))
		g.hud.announce("RED LIGHT!", "FREEZE! Moving now costs a point.", Color("#ff4d5e"), 3, "red_light")
		await _frames(30)
		await RenderingServer.frame_post_draw
		var path = out_dir.path_join("hud-%s.png" % shot[0])
		get_viewport().get_texture().get_image().save_png(path)
		print("HUD_CAPTURE ", path)
		if shot[0] == "desktop":
			g.set_physics_process(false)
			g.set_process(false)
			var bank: Vector3 = g.props.prize_bank.global_position
			g.camera.global_position = bank + Vector3(14, -6, 16)
			g.camera.look_at(bank + Vector3(0, -4, 0))
			g.camera.reset_physics_interpolation()
			g.hud.visible = false
			await _frames(6)
			await RenderingServer.frame_post_draw
			var wide = out_dir.path_join("hud-arena.png")
			get_viewport().get_texture().get_image().save_png(wide)
			print("HUD_CAPTURE ", wide)
			g.hud.visible = true
			g.set_physics_process(true)
			g.set_process(true)
		g.quit_to_menu()
		await _frames(10)
	Settings.touch_mode = touch_before
	get_tree().quit()
