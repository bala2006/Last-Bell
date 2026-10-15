extends Node

const Arenas = preload("res://src/data/arenas.gd")
const Icon = preload("res://src/ui/icon.gd")

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	var game = get_parent()
	DirAccess.make_dir_recursive_absolute("res://assets/baked")
	for id in Arenas.ORDER:
		await game.load_arena(id)
		var world: Node = game.world
		var scene := PackedScene.new()
		var geometry := Node3D.new()
		for child in world.get_children():
			if child is StaticBody3D:
				continue
			var copy: Node = child.duplicate()
			geometry.add_child(copy)
			_set_owner(copy, geometry)
		assert(scene.pack(geometry) == OK)
		assert(ResourceSaver.save(scene, "res://assets/baked/%s.scn" % id, ResourceSaver.FLAG_COMPRESS) == OK)
		geometry.free()
		var boxes: Array = []
		var collision: StaticBody3D = world.get_node("VoxelCollision")
		for owner_id in collision.get_shape_owners():
			boxes.append({"size": collision.shape_owner_get_shape(owner_id, 0).size, "transform": collision.shape_owner_get_transform(owner_id)})
		var nav = game.navigation
		var data := {"cells": world.cells, "plants": world.plants, "fires": world.fires, "trees": world.trees, "tree_logs": world.tree_logs, "map_info": game.map_info, "collision": boxes, "navigation": {"cells": nav.cells, "room": nav._room, "safe_buckets": nav._safe_buckets, "normal": _graph(nav.graph), "giant": _graph(nav.giant_graph)}}
		var file := FileAccess.open("res://assets/baked/%s.bin" % id, FileAccess.WRITE)
		file.store_var(data)
		print("BAKED ", id)
	DirAccess.make_dir_recursive_absolute("res://assets/ui/icons")
	var icons: Dictionary = Icon.cached_textures()
	for key in icons:
		assert(ResourceSaver.save(icons[key], "res://assets/ui/icons/%s.res" % key, ResourceSaver.FLAG_COMPRESS) == OK)
	print("BAKED UI ICONS ", icons.size())
	get_tree().quit()

func _set_owner(node: Node, owner: Node) -> void:
	node.owner = owner
	for child in node.get_children():
		_set_owner(child, owner)

func _graph(graph: AStar3D) -> Dictionary:
	var ids := graph.get_point_ids()
	var positions := PackedVector3Array()
	var connections: Array = []
	for id in ids:
		positions.append(graph.get_point_position(id))
		connections.append(graph.get_point_connections(id))
	return {"ids": ids, "positions": positions, "connections": connections}
