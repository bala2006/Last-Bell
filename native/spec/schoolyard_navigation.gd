extends RefCounted

const VW = preload("res://src/world/voxel_world.gd")
const DIRECTIONS := [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]

var graph := AStar3D.new()
var giant_graph := AStar3D.new()
var cells: Dictionary = {}
var _lava := false
var _safe_buckets: Dictionary = {}
## Consecutive air blocks above each voxel (capped at MAX_ROOM), same layout as VW.cells.
## Turns every clearance test into one array lookup instead of several get_block calls.
var _room := PackedByteArray()
const MAX_ROOM := 4


func build(world: VW) -> void:
	graph.clear()
	giant_graph.clear()
	cells.clear()
	_safe_buckets.clear()
	_build_room(world)
	for x in range(VW.ORIGIN.x + 3, VW.ORIGIN.x + VW.SIZE.x - 2):
		for z in range(VW.ORIGIN.x + 3, VW.ORIGIN.x + VW.SIZE.x - 2):
			for y in range(0, 9):
				if world.get_block(x, y - 1, z) == VW.AIR:
					continue
				if world.get_block(x, y - 1, z) == VW.LEAVES:
					continue
				if not _clear(world, x, y, z, 2):
					continue
				var cell := Vector3i(x, y, z)
				var id := graph.get_available_point_id()
				cells[cell] = id
				var pos := Vector3(x + 0.5, y, z + 0.5)
				graph.add_point(id, pos)
				if y >= 1 and y <= 7:
					var bucket := Vector2i(floori(pos.x / 8.0), floori(pos.z / 8.0))
					if not _safe_buckets.has(bucket):
						_safe_buckets[bucket] = []
					_safe_buckets[bucket].append(id)
				if _clear(world, x, y, z, 3):
					giant_graph.add_point(id, pos)
	for cell: Vector3i in cells:
		var id: int = cells[cell]
		for direction: Vector2i in DIRECTIONS:
			for distance in range(1, 5):
				for rise in range(-2, 2):
					var other := cell + Vector3i(direction.x * distance, rise, direction.y * distance)
					if not cells.has(other):
						continue
					if not _jump_clear(world, cell, other, 2):
						continue
					var other_id: int = cells[other]
					graph.connect_points(id, other_id, false)
					if distance <= 3 and giant_graph.has_point(id) and giant_graph.has_point(other_id) and _jump_clear(world, cell, other, 3):
						giant_graph.connect_points(id, other_id, false)


func _build_room(world: VW) -> void:
	var layer := VW.SIZE.x * VW.SIZE.z
	_room.resize(layer * VW.SIZE.y)
	for i in layer:
		var above := MAX_ROOM
		for ly in range(VW.SIZE.y - 1, -1, -1):
			var index := ly * layer + i
			above = 0 if world.cells[index] != VW.AIR else mini(above + 1, MAX_ROOM)
			_room[index] = above


func _clear(_world: VW, x: int, y: int, z: int, height: int) -> bool:
	var lx := x - VW.ORIGIN.x
	var ly := y - VW.ORIGIN.y
	var lz := z - VW.ORIGIN.z
	if lx < 0 or lz < 0 or ly < 0 or lx >= VW.SIZE.x or lz >= VW.SIZE.z or ly >= VW.SIZE.y:
		return true # Outside the grid is air, matching VoxelWorld.get_block().
	return _room[(ly * VW.SIZE.z + lz) * VW.SIZE.x + lx] >= height


func _jump_clear(world: VW, a: Vector3i, b: Vector3i, height: int) -> bool:
	var distance := maxi(absi(a.x - b.x), absi(a.z - b.z))
	var top := maxi(a.y, b.y)
	for step in range(1, distance):
		var p := Vector3(a).lerp(Vector3(b), float(step) / distance)
		if not _clear(world, roundi(p.x), top, roundi(p.z), height + 1):
			return false
	# A one-block jump also needs clearance above its starting position.
	if b.y > a.y and not _clear(world, a.x, a.y, a.z, height + 1):
		return false
	return true


func set_lava(enabled: bool) -> void:
	if _lava == enabled:
		return
	_lava = enabled
	for id in graph.get_point_ids():
		var disabled := enabled and graph.get_point_position(id).y < 0.9
		graph.set_point_disabled(id, disabled)
		if giant_graph.has_point(id):
			giant_graph.set_point_disabled(id, disabled)


func route(from: Vector3, to: Vector3, giant := false) -> PackedVector3Array:
	var nav := giant_graph if giant else graph
	var start := _closest(from, nav)
	var end := _closest(to, nav)
	if start < 0 or end < 0:
		return PackedVector3Array()
	return nav.get_point_path(start, end, true)


func _closest(position: Vector3, nav: AStar3D) -> int:
	var x := floori(position.x)
	var z := floori(position.z)
	var best := -1
	var distance := INF
	for radius in range(0, 5):
		for dx in range(-radius, radius + 1):
			for dz in range(-radius, radius + 1):
				if radius > 0 and absi(dx) != radius and absi(dz) != radius:
					continue
				for y in range(0, 9):
					var id: int = cells.get(Vector3i(x + dx, y, z + dz), -1)
					if id < 0 or not nav.has_point(id) or nav.is_point_disabled(id):
						continue
					var d := nav.get_point_position(id).distance_squared_to(position)
					if d < distance:
						distance = d
						best = id
		if best >= 0 and distance < float((radius + 1) * (radius + 1)):
			return best
	return best if best >= 0 else nav.get_closest_point(position)


func nearest_safe(from: Vector3, giant := false) -> Vector3:
	var nav := giant_graph if giant else graph
	var best := from
	var distance := INF
	var center := Vector2i(floori(from.x / 8.0), floori(from.z / 8.0))
	for radius in range(0, 17):
		for dx in range(-radius, radius + 1):
			for dz in range(-radius, radius + 1):
				if radius > 0 and absi(dx) != radius and absi(dz) != radius:
					continue
				for id: int in _safe_buckets.get(center + Vector2i(dx, dz), []):
					if not nav.has_point(id):
						continue
					var pos := nav.get_point_position(id)
					var d := from.distance_squared_to(pos)
					if d < distance:
						distance = d
						best = pos
		if distance < float(radius * radius * 64):
			break
	return best
