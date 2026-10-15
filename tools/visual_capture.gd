extends Node

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	var game = get_parent()
	await game.load_arena("schoolyard")
	Settings.quality = 1
	Settings.dynamic_resolution = false
	Settings.apply()
	game.apply_quality()
	game.set_physics_process(false)
	game.set_process(false)
	var props_script = game.props.get_script()
	game.props.free()
	game.props = props_script.new()
	game.add_child(game.props)
	game.props.build(game)
	game.props.update(0.0)
	_freeze_materials(game)
	for actor in game.actors:
		actor.body.visible = false
	game.menu.hide_all()
	game.hud.visible = false
	game.touch.visible = false
	game.camera.position = Vector3(14, 8, 27)
	game.camera.look_at(Vector3(-2, 2, -8))
	game.camera.reset_physics_interpolation()
	await get_tree().create_timer(0.6).timeout
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var path = "user://visual.png"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture="):
			path = arg.trim_prefix("--capture=")
	game.get_viewport().get_texture().get_image().save_png(path)
	print("VISUAL_CAPTURE ", path)
	get_tree().quit()

func _freeze_materials(node: Node) -> void:
	if node is GeometryInstance3D:
		var materials: Array = [node.material_override]
		var mesh = node.mesh if node is MeshInstance3D else node.multimesh.mesh if node is MultiMeshInstance3D else null
		if mesh != null:
			for i in mesh.get_surface_count():
				materials.append(mesh.surface_get_material(i))
		for material in materials:
			if material is ShaderMaterial and material.shader != null:
				var shader = Shader.new()
				shader.code = material.shader.code.replace("TIME", "0.0")
				material.shader = shader
	for child in node.get_children():
		_freeze_materials(child)
