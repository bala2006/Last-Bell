extends Node3D
## Kenney character meshes on the existing movement, attack and cosmetic pivots.
## Imported clips never control authoritative simulation or collision.

const Cosmetics = preload("res://src/characters/cosmetics.gd")
const PX := 0.06
const BUBBLE_SHADER := """
shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, blend_add, shadows_disabled;
uniform vec4 tint : source_color = vec4(0.66, 0.45, 1.0, 1.0);
void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.4);
	float bands = 0.5 + 0.5 * sin(TIME * 5.0 + UV.y * 36.0);
	ALBEDO = tint.rgb * (0.06 + rim * (1.4 + bands * 0.5));
}
"""

static var _bubble_material: ShaderMaterial
var detail_distance = 22.0
var look: Dictionary = {}
var trail_enabled = true
var _root: Node3D
var _hip_l: Node3D
var _hip_r: Node3D
var _shoulder_l: Node3D
var _shoulder_r: Node3D
var _head: Node3D
var _phase = 0.0
var _swing = 0.0
var _hurt = 0.0
var _landing = 0.0
var _was_grounded = true
var _cloth: Texture2D
var _windup = 0.0
var _protected = false
var _camera_faded = false
var _ghost = 0.0
var _meshes: Array[MeshInstance3D] = []
var _extra_meshes: Array[MeshInstance3D] = []
var _distant: MeshInstance3D
var _spinner: Node3D
var _wings: Node3D
var _trail: CPUParticles3D
var _bubble: MeshInstance3D
var _look_yaw = 0.0
var _look_pitch = 0.0
var _tracking_look = false


## Legacy signature kept for tests and simple callers.
func build(shirt: Color, pants: Color, skin: Color, hair: Color, cloth: Texture2D) -> void:
	build_look({"shirt": shirt.to_html(false), "pants": pants.to_html(false), "skin": skin.to_html(false), "hair": hair.to_html(false)}, cloth)


func build_look(new_look: Dictionary, cloth: Texture2D) -> void:
	_cloth = cloth
	look = new_look.duplicate()
	_root = Node3D.new()
	_root.name = "ImportedBody"
	add_child(_root)
	_hip_l = _pivot(Vector3(-2, 12, 0))
	_hip_r = _pivot(Vector3(2, 12, 0))
	_shoulder_l = _pivot(Vector3(-6, 23, 0))
	_shoulder_r = _pivot(Vector3(6, 23, 0))
	_head = _pivot(Vector3(0, 24, 0))
	var parents = {"torso": _root, "head": _head, "leg-left": _hip_l, "leg-right": _hip_r, "arm-left": _shoulder_l, "arm-right": _shoulder_r}
	_meshes.assign(preload("res://src/characters/avatar_assets.gd").attach(parents, look))
	_build_cosmetics()
	_distant = preload("res://src/characters/avatar_assets.gd").distant(look)
	add_child(_distant)


## Rebuilds the avatar in place (used by the locker preview and bot rerolls).
func apply_look(new_look: Dictionary) -> void:
	for child in get_children():
		if child != _bubble:
			remove_child(child)
			child.queue_free()
	_meshes.clear()
	_extra_meshes.clear()
	_spinner = null
	_wings = null
	_trail = null
	_protected = false
	_camera_faded = false
	build_look(new_look, _cloth)
	if _ghost > 0.0:
		var ghost = _ghost
		_ghost = 0.0
		set_ghost(ghost)


func _build_cosmetics() -> void:
	var body = Cosmetics.Mesher.new()
	var accent: String = look.get("accent", "")
	if accent != "":
		Cosmetics.accent(body, Color(accent))
	var emblem: String = look.get("emblem", "")
	if emblem != "":
		Cosmetics.emblem(body, emblem, Color(accent) if accent != "" else Color("#ffc93c"))
	var mover = Cosmetics.pack(body, look.get("pack", ""), Color(look.get("pack_color", "#ffffff")))
	if mover != null:
		_root.add_child(mover)
		_wings = mover
		for wing in mover.get_children():
			for mesh in wing.get_children():
				_extra_meshes.append(mesh)
	_extra_meshes.append_array(body.build(_root))
	var hat = Cosmetics.Mesher.new()
	var spinner = Cosmetics.hat(hat, look.get("hat", ""), Color(look.get("hat_color", "#ffffff")))
	if spinner != null:
		_head.add_child(spinner)
		_spinner = spinner
		for mesh in spinner.get_children():
			_extra_meshes.append(mesh)
	_extra_meshes.append_array(hat.build(_head, 2.6))
	_trail = Cosmetics.trail(look.get("trail", ""), look.get("trail_colors", []))
	if _trail != null:
		add_child(_trail)


func _pivot(pos_px: Vector3) -> Node3D:
	var n = Node3D.new()
	n.position = pos_px * PX
	_root.add_child(n)
	return n


func swing() -> void:
	_swing = 1.0
	_windup = 0.0


func prepare_attack(duration: float) -> void:
	_windup = duration


func set_protected(enabled: bool) -> void:
	if _protected == enabled:
		return
	_protected = enabled
	# Per-instance glow leaves every other classmate's shared material unchanged.
	for mesh: MeshInstance3D in _meshes:
		if is_instance_valid(mesh):
			mesh.set_instance_shader_parameter("protection_glow", 1.0 if enabled else 0.0)


func _all_meshes() -> Array[MeshInstance3D]:
	var all: Array[MeshInstance3D] = []
	all.append_array(_meshes)
	all.append_array(_extra_meshes)
	if _distant != null:
		all.append(_distant)
	return all


func _apply_transparency() -> void:
	var value = maxf(0.8 if _camera_faded else 0.0, _ghost)
	for mesh in _all_meshes():
		if is_instance_valid(mesh):
			mesh.transparency = value


func set_camera_faded(enabled: bool) -> void:
	if _camera_faded == enabled:
		return
	_camera_faded = enabled
	_apply_transparency()


## Sneak power: 0 = solid, ~0.7 = see-through.
func set_ghost(amount: float) -> void:
	if is_equal_approx(_ghost, amount):
		return
	_ghost = amount
	_apply_transparency()


func set_bubble(enabled: bool) -> void:
	if enabled and _bubble == null:
		if _bubble_material == null:
			var shader = Shader.new()
			shader.code = BUBBLE_SHADER
			_bubble_material = ShaderMaterial.new()
			_bubble_material.shader = shader
		_bubble = MeshInstance3D.new()
		var sphere = SphereMesh.new()
		sphere.radius = 0.95
		sphere.height = 2.3
		_bubble.mesh = sphere
		_bubble.position.y = 1.0
		_bubble.material_override = _bubble_material
		_bubble.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_bubble)
	if _bubble != null:
		_bubble.visible = enabled


func update_lod(distance: float) -> void:
	var detailed = distance < detail_distance
	if _root.visible == detailed:
		return
	_root.visible = detailed
	_distant.visible = not detailed


func reset_pose() -> void:
	_phase = 0.0
	_swing = 0.0
	_windup = 0.0
	_hurt = 0.0
	_landing = 0.0
	_was_grounded = true
	_root.rotation = Vector3.ZERO
	_tracking_look = false
	_head.rotation = Vector3.ZERO
	_root.position = Vector3.ZERO
	_root.scale = Vector3.ONE
	set_ghost(0.0)
	set_bubble(false)


func look_toward(yaw: float, pitch: float) -> void:
	_tracking_look = true
	_look_yaw = clampf(wrapf(yaw - rotation.y, -PI, PI), -PI * 0.5, PI * 0.5)
	_look_pitch = clampf(pitch, -0.65, 0.8)


func stop_looking() -> void:
	_tracking_look = false


func hurt() -> void:
	_hurt = 1.0


func animate(delta: float, speed: float, on_floor: bool, frozen: bool) -> void:
	if _trail != null:
		_trail.emitting = trail_enabled and on_floor and speed > 2.0 and visible
	if _spinner != null:
		_spinner.rotation.y += delta * (6.0 + speed * 3.0)
	if _wings != null:
		var flap = sin(Time.get_ticks_msec() * (0.004 if on_floor else 0.02)) * (0.15 if on_floor else 0.55)
		for wing in _wings.get_children():
			wing.rotation.y = flap * (1.0 if wing.name == "L" else -1.0)
	if on_floor and not _was_grounded:
		_landing = 1.0
	_was_grounded = on_floor
	_landing = maxf(_landing - delta * 5.5, 0.0)
	if not _root.visible:
		return
	var moving = clampf(speed / 6.5, 0.0, 1.0)
	if on_floor and not frozen:
		_phase += delta * (5.0 + speed * 1.5)
	var leg = sin(_phase) * 0.95 * moving
	var t_hip_l = leg
	var t_hip_r = -leg
	var t_arm_l = -leg * 0.85
	var t_arm_r = leg * 0.85
	var t_arm_out = 0.06
	_windup = maxf(_windup - delta, 0.0)
	if _windup > 0.0:
		t_arm_r = -1.25
	if not on_floor:
		t_hip_l = 0.45
		t_hip_r = -0.25
		t_arm_l = -0.6
		t_arm_r = -0.6
		t_arm_out = 0.45
	if frozen:
		t_hip_l = 0.0
		t_hip_r = 0.0
		t_arm_l = 0.0
		t_arm_r = 0.0
		t_arm_out = 1.35
	if moving < 0.05 and on_floor and not frozen and _windup <= 0.0:
		var idle = sin(Time.get_ticks_msec() * 0.0021 + get_instance_id() % 7)
		t_arm_l = idle * 0.05
		t_arm_r = -idle * 0.05
	_swing = maxf(_swing - delta * 4.5, 0.0)
	var swing_amount = sin(_swing * PI) * 2.1
	var k = 1.0 - exp(-delta * 14.0)
	_hip_l.rotation.x = lerpf(_hip_l.rotation.x, t_hip_l, k)
	_hip_r.rotation.x = lerpf(_hip_r.rotation.x, t_hip_r, k)
	_shoulder_l.rotation.x = lerpf(_shoulder_l.rotation.x, t_arm_l, k)
	_shoulder_r.rotation.x = lerpf(_shoulder_r.rotation.x, t_arm_r, k) if _swing <= 0.0 else t_arm_r + swing_amount
	_shoulder_l.rotation.z = lerpf(_shoulder_l.rotation.z, -t_arm_out, k)
	_shoulder_r.rotation.z = lerpf(_shoulder_r.rotation.z, t_arm_out, k)
	_head.rotation.x = lerpf(_head.rotation.x, _look_pitch if _tracking_look else (-0.12 * moving if on_floor else 0.15), k)
	_head.rotation.y = lerp_angle(_head.rotation.y, _look_yaw if _tracking_look else 0.0, k)
	var bob = absf(sin(_phase)) * 0.06 * moving if on_floor else 0.0
	if frozen:
		bob = sin(Time.get_ticks_msec() * 0.06) * 0.01
	elif moving < 0.05 and on_floor:
		bob = sin(Time.get_ticks_msec() * 0.0042) * 0.012
	_root.position.y = bob - sin(_landing * PI) * 0.06
	_root.rotation.x = lerpf(_root.rotation.x, -0.08 * moving if on_floor and not frozen else 0.0, k)
	_root.rotation.z = lerpf(_root.rotation.z, sin(_phase) * 0.035 * moving if on_floor and not frozen else 0.0, k)
	_hurt = maxf(_hurt - delta * 4.0, 0.0)
	var squash = sin(_hurt * PI) * 0.22 + sin(_landing * PI) * 0.12
	_root.scale = Vector3(1.0 + squash, 1.0 - squash, 1.0 + squash)
