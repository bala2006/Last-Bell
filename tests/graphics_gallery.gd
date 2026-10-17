extends SceneTree
## Renders realistic characters for review and bakes shop portraits.
##   godot --path . --resolution 1600x900 --script res://tests/graphics_gallery.gd
##   godot --path . --resolution 512x512 --script res://tests/graphics_gallery.gd -- --portraits

const Human = preload("res://src/characters/human_avatar.gd")

var _stage: Node3D
var _camera: Camera3D

func _initialize() -> void:
	_run.call_deferred()

func _light_stage(transparent: bool) -> void:
	_stage = Node3D.new()
	root.add_child(_stage)
	var environment := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR if transparent else Environment.BG_COLOR
	env.background_color = Color("#3a4250")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#c8d4e6")
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	environment.environment = env
	_stage.add_child(environment)
	for spec in [[Vector3(-28, -35, 0), 1.6, Color("#fff1de"), true], [Vector3(-12, 140, 0), 0.7, Color("#bcd2ff"), false], [Vector3(-5, 200, 0), 0.9, Color("#ffffff"), false]]:
		var light := DirectionalLight3D.new()
		light.rotation_degrees = spec[0]
		light.light_energy = spec[1]
		light.light_color = spec[2]
		light.shadow_enabled = spec[3]
		_stage.add_child(light)
	_camera = Camera3D.new()
	_stage.add_child(_camera)
	_camera.current = true

func _human(avatar: String, at: Vector3) -> Node3D:
	var human = Human.new()
	_stage.add_child(human)
	human.build_look({"avatar": avatar, "shirt": "#ffffff"}, null)
	human.position = at
	human.rotation.y = 0.0
	return human

func _run() -> void:
	root.get_node("Profile").suppress_save = true
	var portraits := "--portraits" in OS.get_cmdline_user_args()
	root.transparent_bg = portraits
	_light_stage(portraits)
	var roster: PackedStringArray = LastBellHuman.roster()
	if portraits:
		var failures := 0
		_camera.fov = 22.0
		# The first pass warms shader compilation; its frame is discarded.
		var queue: Array = [roster[0]]
		queue.append_array(roster)
		for index in queue.size():
			var avatar: String = queue[index]
			var human = _human(avatar, Vector3.ZERO)
			human.rotation.y = PI + 0.35
			for i in (30 if index == 0 else 6):
				human.animate(1.0 / 30.0, 0.0, true, false)
				await process_frame
			var head: float = human.get_height()
			_camera.position = Vector3(0.0, head - 0.2, 2.15)
			_camera.look_at(Vector3(0.0, head - 0.32, 0.0))
			await RenderingServer.frame_post_draw
			var image := root.get_texture().get_image()
			image.resize(256, 256, Image.INTERPOLATE_LANCZOS)
			if index > 0 and image.save_png("res://assets/game/humans/%s/portrait.png" % avatar) != OK: failures += 1
			human.free()
		print("PORTRAITS=", roster.size(), " PORTRAIT_FAILURES=", failures)
		quit(failures)
		return
	var poses := ["RUN", "TAG", "JUMP", "HURT", "PROTECTION", "GIANT", "SNEAK", "TRAIL"]
	var humans: Array = []
	for index in poses.size():
		var human = _human(roster[index * 3 % roster.size()], Vector3((index % 4 - 1.5) * 2.2, 0, (index / 4) * -3.4))
		human.rotation.y = PI * 1.15
		humans.append(human)
		if index == 4:
			human.set_protected(true)
			human.set_bubble(true)
		if index == 5: human.scale *= 1.6
		if index == 6: human.set_ghost(0.6)
		var label := Label3D.new()
		label.text = poses[index]
		label.position = human.position + Vector3(0, 2.9 if index == 5 else 2.15, 0)
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.font_size = 48
		label.pixel_size = 0.005
		_stage.add_child(label)
	for frame in 24:
		for index in humans.size():
			var human = humans[index]
			if frame == 10 and index == 1: human.swing()
			if frame == 10 and index == 3: human.hurt()
			human.animate(1.0 / 30.0, 6.5 if index in [0, 7] else 0.0, index != 2, false)
		await process_frame
	_camera.fov = 40.0
	_camera.position = Vector3(0, 3.2, 7.5)
	_camera.look_at(Vector3(0, 1.0, -1.6))
	await create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("res://.audit/graphics/after")
	var error := root.get_texture().get_image().save_png("res://.audit/graphics/after/characters.png")
	print("GALLERY_SAVED=", error == OK)
	_stage.queue_free()
	await process_frame
	quit(error)
