extends RefCounted
## Retargets Quaternius Universal Animation Library clips (UE-mannequin bone names,
## Y-up, T-pose reference) onto Microsoft Rocketbox Biped skeletons ("Bip01 ...").
##
## Method: for each mapped bone the clip's global rotation change from the source
## T-pose is applied to the target's global rest, then converted back to the target's
## local space. Unmapped bones (face, eyes) keep their rest. Horizontal root motion is
## removed because the CharacterBody owns movement; vertical pelvis motion is scaled
## by leg length so crouches and landings keep contact.

const MAP := {
	"pelvis": "Bip01 Pelvis", "spine_01": "Bip01 Spine", "spine_02": "Bip01 Spine1", "spine_03": "Bip01 Spine2",
	"neck_01": "Bip01 Neck", "Head": "Bip01 Head",
	"clavicle_l": "Bip01 L Clavicle", "upperarm_l": "Bip01 L UpperArm", "lowerarm_l": "Bip01 L Forearm", "hand_l": "Bip01 L Hand",
	"clavicle_r": "Bip01 R Clavicle", "upperarm_r": "Bip01 R UpperArm", "lowerarm_r": "Bip01 R Forearm", "hand_r": "Bip01 R Hand",
	"thigh_l": "Bip01 L Thigh", "calf_l": "Bip01 L Calf", "foot_l": "Bip01 L Foot", "ball_l": "Bip01 L Toe0",
	"thigh_r": "Bip01 R Thigh", "calf_r": "Bip01 R Calf", "foot_r": "Bip01 R Foot", "ball_r": "Bip01 R Toe0",
	"thumb_01_l": "Bip01 L Finger0", "thumb_02_l": "Bip01 L Finger01", "thumb_03_l": "Bip01 L Finger02",
	"index_01_l": "Bip01 L Finger1", "index_02_l": "Bip01 L Finger11", "index_03_l": "Bip01 L Finger12",
	"middle_01_l": "Bip01 L Finger2", "middle_02_l": "Bip01 L Finger21", "middle_03_l": "Bip01 L Finger22",
	"ring_01_l": "Bip01 L Finger3", "ring_02_l": "Bip01 L Finger31", "ring_03_l": "Bip01 L Finger32",
	"pinky_01_l": "Bip01 L Finger4", "pinky_02_l": "Bip01 L Finger41", "pinky_03_l": "Bip01 L Finger42",
	"thumb_01_r": "Bip01 R Finger0", "thumb_02_r": "Bip01 R Finger01", "thumb_03_r": "Bip01 R Finger02",
	"index_01_r": "Bip01 R Finger1", "index_02_r": "Bip01 R Finger11", "index_03_r": "Bip01 R Finger12",
	"middle_01_r": "Bip01 R Finger2", "middle_02_r": "Bip01 R Finger21", "middle_03_r": "Bip01 R Finger22",
	"ring_01_r": "Bip01 R Finger3", "ring_02_r": "Bip01 R Finger31", "ring_03_r": "Bip01 R Finger32",
	"pinky_01_r": "Bip01 R Finger4", "pinky_02_r": "Bip01 R Finger41", "pinky_03_r": "Bip01 R Finger42",
}
const FPS := 30.0
## Bone -> child that defines its pointing direction for the T-pose silhouette fix.
const CHAIN := {
	"pelvis": "spine_01", "spine_01": "spine_02", "spine_02": "spine_03", "spine_03": "neck_01", "neck_01": "Head",
	"clavicle_l": "upperarm_l", "upperarm_l": "lowerarm_l", "lowerarm_l": "hand_l", "hand_l": "middle_01_l",
	"clavicle_r": "upperarm_r", "upperarm_r": "lowerarm_r", "lowerarm_r": "hand_r", "hand_r": "middle_01_r",
	"thigh_l": "calf_l", "calf_l": "foot_l", "thigh_r": "calf_r", "calf_r": "foot_r",
	"thumb_01_l": "thumb_02_l", "thumb_02_l": "thumb_03_l", "index_01_l": "index_02_l", "index_02_l": "index_03_l",
	"middle_01_l": "middle_02_l", "middle_02_l": "middle_03_l", "ring_01_l": "ring_02_l", "ring_02_l": "ring_03_l",
	"pinky_01_l": "pinky_02_l", "pinky_02_l": "pinky_03_l",
	"thumb_01_r": "thumb_02_r", "thumb_02_r": "thumb_03_r", "index_01_r": "index_02_r", "index_02_r": "index_03_r",
	"middle_01_r": "middle_02_r", "middle_02_r": "middle_03_r", "ring_01_r": "ring_02_r", "ring_02_r": "ring_03_r",
	"pinky_01_r": "pinky_02_r", "pinky_02_r": "pinky_03_r",
}

## Target global bases posed to match the source reference silhouette (bone directions),
## so A-pose and T-pose rests retarget without collapsing or splaying limbs.
static func _reference_pose(target: Skeleton3D, source_pose: Dictionary, space: Basis) -> Dictionary:
	var reverse := {}
	for source_bone: String in MAP:
		reverse[MAP[source_bone]] = source_bone
	var rest := {}
	var result := {}
	for bone in target.get_bone_count():
		rest[bone] = target.get_bone_global_rest(bone)
	for bone in target.get_bone_count():
		var parent := target.get_bone_parent(bone)
		var correction := Basis.IDENTITY
		if parent >= 0:
			correction = result[parent].basis * rest[parent].basis.orthonormalized().inverse()
		var basis: Basis = correction * rest[bone].basis.orthonormalized()
		var source_bone: String = reverse.get(target.get_bone_name(bone), "")
		if CHAIN.has(source_bone):
			var child := target.find_bone(MAP[CHAIN[source_bone]])
			var current: Vector3 = correction * (rest[child].origin - rest[bone].origin)
			var wanted: Vector3 = space * (source_pose[CHAIN[source_bone]].origin - source_pose[source_bone].origin)
			if current.length() > 0.0001 and wanted.length() > 0.0001:
				basis = Basis(Quaternion(current.normalized(), wanted.normalized())) * basis
		result[bone] = Transform3D(basis.orthonormalized(), rest[bone].origin)
	return result

static func find_skeleton(node: Node) -> Skeleton3D:
	if node is Skeleton3D: return node
	for child in node.get_children():
		var found := find_skeleton(child)
		if found != null: return found
	return null

static func find_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer: return node
	for child in node.get_children():
		var found := find_player(child)
		if found != null: return found
	return null

## Rotation that carries source skeleton space into target skeleton space, solved from
## the up (pelvis->head) and left (right->left upper arm) axes of both T-poses.
static func _space(source: Skeleton3D, target: Skeleton3D, source_pose: Dictionary) -> Basis:
	var s_up: Vector3 = (source_pose["Head"].origin - source_pose["pelvis"].origin).normalized()
	var s_left: Vector3 = (source_pose["upperarm_l"].origin - source_pose["upperarm_r"].origin).normalized()
	var t_up := (_rest_global(target, "Bip01 Head").origin - _rest_global(target, "Bip01 Pelvis").origin).normalized()
	var t_left := (_rest_global(target, "Bip01 L UpperArm").origin - _rest_global(target, "Bip01 R UpperArm").origin).normalized()
	var s := Basis(s_left, s_up, s_left.cross(s_up).normalized()).orthonormalized()
	var t := Basis(t_left, t_up, t_left.cross(t_up).normalized()).orthonormalized()
	return t * s.inverse()

static func _rest_global(skeleton: Skeleton3D, bone: String) -> Transform3D:
	return skeleton.get_bone_global_rest(skeleton.find_bone(bone))

static func _sample(player: AnimationPlayer, skeleton: Skeleton3D, clip: String, time: float) -> Dictionary:
	player.play(clip)
	player.seek(time, true)
	player.pause()
	var pose := {}
	for bone: String in MAP:
		pose[bone] = skeleton.get_bone_global_pose(skeleton.find_bone(bone))
	return pose

## Returns an Animation whose tracks address `skeleton_path:Bone` on the target.
static func bake(source_scene: Node, clip: String, target: Skeleton3D, skeleton_path: String, loop: bool) -> Animation:
	var player := find_player(source_scene)
	var source := find_skeleton(source_scene)
	var reference := _sample(player, source, "A_TPose", 0.0)
	var space := _space(source, target, reference)
	var target_rest_global := _reference_pose(target, reference, space)
	var source_leg: float = reference["pelvis"].origin.y - reference["foot_l"].origin.y
	var target_leg := (_rest_global(target, "Bip01 Pelvis").origin - _rest_global(target, "Bip01 L Foot").origin).length()
	var source_animation := player.get_animation(clip)
	var length := source_animation.length
	var animation := Animation.new()
	animation.length = length
	animation.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	var mapped := {}
	for source_bone: String in MAP:
		var index := target.find_bone(MAP[source_bone])
		if index >= 0: mapped[index] = source_bone
	var rotation_tracks := {}
	for index: int in mapped:
		var track := animation.add_track(Animation.TYPE_ROTATION_3D)
		animation.track_set_path(track, NodePath(skeleton_path + ":" + target.get_bone_name(index)))
		rotation_tracks[index] = track
	var root := target.find_bone("Bip01")
	var position_track := animation.add_track(Animation.TYPE_POSITION_3D)
	animation.track_set_path(position_track, NodePath(skeleton_path + ":Bip01"))
	var up_target := space * Vector3.UP
	var frames := maxi(2, int(ceil(length * FPS)) + 1)
	for frame in frames:
		var time := minf(length, frame / FPS)
		var pose := _sample(player, source, clip, time)
		var globals := {}
		for bone in target.get_bone_count():
			var parent := target.get_bone_parent(bone)
			var parent_global: Transform3D = globals[parent] if parent >= 0 else Transform3D.IDENTITY
			var local_rest := target.get_bone_rest(bone)
			var global: Transform3D = parent_global * local_rest
			if mapped.has(bone):
				var name: String = mapped[bone]
				var delta: Basis = pose[name].basis.orthonormalized() * reference[name].basis.orthonormalized().inverse()
				var rest_basis: Basis = target_rest_global[bone].basis.orthonormalized()
				global.basis = (space * delta * space.inverse()) * rest_basis
			globals[bone] = global
			if mapped.has(bone):
				var local_basis: Basis = (parent_global.basis.orthonormalized().inverse() * global.basis).orthonormalized()
				animation.rotation_track_insert_key(rotation_tracks[bone], time, local_basis.get_rotation_quaternion())
		# Vertical pelvis offset only, scaled from source leg length to target leg length.
		var lift: float = (pose["pelvis"].origin.y - reference["pelvis"].origin.y) * (target_leg / maxf(source_leg, 0.01))
		var root_rest := target.get_bone_rest(root)
		var parent_basis := Basis.IDENTITY
		if target.get_bone_parent(root) >= 0:
			parent_basis = target.get_bone_global_rest(target.get_bone_parent(root)).basis
		animation.position_track_insert_key(position_track, time, root_rest.origin + parent_basis.inverse() * (up_target * lift))
	return animation
