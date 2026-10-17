extends SceneTree
## Identical cameras and 50-player scenes for repeatable before/after evidence.

var output := "res://.audit/graphics/before"
var only_arena := ""
var soft_ink := false
var quality := 1
const CAMERAS := {
	"schoolyard": [Vector3(14, 10, 28), Vector3(-13, 4, -10)],
	"office": [Vector3(25, 13, 14), Vector3(0, 6, -24)],
	"prison": [Vector3(24, 13, 22), Vector3(-8, 5, -24)],
	"stadium": [Vector3(31, 15, 26), Vector3(0, 4, -25)],
}

func material_census(node: Node, result: Dictionary) -> void:
	var mesh: Mesh
	if node is MeshInstance3D: mesh = node.mesh
	elif node is MultiMeshInstance3D and node.multimesh != null: mesh = node.multimesh.mesh
	if mesh != null and node.is_visible_in_tree():
		result["instances"] += 1
		for surface in mesh.get_surface_count():
			var material: Material = node.material_override
			if material == null:
				material = node.get_active_material(surface) if node is MeshInstance3D else mesh.surface_get_material(surface)
			if material != null: result["materials"][material.get_instance_id()] = true
	for child in node.get_children(): material_census(child, result)

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			output = arg.trim_prefix("--out=")
		elif arg.begins_with("--arena="):
			only_arena = arg.trim_prefix("--arena=")
		elif arg == "--soft-ink":
			soft_ink = true
		elif arg.begins_with("--quality="):
			quality = clampi(arg.trim_prefix("--quality=").to_int(), 0, 3)
	_run.call_deferred()

func _run() -> void:
	root.get_node("Profile").suppress_save = true
	var settings = root.get_node("Settings")
	settings.quality = quality
	settings.fps_limit = 0
	settings.touch_mode = 2
	settings.adaptive_frame_pacing = false
	settings.apply()
	DirAccess.make_dir_recursive_absolute(output)
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	while not game.arena_ready:
		await process_frame
	var rows: Array = []
	for arena: String in CAMERAS:
		if not only_arena.is_empty() and only_arena != arena: continue
		await game.start_mode("survival", false, arena)
		game.match_seed = 90210
		game._start_match(false)
		game.set_physics_process(false)
		game.set_process(false)
		game.menu.hide_all()
		game.hud.visible = false
		game.touch.visible = false
		game.camera.global_position = CAMERAS[arena][0]
		game.camera.look_at(CAMERAS[arena][1])
		game.camera.reset_physics_interpolation()
		game.cam._update_actor_visuals()
		if soft_ink:
			game.ink_pass.material_override.set_shader_parameter("normal_strength", 0.35)
		await create_timer(0.7).timeout
		await RenderingServer.frame_post_draw
		var error = root.get_texture().get_image().save_png(output.path_join(arena + ".png"))
		var census := {"instances": 0, "materials": {}}
		material_census(game, census)
		rows.append({"arena": arena, "saved": error == OK, "players": game.match_count,
			"quality": quality, "renderer": RenderingServer.get_current_rendering_method(),
			"scene_visible_mesh_instances": census["instances"], "unique_materials": census["materials"].size(),
			"draw_calls": Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			"rendered_objects": Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
			"rendered_primitives": Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
			"static_memory_mb": Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
			"arena_timings_ms": game.arena_timings.duplicate()})
		print("GRAPHICS_CAPTURE ", arena, " ", error)
	FileAccess.open(output.path_join("captures.json"), FileAccess.WRITE).store_string(JSON.stringify(rows, "\t"))
	game.free()
	await process_frame
	quit()
