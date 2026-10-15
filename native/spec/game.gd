extends Node3D
## LAST BELL: a party royale where every bell stacks a new rule, played across four arenas.
## This node owns the world, actors and match loop; rendering, AI, powers, pickups,
## camera, HUD and menus live in their own modules under res://src.

const Tex = preload("res://src/world/voxel_textures.gd")
const Materials = preload("res://src/world/material_library.gd")
const ArenaArt = preload("res://src/world/arena_art.gd")
const ArenaProps = preload("res://src/world/arena_props.gd")
const SkyEnvironment = preload("res://src/world/sky_environment.gd")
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

const GRAVITY := 26.0
const JUMP_VELOCITY := 9.4
const RUN_SPEED := 7.2
const MAX_MODIFIERS := 3
const COUNTDOWN := 3.0
const MILESTONES := [25, 10, 5, 3, 2]
const BOT_NAMES := ["MICA", "JUNO", "SKIP", "PIP", "ZARA", "TOBY", "NOVA", "REX", "LULU", "KAI", "MILO", "IVY", "BEAU", "ROSA", "FINN", "LEXI", "OTTO", "NINA", "JAX", "PENNY", "RAFI", "SUNNY", "BRUNO", "CLEO", "DEX", "GIGI", "HUGO", "INDIE", "KOJI", "LOLA", "MAX", "NELL", "OSCAR", "POPPY", "QUINN", "RUBY", "SAGE", "TEDDY", "UMA", "VIC", "WREN", "XANDER", "YUKI", "ZIGGY", "ARLO", "BIBI", "COCO", "DORA", "EMRY", "FRITZ"]

var world: VoxelWorld
var map_info: Dictionary = {}
var arena_id := ""
var arena_map: GDScript
var arena_loading := false ## True while load_arena() is rebuilding the world.
var arena_timings: Dictionary = {} ## Milliseconds per build stage of the last arena build.
var navigation := Navigation.new()
var actors: Array[Actor] = []
var player: Actor
var match_state := MatchState.new()
var rng := RandomNumberGenerator.new()
var camera: Camera3D
var cam: CameraRig
var sky: SkyEnvironment
var props: ArenaProps
var details: ArenaArt
var fx: Fx
var pickups: Pickups
var powers: PowerSystem
var hud: Hud
var touch: TouchControls
var menu: MenuController
var network: MatchNetwork
var cloth_tex: Texture2D

var mode_id := "survival"
var mode: Dictionary = Modes.MODES["survival"]
var practice_mode := false
var rules: Array[String] = ["TAG"]
var rule_pool: Array[String] = []
var bell_timer := 26.0
var bell_count := 0
var round_clock := 0.0
var countdown := 0.0
var red_light := false
var red_timer := 5.0
var red_grace := 0.0
var amber_warned := false
var hazard_recovery := 0.0
var preview_announced := false
var _music_clock := 0.0
var pending_rule := ""
var pending_remove := ""
var lava_level := -0.6
var darkness := 0.0
var potato_holder := -1
var potato_timer := 0.0
var potato_last_tick := -1
var it_ids: Dictionary = {}
var tag_round_timer := 0.0 ## Shared IT countdown: when it hits 0 every IT is out.
var tag_break := 0.0 ## Pause between tag rounds.
var tag_round := 0
var prize_pool := 0 ## Squid-style pot: every elimination adds a stake plus the loser's Bells.
var rounds_survived := 0 ## Tag rounds the local player outlasted (missions).
var ring_radius := 112.0
var checkpoint_spots: Array[Vector3] = []
var spawn_spots: Array[Vector3] = []
var nearby_cells: Dictionary = {}
var path_budget := 4
var spectator_id := -1
var match_count := MatchState.MAX_PLAYERS
var match_seed := 0
var roster: Dictionary = {}
var snapshot_sequence := 0
var last_snapshot := -1
var snapshot_timer := 0.0
var arena_ready := false
var showcase_position := Vector3.ZERO
var showcase_yaw := PI
var results_shown := false
var _milestones_hit: Dictionary = {}
var _heartbeat := 0.0
var _forward_plus := true
var _render_scale := 1.0
var _dyn_time := 0.0
var _dyn_frames := 0
var _menu_clock := 0.0
var _menu_runners: Array[Actor] = []


func _ready() -> void:
	var loading := _loading_screen()
	await get_tree().process_frame
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
	rng.randomize()
	_forward_plus = RenderingServer.get_current_rendering_method() == "forward_plus"
	cloth_tex = Materials.cloth()
	var first := resolve_arena(Profile.model.arena_choice())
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
	cam = CameraRig.new(self, camera)
	powers = PowerSystem.new(self)
	_set_loading(loading, "Waking up 50 classmates...", 0.8)
	await get_tree().process_frame
	_build_actors()
	network = MatchNetwork.new()
	network.name = "ArenaNetwork"
	add_child(network)
	network.lobby_changed.connect(_on_lobby_changed)
	network.problem.connect(_network_problem)
	network.match_requested.connect(_start_online_match)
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
	var fade := loading.create_tween()
	fade.tween_property(loading.get_child(0), "modulate:a", 0.0, 0.4)
	fade.tween_callback(loading.queue_free)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--join-code="):
			_join_room("TEST CLIENT", arg.trim_prefix("--join-code="))


# --------------------------------------------------------------- loading ---

func _loading_screen() -> CanvasLayer:
	var layer := CanvasLayer.new()
	layer.layer = 40
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.theme = UiKit.theme()
	layer.add_child(root)
	var bg := ColorRect.new()
	bg.color = UiKit.BG
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var column := UiKit.vbox(14)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_child(column)
	var bell := UiKit.icon("bell", 96, UiKit.GOLD)
	bell.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(bell)
	var title := UiKit.title_label("LAST BELL", 64, UiKit.GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	var bar := UiKit.progress(UiKit.GOLD, 14)
	bar.name = "Bar"
	bar.custom_minimum_size.x = 360
	column.add_child(bar)
	var caption := UiKit.label("Preparing recess...", 20, UiKit.MUTED)
	caption.name = "Caption"
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(caption)
	var tips := ["Every bell adds a new rule. Watch the top of the screen!", "Bells you collect buy outfits and Bell Boxes.", "Chain pickups and tags for a Bell combo.", "Red light? Freeze. Even bots get caught.", "POGO onto roofs when the floor turns to lava."]
	var tip := UiKit.label("TIP: " + tips[randi() % tips.size()], 16, UiKit.CYAN)
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(tip)
	return layer


func _set_loading(layer: CanvasLayer, text: String, value: float) -> void:
	var caption := layer.find_child("Caption", true, false) as Label
	var bar := layer.find_child("Bar", true, false) as ProgressBar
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
	var clock := Time.get_ticks_msec()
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
	navigation.build(world)
	_collect_match_spots()
	_time_stage("navigation", clock)
	showcase_position = map_info["showcase"]
	showcase_yaw = map_info["showcase_yaw"]


func _time_stage(stage: String, since: int) -> int: ## Records one arena build stage.
	var now := Time.get_ticks_msec()
	arena_timings[stage] = now - since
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
	var was_ready := arena_ready
	arena_ready = false
	var loading := _loading_screen()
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
	if cam.mode == "menu":
		_arrange_showcase()
	reset_physics_interpolation()
	var fade := loading.create_tween()
	fade.tween_property(loading.get_child(0), "modulate:a", 0.0, 0.3)
	fade.tween_callback(loading.queue_free)


func _build_world() -> void:
	world = VoxelWorld.new()
	world.name = "VoxelWorld"
	add_child(world)
	var clock := Time.get_ticks_msec()
	map_info = arena_map.generate(world)
	clock = _time_stage("generate", clock)
	var atlas := Materials.atlas("albedo")
	var opaque := StandardMaterial3D.new()
	opaque.albedo_texture = atlas
	opaque.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	opaque.vertex_color_use_as_albedo = true
	opaque.roughness = 1.0
	opaque.roughness_texture = Materials.atlas("orm")
	opaque.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	opaque.metallic = 1.0
	opaque.metallic_texture = Materials.atlas("orm")
	opaque.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
	opaque.normal_enabled = true
	opaque.normal_texture = Materials.atlas("normal")
	opaque.normal_scale = 0.6
	opaque.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	opaque.alpha_scissor_threshold = 0.5
	var glass := StandardMaterial3D.new()
	glass.albedo_texture = atlas
	glass.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	glass.vertex_color_use_as_albedo = true
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.05
	world.build_mesh(opaque, glass)
	clock = _time_stage("mesh", clock)
	world.build_collision()
	_time_stage("collision", clock)
	var plant_tex := ImageTexture.create_from_image(Tex.build_plant_atlas())
	var plant_mat := StandardMaterial3D.new()
	plant_mat.albedo_texture = plant_tex
	plant_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	plant_mat.vertex_color_use_as_albedo = true
	plant_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	plant_mat.alpha_scissor_threshold = 0.5
	plant_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	plant_mat.roughness = 1.0
	world.build_cross_mesh(world.plants, plant_mat, 0.95, 4)
	var fire_mat := plant_mat.duplicate() as StandardMaterial3D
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
		var position := Vector3(cell.x + 0.5, cell.y, cell.z + 0.5)
		if position.y > 7.0 or absi(cell.x) > 75 or absi(cell.z) > 75:
			continue
		checkpoint_spots.append(position)
		if position.y <= 3.0 and position.distance_to(Vector3(0.5, 0, 0.5)) < 108.0:
			spawn_spots.append(position)


func apply_quality() -> void:
	if sky == null:
		return
	var profile := Settings.quality_profile()
	sky.apply_quality(profile, _forward_plus)
	var viewport := get_viewport()
	viewport.msaa_3d = profile["msaa"]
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
			var tree: bool = node.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			node.visibility_range_end = profile["trees"] if tree else profile["foliage"]


func _dynamic_resolution(delta: float) -> void:
	if not Settings.dynamic_resolution:
		return
	_dyn_time += delta
	_dyn_frames += 1
	if _dyn_time < 1.0:
		return
	var fps := _dyn_frames / _dyn_time
	_dyn_time = 0.0
	_dyn_frames = 0
	var profile := Settings.quality_profile()
	var target := float(Settings.fps_limit if Settings.fps_limit > 0 else 60)
	if fps < target * 0.85:
		_render_scale -= 0.05
	elif fps > target * 0.97:
		_render_scale += 0.025
	_render_scale = clampf(_render_scale, profile["min_scale"], profile["scale"])
	get_viewport().scaling_3d_scale = _render_scale


# ---------------------------------------------------------------- actors ---

func _build_actors() -> void:
	var look_rng := RandomNumberGenerator.new()
	look_rng.seed = 5150
	for i in MatchState.MAX_PLAYERS:
		var look := Profile.model.look() if i == 0 else Catalog.random_look(look_rng)
		var spawn := spawn_spots[(i * 137) % spawn_spots.size()] + Vector3(0, 0.1, 0)
		var a := _make_actor(i, BOT_NAMES[i] if i > 0 else Profile.model.data["name"], look, spawn)
		a.body.collision_layer = 2
		a.body.collision_mask = 3
		a.body.safe_margin = 0.025
		a.body.max_slides = 3
		actors.append(a)
	player = actors[0]


func _make_actor(i: int, display_name: String, look: Dictionary, spawn: Vector3) -> Actor:
	var a := Actor.new()
	a.id = i
	a.display_name = display_name
	a.is_player = i == 0
	a.is_bot = i != 0
	a.look = look
	a.color = Color(look["shirt"])
	a.spawn = spawn
	a.last_safe = spawn
	a.ai_target = spawn
	var body := CharacterBody3D.new()
	body.name = "Actor%d" % i
	body.position = spawn
	body.floor_snap_length = 0.3
	body.floor_max_angle = deg_to_rad(50.0)
	add_child(body)
	var shape := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.32
	cap.height = 1.85
	shape.shape = cap
	shape.position.y = 0.925
	body.add_child(shape)
	var rig := Avatar.new()
	rig.name = "Avatar"
	rig.build_look(look, cloth_tex)
	body.add_child(rig)
	var badge := Label3D.new()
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
	var glow := OmniLight3D.new()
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
	player.display_name = Profile.model.data["name"]
	player.badge.text = player.display_name


func _on_profile_changed() -> void:
	if player == null:
		return
	if match_state.phase != MatchState.Phase.PLAYING and player.id == 0:
		var new_look := Profile.model.look()
		if new_look != player.look:
			apply_player_look()
	player.display_name = Profile.model.data["name"]


func set_giant(a: Actor, on: bool) -> void:
	a.giant = on
	a.rig.scale = Vector3.ONE * (1.6 if on else 1.0)
	var cap := a.shape.shape as CapsuleShape3D
	cap.radius = 0.5 if on else 0.32
	cap.height = 2.95 if on else 1.85
	a.shape.position.y = 1.48 if on else 0.925
	a.badge.position.y = 3.6 if on else 2.3


# ------------------------------------------------------------ menu state ---

func enter_menu(screen := "home") -> void:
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
		var show := a.id == 0 or a.id <= 6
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
		var a := _menu_runners[i]
		var angle := _menu_clock * 0.55 + i * TAU / _menu_runners.size()
		var loop: Dictionary = map_info["menu_loop"]
		var radius: Vector2 = loop["radius"]
		var pos: Vector3 = loop["center"] + Vector3(cos(angle) * radius.x, 0.0, sin(angle) * radius.y)
		var tangent := Vector3(-sin(angle) * radius.x, 0.0, cos(angle) * radius.y).normalized()
		a.body.global_position = pos
		a.rig.rotation.y = atan2(-tangent.x, -tangent.z)
		a.rig.animate(delta, 5.5, true, false)
	props.update(delta)
	sky.set_mood(0.0, 0.0, delta)
	cam.update(delta)


# ------------------------------------------------------------ match flow ---

func balance_time() -> float:
	var duration: float = mode["duration"]
	if duration <= 0.0:
		return minf(match_state.elapsed, 110.0)
	return match_state.elapsed * MatchState.DURATION / duration


## Starts an offline match. `arena` overrides the saved arena choice ("random" allowed);
## when the arena changes this awaits the rebuild before the match begins.
func start_mode(id: String, with_countdown := true, arena := "") -> void:
	network.leave()
	var wanted := resolve_arena(arena if arena != "" else Profile.model.arena_choice())
	if wanted != arena_id:
		await load_arena(wanted)
	mode_id = id
	mode = Modes.get_mode(id)
	match_count = int(mode["players"])
	roster = {0: Profile.model.data["name"]}
	match_seed = randi()
	player = actors[0]
	_start_match(with_countdown)


func _start_match(with_countdown := true) -> void:
	for rule in rules.duplicate():
		_deactivate_rule(rule)
	practice_mode = mode_id == "practice"
	rng.seed = match_seed if match_seed != 0 else randi()
	match_state.start(match_count, float(mode["duration"]))
	rules.assign(["TAG"])
	rule_pool.assign(["RED LIGHT", "FLOOR IS LAVA", "HOT POTATO", "GIANT", "ICE FLOOR", "DARKNESS"])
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
	var bot_rng := RandomNumberGenerator.new()
	bot_rng.seed = rng.seed + 99
	var used: Array[Vector3] = []
	for a in actors:
		var in_match := a.id < match_count
		a.is_player = a.id == player.id
		a.peer_id = network.peer_for_slot(a.id) if network.mode != "offline" else (1 if a.is_player else 0)
		a.is_bot = a.peer_id == 0
		a.display_name = roster.get(a.id, BOT_NAMES[a.id])
		a.badge.text = a.display_name
		a.reset_match_state()
		a.skill = bot_rng.randf_range(0.25, 0.95)
		if a.is_player and a.id == 0:
			apply_player_look()
			var loadout := Profile.model.loadout()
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
				var clear := spawn_clear(spawn + Vector3(0, 0.12, 0))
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
	var title := "RECESS STARTS!" if not practice_mode else "TRAINING YARD"
	hud.announce(title, "15 points each. Checkpoints +3. Mistakes -1. Last one standing wins!", UiKit.GREEN, 2, "bell")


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
	var winners := match_state.winners()
	var place := match_state.rank(player.id) if not match_state.alive.is_empty() else match_count
	var won := winners.has(player.id)
	var survived := match_state.elapsed if match_state.is_alive(player.id) else maxf(0.0, match_state.eliminated_at[player.id])
	var report := {
		"mode": mode_id, "place": place, "players": match_count, "won": won,
		"tags": player.tags, "coins": player.coins, "checkpoints": player.checkpoints,
		"mistakes": match_state.mistakes[player.id] if player.id < match_state.mistakes.size() else 0,
		"survived": survived, "powers_used": player.powers_used, "potato_passes": player.potato_passes,
		"red_lights": player.red_survived, "combo_max": player.combo_max,
		"winner": actors[winners[0]].display_name if not winners.is_empty() else "",
	}
	var rewards := Profile.model.apply_match(report, Profile.today())
	Profile.commit()
	if network.mode == "host":
		network.send_snapshot(Snapshot.pack(self), true)
	match_state.phase = MatchState.Phase.FINISHED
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


func _physics_process(delta: float) -> void:
	if player == null or not arena_ready or match_state.phase != MatchState.Phase.PLAYING:
		return
	if network.mode == "client":
		_client_tick(delta)
		return
	if countdown > 0.0:
		_countdown_tick(delta)
		return
	var was_sudden := match_state.sudden_death
	if practice_mode:
		match_state.elapsed += delta
	else:
		match_state.tick(delta)
	if not was_sudden and match_state.sudden_death:
		pickups.hide_all()
		hud.announce("SUDDEN DEATH!", "No more checkpoints. The ring closes until one remains.", UiKit.PINK, 3, "eliminated")
		Sfx.play("finish")
		Sfx.set_music_tension(1.0)
	round_clock += delta
	hazard_recovery = maxf(0.0, hazard_recovery - delta)
	_music_clock -= delta
	if _music_clock <= 0.0:
		_music_clock = 0.5
		var alive_share = float(match_state.alive_count()) / float(maxi(match_count, 1))
		var heat = 0.12 + 0.16 * float(rules.size() - 1) + 0.45 * (1.0 - alive_share) + (0.2 if is_it(player.id) else 0.0) + (0.15 if bell_timer < 5.0 else 0.0)
		Sfx.set_music_tension(1.0 if match_state.sudden_death else clampf(heat, 0.0, 1.0))
	bell_timer -= delta
	_update_tag_round(delta)
	if bell_timer <= 4.0 and not preview_announced:
		preview_announced = true
		Sfx.play("warning")
	if bell_timer <= 0.0:
		ring_bell()
	_update_rules(delta)
	ring_radius = Balance.radius(balance_time()) if not practice_mode else Balance.radius(0.0)
	_rebuild_nearby()
	path_budget = 1
	for a in actors:
		if match_state.phase != MatchState.Phase.PLAYING:
			break
		_update_actor(a, delta)
	if match_state.phase == MatchState.Phase.FINISHED:
		finish_match()
		return
	_update_potato(delta)
	pickups.update(delta)
	_repair_roles()
	_update_props(delta)
	cam.update(delta)
	hud.update(delta)
	_threat_audio(delta)
	snapshot_timer -= delta
	if snapshot_timer <= 0.0:
		snapshot_timer = 0.1
		if network.mode == "host":
			network.send_snapshot(Snapshot.pack(self))


func _countdown_tick(delta: float) -> void:
	var before := ceili(countdown)
	countdown = maxf(0.0, countdown - delta)
	var after := ceili(countdown)
	if after != before and after > 0:
		Sfx.play("countdown")
		hud.show_countdown(after)
	if countdown <= 0.0:
		hud.show_countdown(0)
		_begin_play_feedback()
	for a in actors:
		if a.body.visible:
			a.rig.animate(delta, 0.0, true, false)
	if countdown > 0.0 and before == ceili(COUNTDOWN) and is_equal_approx(countdown + delta, COUNTDOWN):
		hud.show_countdown(before)
	_update_props(delta)
	cam.update(delta)
	hud.update(delta)


func _threat_audio(delta: float) -> void:
	_heartbeat -= delta
	if _heartbeat > 0.0 or not match_state.is_alive(player.id) or is_it(player.id):
		return
	var threat := nearest_it(player, 6.0)
	if threat != null:
		var d := threat.body.global_position.distance_to(player.body.global_position)
		Sfx.play("heartbeat", 1.0, -4.0 - d)
		_heartbeat = lerpf(0.45, 0.9, d / 6.0)


# --------------------------------------------------------------- actors ---

func _update_actor(a: Actor, delta: float) -> void:
	if not match_state.is_alive(a.id):
		return
	a.checkpoint_cd = maxf(0.0, a.checkpoint_cd - delta)
	a.hit_cd = maxf(a.hit_cd - delta, 0.0)
	a.rule_cd = maxf(a.rule_cd - delta, 0.0)
	a.stun = maxf(a.stun - delta, 0.0)
	a.no_tag_back = maxf(a.no_tag_back - delta, 0.0)
	a.jump_buffer = maxf(a.jump_buffer - delta, 0.0)
	a.protection = maxf(a.protection - delta, 0.0)
	a.impact_cd = maxf(a.impact_cd - delta, 0.0)
	a.pass_cd = maxf(a.pass_cd - delta, 0.0)
	a.pass_back_cd = maxf(a.pass_back_cd - delta, 0.0)
	a.red_reaction = maxf(a.red_reaction - delta, 0.0)
	if a.combo_t > 0.0:
		a.combo_t -= delta
		if a.combo_t <= 0.0:
			a.combo = 0
	powers.tick(a, delta)
	if a.attack_windup > 0.0:
		a.attack_windup = maxf(a.attack_windup - delta, 0.0)
		if a.attack_windup <= 0.0:
			_resolve_attack(a)
	var body := a.body
	var frozen := is_frozen()
	var wish := _control_wish(a, delta)
	if frozen:
		if (wish.length() > 0.15 or a.jump_buffer > 0.0) and not a.red_penalized:
			a.red_penalized = true
			_rule_break(a, "MOVED ON RED LIGHT!", false)
			if a.is_player:
				hud.red_caught()
		wish = Vector3.ZERO
		a.move_vel = Vector3.ZERO
		a.jump_buffer = 0.0
		if not match_state.is_alive(a.id):
			return
	elif a.is_bot:
		powers.bot_think(a, delta)
	var on_floor := body.is_on_floor()
	var speed := RUN_SPEED * (0.62 if a.giant else 1.0)
	if is_it(a.id):
		speed *= 1.08
	if a.sneak_t > 0.0:
		speed *= 1.2
	var accel := 55.0 if on_floor else 22.0
	if on_floor and rules.has("ICE FLOOR"):
		accel = 5.5
	if a.stun > 0.0:
		accel *= 0.25
	a.move_vel = a.move_vel.move_toward(wish * speed, accel * delta)
	a.knock = a.knock.move_toward(Vector3.ZERO, (5.0 if rules.has("ICE FLOOR") and a.dash_t <= 0.0 else 20.0) * delta)
	var vy := body.velocity.y
	if on_floor:
		a.coyote = 0.12
		if vy <= 0.0:
			vy = -0.5
	else:
		a.coyote = maxf(a.coyote - delta, 0.0)
		vy -= GRAVITY * delta
	if a.jump_buffer > 0.0 and a.coyote > 0.0 and not frozen:
		vy = JUMP_VELOCITY * (1.15 if a.giant else 1.0)
		a.jump_buffer = 0.0
		a.coyote = 0.0
		if a.is_player:
			Sfx.play("jump", 1.0, -10.0)
	body.velocity = Vector3(a.move_vel.x + a.knock.x, vy, a.move_vel.z + a.knock.z)
	body.move_and_slide()
	var hv := Vector3(body.velocity.x, 0, body.velocity.z)
	if a.is_player or a.peer_id > 1:
		var look_yaw := cam.yaw if a.is_player else a.control_yaw
		var look_pitch := -cam.pitch if a.is_player else a.control_pitch
		var facing := atan2(-wish.x, -wish.z) if wish.length_squared() > 0.04 else look_yaw
		if a.attack_windup > 0.0:
			facing = look_yaw
		if a.dash_t <= 0.0:
			a.rig.rotation.y = lerp_angle(a.rig.rotation.y, facing, 1.0 - exp(-18.0 * delta))
		a.control_yaw = look_yaw
		a.control_pitch = look_pitch
		a.rig.look_toward(look_yaw, look_pitch)
	elif a.move_vel.length() > 0.4 and a.dash_t <= 0.0:
		a.rig.rotation.y = lerp_angle(a.rig.rotation.y, atan2(-a.move_vel.x, -a.move_vel.z), clampf(delta * 12.0, 0.0, 1.0))
	a.rig.animate(delta, hv.length(), body.is_on_floor(), frozen)
	a.rig.set_protected(a.protection > 0.0 or (is_it(a.id) and a.no_tag_back > 0.0))
	var pos := body.global_position
	if body.is_on_floor() and pos.y >= 0.9:
		a.last_safe = pos
	if is_it(a.id) and not red_active() and hazard_recovery <= 0.0 and a.protection <= 0.0:
		a.tag_timer -= delta
		if a.tag_timer <= 0.0:
			_rule_break(a, "HELD IT TOO LONG!", false)
			a.tag_timer = Balance.tag_timeout(balance_time())
	if not practice_mode and balance_time() >= 120.0 and a.protection <= 0.0:
		if Vector2(pos.x, pos.z).distance_to(Balance.CENTER) > ring_radius:
			a.outside_time += delta
			if a.outside_time >= Balance.outside_grace(match_state.sudden_death):
				_rule_break(a, "OUTSIDE THE RECESS RING!", false)
				a.outside_time = 0.0
		else:
			a.outside_time = 0.0
	if lava_hot() and body.is_on_floor() and pos.y < lava_level + 0.25:
		_rule_break(a, "TOUCHED THE LAVA!", true)
	if pos.y < -8.0:
		_rule_break(a, "FELL OUT OF THE YARD!", true)
	if not a.is_player and a.body.visible:
		var d := camera.global_position.distance_to(pos)
		a.badge.visible = d < 13.0 and d > 2.5
		a.badge.modulate = UiKit.RED if is_it(a.id) else Color(1, 1, 1, 0.92)


func _control_wish(a: Actor, delta: float) -> Vector3:
	if a.is_player:
		return _player_wish(a)
	if a.peer_id > 1 and network.mode == "host":
		var input := network.consume_input(a.id)
		a.control_yaw = input["yaw"]
		a.control_pitch = input["pitch"]
		a.control_jump_held = input.get("jump_held", false)
		if input["jump"]:
			a.jump_buffer = 0.14
		if input["hit"]:
			attack(a)
		if input["pass"]:
			try_pass_potato(a)
		var wish: Vector2 = input["wish"]
		return Vector3(wish.x, 0, wish.y).rotated(Vector3.UP, a.control_yaw)
	return BotBrain.wish(self, a, delta)


func _player_wish(a: Actor) -> Vector3:
	if menu.is_blocking() or not match_state.is_alive(a.id):
		return Vector3.ZERO
	var input: Vector2 = touch.movement_input()
	if Input.is_action_just_pressed("jump"):
		a.jump_buffer = 0.14
	if Input.is_action_just_pressed("hit"):
		attack(a)
	if Input.is_action_just_pressed("pass_potato"):
		try_pass_potato(a)
	if Input.is_action_just_pressed("power_1"):
		powers.use(a, 0)
	if Input.is_action_just_pressed("power_2"):
		powers.use(a, 1)
	if practice_mode and Input.is_action_just_pressed("bell"):
		ring_bell()
	return Vector3(input.x, 0, input.y).rotated(Vector3.UP, cam.yaw)


func cam_forward() -> Vector3:
	return cam.forward_flat()


func camera_actor() -> Actor:
	if match_state.alive.is_empty() or match_state.is_alive(player.id):
		return player
	if match_state.is_alive(spectator_id):
		return actors[spectator_id]
	for id in match_state.standings():
		if match_state.is_alive(id):
			spectator_id = id
			return actors[id]
	return player


func cycle_spectator(direction: int) -> void:
	var alive_ids: Array[int] = []
	for a in actors:
		if match_state.is_alive(a.id):
			alive_ids.append(a.id)
	if alive_ids.is_empty():
		return
	var index := alive_ids.find(spectator_id)
	spectator_id = alive_ids[posmod(index + direction, alive_ids.size())]
	cam.pivot = Vector3.ZERO


# -------------------------------------------------------------- queries ---

## Squid-style bib number: the local player is always 456.
func player_number(a: Actor) -> String:
	return "456" if a.is_player else "%03d" % (a.id + 1)


func is_it(id: int) -> bool:
	return it_ids.has(id)


func it_actors() -> Array[Actor]:
	var out: Array[Actor] = []
	for id in it_ids:
		if int(id) < actors.size() and match_state.is_alive(int(id)):
			out.append(actors[int(id)])
	return out


func is_frozen() -> bool:
	return red_active() and red_grace <= 0.0


func red_active() -> bool:
	return red_light and rules.has("RED LIGHT") and hazard_recovery <= 0.0


func lava_hot() -> bool:
	return rules.has("FLOOR IS LAVA") and lava_level > 0.05 and hazard_recovery <= 0.0


func _rebuild_nearby() -> void:
	nearby_cells.clear()
	for a in actors:
		if not match_state.is_alive(a.id):
			continue
		var cell := Vector2i(floori(a.body.position.x / 8.0), floori(a.body.position.z / 8.0))
		if not nearby_cells.has(cell):
			nearby_cells[cell] = []
		nearby_cells[cell].append(a)


func nearby(position: Vector3, reach: float) -> Array[Actor]:
	var result: Array[Actor] = []
	var center := Vector2i(floori(position.x / 8.0), floori(position.z / 8.0))
	var radius := ceili(reach / 8.0)
	for x in range(center.x - radius, center.x + radius + 1):
		for z in range(center.y - radius, center.y + radius + 1):
			for a: Actor in nearby_cells.get(Vector2i(x, z), []):
				result.append(a)
	return result


func nearby_count(position: Vector3, reach: float) -> int:
	var count := 0
	for a in nearby(position, reach):
		if a.body.global_position.distance_to(position) < reach:
			count += 1
	return count


func nearest_it(a: Actor, max_distance: float) -> Actor:
	var best: Actor = null
	var best_distance := max_distance
	for other in it_actors():
		if other == a:
			continue
		var d := other.body.global_position.distance_to(a.body.global_position)
		if d < best_distance:
			best_distance = d
			best = other
	return best


## Closest valid prey for IT or the potato holder. Sneaking and bubbled players are ignored.
func nearest_target(a: Actor) -> Actor:
	var best: Actor = null
	var best_distance := INF
	var for_tag := is_it(a.id)
	for other in actors:
		if other == a or not match_state.is_alive(other.id) or other.protection > 0.0:
			continue
		if a.is_bot and (other.sneak_t > 0.0 or other.shield_t > 0.0):
			continue
		if for_tag and (is_it(other.id) or (other.id == a.last_tagger and a.no_tag_back > 0.0)):
			continue
		var distance := other.body.global_position.distance_squared_to(a.body.global_position)
		if distance < best_distance:
			best_distance = distance
			best = other
	return best


func clear_line(from: Vector3, to: Vector3, exclude: Array[RID] = []) -> bool:
	var query := PhysicsRayQueryParameters3D.create(from, to, 1)
	query.exclude = exclude
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func spawn_clear(position: Vector3) -> bool:
	var shape := CapsuleShape3D.new()
	shape.radius = 0.34
	shape.height = 1.85
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY, position + Vector3(0, 1.045, 0))
	query.collision_mask = 1
	return get_world_3d().direct_space_state.intersect_shape(query).is_empty()


# --------------------------------------------------------------- combat ---

func attack(a: Actor) -> void:
	if match_state.phase != MatchState.Phase.PLAYING or countdown > 0.0 or a.hit_cd > 0.0 or not match_state.is_alive(a.id) or red_active() or a.protection > 0.0:
		return
	a.hit_cd = 0.65 if a.giant else 0.55
	a.attack_windup = 0.2 if a.giant else 0.12
	a.attack_direction = cam_forward() if a.is_player else (Vector3(-sin(a.control_yaw), 0, -cos(a.control_yaw)) if a.peer_id > 1 else a.forward())
	a.rig.prepare_attack(a.attack_windup)


func _resolve_attack(a: Actor) -> void:
	if not match_state.is_alive(a.id) or red_active() or match_state.phase != MatchState.Phase.PLAYING:
		return
	a.rig.swing()
	if a.is_player:
		Sfx.play("swish", 1.0, -8.0)
	var victim := _aimed_target(a, 2.8 * a.scale_factor(), a.attack_direction, false)
	if victim != null:
		_hit(a, victim)
	elif a.is_player:
		fx.pop_text("MISS", a.body.global_position + Vector3(0, 2.1, 0), Color("#d6f6ff"), 0.005, 0.5)


func _aimed_target(a: Actor, reach: float, forward: Vector3, passing: bool) -> Actor:
	var best: Actor = null
	var best_score := INF
	for o in nearby(a.body.global_position, reach):
		if o == a or not match_state.is_alive(o.id) or o.protection > 0.0:
			continue
		if passing and o.id == a.last_passer and a.pass_back_cd > 0.0:
			continue
		if not passing and is_it(a.id) and (is_it(o.id) or (o.id == a.last_tagger and a.no_tag_back > 0.0)):
			continue
		var d := o.body.global_position - a.body.global_position
		if absf(d.y) > 2.2 * a.scale_factor():
			continue
		d.y = 0
		var dist := d.length()
		if dist > reach:
			continue
		var facing := forward.dot(d.normalized()) if dist > 0.1 else 1.0
		if facing < 0.45 or not _clear_contact(a, o):
			continue
		var score := dist - facing
		if score < best_score:
			best_score = score
			best = o
	return best


func _clear_contact(a: Actor, b: Actor) -> bool:
	return clear_line(a.body.global_position + Vector3(0, 1.15, 0), b.body.global_position + Vector3(0, 1.15, 0), [a.body.get_rid(), b.body.get_rid()])


func _hit(attacker: Actor, victim: Actor) -> void:
	if match_state.phase != MatchState.Phase.PLAYING or not match_state.is_alive(attacker.id) or not match_state.is_alive(victim.id) or victim.protection > 0.0 or red_active():
		return
	var hit_pos := victim.body.global_position + Vector3(0, 1.3, 0)
	if victim.shield_t > 0.0:
		fx.pop_text("BLOCKED!", hit_pos + Vector3(0, 0.6, 0), UiKit.PURPLE, 0.01)
		fx.ring_wave(hit_pos, UiKit.PURPLE, 1.6, 0.25)
		if attacker.is_player or victim.is_player:
			Sfx.play("shield", 1.3)
		return
	var dir := victim.body.global_position - attacker.body.global_position
	dir.y = 0
	if dir.length() < 0.05:
		dir = attacker.forward()
	dir = dir.normalized()
	var force := 10.0 * (2.1 if attacker.giant else 1.0) * (0.5 if victim.giant else 1.0)
	if victim.impact_cd > 0.0:
		force *= 0.3
	victim.knock = (victim.knock + dir * force).limit_length(22.0)
	if victim.impact_cd <= 0.0:
		victim.body.velocity.y = maxf(victim.body.velocity.y, 5.5 * (1.4 if attacker.giant else 1.0))
	victim.impact_cd = 0.8
	victim.stun = 0.35
	victim.rig.hurt()
	fx.poof(hit_pos, Color.WHITE, 16)
	fx.pop_text(["BONK!", "POW!", "BOP!", "WHAM!"][rng.randi_range(0, 3)], hit_pos + Vector3(0, 0.6, 0), UiKit.GOLD)
	if attacker.is_player or victim.is_player:
		cam.add_shake(0.25 * (2.0 if attacker.giant else 1.0))
		Sfx.play("hit")
		Settings.vibrate(30)
	if is_it(attacker.id) and not is_it(victim.id) and not (victim.id == attacker.last_tagger and attacker.no_tag_back > 0.0):
		var rewarded := match_state.elapsed - victim.last_tag_cost_at >= Balance.TAG_REPEAT_SECONDS and victim.rule_cd <= 0.0
		if rewarded:
			victim.last_tag_cost_at = match_state.elapsed
			attacker.tags += 1
			_rule_break(victim, "TAGGED!", false)
		if match_state.is_alive(victim.id):
			_set_it(victim.id, attacker.id, true)
		if rewarded:
			add_combo(attacker, 2)
			on_coin(attacker, 2, hit_pos)
		elif attacker.is_player:
			hud.announce("IT PASSED", "Repeat tag: no extra point lost or Bells awarded.", UiKit.CYAN, 1, "tag")
	if potato_holder == attacker.id:
		_transfer_potato(attacker, victim)


func _set_it(new_id: int, from_id: int, announce: bool) -> void:
	if not match_state.is_alive(new_id):
		return
	if from_id >= 0:
		it_ids.erase(from_id)
		actors[from_id].tag_timer = 0.0
	it_ids[new_id] = true
	var a := actors[new_id]
	a.tag_timer = tag_round_timer
	a.last_tagger = from_id
	a.no_tag_back = Balance.TAG_RETURN_GRACE
	a.it_assignments += 1
	a.last_it_round = tag_round
	if announce:
		if a.is_player:
			hud.you_are_it(actors[from_id].display_name if from_id >= 0 else "")
			Sfx.play("tagged")
			Settings.vibrate(60)
		elif from_id == player.id:
			hud.you_tagged(a.display_name)
			Sfx.play("score")
		network.send_feedback(new_id, "YOU'RE IT!", "Tag someone before your timer expires.", UiKit.RED)
	elif a.is_player:
		hud.you_are_it("")


func _repair_roles() -> void:
	if network.mode == "client" or match_state.phase != MatchState.Phase.PLAYING:
		return
	for id in it_ids.keys():
		if not match_state.is_alive(int(id)):
			it_ids.erase(id)
	if it_ids.is_empty() and tag_break <= 0.0:
		_start_tag_round()


## Rotate IT toward players with the least exposure, randomizing equal histories.
## One shared countdown starts. Passing IT
## never resets it; whoever is IT when it reaches zero is eliminated.
func _start_tag_round() -> void:
	var alive_now := match_state.alive_count()
	if alive_now <= 1:
		return
	var target_count := mini(maxi(1, ceili(alive_now * 0.08)), alive_now - 1)
	tag_round += 1
	tag_round_timer = Balance.tag_timeout(balance_time())
	var candidates: Array[int] = []
	for a in actors:
		if match_state.is_alive(a.id) and a.protection <= 0.0:
			candidates.append(a.id)
	if candidates.size() < target_count:
		candidates.clear()
		for a in actors:
			if match_state.is_alive(a.id):
				candidates.append(a.id)
	for i in target_count:
		if candidates.is_empty():
			break
		var eligible: Array[int] = []
		var fewest := 1000000
		var oldest := 1000000
		for id in candidates:
			var a: Actor = actors[id]
			if a.it_assignments < fewest or (a.it_assignments == fewest and a.last_it_round < oldest):
				fewest = a.it_assignments
				oldest = a.last_it_round
				eligible.clear()
			if a.it_assignments == fewest and a.last_it_round == oldest:
				eligible.append(id)
		var chosen := eligible[rng.randi_range(0, eligible.size() - 1)]
		_set_it(chosen, -1, false)
		candidates.erase(chosen)
	if tag_round > 1 and match_state.elapsed > 1.0:
		hud.announce("TAG ROUND %d" % tag_round, "%d new IT  ·  %ds on the clock" % [it_ids.size(), ceili(tag_round_timer)], UiKit.GOLD, 1, "tag")


## Runs the shared IT countdown (host/offline). Frozen during red light because nobody can pass.
func _update_tag_round(delta: float) -> void:
	if network.mode == "client":
		return
	tag_break = maxf(0.0, tag_break - delta)
	if it_ids.is_empty():
		return
	if not red_active():
		tag_round_timer = maxf(0.0, tag_round_timer - delta)
	for id in it_ids:
		actors[int(id)].tag_timer = tag_round_timer
	if tag_round_timer > 0.0:
		return
	var caught: Array[Actor] = it_actors()
	for a in actors:
		if match_state.is_alive(a.id) and not is_it(a.id):
			a.tag_rounds += 1
	rounds_survived = player.tag_rounds
	it_ids.clear()
	tag_break = 3.0
	var names := []
	for a in caught:
		names.append(a.display_name)
		fx.ring_wave(a.body.global_position + Vector3(0, 1.0, 0), UiKit.RED, 3.0, 0.4)
		fx.pop_text("BOOM!", a.body.global_position + Vector3(0, 2.6, 0), UiKit.RED, 0.02)
		if practice_mode:
			a.rule_cd = 0.0
			a.protection = 0.0
			_rule_break(a, "STILL IT AT ZERO!", false)
		elif match_state.is_alive(a.id):
			a.last_penalty = "STILL IT AT ZERO!"
			match_state.eliminate(a.id)
			a.lives = 0
			if a.is_player:
				hud.penalty("STILL IT AT ZERO!", 0)
			network.send_feedback(a.id, "BOOM! YOU WERE IT", "The tag timer ran out.", UiKit.RED)
			_eliminate_actor(a)
	if not caught.is_empty():
		cam.add_shake(0.2)
		Sfx.play("stomp", 0.8, -4.0)
		hud.announce("BOOM! TAG ROUND OVER", ", ".join(names) + (" lost points" if practice_mode else " eliminated") + ". New IT in 3s.", UiKit.RED, 2, "eliminated")


func _rule_break(a: Actor, reason: String, teleport: bool) -> void:
	if match_state.phase != MatchState.Phase.PLAYING or not match_state.is_alive(a.id) or a.rule_cd > 0.0 or a.protection > 0.0:
		return
	a.last_penalty = reason
	a.rule_cd = Balance.PENALTY_GRACE
	var eliminated := match_state.penalize(a.id)
	a.lives = match_state.scores[a.id]
	a.combo = 0
	a.combo_t = 0.0
	if a.body.global_position.distance_to(camera.global_position) < 25.0:
		fx.pop_text("-1", a.body.global_position + Vector3(0, 2.8, 0), UiKit.PINK, 0.008)
	a.rig.hurt()
	if a.is_player:
		Sfx.play("penalty")
		Settings.vibrate(50)
		hud.penalty(reason, match_state.scores[a.id])
		cam.add_shake(0.2)
	network.send_feedback(a.id, reason, "%d points left" % match_state.scores[a.id], UiKit.PINK)
	if eliminated:
		_eliminate_actor(a)
	elif teleport:
		_teleport_safe(a)


func _teleport_safe(a: Actor) -> void:
	var target := a.last_safe
	if target.y < 0.9 or Vector2(target.x, target.z).distance_to(Balance.CENTER) > ring_radius:
		target = navigation.nearest_safe(a.body.global_position, a.giant)
		if Vector2(target.x, target.z).distance_to(Balance.CENTER) > ring_radius:
			var closest := INF
			for spot in checkpoint_spots:
				if spot.y < 0.9 or Vector2(spot.x, spot.z).distance_to(Balance.CENTER) > ring_radius:
					continue
				var distance := spot.distance_squared_to(a.body.global_position)
				if distance < closest:
					closest = distance
					target = spot
	a.body.global_position = target + Vector3(0, 0.15, 0)
	a.body.reset_physics_interpolation()
	a.body.velocity = Vector3.ZERO
	a.move_vel = Vector3.ZERO
	a.knock = Vector3.ZERO
	a.protection = 0.9
	a.path.clear()
	a.repath = 0.0


func _eliminate_actor(a: Actor) -> void:
	if a.elimination_recorded:
		return
	a.elimination_recorded = true
	a.body.visible = false
	a.shape.set_deferred("disabled", true)
	a.body.velocity = Vector3.ZERO
	a.move_vel = Vector3.ZERO
	a.knock = Vector3.ZERO
	a.attack_windup = 0.0
	powers.clear(a)
	it_ids.erase(a.id)
	fx.poof(a.body.global_position + Vector3(0, 1.0, 0), a.color, 24)
	var place := match_state.alive_count() + 1
	var forfeited := 0
	if not practice_mode:
		forfeited = Balance.PRIZE_STAKE
		prize_pool += forfeited
		props.add_prize(prize_pool, float(match_count - match_state.alive_count()) / float(maxi(match_count - 1, 1)))
		Sfx.play("prize", 1.0, -6.0 if a.is_player else -12.0)
	hud.player_out(a, place, forfeited)
	if potato_holder == a.id:
		_spawn_potato(a.id)
	if a.is_player:
		spectator_id = -1
		cycle_spectator(1)
		Sfx.play("eliminated")
		hud.show_eliminated(match_state.rank(a.id), match_count)
	else:
		_check_milestones()


func on_remote_elimination(a: Actor) -> void:
	hud.feed("%s is out" % a.display_name, UiKit.MUTED)
	if a.is_player:
		cycle_spectator(1)
		hud.show_eliminated(match_state.rank(a.id), match_count)


func _check_milestones() -> void:
	if not match_state.is_alive(player.id):
		return
	var alive := match_state.alive_count()
	for milestone: int in MILESTONES:
		if alive <= milestone and not _milestones_hit.has(milestone) and match_count > milestone:
			_milestones_hit[milestone] = true
			hud.milestone(milestone)
			Sfx.play("milestone")
			return


# ---------------------------------------------------- pickups and combos ---

func on_coin(a: Actor, value: int, pos: Vector3) -> void:
	var gained := value * a.combo_multiplier()
	a.coins += gained
	add_combo(a, 1)
	if not a.is_player:
		return
	Sfx.play("coin_big" if value > 1 else "coin", 1.0 + minf(a.combo, 15) * 0.03, -2.0)
	hud.coin_pop(pos, gained)
	if value > 1 or gained > 1:
		fx.pop_text("+%d" % gained, pos + Vector3(0, 0.5, 0), UiKit.GOLD, 0.007, 0.6)


func opening_goal_available(a: Actor) -> bool:
	return not practice_mode and match_state.phase == MatchState.Phase.PLAYING and match_state.is_alive(a.id) and match_state.elapsed < Balance.OPENING_SECONDS and not a.opening_claimed


func on_checkpoint(a: Actor, pos: Vector3) -> void:
	var opening := opening_goal_available(a)
	if opening:
		a.opening_claimed = true
		a.coins += Balance.OPENING_BELLS
	fx.ring_wave(pos + Vector3(0, 0.1, 0), UiKit.CYAN, 2.4, 0.4)
	if a.body.global_position.distance_to(camera.global_position) < 25.0:
		fx.pop_text("+3" if match_state.scores[a.id] < 15 else "MAX 15", pos + Vector3(0, 2.0, 0), UiKit.GREEN, 0.012)
	if a.is_player:
		Sfx.play("score")
		add_combo(a, 2)
		hud.checkpoint(match_state.scores[a.id])
		Settings.vibrate(20)
		if opening:
			hud.announce("OPENING GOAL!", "+%d Bells kept. Checkpoints now restore points." % Balance.OPENING_BELLS, UiKit.GOLD, 2, "check")
	network.send_feedback(a.id, "OPENING GOAL!" if opening else "CHECKPOINT", "+%d Bells kept" % Balance.OPENING_BELLS if opening else "%d / 15 points" % match_state.scores[a.id], UiKit.GREEN)


func add_combo(a: Actor, amount: int) -> void:
	var before := a.combo_multiplier()
	a.combo += amount
	a.combo_t = 4.0
	a.combo_max = maxi(a.combo_max, a.combo)
	if not a.is_player:
		return
	var after := a.combo_multiplier()
	if after > before:
		hud.combo_up(after)
		Sfx.play("milestone", 1.0 + after * 0.08, -4.0)


# ---------------------------------------------------------------- rules ---

func ring_bell() -> void:
	if match_state.phase != MatchState.Phase.PLAYING:
		return
	bell_count += 1
	bell_timer = Balance.bell_interval(balance_time())
	preview_announced = false
	hazard_recovery = 4.0
	red_light = false
	red_grace = 0.0
	red_timer = 4.0
	amber_warned = false
	props.ring_bell()
	cam.add_shake(0.25)
	Sfx.play("bell")
	fx.pop_text("DING!", props.bell_pivot.global_position + Vector3(0, 1.0, 0), Color("#fff2a0"), 0.03)
	var removed := pending_remove
	if pending_remove != "":
		rules.erase(pending_remove)
		_deactivate_rule(pending_remove)
	var added := pending_rule
	if pending_rule != "":
		rules.append(pending_rule)
		_activate_rule(pending_rule)
		rule_pool.erase(pending_rule)
		rule_pool.append(pending_rule)
	hud.bell_rang(added, removed)
	if bell_count % 4 == 0:
		for a in actors:
			if match_state.is_alive(a.id) and match_state.scores[a.id] < 8:
				match_state.scores[a.id] += 1
				a.lives = match_state.scores[a.id]
		hud.announce("RECESS BELL", "A hazard lifted. Players below 8 points recover +1.", UiKit.GREEN, 2, "bell")
	hud.refresh_rules()
	_plan_next_rule()
	for a in actors:
		a.repath = 0.0


func _plan_next_rule() -> void:
	pending_remove = ""
	pending_rule = ""
	var max_modifiers := 2 if balance_time() < 420.0 else MAX_MODIFIERS
	if rules.size() > max_modifiers or ((bell_count + 1) % 4 == 0 and rules.size() > 1):
		pending_remove = rules[1]
	if (bell_count + 1) % 4 == 0:
		return
	for candidate in rule_pool:
		if rules.has(candidate) or candidate == pending_remove:
			continue
		var allowed := true
		for conflict in Rules.info(candidate).get("conflicts", []):
			if rules.has(conflict) and conflict != pending_remove:
				allowed = false
		if allowed:
			pending_rule = candidate
			return


func _deactivate_rule(rule: String) -> void:
	match rule:
		"RED LIGHT":
			red_light = false
			red_grace = 0.0
			amber_warned = false
		"FLOOR IS LAVA":
			lava_level = -0.6
			props.set_lava_level(lava_level, false)
			navigation.set_lava(false)
		"HOT POTATO":
			potato_holder = -1
			potato_timer = 0.0
			props.potato.visible = false
		"GIANT":
			for a in actors:
				if a.giant:
					set_giant(a, false)
		"ICE FLOOR":
			props.ice_plane.visible = false


func _activate_rule(rule: String) -> void:
	match rule:
		"RED LIGHT":
			red_light = false
			red_timer = 4.0
		"FLOOR IS LAVA":
			lava_level = -0.6
			props.set_lava_level(lava_level, true)
		"HOT POTATO":
			_spawn_potato()
		"GIANT":
			var candidates: Array[Actor] = []
			for o in actors:
				if match_state.is_alive(o.id):
					candidates.append(o)
			if not candidates.is_empty():
				var giant := candidates[rng.randi_range(0, candidates.size() - 1)]
				set_giant(giant, true)
				giant.body.global_position += Vector3(0, 0.6, 0)
				fx.poof(giant.body.global_position + Vector3(0, 1.5, 0), Rules.color("GIANT"), 24)
				fx.pop_text("GIANT!", giant.body.global_position + Vector3(0, 4.2, 0), Rules.color("GIANT"), 0.02)
				if giant.is_player:
					hud.announce("YOU'RE GIANT!", "Huge knockback. Smash through the yard!", Rules.color("GIANT"), 2, "giant")
		"ICE FLOOR":
			props.ice_plane.visible = true


func _update_rules(delta: float) -> void:
	if hazard_recovery > 0.0:
		return
	red_grace = maxf(red_grace - delta, 0.0)
	if rules.has("RED LIGHT"):
		red_timer -= delta
		if not red_light and red_timer <= 1.0 and not amber_warned:
			amber_warned = true
			for a in actors:
				a.red_reaction = rng.randf_range(0.15, 0.45)
			Sfx.play("warning")
			hud.light_changed("amber")
		if red_timer <= 0.0:
			red_light = not red_light
			red_timer = rng.randf_range(2.5, 3.5) if red_light else rng.randf_range(4.5, 7.0)
			if red_light:
				for a in actors:
					a.red_penalized = false
					if a.peer_id == 0:
						a.red_reaction = 0.65 if rng.randf() < lerpf(0.2, 0.05, a.skill) else 0.2
				red_grace = 0.45
				Sfx.play("red")
				hud.light_changed("red")
			else:
				amber_warned = false
				Sfx.play("green")
				hud.light_changed("green")
				for a in actors:
					if match_state.is_alive(a.id) and not a.red_penalized:
						a.red_survived += 1
						if a.is_player:
							add_combo(a, 1)
	if rules.has("FLOOR IS LAVA"):
		lava_level = move_toward(lava_level, 0.12, delta * 0.25)
		props.set_lava_level(lava_level, true)
	navigation.set_lava(lava_hot())


func _shuffle_rules() -> void:
	for i in range(rule_pool.size() - 1, 0, -1):
		var other := rng.randi_range(0, i)
		var temp := rule_pool[i]
		rule_pool[i] = rule_pool[other]
		rule_pool[other] = temp


# --------------------------------------------------------------- potato ---

func _give_potato(id: int, from_id: int) -> void:
	potato_holder = id
	var a := actors[id] if id >= 0 and id < actors.size() else null
	if a == null:
		return
	a.pass_cd = 0.65
	a.last_passer = from_id
	a.pass_back_cd = 1.6
	if from_id >= 0:
		fx.pop_text("CATCH!", a.body.global_position + Vector3(0, 3.2, 0), Rules.color("HOT POTATO"))
	if a.is_player:
		hud.announce("HOT POTATO!", "Aim at someone close and PASS it!", Rules.color("HOT POTATO"), 2, "potato")
		Sfx.play("warning")


func try_pass_potato(a: Actor) -> void:
	if match_state.phase != MatchState.Phase.PLAYING or potato_holder != a.id or a.pass_cd > 0.0 or red_active() or not match_state.is_alive(a.id) or a.protection > 0.0:
		return
	var forward := cam_forward() if a.is_player else (Vector3(-sin(a.control_yaw), 0, -cos(a.control_yaw)) if a.peer_id > 1 else a.forward())
	var t := _aimed_target(a, 3.2, forward, true)
	if t != null and _transfer_potato(a, t):
		a.rig.swing()
	elif a.is_player:
		fx.pop_text("AIM AT SOMEONE CLOSE!", a.body.global_position + Vector3(0, 2.8, 0), Rules.color("HOT POTATO"), 0.005)


func _transfer_potato(a: Actor, target: Actor) -> bool:
	if match_state.phase != MatchState.Phase.PLAYING or potato_holder != a.id or not match_state.is_alive(a.id) or a.protection > 0.0 or a.pass_cd > 0.0 or red_active() or target.protection > 0.0 or target.shield_t > 0.0 or not match_state.is_alive(target.id):
		return false
	if target.id == a.last_passer and a.pass_back_cd > 0.0:
		return false
	if a.body.global_position.distance_to(target.body.global_position) > 4.5 or not _clear_contact(a, target):
		return false
	a.potato_passes += 1
	if a.is_player:
		add_combo(a, 1)
		Sfx.play("swish")
	_give_potato(target.id, a.id)
	return true


func _spawn_potato(exclude_id := -1) -> void:
	var candidates: Array[Actor] = []
	for o in actors:
		if match_state.is_alive(o.id) and o.protection <= 0.0 and o.id != exclude_id:
			candidates.append(o)
	if candidates.is_empty():
		potato_holder = -1
		props.potato.visible = false
		return
	_give_potato(candidates[rng.randi_range(0, candidates.size() - 1)].id, -1)
	potato_timer = rng.randf_range(12.0, 16.0)
	potato_last_tick = -1
	props.potato.visible = true


func _update_potato(delta: float) -> void:
	if not rules.has("HOT POTATO"):
		return
	if potato_holder < 0:
		_spawn_potato()
		return
	var holder := actors[potato_holder]
	if not red_active() and hazard_recovery <= 0.0:
		potato_timer -= delta
	var seconds := ceili(potato_timer)
	if seconds <= 4 and seconds != potato_last_tick and not red_active():
		potato_last_tick = seconds
		if holder.is_player or holder.body.global_position.distance_to(camera.global_position) < 15.0:
			Sfx.play("tick", 1.0 + (4 - seconds) * 0.1)
	var top := 2.75 * holder.scale_factor()
	var target := holder.body.global_position + Vector3(0, top + sin(round_clock * 6.0) * 0.12, 0)
	props.potato.global_position = props.potato.global_position.lerp(target, clampf(delta * 14.0, 0.0, 1.0))
	props.potato.rotation.y += delta * 4.0
	var urgency := clampf(1.0 - potato_timer / 5.0, 0.0, 1.0)
	props.potato_mesh.scale = Vector3(1.25, 1.0, 1.0) * (1.0 + sin(round_clock * (8.0 + urgency * 20.0)) * 0.08 * (0.3 + urgency))
	props.potato_label.text = str(ceili(maxf(potato_timer, 0.0)))
	props.potato_light.light_energy = 1.5 + absf(sin(round_clock * (4.0 + 18.0 / maxf(potato_timer, 0.6)))) * 2.5
	if potato_timer <= 0.0:
		var pos := holder.body.global_position
		fx.poof(pos + Vector3(0, 1.5, 0), Color("#ff7b2e"), 40)
		fx.ring_wave(pos + Vector3(0, 0.2, 0), Color("#ff7b2e"), 4.0, 0.4)
		fx.pop_text("KABOOM!", pos + Vector3(0, 3.5, 0), Color("#ff7b2e"), 0.02)
		if pos.distance_to(camera.global_position) < 20.0:
			cam.add_shake(0.6)
			Sfx.play("stomp")
		for o in actors:
			var d := o.body.global_position - pos
			if match_state.is_alive(o.id) and d.length() < 4.0 and o.shield_t <= 0.0:
				d.y = 0
				o.knock += (d.normalized() if d.length() > 0.1 else Vector3.FORWARD) * 12.0
				o.body.velocity.y = 8.0
		_rule_break(holder, "HOT POTATO POPPED!", false)
		_spawn_potato(holder.id)


# ---------------------------------------------------------------- props ---

func _update_props(delta: float) -> void:
	props.update(delta)
	props.set_chalkboard(rules, pending_rule)
	darkness = move_toward(darkness, 1.0 if rules.has("DARKNESS") else 0.0, delta * 0.5)
	sky.set_mood(darkness, 1.0 if lava_hot() else 0.0, delta)
	for a in actors:
		var lit := darkness > 0.05 and a.body.visible and a.body.global_position.distance_to(camera.global_position) < 14.0
		a.glow.visible = lit
		a.glow.light_energy = 1.2 * darkness if lit else 0.0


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
	var rank_value := 1
	for id in match_state.standings():
		var a := actors[id]
		var seconds := int(match_state.eliminated_at[id])
		var status := "ALIVE" if match_state.is_alive(id) else "OUT %d:%02d" % [seconds / 60, seconds % 60]
		if match_state.phase == MatchState.Phase.FINISHED and match_state.is_alive(id):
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
	var names := PackedStringArray()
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
	if network.mode != "host":
		return
	await load_arena(resolve_arena(Profile.model.arena_choice()))
	network.start_room(randi(), arena_id)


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
	var input: Vector2 = (Input.get_vector("move_left", "move_right", "move_forward", "move_back") + touch.move_vector).limit_length(1.0) if active else Vector2.ZERO
	var jump: bool = active and Input.is_action_just_pressed("jump")
	var hit: bool = active and Input.is_action_just_pressed("hit")
	var pass_pressed: bool = active and Input.is_action_just_pressed("pass_potato")
	network.send_input(delta, input, cam.yaw, jump, hit, pass_pressed, -cam.pitch)
	countdown = maxf(0.0, countdown - delta)
	match_state.elapsed += delta
	round_clock += delta
	red_grace = maxf(0.0, red_grace - delta)
	for a in actors:
		if not match_state.is_alive(a.id):
			continue
		var previous := a.body.global_position
		if a.is_player:
			var wish := Vector3(input.x, 0, input.y).rotated(Vector3.UP, cam.yaw)
			if is_frozen():
				wish = Vector3.ZERO
			var speed := RUN_SPEED * (0.62 if a.giant else 1.0) * (1.08 if is_it(a.id) else 1.0)
			a.move_vel = a.move_vel.move_toward(wish * speed, delta * (5.5 if rules.has("ICE FLOOR") else 55.0))
			var vy := a.body.velocity.y - GRAVITY * delta
			if a.body.is_on_floor():
				vy = JUMP_VELOCITY if jump and not is_frozen() else -0.5
			a.body.velocity = Vector3(a.move_vel.x, vy, a.move_vel.z)
			a.body.move_and_slide()
			var error := a.network_position - a.body.global_position
			if error.length() > 2.5:
				a.body.global_position = a.network_position
				a.body.reset_physics_interpolation()
			else:
				a.body.global_position += error * minf(1.0, delta * 5.0)
			var facing := atan2(-wish.x, -wish.z) if wish.length_squared() > 0.04 else cam.yaw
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
		var speed := a.body.global_position.distance_to(previous) / maxf(delta, 0.001)
		a.rig.animate(delta, minf(12.0, speed), a.body.is_on_floor(), is_frozen())
		a.rig.set_protected(a.protection > 0.0)
	pickups.update(delta)
	if potato_holder >= 0 and potato_holder < actors.size():
		props.potato.position = actors[potato_holder].body.global_position + Vector3(0, 2.8, 0)
		props.potato_label.text = str(ceili(potato_timer))
	_update_props(delta)
	cam.update(delta)
	hud.update(delta)
