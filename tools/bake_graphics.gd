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
	var palettes := {}
	for name in preload("res://src/characters/avatar_assets.gd").MODELS:
		var scene: Node = load("res://assets/game/characters/" + name + ".glb").instantiate()
		var instance: MeshInstance3D = scene.find_children("*", "MeshInstance3D", true, false)[0]
		var image: Image = instance.get_active_material(0).albedo_texture.get_image()
		if image.is_compressed(): image.decompress()
		palettes[name] = {"skin": image.get_pixel(int(image.get_width() * 0.15), int(image.get_height() * 0.34)).to_html(), "hair": image.get_pixel(int(image.get_width() * 0.15), int(image.get_height() * 0.08)).to_html()}
		scene.free()
	FileAccess.open("res://assets/game/characters/palette.json", FileAccess.WRITE).store_string(JSON.stringify(palettes, "\t", true))
	AssetLibrary.prefer_baked = true
	AssetLibrary.clear_cache()
	print("GRAPHICS_BAKE_FAILURES=", failures)
	quit(0 if failures == 0 else 1)
