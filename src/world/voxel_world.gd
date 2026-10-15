extends LastBellVoxelKernel
## Voxel playground world: stores blocks in a dense grid, builds a face-culled mesh with
## Minecraft-style per-vertex ambient occlusion from a pixel-art atlas, and generates
## greedily merged box collision so characters walk smoothly over block seams.

const Tex = preload("res://src/world/voxel_textures.gd")
const Materials = preload("res://src/world/material_library.gd")
const XT = preload("res://src/world/extra_tiles.gd")

const AIR := 0
const GRASS := 1
const DIRT := 2
const STONE := 3
const COBBLE := 4
const STONE_BRICK := 5
const PLANKS := 6
const LOG := 7
const LEAVES := 8
const SAND := 9
const GRAVEL := 10
const BRICK := 11
const GLASS := 12
const CRATE := 13
const GOLD := 14
const PATH := 15
const IRON := 16
const CONCRETE_BLUE := 17
const CONCRETE_WHITE := 18
const WOOL_ORANGE := 19
const WOOL_WHITE := 20
const WOOL_BLACK := 21
const WOOL_RED := 22
const WOOL_BLUE := 23
const WOOL_YELLOW := 24
const WOOL_LIME := 25
const WOOL_PURPLE := 26
const WOOL_PINK := 27
const DARK_STONE := 28
# Arena blocks (office, prison, stadium) use the painted atlas rows from ExtraTiles.
const ASPHALT := 29
const LINE_YELLOW := 30
const CARPET := 31
const DRYWALL := 32
const MARBLE := 33
const STEEL := 34
const BARS := 35
const FENCE := 36
const CONCRETE_GREY := 37
const TURF_LIGHT := 38
const TURF_DARK := 39
const TRACK := 40
const SEAT_RED := 41
const SEAT_BLUE := 42
const LINOLEUM := 43
const HAZARD := 44
const BLOCK_COUNT := 45
## See-through cutout blocks: solid for collision, drawn with alpha scissor, never occlude.
const CUTOUT: Array[int] = [BARS, FENCE] ## Alpha-scissor blocks.

const ORIGIN := Vector3i(-80, -1, -80)
const SIZE := Vector3i(160, 26, 160)

const DIRS: Array[Vector3i] = [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 1, 0), Vector3i(0, -1, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]
const AO_CURVE: Array[float] = [0.5, 0.67, 0.84, 1.0]
const FACE_SHADE: Array[float] = [0.9, 0.9, 1.0, 0.7, 0.95, 0.95]

var plants: Array = [] # [Vector3 block-top position, plant tile]
var fires: Array[Vector3] = []
var trees: Array[Dictionary] = []
var tree_logs: Dictionary = {}

var _tile_table = PackedInt32Array()
var _opaque = PackedByteArray()
var _occludes = PackedByteArray()
var _face_corners: Array = []
var _face_uvs: Array = []
var _face_ao: Array = []


class Surf:
	var verts: Array = []
	var normals: Array = []
	var tangents: Array = []
	var uvs: Array = []
	var colors: Array = []
	var indices: Array = []


func _init() -> void:
	cells.resize(SIZE.x * SIZE.y * SIZE.z)
	_opaque.resize(BLOCK_COUNT)
	_occludes.resize(BLOCK_COUNT)
	_tile_table.resize(BLOCK_COUNT * 6)
	for b in BLOCK_COUNT:
		_opaque[b] = 0 if (b == AIR or b == GLASS or b == LEAVES or CUTOUT.has(b)) else 1
		_occludes[b] = 0 if (b == AIR or b == GLASS or CUTOUT.has(b)) else 1
		for f in 6:
			_tile_table[b * 6 + f] = _tile_for(b, f)
	_init_faces()


func _tile_for(b: int, f: int) -> int:
	var top = f == 2
	var bottom = f == 3
	match b:
		GRASS:
			return Tex.T.GRASS_TOP if top else (Tex.T.DIRT if bottom else Tex.T.GRASS_SIDE)
		LOG:
			return Tex.T.LOG_TOP if (top or bottom) else Tex.T.LOG_SIDE
		CRATE:
			return Tex.T.CRATE_TOP if top else (Tex.T.CRATE_BOTTOM if bottom else Tex.T.CRATE_SIDE)
		PATH:
			return Tex.T.PATH_TOP if top else Tex.T.DIRT
	var simple = {
		DIRT: Tex.T.DIRT, STONE: Tex.T.STONE, COBBLE: Tex.T.COBBLE, STONE_BRICK: Tex.T.STONE_BRICK,
		PLANKS: Tex.T.PLANKS, LEAVES: Tex.T.LEAVES, SAND: Tex.T.SAND, GRAVEL: Tex.T.GRAVEL,
		BRICK: Tex.T.BRICK, GLASS: Tex.T.GLASS, GOLD: Tex.T.GOLD, IRON: Tex.T.IRON,
		CONCRETE_BLUE: Tex.T.CONCRETE_BLUE, CONCRETE_WHITE: Tex.T.CONCRETE_WHITE,
		WOOL_ORANGE: Tex.T.WOOL_ORANGE, WOOL_WHITE: Tex.T.WOOL_WHITE, WOOL_BLACK: Tex.T.WOOL_BLACK,
		WOOL_RED: Tex.T.WOOL_RED, WOOL_BLUE: Tex.T.WOOL_BLUE, WOOL_YELLOW: Tex.T.WOOL_YELLOW,
		WOOL_LIME: Tex.T.WOOL_LIME, WOOL_PURPLE: Tex.T.WOOL_PURPLE, WOOL_PINK: Tex.T.WOOL_PINK,
		DARK_STONE: Tex.T.DARK_STONE,
		ASPHALT: XT.ASPHALT, LINE_YELLOW: XT.LINE_YELLOW, CARPET: XT.CARPET, DRYWALL: XT.DRYWALL,
		MARBLE: XT.MARBLE, STEEL: XT.STEEL, BARS: XT.BARS, FENCE: XT.FENCE, CONCRETE_GREY: XT.CONCRETE_GREY,
		TURF_LIGHT: XT.TURF_LIGHT, TURF_DARK: XT.TURF_DARK, TRACK: XT.TRACK, SEAT_RED: XT.SEAT_RED,
		SEAT_BLUE: XT.SEAT_BLUE, LINOLEUM: XT.LINOLEUM, HAZARD: XT.HAZARD,
	}
	return simple.get(b, Tex.T.STONE)


func _init_faces() -> void:
	for f in 6:
		var n: Vector3i = DIRS[f]
		var nf = Vector3(n)
		var axis = 0 if n.x != 0 else (1 if n.y != 0 else 2)
		var ua = (axis + 1) % 3
		var va = (axis + 2) % 3
		var plane = 1.0 if (n.x + n.y + n.z) > 0 else 0.0
		var corners: Array[Vector3] = []
		for c in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
			var p = Vector3.ZERO
			p[axis] = plane
			p[ua] = c.x
			p[va] = c.y
			corners.append(p)
		# Godot treats clockwise triangles as front faces: (c1-c0)x(c2-c0) must oppose the normal.
		if (corners[1] - corners[0]).cross(corners[2] - corners[0]).dot(nf) > 0.0:
			corners.reverse()
		var right: Vector3
		var down: Vector3
		if n.y == 0:
			right = (-nf).cross(Vector3.UP)
			down = Vector3.DOWN
		else:
			right = Vector3.RIGHT
			down = Vector3(0, 0, 1) if n.y > 0 else Vector3(0, 0, -1)
		var uvs: Array[Vector2] = []
		var aos: Array = []
		for p in corners:
			var q = p - Vector3(0.5, 0.5, 0.5)
			uvs.append(Vector2(q.dot(right) + 0.5, q.dot(down) + 0.5))
			var su = 1 if p[ua] > 0.5 else -1
			var sv = 1 if p[va] > 0.5 else -1
			var s1 = n
			s1[ua] += su
			var s2 = n
			s2[va] += sv
			var cc = n
			cc[ua] += su
			cc[va] += sv
			aos.append([s1, s2, cc])
		_face_corners.append(corners)
		_face_uvs.append(uvs)
		_face_ao.append(aos)


## World Y of the walkable surface on top of the highest block in a column.
func add_plant(x: int, y: int, z: int, kind: int) -> void:
	plants.append([Vector3(x, y, z), kind])


func add_fire(x: int, y: int, z: int) -> void:
	fires.append(Vector3(x, y, z))


func _local(lx: int, ly: int, lz: int) -> int:
	if lx < 0 or ly < 0 or lz < 0 or lx >= SIZE.x or ly >= SIZE.y or lz >= SIZE.z:
		return AIR
	return cells[(ly * SIZE.z + lz) * SIZE.x + lx]


func _emit_face(s: Surf, lx: int, ly: int, lz: int, f: int, b: int, atlas_size: Vector2) -> void:
	var corners: Array = _face_corners[f]
	var uvs: Array = _face_uvs[f]
	var aos: Array = _face_ao[f]
	var tile = _tile_table[b * 6 + f]
	var tx = float((tile % Materials.COLS) * Materials.CELL + Materials.PAD)
	var ty = float(floori(tile / float(Materials.COLS)) * Materials.CELL + Materials.PAD)
	var base = s.verts.size()
	var wpos = Vector3(lx + ORIGIN.x, ly + ORIGIN.y, lz + ORIGIN.z)
	var normal = Vector3(DIRS[f])
	var edge_a: Vector3 = corners[1] - corners[0]
	var edge_b: Vector3 = corners[2] - corners[0]
	var uv_a: Vector2 = uvs[1] - uvs[0]
	var uv_b: Vector2 = uvs[2] - uvs[0]
	var inverse = 1.0 / (uv_a.x * uv_b.y - uv_b.x * uv_a.y)
	var tangent = ((edge_a * uv_b.y - edge_b * uv_a.y) * inverse).normalized()
	var bitangent = ((edge_b * uv_a.x - edge_a * uv_b.x) * inverse).normalized()
	var handedness = -1.0 if normal.cross(tangent).dot(bitangent) < 0.0 else 1.0
	var ao: Array[int] = [0, 0, 0, 0]
	for k in 4:
		var o: Array = aos[k]
		var a: Vector3i = o[0]
		var c: Vector3i = o[1]
		var d: Vector3i = o[2]
		var s1: int = _occludes[_local(lx + a.x, ly + a.y, lz + a.z)]
		var s2: int = _occludes[_local(lx + c.x, ly + c.y, lz + c.z)]
		var cn: int = _occludes[_local(lx + d.x, ly + d.y, lz + d.z)]
		var level = 0 if (s1 == 1 and s2 == 1) else 3 - (s1 + s2 + cn)
		ao[k] = level
		var light: float = AO_CURVE[level] * FACE_SHADE[f]
		var uv: Vector2 = uvs[k]
		s.verts.append(wpos + corners[k])
		s.normals.append(normal)
		s.tangents.append_array([tangent.x, tangent.y, tangent.z, handedness])
		s.uvs.append(Vector2((tx + uv.x * Materials.TILE) / atlas_size.x, (ty + uv.y * Materials.TILE) / atlas_size.y))
		s.colors.append(Color(light, light, light))
	if ao[0] + ao[2] > ao[1] + ao[3]:
		s.indices.append_array([base, base + 1, base + 3, base + 1, base + 2, base + 3])
	else:
		s.indices.append_array([base, base + 1, base + 2, base, base + 2, base + 3])


## Cross-quad billboards (tall grass, flowers, fire) in the classic Minecraft "X" style.
func build_cross_mesh(entries: Array, mat: Material, height: float, tiles_in_atlas: int) -> MeshInstance3D:
	var verts = PackedVector3Array()
	var normals = PackedVector3Array()
	var uvs = PackedVector2Array()
	var colors = PackedColorArray()
	var indices = PackedInt32Array()
	var rng = RandomNumberGenerator.new()
	rng.seed = 55
	for e in entries:
		var p: Vector3 = e[0]
		var tile: int = e[1]
		var u0 = (tile * 16.0 + 0.02) / (tiles_in_atlas * 16.0)
		var u1 = ((tile + 1) * 16.0 - 0.02) / (tiles_in_atlas * 16.0)
		var tint = rng.randf_range(0.82, 1.0)
		var h = height * rng.randf_range(0.85, 1.05)
		for diag in 2:
			var a = Vector3(p.x + 0.15, p.y, p.z + (0.15 if diag == 0 else 0.85))
			var b = Vector3(p.x + 0.85, p.y, p.z + (0.85 if diag == 0 else 0.15))
			var base = verts.size()
			verts.append_array([a, b, b + Vector3(0, h, 0), a + Vector3(0, h, 0)])
			for i in 4:
				normals.append(Vector3.UP)
				colors.append(Color(tint, tint, tint))
			uvs.append_array([Vector2(u0, 1), Vector2(u1, 1), Vector2(u1, 0), Vector2(u0, 0)])
			indices.append_array([base, base + 2, base + 1, base, base + 3, base + 2])
	var mesh = ArrayMesh.new()
	if verts.is_empty():
		return null
	var arrays = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, mat)
	var mi = MeshInstance3D.new()
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


## Greedy merge: x-runs, then z-rows per layer, then identical rects stacked over y.

func build_mesh(opaque_mat: Material, glass_mat: Material) -> Node3D:
	return build_native_mesh(opaque_mat, glass_mat, _tile_table, _opaque, _occludes, _face_corners, _face_uvs, _face_ao, tree_logs)

func build_collision() -> StaticBody3D:
	return build_native_collision()
