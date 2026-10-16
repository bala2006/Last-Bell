extends LastBellSimulation
## LAST BELL: a party royale where every bell stacks a new rule, played across four arenas.
## This node owns the world, actors and match loop; rendering, AI, powers, pickups,
## camera, HUD and menus live in their own modules under res://src.

const Tex = preload("res://src/world/voxel_textures.gd")
const Materials = preload("res://src/world/material_library.gd")
const ArenaArt = preload("res://src/world/arena_art.gd")
const ArenaProps = preload("res://src/world/arena_props.gd")
const SkyEnvironment = preload("res://src/world/sky_environment.gd")
var ink_pass: MeshInstance3D
const VoxelWorld = preload("res://src/world/voxel_world.gd")
const Arenas = preload("res://src/data/arenas.gd")
const Navigation = preload("res://src/world/schoolyard_navigation.gd")
const Avatar = preload("res://src/characters/blocky_avatar.gd")
const Actor = preload("res://src/game/actor.gd")
const MatchState = preload("res://src/game/match_state.gd")
const Balance = preload("res://src/game/match_balance.gd")
const BotBrain = preload("res://src/game/bot_brain.gd")
const PowerSystem = preload("res://src/game/power_system.gd")
const Pickups = preload("res://src/game/pickups.gd")
const CameraRig = preload("res://src/game/camera_rig.gd")
const Fx = preload("res://src/game/fx.gd")
const MatchNetwork = preload("res://src/net/match_network.gd")
const Snapshot = preload("res://src/net/snapshot.gd")
const Rules = preload("res://src/data/rules.gd")
const Modes = preload("res://src/data/modes.gd")
const Catalog = preload("res://src/data/catalog.gd")
const Powers = preload("res://src/data/powers.gd")
const UiKit = preload("res://src/ui/ui_kit.gd")
const Hud = preload("res://src/ui/hud.gd")
const TouchControls = preload("res://src/ui/touch_controls.gd")
const MenuController = preload("res://src/ui/menu_controller.gd")

const GRAVITY = 26.0
const JUMP_VELOCITY = 9.4
const RUN_SPEED = 7.2
const MAX_MODIFIERS = 3
const COUNTDOWN = 3.0
const MILESTONES = [25, 10, 5, 3, 2]
var _last_match_arena = ""
var _match_starting = false
var _result_complete = false
var _slow_frame_windows = 0
var _arena_bake: Dictionary = {}
var benchmark_sampling = false
var benchmark_cpu_ms: Array[float] = []
const BOT_NAMES = ["MICA", "JUNO", "SKIP", "PIP", "ZARA", "TOBY", "NOVA", "REX", "LULU", "KAI", "MILO", "IVY", "BEAU", "ROSA", "FINN", "LEXI", "OTTO", "NINA", "JAX", "PENNY", "RAFI", "SUNNY", "BRUNO", "CLEO", "DEX", "GIGI", "HUGO", "INDIE", "KOJI", "LOLA", "MAX", "NELL", "OSCAR", "POPPY", "QUINN", "RUBY", "SAGE", "TEDDY", "UMA", "VIC", "WREN", "XANDER", "YUKI", "ZIGGY", "ARLO", "BIBI", "COCO", "DORA", "EMRY", "FRITZ"]




func _ready() -> void:
	if not InputMap.has_action("sprint"):
		InputMap.add_action("sprint")
		var sprint_key = InputEventKey.new()
		sprint_key.physical_keycode = KEY_SHIFT
		InputMap.action_add_event("sprint", sprint_key)
	var loading = _loading_screen()
	await get_tree().process_frame
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
	rng.randomize()
	_forward_plus = RenderingServer.get_current_rendering_method() == "forward_plus"
	cloth_tex = Materials.cloth()
	var first = resolve_arena(Profile.model.arena_choice())
	_set_loading(loading, "Building %s..." % Arenas.get_arena(first)["name"], 0.15)
	await get_tree().process_frame
	sky = SkyEnvironment.new()
	add_child(sky)
	sky.build(Arenas.get_arena(first)["theme"])
	_build_arena(first)
	_set_loading(loading, "Painting the paths...", 0.6)
	await get_tree().process_frame
	fx = Fx.new()
	add_child(fx)
	pickups = Pickups.new()
	add_child(pickups)
	pickups.build(self)
	camera = Camera3D.new()
	camera.name = "PlayerCamera"
	camera.fov = 72.0
	camera.near = 0.08
	camera.far = 900.0
	camera.current = true
	add_child(camera)
	fx.camera = camera
	_build_ink_pass()
	cam = CameraRig.new(self, camera)
	powers = PowerSystem.new(self)
	_set_loading(loading, "Waking up 50 classmates...", 0.8)
	await get_tree().process_frame
	_build_actors()
	LastBellTextures.stylize(self)
	network = MatchNetwork.new()
	network.name = "ArenaNetwork"
	add_child(network)
	network.lobby_changed.connect(_on_lobby_changed)
	network.problem.connect(_network_problem)
	network.match_requested.connect(_start_online_match)
	network.arena_requested.connect(_prepare_online_arena)
	network.snapshot_received.connect(func(bytes: PackedByteArray) -> void: Snapshot.apply(self, bytes))
	network.feedback_received.connect(func(title: String, detail: String, color: Color) -> void: hud.announce(title, detail, color))
	hud = Hud.new()
	add_child(hud)
	hud.build(self)
	touch = TouchControls.new()
	add_child(touch)
	touch.build(self)
	menu = MenuController.new()
	add_child(menu)
	menu.build(self)
	Settings.changed.connect(apply_quality)
	Profile.changed.connect(_on_profile_changed)
	apply_quality()
	_set_loading(loading, "Ringing the bell...", 1.0)
	await get_tree().process_frame
	arena_ready = true
	enter_menu()
	reset_physics_interpolation()
	var fade = loading.create_tween()
	fade.tween_property(loading.get_child(0), "modulate:a", 0.0, 0.4)
	fade.tween_callback(loading.queue_free)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--join-code="):
			_join_room("TEST CLIENT", arg.trim_prefix("--join-code="))


	if "--benchmark" in OS.get_cmdline_user_args():
		var fixture: Node = load("res://tools/benchmark_run.gd").new()
		add_child(fixture)
	elif (OS.has_feature("debug") or OS.has_feature("benchmark")) and FileAccess.file_exists("user://benchmark-request.json"):
		var request = JSON.parse_string(FileAccess.get_file_as_string("user://benchmark-request.json"))
		DirAccess.remove_absolute("user://benchmark-request.json")
		if request is Dictionary:
			var harness: String = "benchmark_ablate" if request.get("harness") == "ablate" else "benchmark_run"
			var fixture: Node = load("res://tools/%s.gd" % harness).new()
			fixture.configure(request)
			add_child(fixture)
	if "--bake-arenas" in OS.get_cmdline_user_args():
		var baker: Node = load("res://tools/arena_bake.gd").new()
		add_child(baker)
	if "--arena-probe" in OS.get_cmdline_user_args():
		add_child(load("res://tools/arena_probe.gd").new())
	if "--visual" in OS.get_cmdline_user_args():
		add_child(load("res://tools/visual_capture.gd").new())
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--hud-capture="):
			add_child(load("res://tools/hud_capture.gd").new())

## Comic ink outlines: a full-screen quad parented to the camera (see ink_outline.gdshader).
func _build_ink_pass() -> void:
	var shader = Shader.new()
	var code: String = (load("res://assets/shaders/ink_outline.gdshader") as Shader).code
	if _forward_plus:
		code = code.replace("shader_type spatial;", "shader_type spatial;\n#define USE_NORMALS")
	shader.code = code
	var material = ShaderMaterial.new()
	material.shader = shader
	material.render_priority = 127
	var quad = QuadMesh.new()
	quad.size = Vector2(2, 2)
	quad.flip_faces = true
	ink_pass = MeshInstance3D.new()
	ink_pass.name = "InkPass"
	ink_pass.mesh = quad
	ink_pass.material_override = material
	ink_pass.extra_cull_margin = 16384.0
	ink_pass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ink_pass.position = Vector3(0, 0, -0.5)
	camera.add_child(ink_pass)


# --------------------------------------------------------------- loading ---

func _loading_screen() -> CanvasLayer:
	var layer = CanvasLayer.new()
	layer.layer = 40
	add_child(layer)
	var root = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.theme = UiKit.theme()
	layer.add_child(root)
	var bg = ColorRect.new()
	bg.color = UiKit.BG
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	var center = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var column = UiKit.vbox(14)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_child(column)
	var bell = UiKit.icon("bell", 96, UiKit.GOLD)
	bell.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(bell)
	var title = UiKit.title_label("LAST BELL", 64, UiKit.GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	var bar = UiKit.progress(UiKit.GOLD, 14)
	bar.name = "Bar"
	bar.custom_minimum_size.x = 360
	column.add_child(bar)
	var caption = UiKit.label("Preparing recess...", 20, UiKit.MUTED)
	caption.name = "Caption"
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(caption)
	var tips = ["Every bell adds a new rule. Watch the top of the screen!", "Bells you collect buy outfits and Bell Boxes.", "Chain pickups and tags for a Bell combo.", "Red light? Freeze. Even bots get caught.", "POGO onto roofs when the floor turns to lava."]
	var tip = UiKit.label("TIP: " + tips[randi() % tips.size()], 16, UiKit.CYAN)
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(tip)
	return layer


func _set_loading(layer: CanvasLayer, text: String, value: float) -> void:
	var caption = layer.find_child("Caption", true, false) as Label
	var bar = layer.find_child("Bar", true, false) as ProgressBar
	if caption != null:
		caption.text = text
	if bar != null:
		bar.create_tween().tween_property(bar, "value", value, 0.25)


# ----------------------------------------------------------------- world ---

## Builds (or rebuilds) the voxel world, dressing, details, navigation and match spots
## for an arena. The previous arena's nodes are freed first so names stay stable.
func _build_arena(id: String) -> void:
	arena_id = id
	arena_map = load(Arenas.get_arena(id)["script"])
	for node: Node in [world, props, details]:
		if node != null:
			remove_child(node)
			node.free()
	arena_timings.clear()
	var clock = Time.get_ticks_msec()
	_build_world()
	clock = _time_stage("world", clock)
	props = ArenaProps.new()
	add_child(props)
	props.build(self)
	clock = _time_stage("props", clock)
	details = ArenaArt.new()
	add_child(details)
	details.build(world, map_info)
	clock = _time_stage("details", clock)
	if _arena_bake.has("navigation"):
		navigation.restore_bake(_arena_bake["navigation"])
		_arena_bake.clear()
	else:
		navigation.build(world)
	_collect_match_spots()
	_time_stage("navigation", clock)
	showcase_position = map_info["showcase"]
	showcase_yaw = map_info["showcase_yaw"]


func _time_stage(stage: String, since: int) -> int: ## Records one arena build stage.
	var now = Time.get_ticks_msec()
	arena_timings[stage] = now - since
	if "--benchmark" in OS.get_cmdline_user_args():
		print("ARENA_STAGE ", stage, " ", now - since)
	return now


## "random" picks a different arena from the current one; unknown ids fall back.
func resolve_arena(id: String) -> String:
	if id == "random":
		var pool: Array = Arenas.ORDER.filter(func(a: String) -> bool: return a != arena_id)
		return pool[randi() % pool.size()]
	return id if Arenas.valid(id) else Arenas.DEFAULT


## Switches arena behind a loading overlay (menus and match start). Awaitable.
func load_arena(id: String) -> void:
	id = resolve_arena(id)
	if id == arena_id or arena_loading:
		return
	arena_loading = true
	var was_ready = arena_ready
	arena_ready = false
	var loading = _loading_screen()
	_set_loading(loading, "Travelling to %s..." % Arenas.get_arena(id)["name"], 0.6)
	await get_tree().process_frame
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
	pickups.hide_all()
	_build_arena(id)
	sky.apply_theme(Arenas.get_arena(id)["theme"])
	hud.minimap.refresh_terrain()
	apply_quality()
	arena_ready = was_ready
	arena_loading = false
	LastBellTextures.stylize(self)
	if cam.mode == "menu":
		_arrange_showcase()
	reset_physics_interpolation()
	var fade = loading.create_tween()
	fade.tween_property(loading.get_child(0), "modulate:a", 0.0, 0.3)
	fade.tween_callback(loading.queue_free)


func _build_world() -> void:
	world = VoxelWorld.new()
	world.name = "VoxelWorld"
	add_child(world)
	var clock = Time.get_ticks_msec()
	var baked_data = "res://assets/baked/%s.bin" % arena_id
	var baked_scene = "res://assets/baked/%s.scn" % arena_id
	if "--bake-arenas" not in OS.get_cmdline_user_args() and FileAccess.file_exists(baked_data) and ResourceLoader.exists(baked_scene):
		var file = FileAccess.open(baked_data, FileAccess.READ)
		_arena_bake = file.get_var(false)
		file.close()
		world.cells = _arena_bake["cells"]
		world.plants = _arena_bake["plants"]
		world.fires.assign(_arena_bake["fires"])
		world.trees.assign(_arena_bake["trees"])
		world.tree_logs = _arena_bake["tree_logs"]
		map_info = _arena_bake["map_info"]
		var geometry = (load(baked_scene) as PackedScene).instantiate()
		for child in geometry.get_children():
			_clear_bake_owner(child)
			geometry.remove_child(child)
			world.add_child(child)
		geometry.free()
		var collision = StaticBody3D.new()
		collision.name = "VoxelCollision"
		for box in _arena_bake["collision"]:
			var shape = BoxShape3D.new()
			shape.size = box["size"]
			var owner_id = collision.create_shape_owner(collision)
			collision.shape_owner_add_shape(owner_id, shape)
			collision.shape_owner_set_transform(owner_id, box["transform"])
		world.add_child(collision)
		_time_stage("baked_resources", clock)
		return
	map_info = arena_map.generate(world)
	# Curbs along paths and roads, gravel foundations at wall bases (flush, native pass).
	var edges = {VoxelWorld.PATH: VoxelWorld.COBBLE, VoxelWorld.GRAVEL: VoxelWorld.COBBLE, VoxelWorld.ASPHALT: VoxelWorld.CONCRETE_GREY, VoxelWorld.LINE_YELLOW: VoxelWorld.CONCRETE_GREY, VoxelWorld.TRACK: VoxelWorld.CONCRETE_WHITE, VoxelWorld.SAND: VoxelWorld.STONE_BRICK}
	world.organize_ground(VoxelWorld.GRASS, edges, VoxelWorld.GRAVEL)
	clock = _time_stage("generate", clock)
	var atlas = Materials.atlas("albedo")
	var opaque = StandardMaterial3D.new()
	opaque.albedo_texture = atlas
	opaque.vertex_color_use_as_albedo = true
	opaque.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	opaque.alpha_scissor_threshold = 0.5
	if Settings.quality_profile()["terrain_lit"]:
		opaque.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		opaque.roughness = 1.0
		opaque.roughness_texture = Materials.atlas("orm")
		opaque.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		opaque.metallic = 1.0
		opaque.metallic_texture = Materials.atlas("orm")
		opaque.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
		opaque.normal_enabled = true
		opaque.normal_texture = Materials.atlas("normal")
		opaque.normal_scale = 0.6
	else:
		# The mesher already wrote ambient occlusion and face shading into the vertex
		# colours, so an unshaded terrain reproduces the same depth cues from one
		# texture fetch instead of paying for PBR, every omni light and both shadow
		# cascades on the surface that covers most of the screen.
		opaque.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var glass = StandardMaterial3D.new()
	glass.albedo_texture = atlas
	glass.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	glass.vertex_color_use_as_albedo = true
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.05
	world.build_mesh(opaque, glass)
	clock = _time_stage("mesh", clock)
	world.build_collision()
	_time_stage("collision", clock)
	var plant_tex = ImageTexture.create_from_image(Tex.build_plant_atlas())
	var plant_mat = StandardMaterial3D.new()
	plant_mat.albedo_texture = plant_tex
	plant_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	plant_mat.vertex_color_use_as_albedo = true
	plant_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	plant_mat.alpha_scissor_threshold = 0.5
	plant_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	plant_mat.roughness = 1.0
	world.build_cross_mesh(world.plants, plant_mat, 0.95, 4)
	var fire_mat = plant_mat.duplicate() as StandardMaterial3D
	fire_mat.emission_enabled = true
	fire_mat.emission_texture = plant_tex
	fire_mat.emission_energy_multiplier = 2.6
	var fire_entries: Array = []
	for f in world.fires:
		fire_entries.append([f, Tex.P.FIRE])
	world.build_cross_mesh(fire_entries, fire_mat, 1.15, 4)


func _collect_match_spots() -> void:
	checkpoint_spots.clear()
	spawn_spots.clear()
	for cell: Vector3i in navigation.cells:
		var position = Vector3(cell.x + 0.5, cell.y, cell.z + 0.5)
		if position.y > 7.0 or absi(cell.x) > 75 or absi(cell.z) > 75:
			continue
		checkpoint_spots.append(position)
		if position.y <= 3.0 and position.distance_to(Vector3(0.5, 0, 0.5)) < 108.0:
			spawn_spots.append(position)


func _clear_bake_owner(node: Node) -> void:
	node.owner = null
	for child in node.get_children():
		_clear_bake_owner(child)


func apply_quality() -> void:
	if sky == null:
		return
	var profile = Settings.quality_profile()
	sky.apply_quality(profile, _forward_plus)
	var viewport = get_viewport()
	viewport.msaa_3d = profile["msaa"]
	var level = Settings.effective_quality()
	# FXAA and SMAA do not exist in the Compatibility (OpenGL) renderer, so they are
	# only ever requested on the RenderingDevice backends that actually implement them.
	viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_SMAA if _forward_plus and level >= 2 else (Viewport.SCREEN_SPACE_AA_FXAA if level == 1 and _forward_plus else Viewport.SCREEN_SPACE_AA_DISABLED)
	viewport.use_debanding = _forward_plus and level >= 2
	viewport.fsr_sharpness = 0.35
	viewport.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if _forward_plus else Viewport.SCALING_3D_MODE_BILINEAR
	_render_scale = profile["scale"]
	viewport.scaling_3d_scale = _render_scale
	fx.budget = profile["fx"]
	var detail: float = profile["detail"]
	for a in actors:
		a.rig.detail_distance = detail
		a.rig.trail_enabled = profile["trails"] or a.is_player
	for node in details.get_children():
		if node is MultiMeshInstance3D:
			var kind: String = node.get_meta("foliage_kind", "")
			var tree = kind in ["leaf", "trunk"]
			node.visibility_range_end = profile["trees"] if tree else profile["foliage"]
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if tree and (kind == "trunk" or level >= 2) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _dynamic_resolution(delta: float) -> void:
	if not Settings.adaptive_frame_pacing or Settings.fps_limit != 60:
		return
	_dyn_time += delta
	_dyn_frames += 1
	if _dyn_time < 1.0:
		return
	var fps = _dyn_frames / _dyn_time
	_dyn_time = 0.0
	_dyn_frames = 0
	if Engine.max_fps == 60:
		_slow_frame_windows = _slow_frame_windows + 1 if fps < 54.0 else 0
		if _slow_frame_windows >= 5:
			Engine.max_fps = 30


# ---------------------------------------------------------------- actors ---

func _build_actors() -> void:
	var look_rng = RandomNumberGenerator.new()
	look_rng.seed = 5150
	for i in MatchState.MAX_PLAYERS:
		var look = Profile.model.look() if i == 0 else Catalog.random_look(look_rng)
		var spawn = spawn_spots[(i * 137) % spawn_spots.size()] + Vector3(0, 0.1, 0)
		var a = _make_actor(i, BOT_NAMES[i] if i > 0 else Profile.model.data["name"], look, spawn)
		a.body.collision_layer = 2
		a.body.collision_mask = 3
		a.body.safe_margin = 0.025
		a.body.max_slides = 3
		actors.append(a)
	player = actors[0]


func _make_actor(i: int, display_name: String, look: Dictionary, spawn: Vector3) -> Actor:
	var a = Actor.new()
	a.id = i
	a.display_name = display_name
	a.is_player = i == 0
	a.is_bot = i != 0
	a.look = look
	a.color = Color(look["shirt"])
	a.spawn = spawn
	a.last_safe = spawn
	a.ai_target = spawn
	var body = CharacterBody3D.new()
	body.name = "Actor%d" % i
	body.position = spawn
	body.floor_snap_length = 0.45
	body.safe_margin = 0.025
	body.floor_constant_speed = true
	body.max_slides = 5
	body.floor_max_angle = deg_to_rad(50.0)
	add_child(body)
	var shape = CollisionShape3D.new()
	var cap = CapsuleShape3D.new()
	cap.radius = 0.32
	cap.height = 1.85
	shape.shape = cap
	shape.position.y = 0.925
	body.add_child(shape)
	var rig = Avatar.new()
	rig.name = "Avatar"
	rig.build_look(look, cloth_tex)
	body.add_child(rig)
	var badge = Label3D.new()
	badge.text = display_name
	badge.font = UiKit.font(700)
	badge.font_size = 36
	badge.pixel_size = 0.0016
	badge.fixed_size = true
	badge.outline_size = 10
	badge.outline_modulate = Color(0.04, 0.05, 0.12)
	badge.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	badge.position = Vector3(0, 2.3, 0)
	badge.no_depth_test = false
	badge.visible = false
	body.add_child(badge)
	var glow = OmniLight3D.new()
	glow.position = Vector3(0, 1.4, 0)
	glow.light_color = a.color.lightened(0.3)
	glow.light_energy = 0.0
	glow.omni_range = 5.5
	glow.visible = false
	body.add_child(glow)
	a.body = body
	a.shape = shape
	a.rig = rig
	a.badge = badge
	a.glow = glow
	return a


func apply_player_look() -> void:
	player.look = Profile.model.look()
	player.rig.apply_look(player.look)
	LastBellTextures.stylize(player.rig)
	player.display_name = Profile.model.data["name"]
	player.badge.text = player.display_name


func _on_profile_changed() -> void:
	if player == null:
		return
	if match_state.phase != MatchState.Phase.PLAYING and player.id == 0:
		var new_look = Profile.model.look()
		if new_look != player.look:
			apply_player_look()
	player.display_name = Profile.model.data["name"]


# ------------------------------------------------------------ menu state ---

func enter_menu(screen = "home") -> void:
	if network.mode != "offline":
		network.leave()
	match_state.phase = MatchState.Phase.READY
	results_shown = false
	for rule in rules.duplicate():
		_deactivate_rule(rule)
	rules.assign(["TAG"])
	it_ids.clear()
	tag_round_timer = 0.0
	tag_break = 0.0
	tag_round = 0
	pickups.hide_all()
	props.potato.visible = false
	props.ice_plane.visible = false
	props.set_lava_level(-0.6, false)
	darkness = 0.0
	hud.set_game_visible(false)
	touch.set_active(false)
	Sfx.stop()
	Sfx.play_music("menu")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_arrange_showcase()
	cam.mode = "menu"
	cam.showcase = "home"
	menu.show_screen(screen)


## The player poses in front of the school while a few classmates run laps behind.
func _arrange_showcase() -> void:
	apply_player_look()
	_menu_runners.clear()
	for a in actors:
		a.body.velocity = Vector3.ZERO
		a.rig.reset_pose()
		a.rig.set_protected(false)
		a.badge.visible = false
		powers.clear(a)
		if a.giant:
			set_giant(a, false)
		var show = a.id == 0 or a.id <= 6
		a.body.visible = show
		a.shape.set_deferred("disabled", true)
	player.body.global_position = showcase_position
	player.rig.rotation = Vector3(0, showcase_yaw, 0)
	player.rig.stop_looking()
	player.body.reset_physics_interpolation()
	for i in range(1, 7):
		_menu_runners.append(actors[i])
	_menu_clock = 0.0


func set_showcase(kind: String) -> void:
	cam.showcase = kind


func _menu_tick(delta: float) -> void:
	_menu_clock += delta
	player.rig.animate(delta, 0.0, true, false)
	for i in _menu_runners.size():
		var a = _menu_runners[i]
		var angle = _menu_clock * 0.55 + i * TAU / _menu_runners.size()
		var loop: Dictionary = map_info["menu_loop"]
		var radius: Vector2 = loop["radius"]
		var pos: Vector3 = loop["center"] + Vector3(cos(angle) * radius.x, 0.0, sin(angle) * radius.y)
		var tangent = Vector3(-sin(angle) * radius.x, 0.0, cos(angle) * radius.y).normalized()
		a.body.global_position = pos
		a.rig.rotation.y = atan2(-tangent.x, -tangent.z)
		a.rig.animate(delta, 5.5, true, false)
	props.update(delta)
	sky.set_mood(0.0, 0.0, delta)
	cam.update(delta)


# ------------------------------------------------------------ match flow ---

## Starts an offline match. `arena` overrides the saved arena choice ("random" allowed);
## when the arena changes this awaits the rebuild before the match begins.
func start_mode(id: String, with_countdown = true, arena = "") -> void:
	if _match_starting or arena_loading:
		return
	_match_starting = true
	network.leave()
	var wanted: String = resolve_arena(arena) if arena != "" else _next_match_arena()
	if wanted != arena_id:
		await load_arena(wanted)
	mode_id = id
	mode = Modes.get_mode(id)
	match_count = int(mode["players"])
	roster = {0: Profile.model.data["name"]}
	match_seed = randi()
	player = actors[0]
	_last_match_arena = arena_id
	_slow_frame_windows = 0
	Engine.max_fps = Settings.fps_limit
	_start_match(with_countdown)
	_match_starting = false


func _next_match_arena() -> String:
	var choices: Array = Arenas.ORDER.filter(func(id: String) -> bool: return id != _last_match_arena)
	return choices[randi_range(0, choices.size() - 1)]


func _start_match(with_countdown = true) -> void:
	for rule in rules.duplicate():
		_deactivate_rule(rule)
	practice_mode = mode_id == "practice"
	rng.seed = match_seed if match_seed != 0 else randi()
	match_state.start(match_count, float(mode["duration"]))
	_result_complete = false
	rules.assign(["TAG"])
	rule_pool.assign(["RED LIGHT", "FLOOR IS LAVA", "GIANT", "ICE FLOOR", "DARKNESS"])
	prize_pool = 0
	rounds_survived = 0
	props.add_prize(0, 0.0)
	_shuffle_rules()
	navigation.set_lava(false)
	bell_count = 0
	bell_timer = Balance.bell_interval(0.0)
	round_clock = 0.0
	countdown = COUNTDOWN if with_countdown else 0.0
	preview_announced = false
	hazard_recovery = 4.0
	red_light = false
	red_timer = 5.0
	red_grace = 0.0
	amber_warned = false
	lava_level = -0.6
	potato_holder = -1
	potato_timer = 0.0
	props.potato.visible = false
	props.set_lava_level(lava_level, false)
	props.ice_plane.visible = false
	darkness = 0.0
	spectator_id = -1
	cam.overhead = false
	cam.mode = "play"
	cam.distance = 4.6
	it_ids.clear()
	tag_round_timer = 0.0
	tag_break = 0.0
	tag_round = 0
	snapshot_sequence = 0
	last_snapshot = -1
	snapshot_timer = 0.0
	ring_radius = Balance.radius(0.0)
	results_shown = false
	_milestones_hit.clear()
	var bot_rng = RandomNumberGenerator.new()
	bot_rng.seed = rng.seed + 99
	var used: Array[Vector3] = []
	for a in actors:
		var in_match = a.id < match_count
		a.is_player = a.id == player.id
		a.peer_id = network.peer_for_slot(a.id) if network.mode != "offline" else (1 if a.is_player else 0)
		a.is_bot = a.peer_id == 0
		a.display_name = roster.get(a.id, BOT_NAMES[a.id])
		a.badge.text = a.display_name
		a.reset_match_state()
		a.skill = bot_rng.randf_range(0.25, 0.95)
		if a.is_player and a.id == 0:
			apply_player_look()
			var loadout = Profile.model.loadout()
			var levels: Array[int] = []
			for id in loadout:
				levels.append(Profile.model.power_level(id))
			powers.equip(a, loadout, levels)
		else:
			var pool: Array = Powers.ORDER.duplicate()
			var first: String = pool.pop_at(bot_rng.randi_range(0, pool.size() - 1))
			var second: String = pool.pop_at(bot_rng.randi_range(0, pool.size() - 1))
			var bot_powers: Array[String] = [first, second]
			var bot_levels: Array[int] = [bot_rng.randi_range(1, 3), bot_rng.randi_range(1, 3)]
			powers.equip(a, bot_powers, bot_levels)
		powers.clear(a)
		var spawn: Vector3 = map_info["player_spawn"]
		if a.id != 0:
			for attempt in 100:
				spawn = spawn_spots[rng.randi_range(0, spawn_spots.size() - 1)]
				var clear = spawn_clear(spawn + Vector3(0, 0.12, 0))
				for old in used:
					if old.distance_squared_to(spawn) < 8.0:
						clear = false
						break
				if clear:
					break
		used.append(spawn)
		a.spawn = spawn + Vector3(0, 0.12, 0)
		a.lives = MatchState.START_POINTS
		if a.giant:
			set_giant(a, false)
		a.rig.rotation = Vector3(0, rng.randf() * TAU if a.id != 0 else PI, 0)
		a.rig.reset_pose()
		a.body.velocity = Vector3.ZERO
		a.body.global_position = a.spawn
		a.network_position = a.spawn
		a.body.visible = in_match
		a.shape.set_deferred("disabled", not in_match)
		a.last_safe = a.spawn
		a.repath = rng.randf_range(0.0, 2.0)
		a.think_timer = rng.randf_range(0.0, 0.5)
		a.previous_position = a.spawn
		a.rig.set_protected(true)
		a.rig.set_camera_faded(false)
		a.badge.visible = false
		a.body.reset_physics_interpolation()
	cam.reset_behind(player)
	_rebuild_nearby()
	pickups.reset(int(mode["coins"]) if network.mode != "client" else 0)
	_repair_roles()
	_plan_next_rule()
	hud.reset()
	hud.set_game_visible(true)
	hud.refresh_rules()
	touch.set_active(Settings.use_touch())
	menu.hide_all()
	Sfx.stop()
	Sfx.play_music("match")
	if countdown <= 0.0:
		_begin_play_feedback()
	_update_props(0.0)
	cam.update(1.0)
	hud.update(0.0)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if Settings.use_touch() else Input.MOUSE_MODE_CAPTURED


func _begin_play_feedback() -> void:
	Sfx.play("go")
	var title = "RECESS STARTS!" if not practice_mode else "TRAINING YARD"
	hud.announce(title, "Claim a cyan checkpoint for +15 Bells. Pass IT before zero!" if not practice_mode else "Checkpoints +3. Mistakes -1. Press B to try the next rule.", UiKit.GREEN, 2, "bell")


func pause_match() -> void:
	if match_state.phase != MatchState.Phase.PLAYING:
		return
	if network.mode == "offline":
		match_state.pause()
	menu.show_pause()
	touch.set_active(false)
	Sfx.stop()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func resume_match() -> void:
	match_state.resume()
	menu.hide_all()
	touch.set_active(Settings.use_touch())
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if Settings.use_touch() else Input.MOUSE_MODE_CAPTURED


func quit_to_menu() -> void:
	enter_menu("home")


## Called when the match ends naturally, or when an eliminated player asks for results.
func finish_match() -> void:
	if results_shown:
		return
	results_shown = true
	_result_complete = match_state.phase == MatchState.Phase.FINISHED
	var winners = match_state.winners()
	var place = match_state.rank(player.id) if not match_state.alive.is_empty() else match_count
	var won = winners.has(player.id)
	var survived = match_state.elapsed if match_state.is_alive(player.id) else maxf(0.0, match_state.eliminated_at[player.id])
	var report = {
		"mode": mode_id, "place": place, "players": match_count, "won": won, "complete": _result_complete,
		"tags": player.tags, "coins": player.coins, "checkpoints": player.checkpoints,
		"mistakes": match_state.mistakes[player.id] if player.id < match_state.mistakes.size() else 0,
		"survived": survived, "powers_used": player.powers_used, "potato_passes": player.potato_passes,
		"red_lights": player.red_survived, "combo_max": player.combo_max,
		"winner": actors[winners[0]].display_name if not winners.is_empty() else "",
		"tag_rounds": player.tag_rounds,
	}
	if not practice_mode:
		report["prize_pool"] = prize_pool
	var rewards = Profile.model.apply_match(report, Profile.today())
	Profile.commit()
	match_state.phase = MatchState.Phase.FINISHED
	if network.mode == "host":
		network.send_snapshot(Snapshot.pack(self), true)
	hud.set_game_visible(false)
	touch.set_active(false)
	Sfx.stop()
	Sfx.play("finish")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_arrange_showcase()
	cam.mode = "menu"
	cam.showcase = "home"
	if won:
		fx.confetti(showcase_position + Vector3(0, 2.5, 0), 120)
	menu.show_results(report, rewards)


func leave_after_elimination() -> void:
	if network.mode != "offline":
		network.leave()
	finish_match()


func play_again() -> void:
	if _match_starting or arena_loading:
		return
	if network.mode == "host":
		if match_state.phase == MatchState.Phase.FINISHED:
			start_online_room()
		return
	if network.mode == "client":
		return
	if match_state.is_alive(player.id) and match_state.phase != MatchState.Phase.FINISHED:
		return
	if not results_shown:
		finish_match()
	start_mode(mode_id, true, arena_id)


# -------------------------------------------------------------- per frame ---

func _process(delta: float) -> void:
	if not arena_ready:
		return
	if match_state.phase == MatchState.Phase.PLAYING:
		_dynamic_resolution(delta)
		var look: Vector2 = touch.consume_look()
		if look != Vector2.ZERO:
			cam.look(look, Settings.touch_look_sensitivity * 1.5)
	elif match_state.phase in [MatchState.Phase.READY, MatchState.Phase.FINISHED]:
		_menu_tick(delta)
	elif match_state.phase == MatchState.Phase.PAUSED:
		cam.update(delta)


# --------------------------------------------------------------- actors ---

# -------------------------------------------------------------- queries ---

## Closest valid prey for IT or the potato holder. Sneaking and bubbled players are ignored.
# --------------------------------------------------------------- combat ---

# ---------------------------------------------------- pickups and combos ---

# ---------------------------------------------------------------- rules ---

# --------------------------------------------------------------- potato ---

# ---------------------------------------------------------------- props ---

# ---------------------------------------------------------------- input ---

func _unhandled_input(event: InputEvent) -> void:
	if not arena_ready or match_state.phase not in [MatchState.Phase.PLAYING, MatchState.Phase.PAUSED]:
		return
	if menu.is_blocking():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			pause_match()
			get_viewport().set_input_as_handled()
			return
		if event.keycode == KEY_TAB:
			if network.mode == "offline":
				match_state.pause()
			menu.show_standings()
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			get_viewport().set_input_as_handled()
			return
	if event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_START:
		pause_match()
		return
	if not match_state.is_alive(player.id):
		if event is InputEventKey and event.pressed and not event.echo:
			if event.keycode in [KEY_ENTER, KEY_KP_ENTER]:
				get_viewport().set_input_as_handled()
				leave_after_elimination()
				return
			if event.keycode == KEY_SPACE and hud.blocks_touch():
				get_viewport().set_input_as_handled()
				hud._spectate()
				return
		if hud.blocks_touch():
			return
		if event.is_action_pressed("power_1"):
			cycle_spectator(-1)
		elif event.is_action_pressed("power_2"):
			cycle_spectator(1)
		elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			cam.overhead = not cam.overhead
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		cam.look(event.relative, Settings.look_sensitivity)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			cam.zoom(-0.5)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			cam.zoom(0.5)
		elif event.button_index == MOUSE_BUTTON_LEFT and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not Settings.use_touch():
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED] and is_inside_tree() and arena_ready:
		if match_state.phase == MatchState.Phase.PLAYING and network.mode == "offline":
			pause_match()
		Profile.save()


# -------------------------------------------------------------- standings ---

func standings_rows() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var rank_value = 1
	for id in match_state.standings():
		var a = actors[id]
		var seconds = int(match_state.eliminated_at[id])
		var status = "ALIVE" if match_state.is_alive(id) else "OUT %d:%02d" % [seconds / 60, seconds % 60]
		if match_state.phase == MatchState.Phase.FINISHED and _result_complete and match_state.is_alive(id):
			status = "WINNER"
		rows.append({"rank": rank_value, "name": a.display_name, "score": match_state.scores[id], "mistakes": match_state.mistakes[id], "checkpoints": match_state.checkpoints[id], "tags": a.tags, "status": status, "local": id == player.id, "bot": a.is_bot and id != player.id, "alive": match_state.is_alive(id), "color": a.color})
		rank_value += 1
	return rows


# ---------------------------------------------------------------- online ---

func host_room(display_name: String, address: String, port: int, count: int) -> void:
	match_state.phase = MatchState.Phase.READY
	network.create_room(display_name, address, count, port)


func _join_room(display_name: String, code: String) -> void:
	match_state.phase = MatchState.Phase.READY
	if network.join_room(display_name, code) == OK:
		menu.show_connecting()


func join_room(display_name: String, code: String) -> void:
	_join_room(display_name, code)


func leave_room() -> void:
	network.leave()
	enter_menu("play")


func _on_lobby_changed() -> void:
	if network.started:
		for a in actors:
			a.peer_id = network.peer_for_slot(a.id)
		return
	if network.mode == "offline":
		return
	var names = PackedStringArray()
	for info in network.members.values():
		names.append(info["name"])
	if not names.is_empty():
		menu.show_lobby(network.room_code, names, network.capacity, network.mode == "host")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _network_problem(message: String) -> void:
	if match_state.phase == MatchState.Phase.PLAYING:
		enter_menu("play")
	menu.show_error(message)


## Host: resolves and loads the arena first, then tells every client which one to build.
func start_online_room() -> void:
	if network.mode != "host" or network.loading_round or _match_starting or arena_loading:
		return
	_match_starting = true
	await load_arena(_next_match_arena())
	_last_match_arena = arena_id
	network.start_room(randi(), arena_id)
	_match_starting = false


func _prepare_online_arena(round_id: int, arena: String) -> void:
	if arena != arena_id:
		await load_arena(arena)
	network.arena_loaded(round_id)


func _start_online_match(human_roster: Dictionary, seed_value: int, arena: String) -> void:
	if arena != arena_id:
		await load_arena(arena)
	mode_id = "survival"
	mode = Modes.get_mode("survival")
	match_count = network.capacity
	roster = human_roster
	match_seed = seed_value
	player = actors[network.local_slot]
	_start_match(true)


func _client_tick(delta: float) -> void:
	var active: bool = match_state.is_alive(player.id) and not menu.is_blocking()
	var input: Vector2 = touch.movement_input() if active else Vector2.ZERO
	var jump: bool = active and Input.is_action_just_pressed("jump")
	var hit: bool = active and Input.is_action_just_pressed("hit")
	var pass_pressed: bool = active and Input.is_action_just_pressed("pass_potato")
	network.send_input(delta, input, cam.yaw, jump, hit, pass_pressed, -cam.pitch, active and Input.is_action_pressed("jump"))
	countdown = maxf(0.0, countdown - delta)
	match_state.elapsed += delta
	round_clock += delta
	bell_timer = maxf(0.0, bell_timer - delta)
	red_timer = maxf(0.0, red_timer - delta)
	hazard_recovery = maxf(0.0, hazard_recovery - delta)
	tag_break = maxf(0.0, tag_break - delta)
	if not red_active():
		tag_round_timer = maxf(0.0, tag_round_timer - delta)
	red_grace = maxf(0.0, red_grace - delta)
	for a in actors:
		if not match_state.is_alive(a.id):
			continue
		var previous = a.body.global_position
		a.tag_timer = tag_round_timer if is_it(a.id) else 0.0
		if a.is_player:
			var wish = Vector3(input.x, 0, input.y).rotated(Vector3.UP, cam.yaw)
			if is_frozen():
				wish = Vector3.ZERO
			var speed = RUN_SPEED * (0.62 if a.giant else 1.0) * (1.08 if is_it(a.id) else 1.0)
			var steering = wish.length_squared() > 0.01
			var accel = (62.0 if steering else 78.0) if a.body.is_on_floor() else (26.0 if steering else 6.0)
			if a.body.is_on_floor() and steering and a.move_vel.length_squared() > 1.0 and a.move_vel.normalized().dot(wish.normalized()) < -0.2:
				accel *= 1.6
			if rules.has("ICE FLOOR") and a.body.is_on_floor():
				accel = 5.5 if steering else 3.0
			a.move_vel = a.move_vel.move_toward(wish * speed, delta * accel)
			var vy = a.body.velocity.y - GRAVITY * delta
			if a.body.is_on_floor():
				vy = JUMP_VELOCITY if jump and not is_frozen() else -0.5
			a.body.velocity = Vector3(a.move_vel.x, vy, a.move_vel.z)
			a.body.move_and_slide()
			var error = a.network_position - a.body.global_position
			if error.length() > 2.5:
				a.body.global_position = a.network_position
				a.body.reset_physics_interpolation()
			else:
				a.body.global_position += error * minf(1.0, delta * 5.0)
			var facing = atan2(-wish.x, -wish.z) if wish.length_squared() > 0.04 else cam.yaw
			a.rig.rotation.y = lerp_angle(a.rig.rotation.y, cam.yaw if hit else facing, 1.0 - exp(-18.0 * delta))
			a.rig.look_toward(cam.yaw, -cam.pitch)
			if hit and a.hit_cd <= 0.0 and not red_active() and a.protection <= 0.0:
				a.rig.swing()
				a.hit_cd = 0.55
			a.hit_cd = maxf(0.0, a.hit_cd - delta)
		else:
			a.body.global_position = a.body.global_position.lerp(a.network_position, minf(1.0, delta * 14.0))
			a.rig.rotation.y = lerp_angle(a.rig.rotation.y, a.network_yaw, minf(1.0, delta * 14.0))
			a.rig.look_toward(a.control_yaw, a.control_pitch)
		var speed = a.body.global_position.distance_to(previous) / maxf(delta, 0.001)
		a.rig.animate(delta, minf(12.0, speed), a.body.is_on_floor(), is_frozen())
		a.rig.set_protected(a.protection > 0.0)
	pickups.update(delta)
	if potato_holder >= 0 and potato_holder < actors.size():
		props.potato.position = actors[potato_holder].body.global_position + Vector3(0, 2.8, 0)
		props.potato_label.text = str(ceili(potato_timer))
	_update_props(delta)
	cam.update(delta)
	hud.update(delta)

func _physics_process(delta: float) -> void:
	var started = Time.get_ticks_usec() if benchmark_sampling else 0
	simulate_tick(delta)
	if benchmark_sampling:
		benchmark_cpu_ms.append((Time.get_ticks_usec() - started) / 1000.0)
