extends Node3D
## Checkpoints (+3 points) and Bell coins (currency). Coins spawn as short trails,
## spin in one MultiMesh, and are pulled in by the MAGNET power.

const Actor = preload("res://src/game/actor.gd")
const Balance = preload("res://src/game/match_balance.gd")
const Powers = preload("res://src/data/powers.gd")
const UiKit = preload("res://src/ui/ui_kit.gd")

const GEM_SHADER := """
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
const BEAM_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
uniform vec4 tint : source_color = vec4(0.36, 0.9, 1.0, 1.0);
void fragment() {
	float fade = pow(1.0 - UV.y, 2.0) * (0.55 + 0.45 * sin(TIME * 3.0 + UV.y * 8.0));
	float side = 1.0 - abs(UV.x * 2.0 - 1.0);
	ALBEDO = tint.rgb * fade * side * 0.55;
}
"""
const COIN_REACH := 0.95

var g: Node3D
var checkpoints: Array[Dictionary] = []
var coins: Array[Dictionary] = []
var coin_count := 36
var _coin_mesh: MultiMeshInstance3D
var _group_timer := 0.0
var _clock := 0.0


func build(game: Node3D) -> void:
	g = game
	name = "Pickups"
	var gem_shader := Shader.new()
	gem_shader.code = GEM_SHADER
	var beam_shader := Shader.new()
	beam_shader.code = BEAM_SHADER
	for i in 10:
		var node := Node3D.new()
		node.name = "Checkpoint%d" % i
		add_child(node)
		var gem := MeshInstance3D.new()
		var cube := BoxMesh.new()
		cube.size = Vector3(0.62, 0.62, 0.62)
		gem.mesh = cube
		var gem_mat := ShaderMaterial.new()
		gem_mat.shader = gem_shader
		gem.material_override = gem_mat
		gem.rotation = Vector3(PI / 5.0, 0, PI / 4.0)
		gem.position.y = 1.0
		gem.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(gem)
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.95
		torus.outer_radius = 1.12
		ring.mesh = torus
		ring.material_override = _glow_mat(Color("#4ee6ff"), 2.2)
		ring.position.y = 0.06
		ring.scale = Vector3(1, 0.25, 1)
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(ring)
		var beam := MeshInstance3D.new()
		var tube := CylinderMesh.new()
		tube.top_radius = 0.42
		tube.bottom_radius = 0.42
		tube.height = 9.0
		tube.cap_top = false
		tube.cap_bottom = false
		tube.radial_segments = 12
		beam.mesh = tube
		var beam_mat := ShaderMaterial.new()
		beam_mat.shader = beam_shader
		beam.material_override = beam_mat
		beam.position.y = 4.5
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(beam)
		var label := Label3D.new()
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
		var light := OmniLight3D.new()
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
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	return m


func _build_coins() -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.26
	mesh.bottom_radius = 0.26
	mesh.height = 0.07
	mesh.radial_segments = 16
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("#ffc93c")
	m.metallic = 0.85
	m.roughness = 0.28
	m.emission_enabled = true
	m.emission = Color("#ffb21e")
	m.emission_energy_multiplier = 0.7
	m.rim_enabled = true
	m.rim = 0.6
	mesh.material = m
	var mm := MultiMesh.new()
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


func reset(count: int) -> void:
	coin_count = clampi(count, 0, coins.size())
	for pickup in checkpoints:
		pickup["active"] = false
		pickup["delay"] = 0.0
		pickup["node"].visible = false
	for coin in coins:
		coin["active"] = false
		coin["delay"] = g.rng.randf_range(0.0, 3.0)
	_group_timer = 0.5
	_update_checkpoints(0.0)


func hide_all() -> void:
	for pickup in checkpoints:
		pickup["active"] = false
		pickup["node"].visible = false
	for coin in coins:
		coin["active"] = false
	_refresh_coin_mesh()


func coins_near(pos: Vector3, radius: float) -> int:
	var count := 0
	for coin in coins:
		if coin["active"] and (coin["position"] as Vector3).distance_squared_to(pos) < radius * radius:
			count += 1
	return count


func active_coins() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for coin in coins:
		if coin["active"]:
			out.append(coin["position"])
	return out


func nearest_checkpoint(pos: Vector3) -> Vector3:
	var best := Vector3.INF
	var distance := INF
	for pickup in checkpoints:
		if pickup["active"]:
			var d := pos.distance_to(pickup["position"])
			if d < distance:
				distance = d
				best = pickup["position"]
	return best


func update(delta: float) -> void:
	_clock += delta
	if g.network.mode == "client":
		_animate_checkpoints()
		return
	_update_checkpoints(delta)
	_update_coins(delta)


func _animate_checkpoints() -> void:
	var text := "+%d BELLS" % Balance.OPENING_BELLS if g.opening_goal_available(g.player) else "+3 POINTS"
	for i in checkpoints.size():
		var pickup := checkpoints[i]
		pickup["label"].text = text
		if pickup["active"]:
			pickup["gem"].rotation.y = _clock * 1.5 + i
			pickup["gem"].position.y = 1.0 + sin(_clock * 3.5 + i) * 0.12


# ---------------------------------------------------------- checkpoints ---

func _checkpoint_position() -> Vector3:
	var candidates: Array[Vector3] = []
	var spots: Array[Vector3] = g.checkpoint_spots
	for attempt in 400:
		var spot := spots[g.rng.randi_range(0, spots.size() - 1)]
		if Vector2(spot.x, spot.z).distance_to(Balance.CENTER) > g.ring_radius - 2.0:
			continue
		if g.rules.has("FLOOR IS LAVA") and spot.y < 0.9:
			continue
		if not g.spawn_clear(spot):
			continue
		var clear := true
		for other in checkpoints:
			if other["active"] and (other["position"] as Vector3).distance_squared_to(spot) < 64.0:
				clear = false
				break
		if not clear:
			continue
		candidates.append(spot)
		for a: Actor in g.actors:
			if g.match_state.is_alive(a.id) and a.body.global_position.distance_squared_to(spot) < 9.0:
				clear = false
				break
		if clear:
			return spot
	return candidates[0] if not candidates.is_empty() else Vector3.INF


func _update_checkpoints(delta: float) -> void:
	_animate_checkpoints()
	var count := 0 if g.match_state.sudden_death else Balance.checkpoint_count(g.match_state.alive_count())
	for i in checkpoints.size():
		var pickup := checkpoints[i]
		if i >= count:
			pickup["active"] = false
			pickup["node"].visible = false
			continue
		pickup["delay"] = maxf(0.0, pickup["delay"] - delta)
		if pickup["active"]:
			pickup["life"] -= delta
			var p: Vector3 = pickup["position"]
			var outside: bool = Vector2(p.x, p.z).distance_to(Balance.CENTER) > g.ring_radius - 1.0
			if pickup["life"] <= 0.0 or outside or (g.rules.has("FLOOR IS LAVA") and p.y < 0.9):
				pickup["active"] = false
				pickup["node"].visible = false
				pickup["delay"] = 1.0
		if not pickup["active"] and pickup["delay"] <= 0.0:
			var spot := _checkpoint_position()
			if spot.is_finite():
				pickup["position"] = spot
				pickup["node"].position = spot + Vector3(0, 0.06, 0)
				pickup["node"].reset_physics_interpolation()
				pickup["node"].visible = true
				pickup["active"] = true
				pickup["life"] = Balance.CHECKPOINT_LIFETIME
			else:
				pickup["delay"] = 1.0
		if not pickup["active"]:
			continue
		pickup["gem"].rotation.y = _clock * 1.5 + i
		pickup["gem"].position.y = 1.0 + sin(_clock * 3.5 + i) * 0.12
		if g.red_active() or g.hazard_recovery > 0.0:
			continue
		var collector: Actor = null
		var distance := INF
		for a: Actor in g.nearby(pickup["position"], 2.0):
			if not g.match_state.is_alive(a.id) or a.protection > 0.0 or a.checkpoint_cd > 0.0 or (g.match_state.is_full(a.id) and not g.opening_goal_available(a)):
				continue
			var offset: Vector3 = a.body.global_position - pickup["position"]
			var flat := Vector2(offset.x, offset.z).length()
			if flat > Balance.CHECKPOINT_REACH or absf(offset.y) > 1.0:
				continue
			if flat < distance and g.clear_line(a.body.global_position + Vector3(0, 1, 0), pickup["position"] + Vector3(0, 1, 0)):
				distance = flat
				collector = a
		if collector != null and g.match_state.collect_checkpoint(collector.id, g.opening_goal_available(collector)):
			collector.checkpoint_cd = Balance.PICKUP_LOCK
			collector.lives = g.match_state.scores[collector.id]
			collector.checkpoints += 1
			pickup["active"] = false
			pickup["node"].visible = false
			pickup["delay"] = Balance.checkpoint_delay(g.balance_time()) + g.rng.randf_range(0.0, 4.0)
			if g.match_state.elapsed < Balance.OPENING_SECONDS and not g.practice_mode:
				pickup["delay"] = 3.0
			g.on_checkpoint(collector, pickup["position"])


# ---------------------------------------------------------------- coins ---

func _valid_coin_spot(p: Vector3) -> bool:
	return g.navigation.cells.has(Vector3i(floori(p.x), roundi(p.y), floori(p.z))) and Vector2(p.x, p.z).distance_to(Balance.CENTER) < g.ring_radius - 1.5


func _spawn_group() -> void:
	var free: Array[int] = []
	for i in coin_count:
		if not coins[i]["active"] and coins[i]["delay"] <= 0.0:
			free.append(i)
	if free.is_empty():
		return
	var spots: Array[Vector3] = g.checkpoint_spots
	for attempt in 30:
		var start := spots[g.rng.randi_range(0, spots.size() - 1)]
		if not _valid_coin_spot(start):
			continue
		var angle: float = g.rng.randi_range(0, 7) * PI / 4.0
		var step := Vector3(cos(angle), 0, sin(angle)) * 1.3
		var length := mini(free.size(), g.rng.randi_range(3, 5))
		var placed := 0
		for k in length:
			var p := start + step * k
			if k > 0 and not _valid_coin_spot(p):
				break
			var coin: Dictionary = coins[free[k]]
			coin["position"] = p + Vector3(0, 0.75, 0)
			coin["value"] = 5 if (k == length - 1 and g.rng.randf() < 0.18) else 1
			coin["active"] = true
			placed += 1
		if placed > 0:
			return


func _update_coins(delta: float) -> void:
	_group_timer -= delta
	for i in coin_count:
		coins[i]["delay"] = maxf(0.0, coins[i]["delay"] - delta)
	if _group_timer <= 0.0:
		_group_timer = g.rng.randf_range(0.8, 1.6)
		_spawn_group()
	var magnets: Array[Actor] = []
	for a: Actor in g.actors:
		if a.magnet_t > 0.0 and g.match_state.is_alive(a.id):
			magnets.append(a)
	for i in coin_count:
		var coin := coins[i]
		if not coin["active"]:
			continue
		var p: Vector3 = coin["position"]
		for a in magnets:
			var target := a.body.global_position + Vector3(0, 0.9, 0)
			if target.distance_to(p) < Powers.MAGNET_RADIUS:
				p = p.move_toward(target, delta * 14.0)
		coin["position"] = p
		for a: Actor in g.nearby(p, 1.5):
			if not g.match_state.is_alive(a.id):
				continue
			var offset := a.body.global_position + Vector3(0, 0.75 * a.scale_factor(), 0) - p
			if Vector2(offset.x, offset.z).length() < COIN_REACH * a.scale_factor() and absf(offset.y) < 1.3 * a.scale_factor():
				coin["active"] = false
				coin["delay"] = g.rng.randf_range(4.0, 9.0)
				g.on_coin(a, int(coin["value"]), p)
				break
	_refresh_coin_mesh()


func _refresh_coin_mesh() -> void:
	var mm := _coin_mesh.multimesh
	var spin := Basis(Vector3.RIGHT, PI / 2.0)
	for i in mm.instance_count:
		var coin := coins[i]
		if not coin["active"]:
			mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3.ZERO))
			continue
		var s := 1.5 if coin["value"] > 1 else 1.0
		var basis := Basis(Vector3.UP, _clock * 3.0 + i * 0.7) * spin
		var bob := sin(_clock * 4.0 + i) * 0.08
		mm.set_instance_transform(i, Transform3D(basis.scaled(Vector3.ONE * s), coin["position"] + Vector3(0, bob, 0)))
