extends Node3D

const VW = preload("res://src/world/voxel_world.gd")
var _groups: Dictionary = {}
var _meshes: Dictionary = {}
var _materials: Dictionary = {}
var instance_count = 0
var draw_batches = 0


func build(world: VW, info: Dictionary = {}) -> void:
	name = "ArenaDetails"
	add_child(preload("res://src/world/forest_art.gd").build(world))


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
	_meshes["grass"] = _grass_mesh()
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
