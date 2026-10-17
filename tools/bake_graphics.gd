extends SceneTree
## Build optimized static meshes and palette keys before platform texture compression.

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	AssetLibrary.prefer_baked = false
	AssetLibrary.clear_cache()
	var failures := 0
	for family: String in AssetLibrary.FAMILIES:
		var directory := "res://assets/game/cache/" + family
		DirAccess.make_dir_recursive_absolute(directory)
		for name: String in AssetLibrary.models(family):
			var mesh := AssetLibrary.geometry(family, name)
			var result := ResourceSaver.save(mesh, directory.path_join(name + ".res"), ResourceSaver.FLAG_COMPRESS)
			if result != OK: failures += 1
	AssetLibrary.prefer_baked = true
	AssetLibrary.clear_cache()
	print("GRAPHICS_BAKE_FAILURES=", failures)
	quit(0 if failures == 0 else 1)
