extends SceneTree
## Parity test for the native accessory mesher (native/src/mesh_kit.cpp).
##
## The vertex maths moved from GDScript to C++, so the geometry is compared against a
## reference built here from BoxMesh faces with the same formula, and every accessory is
## checked for inside-out normals. Runs headless:
## godot --headless --path . -s res://tests/cosmetics_parity.gd

const Cosmetics = preload("res://src/characters/cosmetics.gd")
const PX := 0.06

var _failures := 0
var _checks := 0


func _initialize() -> void:
	var holder := Node3D.new()
	root.add_child(holder)
	_test_single_box_parity(holder)
	_test_rotated_box_parity(holder)
	_test_accessories()
	print("COSMETICS_CHECKS=%d COSMETICS_FAILURES=%d" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)


func _check(name: String, condition: bool, detail := "") -> void:
	_checks += 1
	if not condition:
		_failures += 1
		print("COSMETICS FAIL ", name, " ", detail)


# ------------------------------------------------------------------ reference ---

## The original GDScript vertex loop, kept here as the reference implementation.
func _reference(boxes: Array) -> PackedVector3Array:
	var builder := SurfaceTool.new()
	builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	for piece: Dictionary in boxes:
		var box := BoxMesh.new()
		box.size = piece["size"]
		var basis := Basis.from_euler(piece["rot"] * PI / 180.0)
		var faces := box.get_faces()
		for i in range(0, faces.size(), 3):
			var a: Vector3 = basis * faces[i]
			var b: Vector3 = basis * faces[i + 1]
			var c: Vector3 = basis * faces[i + 2]
			var normal := -(b - a).cross(c - a).normalized()
			for p in [a, b, c]:
				builder.set_color(piece["color"])
				builder.set_normal(normal)
				builder.add_vertex(p + piece["center"])
	var mesh := builder.commit()
	return mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]


func _vertex_set(vertices: PackedVector3Array) -> Dictionary:
	var sorted: Array = []
	for v in vertices:
		sorted.append("%.6f,%.6f,%.6f" % [v.x, v.y, v.z])
	sorted.sort()
	return {"count": sorted.size(), "keys": sorted}


func _compare(name: String, native_mesh: Mesh, expected: PackedVector3Array) -> void:
	var native_vertices: PackedVector3Array = native_mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var actual := _vertex_set(native_vertices)
	var reference := _vertex_set(expected)
	_check(name + " vertex count", actual["count"] == reference["count"], "%d != %d" % [actual["count"], reference["count"]])
	var mismatch := ""
	var keys: Array = actual["keys"]
	var expected_keys: Array = reference["keys"]
	var equal := keys.size() == expected_keys.size()
	if equal:
		for i in keys.size():
			if keys[i] != expected_keys[i]:
				equal = false
				mismatch = "%s != %s" % [keys[i], expected_keys[i]]
				break
	_check(name + " vertex positions", equal, mismatch)


# --------------------------------------------------------------------- cases ---

func _test_single_box_parity(holder: Node3D) -> void:
	var size := Vector3(8.3, 1.0, 4.3) * PX
	var center := Vector3(0, 23.6, 0) * PX
	var mesher = Cosmetics.Mesher.new()
	Cosmetics.accent(mesher, Color("#ff0000"))
	var made: Array = mesher.build(holder)
	var expected := _reference([{"size": size, "center": center, "color": Color("#ff0000"), "rot": Vector3.ZERO}])
	_check("accent produces one mesh", made.size() == 1, str(made.size()))
	if made.size() == 1:
		_compare("accent", made[0].mesh, expected)


func _test_rotated_box_parity(holder: Node3D) -> void:
	var size := Vector3(3.2, 7.0, 0.5) * PX
	var center := Vector3(2.2, -0.6, 0.4) * PX
	var rotation := Vector3(0, 45, -12)
	var mesher = Cosmetics.Mesher.new()
	mesher.box(Vector3(3.2, 7.0, 0.5), Vector3(2.2, -0.6, 0.4), Color("#33ff88"), false, rotation)
	var made: Array = mesher.build(holder)
	var expected := _reference([{"size": size, "center": center, "color": Color("#33ff88"), "rot": rotation}])
	_check("rotated box produces one mesh", made.size() == 1, str(made.size()))
	if made.size() == 1:
		_compare("rotated box", made[0].mesh, expected)


func _test_accessories() -> void:
	var kinds := {
		"hat": ["", "cap", "crown_cap", "beanie", "headphones", "propeller", "bunny", "cat", "wizard", "cone", "crown", "halo"],
		"pack": ["", "bag", "turtle", "jetpack", "wings", "bell"],
		"emblem": ["", "crown", "star", "bolt", "heart", "bell"],
	}
	for group: String in kinds:
		for kind: String in kinds[group]:
			var holder := Node3D.new()
			root.add_child(holder)
			var mesher = Cosmetics.Mesher.new()
			var mover: Node3D = null
			match group:
				"hat":
					mover = Cosmetics.hat(mesher, kind, Color("#4ee6ff"))
				"pack":
					mover = Cosmetics.pack(mesher, kind, Color("#ff8a3d"))
				_:
					Cosmetics.emblem(mesher, kind, Color("#ffc93c"))
			if mover != null and mover.get_parent() == null:
				holder.add_child(mover)
			var made: Array = mesher.build(holder)
			var label := "%s/%s" % [group, kind]
			if kind == "":
				_check(label + " empty kind builds nothing", made.is_empty())
				holder.free()
				continue
			_check(label + " builds a mesh", not made.is_empty() or mover != null, str(made.size()))
			var boxes: int = mesher._kit.box_count()
			var vertices_total := 0
			for mesh: MeshInstance3D in holder.find_children("*", "MeshInstance3D", true, false):
				var arrays: Array = mesh.mesh.surface_get_arrays(0)
				var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
				var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
				vertices_total += vertices.size()
				_check(label + " vertex multiple of three", vertices.size() % 3 == 0, str(vertices.size()))
				_check(label + " normals are unit length", _unit_normals(normals))
				_check(label + " boxes face outward", _outward(vertices, normals))
			if boxes > 0 and mover == null:
				# Movers (propeller blades, wings) build their own nested meshes from extra boxes.
				_check(label + " one vertex per box corner", vertices_total == boxes * 36, "%d for %d boxes" % [vertices_total, boxes])
			holder.free()


## Each 36 vertices are one box: their average is the box centre, so every face normal
## must point away from it (this is what a flipped winding would break).
func _outward(vertices: PackedVector3Array, normals: PackedVector3Array) -> bool:
	var index := 0
	while index + 35 < vertices.size():
		var centre := Vector3.ZERO
		for i in range(index, index + 36):
			centre += vertices[i]
		centre = centre / 36.0
		for i in range(index, index + 36, 3):
			var centroid := (vertices[i] + vertices[i + 1] + vertices[i + 2]) / 3.0
			if normals[i].dot(centroid - centre) <= 0.0001:
				return false
		index += 36
	return true


func _unit_normals(normals: PackedVector3Array) -> bool:
	for n in normals:
		if absf(n.length() - 1.0) > 0.001:
			return false
	return true
