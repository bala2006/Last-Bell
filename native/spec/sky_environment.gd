extends Node3D
## Arena-themed sky, light, fog, puffy clouds and a distant horizon (hills, trees, skyline).
## Themes come from Arenas.ARENAS[id]["theme"]; apply_theme() re-skins without rebuilding nodes.
## The sky shader avoids TIME so its radiance map is baked once (cheap on mobile).

const SKY_SHADER := """
shader_type sky;
uniform vec3 zenith : source_color = vec3(0.16, 0.44, 0.86);
uniform vec3 horizon : source_color = vec3(0.70, 0.86, 1.0);
uniform vec3 glow : source_color = vec3(1.0, 0.74, 0.46);
uniform vec3 ground : source_color = vec3(0.36, 0.46, 0.30);
uniform float cloud_cover = 0.55;
uniform float stars = 0.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) {
	float v = 0.0; float a = 0.5;
	for (int i = 0; i < 5; i++) { v += noise(p) * a; p = p * 2.03 + vec2(1.7, 9.2); a *= 0.5; }
	return v;
}
void sky() {
	vec3 d = normalize(EYEDIR);
	float h = d.y;
	vec3 sun = normalize(LIGHT0_DIRECTION);
	float mu = dot(d, sun);
	float sd = max(mu, 0.0);
	float lift = clamp(h, 0.0, 1.0);
	// Rayleigh-style gradient with a bright horizon band and Mie forward scattering.
	vec3 col = mix(horizon, zenith, pow(lift, 0.45));
	float band = pow(1.0 - lift, 8.0);
	col = mix(col, mix(horizon, glow, 0.35 + 0.4 * pow(sd, 2.0)) * 1.08, band * 0.75);
	float mie = (1.0 - 0.76 * 0.76) / pow(1.0 + 0.76 * 0.76 - 2.0 * 0.76 * mu, 1.5);
	col += glow * mie * 0.035 * (1.0 - lift * 0.7);
	col += glow * pow(sd, 6.0) * 0.28 * (1.0 - clamp(h * 1.4, 0.0, 1.0));
	// Sun disk with soft limb.
	float disk = smoothstep(0.99955, 0.99985, sd);
	col += LIGHT0_COLOR * LIGHT0_ENERGY * (disk * 6.0 + pow(sd, 900.0) * 3.0 + pow(sd, 48.0) * 0.25);
	if (h > 0.0) {
		vec2 uv = d.xz / (h + 0.1) * 0.55;
		float n = fbm(uv * 1.3 + vec2(4.0, 1.0));
		float detail = fbm(uv * 4.1 + vec2(9.0, 3.0));
		float c = smoothstep(0.62 - cloud_cover * 0.25, 0.86, n + (detail - 0.5) * 0.12) * smoothstep(0.02, 0.22, h);
		float shade = smoothstep(0.5, 0.95, n);
		vec3 cloud = mix(mix(horizon, vec3(0.62, 0.66, 0.78), 0.55), vec3(1.0, 0.98, 0.95), shade);
		cloud = mix(cloud, glow * 1.2, pow(sd, 3.0) * 0.6 * (1.0 - shade * 0.4));
		float twinkle = step(0.9975, hash(floor(d.xz / (h + 0.25) * 260.0))) * smoothstep(0.08, 0.5, h);
		col += vec3(0.9, 0.95, 1.0) * twinkle * stars * (1.0 - c);
		col = mix(col, cloud, c * 0.94);
	} else {
		col = mix(mix(horizon, glow, 0.15) * 0.92, ground, clamp(-h * 5.0, 0.0, 1.0));
	}
	COLOR = col;
}
"""

const CLOUD_SHADER := """
shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, fog_disabled;
uniform vec3 sun_dir = vec3(0.4, 0.6, 0.5);
uniform vec3 top : source_color = vec3(1.0, 0.97, 0.92);
uniform vec3 bottom : source_color = vec3(0.68, 0.75, 0.9);
uniform vec3 rim : source_color = vec3(1.0, 0.8, 0.55);
uniform float dim = 1.0;
varying vec3 world_normal;
void vertex() { world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }
void fragment() {
	float lit = clamp(dot(world_normal, normalize(sun_dir)) * 0.5 + 0.5, 0.0, 1.0);
	float up = clamp(world_normal.y * 0.5 + 0.5, 0.0, 1.0);
	vec3 col = mix(bottom, top, smoothstep(0.15, 0.85, lit * 0.6 + up * 0.4));
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	col = mix(col, rim, edge * lit * 0.5);
	ALBEDO = col * dim;
}
"""

var env: Environment
var sun: DirectionalLight3D
var world_environment: WorldEnvironment
var clouds: MultiMeshInstance3D
var cloud_material: ShaderMaterial
var horizon: Node3D
var sky_material: ShaderMaterial
var sky: Sky
var theme: Dictionary = {} ## Current arena theme (see Arenas.ARENAS).
var _base_fog = Color("#cfe2f5")
var _clock = 0.0


func build(arena_theme: Dictionary = {}) -> void:
	name = "SkyEnvironment"
	world_environment = WorldEnvironment.new()
	env = Environment.new()
	var shader = Shader.new()
	shader.code = SKY_SHADER
	sky_material = ShaderMaterial.new()
	sky_material.shader = shader
	sky = Sky.new()
	sky.sky_material = sky_material
	sky.radiance_size = Sky.RADIANCE_SIZE_64 if Settings.effective_quality() <= 1 else Sky.RADIANCE_SIZE_128
	sky.process_mode = Sky.PROCESS_MODE_QUALITY
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.85
	env.ambient_light_color = Color("#ffe8cc")
	env.ambient_light_energy = 0.55
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.05
	env.tonemap_white = 6.0
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.glow_strength = 0.95
	env.glow_bloom = 0.05
	env.glow_normalized = true
	env.set_glow_level(0, 0.0)
	env.set_glow_level(1, 0.6)
	env.set_glow_level(2, 1.0)
	env.set_glow_level(3, 0.8)
	env.set_glow_level(4, 0.5)
	env.set_glow_level(5, 0.25)
	env.glow_hdr_threshold = 1.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.ssao_radius = 1.2
	env.ssao_intensity = 1.6
	env.ssao_power = 1.3
	env.ssao_light_affect = 0.15
	env.ssil_radius = 4.0
	env.ssil_intensity = 0.7
	env.ssr_max_steps = 48
	env.ssr_fade_in = 0.15
	env.ssr_fade_out = 2.0
	env.volumetric_fog_density = 0.006
	env.volumetric_fog_albedo = Color("#fff4e6")
	env.volumetric_fog_anisotropy = 0.55
	env.volumetric_fog_length = 80.0
	env.volumetric_fog_sky_affect = 0.0
	env.volumetric_fog_ambient_inject = 0.15
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = _base_fog
	env.fog_light_energy = 1.0
	env.fog_sun_scatter = 0.25
	env.fog_depth_begin = 45.0
	env.fog_depth_end = 340.0
	env.fog_density = 0.6
	env.fog_aerial_perspective = 0.4
	env.fog_sky_affect = 0.0
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.16
	env.adjustment_contrast = 1.07
	env.adjustment_brightness = 1.02
	world_environment.environment = env
	add_child(world_environment)
	sun = DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-34, -48, 0)
	sun.light_color = Color("#ffd8a6")
	sun.light_energy = 1.85
	sun.light_angular_distance = 1.2
	sun.shadow_enabled = true
	sun.shadow_blur = 1.1
	sun.light_volumetric_fog_energy = 1.4
	sun.directional_shadow_blend_splits = true
	sun.shadow_bias = 0.04
	sun.shadow_normal_bias = 1.2
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 75.0
	sun.directional_shadow_fade_start = 0.85
	add_child(sun)
	var fill = DirectionalLight3D.new()
	fill.name = "SkyFill"
	fill.rotation_degrees = Vector3(-55, 135, 0)
	fill.light_color = Color("#9fc6ff")
	fill.light_energy = 0.28
	fill.shadow_enabled = false
	fill.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	add_child(fill)
	_build_clouds()
	apply_theme(arena_theme)


func _build_clouds() -> void:
	var shader = Shader.new()
	shader.code = CLOUD_SHADER
	cloud_material = ShaderMaterial.new()
	cloud_material.shader = shader
	cloud_material.set_shader_parameter("sun_dir", -sun.global_transform.basis.z if sun.is_inside_tree() else Vector3(0.45, 0.55, -0.5))
	var puff = SphereMesh.new()
	puff.radius = 1.0
	puff.height = 2.0
	puff.radial_segments = 14
	puff.rings = 8
	var rng = RandomNumberGenerator.new()
	rng.seed = 404
	var transforms: Array[Transform3D] = []
	for cluster in 34:
		var angle = rng.randf() * TAU
		var radius = rng.randf_range(90.0, 330.0)
		var center = Vector3(cos(angle) * radius, rng.randf_range(48.0, 85.0), sin(angle) * radius)
		var size = rng.randf_range(7.0, 16.0)
		var puffs = rng.randi_range(6, 11)
		for i in puffs:
			var offset = Vector3(rng.randf_range(-1.6, 1.6), rng.randf_range(-0.2, 0.9), rng.randf_range(-1.0, 1.0)) * size
			var s = size * rng.randf_range(0.45, 0.9)
			offset.y = absf(offset.y) * 0.6
			transforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(s, s * 0.72, s)), center + offset))
		for i in 3:
			var flat = Vector3(rng.randf_range(-1.2, 1.2), -0.25, rng.randf_range(-0.7, 0.7)) * size
			transforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(size * 1.1, size * 0.32, size * 0.8)), center + flat))
	var mm = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = puff
	mm.instance_count = transforms.size()
	for i in transforms.size():
		mm.set_instance_transform(i, transforms[i])
	clouds = MultiMeshInstance3D.new()
	clouds.name = "Clouds"
	clouds.multimesh = mm
	clouds.material_override = cloud_material
	clouds.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(clouds)


## Re-skins sky, sun, ambient light, fog and the horizon for an arena theme.
func apply_theme(arena_theme: Dictionary) -> void:
	theme = arena_theme
	sky_material.set_shader_parameter("zenith", _color("zenith", "#295bb8"))
	sky_material.set_shader_parameter("horizon", _color("horizon", "#b3dbff"))
	sky_material.set_shader_parameter("glow", _color("glow", "#ffbd75"))
	sky_material.set_shader_parameter("ground", _color("ground", "#5c754d"))
	sky_material.set_shader_parameter("cloud_cover", float(theme.get("clouds", 0.55)))
	sky_material.set_shader_parameter("stars", float(theme.get("stars", 0.0)))
	sun.rotation_degrees = theme.get("sun_rot", Vector3(-34, -48, 0))
	sun.light_color = _color("sun_color", "#ffd8a6")
	sun.light_energy = float(theme.get("sun_energy", 1.85))
	env.ambient_light_color = _color("ambient", "#ffe8cc")
	env.ambient_light_energy = float(theme.get("ambient_energy", 0.55))
	env.tonemap_exposure = float(theme.get("exposure", 1.05))
	_base_fog = _color("fog", "#cfe2f5")
	env.fog_light_color = _base_fog
	var sun_dir = Basis.from_euler(sun.rotation).z
	cloud_material.set_shader_parameter("sun_dir", sun_dir)
	cloud_material.set_shader_parameter("rim", _color("glow", "#ffbd75").lerp(Color.WHITE, 0.3))
	if horizon != null:
		horizon.free()
	_build_horizon()


func _color(key: String, fallback: String) -> Color:
	return Color(theme.get(key, fallback))


## Ground plane, rolling hills, trees and an optional city skyline outside the fence.
## Child order matters: index 2 is the tree crowns (toggled by apply_quality).
func _build_horizon() -> void:
	horizon = Node3D.new()
	horizon.name = "Horizon"
	add_child(horizon)
	var ground = MeshInstance3D.new()
	var plane = PlaneMesh.new()
	plane.size = Vector2(1400, 1400)
	ground.mesh = plane
	var grass = StandardMaterial3D.new()
	grass.albedo_color = _color("land", "#6f9a45")
	grass.roughness = 1.0
	ground.material_override = grass
	ground.position.y = -0.05
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	horizon.add_child(ground)
	var rng = RandomNumberGenerator.new()
	rng.seed = 77
	var hill = SphereMesh.new()
	hill.radius = 1.0
	hill.height = 2.0
	hill.radial_segments = 20
	hill.rings = 10
	var hill_mat = StandardMaterial3D.new()
	hill_mat.vertex_color_use_as_albedo = true
	hill_mat.roughness = 1.0
	var hills = MultiMesh.new()
	hills.transform_format = MultiMesh.TRANSFORM_3D
	hills.use_colors = true
	hills.mesh = hill
	hills.instance_count = 46
	for i in hills.instance_count:
		var a = TAU * i / hills.instance_count + rng.randf_range(-0.05, 0.05)
		var r = rng.randf_range(250.0, 420.0)
		var w = rng.randf_range(60.0, 130.0)
		var h = rng.randf_range(14.0, 42.0)
		hills.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(w, h, w * 0.7)), Vector3(cos(a) * r, -h * 0.25, sin(a) * r)))
		var hill_colors: Array = theme.get("hills", ["#6a9a4a", "#8fb05c"])
		hills.set_instance_color(i, Color(hill_colors[0]).lerp(Color(hill_colors[1]), rng.randf()).darkened(rng.randf() * 0.15))
	var hills_node = MultiMeshInstance3D.new()
	hills_node.multimesh = hills
	hills_node.material_override = hill_mat
	hills_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	horizon.add_child(hills_node)
	var crown = SphereMesh.new()
	crown.radius = 1.0
	crown.height = 1.8
	crown.radial_segments = 10
	crown.rings = 6
	var trees = MultiMesh.new()
	trees.transform_format = MultiMesh.TRANSFORM_3D
	trees.use_colors = true
	trees.mesh = crown
	var tree_colors: Array = theme.get("trees", [])
	trees.instance_count = 220 if not tree_colors.is_empty() else 0
	var trunks = MultiMesh.new()
	trunks.transform_format = MultiMesh.TRANSFORM_3D
	var trunk = CylinderMesh.new()
	trunk.top_radius = 0.3
	trunk.bottom_radius = 0.45
	trunk.height = 1.0
	trunk.radial_segments = 6
	trunks.mesh = trunk
	trunks.instance_count = trees.instance_count
	for i in trees.instance_count:
		var a = rng.randf() * TAU
		var r = rng.randf_range(95.0, 210.0)
		var s = rng.randf_range(4.0, 8.5)
		var base = Vector3(cos(a) * r, 0.0, sin(a) * r)
		trees.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3(s, s * rng.randf_range(0.9, 1.2), s)), base + Vector3(0, s * 1.6, 0)))
		trees.set_instance_color(i, Color(tree_colors[0]).lerp(Color(tree_colors[1]), rng.randf()).darkened(rng.randf() * 0.2))
		trunks.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3(s * 0.4, s * 1.4, s * 0.4)), base + Vector3(0, s * 0.7, 0)))
	var tree_mat = StandardMaterial3D.new()
	tree_mat.vertex_color_use_as_albedo = true
	tree_mat.roughness = 0.95
	var tree_node = MultiMeshInstance3D.new()
	tree_node.multimesh = trees
	tree_node.material_override = tree_mat
	tree_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	horizon.add_child(tree_node)
	var bark = StandardMaterial3D.new()
	bark.albedo_color = Color("#6b4a2e")
	var trunk_node = MultiMeshInstance3D.new()
	trunk_node.multimesh = trunks
	trunk_node.material_override = bark
	trunk_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	horizon.add_child(trunk_node)
	var skyline: Array = theme.get("skyline", [])
	if not skyline.is_empty():
		_build_skyline(Color(skyline[0]), Color(skyline[1]))


## Distant towers with lit window bands (office park and stadium city backdrop).
func _build_skyline(dark: Color, light: Color) -> void:
	var rng = RandomNumberGenerator.new()
	rng.seed = 909
	var tower = BoxMesh.new()
	var towers = MultiMesh.new()
	towers.transform_format = MultiMesh.TRANSFORM_3D
	towers.use_colors = true
	towers.mesh = tower
	towers.instance_count = 90
	for i in towers.instance_count:
		var a = TAU * i / towers.instance_count + rng.randf_range(-0.03, 0.03)
		var r = rng.randf_range(150.0, 260.0)
		var size = Vector3(rng.randf_range(10.0, 24.0), rng.randf_range(24.0, 90.0), rng.randf_range(10.0, 24.0))
		var basis = Basis(Vector3.UP, -a).scaled(size)
		towers.set_instance_transform(i, Transform3D(basis, Vector3(cos(a) * r, size.y * 0.5 - 1.0, sin(a) * r)))
		towers.set_instance_color(i, dark.lerp(light, rng.randf()))
	var shader = Shader.new()
	shader.code = """shader_type spatial;
render_mode cull_back;
varying vec3 local;
varying vec3 scale;
void vertex() {
	local = VERTEX;
	scale = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
}
void fragment() {
	vec3 p = (local + 0.5) * scale;
	float side = step(0.5, abs(NORMAL.x) + abs(NORMAL.z));
	vec2 cell = vec2(fract((p.x + p.z) / 3.0), fract(p.y / 3.2));
	float window = step(0.25, cell.x) * step(cell.x, 0.75) * step(0.3, cell.y) * step(cell.y, 0.75) * side;
	float lit = step(0.55, fract(sin(dot(floor(vec2(p.x + p.z, p.y) / vec2(3.0, 3.2)), vec2(12.9898, 78.233))) * 43758.5453));
	ALBEDO = mix(COLOR.rgb, vec3(0.85, 0.92, 1.0), window * 0.35);
	EMISSION = vec3(1.0, 0.86, 0.55) * window * lit * 0.9;
	ROUGHNESS = mix(0.8, 0.15, window);
}
"""
	var mat = ShaderMaterial.new()
	mat.shader = shader
	var node = MultiMeshInstance3D.new()
	node.name = "Skyline"
	node.multimesh = towers
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	horizon.add_child(node)


func _ready() -> void:
	if cloud_material != null:
		cloud_material.set_shader_parameter("sun_dir", sun.global_transform.basis.z)


func apply_quality(profile: Dictionary, forward_plus: bool) -> void:
	var level: int = Settings.effective_quality()
	sun.shadow_enabled = profile["shadows"]
	sun.directional_shadow_max_distance = maxf(20.0, profile["shadow_distance"])
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if float(profile["shadow_distance"]) > 60.0 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.shadow_blur = 1.4 if level >= 3 else 1.1
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH if level >= 3 else (RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM if level == 2 else RenderingServer.SHADOW_QUALITY_SOFT_LOW))
	env.ssao_enabled = profile["ssao"] and forward_plus
	env.glow_enabled = profile["glow"]
	env.ssil_enabled = forward_plus and level >= 2
	env.ssr_enabled = forward_plus and level >= 3
	env.volumetric_fog_enabled = forward_plus and level >= 3
	sky.radiance_size = Sky.RADIANCE_SIZE_64 if level <= 1 else (Sky.RADIANCE_SIZE_256 if level >= 3 else Sky.RADIANCE_SIZE_128)
	horizon.get_child(2).visible = float(profile["trees"]) > 80.0


## Darkness dims everything; lava warms the fog. Called every frame with smoothed values.
func set_mood(darkness: float, lava_heat: float, delta: float) -> void:
	_clock += delta
	clouds.position.x = fmod(_clock * 0.8, 120.0)
	sun.light_energy = lerpf(float(theme.get("sun_energy", 1.85)), 0.16, darkness)
	env.ambient_light_energy = lerpf(float(theme.get("ambient_energy", 0.55)), 0.2, darkness)
	env.background_energy_multiplier = lerpf(1.0, 0.12, darkness)
	cloud_material.set_shader_parameter("dim", lerpf(1.0, 0.18, darkness))
	var fog = _base_fog.lerp(Color("#ff9a5a"), lava_heat * 0.7).darkened(darkness * 0.85)
	env.fog_light_color = env.fog_light_color.lerp(fog, clampf(delta * 2.0, 0.0, 1.0))
	env.adjustment_saturation = lerpf(1.14, 0.85, darkness)
