extends SceneTree
const Assets = preload("res://src/characters/avatar_assets.gd")
const Catalog = preload("res://src/data/catalog.gd")
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	for model in Assets.MODELS:
		var scene: Node = load("res://assets/game/characters/" + model + ".glb").instantiate()
		var meshes := scene.find_children("*", "MeshInstance3D", true, false)
		var players := scene.find_children("*", "AnimationPlayer", true, false)
		var valid: bool = meshes.size() == 6 and not players.is_empty() and players[0].get_animation_list().size() >= 27
		for mesh in meshes:
			valid = valid and mesh.mesh != null and mesh.get_active_material(0).albedo_texture != null
		print("CHARACTER ", model, ": ", "PASS" if valid else "FAIL")
		if not valid: failures += 1
		scene.free()
	for skin in Catalog.SKIN_TONES.size():
		for hair in Catalog.HAIR_COLORS.size():
			var look: Dictionary = Catalog.look_for(Catalog.DEFAULT_EQUIPPED, skin, hair)
			var avatar = load("res://src/characters/blocky_avatar.gd").new()
			root.add_child(avatar)
			avatar.build_look(look, null)
			avatar.animate(0.016, 0.0, true, false)
			var valid: bool = avatar._meshes.size() == 6 and avatar._distant.mesh != null and avatar.look == look
			for mesh in avatar._meshes:
				valid = valid and mesh.get_instance_shader_parameter("skin_color") == Color(look["skin"]) and mesh.get_instance_shader_parameter("hair_color") == Color(look["hair"])
			if not valid: failures += 1
			avatar.free()
	var hat_look: Dictionary = Catalog.look_for({"outfit": "outfit_teal", "hat": "hat_cap_blue", "pack": "pack_none", "trail": "trail_none"})
	var hat_avatar = load("res://src/characters/blocky_avatar.gd").new()
	root.add_child(hat_avatar)
	hat_avatar.build_look(hat_look, null)
	if hat_avatar._distant.get_instance_shader_parameter("hair_color") != Color(hat_look["hat_color"]): failures += 1
	hat_avatar.free()
	Assets.clear_cache()
	print("CHARACTER_FAILURES=", failures)
	quit(0 if failures == 0 else 1)
