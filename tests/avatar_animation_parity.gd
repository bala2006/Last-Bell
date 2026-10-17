extends SceneTree
## Drive both public animation APIs; compare visible poses and cosmetic motion.
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var native = load("res://src/characters/blocky_avatar.gd").new()
	var declared = load("res://native/spec/blocky_avatar.gd").new()
	root.add_child(native)
	root.add_child(declared)
	var look: Dictionary = load("res://src/data/catalog.gd").look_for(load("res://src/data/catalog.gd").DEFAULT_EQUIPPED)
	look.merge({"hat": "propeller", "pack": "wings", "trail": "rainbow", "trail_colors": ["#ff0000", "#00ffff"]}, true)
	for rig in [native, declared]:
		rig.build_look(look, null)
		rig.look_toward(0.35, -0.2)
	var cases := [["run", 6.0, true, false], ["jump", 4.0, false, false], ["land", 4.0, true, false], ["windup", 3.0, true, false], ["tag", 3.0, true, false], ["hurt", 3.0, true, false], ["freeze", 3.0, true, true]]
	for state in cases:
		for rig in [native, declared]:
			if state[0] == "windup": rig.prepare_attack(0.3)
			if state[0] == "tag": rig.swing()
			if state[0] == "hurt": rig.hurt()
		for frame in 6:
			for rig in [native, declared]: rig.animate(1.0 / 60.0, state[1], state[2], state[3])
			for field in ["_root", "_hip_l", "_hip_r", "_shoulder_l", "_shoulder_r", "_head", "_spinner"]:
				var a: Node3D = native.get(field)
				var b: Node3D = declared.get(field)
				if a.position.distance_to(b.position) > 0.002 or a.scale.distance_to(b.scale) > 0.0001 or a.rotation.distance_to(b.rotation) > 0.0001:
					print("ANIMATION ", state[0], "/", field, ": FAIL")
					failures += 1
			if native._trail.emitting != declared._trail.emitting: failures += 1
			for index in 2:
				if native._wings.get_child(index).rotation.distance_to(declared._wings.get_child(index).rotation) > 0.02: failures += 1
		print("ANIMATION ", state[0], ": ", "PASS" if failures == 0 else "FAIL")
	for rig in [native, declared]:
		rig.reset_pose()
		rig.queue_free()
	await process_frame
	load("res://src/characters/avatar_assets.gd").clear_cache()
	await process_frame
	print("CHARACTER_FAILURES=", failures)
	quit(0 if failures == 0 else 1)
