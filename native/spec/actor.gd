extends RefCounted
## One competitor (human, remote human or bot): physics body, avatar and match state.

const Avatar = preload("res://src/characters/blocky_avatar.gd")

var id := 0
var display_name := ""
var is_player := false
var is_bot := true
var body: CharacterBody3D
var shape: CollisionShape3D
var rig: Avatar
var badge: Label3D
var glow: OmniLight3D
var color := Color.WHITE
var look: Dictionary = {}
# Movement
var move_vel := Vector3.ZERO
var knock := Vector3.ZERO
var coyote := 0.0
var jump_buffer := 0.0
var footstep_time := 0.0
var air_time := 0.0
var mantle_cd := 0.0
var jump_held := false
var spawn := Vector3.ZERO
var last_safe := Vector3.ZERO
var previous_position := Vector3.ZERO
var giant := false
# Combat / rules
var lives := 15
var hit_cd := 0.0
var rule_cd := 0.0
var stun := 0.0
var protection := 0.0
var impact_cd := 0.0
var attack_windup := 0.0
var attack_direction := Vector3.FORWARD
var last_tagger := -1
var no_tag_back := 0.0
var tag_timer := 0.0
var it_assignments := 0
var last_it_round := -1
var last_tag_cost_at := -1000.0
var last_penalty := ""
var opening_claimed := false
var elimination_recorded := false
var tag_rounds := 0
var pass_cd := 0.0
var last_passer := -1
var pass_back_cd := 0.0
var red_reaction := 0.0
var red_penalized := false
var outside_time := 0.0
var checkpoint_cd := 0.0
# Powers
var powers: Array[String] = ["dash", "pogo"]
var power_levels: Array[int] = [1, 1]
var power_cd: Array[float] = [0.0, 0.0]
var dash_t := 0.0
var shield_t := 0.0
var magnet_t := 0.0
var sneak_t := 0.0
var power_think := 0.0
# Match stats (feed rewards, missions and the results screen)
var coins := 0
var tags := 0
var checkpoints := 0
var powers_used := 0
var potato_passes := 0
var red_survived := 0
var combo := 0
var combo_t := 0.0
var combo_max := 0
# Bot navigation
var ai_target := Vector3.ZERO
var ai_timer := 0.0
var think_timer := 0.0
var path := PackedVector3Array()
var path_index := 0
var repath := 0.0
var stuck := 0.0
var direct_timer := 0.0
var direct_clear := false
var direct_goal := Vector3.ZERO
var skill := 0.5
# Networking
var peer_id := 0
var control_yaw := 0.0
var control_pitch := 0.0
var control_jump_held := false
var network_position := Vector3.ZERO
var network_yaw := 0.0


func reset_match_state() -> void:
	footstep_time = 0.0
	move_vel = Vector3.ZERO
	knock = Vector3.ZERO
	coyote = 0.0
	jump_buffer = 0.0
	air_time = 0.0
	mantle_cd = 0.0
	jump_held = false
	giant = false
	hit_cd = 0.0
	rule_cd = 0.0
	stun = 0.0
	protection = 2.0
	impact_cd = 0.0
	attack_windup = 0.0
	last_tagger = -1
	no_tag_back = 0.0
	tag_timer = 0.0
	it_assignments = 0
	last_it_round = -1
	last_tag_cost_at = -1000.0
	last_penalty = ""
	opening_claimed = false
	elimination_recorded = false
	tag_rounds = 0
	pass_cd = 0.0
	last_passer = -1
	pass_back_cd = 0.0
	red_reaction = 0.0
	red_penalized = false
	outside_time = 0.0
	checkpoint_cd = 0.0
	power_cd = [0.0, 0.0]
	dash_t = 0.0
	shield_t = 0.0
	magnet_t = 0.0
	sneak_t = 0.0
	power_think = 0.0
	coins = 0
	tags = 0
	checkpoints = 0
	powers_used = 0
	potato_passes = 0
	red_survived = 0
	combo = 0
	combo_t = 0.0
	combo_max = 0
	path.clear()
	path_index = 0
	stuck = 0.0
	direct_timer = 0.0
	direct_clear = false
	control_yaw = 0.0
	control_pitch = 0.0
	control_jump_held = false


func position() -> Vector3:
	return body.global_position


func forward() -> Vector3:
	return Vector3(-sin(rig.rotation.y), 0, -cos(rig.rotation.y))


func scale_factor() -> float:
	return 1.6 if giant else 1.0


## Combo multiplier for Bells: x1 at 0-2 actions, up to x5.
func combo_multiplier() -> int:
	return clampi(1 + combo / 3, 1, 5)
