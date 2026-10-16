extends Node3D

const VW = preload("res://src/world/voxel_world.gd")
var _groups: Dictionary = {}
var _meshes: Dictionary = {}
var _materials: Dictionary = {}
var instance_count = 0
var draw_batches = 0


func build(world: VW, info: Dictionary = {}) -> void: ## info = map_info (bunting, nets).
	name = "ArenaDetails"
	var rng = RandomNumberGenerator.new()
	rng.seed = 4815
	_build_resources()
	# Replace cube canopies with folded leaves. Collision/navigation retain the tree.
	var leaves = 0
	var leaves_per_block = clampi(60000 / maxi(1, world.cells.count(VW.LEAVES)), 4, 18)
	for i in world.cells.size():
		if world.cells[i] != VW.LEAVES:
			continue
		var x = i % VW.SIZE.x + VW.ORIGIN.x
		var z = (i / VW.SIZE.x) % VW.SIZE.z + VW.ORIGIN.z
		var y = i / (VW.SIZE.x * VW.SIZE.z) + VW.ORIGIN.y
		for j in leaves_per_block:
			var pos = Vector3(x, y, z) + Vector3(rng.randf(), rng.randf(), rng.randf())
			var scale = Vector3.ONE * rng.randf_range(0.9, 1.5)
			var tint = Color("#3e722a").lerp(Color("#729639"), rng.randf() * 0.6).darkened(rng.randf() * 0.3)
			_instance("leaf", pos, scale, Vector3(rng.randf_range(-0.8, 0.8), rng.randf() * TAU, rng.randf_range(-1, 1)), tint)
			leaves += 1
	for tree in world.trees:
		var start: Vector3 = tree["position"]
		var height: float = tree["height"]
		_instance("trunk", start + Vector3(0, height * 0.5, 0), Vector3(0.92, height, 0.92), Vector3.ZERO, Color.WHITE)
		for side in [-1, 1]:
			var a = start + Vector3(0, height - 1.8, 0)
			var b = start + Vector3(side * 1.2, height - 0.4, 0.4)
			var offset = b - a
			var basis = Basis(Quaternion(Vector3.UP, offset.normalized()))
			_instance("trunk", (a + b) * 0.5, Vector3(0.24, offset.length(), 0.24), basis.get_euler(), Color.WHITE)
	for x in range(VW.ORIGIN.x + 2, VW.ORIGIN.x + VW.SIZE.x - 2):
		for z in range(VW.ORIGIN.z + 2, VW.ORIGIN.z + VW.SIZE.z - 2):
			var y = world.top_surface(x, z)
			var block = world.get_block(x, y - 1, z)
			if y > 7 or block not in [VW.GRASS, VW.PATH, VW.GRAVEL]:
				continue
			var pos = Vector3(x + rng.randf(), y + 0.02, z + rng.randf())
			var path_edge = false
			for direction in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				if world.get_block(x + direction.x, y - 1, z + direction.y) == VW.PATH:
					path_edge = true
					break
			if block == VW.GRASS and rng.randf() < (0.8 if path_edge else 0.34):
				var scale = rng.randf_range(0.55, 1.1)
				_instance("grass", pos, Vector3.ONE * scale, Vector3(0, rng.randf() * TAU, 0), Color("#849549").darkened(rng.randf() * 0.25))
				if rng.randf() < (0.4 if path_edge else 0.15):
					var kind: String = ["white_flower", "gold_flower", "red_flower"][rng.randi_range(0, 2)]
					_instance(kind, pos + Vector3(0.2, 0, 0.1), Vector3.ONE * rng.randf_range(0.65, 1.2), Vector3(0, rng.randf() * TAU, 0), Color.WHITE)
			if block in [VW.PATH, VW.GRAVEL] and rng.randf() < 0.2:
				_instance("pebble", pos, Vector3(rng.randf_range(0.1, 0.24), rng.randf_range(0.04, 0.09), rng.randf_range(0.1, 0.2)), Vector3(0, rng.randf() * TAU, 0), Color("#aaa08a").darkened(rng.randf() * 0.25))
	for span: Array in info.get("bunting", []):
		_bunting(span[0], span[1])
	for center: Vector3 in info.get("nets", []):
		_net(center)
	_flush()


func _build_resources() -> void:
	var shader = Shader.new()
	shader.code = """shader_type spatial;
render_mode cull_disabled;
varying vec3 world_position;
void vertex() {
    world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
    float wave = sin(TIME * 1.3 + world_position.x * 0.45 + world_position.z * 0.32);
    VERTEX.x += wave * 0.045 * clamp(VERTEX.y + 0.2, 0.0, 1.0);
}
void fragment() {
    ALBEDO = COLOR.rgb;
    ROUGHNESS = 0.94;
    BACKLIGHT = COLOR.rgb * 0.1;
}
"""
	var foliage = ShaderMaterial.new()
	foliage.shader = shader
	_meshes["leaf"] = _leaf_mesh()
	_meshes["grass"] = _grass_mesh()
	_materials["leaf"] = foliage
	_materials["grass"] = foliage
	for kind in ["white_flower", "gold_flower", "red_flower"]:
		var color = Color("#fff3da") if kind == "white_flower" else (Color("#e9bd37") if kind == "gold_flower" else Color("#db5a4b"))
		_meshes[kind] = _flower_mesh(color)
		_materials[kind] = foliage
	var pebble = SphereMesh.new()
	pebble.radius = 0.5
	pebble.height = 1.0
	pebble.radial_segments = 6
	pebble.rings = 3
	_meshes["pebble"] = pebble
	var stone = StandardMaterial3D.new()
	stone.vertex_color_use_as_albedo = true
	stone.roughness = 0.95
	_materials["pebble"] = stone
	var trunk = CylinderMesh.new()
	trunk.top_radius = 0.36
	trunk.bottom_radius = 0.5
	trunk.height = 1.0
	trunk.radial_segments = 10
	_meshes["trunk"] = trunk
	var bark = StandardMaterial3D.new()
	bark.albedo_texture = preload("res://src/world/material_library.gd").tile(7)
	bark.normal_enabled = true
	bark.normal_texture = preload("res://src/world/material_library.gd").tile(7, "normal")
	bark.normal_scale = 0.5
	bark.uv1_triplanar = true
	bark.vertex_color_use_as_albedo = true
	bark.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	bark.roughness = 0.86
	_materials["trunk"] = bark
	var rope = CylinderMesh.new()
	rope.top_radius = 0.5
	rope.bottom_radius = 0.5
	rope.height = 1.0
	rope.radial_segments = 6
	_meshes["rope"] = rope
	var metal = StandardMaterial3D.new()
	metal.vertex_color_use_as_albedo = true
	metal.roughness = 0.48
	metal.metallic = 0.15
	_materials["rope"] = metal
	var flag = SurfaceTool.new()
	flag.begin(Mesh.PRIMITIVE_TRIANGLES)
	_triangle(flag, Vector3(-0.34, 0, 0), Vector3(0.34, 0, 0), Vector3(0, -0.55, 0), Color.WHITE)
	flag.generate_normals()
	_meshes["flag"] = flag.commit()
	_materials["flag"] = foliage


func _leaf_mesh() -> ArrayMesh:
	var builder = SurfaceTool.new()
	builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tip = Vector3(0, 0.3, 0)
	var base = Vector3.ZERO
	var fold = Vector3(0, 0.15, 0.04)
	var left = Vector3(-0.1, 0.15, 0)
	var right = Vector3(0.1, 0.15, 0)
	for points in [[base, left, fold], [fold, left, tip], [base, fold, right], [fold, tip, right]]:
		_triangle(builder, points[0], points[1], points[2], Color.WHITE)
	builder.generate_normals()
	return builder.commit()


func _grass_mesh() -> ArrayMesh:
	var builder = SurfaceTool.new()
	builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 6:
		var angle = i * 2.4
		var start = Vector3(cos(angle), 0, sin(angle)) * 0.13
		var side = Vector3(cos(angle + PI / 2), 0, sin(angle + PI / 2)) * 0.027
		var bend = Vector3(cos(angle), 0, sin(angle)) * 0.14
		var mid = start + Vector3(0, 0.23 + i * 0.025, 0) + bend * 0.35
		var tip = start + Vector3(0, 0.42 + i * 0.02, 0) + bend
		_triangle(builder, start - side, mid - side * 0.6, mid + side * 0.6, Color("#b3c379"))
		_triangle(builder, start - side, mid + side * 0.6, start + side, Color("#6c8b3d"))
		_triangle(builder, mid - side * 0.6, tip, mid + side * 0.6, Color("#c6ce8b"))
	builder.generate_normals()
	return builder.commit()


func _flower_mesh(color: Color) -> ArrayMesh:
	var builder = SurfaceTool.new()
	builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	_triangle(builder, Vector3(-0.012, 0, 0), Vector3(0, 0.3, 0), Vector3(0.012, 0, 0), Color("#547d34"))
	for i in 6:
		var angle = i * TAU / 6
		var point = Vector3(cos(angle) * 0.15, 0.55, sin(angle) * 0.15)
		var side = Vector3(cos(angle + PI / 2) * 0.055, 0, sin(angle + PI / 2) * 0.055)
		_triangle(builder, Vector3(0, 0.57, 0), point - side, point + side, color)
		_triangle(builder, Vector3(0, 0.57, 0), point + side, point + Vector3(0, -0.03, 0), color.darkened(0.08))
	_triangle(builder, Vector3(-0.035, 0.58, -0.025), Vector3(0.035, 0.58, -0.025), Vector3(0, 0.58, 0.04), Color("#e0aa32"))
	builder.generate_normals()
	return builder.commit()


func _triangle(builder: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	for point in [a, b, c]:
		builder.set_color(color)
		builder.add_vertex(point)


func _instance(kind: String, position: Vector3, scale: Vector3, rotation: Vector3, color: Color) -> void:
	if not _groups.has(kind):
		_groups[kind] = {"kind": kind, "items": []}
	_groups[kind]["items"].append([Transform3D(Basis.from_euler(rotation).scaled(scale), position), color])
	instance_count += 1


func _beam(a: Vector3, b: Vector3, thickness: float, color: Color) -> void:
	var direction = b - a
	var basis = Basis(Quaternion(Vector3.UP, direction.normalized()))
	_instance("rope", (a + b) * 0.5, Vector3(thickness, direction.length(), thickness), basis.get_euler(), color)


func _bunting(a: Vector3, b: Vector3) -> void:
	for i in 16:
		var p = a.lerp(b, (i + 0.5) / 16.0)
		p.y -= sin((i + 0.5) / 16.0 * PI) * 0.45
		_instance("flag", p, Vector3.ONE, Vector3.ZERO, [Color("#efab44"), Color("#ac76bc"), Color("#9abc5e"), Color("#64b8cc")][i % 4])
	_beam(a, a.lerp(b, 0.5) - Vector3(0, 0.45, 0), 0.018, Color("#5e4f3d"))
	_beam(a.lerp(b, 0.5) - Vector3(0, 0.45, 0), b, 0.018, Color("#5e4f3d"))


func _net(center: Vector3) -> void:
	for i in 12:
		var a = i * TAU / 12
		var b = (i + 1) * TAU / 12
		var p = center + Vector3(cos(a) * 0.33, -0.04, sin(a) * 0.33)
		var q = center + Vector3(cos(b) * 0.19, -0.58, sin(b) * 0.19)
		_beam(p, q, 0.017, Color("#245eaa"))
		for level in range(1, 4):
			var radius = lerpf(0.33, 0.19, level / 3.0)
			_beam(center + Vector3(cos(a) * radius, -level * 0.18, sin(a) * radius), center + Vector3(cos(b) * radius, -level * 0.18, sin(b) * radius), 0.012, Color("#245eaa"))


## One MultiMesh per kind is enough for the small scatter sets; dense kinds (leaves,
## grass) are split into 32 m buckets so frustum culling still works per region. An arena
## costs ~70 draw calls here instead of one node per kind per 16 m cell (491 measured).
const GROUP_CELL := 32.0
const GROUP_SINGLE_MAX := 1024


func _flush() -> void:
	for kind in _groups:
		var items: Array = _groups[kind]["items"]
		if items.size() <= GROUP_SINGLE_MAX:
			_emit(kind, items)
			continue
		var buckets := {}
		for entry in items:
			var position: Vector3 = entry[0].origin
			var key = Vector2i(floori(position.x / GROUP_CELL), floori(position.z / GROUP_CELL))
			if not buckets.has(key):
				buckets[key] = []
			buckets[key].append(entry)
		for key in buckets:
			_emit(kind, buckets[key])


func _emit(kind: String, items: Array) -> void:
	var multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = _meshes[kind]
	multimesh.instance_count = items.size()
	for i in multimesh.instance_count:
		multimesh.set_instance_transform(i, items[i][0])
		multimesh.set_instance_color(i, items[i][1])
	var node = MultiMeshInstance3D.new()
	node.multimesh = multimesh
	node.material_override = _materials[kind]
	node.set_meta("foliage_kind", kind)
	node.visibility_range_end = 110 if kind in ["leaf", "trunk"] else 70
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if kind in ["leaf", "trunk"] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	draw_batches += 1
	_groups.clear()
