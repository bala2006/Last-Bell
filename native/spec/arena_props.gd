extends Node3D
## Arena set dressing and rule props. Shared gameplay props (bell, live rules board,
## sign, stoplight lamps, fires, SAFE labels, hazard floors, hot potato, IT markers) are
## placed from map_info; each arena's map script adds its own dressing via dress(self)
## using the public helpers below. Reads game state each frame through `g`.

const Tex = preload("res://src/world/voxel_textures.gd")
const Materials = preload("res://src/world/material_library.gd")
const UiKit = preload("res://src/ui/ui_kit.gd")
const Rules = preload("res://src/data/rules.gd")
const Balance = preload("res://src/game/match_balance.gd")

const ZONE_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec4 tint : source_color = vec4(1.0, 0.25, 0.55, 1.0);
uniform float radius = 100.0;
uniform float closing = 1.0;
varying vec3 world;
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float angle = atan(world.z - 0.5, world.x - 0.5);
	vec2 uv = vec2(angle * radius / 3.0, world.y / 3.0);
	// Hex-ish energy grid drifting upward, brighter at the base and pulsing as it closes in.
	vec2 g = abs(fract(uv + vec2(0.0, -TIME * 0.35)) - 0.5);
	float grid = smoothstep(0.44, 0.5, max(g.x, g.y));
	float scan = smoothstep(0.0, 1.0, fract(world.y * 0.08 - TIME * 0.6)) * 0.35;
	float base = exp(-max(world.y, 0.0) * 0.09);
	float rim = 1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	float pulse = 0.85 + 0.15 * sin(TIME * 4.0);
	ALBEDO = tint.rgb;
	ALPHA = clamp((0.16 + grid * 0.6 + scan * 0.3 + rim * 0.3) * (0.5 + base) * pulse * closing, 0.0, 0.9);
	EMISSION = tint.rgb * (1.0 + grid * 3.0 + base * 1.5);
}
"""

const LAVA_SHADER := """
shader_type spatial;
render_mode cull_disabled, shadows_disabled;
uniform float tiles = 40.0;
vec2 hash2(vec2 p) { p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3))); return fract(sin(p) * 43758.5453); }
float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453); }
float noise(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }
float fbm(vec2 p) { float v = 0.0; float a = 0.5; for (int i = 0; i < 4; i++) { v += noise(p) * a; p = p * 2.07 + 7.3; a *= 0.5; } return v; }
// Distance to the nearest Voronoi edge: cooled crust plates separated by glowing cracks.
vec2 cells(vec2 p) {
	vec2 g = floor(p); vec2 f = fract(p); float d1 = 8.0; float d2 = 8.0; float id = 0.0;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 o = vec2(float(x), float(y)); vec2 h = hash2(g + o);
		h = 0.5 + 0.42 * sin(TIME * 0.35 + 6.2831 * h);
		float d = length(o + h - f);
		if (d < d1) { d2 = d1; d1 = d; id = hash(g + o); } else if (d < d2) { d2 = d; }
	}
	return vec2(d2 - d1, id);
}
varying vec3 world;
void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += (noise(world.xz * 0.35 + TIME * 0.3) - 0.5) * 0.12;
}
void fragment() {
	vec2 uv = world.xz * (tiles / 160.0);
	vec2 flow = vec2(fbm(uv * 0.6 + TIME * 0.08), fbm(uv * 0.6 - TIME * 0.07 + 3.1)) - 0.5;
	vec2 c = cells(uv * 0.9 + flow * 1.4);
	float crack = 1.0 - smoothstep(0.02, 0.16, c.x);
	float heat = fbm(uv * 1.7 + flow * 2.0 - vec2(TIME * 0.22, TIME * 0.1));
	float pulse = 0.5 + 0.5 * sin(TIME * 1.7 + c.y * 6.283);
	float molten = clamp(crack + smoothstep(0.62, 0.9, heat) * 0.7, 0.0, 1.0);
	vec3 crust = mix(vec3(0.09, 0.03, 0.04), vec3(0.24, 0.07, 0.05), heat) * (0.75 + 0.25 * c.y);
	vec3 glow = mix(vec3(1.0, 0.28, 0.04), vec3(1.0, 0.86, 0.32), crack * (0.6 + 0.4 * pulse));
	ALBEDO = mix(crust, glow, molten);
	EMISSION = glow * molten * (2.4 + 1.4 * pulse) + vec3(0.5, 0.08, 0.02) * (1.0 - molten) * heat * 0.6;
	ROUGHNESS = mix(0.9, 0.25, molten);
	SPECULAR = 0.3;
}
"""

const ICE_SHADER := """
shader_type spatial;
render_mode cull_disabled, shadows_disabled, depth_draw_opaque;
uniform float tiles = 96.0;
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9, 78.2))) * 43758.5453); }
void fragment() {
	vec2 uv = UV * tiles;
	vec2 cell = floor(uv);
	float crack = step(0.94, max(fract(uv.x + hash(cell.yy) * 0.5), fract(uv.y + hash(cell.xx) * 0.5)));
	float sparkle = step(0.985, hash(cell + floor(TIME * 2.0))) * 2.0;
	ALBEDO = mix(vec3(0.72, 0.9, 1.0), vec3(1.0), crack * 0.6);
	ALPHA = 0.62 + crack * 0.2;
	ROUGHNESS = 0.05;
	METALLIC = 0.1;
	SPECULAR = 0.9;
	EMISSION = vec3(0.6, 0.85, 1.0) * sparkle;
}
"""

const PUDDLE_SHADER := """
shader_type spatial;
render_mode shadows_disabled;
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9, 78.2))) * 43758.5453); }
void fragment() {
	vec2 c = UV - 0.5;
	float r = length(c * vec2(1.0, 1.4));
	float edge = smoothstep(0.5, 0.36, r + hash(floor(UV * 10.0)) * 0.03);
	float ripple = sin(r * 60.0 - TIME * 3.0) * 0.5 + 0.5;
	ALBEDO = vec3(0.18, 0.28, 0.42);
	ROUGHNESS = 0.02;
	METALLIC = 0.0;
	SPECULAR = 1.0;
	NORMAL_MAP = vec3(0.5 + ripple * 0.04, 0.5, 1.0);
	ALPHA = edge * 0.85;
}
"""

const FLAG_SHADER := """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D art : source_color, filter_linear_mipmap;
void vertex() {
	float w = UV.x;
	VERTEX.z += sin(TIME * 3.0 + UV.x * 6.0) * 0.18 * w;
	VERTEX.y += sin(TIME * 2.3 + UV.x * 4.0) * 0.05 * w;
}
void fragment() {
	vec4 c = texture(art, UV);
	ALBEDO = c.rgb;
	ROUGHNESS = 0.8;
	BACKLIGHT = c.rgb * 0.35;
}
"""

var g: Node3D
var bell_pivot: Node3D
var bell_swing = 0.0
var red_lamp_mat: StandardMaterial3D
var amber_lamp_mat: StandardMaterial3D
var green_lamp_mat: StandardMaterial3D
var swings: Array[Node3D] = []
var fire_lights: Array[OmniLight3D] = []
var safe_labels: Array[Label3D] = []
var lava_plane: MeshInstance3D
var ice_plane: MeshInstance3D
var potato: Node3D
var potato_light: OmniLight3D
var potato_label: Label3D
var potato_mesh: MeshInstance3D
var chalkboard: Label3D
var prize_bank: Node3D
var zone_wall: MeshInstance3D
var _zone_mat: ShaderMaterial
var prize_gold: MeshInstance3D
var prize_label: Label3D
var _prize_fill = 0.0
var _prize_target = 0.0
var _prize_pop = 0.0
var _it_markers: Array[Node3D] = []
var _tile_mats: Dictionary = {}
var _flag_texture: Texture2D
var _clock = 0.0
var _board_text = ""
var _animators: Array[Callable] = [] ## Per-frame dressing callbacks (see animate()).
var _cone_mat: StandardMaterial3D
var _band_mat: StandardMaterial3D
var _puddle_mat: ShaderMaterial


func build(game: Node3D) -> void:
	g = game
	name = "ArenaProps"
	_flag_texture = ImageTexture.create_from_image(paint_banner(Color("#e04848"), Color("#ffc93c")))
	_build_shared()
	g.arena_map.dress(self)
	_build_hazards()
	_build_potato()
	_build_prize_bank()
	_build_zone_wall()
	for i in 6:
		_it_markers.append(_build_it_marker())


# ------------------------------------------------------------- helpers ---

func tile_mat(t: int, scale := 1.0, emission := 0.0) -> StandardMaterial3D:
	var key = "%d_%s_%s" % [t, scale, emission]
	if _tile_mats.has(key):
		return _tile_mats[key]
	var m = StandardMaterial3D.new()
	m.albedo_texture = Materials.tile(t)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(scale, scale, scale)
	m.uv1_offset = Vector3(0.5, 0.5, 0.5)
	m.roughness = 1.0
	m.roughness_texture = Materials.tile(t, "orm")
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	m.metallic = 1.0
	m.metallic_texture = Materials.tile(t, "orm")
	m.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
	m.normal_enabled = true
	m.normal_texture = Materials.tile(t, "normal")
	m.normal_scale = 0.45
	if emission > 0.0:
		m.emission_enabled = true
		m.emission_texture = Materials.tile(t)
		m.emission_energy_multiplier = emission
		m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		m.emission = Color.WHITE
	_tile_mats[key] = m
	return m


static func flat_mat(color: Color, emission := 0.0, roughness := 0.6) -> StandardMaterial3D:
	var m = StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	if emission > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = emission
	return m


func box(size: Vector3, pos: Vector3, mat: Material, rot_deg := Vector3.ZERO, collide := false, parent: Node3D = null) -> MeshInstance3D:
	var mi = MeshInstance3D.new()
	var mesh = BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	(parent if parent != null else self).add_child(mi)
	if collide:
		var body = StaticBody3D.new()
		body.position = pos
		body.rotation_degrees = rot_deg
		add_child(body)
		var cs = CollisionShape3D.new()
		var shape = BoxShape3D.new()
		shape.size = size
		cs.shape = shape
		body.add_child(cs)
	return mi


func label3d(text: String, pos: Vector3, color: Color, pixel := 0.01, billboard := true, size := 64, parent: Node3D = null) -> Label3D:
	var l = Label3D.new()
	l.text = text
	l.font = UiKit.font(700)
	l.font_size = size
	l.pixel_size = pixel
	l.outline_size = 12
	l.outline_modulate = Color(0.05, 0.05, 0.1)
	l.modulate = color
	l.position = pos
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED if billboard else BaseMaterial3D.BILLBOARD_DISABLED
	(parent if parent != null else self).add_child(l)
	return l


## Banner / flag artwork: coloured field with a gold crown and trim.
static func paint_banner(field: Color, crown: Color) -> Image:
	return LastBellTextures.paint_banner(field, crown)


# --------------------------------------------------------------- shared ---

## Gameplay props every arena needs, placed from map_info: the bell, the live rules
## board, the arena sign, a crown flag, the red-light lamps, fires, cones, puddles and
## SAFE labels. Arena-specific dressing comes from the map script's dress(props).
func _build_shared() -> void:
	var info: Dictionary = g.map_info
	if info.has("sign"):
		var sign_info: Dictionary = info["sign"]
		var holder = facing_node(sign_info["position"], float(sign_info.get("yaw", 0.0)))
		var size: Vector2 = sign_info.get("size", Vector2(11.5, 1.7))
		var board_mat: Material = sign_info.get("material", tile_mat(Tex.T.PLANKS, 1.0))
		box(Vector3(size.x, size.y, 0.25), Vector3.ZERO, board_mat, Vector3.ZERO, false, holder)
		var sign = label3d(sign_info["text"], Vector3(0, 0.03, 0.17), Color(sign_info.get("color", "#fff3d6")), 0.012, false, 96, holder)
		sign.outline_size = 22
		sign.outline_modulate = Color(sign_info.get("outline", "#3a2410"))
	var board_info: Dictionary = info["board"]
	var board = facing_node(board_info["position"], float(board_info.get("yaw", 0.0)))
	box(Vector3(5.6, 2.8, 0.18), Vector3.ZERO, flat_mat(Color(board_info.get("frame", "#7a5230"))), Vector3.ZERO, false, board)
	box(Vector3(5.2, 2.4, 0.08), Vector3(0, 0, 0.12), flat_mat(Color(board_info.get("slate", "#1f3a2c")), 0.0, 0.95), Vector3.ZERO, false, board)
	chalkboard = label3d("TODAY: TAG", Vector3(0, 0.05, 0.18), Color("#f4f1de"), 0.006, false, 64, board)
	chalkboard.outline_size = 0
	chalkboard.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	chalkboard.font = UiKit.font(500)
	_build_bell(info["bell_pos"])
	if info.has("flag"):
		flag(info["flag"], 6.0, Vector2(2.2, 2.8))
	_build_stoplight(info["stoplight"])
	var rng = RandomNumberGenerator.new()
	rng.seed = 2026
	for p: Vector2 in info.get("cones", []):
		cone(Vector3(p.x, float(g.world.top_surface(floori(p.x), floori(p.y))), p.y), rng.randf() * TAU)
	for p: Vector3 in info.get("puddles", []):
		puddle(p, rng)
	for f in g.world.fires:
		add_fire(f)
	for p: Vector3 in info.get("safe_spots", []):
		var l = label3d("SAFE!", p + Vector3(0, 1.4, 0), Color("#7dff9a"), 0.012, true)
		l.visible = false
		safe_labels.append(l)


func _build_bell(at: Vector3) -> void:
	bell_pivot = Node3D.new()
	bell_pivot.position = at
	add_child(bell_pivot)
	var gold = tile_mat(Tex.T.GOLD, 3.0, 0.5)
	for part in [[0.25, -0.12], [0.5, -0.4], [0.7, -0.7], [0.85, -1.0], [0.95, -1.2]]:
		box(Vector3(part[0], 0.3, part[0]), Vector3(0, part[1], 0), gold, Vector3.ZERO, false, bell_pivot)
	box(Vector3(0.18, 0.18, 0.18), Vector3(0, -1.35, 0), flat_mat(Color("#5a4a2a")), Vector3.ZERO, false, bell_pivot)
	var bell_light = OmniLight3D.new()
	bell_light.light_color = Color("#ffd27a")
	bell_light.light_energy = 0.8
	bell_light.omni_range = 4.0
	bell_light.position = Vector3(0, -0.8, 0)
	bell_pivot.add_child(bell_light)


## Lamps sit on the face of the voxel housing built by MapKit.stoplight().
func _build_stoplight(info: Dictionary) -> void:
	var face: Vector2i = info["face"]
	var base = float(info["base"])
	var holder = facing_node(Vector3(info["x"] + 0.5 + face.x * 0.58, base, info["z"] + 0.5 + face.y * 0.58), atan2(face.x, face.y))
	red_lamp_mat = flat_mat(Color("#ff2d3d"), 0.2)
	amber_lamp_mat = flat_mat(Color("#ffb52e"), 0.2)
	green_lamp_mat = flat_mat(Color("#2dff6a"), 0.2)
	box(Vector3(1.4, 1.4, 0.12), Vector3(0, 7.6, 0), red_lamp_mat, Vector3.ZERO, false, holder)
	box(Vector3(1.4, 1.0, 0.12), Vector3(0, 6.4, 0), amber_lamp_mat, Vector3.ZERO, false, holder)
	box(Vector3(1.4, 1.4, 0.12), Vector3(0, 5.2, 0), green_lamp_mat, Vector3.ZERO, false, holder)


# ------------------------------------------------------ dressing helpers ---

## A child node at `pos` whose local +Z points along (sin yaw, 0, cos yaw).
func facing_node(pos: Vector3, yaw: float) -> Node3D:
	var node = Node3D.new()
	node.position = pos
	node.rotation.y = yaw
	add_child(node)
	return node


## Flat wall label readable from the direction (sin yaw, 0, cos yaw). Label3D text reads
## from its local +Z, so no extra flip is needed (the old 180-degree flip mirrored signs).
func facing_label(text: String, pos: Vector3, yaw: float, color: Color, pixel := 0.012, size := 96) -> Label3D:
	var l = label3d(text, pos, color, pixel, false, size)
	l.rotation.y = yaw
	return l


## Registers a per-frame callback `fn(clock: float, delta: float)` for animated dressing.
func animate(fn: Callable) -> void:
	_animators.append(fn)


func cone(pos: Vector3, yaw: float) -> void:
	if _cone_mat == null:
		_cone_mat = flat_mat(Color("#ff7a1a"), 0.0, 0.5)
		_band_mat = flat_mat(Color("#f6f6f0"), 0.0, 0.5)
	var node = facing_node(pos, yaw)
	box(Vector3(0.62, 0.08, 0.62), Vector3(0, 0.04, 0), _cone_mat, Vector3.ZERO, false, node)
	for k in 4:
		var w = 0.4 - k * 0.08
		box(Vector3(w, 0.2, w), Vector3(0, 0.18 + k * 0.2, 0), _band_mat if k == 2 else _cone_mat, Vector3.ZERO, false, node)


## Rain puddle with sky reflections; skipped where the floor is raised.
func puddle(p: Vector3, rng: RandomNumberGenerator) -> void:
	var y = float(g.world.top_surface(floori(p.x), floori(p.z)))
	if y > 1.0:
		return
	if _puddle_mat == null:
		var shader = Shader.new()
		shader.code = PUDDLE_SHADER
		_puddle_mat = ShaderMaterial.new()
		_puddle_mat.shader = shader
	var mi = MeshInstance3D.new()
	var plane = PlaneMesh.new()
	plane.size = Vector2(rng.randf_range(2.2, 3.6), rng.randf_range(1.6, 2.6))
	mi.mesh = plane
	mi.material_override = _puddle_mat
	mi.position = Vector3(p.x, y + 0.025, p.z)
	mi.rotation.y = rng.randf() * TAU
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func banner(base: Vector3, field: Color, crown: Color, facing: float) -> void:
	var pole_mat = flat_mat(Color("#2b2f3a"), 0.0, 0.35)
	box(Vector3(0.12, 4.2, 0.12), base + Vector3(0, 2.1, 0), pole_mat, Vector3.ZERO, true)
	box(Vector3(1.3, 0.08, 0.08), base + Vector3(0.6 * facing, 4.05, 0), pole_mat)
	var mi = MeshInstance3D.new()
	var quad = QuadMesh.new()
	quad.size = Vector2(1.1, 1.5)
	quad.subdivide_width = 6
	quad.subdivide_depth = 6
	mi.mesh = quad
	var material = StandardMaterial3D.new()
	material.albedo_texture = ImageTexture.create_from_image(paint_banner(field, crown))
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.roughness = 0.85
	mi.material_override = material
	mi.position = base + Vector3(0.62 * facing, 3.25, 0)
	mi.rotation_degrees = Vector3(0, 90, 0)
	add_child(mi)


func flag(base: Vector3, height: float, flag_size: Vector2) -> void:
	box(Vector3(0.14, height, 0.14), base + Vector3(0, height * 0.5, 0), flat_mat(Color("#d9dde3"), 0.0, 0.3))
	var mi = MeshInstance3D.new()
	var quad = QuadMesh.new()
	quad.size = flag_size
	quad.subdivide_width = 10
	quad.subdivide_depth = 4
	mi.mesh = quad
	var shader = Shader.new()
	shader.code = FLAG_SHADER
	var material = ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("art", _flag_texture)
	mi.material_override = material
	mi.position = base + Vector3(flag_size.x * 0.5 + 0.08, height - flag_size.y * 0.5, 0)
	add_child(mi)


## Glowing emissive panel (floodlights, searchlights, screens, ceiling lights).
func light_panel(size: Vector3, pos: Vector3, color: Color, energy: float, parent: Node3D = null) -> MeshInstance3D:
	return box(size, pos, flat_mat(color, energy, 0.3), Vector3.ZERO, false, parent)


func add_fire(p: Vector3) -> void:
	var light = OmniLight3D.new()
	light.position = p + Vector3(0.5, 0.9, 0.5)
	light.light_color = Color("#ff8a2a")
	light.light_energy = 1.4
	light.omni_range = 6.0
	add_child(light)
	fire_lights.append(light)
	var parts = CPUParticles3D.new()
	parts.position = p + Vector3(0.5, 0.3, 0.5)
	parts.amount = 14
	parts.lifetime = 0.9
	var cube = BoxMesh.new()
	cube.size = Vector3(0.12, 0.12, 0.12)
	var pm = StandardMaterial3D.new()
	pm.vertex_color_use_as_albedo = true
	pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cube.material = pm
	parts.mesh = cube
	parts.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	parts.emission_box_extents = Vector3(0.35, 0.1, 0.35)
	parts.direction = Vector3.UP
	parts.spread = 15.0
	parts.gravity = Vector3(0, 1.5, 0)
	parts.initial_velocity_min = 0.6
	parts.initial_velocity_max = 1.5
	var curve = Curve.new()
	curve.add_point(Vector2(0, 1))
	curve.add_point(Vector2(1, 0))
	parts.scale_amount_curve = curve
	var ramp = Gradient.new()
	ramp.set_color(0, Color("#fff2a0"))
	ramp.set_color(1, Color("#d8381a"))
	parts.color_ramp = ramp
	add_child(parts)


func chalk_decal(kind: String, pos: Vector3, size: float, color: Color, rot_y := 0.0) -> MeshInstance3D:
	var mi = MeshInstance3D.new()
	var plane = PlaneMesh.new()
	plane.size = Vector2(size, size)
	mi.mesh = plane
	var m = StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(Tex.paint_chalk(kind))
	m.albedo_color = color
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 1.0
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = pos + Vector3(0, 0.03, 0)
	mi.rotation.y = rot_y
	add_child(mi)
	return mi


func chalk_text(text: String, pos: Vector3, color: Color, size := 0.03, rot_y := 0.0) -> Label3D:
	var l = label3d(text, pos + Vector3(0, 0.04, 0), color, size, false)
	l.rotation = Vector3(-PI / 2.0, rot_y, 0)
	l.outline_size = 0
	l.modulate.a = 0.9
	return l


# -------------------------------------------------------------- hazards ---

## The prize bank: a glass globe hanging over the yard that fills with gold as players
## are eliminated. The amount floats beside it.
func _build_prize_bank() -> void:
	prize_bank = Node3D.new()
	prize_bank.name = "PrizeBank"
	var anchor: Vector3 = g.map_info.get("bell_pos", Vector3(0, 11, 0))
	prize_bank.position = Vector3(anchor.x, maxf(anchor.y + 9.0, 18.0), anchor.z)
	add_child(prize_bank)
	var rope = MeshInstance3D.new()
	var rope_mesh = CylinderMesh.new()
	rope_mesh.top_radius = 0.06
	rope_mesh.bottom_radius = 0.06
	rope_mesh.height = 12.0
	rope.mesh = rope_mesh
	rope.position.y = 8.2
	var rope_mat = StandardMaterial3D.new()
	rope_mat.albedo_color = Color("#2a2140")
	rope.material_override = rope_mat
	prize_bank.add_child(rope)
	var gold = MeshInstance3D.new()
	var gold_mesh = SphereMesh.new()
	gold_mesh.radius = 2.05
	gold_mesh.height = 4.1
	gold.mesh = gold_mesh
	var gold_mat = StandardMaterial3D.new()
	gold_mat.albedo_color = Color("#ffcf3a")
	gold_mat.metallic = 0.85
	gold_mat.roughness = 0.28
	gold_mat.emission_enabled = true
	gold_mat.emission = Color("#ffb21a")
	gold_mat.emission_energy_multiplier = 0.7
	gold.material_override = gold_mat
	prize_bank.add_child(gold)
	prize_gold = gold
	var glass = MeshInstance3D.new()
	var glass_mesh = SphereMesh.new()
	glass_mesh.radius = 2.3
	glass_mesh.height = 4.6
	glass.mesh = glass_mesh
	var glass_mat = StandardMaterial3D.new()
	glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_mat.albedo_color = Color(0.75, 0.9, 1.0, 0.18)
	glass_mat.roughness = 0.04
	glass_mat.metallic_specular = 1.0
	glass_mat.rim_enabled = true
	glass_mat.rim = 0.8
	glass_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	glass.material_override = glass_mat
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	prize_bank.add_child(glass)
	var band = MeshInstance3D.new()
	var band_mesh = TorusMesh.new()
	band_mesh.inner_radius = 2.25
	band_mesh.outer_radius = 2.55
	band.mesh = band_mesh
	var band_mat = StandardMaterial3D.new()
	band_mat.albedo_color = Color("#ff4a6b")
	band_mat.emission_enabled = true
	band_mat.emission = Color("#ff4a6b")
	band_mat.emission_energy_multiplier = 1.2
	band.material_override = band_mat
	prize_bank.add_child(band)
	prize_label = label3d("PRIZE POOL\n0", Vector3(0, 4.1, 0), Color("#ffcf3a"), 0.014, true, 96, prize_bank)
	prize_label.outline_size = 22
	prize_label.outline_modulate = UiKit.INK
	_prize_fill = 0.0
	_prize_target = 0.0
	_update_prize_visual(0.0)


## Called on every elimination with the new pot and the share of the field that is out.
func add_prize(amount: int, fraction: float) -> void:
	if prize_bank == null:
		return
	_prize_target = clampf(fraction, 0.0, 1.0)
	if amount <= 0:
		_prize_fill = 0.0
		_prize_target = 0.0
	else:
		_prize_pop = 1.0
	prize_label.text = "PRIZE POOL\n" + UiKit.format_number(amount)
	_update_prize_visual(0.0)


func _update_prize_visual(delta: float) -> void:
	_prize_fill = move_toward(_prize_fill, _prize_target, delta * 0.4)
	var f = 0.14 + _prize_fill * 0.86
	prize_gold.scale = Vector3(0.35 + 0.65 * sqrt(f), f, 0.35 + 0.65 * sqrt(f))
	prize_gold.position.y = -2.05 * (1.0 - f)
	_prize_pop = maxf(0.0, _prize_pop - delta * 1.8)
	prize_bank.scale = Vector3.ONE * 1.7 * (1.0 + 0.12 * _prize_pop)
	prize_bank.rotation.z = sin(_clock * 0.9) * 0.05
	prize_bank.rotation.y += delta * 0.3


## The closing recess ring: a translucent energy wall that tracks g.ring_radius.
func _build_zone_wall() -> void:
	var shader = Shader.new()
	shader.code = ZONE_SHADER
	_zone_mat = ShaderMaterial.new()
	_zone_mat.shader = shader
	_zone_mat.render_priority = 10
	var mesh = CylinderMesh.new()
	mesh.top_radius = 1.0
	mesh.bottom_radius = 1.0
	mesh.height = 1.0
	mesh.radial_segments = 160
	mesh.rings = 1
	mesh.cap_top = false
	mesh.cap_bottom = false
	zone_wall = MeshInstance3D.new()
	zone_wall.name = "ZoneWall"
	zone_wall.mesh = mesh
	zone_wall.material_override = _zone_mat
	zone_wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	zone_wall.extra_cull_margin = 400.0
	zone_wall.visible = false
	add_child(zone_wall)


func _update_zone_wall(delta: float) -> void:
	var playing: bool = g.match_state.phase == g.MatchState.Phase.PLAYING and not g.practice_mode
	var r: float = g.ring_radius
	zone_wall.visible = playing and r < 100.0 and r > 0.2
	if not zone_wall.visible:
		return
	var height = 46.0
	zone_wall.scale = Vector3(r, height, r)
	zone_wall.position = Vector3(Balance.CENTER.x, height * 0.5 - 2.0, Balance.CENTER.y)
	_zone_mat.set_shader_parameter("radius", r)
	_zone_mat.set_shader_parameter("closing", clampf((100.0 - r) / 10.0, 0.0, 1.0))
	_zone_mat.set_shader_parameter("tint", Color(1.0, 0.18, 0.3, 1.0) if g.match_state.sudden_death else Color(1.0, 0.3, 0.62, 1.0))


func _build_hazards() -> void:
	var shader = Shader.new()
	shader.code = LAVA_SHADER
	var lava_mat = ShaderMaterial.new()
	lava_mat.shader = shader
	var plane = PlaneMesh.new()
	plane.size = Vector2(160, 160)
	lava_plane = MeshInstance3D.new()
	lava_plane.name = "LavaFloor"
	lava_plane.mesh = plane
	lava_plane.material_override = lava_mat
	lava_plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lava_plane.position = Vector3(0, -0.6, 0)
	lava_plane.visible = false
	add_child(lava_plane)
	var ice_shader = Shader.new()
	ice_shader.code = ICE_SHADER
	var ice_mat = ShaderMaterial.new()
	ice_mat.shader = ice_shader
	ice_plane = MeshInstance3D.new()
	ice_plane.name = "IceFloor"
	ice_plane.mesh = plane
	ice_plane.material_override = ice_mat
	ice_plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ice_plane.position = Vector3(0, 0.04, 0)
	ice_plane.visible = false
	add_child(ice_plane)


func _build_potato() -> void:
	potato = Node3D.new()
	potato.name = "HotPotato"
	potato.visible = false
	add_child(potato)
	potato_mesh = MeshInstance3D.new()
	var sphere = SphereMesh.new()
	sphere.radius = 0.3
	sphere.height = 0.5
	sphere.radial_segments = 12
	sphere.rings = 6
	potato_mesh.mesh = sphere
	var m = StandardMaterial3D.new()
	m.albedo_color = Color("#c27a35")
	m.roughness = 0.7
	m.emission_enabled = true
	m.emission = Color("#ff6a1a")
	m.emission_energy_multiplier = 1.2
	potato_mesh.material_override = m
	potato_mesh.scale = Vector3(1.25, 1.0, 1.0)
	potato.add_child(potato_mesh)
	var spark = CPUParticles3D.new()
	spark.amount = 10
	spark.lifetime = 0.4
	spark.position = Vector3(0.18, 0.3, 0)
	var dot = BoxMesh.new()
	dot.size = Vector3.ONE * 0.06
	var sm = StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.albedo_color = Color("#fff3a0")
	dot.material = sm
	spark.mesh = dot
	spark.direction = Vector3.UP
	spark.spread = 60.0
	spark.initial_velocity_min = 1.0
	spark.initial_velocity_max = 2.0
	spark.gravity = Vector3(0, -3, 0)
	potato.add_child(spark)
	potato_light = OmniLight3D.new()
	potato_light.light_color = Color("#ff8a1a")
	potato_light.light_energy = 2.0
	potato_light.omni_range = 5.0
	potato.add_child(potato_light)
	potato_label = label3d("10", Vector3(0, 0.62, 0), Color("#ffd166"), 0.008, true)
	potato_label.no_depth_test = true
	potato_label.reparent(potato, false)


## Floating crown + "IT" marker that stays readable across the yard.
func _build_it_marker() -> Node3D:
	var root = Node3D.new()
	root.name = "ITMarker"
	root.visible = false
	add_child(root)
	var crown = Node3D.new()
	crown.name = "Crown"
	root.add_child(crown)
	var gold = tile_mat(Tex.T.GOLD, 6.0, 0.8)
	var ruby = flat_mat(Color("#ff2d55"), 2.0)
	for s in [-1.0, 1.0]:
		box(Vector3(0.56, 0.14, 0.08), Vector3(0, 0, s * 0.24), gold, Vector3.ZERO, false, crown)
		box(Vector3(0.08, 0.14, 0.56), Vector3(s * 0.24, 0, 0), gold, Vector3.ZERO, false, crown)
		box(Vector3(0.09, 0.09, 0.03), Vector3(0, 0, s * 0.29), ruby, Vector3.ZERO, false, crown)
	for cx in [-0.24, 0.24]:
		for cz in [-0.24, 0.24]:
			box(Vector3(0.1, 0.2, 0.1), Vector3(cx, 0.15, cz), gold, Vector3.ZERO, false, crown)
	var tag = Label3D.new()
	tag.name = "Tag"
	tag.text = "IT"
	tag.font = UiKit.font(700)
	tag.font_size = 48
	tag.pixel_size = 0.0018
	tag.fixed_size = true
	tag.no_depth_test = true
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.modulate = Color("#ff4d5e")
	tag.outline_size = 14
	tag.outline_modulate = Color(1, 1, 1)
	tag.position = Vector3(0, 0.75, 0)
	tag.render_priority = 10
	root.add_child(tag)
	var ring = chalk_decal("circle", Vector3.ZERO, 2.2, Color("#ff5c71"))
	ring.name = "Ring"
	ring.reparent(root, false)
	return root


# --------------------------------------------------------------- update ---

func set_chalkboard(rules: Array[String], pending: String) -> void:
	var lines = PackedStringArray(["TODAY'S RULES"])
	for rule in rules:
		lines.append("- " + rule)
	if pending != "":
		lines.append("NEXT BELL: ???")
	var text = "\n".join(lines)
	if text != _board_text:
		_board_text = text
		chalkboard.text = text


func ring_bell() -> void:
	bell_swing = 1.0


func update(delta: float) -> void:
	_clock += delta
	for i in swings.size():
		swings[i].rotation.x = sin(_clock * 1.6 + i * 1.3) * 0.45
	bell_swing = maxf(bell_swing - delta * 0.6, 0.0)
	bell_pivot.rotation.x = sin(_clock * 9.0) * 0.6 * bell_swing
	var darkness: float = g.darkness
	for i in fire_lights.size():
		fire_lights[i].light_energy = (1.3 + sin(_clock * 11.0 + i * 2.1) * 0.3) * (1.0 + darkness * 1.2)
	var has_light: bool = g.rules.has("RED LIGHT")
	var red_on: bool = has_light and g.red_light
	var amber_on: bool = has_light and not g.red_light and g.red_timer <= 1.0
	var green_on: bool = has_light and not g.red_light and not amber_on
	var k = clampf(delta * 10.0, 0.0, 1.0)
	red_lamp_mat.emission_energy_multiplier = lerpf(red_lamp_mat.emission_energy_multiplier, 6.0 if red_on else 0.15, k)
	amber_lamp_mat.emission_energy_multiplier = lerpf(amber_lamp_mat.emission_energy_multiplier, (5.0 if fmod(_clock, 0.4) < 0.25 else 1.0) if amber_on else 0.15, k)
	green_lamp_mat.emission_energy_multiplier = lerpf(green_lamp_mat.emission_energy_multiplier, 4.5 if green_on else 0.15, k)
	for i in safe_labels.size():
		safe_labels[i].position.y += sin(_clock * 3.0 + i) * 0.004
	for fn in _animators:
		fn.call(_clock, delta)
	_update_it_markers(delta)
	if prize_bank != null:
		_update_prize_visual(delta)
	if zone_wall != null:
		_update_zone_wall(delta)


func _update_it_markers(delta: float) -> void:
	var its: Array = g.it_actors()
	for i in _it_markers.size():
		var marker = _it_markers[i]
		if i >= its.size():
			marker.visible = false
			continue
		var a = its[i]
		var s = 1.6 if a.giant else 1.0
		marker.visible = a.body.visible
		marker.global_position = a.body.global_position
		var crown = marker.get_node("Crown") as Node3D
		crown.position.y = 2.18 * s + 0.08 * sin(_clock * 4.0 + i) + (0.5 if a.rig.look.get("hat", "") != "" else 0.0)
		crown.scale = Vector3.ONE * s
		crown.rotation.y += delta * 1.8
		var tag = marker.get_node("Tag") as Label3D
		tag.position.y = crown.position.y + 0.75 * s
		tag.visible = not a.is_player
		var ring = marker.get_node("Ring") as Node3D
		ring.position.y = 0.05
		ring.rotation.y -= delta * 1.2


func set_lava_level(level: float, visible_now: bool) -> void:
	lava_plane.visible = visible_now
	lava_plane.position.y = level
	for l in safe_labels:
		l.visible = visible_now
