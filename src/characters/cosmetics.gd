extends RefCounted
## Builds blocky cosmetic meshes in avatar pixel units (1px = 0.06m). Each accessory is
## merged into one vertex-coloured mesh (plus one emissive mesh when it glows).

const PX := 0.06


class Mesher:
	## Vertex work runs in C++ (native/src/mesh_kit.cpp); these definitions stay declarative.
	## Accessory materials are identical for every classmate, so they are built once and
	## shared instead of allocating a fresh StandardMaterial3D per avatar (50x saving).
	static var _shared: Dictionary = {}
	static var _unit_faces := PackedVector3Array()
	var _kit := LastBellMeshKit.new()

	## BoxMesh face layout, fetched once. A sized box is only the unit box scaled per axis.
	static func unit_faces() -> PackedVector3Array:
		if _unit_faces.is_empty():
			var box = BoxMesh.new()
			box.size = Vector3.ONE
			_unit_faces = box.get_faces()
		return _unit_faces

	func box(size_px: Vector3, center_px: Vector3, color: Color, emissive := false, rotation_deg := Vector3.ZERO) -> void:
		_kit.box(size_px * PX, center_px * PX, color, emissive, rotation_deg)

	static func shared_material(emissive: bool, glow_energy: float) -> StandardMaterial3D:
		var key = "%s_%.2f" % [emissive, glow_energy]
		if _shared.has(key):
			return _shared[key]
		var material = StandardMaterial3D.new()
		material.vertex_color_use_as_albedo = true
		material.roughness = 0.7
		if emissive:
			material.emission_enabled = true
			material.emission = Color.WHITE
			material.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
			material.emission_energy_multiplier = glow_energy
			material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_shared[key] = material
		return material

	func build(parent: Node3D, glow_energy := 2.0) -> Array[MeshInstance3D]:
		var made: Array[MeshInstance3D] = []
		for emissive in [false, true]:
			var mesh: MeshInstance3D = _kit.commit(parent, emissive, unit_faces())
			if mesh == null:
				continue
			mesh.material_override = shared_material(emissive, glow_energy)
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if emissive else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			made.append(mesh)
		return made


const PATTERNS := {
	"crown": ["1.1.1", "11111", "11111"],
	"star": ["..1..", "11111", ".111.", "1...1"],
	"bolt": ["..11", ".11.", "1111", ".11.", "11.."],
	"heart": ["11.11", "11111", ".111.", "..1.."],
	"bell": [".1.", "111", "111", "11111"],
}


## Pixel emblem on the chest (face -Z). Origin is the avatar root.
static func emblem(m: Mesher, kind: String, color: Color) -> void:
	var rows: Array = PATTERNS.get(kind, [])
	for r in rows.size():
		var line: String = rows[r]
		for c in line.length():
			if line[c] == "1":
				m.box(Vector3(0.9, 0.9, 0.4), Vector3((c - (line.length() - 1) * 0.5) * 0.9, 20.6 - r * 0.9, -2.15), color)


## Collar and sleeve cuffs in the accent colour.
static func accent(m: Mesher, color: Color) -> void:
	m.box(Vector3(8.3, 1.0, 4.3), Vector3(0, 23.6, 0), color)


## Hats are built relative to the head pivot; the head top sits at y = 8.4px.
static func hat(m: Mesher, kind: String, color: Color) -> Node3D:
	var spinner: Node3D = null
	var dark = color.darkened(0.25)
	match kind:
		"cap", "crown_cap":
			m.box(Vector3(8.8, 2.6, 8.8), Vector3(0, 8.6, 0.1), color)
			m.box(Vector3(8.8, 0.7, 4.0), Vector3(0, 7.7, -5.6), dark)
			m.box(Vector3(1.2, 0.8, 1.2), Vector3(0, 10.2, 0), dark)
			if kind == "crown_cap":
				m.box(Vector3(5.6, 2.2, 0.4), Vector3(0, 8.6, -4.5), Color.WHITE)
				for x in [-1.8, 0.0, 1.8]:
					m.box(Vector3(0.9, 1.4, 0.3), Vector3(x, 9.2, -4.75), Color("#e04848"))
				m.box(Vector3(4.2, 0.6, 0.3), Vector3(0, 8.1, -4.75), Color("#e04848"))
		"beanie":
			m.box(Vector3(9.0, 3.4, 9.0), Vector3(0, 8.3, 0), color)
			m.box(Vector3(9.2, 1.2, 9.2), Vector3(0, 6.8, 0), dark)
			m.box(Vector3(2.0, 2.0, 2.0), Vector3(0, 10.8, 0), Color.WHITE)
		"headphones":
			m.box(Vector3(9.6, 0.9, 1.4), Vector3(0, 9.0, 0), Color("#2b2b30"))
			for side in [-1.0, 1.0]:
				m.box(Vector3(0.9, 4.0, 1.4), Vector3(side * 4.8, 6.8, 0), Color("#2b2b30"))
				m.box(Vector3(1.6, 3.2, 3.2), Vector3(side * 5.0, 4.2, 0), color)
				m.box(Vector3(0.4, 2.0, 2.0), Vector3(side * 5.9, 4.2, 0), color.lightened(0.4))
		"propeller":
			m.box(Vector3(8.8, 2.2, 8.8), Vector3(0, 8.4, 0), Color("#ffc93c"))
			m.box(Vector3(8.8, 2.2, 8.8), Vector3(0, 8.4, 0.02), Color("#3d8bff"), false, Vector3(0, 45, 0))
			m.box(Vector3(0.6, 2.0, 0.6), Vector3(0, 10.4, 0), Color("#d9d9e6"))
			spinner = Node3D.new()
			spinner.name = "Spinner"
			spinner.position = Vector3(0, 11.4, 0) * PX
			var blades = Mesher.new()
			blades.box(Vector3(9.0, 0.3, 1.6), Vector3.ZERO, color)
			blades.box(Vector3(1.6, 0.3, 9.0), Vector3.ZERO, color.darkened(0.15))
			blades.build(spinner)
		"bunny":
			for side in [-1.0, 1.0]:
				m.box(Vector3(2.2, 7.5, 1.4), Vector3(side * 2.2, 12.0, 0.6), color, false, Vector3(0, 0, -side * 8.0))
				m.box(Vector3(1.0, 5.5, 0.4), Vector3(side * 2.3, 11.8, -0.15), Color("#ffb3c9"), false, Vector3(0, 0, -side * 8.0))
		"cat":
			for side in [-1.0, 1.0]:
				m.box(Vector3(2.6, 1.6, 1.4), Vector3(side * 2.8, 9.2, 0), color)
				m.box(Vector3(1.6, 1.4, 1.4), Vector3(side * 3.0, 10.6, 0), color)
				m.box(Vector3(0.8, 1.0, 1.4), Vector3(side * 3.2, 11.8, 0), color)
				m.box(Vector3(1.0, 1.4, 0.3), Vector3(side * 2.9, 9.6, -0.8), Color("#ff9ab8"))
		"wizard":
			var widths = [11.0, 7.5, 6.0, 4.6, 3.2, 2.0]
			for i in widths.size():
				var w: float = widths[i]
				m.box(Vector3(w, 1.6 if i == 0 else 2.0, w), Vector3(i * 0.35, 8.6 + i * 1.9, i * 0.3), color if i != 1 else Color("#ffc93c"))
			m.box(Vector3(1.0, 1.0, 1.0), Vector3(-1.2, 11.2, -3.0), Color("#ffe066"), true)
		"cone":
			var widths = [9.6, 6.4, 5.2, 4.0, 2.8, 1.8]
			for i in widths.size():
				var w: float = widths[i]
				m.box(Vector3(w, 1.0 if i == 0 else 2.0, w), Vector3(0, 8.6 + i * 1.8, 0), Color.WHITE if i == 2 or i == 4 else color)
		"crown":
			for z in [-3.6, 3.6]:
				m.box(Vector3(8.0, 2.2, 0.8), Vector3(0, 9.4, z), color)
			for x in [-3.6, 3.6]:
				m.box(Vector3(0.8, 2.2, 8.0), Vector3(x, 9.4, 0), color)
			for x in [-3.6, 0.0, 3.6]:
				for z in [-3.6, 3.6]:
					m.box(Vector3(1.0, 1.8, 1.0), Vector3(x, 11.2, z), color.lightened(0.15))
			m.box(Vector3(1.2, 1.2, 0.4), Vector3(0, 9.4, -4.1), Color("#ff2d55"), true)
			m.box(Vector3(1.0, 1.0, 0.4), Vector3(-2.2, 9.4, -4.1), Color("#4ee6ff"), true)
			m.box(Vector3(1.0, 1.0, 0.4), Vector3(2.2, 9.4, -4.1), Color("#3ddc84"), true)
		"halo":
			for i in 16:
				var a = TAU * i / 16.0
				m.box(Vector3(1.4, 0.6, 1.4), Vector3(cos(a) * 4.6, 12.0, sin(a) * 4.6), color, true, Vector3(0, -rad_to_deg(a), 0))
	return spinner


## Backpacks are built relative to the avatar root; the torso back face sits at z = +2px.
static func pack(m: Mesher, kind: String, color: Color) -> Node3D:
	var mover: Node3D = null
	match kind:
		"bag":
			m.box(Vector3(7.0, 8.4, 3.0), Vector3(0, 18.4, 3.5), color)
			m.box(Vector3(5.6, 3.4, 1.2), Vector3(0, 16.2, 5.4), color.lightened(0.12))
			m.box(Vector3(7.2, 1.0, 3.2), Vector3(0, 22.4, 3.5), color.darkened(0.2))
			for x in [-2.6, 2.6]:
				m.box(Vector3(1.0, 11.0, 0.5), Vector3(x, 18.0, -2.25), color.darkened(0.25))
			for x in [-1.2, 0.0, 1.2]:
				m.box(Vector3(0.8, 1.0, 0.3), Vector3(x, 20.6, 5.1), Color("#ffc93c"))
			m.box(Vector3(3.2, 0.8, 0.3), Vector3(0, 19.7, 5.1), Color("#ffc93c"))
		"turtle":
			m.box(Vector3(9.0, 11.0, 2.6), Vector3(0, 18.0, 3.4), color)
			for p in [Vector2(-2.2, 20.5), Vector2(2.2, 20.5), Vector2(0, 17.5), Vector2(-2.2, 14.5), Vector2(2.2, 14.5)]:
				m.box(Vector3(2.6, 2.6, 0.6), Vector3(p.x, p.y, 4.9), color.darkened(0.3))
		"jetpack":
			for x in [-2.0, 2.0]:
				m.box(Vector3(3.2, 9.0, 3.2), Vector3(x, 18.0, 3.8), color)
				m.box(Vector3(3.4, 1.0, 3.4), Vector3(x, 22.8, 3.8), Color("#ff4d5e"))
				m.box(Vector3(2.0, 1.4, 2.0), Vector3(x, 12.8, 3.8), Color("#5a5a66"))
				m.box(Vector3(1.4, 2.4, 1.4), Vector3(x, 11.0, 3.8), Color("#ffb23d"), true)
		"wings":
			mover = Node3D.new()
			mover.name = "Wings"
			mover.position = Vector3(0, 20.0, 2.6) * PX
			for side in [-1.0, 1.0]:
				var wing = Node3D.new()
				wing.name = "L" if side < 0 else "R"
				mover.add_child(wing)
				var w = Mesher.new()
				for i in 4:
					w.box(Vector3(3.2, 7.0 - i * 1.4, 0.5), Vector3(side * (2.2 + i * 2.6), -i * 0.6, 0.4 + i * 0.3), color.darkened(i * 0.04))
				w.build(wing)
		"bell":
			var widths = [2.0, 4.0, 5.6, 6.6, 7.4]
			for i in widths.size():
				var w: float = widths[i]
				m.box(Vector3(w, 1.8, w * 0.6), Vector3(0, 23.0 - i * 1.7, 3.8), color)
			m.box(Vector3(1.6, 1.6, 1.6), Vector3(0, 14.0, 3.8), Color("#7a4b12"))
			m.box(Vector3(8.0, 0.8, 4.6), Vector3(0, 15.3, 3.8), color.lightened(0.2), true)
	return mover


## Foot trail particles. Returns null when the trail kind is empty.
static func trail(kind: String, colors: Array) -> CPUParticles3D:
	if kind == "" or colors.is_empty():
		return null
	var p = CPUParticles3D.new()
	p.name = "Trail"
	p.amount = 18
	p.lifetime = 0.7
	p.emitting = false
	p.local_coords = false
	p.position = Vector3(0, 0.12, 0.1)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.18, 0.05, 0.1)
	p.direction = Vector3.UP
	p.spread = 35.0
	p.initial_velocity_min = 0.4
	p.initial_velocity_max = 1.2
	p.gravity = Vector3(0, -1.5, 0)
	var mesh: PrimitiveMesh = BoxMesh.new()
	(mesh as BoxMesh).size = Vector3.ONE * 0.1
	var material = StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	match kind:
		"dust":
			mesh = SphereMesh.new()
			(mesh as SphereMesh).radius = 0.08
			(mesh as SphereMesh).height = 0.16
			material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		"bubbles":
			mesh = SphereMesh.new()
			(mesh as SphereMesh).radius = 0.07
			(mesh as SphereMesh).height = 0.14
			material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			p.gravity = Vector3(0, 0.8, 0)
		"leaves":
			p.gravity = Vector3(0, -2.5, 0)
			p.angular_velocity_min = -200.0
			p.angular_velocity_max = 200.0
		"fire", "sparkle":
			p.gravity = Vector3(0, 1.4, 0)
			material.emission_enabled = true
			material.emission = Color.WHITE
			material.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
			material.emission_energy_multiplier = 2.0
		"rainbow":
			p.amount = 28
			p.lifetime = 0.9
			p.gravity = Vector3.ZERO
			p.initial_velocity_min = 0.05
			p.initial_velocity_max = 0.2
	mesh.material = material
	p.mesh = mesh
	var ramp = Gradient.new()
	ramp.colors = PackedColorArray(colors.map(func(c: String) -> Color: return Color(c)))
	if colors.size() == 1:
		ramp.colors = PackedColorArray([Color(colors[0]), Color(colors[0])])
	p.color_initial_ramp = ramp
	var fade = Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 1))
	fade.set_color(1, Color(1, 1, 1, 0))
	p.color_ramp = fade
	var curve = Curve.new()
	curve.add_point(Vector2(0, 1))
	curve.add_point(Vector2(1, 0.2))
	p.scale_amount_curve = curve
	return p
