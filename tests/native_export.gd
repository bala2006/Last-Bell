extends SceneTree

func _initialize() -> void:
	var game = load("res://main.tscn").instantiate()
	var packed = PackedScene.new()
	assert(packed.pack(game) == OK)
	assert(ResourceSaver.save(packed, "user://native-export-test.scn") == OK)
	game.free()
	var restored = ResourceLoader.load("user://native-export-test.scn", "PackedScene", ResourceLoader.CACHE_MODE_IGNORE).instantiate()
	var valid = restored.rng != null and restored.navigation != null and restored.navigation.graph != null and restored.match_state != null
	print("NATIVE_PACKED_SCENE_STATE=", valid)
	restored.free()
	DirAccess.remove_absolute("user://native-export-test.scn")
	quit(0 if valid else 1)
