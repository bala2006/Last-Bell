extends Node3D
## One-shot world effects: block poofs, floating score text, shockwave rings and confetti.
## Effects far from the camera are skipped, and quality scales particle counts.

const UiKit = preload("res://src/ui/ui_kit.gd")

var camera: Camera3D
var budget = 1.0
var _box_mesh: BoxMesh
var _ring_mesh: TorusMesh


func _ready() -> void:
	name = "Fx"
	_box_mesh = BoxMesh.new()
	_box_mesh.size = Vector3(0.16, 0.16, 0.16)
	_ring_mesh = TorusMesh.new()
	_ring_mesh.inner_radius = 0.92
	_ring_mesh.outer_radius = 1.0
	_ring_mesh.rings = 32
	_ring_mesh.ring_segments = 4


func _visible_from_camera(pos: Vector3, limit := 30.0) -> bool:
	return camera == null or camera.global_position.distance_to(pos) <= limit


func poof(pos: Vector3, color: Color, amount: int) -> void:
	if not _visible_from_camera(pos) or budget <= 0.0:
		return
	var p = CPUParticles3D.new()
	p.position = pos
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = maxi(4, int(amount * budget))
	p.lifetime = 0.6
	var m = StandardMaterial3D.new()
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = 0.8
	var mesh = _box_mesh.duplicate() as BoxMesh
	mesh.material = m
	p.mesh = mesh
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = 2.5
	p.initial_velocity_max = 5.5
	p.gravity = Vector3(0, -12, 0)
	var curve = Curve.new()
	curve.add_point(Vector2(0, 1))
	curve.add_point(Vector2(1, 0))
	p.scale_amount_curve = curve
	add_child(p)
	p.emitting = true
	get_tree().create_timer(1.2).timeout.connect(p.queue_free)


func confetti(pos: Vector3, amount := 60) -> void:
	if not _visible_from_camera(pos, 40.0):
		return
	var p = CPUParticles3D.new()
	p.position = pos
	p.one_shot = true
	p.explosiveness = 0.9
	p.amount = maxi(10, int(amount * budget))
	p.lifetime = 2.2
	var quad = QuadMesh.new()
	quad.size = Vector2(0.12, 0.18)
	var m = StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	quad.material = m
	p.mesh = quad
	p.direction = Vector3.UP
	p.spread = 70.0
	p.initial_velocity_min = 5.0
	p.initial_velocity_max = 9.0
	p.gravity = Vector3(0, -6, 0)
	p.damping_min = 1.5
	p.damping_max = 3.0
	p.angular_velocity_min = -400.0
	p.angular_velocity_max = 400.0
	var ramp = Gradient.new()
	ramp.colors = PackedColorArray([UiKit.GOLD, UiKit.RED, UiKit.CYAN, UiKit.GREEN, UiKit.PURPLE, UiKit.PINK])
	p.color_initial_ramp = ramp
	add_child(p)
	p.emitting = true
	get_tree().create_timer(2.6).timeout.connect(p.queue_free)


func pop_text(text: String, pos: Vector3, color: Color, pixel := 0.012, rise := 1.0) -> void:
	if not _visible_from_camera(pos):
		return
	var l = Label3D.new()
	l.text = text
	l.font = UiKit.font(700)
	l.font_size = 64
	l.pixel_size = pixel
	l.outline_size = 16
	l.outline_modulate = Color(0.05, 0.05, 0.12)
	l.modulate = color
	l.position = pos
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.render_priority = 5
	l.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	l.scale = Vector3.ONE * 0.3
	add_child(l)
	var tw = l.create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "scale", Vector3.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "position:y", pos.y + rise, 1.1).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 0.0, 0.45).set_delay(0.7)
	tw.chain().tween_callback(l.queue_free)


## Flat expanding ring on the ground (stomp, pogo, magnet, bell shockwave).
func ring_wave(pos: Vector3, color: Color, radius: float, duration: float) -> void:
	if not _visible_from_camera(pos, 40.0):
		return
	var ring = MeshInstance3D.new()
	ring.mesh = _ring_mesh
	var m = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = 1.5
	ring.material_override = m
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.position = pos
	ring.scale = Vector3(0.2, 0.3, 0.2)
	add_child(ring)
	var tw = ring.create_tween().set_parallel(true)
	tw.tween_property(ring, "scale", Vector3(radius, 0.6, radius), duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(m, "albedo_color:a", 0.0, duration)
	tw.chain().tween_callback(ring.queue_free)
