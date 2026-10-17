extends SceneTree
## Headless verification: unit suites plus in-engine gameplay checks.
## godot --headless --path . -s res://tests/run_headless.gd

const SUITES := ["res://tests/test_match_state.gd", "res://tests/test_profile_model.gd", "res://tests/test_settings.gd"]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.get_node("Profile").suppress_save = true
	var failed = 0
	var unit_results: Array[Dictionary] = []
	for path: String in SUITES:
		var suite = load(path).new()
		for method in suite.get_method_list():
			var name: String = method["name"]
			if not name.begins_with("test_"):
				continue
			suite._reset()
			suite.call(name)
			suite._free_tracked()
			print("UNIT ", name, ": ", "PASS" if not suite._failed else suite._message)
			unit_results.append({"suite": path.get_file(), "name": name, "passed": not suite._failed, "detail": suite._message})
			if suite._failed:
				failed += 1
	if root.get_node_or_null("Profile") == null:
		push_error("Autoloads missing: run the gameplay checks through the editor or a full project launch.")
		print("VERIFICATION_FAILURES=", failed + 1)
		quit(1)
		return
	var scene = load("res://main.tscn").instantiate()
	root.add_child(scene)
	while not scene.arena_ready:
		await process_frame
	await physics_frame
	var verification = load("res://tests/gameplay_checks.gd").new()
	var result: Dictionary = await verification.run(scene)
	failed += result["failed"].size()
	var experience: Dictionary = load("res://tests/experience_checks.gd").new().run(scene)
	failed += experience["failed"].size()
	DirAccess.make_dir_recursive_absolute("res://.godot/verification")
	var report = FileAccess.open("res://.godot/verification/survival-checks.json", FileAccess.WRITE)
	if report != null:
		report.store_string(JSON.stringify({"unit": unit_results, "gameplay": result, "experience": experience, "failures": failed}, "\t"))
		report.close()
	print("VERIFICATION_FAILURES=", failed)
	scene.queue_free()
	await process_frame
	quit(0 if failed == 0 else 1)
