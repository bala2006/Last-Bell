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
		var low: Dictionary = settings.profile_for(0, true)
		AssetLibrary.apply_quality(dressing, low)
		check(arena + " mobile shading", batches[0].material_override.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED)
		AssetLibrary.apply_quality(dressing, settings.profile_for(2, false))
		check(arena + " desktop shading", batches[0].material_override.shading_mode == BaseMaterial3D.SHADING_MODE_PER_PIXEL)
	check("all asset references resolve", AssetLibrary.missing().is_empty())
	for level in 4:
		var mobile: Dictionary = settings.profile_for(level, true)
		check("mobile quality %d" % level, not mobile["ssao"] and mobile["shadow_distance"] <= 45.0)
	var rig = game.player.rig
	check("Kenney replaces every body part", rig._meshes.size() == 6 and String(rig._meshes[0].name).begins_with("Kenney_"))
	var landscape_visible: bool = not settings.is_mobile() and settings.effective_quality() >= 1
	check("landscape follows quality budget", game.sky.horizon.visible == landscape_visible)
	check("authored clouds follow arena weather", game.sky.clouds.visible == (landscape_visible and float(game.sky.theme.get("clouds", 0.55)) > 0.05))
	var before: Vector3 = game.player.body.position
	rig.reset_pose()
	rig.animate(0.016, 6.0, false, false)
	rig.animate(0.016, 6.0, true, false)
	check("landing pose reacts without moving body", rig._landing > 0.0 and game.player.body.position == before)
	rig.swing()
	rig.hurt()
	rig.animate(0.016, 6.0, true, false)
	check("hit and recoil animate", rig._swing > 0.0 and rig._hurt > 0.0)
	rig.reset_pose()
	check("pose reset clears landing", rig._landing == 0.0 and rig._root.scale == Vector3.ONE)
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
