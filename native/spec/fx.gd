extends Node3D
## One-shot world effects: block poofs, floating score text, shockwave rings and confetti.
## Effects far from the camera are skipped, and quality scales particle counts.

const UiKit = preload("res://src/ui/ui_kit.gd")

var camera: Camera3D
var budget = 1.0
var _box_mesh: BoxMesh
var _ring_mesh: TorusMesh
var _impact_mesh: QuadMesh
var _poof_pool: Array[CPUParticles3D] = []


func _ready() -> void:
	name = "Fx"
	_box_mesh = BoxMesh.new()
	_box_mesh.size = Vector3(0.16, 0.16, 0.16)
	_impact_mesh = QuadMesh.new()
	_impact_mesh.size = Vector2(0.3, 0.3)
	var impact_material = StandardMaterial3D.new()
	impact_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	impact_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	impact_material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	impact_material.vertex_color_use_as_albedo = true
	impact_material.albedo_texture = load("res://assets/game/effects/impact-star.png")
	_impact_mesh.material = impact_material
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
	var p: CPUParticles3D = null
	var now = Time.get_ticks_msec()
	for candidate in _poof_pool:
		if now >= int(candidate.get_meta("busy_until", 0)):
			p = candidate
			break
	if p == null:
		if _poof_pool.size() >= (8 if budget < 1.0 else 12):
			return
		p = CPUParticles3D.new()
		p.emitting = false
		p.one_shot = true
		p.explosiveness = 1.0
		p.lifetime = 0.45
		p.mesh = _impact_mesh
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.direction = Vector3.UP
		p.spread = 180.0
		p.initial_velocity_min = 1.8
		p.initial_velocity_max = 4.5
		p.gravity = Vector3(0, -9, 0)
		p.angular_velocity_min = -180.0
		p.angular_velocity_max = 180.0
		var curve = Curve.new()
		curve.add_point(Vector2(0, 1))
		curve.add_point(Vector2(1, 0))
		p.scale_amount_curve = curve
		add_child(p)
		_poof_pool.append(p)
	p.set_meta("busy_until", now + 600)
	p.position = pos
	p.color = color
	p.amount = clampi(int(amount * budget), 4, 24)
	p.restart()
	p.emitting = true


func confetti(pos: Vector3, amount := 60) -> void:
	if not _visible_from_camera(pos, 40.0) or budget <= 0.0 or get_child_count() > 40:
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
