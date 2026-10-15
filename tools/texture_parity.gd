extends SceneTree
## Texture parity: `-- --dump` saves the current atlases, `-- --compare` diffs against them.

const OUT := "res://.audit/texture-parity/"

func _init() -> void:
	var Materials = load("res://src/world/material_library.gd")
	var args = OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var worst = 0.0
	for kind in ["albedo", "orm", "normal"]:
		var start = Time.get_ticks_usec()
		var image: Image = Materials.atlas(kind).get_image()
		image.clear_mipmaps()
		print("atlas ", kind, " ms=", (Time.get_ticks_usec() - start) / 1000.0)
		var path = OUT + kind + ".png"
		if "--dump" in args:
			image.save_png(path)
		else:
			var reference = Image.load_from_file(ProjectSettings.globalize_path(path))
			reference.convert(Image.FORMAT_RGBA8)
			var a = image.get_data()
			var b = reference.get_data()
			var diff = 0
			var big = 0
			for i in a.size():
				var d = absi(a[i] - b[i])
				diff = maxi(diff, d)
				if d > 3:
					big += 1
			worst = maxf(worst, diff)
			print(kind, " size_match=", a.size() == b.size(), " max_diff=", diff, " bytes_over_3=", big)
	print("PARITY_WORST=", worst)
	quit()
