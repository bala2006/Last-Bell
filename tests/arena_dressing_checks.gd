extends SceneTree

const Dressing = preload("res://src/world/arena_dressing.gd")
const PropAssets = preload("res://src/world/prop_assets.gd")
const Forest = preload("res://src/world/forest_art.gd")

var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func check(label: String, passed: bool) -> void:
	print("GRAPHICS dressing ", label, ": ", "PASS" if passed else "FAIL")
	if not passed: failures += 1

func _run() -> void:
	root.get_node("Profile").suppress_save = true
	var settings = root.get_node("Settings")
	settings.quality = 2
	_asset_anchors()
	_preserved_materials()
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	while not game.arena_ready: await process_frame
	game.set_process(false)
	game.set_physics_process(false)
	var minimum_detail := {"schoolyard": 100, "office": 50, "prison": 120, "stadium": 300}
	for arena: String in ["schoolyard", "office", "prison", "stadium"]:
		await game.load_arena(arena)
		var data: Dictionary = FileAccess.open("res://assets/baked/" + arena + ".bin", FileAccess.READ).get_var(false)
		var dressing: Node3D = game.props.get_node("CuratedDressing")
		var forest: Node3D = game.details.get_node("ImportedForest")
		check(arena + " authoritative cells retained", game.world.cells == data["cells"])
		check(arena + " collision retained", game.world.get_node("VoxelCollision").get_shape_owners().size() == data["collision"].size())
		check(arena + " detail creates no collision", dressing.find_children("*", "CollisionObject3D", true, false).is_empty() and dressing.find_children("*", "CollisionShape3D", true, false).is_empty())
		var boxes: int = dressing.get_meta("detail_boxes", 0)
		var trim: MeshInstance3D = dressing.get_node("ArchitecturalTrim")
		check(arena + " authored detail present", boxes >= minimum_detail[arena] and trim.mesh.get_faces().size() / 3 < 24000)
		var batches := dressing.find_children("*", "MultiMeshInstance3D", true, false)
		check(arena + " curated batches bounded", not batches.is_empty() and batches.size() <= 40)
		check(arena + " pennants follow map", (dressing.get_node_or_null("ArenaPennants") != null) == not data["map_info"]["bunting"].is_empty())
		var trees := 0
		var ground := 0
		var grounded := true
		var high: Dictionary = settings.profile_for(2)
		high["prop_distance"] = high["trees"]
		AssetLibrary.apply_quality(forest, high)
		for batch: MultiMeshInstance3D in forest.get_children():
			if batch.get_meta("foliage_layer") == "tree":
				trees += batch.multimesh.instance_count
				continue
			ground += batch.multimesh.instance_count
			grounded = grounded and batch.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and is_equal_approx(batch.visibility_range_end, high["foliage"])
		# RendererDummy does not retain MultiMesh transforms for GPU readback.
		var layout := Forest.layout(game.world)
		check(arena + " uploaded population matches layout", layout["placements"].size() == ground + trees)
		for placement: Array in layout["placements"]:
			if String(placement[0]).begins_with("tree_"): continue
			var bounds: AABB = placement[1] * AssetLibrary.geometry("nature", placement[0]).get_aabb()
			var at := Vector3(bounds.get_center().x, bounds.position.y, bounds.get_center().z)
			var support: int = game.world.get_block(floori(at.x), floori(at.y - 0.02), floori(at.z))
			grounded = grounded and support in [1, 2] and bounds.size.y < 0.46
		check(arena + " tree population retained", trees == game.world.trees.size())
		check(arena + " ground clumps remain low and grounded", grounded and ground > 0 and ground <= 1200)
		print("DRESSING_INFO arena=", arena, " detail_boxes=", boxes, " curated_batches=", batches.size(), " trees=", trees, " ground=", ground)
	check("all imported assets resolve", AssetLibrary.missing().is_empty())
	game.queue_free()
	await process_frame
	PropAssets.clear_cache()
	AssetLibrary.clear_cache()
	print("GRAPHICS_FAILURES=", failures)
	quit(0 if failures == 0 else 1)

func _asset_anchors() -> void:
	var placements := {"city": []}
	Dressing._fit(placements, "city", "bench", Vector3(7, 3, -5), Vector3(2, 1, 3), PI / 2.0)
	var placement: Array = placements["city"][0]
	var bounds: AABB = placement[1] * AssetLibrary.geometry("city", "bench").get_aabb()
	check("asset dimensions use metres", bounds.size.is_equal_approx(Vector3(3, 1, 2)))
	check("asset bottom centre survives rotation", Vector3(bounds.get_center().x, bounds.position.y, bounds.get_center().z).is_equal_approx(Vector3(7, 3, -5)))

func _preserved_materials() -> void:
	var fixture := Node3D.new()
	var texture := ImageTexture.create_from_image(Image.create_empty(2, 2, false, Image.FORMAT_RGBA8))
	var banner := StandardMaterial3D.new()
	banner.albedo_texture = texture
	var lamp := StandardMaterial3D.new()
	lamp.emission_enabled = true
	lamp.emission = Color.RED
	var shader := Shader.new()
	shader.code = "shader_type spatial; uniform sampler2D art;"
	var flag := ShaderMaterial.new()
	flag.shader = shader
	flag.set_shader_parameter("art", texture)
	for material in [banner, lamp, flag]:
		var instance := MeshInstance3D.new()
		instance.mesh = BoxMesh.new()
		instance.material_override = material
		fixture.add_child(instance)
	PropAssets.replace(fixture, "schoolyard")
	check("banner art retained", fixture.get_child(0).material_override == banner and banner.albedo_texture == texture)
	check("live lamp material retained", fixture.get_child(1).material_override == lamp and lamp.emission == Color.RED)
	check("waving flag shader retained", fixture.get_child(2).material_override == flag and flag.get_shader_parameter("art") == texture)
	check("gold bell remains gold", PropAssets.tile_material(17, 0).albedo_color.is_equal_approx(Color("#efc45b")))
	fixture.free()
