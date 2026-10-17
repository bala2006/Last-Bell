extends SceneTree
## Render the actual native avatars and cosmetic/protection paths for inspection.

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	root.get_node("Profile").suppress_save = true
	var stage := Node3D.new()
	root.add_child(stage)
	var environment := WorldEnvironment.new()
	var light := Environment.new()
	light.background_mode = Environment.BG_COLOR
	light.background_color = Color("#a8c9dc")
	light.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	light.ambient_light_color = Color.WHITE
	light.ambient_light_energy = 0.65
	environment.environment = light
	stage.add_child(environment)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -25, 0)
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	stage.add_child(sun)
	var floor_mesh := MeshInstance3D.new()
	floor_mesh.mesh = AssetLibrary.geometry("blocks", "colored_block_blue")
	floor_mesh.material_override = AssetLibrary.material("blocks", {})
	floor_mesh.scale = Vector3(15, 0.12, 10)
	var floor_bounds := floor_mesh.mesh.get_aabb()
	floor_mesh.position = -floor_bounds.get_center() * floor_mesh.scale
	floor_mesh.position.y = -floor_bounds.end.y * floor_mesh.scale.y
	stage.add_child(floor_mesh)
	var names := ["RUN", "TAG", "JUMP", "HURT", "PROTECTION", "GIANT", "SNEAK", "COSMETICS"]
	var catalog = load("res://src/data/catalog.gd")
	for index in names.size():
		var args := OS.get_cmdline_user_args()
		if "--no-avatars" in args: continue
		if args.size() > 0 and args[0].begins_with("--only=") and index != args[0].trim_prefix("--only=").to_int(): continue
		var avatar = load("res://src/characters/blocky_avatar.gd").new()
		stage.add_child(avatar)
		var look: Dictionary = catalog.look_for(catalog.DEFAULT_EQUIPPED, index % catalog.SKIN_TONES.size(), index % catalog.HAIR_COLORS.size())
		look["shirt"] = ["#52b6ce", "#ee684b", "#825ac7", "#e3af3e"][index % 4]
		if index == 7:
			look["hat"] = "crown"
			look["hat_color"] = "#ffc93c"
		avatar.build_look(look, null)
		avatar.position = Vector3((index % 4 - 1.5) * 3.1, 0, (index / 4 - 0.5) * 4.6)
		avatar.rotation.y = PI
		if index == 1: avatar.swing()
		if index == 3: avatar.hurt()
		if index == 4:
			avatar.set_protected(true)
			avatar.set_bubble(true)
		if index == 5: avatar.scale *= 1.6
		if index == 6: avatar.set_ghost(0.7)
		avatar.animate(0.08, 6.0 if index == 0 else 0.0, index != 2, false)
		var label := Label3D.new()
		label.text = names[index]
		label.position = Vector3(avatar.position.x, 3.9 if index == 5 else 2.6, avatar.position.z)
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.font_size = 54
		label.pixel_size = 0.006
		stage.add_child(label)
	var camera := Camera3D.new()
	stage.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 8.5
	camera.position = Vector3(0, 10, 14)
	camera.look_at(Vector3(0, 1.2, 0))
	camera.current = true
	await create_timer(0.8).timeout
	await RenderingServer.frame_post_draw
	var error := root.get_texture().get_image().save_png("res://.audit/graphics/after/characters.png")
	print("GALLERY_SAVED=", error == OK)
	stage.queue_free()
	await process_frame
	await process_frame
	AssetLibrary.clear_cache()
	load("res://src/characters/avatar_assets.gd").clear_cache()
	await process_frame
	quit(error)
