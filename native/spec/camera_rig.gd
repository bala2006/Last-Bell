extends RefCounted
## Third-person follow camera with a collision-swept boom, look input (mouse, touch,
## gamepad), spectating, menu showcase framing, and trauma-style screen shake.

const Actor = preload("res://src/game/actor.gd")
const SHOULDER := 0.85
const PITCH_MIN := -0.75
const PITCH_MAX := 1.25
const MOUSE_SENSITIVITY := 0.0026
const SHOWCASE := {
	"home": {"distance": 6.8, "height": 1.2, "offset": -1.9, "yaw": 0.35, "fov": 44.0},
	"locker": {"distance": 5.2, "height": 1.15, "offset": -2.05, "yaw": 0.0, "fov": 44.0},
	"shop": {"distance": 6.0, "height": 1.15, "offset": -1.8, "yaw": -0.25, "fov": 46.0},
	"wide": {"distance": 9.0, "height": 3.4, "offset": 0.0, "yaw": 0.6, "fov": 55.0},
}

var g: Node3D
var camera: Camera3D
var yaw = 0.0
var pitch = 0.32
var distance = 4.6
var pivot = Vector3.ZERO
var mode = "play"
var showcase = "home"
var overhead = false
var _trauma = 0.0
var _sphere = SphereShape3D.new()
var _menu_clock = 0.0
var _rng = RandomNumberGenerator.new()
var _query = PhysicsShapeQueryParameters3D.new()
var _boom_fraction = 1.0
var _menu_active = false
var _last_showcase = ""


func _init(game: Node3D, cam: Camera3D) -> void:
	g = game
	camera = cam
	_sphere.radius = 0.24
	_query.shape = _sphere
	_query.collision_mask = 1
	_query.margin = 0.06


func forward_flat() -> Vector3:
	return Vector3(-sin(yaw), 0.0, -cos(yaw))


func reset_behind(a: Actor) -> void:
	yaw = a.rig.rotation.y
	pitch = 0.32
	pivot = Vector3.ZERO


func add_shake(amount: float) -> void:
	if Settings.camera_shake:
		_trauma = clampf(_trauma + amount, 0.0, 1.0)


func look(relative: Vector2, scale := 1.0) -> void:
	var invert = -1.0 if Settings.invert_y else 1.0
	yaw = wrapf(yaw - relative.x * MOUSE_SENSITIVITY * scale, -PI, PI)
	pitch = clampf(pitch + relative.y * MOUSE_SENSITIVITY * scale * invert, PITCH_MIN, PITCH_MAX)


func zoom(step: float) -> void:
	distance = clampf(distance + step, 2.2, 12.0)


func update(delta: float) -> void:
	if mode == "menu":
		_update_menu(delta)
	else:
		_menu_active = false
		_update_follow(delta)
	if _trauma > 0.0:
		var s = _trauma * _trauma * 0.35
		camera.global_position += Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), _rng.randf_range(-1, 1)) * s
		camera.rotation.z = _rng.randf_range(-1, 1) * s * 0.08
		_trauma = maxf(_trauma - delta * 1.8, 0.0)
	else:
		camera.rotation.z = 0.0


func _update_follow(delta: float) -> void:
	var stick = Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
	if stick.length() > 0.18:
		look(stick * delta * 900.0, Settings.look_sensitivity)
	camera.h_offset = lerpf(camera.h_offset, 0.0, clampf(delta * 6.0, 0.0, 1.0))
	camera.fov = lerpf(camera.fov, 72.0 + (6.0 if g.player.dash_t > 0.0 else 0.0), clampf(delta * 8.0, 0.0, 1.0))
	var subject: Actor = g.camera_actor()
	var scale_factor = subject.scale_factor()
	var head = subject.body.global_position + Vector3(0, 1.65 * scale_factor, 0)
	var teleported = pivot == Vector3.ZERO or pivot.distance_to(head) > 8.0
	if teleported:
		pivot = head
	pivot = pivot.lerp(head, clampf(1.0 - exp(-22.0 * delta), 0.0, 1.0))
	var spectating: bool = not g.match_state.is_alive(g.player.id) and overhead
	var basis = Basis.from_euler(Vector3(-0.95 if spectating else -pitch, yaw, 0.0))
	var boom = (14.0 if spectating else distance) * scale_factor
	var wanted = pivot + basis.x * SHOULDER * scale_factor + basis.z * boom
	var query = _query
	query.transform = Transform3D(Basis.IDENTITY, head)
	query.motion = wanted - head
	query.collision_mask = 1
	query.margin = 0.08
	var sweep = g.get_world_3d().direct_space_state.cast_motion(query)
	var safe_fraction = maxf(0.0, sweep[0] - 0.015)
	_boom_fraction = safe_fraction if safe_fraction < _boom_fraction or teleported else lerpf(_boom_fraction, safe_fraction, 1.0 - exp(-8.0 * delta))
	camera.global_transform = Transform3D(basis, head + query.motion * _boom_fraction)
	if teleported:
		camera.reset_physics_interpolation()
	_update_actor_visuals()


## Typed native loop in art_fast.cpp avoids property dispatch for every classmate.
func _update_actor_visuals() -> void:
	for a: Actor in g.actors:
		if not a.body.visible:
			continue
		var actor_head = a.body.global_position + Vector3(0, 1.3 * a.scale_factor(), 0)
		var to_camera = camera.global_position.distance_to(actor_head)
		a.rig.set_camera_faded(to_camera < 1.6 * a.scale_factor())
		a.rig.update_lod(to_camera)


func _update_menu(delta: float) -> void:
	_menu_clock += delta
	var frame: Dictionary = SHOWCASE.get(showcase, SHOWCASE["home"])
	var target: Vector3 = g.showcase_position + Vector3(0, frame["height"], 0)
	var facing: float = g.showcase_yaw + frame["yaw"] + sin(_menu_clock * 0.25) * 0.08
	var boom = Vector3(-sin(facing), 0.18, -cos(facing)).normalized() * float(frame["distance"])
	var wanted = target + boom
	var changed = not _menu_active or _last_showcase != showcase
	var k = 1.0 if changed else clampf(1.0 - exp(-8.0 * delta), 0.0, 1.0)
	var current = camera.global_position.lerp(wanted, k) if camera.global_position.distance_to(wanted) < 30.0 else wanted
	camera.global_position = current
	camera.look_at(target, Vector3.UP)
	camera.h_offset = lerpf(camera.h_offset, frame["offset"], k)
	camera.fov = lerpf(camera.fov, frame["fov"], k)
	if changed:
		camera.reset_physics_interpolation()
	_menu_active = true
	_last_showcase = showcase
	for a: Actor in g.actors:
		if a.body.visible:
			a.rig.update_lod(camera.global_position.distance_to(a.body.global_position))
			a.rig.set_camera_faded(false)
