extends SceneTree
## Bakes every roster avatar into runtime resources (run by tools/humans/bake_humans.ps1
## inside a scratch import project so the 2K source TGAs never enter the game project):
##   human.scn  Skeleton3D + skinned MeshInstance3D, materials stripped, surfaces named
##              body / head / opacity. Mesh LODs come from the FBX import.
##   anims.res  AnimationLibrary of UAL clips retargeted to this avatar's skeleton.
const Retarget = preload("res://retarget.gd")
const CLIPS := {
	"idle": ["Idle", true], "walk": ["Walk", true], "jog": ["Jog_Fwd", true], "sprint": ["Sprint", true],
	"jump_start": ["Jump_Start", false], "fall": ["Jump", true], "land": ["Jump_Land", false],
	"tag": ["Punch_Jab", false], "hurt": ["Hit_Chest", false], "dance": ["Dance", true],
	"death": ["Death01", false], "roll": ["Roll", false], "push": ["Push", true],
}

var output := ""

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="): output = arg.trim_prefix("--out=")
	_run.call_deferred()

func _surface_role(material: Material) -> String:
	# Rocketbox material names are "<id>_<part>", with an optional "A_" variant prefix.
	var parts := (material.resource_name.to_lower() if material != null else "body").split("_")
	var kept := []
	for index in range(1, parts.size()):
		if parts[index] != "a": kept.append(parts[index])
	return "_".join(kept) if not kept.is_empty() else "body"

func _mesh(node: Node) -> MeshInstance3D:
	if node is MeshInstance3D: return node
	for child in node.get_children():
		var found := _mesh(child)
		if found != null: return found
	return null

func _run() -> void:
	var roster: Array = JSON.parse_string(FileAccess.get_file_as_string("res://roster.json"))
	var source: Node3D = load("res://ual.glb").instantiate()
	root.add_child(source)
	var failures := 0
	for entry: Dictionary in roster:
		var name: String = entry["name"]
		var imported: PackedScene = load("res://rb/%s/%s.fbx" % [name, name])
		if imported == null:
			print("HUMAN_FAIL load ", name); failures += 1; continue
		var scene: Node3D = imported.instantiate()
		root.add_child(scene)
		var skeleton := Retarget.find_skeleton(scene)
		var mesh_instance := _mesh(scene)
		if skeleton == null or mesh_instance == null:
			print("HUMAN_FAIL structure ", name); failures += 1; scene.free(); continue
		var human := Node3D.new()
		human.name = "Human"
		var skel := Skeleton3D.new()
		skel.name = "Skeleton3D"
		for bone in skeleton.get_bone_count():
			skel.add_bone(skeleton.get_bone_name(bone))
		for bone in skeleton.get_bone_count():
			skel.set_bone_parent(bone, skeleton.get_bone_parent(bone))
			skel.set_bone_rest(bone, skeleton.get_bone_rest(bone))
		skel.reset_bone_poses()
		human.add_child(skel)
		skel.owner = human
		var source_mesh: ArrayMesh = mesh_instance.mesh
		var mesh := source_mesh.duplicate() as ArrayMesh
		var roles := []
		for surface in range(mesh.get_surface_count() - 1, -1, -1):
			var dropped: Array = entry.get("drop", [])
			var surface_role := _surface_role(source_mesh.surface_get_material(surface))
			if surface_role == "pistol" or dropped.has(surface_role):
				mesh.surface_remove(surface)
		var kept := 0
		for surface in source_mesh.get_surface_count():
			var role := _surface_role(source_mesh.surface_get_material(surface))
			if role == "pistol" or (entry.get("drop", []) as Array).has(role): continue
			roles.append(role)
			mesh.surface_set_name(kept, role)
			mesh.surface_set_material(kept, null)
			kept += 1
		var body := MeshInstance3D.new()
		body.name = "Body"
		body.mesh = mesh
		body.skin = mesh_instance.skin
		skel.add_child(body)
		body.owner = human
		body.skeleton = NodePath("..")
		var head_bone := skel.find_bone("Bip01 Head")
		var head_top := skel.get_bone_global_rest(head_bone).origin.y + 0.12
		human.set_meta("height", head_top)
		human.set_meta("source", "Microsoft Rocketbox " + name)
		var packed := PackedScene.new()
		packed.pack(human)
		var folder := output.path_join(name)
		var saved := ResourceSaver.save(packed, folder.path_join("human.scn"), ResourceSaver.FLAG_BUNDLE_RESOURCES | ResourceSaver.FLAG_COMPRESS)
		var library := AnimationLibrary.new()
		for clip: String in CLIPS:
			var animation := Retarget.bake(source, CLIPS[clip][0], skeleton, "Skeleton3D", CLIPS[clip][1])
			library.add_animation(clip, animation)
		var saved_anims := ResourceSaver.save(library, folder.path_join("anims.res"), ResourceSaver.FLAG_COMPRESS)
		var tris := 0
		for surface in mesh.get_surface_count():
			tris += mesh.surface_get_array_index_len(surface) / 3
		print("HUMAN ", name, " roles=", roles, " tris=", tris, " height=", snappedf(head_top, 0.01), " scene=", saved, " anims=", saved_anims)
		if saved != OK or saved_anims != OK: failures += 1
		human.free()
		scene.free()
	source.free()
	print("HUMAN_BAKE_FAILURES=", failures)
	quit(0 if failures == 0 else 1)
