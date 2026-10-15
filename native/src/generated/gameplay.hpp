#pragma once
#include "../runtime.hpp"
namespace lastbell {
class LastBellNavigation;class LastBellSimulation;class LastBellPickups;class LastBellPowerSystem;
Variant fast_bot_wish(Variant,Variant,Variant);
Variant fast_bot_goal(Variant,Variant,Variant);
Variant build_navigation_fast(LastBellNavigation*,Variant);
Variant closest_navigation_fast(LastBellNavigation*,Variant,Variant);
Variant restore_navigation_bake(LastBellNavigation*,Variant);
Variant fast_game_nearest_it(LastBellSimulation*,Variant,Variant);
Variant fast_game_nearest_target(LastBellSimulation*,Variant);
Variant fast_game_clear_line(LastBellSimulation*,Variant,Variant,Variant);
Variant fast_game_nearby(LastBellSimulation*,Variant,Variant);
Variant fast_game__rebuild_nearby(LastBellSimulation*);
Variant fast_game__update_actor(LastBellSimulation*,Variant,Variant);
Variant fast_pickups__update_coins(LastBellPickups*,Variant);
Variant fast_pickups__refresh_coin_mesh(LastBellPickups*);
Variant fast_power_system_tick(LastBellPowerSystem*,Variant,Variant);
class LastBellActor : public RefCounted, public NativeAccess {
 GDCLASS(LastBellActor, RefCounted);
protected:
 static void _bind_methods();
public:
 LastBellActor();
 ~LastBellActor() { unregister_native(this); }
 int64_t f_id;
 Variant get_id() const { return f_id; }
 void set_id(Variant value) { f_id = static_cast<int64_t>(value); }
 String f_display_name;
 Variant get_display_name() const { return f_display_name; }
 void set_display_name(Variant value) { f_display_name = static_cast<String>(value); }
 bool f_is_player;
 Variant get_is_player() const { return f_is_player; }
 void set_is_player(Variant value) { f_is_player = static_cast<bool>(value); }
 bool f_is_bot;
 Variant get_is_bot() const { return f_is_bot; }
 void set_is_bot(Variant value) { f_is_bot = static_cast<bool>(value); }
 Variant f_body;
 Variant get_body() const { return f_body; }
 void set_body(Variant value) { f_body = value; }
 Variant f_shape;
 Variant get_shape() const { return f_shape; }
 void set_shape(Variant value) { f_shape = value; }
 Variant f_rig;
 Variant get_rig() const { return f_rig; }
 void set_rig(Variant value) { f_rig = value; }
 Variant f_badge;
 Variant get_badge() const { return f_badge; }
 void set_badge(Variant value) { f_badge = value; }
 Variant f_glow;
 Variant get_glow() const { return f_glow; }
 void set_glow(Variant value) { f_glow = value; }
 Variant f_color;
 Variant get_color() const { return f_color; }
 void set_color(Variant value) { f_color = value; }
 Dictionary f_look;
 Variant get_look() const { return f_look; }
 void set_look(Variant value) { f_look = static_cast<Dictionary>(value); }
 Vector3 f_move_vel;
 Variant get_move_vel() const { return f_move_vel; }
 void set_move_vel(Variant value) { f_move_vel = static_cast<Vector3>(value); }
 Vector3 f_knock;
 Variant get_knock() const { return f_knock; }
 void set_knock(Variant value) { f_knock = static_cast<Vector3>(value); }
 double f_coyote;
 Variant get_coyote() const { return f_coyote; }
 void set_coyote(Variant value) { f_coyote = static_cast<double>(value); }
 double f_jump_buffer;
 Variant get_jump_buffer() const { return f_jump_buffer; }
 void set_jump_buffer(Variant value) { f_jump_buffer = static_cast<double>(value); }
 Vector3 f_spawn;
 Variant get_spawn() const { return f_spawn; }
 void set_spawn(Variant value) { f_spawn = static_cast<Vector3>(value); }
 Vector3 f_last_safe;
 Variant get_last_safe() const { return f_last_safe; }
 void set_last_safe(Variant value) { f_last_safe = static_cast<Vector3>(value); }
 Vector3 f_previous_position;
 Variant get_previous_position() const { return f_previous_position; }
 void set_previous_position(Variant value) { f_previous_position = static_cast<Vector3>(value); }
 bool f_giant;
 Variant get_giant() const { return f_giant; }
 void set_giant(Variant value) { f_giant = static_cast<bool>(value); }
 int64_t f_lives;
 Variant get_lives() const { return f_lives; }
 void set_lives(Variant value) { f_lives = static_cast<int64_t>(value); }
 double f_hit_cd;
 Variant get_hit_cd() const { return f_hit_cd; }
 void set_hit_cd(Variant value) { f_hit_cd = static_cast<double>(value); }
 double f_rule_cd;
 Variant get_rule_cd() const { return f_rule_cd; }
 void set_rule_cd(Variant value) { f_rule_cd = static_cast<double>(value); }
 double f_stun;
 Variant get_stun() const { return f_stun; }
 void set_stun(Variant value) { f_stun = static_cast<double>(value); }
 double f_protection;
 Variant get_protection() const { return f_protection; }
 void set_protection(Variant value) { f_protection = static_cast<double>(value); }
 double f_impact_cd;
 Variant get_impact_cd() const { return f_impact_cd; }
 void set_impact_cd(Variant value) { f_impact_cd = static_cast<double>(value); }
 double f_attack_windup;
 Variant get_attack_windup() const { return f_attack_windup; }
 void set_attack_windup(Variant value) { f_attack_windup = static_cast<double>(value); }
 Vector3 f_attack_direction;
 Variant get_attack_direction() const { return f_attack_direction; }
 void set_attack_direction(Variant value) { f_attack_direction = static_cast<Vector3>(value); }
 int64_t f_last_tagger;
 Variant get_last_tagger() const { return f_last_tagger; }
 void set_last_tagger(Variant value) { f_last_tagger = static_cast<int64_t>(value); }
 double f_no_tag_back;
 Variant get_no_tag_back() const { return f_no_tag_back; }
 void set_no_tag_back(Variant value) { f_no_tag_back = static_cast<double>(value); }
 double f_tag_timer;
 Variant get_tag_timer() const { return f_tag_timer; }
 void set_tag_timer(Variant value) { f_tag_timer = static_cast<double>(value); }
 double f_pass_cd;
 Variant get_pass_cd() const { return f_pass_cd; }
 void set_pass_cd(Variant value) { f_pass_cd = static_cast<double>(value); }
 int64_t f_last_passer;
 Variant get_last_passer() const { return f_last_passer; }
 void set_last_passer(Variant value) { f_last_passer = static_cast<int64_t>(value); }
 double f_pass_back_cd;
 Variant get_pass_back_cd() const { return f_pass_back_cd; }
 void set_pass_back_cd(Variant value) { f_pass_back_cd = static_cast<double>(value); }
 double f_red_reaction;
 Variant get_red_reaction() const { return f_red_reaction; }
 void set_red_reaction(Variant value) { f_red_reaction = static_cast<double>(value); }
 bool f_red_penalized;
 Variant get_red_penalized() const { return f_red_penalized; }
 void set_red_penalized(Variant value) { f_red_penalized = static_cast<bool>(value); }
 double f_outside_time;
 Variant get_outside_time() const { return f_outside_time; }
 void set_outside_time(Variant value) { f_outside_time = static_cast<double>(value); }
 double f_checkpoint_cd;
 Variant get_checkpoint_cd() const { return f_checkpoint_cd; }
 void set_checkpoint_cd(Variant value) { f_checkpoint_cd = static_cast<double>(value); }
 Array f_powers;
 Variant get_powers() const { return f_powers; }
 void set_powers(Variant value) { f_powers = static_cast<Array>(value); }
 Array f_power_levels;
 Variant get_power_levels() const { return f_power_levels; }
 void set_power_levels(Variant value) { f_power_levels = static_cast<Array>(value); }
 Array f_power_cd;
 Variant get_power_cd() const { return f_power_cd; }
 void set_power_cd(Variant value) { f_power_cd = static_cast<Array>(value); }
 double f_dash_t;
 Variant get_dash_t() const { return f_dash_t; }
 void set_dash_t(Variant value) { f_dash_t = static_cast<double>(value); }
 double f_shield_t;
 Variant get_shield_t() const { return f_shield_t; }
 void set_shield_t(Variant value) { f_shield_t = static_cast<double>(value); }
 double f_magnet_t;
 Variant get_magnet_t() const { return f_magnet_t; }
 void set_magnet_t(Variant value) { f_magnet_t = static_cast<double>(value); }
 double f_sneak_t;
 Variant get_sneak_t() const { return f_sneak_t; }
 void set_sneak_t(Variant value) { f_sneak_t = static_cast<double>(value); }
 double f_power_think;
 Variant get_power_think() const { return f_power_think; }
 void set_power_think(Variant value) { f_power_think = static_cast<double>(value); }
 int64_t f_coins;
 Variant get_coins() const { return f_coins; }
 void set_coins(Variant value) { f_coins = static_cast<int64_t>(value); }
 int64_t f_tags;
 Variant get_tags() const { return f_tags; }
 void set_tags(Variant value) { f_tags = static_cast<int64_t>(value); }
 int64_t f_checkpoints;
 Variant get_checkpoints() const { return f_checkpoints; }
 void set_checkpoints(Variant value) { f_checkpoints = static_cast<int64_t>(value); }
 int64_t f_powers_used;
 Variant get_powers_used() const { return f_powers_used; }
 void set_powers_used(Variant value) { f_powers_used = static_cast<int64_t>(value); }
 int64_t f_potato_passes;
 Variant get_potato_passes() const { return f_potato_passes; }
 void set_potato_passes(Variant value) { f_potato_passes = static_cast<int64_t>(value); }
 int64_t f_red_survived;
 Variant get_red_survived() const { return f_red_survived; }
 void set_red_survived(Variant value) { f_red_survived = static_cast<int64_t>(value); }
 int64_t f_combo;
 Variant get_combo() const { return f_combo; }
 void set_combo(Variant value) { f_combo = static_cast<int64_t>(value); }
 double f_combo_t;
 Variant get_combo_t() const { return f_combo_t; }
 void set_combo_t(Variant value) { f_combo_t = static_cast<double>(value); }
 int64_t f_combo_max;
 Variant get_combo_max() const { return f_combo_max; }
 void set_combo_max(Variant value) { f_combo_max = static_cast<int64_t>(value); }
 Vector3 f_ai_target;
 Variant get_ai_target() const { return f_ai_target; }
 void set_ai_target(Variant value) { f_ai_target = static_cast<Vector3>(value); }
 double f_ai_timer;
 Variant get_ai_timer() const { return f_ai_timer; }
 void set_ai_timer(Variant value) { f_ai_timer = static_cast<double>(value); }
 double f_think_timer;
 Variant get_think_timer() const { return f_think_timer; }
 void set_think_timer(Variant value) { f_think_timer = static_cast<double>(value); }
 PackedVector3Array f_path;
 Variant get_path() const { return f_path; }
 void set_path(Variant value) { f_path = static_cast<PackedVector3Array>(value); }
 int64_t f_path_index;
 Variant get_path_index() const { return f_path_index; }
 void set_path_index(Variant value) { f_path_index = static_cast<int64_t>(value); }
 double f_repath;
 Variant get_repath() const { return f_repath; }
 void set_repath(Variant value) { f_repath = static_cast<double>(value); }
 double f_stuck;
 Variant get_stuck() const { return f_stuck; }
 void set_stuck(Variant value) { f_stuck = static_cast<double>(value); }
 double f_direct_timer;
 Variant get_direct_timer() const { return f_direct_timer; }
 void set_direct_timer(Variant value) { f_direct_timer = static_cast<double>(value); }
 bool f_direct_clear;
 Variant get_direct_clear() const { return f_direct_clear; }
 void set_direct_clear(Variant value) { f_direct_clear = static_cast<bool>(value); }
 Vector3 f_direct_goal;
 Variant get_direct_goal() const { return f_direct_goal; }
 void set_direct_goal(Variant value) { f_direct_goal = static_cast<Vector3>(value); }
 double f_skill;
 Variant get_skill() const { return f_skill; }
 void set_skill(Variant value) { f_skill = static_cast<double>(value); }
 int64_t f_peer_id;
 Variant get_peer_id() const { return f_peer_id; }
 void set_peer_id(Variant value) { f_peer_id = static_cast<int64_t>(value); }
 double f_control_yaw;
 Variant get_control_yaw() const { return f_control_yaw; }
 void set_control_yaw(Variant value) { f_control_yaw = static_cast<double>(value); }
 double f_control_pitch;
 Variant get_control_pitch() const { return f_control_pitch; }
 void set_control_pitch(Variant value) { f_control_pitch = static_cast<double>(value); }
 Vector3 f_network_position;
 Variant get_network_position() const { return f_network_position; }
 void set_network_position(Variant value) { f_network_position = static_cast<Vector3>(value); }
 double f_network_yaw;
 Variant get_network_yaw() const { return f_network_yaw; }
 void set_network_yaw(Variant value) { f_network_yaw = static_cast<double>(value); }
 static V c_Avatar() { return lastbell::script("res://src/characters/blocky_avatar.gd"); }
 Variant m_reset_match_state();
 Variant m_position();
 Variant m_forward();
 Variant m_scale_factor();
 Variant m_combo_multiplier();
 bool native_get(const StringName&,Variant&) const override;
 bool native_set(const StringName&,const Variant&) override;
 bool native_call(const StringName&,const std::vector<Variant>&,Variant&) override;
};
class LastBellMatchState : public RefCounted, public NativeAccess {
 GDCLASS(LastBellMatchState, RefCounted);
protected:
 static void _bind_methods();
public:
 LastBellMatchState();
 ~LastBellMatchState() { unregister_native(this); }
 Variant f_phase;
 Variant get_phase() const { return f_phase; }
 void set_phase(Variant value) { f_phase = value; }
 Variant f_duration;
 Variant get_duration() const { return f_duration; }
 void set_duration(Variant value) { f_duration = value; }
 double f_elapsed;
 Variant get_elapsed() const { return f_elapsed; }
 void set_elapsed(Variant value) { f_elapsed = static_cast<double>(value); }
 bool f_sudden_death;
 Variant get_sudden_death() const { return f_sudden_death; }
 void set_sudden_death(Variant value) { f_sudden_death = static_cast<bool>(value); }
 Array f_scores;
 Variant get_scores() const { return f_scores; }
 void set_scores(Variant value) { f_scores = static_cast<Array>(value); }
 Array f_mistakes;
 Variant get_mistakes() const { return f_mistakes; }
 void set_mistakes(Variant value) { f_mistakes = static_cast<Array>(value); }
 Array f_checkpoints;
 Variant get_checkpoints() const { return f_checkpoints; }
 void set_checkpoints(Variant value) { f_checkpoints = static_cast<Array>(value); }
 Array f_alive;
 Variant get_alive() const { return f_alive; }
 void set_alive(Variant value) { f_alive = static_cast<Array>(value); }
 Array f_eliminated_at;
 Variant get_eliminated_at() const { return f_eliminated_at; }
 void set_eliminated_at(Variant value) { f_eliminated_at = static_cast<Array>(value); }
 Array f_elimination_order;
 Variant get_elimination_order() const { return f_elimination_order; }
 void set_elimination_order(Variant value) { f_elimination_order = static_cast<Array>(value); }
 static V c_Phase() { static V value = lastbell::dictionary({{V(String("READY")), V(int64_t(0))}, {V(String("PLAYING")), V(int64_t(1))}, {V(String("PAUSED")), V(int64_t(2))}, {V(String("FINISHED")), V(int64_t(3))}}); return value; }
 static V c_MAX_PLAYERS() { static V value = V(int64_t(50)); return value; }
 static V c_DURATION() { static V value = V(600.0); return value; }
 static V c_START_POINTS() { static V value = V(int64_t(15)); return value; }
 static V c_CHECKPOINT_POINTS() { static V value = V(int64_t(3)); return value; }
 static V c_PENALTY() { static V value = V(int64_t(1)); return value; }
 Variant m_start(Variant l_count, Variant l_match_duration = c_DURATION());
 Variant m_tick(Variant l_delta);
 Variant m_remaining();
 Variant m_pause();
 Variant m_resume();
 Variant m_is_alive(Variant l_id);
 Variant m_alive_count();
 Variant m_collect_checkpoint(Variant l_id);
 Variant m_penalize(Variant l_id);
 Variant m_eliminate(Variant l_id);
 Variant m_rank(Variant l_id);
 Variant m_winners();
 Variant m_standings();
 bool native_get(const StringName&,Variant&) const override;
 bool native_set(const StringName&,const Variant&) override;
 bool native_call(const StringName&,const std::vector<Variant>&,Variant&) override;
};
class LastBellNavigation : public RefCounted, public NativeAccess {
 GDCLASS(LastBellNavigation, RefCounted);
protected:
 static void _bind_methods();
public:
 LastBellNavigation();
 ~LastBellNavigation() { unregister_native(this); }
 Variant f_graph;
 Variant get_graph() const { return f_graph; }
 void set_graph(Variant value) { f_graph = value; }
 Variant f_giant_graph;
 Variant get_giant_graph() const { return f_giant_graph; }
 void set_giant_graph(Variant value) { f_giant_graph = value; }
 Dictionary f_cells;
 Variant get_cells() const { return f_cells; }
 void set_cells(Variant value) { f_cells = static_cast<Dictionary>(value); }
 bool f__lava;
 Variant get__lava() const { return f__lava; }
 void set__lava(Variant value) { f__lava = static_cast<bool>(value); }
 Dictionary f__safe_buckets;
 Variant get__safe_buckets() const { return f__safe_buckets; }
 void set__safe_buckets(Variant value) { f__safe_buckets = static_cast<Dictionary>(value); }
 PackedByteArray f__room;
 Variant get__room() const { return f__room; }
 void set__room(Variant value) { f__room = static_cast<PackedByteArray>(value); }
 static V c_VW() { return lastbell::script("res://src/world/voxel_world.gd"); }
 static V c_DIRECTIONS() { static V value = lastbell::array({lastbell::get(lastbell::symbol("Vector2i"), "RIGHT"), lastbell::get(lastbell::symbol("Vector2i"), "LEFT"), lastbell::get(lastbell::symbol("Vector2i"), "UP"), lastbell::get(lastbell::symbol("Vector2i"), "DOWN")}); return value; }
 static V c_MAX_ROOM() { static V value = V(int64_t(4)); return value; }
 Variant m_build(Variant l_world);
 Variant m__build_room(Variant l_world);
 Variant m__clear(Variant l__world, Variant l_x, Variant l_y, Variant l_z, Variant l_height);
 Variant m__jump_clear(Variant l_world, Variant l_a, Variant l_b, Variant l_height);
 Variant m_set_lava(Variant l_enabled);
 Variant m_route(Variant l_from, Variant l_to, Variant l_giant = V(false));
 Variant m__closest(Variant l_position, Variant l_nav);
 Variant m_nearest_safe(Variant l_from, Variant l_giant = V(false));
 Variant m_restore_bake(Variant l_data);
 bool native_get(const StringName&,Variant&) const override;
 bool native_set(const StringName&,const Variant&) override;
 bool native_call(const StringName&,const std::vector<Variant>&,Variant&) override;
};
class LastBellBotBrain : public RefCounted, public NativeAccess {
 GDCLASS(LastBellBotBrain, RefCounted);
protected:
 static void _bind_methods();
public:
 LastBellBotBrain();
 ~LastBellBotBrain() { unregister_native(this); }
 static V c_Actor() { return lastbell::script("res://src/game/actor.gd"); }
 static V c_Balance() { return lastbell::script("res://src/game/match_balance.gd"); }
 static V c_VoxelWorld() { return lastbell::script("res://src/world/voxel_world.gd"); }
 static Variant m_wish(Variant l_g, Variant l_a, Variant l_delta);
 static Variant m__choose_goal(Variant l_g, Variant l_a, Variant l_me);
 bool native_get(const StringName&,Variant&) const override;
 bool native_set(const StringName&,const Variant&) override;
 bool native_call(const StringName&,const std::vector<Variant>&,Variant&) override;
};
class LastBellPowerSystem : public RefCounted, public NativeAccess {
 GDCLASS(LastBellPowerSystem, RefCounted);
protected:
 static void _bind_methods();
public:
 LastBellPowerSystem();
 ~LastBellPowerSystem() { unregister_native(this); }
 Variant f_g;
 Variant get_g() const { return f_g; }
 void set_g(Variant value) { f_g = value; }
 static V c_Powers() { return lastbell::script("res://src/data/powers.gd"); }
 static V c_Actor() { return lastbell::script("res://src/game/actor.gd"); }
 Variant m__init(Variant l_game);
 Variant m_equip(Variant l_a, Variant l_ids, Variant l_levels);
 Variant m_ready_fraction(Variant l_a, Variant l_slot);
 Variant m_blocked_reason(Variant l_a, Variant l_slot);
 Variant m_use(Variant l_a, Variant l_slot, Variant l_direction = lastbell::get(lastbell::symbol("Vector3"), "ZERO"));
 Variant m_tick(Variant l_a, Variant l_delta);
 Variant m_clear(Variant l_a);
 Variant m_bot_think(Variant l_a, Variant l_delta);
 bool native_get(const StringName&,Variant&) const override;
 bool native_set(const StringName&,const Variant&) override;
 bool native_call(const StringName&,const std::vector<Variant>&,Variant&) override;
};
class LastBellPickups : public Node3D, public NativeAccess {
 GDCLASS(LastBellPickups, Node3D);
protected:
 static void _bind_methods();
public:
 LastBellPickups();
 ~LastBellPickups() { unregister_native(this); }
 Variant f_g;
 Variant get_g() const { return f_g; }
 void set_g(Variant value) { f_g = value; }
 Array f_checkpoints;
 Variant get_checkpoints() const { return f_checkpoints; }
 void set_checkpoints(Variant value) { f_checkpoints = static_cast<Array>(value); }
 Array f_coins;
 Variant get_coins() const { return f_coins; }
 void set_coins(Variant value) { f_coins = static_cast<Array>(value); }
 int64_t f_coin_count;
 Variant get_coin_count() const { return f_coin_count; }
 void set_coin_count(Variant value) { f_coin_count = static_cast<int64_t>(value); }
 Variant f__coin_mesh;
 Variant get__coin_mesh() const { return f__coin_mesh; }
 void set__coin_mesh(Variant value) { f__coin_mesh = value; }
 double f__group_timer;
 Variant get__group_timer() const { return f__group_timer; }
 void set__group_timer(Variant value) { f__group_timer = static_cast<double>(value); }
 double f__clock;
 Variant get__clock() const { return f__clock; }
 void set__clock(Variant value) { f__clock = static_cast<double>(value); }
 static V c_Actor() { return lastbell::script("res://src/game/actor.gd"); }
 static V c_Balance() { return lastbell::script("res://src/game/match_balance.gd"); }
 static V c_Powers() { return lastbell::script("res://src/data/powers.gd"); }
 static V c_UiKit() { return lastbell::script("res://src/ui/ui_kit.gd"); }
 static V c_COIN_REACH() { static V value = V(0.95); return value; }
 Variant m_reset(Variant l_count);
 Variant m_hide_all();
 Variant m_coins_near(Variant l_pos, Variant l_radius);
 Variant m_active_coins();
 Variant m_nearest_checkpoint(Variant l_pos);
 Variant m_update(Variant l_delta);
 Variant m__animate_checkpoints();
 Variant m__checkpoint_position();
 Variant m__update_checkpoints(Variant l_delta);
 Variant m__valid_coin_spot(Variant l_p);
 Variant m__spawn_group();
 Variant m__update_coins(Variant l_delta);
 Variant m__refresh_coin_mesh();
 bool native_get(const StringName&,Variant&) const override;
 bool native_set(const StringName&,const Variant&) override;
 bool native_call(const StringName&,const std::vector<Variant>&,Variant&) override;
};
class LastBellSimulation : public Node3D, public NativeAccess {
 GDCLASS(LastBellSimulation, Node3D);
protected:
 static void _bind_methods();
public:
 LastBellSimulation();
 ~LastBellSimulation() { unregister_native(this); }
 Ref<PhysicsRayQueryParameters3D> ray_query;
 Variant f_world;
 Variant get_world() const { return f_world; }
 void set_world(Variant value) { f_world = value; }
 Dictionary f_map_info;
 Variant get_map_info() const { return f_map_info; }
 void set_map_info(Variant value) { f_map_info = static_cast<Dictionary>(value); }
 String f_arena_id;
 Variant get_arena_id() const { return f_arena_id; }
 void set_arena_id(Variant value) { f_arena_id = static_cast<String>(value); }
 Variant f_arena_map;
 Variant get_arena_map() const { return f_arena_map; }
 void set_arena_map(Variant value) { f_arena_map = value; }
 bool f_arena_loading;
 Variant get_arena_loading() const { return f_arena_loading; }
 void set_arena_loading(Variant value) { f_arena_loading = static_cast<bool>(value); }
 Dictionary f_arena_timings;
 Variant get_arena_timings() const { return f_arena_timings; }
 void set_arena_timings(Variant value) { f_arena_timings = static_cast<Dictionary>(value); }
 Variant f_navigation;
 Variant get_navigation() const { return f_navigation; }
 void set_navigation(Variant value) { f_navigation = value; }
 Array f_actors;
 Variant get_actors() const { return f_actors; }
 void set_actors(Variant value) { f_actors = static_cast<Array>(value); }
 Variant f_player;
 Variant get_player() const { return f_player; }
 void set_player(Variant value) { f_player = value; }
 Variant f_match_state;
 Variant get_match_state() const { return f_match_state; }
 void set_match_state(Variant value) { f_match_state = value; }
 Variant f_rng;
 Variant get_rng() const { return f_rng; }
 void set_rng(Variant value) { f_rng = value; }
 Variant f_camera;
 Variant get_camera() const { return f_camera; }
 void set_camera(Variant value) { f_camera = value; }
 Variant f_cam;
 Variant get_cam() const { return f_cam; }
 void set_cam(Variant value) { f_cam = value; }
 Variant f_sky;
 Variant get_sky() const { return f_sky; }
 void set_sky(Variant value) { f_sky = value; }
 Variant f_props;
 Variant get_props() const { return f_props; }
 void set_props(Variant value) { f_props = value; }
 Variant f_details;
 Variant get_details() const { return f_details; }
 void set_details(Variant value) { f_details = value; }
 Variant f_fx;
 Variant get_fx() const { return f_fx; }
 void set_fx(Variant value) { f_fx = value; }
 Variant f_pickups;
 Variant get_pickups() const { return f_pickups; }
 void set_pickups(Variant value) { f_pickups = value; }
 Variant f_powers;
 Variant get_powers() const { return f_powers; }
 void set_powers(Variant value) { f_powers = value; }
 Variant f_hud;
 Variant get_hud() const { return f_hud; }
 void set_hud(Variant value) { f_hud = value; }
 Variant f_touch;
 Variant get_touch() const { return f_touch; }
 void set_touch(Variant value) { f_touch = value; }
 Variant f_menu;
 Variant get_menu() const { return f_menu; }
 void set_menu(Variant value) { f_menu = value; }
 Variant f_network;
 Variant get_network() const { return f_network; }
 void set_network(Variant value) { f_network = value; }
 Variant f_cloth_tex;
 Variant get_cloth_tex() const { return f_cloth_tex; }
 void set_cloth_tex(Variant value) { f_cloth_tex = value; }
 String f_mode_id;
 Variant get_mode_id() const { return f_mode_id; }
 void set_mode_id(Variant value) { f_mode_id = static_cast<String>(value); }
 Dictionary f_mode;
 Variant get_mode() const { return f_mode; }
 void set_mode(Variant value) { f_mode = static_cast<Dictionary>(value); }
 bool f_practice_mode;
 Variant get_practice_mode() const { return f_practice_mode; }
 void set_practice_mode(Variant value) { f_practice_mode = static_cast<bool>(value); }
 Array f_rules;
 Variant get_rules() const { return f_rules; }
 void set_rules(Variant value) { f_rules = static_cast<Array>(value); }
 Array f_rule_pool;
 Variant get_rule_pool() const { return f_rule_pool; }
 void set_rule_pool(Variant value) { f_rule_pool = static_cast<Array>(value); }
 double f_bell_timer;
 Variant get_bell_timer() const { return f_bell_timer; }
 void set_bell_timer(Variant value) { f_bell_timer = static_cast<double>(value); }
 int64_t f_bell_count;
 Variant get_bell_count() const { return f_bell_count; }
 void set_bell_count(Variant value) { f_bell_count = static_cast<int64_t>(value); }
 double f_round_clock;
 Variant get_round_clock() const { return f_round_clock; }
 void set_round_clock(Variant value) { f_round_clock = static_cast<double>(value); }
 double f_countdown;
 Variant get_countdown() const { return f_countdown; }
 void set_countdown(Variant value) { f_countdown = static_cast<double>(value); }
 bool f_red_light;
 Variant get_red_light() const { return f_red_light; }
 void set_red_light(Variant value) { f_red_light = static_cast<bool>(value); }
 double f_red_timer;
 Variant get_red_timer() const { return f_red_timer; }
 void set_red_timer(Variant value) { f_red_timer = static_cast<double>(value); }
 double f_red_grace;
 Variant get_red_grace() const { return f_red_grace; }
 void set_red_grace(Variant value) { f_red_grace = static_cast<double>(value); }
 bool f_amber_warned;
 Variant get_amber_warned() const { return f_amber_warned; }
 void set_amber_warned(Variant value) { f_amber_warned = static_cast<bool>(value); }
 double f_hazard_recovery;
 Variant get_hazard_recovery() const { return f_hazard_recovery; }
 void set_hazard_recovery(Variant value) { f_hazard_recovery = static_cast<double>(value); }
 bool f_preview_announced;
 Variant get_preview_announced() const { return f_preview_announced; }
 void set_preview_announced(Variant value) { f_preview_announced = static_cast<bool>(value); }
 String f_pending_rule;
 Variant get_pending_rule() const { return f_pending_rule; }
 void set_pending_rule(Variant value) { f_pending_rule = static_cast<String>(value); }
 String f_pending_remove;
 Variant get_pending_remove() const { return f_pending_remove; }
 void set_pending_remove(Variant value) { f_pending_remove = static_cast<String>(value); }
 double f_lava_level;
 Variant get_lava_level() const { return f_lava_level; }
 void set_lava_level(Variant value) { f_lava_level = static_cast<double>(value); }
 double f_darkness;
 Variant get_darkness() const { return f_darkness; }
 void set_darkness(Variant value) { f_darkness = static_cast<double>(value); }
 int64_t f_potato_holder;
 Variant get_potato_holder() const { return f_potato_holder; }
 void set_potato_holder(Variant value) { f_potato_holder = static_cast<int64_t>(value); }
 double f_potato_timer;
 Variant get_potato_timer() const { return f_potato_timer; }
 void set_potato_timer(Variant value) { f_potato_timer = static_cast<double>(value); }
 int64_t f_potato_last_tick;
 Variant get_potato_last_tick() const { return f_potato_last_tick; }
 void set_potato_last_tick(Variant value) { f_potato_last_tick = static_cast<int64_t>(value); }
 Dictionary f_it_ids;
 Variant get_it_ids() const { return f_it_ids; }
 void set_it_ids(Variant value) { f_it_ids = static_cast<Dictionary>(value); }
 double f_ring_radius;
 Variant get_ring_radius() const { return f_ring_radius; }
 void set_ring_radius(Variant value) { f_ring_radius = static_cast<double>(value); }
 Array f_checkpoint_spots;
 Variant get_checkpoint_spots() const { return f_checkpoint_spots; }
 void set_checkpoint_spots(Variant value) { f_checkpoint_spots = static_cast<Array>(value); }
 Array f_spawn_spots;
 Variant get_spawn_spots() const { return f_spawn_spots; }
 void set_spawn_spots(Variant value) { f_spawn_spots = static_cast<Array>(value); }
 Dictionary f_nearby_cells;
 Variant get_nearby_cells() const { return f_nearby_cells; }
 void set_nearby_cells(Variant value) { f_nearby_cells = static_cast<Dictionary>(value); }
 int64_t f_path_budget;
 Variant get_path_budget() const { return f_path_budget; }
 void set_path_budget(Variant value) { f_path_budget = static_cast<int64_t>(value); }
 int64_t f_spectator_id;
 Variant get_spectator_id() const { return f_spectator_id; }
 void set_spectator_id(Variant value) { f_spectator_id = static_cast<int64_t>(value); }
 Variant f_match_count;
 Variant get_match_count() const { return f_match_count; }
 void set_match_count(Variant value) { f_match_count = value; }
 int64_t f_match_seed;
 Variant get_match_seed() const { return f_match_seed; }
 void set_match_seed(Variant value) { f_match_seed = static_cast<int64_t>(value); }
 Dictionary f_roster;
 Variant get_roster() const { return f_roster; }
 void set_roster(Variant value) { f_roster = static_cast<Dictionary>(value); }
 int64_t f_snapshot_sequence;
 Variant get_snapshot_sequence() const { return f_snapshot_sequence; }
 void set_snapshot_sequence(Variant value) { f_snapshot_sequence = static_cast<int64_t>(value); }
 int64_t f_last_snapshot;
 Variant get_last_snapshot() const { return f_last_snapshot; }
 void set_last_snapshot(Variant value) { f_last_snapshot = static_cast<int64_t>(value); }
 double f_snapshot_timer;
 Variant get_snapshot_timer() const { return f_snapshot_timer; }
 void set_snapshot_timer(Variant value) { f_snapshot_timer = static_cast<double>(value); }
 bool f_arena_ready;
 Variant get_arena_ready() const { return f_arena_ready; }
 void set_arena_ready(Variant value) { f_arena_ready = static_cast<bool>(value); }
 Vector3 f_showcase_position;
 Variant get_showcase_position() const { return f_showcase_position; }
 void set_showcase_position(Variant value) { f_showcase_position = static_cast<Vector3>(value); }
 Variant f_showcase_yaw;
 Variant get_showcase_yaw() const { return f_showcase_yaw; }
 void set_showcase_yaw(Variant value) { f_showcase_yaw = value; }
 bool f_results_shown;
 Variant get_results_shown() const { return f_results_shown; }
 void set_results_shown(Variant value) { f_results_shown = static_cast<bool>(value); }
 Dictionary f__milestones_hit;
 Variant get__milestones_hit() const { return f__milestones_hit; }
 void set__milestones_hit(Variant value) { f__milestones_hit = static_cast<Dictionary>(value); }
 double f__heartbeat;
 Variant get__heartbeat() const { return f__heartbeat; }
 void set__heartbeat(Variant value) { f__heartbeat = static_cast<double>(value); }
 bool f__forward_plus;
 Variant get__forward_plus() const { return f__forward_plus; }
 void set__forward_plus(Variant value) { f__forward_plus = static_cast<bool>(value); }
 double f__render_scale;
 Variant get__render_scale() const { return f__render_scale; }
 void set__render_scale(Variant value) { f__render_scale = static_cast<double>(value); }
 double f__dyn_time;
 Variant get__dyn_time() const { return f__dyn_time; }
 void set__dyn_time(Variant value) { f__dyn_time = static_cast<double>(value); }
 int64_t f__dyn_frames;
 Variant get__dyn_frames() const { return f__dyn_frames; }
 void set__dyn_frames(Variant value) { f__dyn_frames = static_cast<int64_t>(value); }
 double f__menu_clock;
 Variant get__menu_clock() const { return f__menu_clock; }
 void set__menu_clock(Variant value) { f__menu_clock = static_cast<double>(value); }
 Array f__menu_runners;
 Variant get__menu_runners() const { return f__menu_runners; }
 void set__menu_runners(Variant value) { f__menu_runners = static_cast<Array>(value); }
 static V c_Tex() { return lastbell::script("res://src/world/voxel_textures.gd"); }
 static V c_Materials() { return lastbell::script("res://src/world/material_library.gd"); }
 static V c_ArenaArt() { return lastbell::script("res://src/world/arena_art.gd"); }
 static V c_ArenaProps() { return lastbell::script("res://src/world/arena_props.gd"); }
 static V c_SkyEnvironment() { return lastbell::script("res://src/world/sky_environment.gd"); }
 static V c_VoxelWorld() { return lastbell::script("res://src/world/voxel_world.gd"); }
 static V c_Arenas() { return lastbell::script("res://src/data/arenas.gd"); }
 static V c_Navigation() { return lastbell::script("res://src/world/schoolyard_navigation.gd"); }
 static V c_Avatar() { return lastbell::script("res://src/characters/blocky_avatar.gd"); }
 static V c_Actor() { return lastbell::script("res://src/game/actor.gd"); }
 static V c_MatchState() { return lastbell::script("res://src/game/match_state.gd"); }
 static V c_Balance() { return lastbell::script("res://src/game/match_balance.gd"); }
 static V c_BotBrain() { return lastbell::script("res://src/game/bot_brain.gd"); }
 static V c_PowerSystem() { return lastbell::script("res://src/game/power_system.gd"); }
 static V c_Pickups() { return lastbell::script("res://src/game/pickups.gd"); }
 static V c_CameraRig() { return lastbell::script("res://src/game/camera_rig.gd"); }
 static V c_Fx() { return lastbell::script("res://src/game/fx.gd"); }
 static V c_MatchNetwork() { return lastbell::script("res://src/net/match_network.gd"); }
 static V c_Snapshot() { return lastbell::script("res://src/net/snapshot.gd"); }
 static V c_Rules() { return lastbell::script("res://src/data/rules.gd"); }
 static V c_Modes() { return lastbell::script("res://src/data/modes.gd"); }
 static V c_Catalog() { return lastbell::script("res://src/data/catalog.gd"); }
 static V c_Powers() { return lastbell::script("res://src/data/powers.gd"); }
 static V c_UiKit() { return lastbell::script("res://src/ui/ui_kit.gd"); }
 static V c_Hud() { return lastbell::script("res://src/ui/hud.gd"); }
 static V c_TouchControls() { return lastbell::script("res://src/ui/touch_controls.gd"); }
 static V c_MenuController() { return lastbell::script("res://src/ui/menu_controller.gd"); }
 static V c_GRAVITY() { static V value = V(26.0); return value; }
 static V c_JUMP_VELOCITY() { static V value = V(9.4); return value; }
 static V c_RUN_SPEED() { static V value = V(7.2); return value; }
 static V c_MAX_MODIFIERS() { static V value = V(int64_t(3)); return value; }
 static V c_COUNTDOWN() { static V value = V(3.0); return value; }
 static V c_MILESTONES() { static V value = lastbell::array({V(int64_t(25)), V(int64_t(10)), V(int64_t(5)), V(int64_t(3)), V(int64_t(2))}); return value; }
 static V c_BOT_NAMES() { static V value = lastbell::array({V(String("MICA")), V(String("JUNO")), V(String("SKIP")), V(String("PIP")), V(String("ZARA")), V(String("TOBY")), V(String("NOVA")), V(String("REX")), V(String("LULU")), V(String("KAI")), V(String("MILO")), V(String("IVY")), V(String("BEAU")), V(String("ROSA")), V(String("FINN")), V(String("LEXI")), V(String("OTTO")), V(String("NINA")), V(String("JAX")), V(String("PENNY")), V(String("RAFI")), V(String("SUNNY")), V(String("BRUNO")), V(String("CLEO")), V(String("DEX")), V(String("GIGI")), V(String("HUGO")), V(String("INDIE")), V(String("KOJI")), V(String("LOLA")), V(String("MAX")), V(String("NELL")), V(String("OSCAR")), V(String("POPPY")), V(String("QUINN")), V(String("RUBY")), V(String("SAGE")), V(String("TEDDY")), V(String("UMA")), V(String("VIC")), V(String("WREN")), V(String("XANDER")), V(String("YUKI")), V(String("ZIGGY")), V(String("ARLO")), V(String("BIBI")), V(String("COCO")), V(String("DORA")), V(String("EMRY")), V(String("FRITZ"))}); return value; }
 Variant m_set_giant(Variant l_a, Variant l_on);
 Variant m_balance_time();
 Variant m__countdown_tick(Variant l_delta);
 Variant m__threat_audio(Variant l_delta);
 Variant m__update_actor(Variant l_a, Variant l_delta);
 Variant m__control_wish(Variant l_a, Variant l_delta);
 Variant m__player_wish(Variant l_a);
 Variant m_cam_forward();
 Variant m_camera_actor();
 Variant m_cycle_spectator(Variant l_direction);
 Variant m_is_it(Variant l_id);
 Variant m_it_actors();
 Variant m_is_frozen();
 Variant m_red_active();
 Variant m_lava_hot();
 Variant m__rebuild_nearby();
 Variant m_nearby(Variant l_position, Variant l_reach);
 Variant m_nearby_count(Variant l_position, Variant l_reach);
 Variant m_nearest_it(Variant l_a, Variant l_max_distance);
 Variant m_nearest_target(Variant l_a);
 Variant m_clear_line(Variant l_from, Variant l_to, Variant l_exclude = lastbell::array({}));
 Variant m_spawn_clear(Variant l_position);
 Variant m_attack(Variant l_a);
 Variant m__resolve_attack(Variant l_a);
 Variant m__aimed_target(Variant l_a, Variant l_reach, Variant l_forward, Variant l_passing);
 Variant m__clear_contact(Variant l_a, Variant l_b);
 Variant m__hit(Variant l_attacker, Variant l_victim);
 Variant m__set_it(Variant l_new_id, Variant l_from_id, Variant l_announce);
 Variant m__repair_roles();
 Variant m__rule_break(Variant l_a, Variant l_reason, Variant l_teleport);
 Variant m__teleport_safe(Variant l_a);
 Variant m__eliminate_actor(Variant l_a);
 Variant m_on_remote_elimination(Variant l_a);
 Variant m__check_milestones();
 Variant m_on_coin(Variant l_a, Variant l_value, Variant l_pos);
 Variant m_on_checkpoint(Variant l_a, Variant l_pos);
 Variant m_add_combo(Variant l_a, Variant l_amount);
 Variant m_ring_bell();
 Variant m__plan_next_rule();
 Variant m__deactivate_rule(Variant l_rule);
 Variant m__activate_rule(Variant l_rule);
 Variant m__update_rules(Variant l_delta);
 Variant m__shuffle_rules();
 Variant m__give_potato(Variant l_id, Variant l_from_id);
 Variant m_try_pass_potato(Variant l_a);
 Variant m__transfer_potato(Variant l_a, Variant l_target);
 Variant m__spawn_potato(Variant l_exclude_id = lastbell::unary("-", V(int64_t(1))));
 Variant m__update_potato(Variant l_delta);
 Variant m__update_props(Variant l_delta);
 Variant m_simulate_tick(Variant l_delta);
 Variant m_native_profile();
 bool native_get(const StringName&,Variant&) const override;
 bool native_set(const StringName&,const Variant&) override;
 bool native_call(const StringName&,const std::vector<Variant>&,Variant&) override;
};
class LastBellPowerSlot : public Control, public NativeAccess {
 GDCLASS(LastBellPowerSlot, Control);
protected:
 static void _bind_methods();
public:
 LastBellPowerSlot();
 ~LastBellPowerSlot() { unregister_native(this); }
 String f_power_id;
 Variant get_power_id() const { return f_power_id; }
 void set_power_id(Variant value) { f_power_id = static_cast<String>(value); }
 String f_key_text;
 Variant get_key_text() const { return f_key_text; }
 void set_key_text(Variant value) { f_key_text = static_cast<String>(value); }
 double f_fraction;
 Variant get_fraction() const { return f_fraction; }
 void set_fraction(Variant value) { f_fraction = static_cast<double>(value); }
 double f_active;
 Variant get_active() const { return f_active; }
 void set_active(Variant value) { f_active = static_cast<double>(value); }
 Variant f_tint;
 Variant get_tint() const { return f_tint; }
 void set_tint(Variant value) { f_tint = value; }
 double f_pressed_flash;
 Variant get_pressed_flash() const { return f_pressed_flash; }
 void set_pressed_flash(Variant value) { f_pressed_flash = static_cast<double>(value); }
 double f_denied_flash;
 Variant get_denied_flash() const { return f_denied_flash; }
 void set_denied_flash(Variant value) { f_denied_flash = static_cast<double>(value); }
 double f__ready_flash;
 Variant get__ready_flash() const { return f__ready_flash; }
 void set__ready_flash(Variant value) { f__ready_flash = static_cast<double>(value); }
 bool f__was_ready;
 Variant get__was_ready() const { return f__was_ready; }
 void set__was_ready(Variant value) { f__was_ready = static_cast<bool>(value); }
 Variant f__icon;
 Variant get__icon() const { return f__icon; }
 void set__icon(Variant value) { f__icon = value; }
 static V c_Icon() { return lastbell::script("res://src/ui/icon.gd"); }
 static V c_UiKit() { return lastbell::script("res://src/ui/ui_kit.gd"); }
 Variant m__init();
 Variant m_setup(Variant l_id, Variant l_key, Variant l_color);
 Variant m_set_state(Variant l_ready_fraction, Variant l_active_time);
 Variant m__process(Variant l_delta);
 Variant m__draw();
 bool native_get(const StringName&,Variant&) const override;
 bool native_set(const StringName&,const Variant&) override;
 bool native_call(const StringName&,const std::vector<Variant>&,Variant&) override; void _draw() override {m__draw();} void _process(double delta) override {m__process(V(delta));}
};
class LastBellCrosshair : public Control, public NativeAccess {
 GDCLASS(LastBellCrosshair, Control);
protected:
 static void _bind_methods();
public:
 LastBellCrosshair();
 ~LastBellCrosshair() { unregister_native(this); }
 Variant f_color;
 Variant get_color() const { return f_color; }
 void set_color(Variant value) { f_color = value; }
 double f_it_fraction;
 Variant get_it_fraction() const { return f_it_fraction; }
 void set_it_fraction(Variant value) { f_it_fraction = static_cast<double>(value); }
 Array f_chevrons;
 Variant get_chevrons() const { return f_chevrons; }
 void set_chevrons(Variant value) { f_chevrons = static_cast<Array>(value); }
 static V c_Icon() { return lastbell::script("res://src/ui/icon.gd"); }
 static V c_UiKit() { return lastbell::script("res://src/ui/ui_kit.gd"); }
 Variant m__init();
 Variant m__process(Variant l__delta);
 Variant m__draw();
 bool native_get(const StringName&,Variant&) const override;
 bool native_set(const StringName&,const Variant&) override;
 bool native_call(const StringName&,const std::vector<Variant>&,Variant&) override; void _draw() override {m__draw();} void _process(double delta) override {m__process(V(delta));}
};
class LastBellVignette : public Control, public NativeAccess {
 GDCLASS(LastBellVignette, Control);
protected:
 static void _bind_methods();
public:
 LastBellVignette();
 ~LastBellVignette() { unregister_native(this); }
 double f_it;
 Variant get_it() const { return f_it; }
 void set_it(Variant value) { f_it = static_cast<double>(value); }
 double f_red;
 Variant get_red() const { return f_red; }
 void set_red(Variant value) { f_red = static_cast<double>(value); }
 double f_amber;
 Variant get_amber() const { return f_amber; }
 void set_amber(Variant value) { f_amber = static_cast<double>(value); }
 double f_lava;
 Variant get_lava() const { return f_lava; }
 void set_lava(Variant value) { f_lava = static_cast<double>(value); }
 double f_ice;
 Variant get_ice() const { return f_ice; }
 void set_ice(Variant value) { f_ice = static_cast<double>(value); }
 double f_hurt;
 Variant get_hurt() const { return f_hurt; }
 void set_hurt(Variant value) { f_hurt = static_cast<double>(value); }
 double f_flash;
 Variant get_flash() const { return f_flash; }
 void set_flash(Variant value) { f_flash = static_cast<double>(value); }
 Variant f_flash_color;
 Variant get_flash_color() const { return f_flash_color; }
 void set_flash_color(Variant value) { f_flash_color = value; }
 double f__clock;
 Variant get__clock() const { return f__clock; }
 void set__clock(Variant value) { f__clock = static_cast<double>(value); }
 bool f__had_effect;
 Variant get__had_effect() const { return f__had_effect; }
 void set__had_effect(Variant value) { f__had_effect = static_cast<bool>(value); }
 static V c_Icon() { return lastbell::script("res://src/ui/icon.gd"); }
 static V c_UiKit() { return lastbell::script("res://src/ui/ui_kit.gd"); }
 Variant m__init();
 Variant m__process(Variant l_delta);
 Variant m__edges(Variant l_color, Variant l_width);
 Variant m__draw();
 bool native_get(const StringName&,Variant&) const override;
 bool native_set(const StringName&,const Variant&) override;
 bool native_call(const StringName&,const std::vector<Variant>&,Variant&) override; void _draw() override {m__draw();} void _process(double delta) override {m__process(V(delta));}
};
class LastBellTouchButton : public Control, public NativeAccess {
 GDCLASS(LastBellTouchButton, Control);
protected:
 static void _bind_methods();
public:
 LastBellTouchButton();
 ~LastBellTouchButton() { unregister_native(this); }
 String f_action;
 Variant get_action() const { return f_action; }
 void set_action(Variant value) { f_action = static_cast<String>(value); }
 String f_icon_kind;
 Variant get_icon_kind() const { return f_icon_kind; }
 void set_icon_kind(Variant value) { f_icon_kind = static_cast<String>(value); }
 Variant f_tint;
 Variant get_tint() const { return f_tint; }
 void set_tint(Variant value) { f_tint = value; }
 bool f_down;
 Variant get_down() const { return f_down; }
 void set_down(Variant value) { f_down = static_cast<bool>(value); }
 bool f_dimmed;
 Variant get_dimmed() const { return f_dimmed; }
 void set_dimmed(Variant value) { f_dimmed = static_cast<bool>(value); }
 Variant f__texture;
 Variant get__texture() const { return f__texture; }
 void set__texture(Variant value) { f__texture = value; }
 static V c_UiKit() { return lastbell::script("res://src/ui/ui_kit.gd"); }
 static V c_Widgets() { return lastbell::script("res://src/ui/widgets.gd"); }
 static V c_Icon() { return lastbell::script("res://src/ui/icon.gd"); }
 static V c_Powers() { return lastbell::script("res://src/data/powers.gd"); }
 Variant m_setup(Variant l_act, Variant l_kind, Variant l_color);
 Variant m__draw();
 bool native_get(const StringName&,Variant&) const override;
 bool native_set(const StringName&,const Variant&) override;
 bool native_call(const StringName&,const std::vector<Variant>&,Variant&) override; void _draw() override {m__draw();}
};
class LastBellStick : public Control, public NativeAccess {
 GDCLASS(LastBellStick, Control);
protected:
 static void _bind_methods();
public:
 LastBellStick();
 ~LastBellStick() { unregister_native(this); }
 Vector2 f_origin;
 Variant get_origin() const { return f_origin; }
 void set_origin(Variant value) { f_origin = static_cast<Vector2>(value); }
 Vector2 f_knob;
 Variant get_knob() const { return f_knob; }
 void set_knob(Variant value) { f_knob = static_cast<Vector2>(value); }
 bool f_active;
 Variant get_active() const { return f_active; }
 void set_active(Variant value) { f_active = static_cast<bool>(value); }
 double f_radius;
 Variant get_radius() const { return f_radius; }
 void set_radius(Variant value) { f_radius = static_cast<double>(value); }
 Vector2 f_rest;
 Variant get_rest() const { return f_rest; }
 void set_rest(Variant value) { f_rest = static_cast<Vector2>(value); }
 static V c_UiKit() { return lastbell::script("res://src/ui/ui_kit.gd"); }
 static V c_Widgets() { return lastbell::script("res://src/ui/widgets.gd"); }
 static V c_Icon() { return lastbell::script("res://src/ui/icon.gd"); }
 static V c_Powers() { return lastbell::script("res://src/data/powers.gd"); }
 Variant m__init();
 Variant m__draw();
 bool native_get(const StringName&,Variant&) const override;
 bool native_set(const StringName&,const Variant&) override;
 bool native_call(const StringName&,const std::vector<Variant>&,Variant&) override; void _draw() override {m__draw();}
};
}
