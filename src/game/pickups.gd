extends LastBellPickups
## Checkpoints (+3 points) and Bell coins (currency). Coins spawn as short trails,
## spin in one MultiMesh, and are pulled in by the MAGNET power.

const Actor = preload("res://src/game/actor.gd")
const Balance = preload("res://src/game/match_balance.gd")
const Powers = preload("res://src/data/powers.gd")
const UiKit = preload("res://src/ui/ui_kit.gd")

const GEM_SHADER = """
shader_type spatial;
render_mode shadows_disabled, cull_back;
uniform vec4 tint : source_color = vec4(0.36, 0.9, 1.0, 1.0);
void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	ALBEDO = tint.rgb * 0.55;
	EMISSION = tint.rgb * (0.9 + rim * 2.8 + 0.35 * sin(TIME * 4.0));
	ROUGHNESS = 0.08;
	SPECULAR = 0.9;
	ALPHA = 0.72 + rim * 0.28;
}
"""
const BEAM_SHADER = """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
uniform vec4 tint : source_color = vec4(0.36, 0.9, 1.0, 1.0);
void fragment() {
	float fade = pow(1.0 - UV.y, 2.0) * (0.55 + 0.45 * sin(TIME * 3.0 + UV.y * 8.0));
	float side = 1.0 - abs(UV.x * 2.0 - 1.0);
	ALBEDO = tint.rgb * fade * side * 0.55;
}
"""
const COIN_REACH = 0.95



func build(game: Node3D) -> void:
	g = game
	name = "Pickups"
	var gem_shader = Shader.new()
	gem_shader.code = GEM_SHADER
	var beam_shader = Shader.new()
	beam_shader.code = BEAM_SHADER
	for i in 10:
		var node = Node3D.new()
		node.name = "Checkpoint%d" % i
		add_child(node)
		var gem = MeshInstance3D.new()
		var cube = BoxMesh.new()
		cube.size = Vector3(0.62, 0.62, 0.62)
		gem.mesh = cube
		var gem_mat = ShaderMaterial.new()
		gem_mat.shader = gem_shader
		gem.material_override = gem_mat
		gem.rotation = Vector3(PI / 5.0, 0, PI / 4.0)
		gem.position.y = 1.0
		gem.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(gem)
		var ring = MeshInstance3D.new()
		var torus = TorusMesh.new()
		torus.inner_radius = 0.95
		torus.outer_radius = 1.12
		ring.mesh = torus
		ring.material_override = _glow_mat(Color("#4ee6ff"), 2.2)
		ring.position.y = 0.06
		ring.scale = Vector3(1, 0.25, 1)
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(ring)
		var beam = MeshInstance3D.new()
		var tube = CylinderMesh.new()
		tube.top_radius = 0.42
		tube.bottom_radius = 0.42
		tube.height = 9.0
		tube.cap_top = false
		tube.cap_bottom = false
		tube.radial_segments = 12
		beam.mesh = tube
		var beam_mat = ShaderMaterial.new()
		beam_mat.shader = beam_shader
		beam.material_override = beam_mat
		beam.position.y = 4.5
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(beam)
		var label = Label3D.new()
		label.text = "+3"
		label.font = UiKit.font(700)
		label.font_size = 48
		label.pixel_size = 0.006
		label.outline_size = 14
		label.outline_modulate = Color(0.02, 0.1, 0.18)
		label.modulate = Color("#c8f6ff")
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.position.y = 1.85
		label.visibility_range_end = 40.0
		node.add_child(label)
		var light = OmniLight3D.new()
		light.light_color = Color("#4ee6ff")
		light.light_energy = 0.9
		light.omni_range = 3.5
		light.position.y = 1.0
		light.distance_fade_enabled = true
		light.distance_fade_begin = 25.0
		light.distance_fade_length = 10.0
		node.add_child(light)
		node.visible = false
		checkpoints.append({"node": node, "gem": gem, "label": label, "position": Vector3.ZERO, "active": false, "delay": 0.0, "life": 0.0})
	_build_coins()


func _glow_mat(color: Color, energy: float) -> StandardMaterial3D:
	var m = StandardMaterial3D.new()
	m.albedo_color = color
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	return m


func _build_coins() -> void:
	var mesh = CylinderMesh.new()
	mesh.top_radius = 0.26
	mesh.bottom_radius = 0.26
	mesh.height = 0.07
	mesh.radial_segments = 16
	var m = StandardMaterial3D.new()
	m.albedo_color = Color("#ffc93c")
	m.metallic = 0.85
	m.roughness = 0.28
	m.emission_enabled = true
	m.emission = Color("#ffb21e")
	m.emission_energy_multiplier = 0.7
	m.rim_enabled = true
	m.rim = 0.6
	mesh.material = m
	var mm = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = 60
	_coin_mesh = MultiMeshInstance3D.new()
	_coin_mesh.name = "Coins"
	_coin_mesh.multimesh = mm
	_coin_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_coin_mesh)
	for i in mm.instance_count:
		coins.append({"position": Vector3.ZERO, "active": false, "value": 1, "delay": 0.0})
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3.ZERO))


# ---------------------------------------------------------- checkpoints ---

# ---------------------------------------------------------------- coins ---

