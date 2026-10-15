extends Node
## `-- --benchmark --arena-probe`: loads two arenas and prints the slowest native methods.

func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var g = get_parent()
	while not g.arena_ready:
		await get_tree().process_frame
	await g.load_arena("office")
	print("PROBE stages ", g.arena_timings)
	var rows = []
	var report: Dictionary = g.native_profile()
	for key in report:
		rows.append([report[key]["total_ms"], key, report[key]["calls"]])
	rows.sort_custom(func(a, b): return a[0] > b[0])
	for i in mini(15, rows.size()):
		print("PROBE %8.1f ms  %6d calls  %s" % [rows[i][0], rows[i][2], rows[i][1]])
	get_tree().quit()
