extends SceneTree

var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func check(label: String, passed: bool) -> void:
	print("GRAPHICS ", label, ": ", "PASS" if passed else "FAIL")
	if not passed: failures += 1

func _run() -> void:
	var settings = root.get_node("Settings")
	root.get_node("Profile").suppress_save = true
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	while not game.arena_ready:
		await process_frame
	game.set_physics_process(false)
	game.set_process(false)
	for arena in ["schoolyard", "office", "prison", "stadium"]:
		await game.load_arena(arena)
		var data: Dictionary = FileAccess.open("res://assets/baked/" + arena + ".bin", FileAccess.READ).get_var(false)
		check(arena + " authoritative cells unchanged", game.world.cells == data["cells"])
		var collision: StaticBody3D = game.world.get_node("VoxelCollision")
		check(arena + " collision count unchanged", collision.get_shape_owners().size() == data["collision"].size())
		check(arena + " legacy arena scene absent", game.world.get_node_or_null("VoxelMesh") == null and game.world.get_node_or_null("AssetArenaMesh") != null)
		check(arena + " imported furniture present", game.props.get_node_or_null("ImportedInteriors") != null)
		var dressing = game.props.get_node_or_null("CuratedDressing")
		check(arena + " dressing exists", dressing != null)
		if dressing == null: continue
		check(arena + " has no gameplay collision", dressing.find_children("*", "CollisionObject3D", true, false).is_empty() and dressing.find_children("*", "CollisionShape3D", true, false).is_empty())
		var batches = dressing.find_children("*", "MultiMeshInstance3D", true, false)
		check(arena + " bounded draw budget", batches.size() > 0 and batches.size() <= 40)
		for batch in batches:
			check(arena + "/" + batch.name, batch.multimesh.instance_count > 0 and batch.multimesh.mesh.get_surface_count() == 1)
		AssetLibrary.apply_quality(dressing, settings.profile_for(0))
		check(arena + " low tier stays lit", batches[0].material_override.shading_mode == BaseMaterial3D.SHADING_MODE_PER_PIXEL)
		AssetLibrary.apply_quality(dressing, settings.profile_for(2))
		check(arena + " desktop shading", batches[0].material_override.shading_mode == BaseMaterial3D.SHADING_MODE_PER_PIXEL)
	check("all asset references resolve", AssetLibrary.missing().is_empty())
	for level in range(1, 4):
		var lower: Dictionary = settings.profile_for(level - 1)
		var tier: Dictionary = settings.profile_for(level)
		check("quality %d is a superset of %d" % [level, level - 1], tier["shadow_distance"] > lower["shadow_distance"] and tier["scale"] >= lower["scale"] and (tier["ssao"] or not lower["ssao"]) and (tier["ssil"] or not lower["ssil"]) and (tier["sdfgi"] or not lower["sdfgi"]))
	check("ultra enables global illumination", settings.profile_for(3)["sdfgi"] and settings.profile_for(3)["volumetric"] and settings.profile_for(3)["ssr"])
	check("sky uses a Poly Haven HDRI panorama", game.sky.sky.sky_material is PanoramaSkyMaterial and (game.sky.sky.sky_material as PanoramaSkyMaterial).panorama != null)
	var chunk := game.world.get_node("AssetArenaMesh").find_child("AssetChunk_*", false, false) as MeshInstance3D
	check("terrain uses the PBR surface shader", chunk != null and chunk.mesh.surface_get_material(0).shader.resource_path.ends_with("arena_pbr.gdshader"))
	var rig = game.player.rig
	check("realistic character built", rig is LastBellHuman and rig.get_meshes().size() >= 1 and rig.get_skeleton() != null and rig.get_animation_tree() != null)
	check("character surfaces use PBR materials", rig.get_meshes()[0].get_surface_override_material(0) is ShaderMaterial)
	check("character height fits the capsule", rig.get_height() > 1.5 and rig.get_height() < 1.85)
	var before: Vector3 = game.player.body.position
	rig.reset_pose()
	rig.animate(0.5, 0.0, false, false)
	rig.animate(0.016, 0.0, true, false)
	check("landing reacts without moving body", rig.get_landing() > 0.0 and game.player.body.position == before)
	rig.swing()
	rig.hurt()
	rig.animate(0.016, 6.0, true, false)
	check("tag and hurt reactions fire", rig.get_swing() > 0.0 and rig.get_hurt() > 0.0)
	rig.reset_pose()
	check("pose reset clears reactions", rig.get_landing() == 0.0 and rig.get_swing() == 0.0)
	rig.update_lod(80.0)
	check("distant characters animate at a reduced rate", rig.get_animation_divisor() > 1)
	rig.update_lod(5.0)
	check("near characters animate every frame", rig.get_animation_divisor() == 1)
	game.fx.camera = null
	game.fx.budget = 0.5
	for i in 100:
		game.fx.poof(Vector3.ZERO, Color.WHITE, 100)
	check("impact pool bounded under burst load", game.fx._poof_pool.size() == 8)
	for particle in game.fx._poof_pool:
		check("particle count capped", particle.amount <= 24)
	check("licensed hit and landing samples loaded", root.get_node("Sfx").has_cue("hit") and root.get_node("Sfx").has_cue("land"))
	# Let pooled CPU emitters finish before scene teardown, as a real transition does.
	await create_timer(0.8).timeout
	game.queue_free()
	await process_frame
	AssetLibrary.clear_cache()
	await process_frame
	print("GRAPHICS_FAILURES=", failures)
	quit(0 if failures == 0 else 1)
