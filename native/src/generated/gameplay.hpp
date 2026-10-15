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
class LastBellArenaArt;Variant fast_arena_art_build(LastBellArenaArt*,Variant,Variant);Variant fast_arena_art__instance(LastBellArenaArt*,Variant,Variant,Variant,Variant,Variant);Variant fast_arena_art__flush(LastBellArenaArt*);
class LastBellMinimap;Variant fast_minimap_terrain(Variant,Variant);inline Variant fast_minimap_terrain_image(LastBellMinimap*,Variant w,Variant p){return fast_minimap_terrain(w,p);}
class LastBellActor : public RefCounted, public NativeAccess {
 GDCLASS(LastBellActor, RefCounted);
protected:
 static void _bind_methods();
public:
 LastBellActor();
 ~LastBellActor() { unregister_native(this); }
 int64_t f_id;
 Variant get_id() const { return f_id; }
 void set_id(Variant value) { f_id = static_cast<int64_t>(value);  }
 String f_display_name;
 Variant get_display_name() const { return f_display_name; }
 void set_display_name(Variant value) { f_display_name = static_cast<String>(value);  }
 bool f_is_player;
 Variant get_is_player() const { return f_is_player; }
 void set_is_player(Variant value) { f_is_player = static_cast<bool>(value);  }
 bool f_is_bot;
 Variant get_is_bot() const { return f_is_bot; }
 void set_is_bot(Variant value) { f_is_bot = static_cast<bool>(value);  }
 Variant f_body;
 Variant get_body() const { return f_body; }
 void set_body(Variant value) { f_body = value;  }
 Variant f_shape;
 Variant get_shape() const { return f_shape; }
 void set_shape(Variant value) { f_shape = value;  }
 Variant f_rig;
 Variant get_rig() const { return f_rig; }
 void set_rig(Variant value) { f_rig = value;  }
 Variant f_badge;
 Variant get_badge() const { return f_badge; }
 void set_badge(Variant value) { f_badge = value;  }
 Variant f_glow;
 Variant get_glow() const { return f_glow; }
 void set_glow(Variant value) { f_glow = value;  }
 Variant f_color;
 Variant get_color() const { return f_color; }
 void set_color(Variant value) { f_color = value;  }
 Dictionary f_look;
 Variant get_look() const { return f_look; }
 void set_look(Variant value) { f_look = static_cast<Dictionary>(value);  }
 Vector3 f_move_vel;
 Variant get_move_vel() const { return f_move_vel; }
 void set_move_vel(Variant value) { f_move_vel = static_cast<Vector3>(value);  }
 Vector3 f_knock;
 Variant get_knock() const { return f_knock; }
 void set_knock(Variant value) { f_knock = static_cast<Vector3>(value);  }
 double f_coyote;
 Variant get_coyote() const { return f_coyote; }
 void set_coyote(Variant value) { f_coyote = static_cast<double>(value);  }
 double f_jump_buffer;
 Variant get_jump_buffer() const { return f_jump_buffer; }
 void set_jump_buffer(Variant value) { f_jump_buffer = static_cast<double>(value);  }
 double f_footstep_time;
 Variant get_footstep_time() const { return f_footstep_time; }
 void set_footstep_time(Variant value) { f_footstep_time = static_cast<double>(value);  }
 double f_air_time;
 Variant get_air_time() const { return f_air_time; }
 void set_air_time(Variant value) { f_air_time = static_cast<double>(value);  }
 double f_mantle_cd;
 Variant get_mantle_cd() const { return f_mantle_cd; }
 void set_mantle_cd(Variant value) { f_mantle_cd = static_cast<double>(value);  }
 bool f_jump_held;
 Variant get_jump_held() const { return f_jump_held; }
 void set_jump_held(Variant value) { f_jump_held = static_cast<bool>(value);  }
 Vector3 f_spawn;
 Variant get_spawn() const { return f_spawn; }
 void set_spawn(Variant value) { f_spawn = static_cast<Vector3>(value);  }
 Vector3 f_last_safe;
 Variant get_last_safe() const { return f_last_safe; }
 void set_last_safe(Variant value) { f_last_safe = static_cast<Vector3>(value);  }
 Vector3 f_previous_position;
 Variant get_previous_position() const { return f_previous_position; }
 void set_previous_position(Variant value) { f_previous_position = static_cast<Vector3>(value);  }
 bool f_giant;
 Variant get_giant() const { return f_giant; }
 void set_giant(Variant value) { f_giant = static_cast<bool>(value);  }
 int64_t f_lives;
 Variant get_lives() const { return f_lives; }
 void set_lives(Variant value) { f_lives = static_cast<int64_t>(value);  }
 double f_hit_cd;
 Variant get_hit_cd() const { return f_hit_cd; }
 void set_hit_cd(Variant value) { f_hit_cd = static_cast<double>(value);  }
 double f_rule_cd;
 Variant get_rule_cd() const { return f_rule_cd; }
 void set_rule_cd(Variant value) { f_rule_cd = static_cast<double>(value);  }
 double f_stun;
 Variant get_stun() const { return f_stun; }
 void set_stun(Variant value) { f_stun = static_cast<double>(value);  }
 double f_protection;
 Variant get_protection() const { return f_protection; }
 void set_protection(Variant value) { f_protection = static_cast<double>(value);  }
 double f_impact_cd;
 Variant get_impact_cd() const { return f_impact_cd; }
 void set_impact_cd(Variant value) { f_impact_cd = static_cast<double>(value);  }
 double f_attack_windup;
 Variant get_attack_windup() const { return f_attack_windup; }
 void set_attack_windup(Variant value) { f_attack_windup = static_cast<double>(value);  }
 Vector3 f_attack_direction;
 Variant get_attack_direction() const { return f_attack_direction; }
 void set_attack_direction(Variant value) { f_attack_direction = static_cast<Vector3>(value);  }
 int64_t f_last_tagger;
 Variant get_last_tagger() const { return f_last_tagger; }
 void set_last_tagger(Variant value) { f_last_tagger = static_cast<int64_t>(value);  }
 double f_no_tag_back;
 Variant get_no_tag_back() const { return f_no_tag_back; }
 void set_no_tag_back(Variant value) { f_no_tag_back = static_cast<double>(value);  }
 double f_tag_timer;
 Variant get_tag_timer() const { return f_tag_timer; }
 void set_tag_timer(Variant value) { f_tag_timer = static_cast<double>(value);  }
 int64_t f_it_assignments;
 Variant get_it_assignments() const { return f_it_assignments; }
 void set_it_assignments(Variant value) { f_it_assignments = static_cast<int64_t>(value);  }
 int64_t f_last_it_round;
 Variant get_last_it_round() const { return f_last_it_round; }
 void set_last_it_round(Variant value) { f_last_it_round = static_cast<int64_t>(value);  }
 double f_last_tag_cost_at;
 Variant get_last_tag_cost_at() const { return f_last_tag_cost_at; }
 void set_last_tag_cost_at(Variant value) { f_last_tag_cost_at = static_cast<double>(value);  }
 String f_last_penalty;
 Variant get_last_penalty() const { return f_last_penalty; }
 void set_last_penalty(Variant value) { f_last_penalty = static_cast<String>(value);  }
 bool f_opening_claimed;
 Variant get_opening_claimed() const { return f_opening_claimed; }
 void set_opening_claimed(Variant value) { f_opening_claimed = static_cast<bool>(value);  }
 bool f_elimination_recorded;
 Variant get_elimination_recorded() const { return f_elimination_recorded; }
 void set_elimination_recorded(Variant value) { f_elimination_recorded = static_cast<bool>(value);  }
 int64_t f_tag_rounds;
 Variant get_tag_rounds() const { return f_tag_rounds; }
 void set_tag_rounds(Variant value) { f_tag_rounds = static_cast<int64_t>(value);  }
 double f_pass_cd;
 Variant get_pass_cd() const { return f_pass_cd; }
 void set_pass_cd(Variant value) { f_pass_cd = static_cast<double>(value);  }
 int64_t f_last_passer;
 Variant get_last_passer() const { return f_last_passer; }
 void set_last_passer(Variant value) { f_last_passer = static_cast<int64_t>(value);  }
 double f_pass_back_cd;
 Variant get_pass_back_cd() const { return f_pass_back_cd; }
 void set_pass_back_cd(Variant value) { f_pass_back_cd = static_cast<double>(value);  }
 double f_red_reaction;
 Variant get_red_reaction() const { return f_red_reaction; }
 void set_red_reaction(Variant value) { f_red_reaction = static_cast<double>(value);  }
 bool f_red_penalized;
 Variant get_red_penalized() const { return f_red_penalized; }
 void set_red_penalized(Variant value) { f_red_penalized = static_cast<bool>(value);  }
 double f_outside_time;
 Variant get_outside_time() const { return f_outside_time; }
 void set_outside_time(Variant value) { f_outside_time = static_cast<double>(value);  }
 double f_checkpoint_cd;
 Variant get_checkpoint_cd() const { return f_checkpoint_cd; }
 void set_checkpoint_cd(Variant value) { f_checkpoint_cd = static_cast<double>(value);  }
 Array f_powers;
 Variant get_powers() const { return f_powers; }
 void set_powers(Variant value) { f_powers = static_cast<Array>(value);  }
 Array f_power_levels;
 Variant get_power_levels() const { return f_power_levels; }
 void set_power_levels(Variant value) { f_power_levels = static_cast<Array>(value);  }
 Array f_power_cd;
 Variant get_power_cd() const { return f_power_cd; }
 void set_power_cd(Variant value) { f_power_cd = static_cast<Array>(value);  }
 double f_dash_t;
 Variant get_dash_t() const { return f_dash_t; }
 void set_dash_t(Variant value) { f_dash_t = static_cast<double>(value);  }
 double f_shield_t;
 Variant get_shield_t() const { return f_shield_t; }
 void set_shield_t(Variant value) { f_shield_t = static_cast<double>(value);  }
 double f_magnet_t;
 Variant get_magnet_t() const { return f_magnet_t; }
 void set_magnet_t(Variant value) { f_magnet_t = static_cast<double>(value);  }
 double f_sneak_t;
 Variant get_sneak_t() const { return f_sneak_t; }
 void set_sneak_t(Variant value) { f_sneak_t = static_cast<double>(value);  }
 double f_power_think;
 Variant get_power_think() const { return f_power_think; }
 void set_power_think(Variant value) { f_power_think = static_cast<double>(value);  }
 int64_t f_coins;
 Variant get_coins() const { return f_coins; }
 void set_coins(Variant value) { f_coins = static_cast<int64_t>(value);  }
 int64_t f_tags;
 Variant get_tags() const { return f_tags; }
 void set_tags(Variant value) { f_tags = static_cast<int64_t>(value);  }
 int64_t f_checkpoints;
 Variant get_checkpoints() const { return f_checkpoints; }
 void set_checkpoints(Variant value) { f_checkpoints = static_cast<int64_t>(value);  }
 int64_t f_powers_used;
 Variant get_powers_used() const { return f_powers_used; }
 void set_powers_used(Variant value) { f_powers_used = static_cast<int64_t>(value);  }
 int64_t f_potato_passes;
 Variant get_potato_passes() const { return f_potato_passes; }
 void set_potato_passes(Variant value) { f_potato_passes = static_cast<int64_t>(value);  }
 int64_t f_red_survived;
 Variant get_red_survived() const { return f_red_survived; }
 void set_red_survived(Variant value) { f_red_survived = static_cast<int64_t>(value);  }
 int64_t f_combo;
 Variant get_combo() const { return f_combo; }
 void set_combo(Variant value) { f_combo = static_cast<int64_t>(value);  }
 double f_combo_t;
 Variant get_combo_t() const { return f_combo_t; }
 void set_combo_t(Variant value) { f_combo_t = static_cast<double>(value);  }
 int64_t f_combo_max;
 Variant get_combo_max() const { return f_combo_max; }
 void set_combo_max(Variant value) { f_combo_max = static_cast<int64_t>(value);  }
 Vector3 f_ai_target;
 Variant get_ai_target() const { return f_ai_target; }
 void set_ai_target(Variant value) { f_ai_target = static_cast<Vector3>(value);  }
 double f_ai_timer;
 Variant get_ai_timer() const { return f_ai_timer; }
 void set_ai_timer(Variant value) { f_ai_timer = static_cast<double>(value);  }
 double f_think_timer;
 Variant get_think_timer() const { return f_think_timer; }
 void set_think_timer(Variant value) { f_think_timer = static_cast<double>(value);  }
 PackedVector3Array f_path;
 Variant get_path() const { return f_path; }
 void set_path(Variant value) { f_path = static_cast<PackedVector3Array>(value);  }
 int64_t f_path_index;
 Variant get_path_index() const { return f_path_index; }
 void set_path_index(Variant value) { f_path_index = static_cast<int64_t>(value);  }
 double f_repath;
 Variant get_repath() const { return f_repath; }
 void set_repath(Variant value) { f_repath = static_cast<double>(value);  }
 double f_stuck;
 Variant get_stuck() const { return f_stuck; }
 void set_stuck(Variant value) { f_stuck = static_cast<double>(value);  }
 double f_direct_timer;
 Variant get_direct_timer() const { return f_direct_timer; }
 void set_direct_timer(Variant value) { f_direct_timer = static_cast<double>(value);  }
 bool f_direct_clear;
 Variant get_direct_clear() const { return f_direct_clear; }
 void set_direct_clear(Variant value) { f_direct_clear = static_cast<bool>(value);  }
 Vector3 f_direct_goal;
 Variant get_direct_goal() const { return f_direct_goal; }
 void set_direct_goal(Variant value) { f_direct_goal = static_cast<Vector3>(value);  }
 double f_skill;
 Variant get_skill() const { return f_skill; }
 void set_skill(Variant value) { f_skill = static_cast<double>(value);  }
 int64_t f_peer_id;
 Variant get_peer_id() const { return f_peer_id; }
 void set_peer_id(Variant value) { f_peer_id = static_cast<int64_t>(value);  }
 double f_control_yaw;
 Variant get_control_yaw() const { return f_control_yaw; }
 void set_control_yaw(Variant value) { f_control_yaw = static_cast<double>(value);  }
 double f_control_pitch;
 Variant get_control_pitch() const { return f_control_pitch; }
 void set_control_pitch(Variant value) { f_control_pitch = static_cast<double>(value);  }
 bool f_control_jump_held;
 Variant get_control_jump_held() const { return f_control_jump_held; }
 void set_control_jump_held(Variant value) { f_control_jump_held = static_cast<bool>(value);  }
 Vector3 f_network_position;
 Variant get_network_position() const { return f_network_position; }
 void set_network_position(Variant value) { f_network_position = static_cast<Vector3>(value);  }
 double f_network_yaw;
 Variant get_network_yaw() const { return f_network_yaw; }
 void set_network_yaw(Variant value) { f_network_yaw = static_cast<double>(value);  }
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
 void set_phase(Variant value) { f_phase = value;  }
 Variant f_duration;
 Variant get_duration() const { return f_duration; }
 void set_duration(Variant value) { f_duration = value;  }
 double f_elapsed;
 Variant get_elapsed() const { return f_elapsed; }
 void set_elapsed(Variant value) { f_elapsed = static_cast<double>(value);  }
 bool f_sudden_death;
 Variant get_sudden_death() const { return f_sudden_death; }
 void set_sudden_death(Variant value) { f_sudden_death = static_cast<bool>(value);  }
 Array f_scores;
 Variant get_scores() const { return f_scores; }
 void set_scores(Variant value) { f_scores = static_cast<Array>(value);  }
 Array f_mistakes;
 Variant get_mistakes() const { return f_mistakes; }
 void set_mistakes(Variant value) { f_mistakes = static_cast<Array>(value);  }
 Array f_checkpoints;
 Variant get_checkpoints() const { return f_checkpoints; }
 void set_checkpoints(Variant value) { f_checkpoints = static_cast<Array>(value);  }
 Array f_alive;
 Variant get_alive() const { return f_alive; }
 void set_alive(Variant value) { f_alive = static_cast<Array>(value);  }
 Array f_eliminated_at;
 Variant get_eliminated_at() const { return f_eliminated_at; }
 void set_eliminated_at(Variant value) { f_eliminated_at = static_cast<Array>(value);  }
 Array f_elimination_order;
 Variant get_elimination_order() const { return f_elimination_order; }
 void set_elimination_order(Variant value) { f_elimination_order = static_cast<Array>(value);  }
 static V c_Phase() { static V value = lastbell::dictionary({{V(String::utf8("READY")), V(int64_t(0))}, {V(String::utf8("PLAYING")), V(int64_t(1))}, {V(String::utf8("PAUSED")), V(int64_t(2))}, {V(String::utf8("FINISHED")), V(int64_t(3))}}); return value; }
 static V c_MAX_PLAYERS() { static V value = V(int64_t(50)); return value; }
 static V c_DURATION() { static V value = V(600.0); return value; }
 static V c_START_POINTS() { static V value = V(int64_t(15)); return value; }
 static V c_MAX_POINTS() { static V value = V(int64_t(15)); return value; }
 static V c_CHECKPOINT_POINTS() { static V value = V(int64_t(3)); return value; }
 static V c_PENALTY() { static V value = V(int64_t(1)); return value; }
 Variant m_start(Variant l_count, Variant l_match_duration = c_DURATION());
 Variant m_tick(Variant l_delta);
 Variant m_remaining();
 Variant m_pause();
 Variant m_resume();
 Variant m_is_alive(Variant l_id);
 Variant m_alive_count();
 Variant m_is_full(Variant l_id);
 Variant m_collect_checkpoint(Variant l_id, Variant l_allow_full = V(false));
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
 void set_graph(Variant value) { f_graph = value;  }
 Variant f_giant_graph;
 Variant get_giant_graph() const { return f_giant_graph; }
 void set_giant_graph(Variant value) { f_giant_graph = value;  }
 Dictionary f_cells;
 Variant get_cells() const { return f_cells; }
 void set_cells(Variant value) { f_cells = static_cast<Dictionary>(value);  }
 bool f__lava;
 Variant get__lava() const { return f__lava; }
 void set__lava(Variant value) { f__lava = static_cast<bool>(value);  }
 Dictionary f__safe_buckets;
 Variant get__safe_buckets() const { return f__safe_buckets; }
 void set__safe_buckets(Variant value) { f__safe_buckets = static_cast<Dictionary>(value);  }
 PackedByteArray f__room;
 Variant get__room() const { return f__room; }
 void set__room(Variant value) { f__room = static_cast<PackedByteArray>(value);  }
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
 void set_g(Variant value) { f_g = value;  }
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
 void set_g(Variant value) { f_g = value;  }
 Array f_checkpoints;
 Variant get_checkpoints() const { return f_checkpoints; }
 void set_checkpoints(Variant value) { f_checkpoints = static_cast<Array>(value);  }
 Array f_coins;
 Variant get_coins() const { return f_coins; }
 void set_coins(Variant value) { f_coins = static_cast<Array>(value);  }
 int64_t f_coin_count;
 Variant get_coin_count() const { return f_coin_count; }
 void set_coin_count(Variant value) { f_coin_count = static_cast<int64_t>(value);  }
 Variant f__coin_mesh;
 Variant get__coin_mesh() const { return f__coin_mesh; }
 void set__coin_mesh(Variant value) { f__coin_mesh = value;  }
 double f__group_timer;
 Variant get__group_timer() const { return f__group_timer; }
 void set__group_timer(Variant value) { f__group_timer = static_cast<double>(value);  }
 double f__clock;
 Variant get__clock() const { return f__clock; }
 void set__clock(Variant value) { f__clock = static_cast<double>(value);  }
 static V c_Actor() { return lastbell::script("res://src/game/actor.gd"); }
 static V c_Balance() { return lastbell::script("res://src/game/match_balance.gd"); }
 static V c_Powers() { return lastbell::script("res://src/data/powers.gd"); }
 static V c_UiKit() { return lastbell::script("res://src/ui/ui_kit.gd"); }
 static V c_GEM_SHADER() { static V value = V(String::utf8("\nshader_type spatial;\nrender_mode shadows_disabled, cull_back;\nuniform vec4 tint : source_color = vec4(0.36, 0.9, 1.0, 1.0);\nvoid fragment() {\n\tfloat rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);\n\tALBEDO = tint.rgb * 0.55;\n\tEMISSION = tint.rgb * (0.9 + rim * 2.8 + 0.35 * sin(TIME * 4.0));\n\tROUGHNESS = 0.08;\n\tSPECULAR = 0.9;\n\tALPHA = 0.72 + rim * 0.28;\n}\n")); return value; }
 static V c_BEAM_SHADER() { static V value = V(String::utf8("\nshader_type spatial;\nrender_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;\nuniform vec4 tint : source_color = vec4(0.36, 0.9, 1.0, 1.0);\nvoid fragment() {\n\tfloat fade = pow(1.0 - UV.y, 2.0) * (0.55 + 0.45 * sin(TIME * 3.0 + UV.y * 8.0));\n\tfloat side = 1.0 - abs(UV.x * 2.0 - 1.0);\n\tALBEDO = tint.rgb * fade * side * 0.55;\n}\n")); return value; }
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
 void set_world(Variant value) { f_world = value;  }
 Dictionary f_map_info;
 Variant get_map_info() const { return f_map_info; }
 void set_map_info(Variant value) { f_map_info = static_cast<Dictionary>(value);  }
 String f_arena_id;
 Variant get_arena_id() const { return f_arena_id; }
 void set_arena_id(Variant value) { f_arena_id = static_cast<String>(value);  }
 Variant f_arena_map;
 Variant get_arena_map() const { return f_arena_map; }
 void set_arena_map(Variant value) { f_arena_map = value;  }
 bool f_arena_loading;
 Variant get_arena_loading() const { return f_arena_loading; }
 void set_arena_loading(Variant value) { f_arena_loading = static_cast<bool>(value);  }
 Dictionary f_arena_timings;
 Variant get_arena_timings() const { return f_arena_timings; }
 void set_arena_timings(Variant value) { f_arena_timings = static_cast<Dictionary>(value);  }
 Variant f_navigation;
 Variant get_navigation() const { return f_navigation; }
 void set_navigation(Variant value) { f_navigation = value;  }
 Array f_actors;
 Variant get_actors() const { return f_actors; }
 void set_actors(Variant value) { f_actors = static_cast<Array>(value);  }
 Variant f_player;
 Variant get_player() const { return f_player; }
 void set_player(Variant value) { f_player = value;  }
 Variant f_match_state;
 Variant get_match_state() const { return f_match_state; }
 void set_match_state(Variant value) { f_match_state = value;  }
 Variant f_rng;
 Variant get_rng() const { return f_rng; }
 void set_rng(Variant value) { f_rng = value;  }
 Variant f_camera;
 Variant get_camera() const { return f_camera; }
 void set_camera(Variant value) { f_camera = value;  }
 Variant f_cam;
 Variant get_cam() const { return f_cam; }
 void set_cam(Variant value) { f_cam = value;  }
 Variant f_sky;
 Variant get_sky() const { return f_sky; }
 void set_sky(Variant value) { f_sky = value;  }
 Variant f_props;
 Variant get_props() const { return f_props; }
 void set_props(Variant value) { f_props = value;  }
 Variant f_details;
 Variant get_details() const { return f_details; }
 void set_details(Variant value) { f_details = value;  }
 Variant f_fx;
 Variant get_fx() const { return f_fx; }
 void set_fx(Variant value) { f_fx = value;  }
 Variant f_pickups;
 Variant get_pickups() const { return f_pickups; }
 void set_pickups(Variant value) { f_pickups = value;  }
 Variant f_powers;
 Variant get_powers() const { return f_powers; }
 void set_powers(Variant value) { f_powers = value;  }
 Variant f_hud;
 Variant get_hud() const { return f_hud; }
 void set_hud(Variant value) { f_hud = value;  }
 Variant f_touch;
 Variant get_touch() const { return f_touch; }
 void set_touch(Variant value) { f_touch = value;  }
 Variant f_menu;
 Variant get_menu() const { return f_menu; }
 void set_menu(Variant value) { f_menu = value;  }
 Variant f_network;
 Variant get_network() const { return f_network; }
 void set_network(Variant value) { f_network = value;  }
 Variant f_cloth_tex;
 Variant get_cloth_tex() const { return f_cloth_tex; }
 void set_cloth_tex(Variant value) { f_cloth_tex = value;  }
 String f_mode_id;
 Variant get_mode_id() const { return f_mode_id; }
 void set_mode_id(Variant value) { f_mode_id = static_cast<String>(value);  }
 Dictionary f_mode;
 Variant get_mode() const { return f_mode; }
 void set_mode(Variant value) { f_mode = static_cast<Dictionary>(value);  }
 bool f_practice_mode;
 Variant get_practice_mode() const { return f_practice_mode; }
 void set_practice_mode(Variant value) { f_practice_mode = static_cast<bool>(value);  }
 Array f_rules;
 Variant get_rules() const { return f_rules; }
 void set_rules(Variant value) { f_rules = static_cast<Array>(value);  }
 Array f_rule_pool;
 Variant get_rule_pool() const { return f_rule_pool; }
 void set_rule_pool(Variant value) { f_rule_pool = static_cast<Array>(value);  }
 double f_bell_timer;
 Variant get_bell_timer() const { return f_bell_timer; }
 void set_bell_timer(Variant value) { f_bell_timer = static_cast<double>(value);  }
 int64_t f_bell_count;
 Variant get_bell_count() const { return f_bell_count; }
 void set_bell_count(Variant value) { f_bell_count = static_cast<int64_t>(value);  }
 double f_round_clock;
 Variant get_round_clock() const { return f_round_clock; }
 void set_round_clock(Variant value) { f_round_clock = static_cast<double>(value);  }
 double f_countdown;
 Variant get_countdown() const { return f_countdown; }
 void set_countdown(Variant value) { f_countdown = static_cast<double>(value);  }
 bool f_red_light;
 Variant get_red_light() const { return f_red_light; }
 void set_red_light(Variant value) { f_red_light = static_cast<bool>(value);  }
 double f_red_timer;
 Variant get_red_timer() const { return f_red_timer; }
 void set_red_timer(Variant value) { f_red_timer = static_cast<double>(value);  }
 double f_red_grace;
 Variant get_red_grace() const { return f_red_grace; }
 void set_red_grace(Variant value) { f_red_grace = static_cast<double>(value);  }
 bool f_amber_warned;
 Variant get_amber_warned() const { return f_amber_warned; }
 void set_amber_warned(Variant value) { f_amber_warned = static_cast<bool>(value);  }
 double f_hazard_recovery;
 Variant get_hazard_recovery() const { return f_hazard_recovery; }
 void set_hazard_recovery(Variant value) { f_hazard_recovery = static_cast<double>(value);  }
 bool f_preview_announced;
 Variant get_preview_announced() const { return f_preview_announced; }
 void set_preview_announced(Variant value) { f_preview_announced = static_cast<bool>(value);  }
 double f__music_clock;
 Variant get__music_clock() const { return f__music_clock; }
 void set__music_clock(Variant value) { f__music_clock = static_cast<double>(value);  }
 String f_pending_rule;
 Variant get_pending_rule() const { return f_pending_rule; }
 void set_pending_rule(Variant value) { f_pending_rule = static_cast<String>(value);  }
 String f_pending_remove;
 Variant get_pending_remove() const { return f_pending_remove; }
 void set_pending_remove(Variant value) { f_pending_remove = static_cast<String>(value);  }
 double f_lava_level;
 Variant get_lava_level() const { return f_lava_level; }
 void set_lava_level(Variant value) { f_lava_level = static_cast<double>(value);  }
 double f_darkness;
 Variant get_darkness() const { return f_darkness; }
 void set_darkness(Variant value) { f_darkness = static_cast<double>(value);  }
 int64_t f_potato_holder;
 Variant get_potato_holder() const { return f_potato_holder; }
 void set_potato_holder(Variant value) { f_potato_holder = static_cast<int64_t>(value);  }
 double f_potato_timer;
 Variant get_potato_timer() const { return f_potato_timer; }
 void set_potato_timer(Variant value) { f_potato_timer = static_cast<double>(value);  }
 int64_t f_potato_last_tick;
 Variant get_potato_last_tick() const { return f_potato_last_tick; }
 void set_potato_last_tick(Variant value) { f_potato_last_tick = static_cast<int64_t>(value);  }
 Dictionary f_it_ids;
 Variant get_it_ids() const { return f_it_ids; }
 void set_it_ids(Variant value) { f_it_ids = static_cast<Dictionary>(value);  }
 double f_tag_round_timer;
 Variant get_tag_round_timer() const { return f_tag_round_timer; }
 void set_tag_round_timer(Variant value) { f_tag_round_timer = static_cast<double>(value);  }
 double f_tag_break;
 Variant get_tag_break() const { return f_tag_break; }
 void set_tag_break(Variant value) { f_tag_break = static_cast<double>(value);  }
 int64_t f_tag_round;
 Variant get_tag_round() const { return f_tag_round; }
 void set_tag_round(Variant value) { f_tag_round = static_cast<int64_t>(value);  }
 int64_t f_prize_pool;
 Variant get_prize_pool() const { return f_prize_pool; }
 void set_prize_pool(Variant value) { f_prize_pool = static_cast<int64_t>(value);  }
 int64_t f_rounds_survived;
 Variant get_rounds_survived() const { return f_rounds_survived; }
 void set_rounds_survived(Variant value) { f_rounds_survived = static_cast<int64_t>(value);  }
 double f_ring_radius;
 Variant get_ring_radius() const { return f_ring_radius; }
 void set_ring_radius(Variant value) { f_ring_radius = static_cast<double>(value);  }
 Array f_checkpoint_spots;
 Variant get_checkpoint_spots() const { return f_checkpoint_spots; }
 void set_checkpoint_spots(Variant value) { f_checkpoint_spots = static_cast<Array>(value);  }
 Array f_spawn_spots;
 Variant get_spawn_spots() const { return f_spawn_spots; }
 void set_spawn_spots(Variant value) { f_spawn_spots = static_cast<Array>(value);  }
 Dictionary f_nearby_cells;
 Variant get_nearby_cells() const { return f_nearby_cells; }
 void set_nearby_cells(Variant value) { f_nearby_cells = static_cast<Dictionary>(value);  }
 int64_t f_path_budget;
 Variant get_path_budget() const { return f_path_budget; }
 void set_path_budget(Variant value) { f_path_budget = static_cast<int64_t>(value);  }
 int64_t f_spectator_id;
 Variant get_spectator_id() const { return f_spectator_id; }
 void set_spectator_id(Variant value) { f_spectator_id = static_cast<int64_t>(value);  }
 Variant f_match_count;
 Variant get_match_count() const { return f_match_count; }
 void set_match_count(Variant value) { f_match_count = value;  }
 int64_t f_match_seed;
 Variant get_match_seed() const { return f_match_seed; }
 void set_match_seed(Variant value) { f_match_seed = static_cast<int64_t>(value);  }
 Dictionary f_roster;
 Variant get_roster() const { return f_roster; }
 void set_roster(Variant value) { f_roster = static_cast<Dictionary>(value);  }
 int64_t f_snapshot_sequence;
 Variant get_snapshot_sequence() const { return f_snapshot_sequence; }
 void set_snapshot_sequence(Variant value) { f_snapshot_sequence = static_cast<int64_t>(value);  }
 int64_t f_last_snapshot;
 Variant get_last_snapshot() const { return f_last_snapshot; }
 void set_last_snapshot(Variant value) { f_last_snapshot = static_cast<int64_t>(value);  }
 double f_snapshot_timer;
 Variant get_snapshot_timer() const { return f_snapshot_timer; }
 void set_snapshot_timer(Variant value) { f_snapshot_timer = static_cast<double>(value);  }
 bool f_arena_ready;
 Variant get_arena_ready() const { return f_arena_ready; }
 void set_arena_ready(Variant value) { f_arena_ready = static_cast<bool>(value);  }
 Vector3 f_showcase_position;
 Variant get_showcase_position() const { return f_showcase_position; }
 void set_showcase_position(Variant value) { f_showcase_position = static_cast<Vector3>(value);  }
 Variant f_showcase_yaw;
 Variant get_showcase_yaw() const { return f_showcase_yaw; }
 void set_showcase_yaw(Variant value) { f_showcase_yaw = value;  }
 bool f_results_shown;
 Variant get_results_shown() const { return f_results_shown; }
 void set_results_shown(Variant value) { f_results_shown = static_cast<bool>(value);  }
 Dictionary f__milestones_hit;
 Variant get__milestones_hit() const { return f__milestones_hit; }
 void set__milestones_hit(Variant value) { f__milestones_hit = static_cast<Dictionary>(value);  }
 double f__heartbeat;
 Variant get__heartbeat() const { return f__heartbeat; }
 void set__heartbeat(Variant value) { f__heartbeat = static_cast<double>(value);  }
 bool f__forward_plus;
 Variant get__forward_plus() const { return f__forward_plus; }
 void set__forward_plus(Variant value) { f__forward_plus = static_cast<bool>(value);  }
 double f__render_scale;
 Variant get__render_scale() const { return f__render_scale; }
 void set__render_scale(Variant value) { f__render_scale = static_cast<double>(value);  }
 double f__dyn_time;
 Variant get__dyn_time() const { return f__dyn_time; }
 void set__dyn_time(Variant value) { f__dyn_time = static_cast<double>(value);  }
 int64_t f__dyn_frames;
 Variant get__dyn_frames() const { return f__dyn_frames; }
 void set__dyn_frames(Variant value) { f__dyn_frames = static_cast<int64_t>(value);  }
 double f__menu_clock;
 Variant get__menu_clock() const { return f__menu_clock; }
 void set__menu_clock(Variant value) { f__menu_clock = static_cast<double>(value);  }
 Array f__menu_runners;
 Variant get__menu_runners() const { return f__menu_runners; }
 void set__menu_runners(Variant value) { f__menu_runners = static_cast<Array>(value);  }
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
 static V c_BOT_NAMES() { static V value = lastbell::array({V(String::utf8("MICA")), V(String::utf8("JUNO")), V(String::utf8("SKIP")), V(String::utf8("PIP")), V(String::utf8("ZARA")), V(String::utf8("TOBY")), V(String::utf8("NOVA")), V(String::utf8("REX")), V(String::utf8("LULU")), V(String::utf8("KAI")), V(String::utf8("MILO")), V(String::utf8("IVY")), V(String::utf8("BEAU")), V(String::utf8("ROSA")), V(String::utf8("FINN")), V(String::utf8("LEXI")), V(String::utf8("OTTO")), V(String::utf8("NINA")), V(String::utf8("JAX")), V(String::utf8("PENNY")), V(String::utf8("RAFI")), V(String::utf8("SUNNY")), V(String::utf8("BRUNO")), V(String::utf8("CLEO")), V(String::utf8("DEX")), V(String::utf8("GIGI")), V(String::utf8("HUGO")), V(String::utf8("INDIE")), V(String::utf8("KOJI")), V(String::utf8("LOLA")), V(String::utf8("MAX")), V(String::utf8("NELL")), V(String::utf8("OSCAR")), V(String::utf8("POPPY")), V(String::utf8("QUINN")), V(String::utf8("RUBY")), V(String::utf8("SAGE")), V(String::utf8("TEDDY")), V(String::utf8("UMA")), V(String::utf8("VIC")), V(String::utf8("WREN")), V(String::utf8("XANDER")), V(String::utf8("YUKI")), V(String::utf8("ZIGGY")), V(String::utf8("ARLO")), V(String::utf8("BIBI")), V(String::utf8("COCO")), V(String::utf8("DORA")), V(String::utf8("EMRY")), V(String::utf8("FRITZ"))}); return value; }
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
 Variant m_player_number(Variant l_a);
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
 Variant m__start_tag_round();
 Variant m__update_tag_round(Variant l_delta);
 Variant m__rule_break(Variant l_a, Variant l_reason, Variant l_teleport);
 Variant m__teleport_safe(Variant l_a);
 Variant m__eliminate_actor(Variant l_a);
 Variant m_on_remote_elimination(Variant l_a);
 Variant m__check_milestones();
 Variant m_on_coin(Variant l_a, Variant l_value, Variant l_pos);
 Variant m_opening_goal_available(Variant l_a);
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
 void set_power_id(Variant value) { f_power_id = static_cast<String>(value);  }
 String f_key_text;
 Variant get_key_text() const { return f_key_text; }
 void set_key_text(Variant value) { f_key_text = static_cast<String>(value);  }
 double f_fraction;
 Variant get_fraction() const { return f_fraction; }
 void set_fraction(Variant value) { f_fraction = static_cast<double>(value);  }
 double f_active;
 Variant get_active() const { return f_active; }
 void set_active(Variant value) { f_active = static_cast<double>(value);  }
 Variant f_tint;
 Variant get_tint() const { return f_tint; }
 void set_tint(Variant value) { f_tint = value;  }
 double f_pressed_flash;
 Variant get_pressed_flash() const { return f_pressed_flash; }
 void set_pressed_flash(Variant value) { f_pressed_flash = static_cast<double>(value);  }
 double f_denied_flash;
 Variant get_denied_flash() const { return f_denied_flash; }
 void set_denied_flash(Variant value) { f_denied_flash = static_cast<double>(value);  }
 double f__ready_flash;
 Variant get__ready_flash() const { return f__ready_flash; }
 void set__ready_flash(Variant value) { f__ready_flash = static_cast<double>(value);  }
 bool f__was_ready;
 Variant get__was_ready() const { return f__was_ready; }
 void set__was_ready(Variant value) { f__was_ready = static_cast<bool>(value);  }
 Variant f__icon;
 Variant get__icon() const { return f__icon; }
 void set__icon(Variant value) { f__icon = value;  }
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
 void set_color(Variant value) { f_color = value;  }
 double f_it_fraction;
 Variant get_it_fraction() const { return f_it_fraction; }
 void set_it_fraction(Variant value) { f_it_fraction = static_cast<double>(value);  }
 Array f_chevrons;
 Variant get_chevrons() const { return f_chevrons; }
 void set_chevrons(Variant value) { f_chevrons = static_cast<Array>(value);  }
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
 void set_it(Variant value) { f_it = static_cast<double>(value);  }
 double f_red;
 Variant get_red() const { return f_red; }
 void set_red(Variant value) { f_red = static_cast<double>(value);  }
 double f_amber;
 Variant get_amber() const { return f_amber; }
 void set_amber(Variant value) { f_amber = static_cast<double>(value);  }
 double f_lava;
 Variant get_lava() const { return f_lava; }
 void set_lava(Variant value) { f_lava = static_cast<double>(value);  }
 double f_ice;
 Variant get_ice() const { return f_ice; }
 void set_ice(Variant value) { f_ice = static_cast<double>(value);  }
 double f_hurt;
 Variant get_hurt() const { return f_hurt; }
 void set_hurt(Variant value) { f_hurt = static_cast<double>(value);  }
 double f_flash;
 Variant get_flash() const { return f_flash; }
 void set_flash(Variant value) { f_flash = static_cast<double>(value);  }
 Variant f_flash_color;
 Variant get_flash_color() const { return f_flash_color; }
 void set_flash_color(Variant value) { f_flash_color = value;  }
 double f__clock;
 Variant get__clock() const { return f__clock; }
 void set__clock(Variant value) { f__clock = static_cast<double>(value);  }
 bool f__had_effect;
 Variant get__had_effect() const { return f__had_effect; }
 void set__had_effect(Variant value) { f__had_effect = static_cast<bool>(value);  }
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
 void set_action(Variant value) { f_action = static_cast<String>(value);  }
 String f_icon_kind;
 Variant get_icon_kind() const { return f_icon_kind; }
 void set_icon_kind(Variant value) { f_icon_kind = static_cast<String>(value);  }
 Variant f_tint;
 Variant get_tint() const { return f_tint; }
 void set_tint(Variant value) { f_tint = value;  }
 bool f_down;
 Variant get_down() const { return f_down; }
 void set_down(Variant value) { f_down = static_cast<bool>(value);  }
 bool f_dimmed;
 Variant get_dimmed() const { return f_dimmed; }
 void set_dimmed(Variant value) { f_dimmed = static_cast<bool>(value);  }
 Variant f__texture;
 Variant get__texture() const { return f__texture; }
 void set__texture(Variant value) { f__texture = value;  }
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
 void set_origin(Variant value) { f_origin = static_cast<Vector2>(value);  }
 Vector2 f_knob;
 Variant get_knob() const { return f_knob; }
 void set_knob(Variant value) { f_knob = static_cast<Vector2>(value);  }
 bool f_active;
 Variant get_active() const { return f_active; }
 void set_active(Variant value) { f_active = static_cast<bool>(value);  }
 double f_radius;
 Variant get_radius() const { return f_radius; }
 void set_radius(Variant value) { f_radius = static_cast<double>(value);  }
 Vector2 f_rest;
 Variant get_rest() const { return f_rest; }
 void set_rest(Variant value) { f_rest = static_cast<Vector2>(value);  }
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
class LastBellHud : public CanvasLayer, public NativeAccess {
 GDCLASS(LastBellHud, CanvasLayer);
protected:
 static void _bind_methods();
public:
 LastBellHud();
 ~LastBellHud() { unregister_native(this); }
 Variant f_g;
 Variant get_g() const { return f_g; }
 void set_g(Variant value) { f_g = value;  }
 Variant f_root;
 Variant get_root() const { return f_root; }
 void set_root(Variant value) { f_root = value;  }
 Variant f_vignette;
 Variant get_vignette() const { return f_vignette; }
 void set_vignette(Variant value) { f_vignette = value;  }
 Variant f_crosshair;
 Variant get_crosshair() const { return f_crosshair; }
 void set_crosshair(Variant value) { f_crosshair = value;  }
 Variant f_minimap;
 Variant get_minimap() const { return f_minimap; }
 void set_minimap(Variant value) { f_minimap = value;  }
 bool f__touch;
 Variant get__touch() const { return f__touch; }
 void set__touch(Variant value) { f__touch = static_cast<bool>(value);  }
 double f__panel_width;
 Variant get__panel_width() const { return f__panel_width; }
 void set__panel_width(Variant value) { f__panel_width = static_cast<double>(value);  }
 Variant f__status_card;
 Variant get__status_card() const { return f__status_card; }
 void set__status_card(Variant value) { f__status_card = value;  }
 Variant f__mode_title;
 Variant get__mode_title() const { return f__mode_title; }
 void set__mode_title(Variant value) { f__mode_title = value;  }
 Variant f__mode_sub;
 Variant get__mode_sub() const { return f__mode_sub; }
 void set__mode_sub(Variant value) { f__mode_sub = value;  }
 Variant f__mode_icon;
 Variant get__mode_icon() const { return f__mode_icon; }
 void set__mode_icon(Variant value) { f__mode_icon = value;  }
 Variant f__mini_stats;
 Variant get__mini_stats() const { return f__mini_stats; }
 void set__mini_stats(Variant value) { f__mini_stats = value;  }
 Variant f__mini_points;
 Variant get__mini_points() const { return f__mini_points; }
 void set__mini_points(Variant value) { f__mini_points = value;  }
 Variant f__mini_coins;
 Variant get__mini_coins() const { return f__mini_coins; }
 void set__mini_coins(Variant value) { f__mini_coins = value;  }
 Variant f__mini_combo;
 Variant get__mini_combo() const { return f__mini_combo; }
 void set__mini_combo(Variant value) { f__mini_combo = value;  }
 Variant f__clock_panel;
 Variant get__clock_panel() const { return f__clock_panel; }
 void set__clock_panel(Variant value) { f__clock_panel = value;  }
 Variant f__prize_chip;
 Variant get__prize_chip() const { return f__prize_chip; }
 void set__prize_chip(Variant value) { f__prize_chip = value;  }
 Variant f__prize_label;
 Variant get__prize_label() const { return f__prize_label; }
 void set__prize_label(Variant value) { f__prize_label = value;  }
 int64_t f__prize_shown;
 Variant get__prize_shown() const { return f__prize_shown; }
 void set__prize_shown(Variant value) { f__prize_shown = static_cast<int64_t>(value);  }
 double f__prize_value;
 Variant get__prize_value() const { return f__prize_value; }
 void set__prize_value(Variant value) { f__prize_value = static_cast<double>(value);  }
 Variant f__alive_label;
 Variant get__alive_label() const { return f__alive_label; }
 void set__alive_label(Variant value) { f__alive_label = value;  }
 Variant f__time_label;
 Variant get__time_label() const { return f__time_label; }
 void set__time_label(Variant value) { f__time_label = value;  }
 Variant f__bell_label;
 Variant get__bell_label() const { return f__bell_label; }
 void set__bell_label(Variant value) { f__bell_label = value;  }
 Variant f__bell_icon;
 Variant get__bell_icon() const { return f__bell_icon; }
 void set__bell_icon(Variant value) { f__bell_icon = value;  }
 Variant f__rules_panel;
 Variant get__rules_panel() const { return f__rules_panel; }
 void set__rules_panel(Variant value) { f__rules_panel = value;  }
 Variant f__rules_list;
 Variant get__rules_list() const { return f__rules_list; }
 void set__rules_list(Variant value) { f__rules_list = value;  }
 Dictionary f__rule_rows;
 Variant get__rule_rows() const { return f__rule_rows; }
 void set__rule_rows(Variant value) { f__rule_rows = static_cast<Dictionary>(value);  }
 Variant f__update_box;
 Variant get__update_box() const { return f__update_box; }
 void set__update_box(Variant value) { f__update_box = value;  }
 Variant f__update_style;
 Variant get__update_style() const { return f__update_style; }
 void set__update_style(Variant value) { f__update_style = value;  }
 Variant f__update_kind;
 Variant get__update_kind() const { return f__update_kind; }
 void set__update_kind(Variant value) { f__update_kind = value;  }
 Variant f__update_title;
 Variant get__update_title() const { return f__update_title; }
 void set__update_title(Variant value) { f__update_title = value;  }
 Variant f__update_desc;
 Variant get__update_desc() const { return f__update_desc; }
 void set__update_desc(Variant value) { f__update_desc = value;  }
 double f__update_time;
 Variant get__update_time() const { return f__update_time; }
 void set__update_time(Variant value) { f__update_time = static_cast<double>(value);  }
 String f__fresh_rule;
 Variant get__fresh_rule() const { return f__fresh_rule; }
 void set__fresh_rule(Variant value) { f__fresh_rule = static_cast<String>(value);  }
 double f__fresh_time;
 Variant get__fresh_time() const { return f__fresh_time; }
 void set__fresh_time(Variant value) { f__fresh_time = static_cast<double>(value);  }
 Variant f__next_label;
 Variant get__next_label() const { return f__next_label; }
 void set__next_label(Variant value) { f__next_label = value;  }
 Variant f__next_time;
 Variant get__next_time() const { return f__next_time; }
 void set__next_time(Variant value) { f__next_time = value;  }
 Variant f__next_bar;
 Variant get__next_bar() const { return f__next_bar; }
 void set__next_bar(Variant value) { f__next_bar = value;  }
 Variant f__objective;
 Variant get__objective() const { return f__objective; }
 void set__objective(Variant value) { f__objective = value;  }
 Variant f__objective_style;
 Variant get__objective_style() const { return f__objective_style; }
 void set__objective_style(Variant value) { f__objective_style = value;  }
 Variant f__objective_label;
 Variant get__objective_label() const { return f__objective_label; }
 void set__objective_label(Variant value) { f__objective_label = value;  }
 Variant f__objective_icon;
 Variant get__objective_icon() const { return f__objective_icon; }
 void set__objective_icon(Variant value) { f__objective_icon = value;  }
 Variant f__fuse;
 Variant get__fuse() const { return f__fuse; }
 void set__fuse(Variant value) { f__fuse = value;  }
 Variant f__fuse_bar;
 Variant get__fuse_bar() const { return f__fuse_bar; }
 void set__fuse_bar(Variant value) { f__fuse_bar = value;  }
 Variant f__fuse_label;
 Variant get__fuse_label() const { return f__fuse_label; }
 void set__fuse_label(Variant value) { f__fuse_label = value;  }
 Variant f__alerts;
 Variant get__alerts() const { return f__alerts; }
 void set__alerts(Variant value) { f__alerts = value;  }
 Array f__alert_items;
 Variant get__alert_items() const { return f__alert_items; }
 void set__alert_items(Variant value) { f__alert_items = static_cast<Array>(value);  }
 Variant f__feed;
 Variant get__feed() const { return f__feed; }
 void set__feed(Variant value) { f__feed = value;  }
 Variant f__status_panel;
 Variant get__status_panel() const { return f__status_panel; }
 void set__status_panel(Variant value) { f__status_panel = value;  }
 Variant f__points_label;
 Variant get__points_label() const { return f__points_label; }
 void set__points_label(Variant value) { f__points_label = value;  }
 Variant f__points_bar;
 Variant get__points_bar() const { return f__points_bar; }
 void set__points_bar(Variant value) { f__points_bar = value;  }
 Variant f__points_panel;
 Variant get__points_panel() const { return f__points_panel; }
 void set__points_panel(Variant value) { f__points_panel = value;  }
 Variant f__coins_chip;
 Variant get__coins_chip() const { return f__coins_chip; }
 void set__coins_chip(Variant value) { f__coins_chip = value;  }
 Variant f__combo_panel;
 Variant get__combo_panel() const { return f__combo_panel; }
 void set__combo_panel(Variant value) { f__combo_panel = value;  }
 Variant f__combo_label;
 Variant get__combo_label() const { return f__combo_label; }
 void set__combo_label(Variant value) { f__combo_label = value;  }
 Variant f__combo_bar;
 Variant get__combo_bar() const { return f__combo_bar; }
 void set__combo_bar(Variant value) { f__combo_bar = value;  }
 Variant f__actions_panel;
 Variant get__actions_panel() const { return f__actions_panel; }
 void set__actions_panel(Variant value) { f__actions_panel = value;  }
 Array f__power_slots;
 Variant get__power_slots() const { return f__power_slots; }
 void set__power_slots(Variant value) { f__power_slots = static_cast<Array>(value);  }
 Variant f__power_row;
 Variant get__power_row() const { return f__power_row; }
 void set__power_row(Variant value) { f__power_row = value;  }
 Variant f__pass_hint;
 Variant get__pass_hint() const { return f__pass_hint; }
 void set__pass_hint(Variant value) { f__pass_hint = value;  }
 Variant f__countdown;
 Variant get__countdown() const { return f__countdown; }
 void set__countdown(Variant value) { f__countdown = value;  }
 double f__countdown_time;
 Variant get__countdown_time() const { return f__countdown_time; }
 void set__countdown_time(Variant value) { f__countdown_time = static_cast<double>(value);  }
 Variant f__eliminated;
 Variant get__eliminated() const { return f__eliminated; }
 void set__eliminated(Variant value) { f__eliminated = value;  }
 Variant f__spectate_label;
 Variant get__spectate_label() const { return f__spectate_label; }
 void set__spectate_label(Variant value) { f__spectate_label = value;  }
 Variant f__fps;
 Variant get__fps() const { return f__fps; }
 void set__fps(Variant value) { f__fps = value;  }
 double f__refresh;
 Variant get__refresh() const { return f__refresh; }
 void set__refresh(Variant value) { f__refresh = static_cast<double>(value);  }
 int64_t f__coins_shown;
 Variant get__coins_shown() const { return f__coins_shown; }
 void set__coins_shown(Variant value) { f__coins_shown = static_cast<int64_t>(value);  }
 int64_t f__last_points;
 Variant get__last_points() const { return f__last_points; }
 void set__last_points(Variant value) { f__last_points = static_cast<int64_t>(value);  }
 double f__clock;
 Variant get__clock() const { return f__clock; }
 void set__clock(Variant value) { f__clock = static_cast<double>(value);  }
 String f__red_state;
 Variant get__red_state() const { return f__red_state; }
 void set__red_state(Variant value) { f__red_state = static_cast<String>(value);  }
 Vector2 f__layout_size;
 Variant get__layout_size() const { return f__layout_size; }
 void set__layout_size(Variant value) { f__layout_size = static_cast<Vector2>(value);  }
 static V c_UiKit() { return lastbell::script("res://src/ui/ui_kit.gd"); }
 static V c_Widgets() { return lastbell::script("res://src/ui/widgets.gd"); }
 static V c_Minimap() { return lastbell::script("res://src/ui/minimap.gd"); }
 static V c_Rules() { return lastbell::script("res://src/data/rules.gd"); }
 static V c_Powers() { return lastbell::script("res://src/data/powers.gd"); }
 static V c_Balance() { return lastbell::script("res://src/game/match_balance.gd"); }
 static V c_INK() { static V value = lastbell::builtin("Color", {V(0.15), V(0.12), V(0.27), V(0.94)}); return value; }
 static V c_INK_SOLID() { static V value = lastbell::builtin("Color", {V(0.13), V(0.10), V(0.23), V(0.98)}); return value; }
 Variant m_build(Variant l_game);
 Variant m__ink_panel(Variant l_color, Variant l_accent, Variant l_radius, Variant l_padding);
 Variant m__place(Variant l_c);
 Variant m__build_status_card();
 Variant m__build_clock();
 Variant m__build_rules_panel();
 Variant m__rule_row(Variant l_rule);
 Variant m__build_objective();
 Variant m__build_right_column();
 Variant m__build_bottom_left();
 Variant m__build_bottom_right();
 Variant m__build_center();
 Variant m__build_eliminated();
 Variant m_set_game_visible(Variant l_on);
 Variant m_blocks_touch();
 Variant m_reset();
 Variant m_refresh_rules();
 Variant m_update(Variant l_delta);
 Variant m__update_next(Variant l_bell_seconds);
 Variant m__update_rule_rows();
 Variant m__update_crosshair(Variant l_alive);
 Variant m__update_combo(Variant l_player);
 Variant m__update_powers(Variant l_player, Variant l_alive);
 Variant m__update_fuse(Variant l_player, Variant l_alive);
 Variant m__update_objective(Variant l_player, Variant l_alive, Variant l_frozen);
 Variant m_announce(Variant l_title, Variant l_sub, Variant l_color, Variant l_priority = V(int64_t(1)), Variant l_icon = V(String::utf8("")));
 Variant m__update_alerts(Variant l_delta);
 Variant m_show_countdown(Variant l_n);
 Variant m_bell_rang(Variant l_added, Variant l_removed);
 Variant m_light_changed(Variant l_state);
 Variant m_red_caught();
 Variant m_you_are_it(Variant l_by_name);
 Variant m_you_tagged(Variant l_name);
 Variant m_penalty(Variant l_reason, Variant l_points);
 Variant m_checkpoint(Variant l_points);
 Variant m_combo_up(Variant l_multiplier);
 Variant m_milestone(Variant l_n);
 Variant m_power_used(Variant l_slot);
 Variant m_power_denied(Variant l_slot, Variant l_reason);
 Variant m_show_eliminated(Variant l_place, Variant l_total);
 Variant m_player_out(Variant l_a, Variant l_place, Variant l_forfeited);
 Variant m_feed(Variant l_text, Variant l_color = lastbell::builtin("Color", {V(String::utf8("#a9b6d3"))}));
 Variant m_toast(Variant l_text, Variant l_color, Variant l_icon = V(String::utf8("")));
 Variant m_coin_pop(Variant l_world_position, Variant l_amount);
 Variant m__spectate();
 Variant m__fit(Variant l_c);
 Variant m__layout();
 bool native_get(const StringName&,Variant&) const override;
 bool native_set(const StringName&,const Variant&) override;
 bool native_call(const StringName&,const std::vector<Variant>&,Variant&) override;
};
class LastBellCameraRig : public RefCounted, public NativeAccess {
 GDCLASS(LastBellCameraRig, RefCounted);
protected:
 static void _bind_methods();
public:
 LastBellCameraRig();
 ~LastBellCameraRig() { unregister_native(this); }
 Variant f_g;
 Variant get_g() const { return f_g; }
 void set_g(Variant value) { f_g = value;  }
 Variant f_camera;
 Variant get_camera() const { return f_camera; }
 void set_camera(Variant value) { f_camera = value;  }
 double f_yaw;
 Variant get_yaw() const { return f_yaw; }
 void set_yaw(Variant value) { f_yaw = static_cast<double>(value);  }
 double f_pitch;
 Variant get_pitch() const { return f_pitch; }
 void set_pitch(Variant value) { f_pitch = static_cast<double>(value);  }
 double f_distance;
 Variant get_distance() const { return f_distance; }
 void set_distance(Variant value) { f_distance = static_cast<double>(value);  }
 Vector3 f_pivot;
 Variant get_pivot() const { return f_pivot; }
 void set_pivot(Variant value) { f_pivot = static_cast<Vector3>(value);  }
 String f_mode;
 Variant get_mode() const { return f_mode; }
 void set_mode(Variant value) { f_mode = static_cast<String>(value);  }
 String f_showcase;
 Variant get_showcase() const { return f_showcase; }
 void set_showcase(Variant value) { f_showcase = static_cast<String>(value);  }
 bool f_overhead;
 Variant get_overhead() const { return f_overhead; }
 void set_overhead(Variant value) { f_overhead = static_cast<bool>(value);  }
 double f__trauma;
 Variant get__trauma() const { return f__trauma; }
 void set__trauma(Variant value) { f__trauma = static_cast<double>(value);  }
 Variant f__sphere;
 Variant get__sphere() const { return f__sphere; }
 void set__sphere(Variant value) { f__sphere = value;  }
 double f__menu_clock;
 Variant get__menu_clock() const { return f__menu_clock; }
 void set__menu_clock(Variant value) { f__menu_clock = static_cast<double>(value);  }
 Variant f__rng;
 Variant get__rng() const { return f__rng; }
 void set__rng(Variant value) { f__rng = value;  }
 Variant f__query;
 Variant get__query() const { return f__query; }
 void set__query(Variant value) { f__query = value;  }
 double f__boom_fraction;
 Variant get__boom_fraction() const { return f__boom_fraction; }
 void set__boom_fraction(Variant value) { f__boom_fraction = static_cast<double>(value);  }
 static V c_Actor() { return lastbell::script("res://src/game/actor.gd"); }
 static V c_SHOULDER() { static V value = V(0.85); return value; }
 static V c_PITCH_MIN() { static V value = lastbell::unary("-", V(0.75)); return value; }
 static V c_PITCH_MAX() { static V value = V(1.25); return value; }
 static V c_MOUSE_SENSITIVITY() { static V value = V(0.0026); return value; }
 static V c_SHOWCASE() { static V value = lastbell::dictionary({{V(String::utf8("home")), lastbell::dictionary({{V(String::utf8("distance")), V(4.3)}, {V(String::utf8("height")), V(1.05)}, {V(String::utf8("offset")), lastbell::unary("-", V(1.05))}, {V(String::utf8("yaw")), V(0.35)}, {V(String::utf8("fov")), V(50.0)}})}, {V(String::utf8("locker")), lastbell::dictionary({{V(String::utf8("distance")), V(3.3)}, {V(String::utf8("height")), V(1.0)}, {V(String::utf8("offset")), lastbell::unary("-", V(0.75))}, {V(String::utf8("yaw")), V(0.0)}, {V(String::utf8("fov")), V(46.0)}})}, {V(String::utf8("shop")), lastbell::dictionary({{V(String::utf8("distance")), V(3.6)}, {V(String::utf8("height")), V(1.05)}, {V(String::utf8("offset")), V(0.95)}, {V(String::utf8("yaw")), lastbell::unary("-", V(0.25))}, {V(String::utf8("fov")), V(48.0)}})}, {V(String::utf8("wide")), lastbell::dictionary({{V(String::utf8("distance")), V(9.0)}, {V(String::utf8("height")), V(3.4)}, {V(String::utf8("offset")), V(0.0)}, {V(String::utf8("yaw")), V(0.6)}, {V(String::utf8("fov")), V(55.0)}})}}); return value; }
 Variant m__init(Variant l_game, Variant l_cam);
 Variant m_forward_flat();
 Variant m_reset_behind(Variant l_a);
 Variant m_add_shake(Variant l_amount);
 Variant m_look(Variant l_relative, Variant l_scale = V(1.0));
 Variant m_zoom(Variant l_step);
 Variant m_update(Variant l_delta);
 Variant m__update_follow(Variant l_delta);
 Variant m__update_menu(Variant l_delta);
 bool native_get(const StringName&,Variant&) const override;
 bool native_set(const StringName&,const Variant&) override;
 bool native_call(const StringName&,const std::vector<Variant>&,Variant&) override;
};
class LastBellAvatar : public Node3D, public NativeAccess {
 GDCLASS(LastBellAvatar, Node3D);
protected:
 static void _bind_methods();
public:
 LastBellAvatar();
 ~LastBellAvatar() { unregister_native(this); }
 static V& s__bubble_material() {static V *value=new V(V());return *value;}
 double f_detail_distance;
 Variant get_detail_distance() const { return f_detail_distance; }
 void set_detail_distance(Variant value) { f_detail_distance = static_cast<double>(value);  }
 Dictionary f_look;
 Variant get_look() const { return f_look; }
 void set_look(Variant value) { f_look = static_cast<Dictionary>(value);  }
 bool f_trail_enabled;
 Variant get_trail_enabled() const { return f_trail_enabled; }
 void set_trail_enabled(Variant value) { f_trail_enabled = static_cast<bool>(value);  }
 Variant f__root;
 Variant get__root() const { return f__root; }
 void set__root(Variant value) { f__root = value;  }
 Variant f__hip_l;
 Variant get__hip_l() const { return f__hip_l; }
 void set__hip_l(Variant value) { f__hip_l = value;  }
 Variant f__hip_r;
 Variant get__hip_r() const { return f__hip_r; }
 void set__hip_r(Variant value) { f__hip_r = value;  }
 Variant f__shoulder_l;
 Variant get__shoulder_l() const { return f__shoulder_l; }
 void set__shoulder_l(Variant value) { f__shoulder_l = value;  }
 Variant f__shoulder_r;
 Variant get__shoulder_r() const { return f__shoulder_r; }
 void set__shoulder_r(Variant value) { f__shoulder_r = value;  }
 Variant f__head;
 Variant get__head() const { return f__head; }
 void set__head(Variant value) { f__head = value;  }
 double f__phase;
 Variant get__phase() const { return f__phase; }
 void set__phase(Variant value) { f__phase = static_cast<double>(value);  }
 double f__swing;
 Variant get__swing() const { return f__swing; }
 void set__swing(Variant value) { f__swing = static_cast<double>(value);  }
 double f__hurt;
 Variant get__hurt() const { return f__hurt; }
 void set__hurt(Variant value) { f__hurt = static_cast<double>(value);  }
 Variant f__cloth;
 Variant get__cloth() const { return f__cloth; }
 void set__cloth(Variant value) { f__cloth = value;  }
 Dictionary f__materials;
 Variant get__materials() const { return f__materials; }
 void set__materials(Variant value) { f__materials = static_cast<Dictionary>(value);  }
 double f__windup;
 Variant get__windup() const { return f__windup; }
 void set__windup(Variant value) { f__windup = static_cast<double>(value);  }
 bool f__protected;
 Variant get__protected() const { return f__protected; }
 void set__protected(Variant value) { f__protected = static_cast<bool>(value);  }
 bool f__camera_faded;
 Variant get__camera_faded() const { return f__camera_faded; }
 void set__camera_faded(Variant value) { f__camera_faded = static_cast<bool>(value);  }
 double f__ghost;
 Variant get__ghost() const { return f__ghost; }
 void set__ghost(Variant value) { f__ghost = static_cast<double>(value);  }
 Array f__meshes;
 Variant get__meshes() const { return f__meshes; }
 void set__meshes(Variant value) { f__meshes = static_cast<Array>(value);  }
 Array f__extra_meshes;
 Variant get__extra_meshes() const { return f__extra_meshes; }
 void set__extra_meshes(Variant value) { f__extra_meshes = static_cast<Array>(value);  }
 Dictionary f__batches;
 Variant get__batches() const { return f__batches; }
 void set__batches(Variant value) { f__batches = static_cast<Dictionary>(value);  }
 Variant f__distant;
 Variant get__distant() const { return f__distant; }
 void set__distant(Variant value) { f__distant = value;  }
 Variant f__spinner;
 Variant get__spinner() const { return f__spinner; }
 void set__spinner(Variant value) { f__spinner = value;  }
 Variant f__wings;
 Variant get__wings() const { return f__wings; }
 void set__wings(Variant value) { f__wings = value;  }
 Variant f__trail;
 Variant get__trail() const { return f__trail; }
 void set__trail(Variant value) { f__trail = value;  }
 Variant f__bubble;
 Variant get__bubble() const { return f__bubble; }
 void set__bubble(Variant value) { f__bubble = value;  }
 double f__look_yaw;
 Variant get__look_yaw() const { return f__look_yaw; }
 void set__look_yaw(Variant value) { f__look_yaw = static_cast<double>(value);  }
 double f__look_pitch;
 Variant get__look_pitch() const { return f__look_pitch; }
 void set__look_pitch(Variant value) { f__look_pitch = static_cast<double>(value);  }
 bool f__tracking_look;
 Variant get__tracking_look() const { return f__tracking_look; }
 void set__tracking_look(Variant value) { f__tracking_look = static_cast<bool>(value);  }
 static V c_Cosmetics() { return lastbell::script("res://src/characters/cosmetics.gd"); }
 static V c_PX() { static V value = V(0.06); return value; }
 static V c_BUBBLE_SHADER() { static V value = V(String::utf8("\nshader_type spatial;\nrender_mode unshaded, cull_back, depth_draw_never, blend_add, shadows_disabled;\nuniform vec4 tint : source_color = vec4(0.66, 0.45, 1.0, 1.0);\nvoid fragment() {\n\tfloat rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.4);\n\tfloat bands = 0.5 + 0.5 * sin(TIME * 5.0 + UV.y * 36.0);\n\tALBEDO = tint.rgb * (0.06 + rim * (1.4 + bands * 0.5));\n}\n")); return value; }
 Variant m_build(Variant l_shirt, Variant l_pants, Variant l_skin, Variant l_hair, Variant l_cloth);
 Variant m_build_look(Variant l_new_look, Variant l_cloth);
 Variant m_apply_look(Variant l_new_look);
 Variant m__build_cosmetics();
 Variant m__pivot(Variant l_pos_px);
 Variant m__box(Variant l_parent, Variant l_size_px, Variant l_center_px, Variant l_color, Variant l_flat = V(false));
 Variant m__batch_parts();
 Variant m__material(Variant l_color, Variant l_flat);
 Variant m_swing();
 Variant m_prepare_attack(Variant l_duration);
 Variant m_set_protected(Variant l_enabled);
 Variant m__all_meshes();
 Variant m__apply_transparency();
 Variant m_set_camera_faded(Variant l_enabled);
 Variant m_set_ghost(Variant l_amount);
 Variant m_set_bubble(Variant l_enabled);
 Variant m__build_distant(Variant l_shirt, Variant l_pants, Variant l_skin, Variant l_hair);
 Variant m_update_lod(Variant l_distance);
 Variant m_reset_pose();
 Variant m_look_toward(Variant l_yaw, Variant l_pitch);
 Variant m_stop_looking();
 Variant m_hurt();
 Variant m_animate(Variant l_delta, Variant l_speed, Variant l_on_floor, Variant l_frozen);
 bool native_get(const StringName&,Variant&) const override;
 bool native_set(const StringName&,const Variant&) override;
 bool native_call(const StringName&,const std::vector<Variant>&,Variant&) override;
};
class LastBellSky : public Node3D, public NativeAccess {
 GDCLASS(LastBellSky, Node3D);
protected:
 static void _bind_methods();
public:
 LastBellSky();
 ~LastBellSky() { unregister_native(this); }
 Variant f_env;
 Variant get_env() const { return f_env; }
 void set_env(Variant value) { f_env = value;  }
 Variant f_sun;
 Variant get_sun() const { return f_sun; }
 void set_sun(Variant value) { f_sun = value;  }
 Variant f_world_environment;
 Variant get_world_environment() const { return f_world_environment; }
 void set_world_environment(Variant value) { f_world_environment = value;  }
 Variant f_clouds;
 Variant get_clouds() const { return f_clouds; }
 void set_clouds(Variant value) { f_clouds = value;  }
 Variant f_cloud_material;
 Variant get_cloud_material() const { return f_cloud_material; }
 void set_cloud_material(Variant value) { f_cloud_material = value;  }
 Variant f_horizon;
 Variant get_horizon() const { return f_horizon; }
 void set_horizon(Variant value) { f_horizon = value;  }
 Variant f_sky_material;
 Variant get_sky_material() const { return f_sky_material; }
 void set_sky_material(Variant value) { f_sky_material = value;  }
 Variant f_sky;
 Variant get_sky() const { return f_sky; }
 void set_sky(Variant value) { f_sky = value;  }
 Dictionary f_theme;
 Variant get_theme() const { return f_theme; }
 void set_theme(Variant value) { f_theme = static_cast<Dictionary>(value);  }
 Variant f__base_fog;
 Variant get__base_fog() const { return f__base_fog; }
 void set__base_fog(Variant value) { f__base_fog = value;  }
 double f__clock;
 Variant get__clock() const { return f__clock; }
 void set__clock(Variant value) { f__clock = static_cast<double>(value);  }
 static V c_SKY_SHADER() { static V value = V(String::utf8("\nshader_type sky;\nuniform vec3 zenith : source_color = vec3(0.16, 0.44, 0.86);\nuniform vec3 horizon : source_color = vec3(0.70, 0.86, 1.0);\nuniform vec3 glow : source_color = vec3(1.0, 0.74, 0.46);\nuniform vec3 ground : source_color = vec3(0.36, 0.46, 0.30);\nuniform float cloud_cover = 0.55;\nuniform float stars = 0.0;\n\nfloat hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }\nfloat noise(vec2 p) {\n\tvec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);\n\treturn mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);\n}\nfloat fbm(vec2 p) {\n\tfloat v = 0.0; float a = 0.5;\n\tfor (int i = 0; i < 5; i++) { v += noise(p) * a; p = p * 2.03 + vec2(1.7, 9.2); a *= 0.5; }\n\treturn v;\n}\nvoid sky() {\n\tvec3 d = normalize(EYEDIR);\n\tfloat h = d.y;\n\tvec3 sun = normalize(LIGHT0_DIRECTION);\n\tfloat mu = dot(d, sun);\n\tfloat sd = max(mu, 0.0);\n\tfloat lift = clamp(h, 0.0, 1.0);\n\t// Rayleigh-style gradient with a bright horizon band and Mie forward scattering.\n\tvec3 col = mix(horizon, zenith, pow(lift, 0.45));\n\tfloat band = pow(1.0 - lift, 8.0);\n\tcol = mix(col, mix(horizon, glow, 0.35 + 0.4 * pow(sd, 2.0)) * 1.08, band * 0.75);\n\tfloat mie = (1.0 - 0.76 * 0.76) / pow(1.0 + 0.76 * 0.76 - 2.0 * 0.76 * mu, 1.5);\n\tcol += glow * mie * 0.035 * (1.0 - lift * 0.7);\n\tcol += glow * pow(sd, 6.0) * 0.28 * (1.0 - clamp(h * 1.4, 0.0, 1.0));\n\t// Sun disk with soft limb.\n\tfloat disk = smoothstep(0.99955, 0.99985, sd);\n\tcol += LIGHT0_COLOR * LIGHT0_ENERGY * (disk * 6.0 + pow(sd, 900.0) * 3.0 + pow(sd, 48.0) * 0.25);\n\tif (h > 0.0) {\n\t\tvec2 uv = d.xz / (h + 0.1) * 0.55;\n\t\tfloat n = fbm(uv * 1.3 + vec2(4.0, 1.0));\n\t\tfloat detail = fbm(uv * 4.1 + vec2(9.0, 3.0));\n\t\tfloat c = smoothstep(0.62 - cloud_cover * 0.25, 0.86, n + (detail - 0.5) * 0.12) * smoothstep(0.02, 0.22, h);\n\t\tfloat shade = smoothstep(0.5, 0.95, n);\n\t\tvec3 cloud = mix(mix(horizon, vec3(0.62, 0.66, 0.78), 0.55), vec3(1.0, 0.98, 0.95), shade);\n\t\tcloud = mix(cloud, glow * 1.2, pow(sd, 3.0) * 0.6 * (1.0 - shade * 0.4));\n\t\tfloat twinkle = step(0.9975, hash(floor(d.xz / (h + 0.25) * 260.0))) * smoothstep(0.08, 0.5, h);\n\t\tcol += vec3(0.9, 0.95, 1.0) * twinkle * stars * (1.0 - c);\n\t\tcol = mix(col, cloud, c * 0.94);\n\t} else {\n\t\tcol = mix(mix(horizon, glow, 0.15) * 0.92, ground, clamp(-h * 5.0, 0.0, 1.0));\n\t}\n\tCOLOR = col;\n}\n")); return value; }
 static V c_CLOUD_SHADER() { static V value = V(String::utf8("\nshader_type spatial;\nrender_mode unshaded, cull_back, shadows_disabled, fog_disabled;\nuniform vec3 sun_dir = vec3(0.4, 0.6, 0.5);\nuniform vec3 top : source_color = vec3(1.0, 0.97, 0.92);\nuniform vec3 bottom : source_color = vec3(0.68, 0.75, 0.9);\nuniform vec3 rim : source_color = vec3(1.0, 0.8, 0.55);\nuniform float dim = 1.0;\nvarying vec3 world_normal;\nvoid vertex() { world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }\nvoid fragment() {\n\tfloat lit = clamp(dot(world_normal, normalize(sun_dir)) * 0.5 + 0.5, 0.0, 1.0);\n\tfloat up = clamp(world_normal.y * 0.5 + 0.5, 0.0, 1.0);\n\tvec3 col = mix(bottom, top, smoothstep(0.15, 0.85, lit * 0.6 + up * 0.4));\n\tfloat edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);\n\tcol = mix(col, rim, edge * lit * 0.5);\n\tALBEDO = col * dim;\n}\n")); return value; }
 Variant m_build(Variant l_arena_theme = lastbell::dictionary({}));
 Variant m__build_clouds();
 Variant m_apply_theme(Variant l_arena_theme);
 Variant m__color(Variant l_key, Variant l_fallback);
 Variant m__build_horizon();
 Variant m__build_skyline(Variant l_dark, Variant l_light);
 Variant m__ready();
 Variant m_apply_quality(Variant l_profile, Variant l_forward_plus);
 Variant m_set_mood(Variant l_darkness, Variant l_lava_heat, Variant l_delta);
 bool native_get(const StringName&,Variant&) const override;
 bool native_set(const StringName&,const Variant&) override;
 bool native_call(const StringName&,const std::vector<Variant>&,Variant&) override; void _ready() override {m__ready();}
};
class LastBellFx : public Node3D, public NativeAccess {
 GDCLASS(LastBellFx, Node3D);
protected:
 static void _bind_methods();
public:
 LastBellFx();
 ~LastBellFx() { unregister_native(this); }
 Variant f_camera;
 Variant get_camera() const { return f_camera; }
 void set_camera(Variant value) { f_camera = value;  }
 double f_budget;
 Variant get_budget() const { return f_budget; }
 void set_budget(Variant value) { f_budget = static_cast<double>(value);  }
 Variant f__box_mesh;
 Variant get__box_mesh() const { return f__box_mesh; }
 void set__box_mesh(Variant value) { f__box_mesh = value;  }
 Variant f__ring_mesh;
 Variant get__ring_mesh() const { return f__ring_mesh; }
 void set__ring_mesh(Variant value) { f__ring_mesh = value;  }
 static V c_UiKit() { return lastbell::script("res://src/ui/ui_kit.gd"); }
 Variant m__ready();
 Variant m__visible_from_camera(Variant l_pos, Variant l_limit = V(30.0));
 Variant m_poof(Variant l_pos, Variant l_color, Variant l_amount);
 Variant m_confetti(Variant l_pos, Variant l_amount = V(int64_t(60)));
 Variant m_pop_text(Variant l_text, Variant l_pos, Variant l_color, Variant l_pixel = V(0.012), Variant l_rise = V(1.0));
 Variant m_ring_wave(Variant l_pos, Variant l_color, Variant l_radius, Variant l_duration);
 bool native_get(const StringName&,Variant&) const override;
 bool native_set(const StringName&,const Variant&) override;
 bool native_call(const StringName&,const std::vector<Variant>&,Variant&) override; void _ready() override {m__ready();}
};
class LastBellMinimap : public Control, public NativeAccess {
 GDCLASS(LastBellMinimap, Control);
protected:
 static void _bind_methods();
public:
 LastBellMinimap();
 ~LastBellMinimap() { unregister_native(this); }
 Variant f_game;
 Variant get_game() const { return f_game; }
 void set_game(Variant value) { f_game = value;  }
 Variant f_terrain;
 Variant get_terrain() const { return f_terrain; }
 void set_terrain(Variant value) { f_terrain = value;  }
 Variant f__map;
 Variant get__map() const { return f__map; }
 void set__map(Variant value) { f__map = value;  }
 Variant f__overlay;
 Variant get__overlay() const { return f__overlay; }
 void set__overlay(Variant value) { f__overlay = value;  }
 double f__refresh;
 Variant get__refresh() const { return f__refresh; }
 void set__refresh(Variant value) { f__refresh = static_cast<double>(value);  }
 static V c_UiKit() { return lastbell::script("res://src/ui/ui_kit.gd"); }
 static V c_Balance() { return lastbell::script("res://src/game/match_balance.gd"); }
 static V c_VW() { return lastbell::script("res://src/world/voxel_world.gd"); }
 static V c_VIEW() { static V value = V(72.0); return value; }
 Variant m_build(Variant l_source);
 Variant m_refresh_terrain();
 Variant m_terrain_image(Variant l_world, Variant l_palette);
 static Variant m__palette();
 Variant m__process(Variant l_delta);
 Variant m__center();
 Variant m__to_map(Variant l_world_position, Variant l_center);
 Variant m__draw_map();
 Variant m__zone_active();
 Variant m__pin(Variant l_target, Variant l_center, Variant l_color, Variant l_kind);
 Variant m__draw_overlay();
 bool native_get(const StringName&,Variant&) const override;
 bool native_set(const StringName&,const Variant&) override;
 bool native_call(const StringName&,const std::vector<Variant>&,Variant&) override; void _process(double delta) override {m__process(V(delta));}
};
class LastBellTouchControls : public CanvasLayer, public NativeAccess {
 GDCLASS(LastBellTouchControls, CanvasLayer);
protected:
 static void _bind_methods();
public:
 LastBellTouchControls();
 ~LastBellTouchControls() { unregister_native(this); }
 Variant f_g;
 Variant get_g() const { return f_g; }
 void set_g(Variant value) { f_g = value;  }
 Vector2 f_move_vector;
 Variant get_move_vector() const { return f_move_vector; }
 void set_move_vector(Variant value) { f_move_vector = static_cast<Vector2>(value);  }
 Variant f_root;
 Variant get_root() const { return f_root; }
 void set_root(Variant value) { f_root = value;  }
 Variant f__stick;
 Variant get__stick() const { return f__stick; }
 void set__stick(Variant value) { f__stick = value;  }
 int64_t f__stick_index;
 Variant get__stick_index() const { return f__stick_index; }
 void set__stick_index(Variant value) { f__stick_index = static_cast<int64_t>(value);  }
 int64_t f__look_index;
 Variant get__look_index() const { return f__look_index; }
 void set__look_index(Variant value) { f__look_index = static_cast<int64_t>(value);  }
 Vector2 f__look;
 Variant get__look() const { return f__look; }
 void set__look(Variant value) { f__look = static_cast<Vector2>(value);  }
 Array f__buttons;
 Variant get__buttons() const { return f__buttons; }
 void set__buttons(Variant value) { f__buttons = static_cast<Array>(value);  }
 Array f__power_slots;
 Variant get__power_slots() const { return f__power_slots; }
 void set__power_slots(Variant value) { f__power_slots = static_cast<Array>(value);  }
 Variant f__pass;
 Variant get__pass() const { return f__pass; }
 void set__pass(Variant value) { f__pass = value;  }
 Variant f__pause;
 Variant get__pause() const { return f__pause; }
 void set__pause(Variant value) { f__pause = value;  }
 Variant f__run;
 Variant get__run() const { return f__run; }
 void set__run(Variant value) { f__run = value;  }
 bool f__run_latched;
 Variant get__run_latched() const { return f__run_latched; }
 void set__run_latched(Variant value) { f__run_latched = static_cast<bool>(value);  }
 int64_t f__run_index;
 Variant get__run_index() const { return f__run_index; }
 void set__run_index(Variant value) { f__run_index = static_cast<int64_t>(value);  }
 Dictionary f__pressed;
 Variant get__pressed() const { return f__pressed; }
 void set__pressed(Variant value) { f__pressed = static_cast<Dictionary>(value);  }
 double f__scale;
 Variant get__scale() const { return f__scale; }
 void set__scale(Variant value) { f__scale = static_cast<double>(value);  }
 static V c_UiKit() { return lastbell::script("res://src/ui/ui_kit.gd"); }
 static V c_Widgets() { return lastbell::script("res://src/ui/widgets.gd"); }
 static V c_Icon() { return lastbell::script("res://src/ui/icon.gd"); }
 static V c_Powers() { return lastbell::script("res://src/data/powers.gd"); }
 static V c_TouchButton() { static V value = lastbell::symbol("LastBellTouchButton"); return value; }
 static V c_Stick() { static V value = lastbell::symbol("LastBellStick"); return value; }
 Variant m_build(Variant l_game);
 Variant m__layout();
 Variant m__safe_insets(Variant l_view);
 Variant m__place(Variant l_c, Variant l_center, Variant l_radius);
 Variant m_set_active(Variant l_on);
 Variant m_consume_look();
 Variant m_movement_input();
 Variant m__process(Variant l__delta);
 Variant m__hit_button(Variant l_pos);
 Variant m__input(Variant l_event);
 Variant m__update_stick(Variant l_position);
 Variant m__notification(Variant l_what);
 Variant m__release(Variant l_index);
 Variant m__release_all();
 bool native_get(const StringName&,Variant&) const override;
 bool native_set(const StringName&,const Variant&) override;
 bool native_call(const StringName&,const std::vector<Variant>&,Variant&) override; void _process(double delta) override {m__process(V(delta));} void _input(const Ref<InputEvent> &event) override {m__input(V(event));}
};
class LastBellArenaArt : public Node3D, public NativeAccess {
 GDCLASS(LastBellArenaArt, Node3D);
protected:
 static void _bind_methods();
public:
 LastBellArenaArt();
 ~LastBellArenaArt() { unregister_native(this); }
 Dictionary f__groups;
 Variant get__groups() const { return f__groups; }
 void set__groups(Variant value) { f__groups = static_cast<Dictionary>(value);  }
 Dictionary f__meshes;
 Variant get__meshes() const { return f__meshes; }
 void set__meshes(Variant value) { f__meshes = static_cast<Dictionary>(value);  }
 Dictionary f__materials;
 Variant get__materials() const { return f__materials; }
 void set__materials(Variant value) { f__materials = static_cast<Dictionary>(value);  }
 int64_t f_instance_count;
 Variant get_instance_count() const { return f_instance_count; }
 void set_instance_count(Variant value) { f_instance_count = static_cast<int64_t>(value);  }
 int64_t f_draw_batches;
 Variant get_draw_batches() const { return f_draw_batches; }
 void set_draw_batches(Variant value) { f_draw_batches = static_cast<int64_t>(value);  }
 static V c_VW() { return lastbell::script("res://src/world/voxel_world.gd"); }
 Variant m_build(Variant l_world, Variant l_info = lastbell::dictionary({}));
 Variant m__build_resources();
 Variant m__leaf_mesh();
 Variant m__grass_mesh();
 Variant m__flower_mesh(Variant l_color);
 Variant m__triangle(Variant l_builder, Variant l_a, Variant l_b, Variant l_c, Variant l_color);
 Variant m__instance(Variant l_kind, Variant l_position, Variant l_scale, Variant l_rotation, Variant l_color);
 Variant m__beam(Variant l_a, Variant l_b, Variant l_thickness, Variant l_color);
 Variant m__bunting(Variant l_a, Variant l_b);
 Variant m__net(Variant l_center);
 Variant m__flush();
 bool native_get(const StringName&,Variant&) const override;
 bool native_set(const StringName&,const Variant&) override;
 bool native_call(const StringName&,const std::vector<Variant>&,Variant&) override;
};
class LastBellArenaProps : public Node3D, public NativeAccess {
 GDCLASS(LastBellArenaProps, Node3D);
protected:
 static void _bind_methods();
public:
 LastBellArenaProps();
 ~LastBellArenaProps() { unregister_native(this); }
 Variant f_g;
 Variant get_g() const { return f_g; }
 void set_g(Variant value) { f_g = value;  }
 Variant f_bell_pivot;
 Variant get_bell_pivot() const { return f_bell_pivot; }
 void set_bell_pivot(Variant value) { f_bell_pivot = value;  }
 double f_bell_swing;
 Variant get_bell_swing() const { return f_bell_swing; }
 void set_bell_swing(Variant value) { f_bell_swing = static_cast<double>(value);  }
 Variant f_red_lamp_mat;
 Variant get_red_lamp_mat() const { return f_red_lamp_mat; }
 void set_red_lamp_mat(Variant value) { f_red_lamp_mat = value;  }
 Variant f_amber_lamp_mat;
 Variant get_amber_lamp_mat() const { return f_amber_lamp_mat; }
 void set_amber_lamp_mat(Variant value) { f_amber_lamp_mat = value;  }
 Variant f_green_lamp_mat;
 Variant get_green_lamp_mat() const { return f_green_lamp_mat; }
 void set_green_lamp_mat(Variant value) { f_green_lamp_mat = value;  }
 Array f_swings;
 Variant get_swings() const { return f_swings; }
 void set_swings(Variant value) { f_swings = static_cast<Array>(value);  }
 Array f_fire_lights;
 Variant get_fire_lights() const { return f_fire_lights; }
 void set_fire_lights(Variant value) { f_fire_lights = static_cast<Array>(value);  }
 Array f_safe_labels;
 Variant get_safe_labels() const { return f_safe_labels; }
 void set_safe_labels(Variant value) { f_safe_labels = static_cast<Array>(value);  }
 Variant f_lava_plane;
 Variant get_lava_plane() const { return f_lava_plane; }
 void set_lava_plane(Variant value) { f_lava_plane = value;  }
 Variant f_ice_plane;
 Variant get_ice_plane() const { return f_ice_plane; }
 void set_ice_plane(Variant value) { f_ice_plane = value;  }
 Variant f_potato;
 Variant get_potato() const { return f_potato; }
 void set_potato(Variant value) { f_potato = value;  }
 Variant f_potato_light;
 Variant get_potato_light() const { return f_potato_light; }
 void set_potato_light(Variant value) { f_potato_light = value;  }
 Variant f_potato_label;
 Variant get_potato_label() const { return f_potato_label; }
 void set_potato_label(Variant value) { f_potato_label = value;  }
 Variant f_potato_mesh;
 Variant get_potato_mesh() const { return f_potato_mesh; }
 void set_potato_mesh(Variant value) { f_potato_mesh = value;  }
 Variant f_chalkboard;
 Variant get_chalkboard() const { return f_chalkboard; }
 void set_chalkboard(Variant value) { f_chalkboard = value;  }
 Variant f_prize_bank;
 Variant get_prize_bank() const { return f_prize_bank; }
 void set_prize_bank(Variant value) { f_prize_bank = value;  }
 Variant f_zone_wall;
 Variant get_zone_wall() const { return f_zone_wall; }
 void set_zone_wall(Variant value) { f_zone_wall = value;  }
 Variant f__zone_mat;
 Variant get__zone_mat() const { return f__zone_mat; }
 void set__zone_mat(Variant value) { f__zone_mat = value;  }
 Variant f_prize_gold;
 Variant get_prize_gold() const { return f_prize_gold; }
 void set_prize_gold(Variant value) { f_prize_gold = value;  }
 Variant f_prize_label;
 Variant get_prize_label() const { return f_prize_label; }
 void set_prize_label(Variant value) { f_prize_label = value;  }
 double f__prize_fill;
 Variant get__prize_fill() const { return f__prize_fill; }
 void set__prize_fill(Variant value) { f__prize_fill = static_cast<double>(value);  }
 double f__prize_target;
 Variant get__prize_target() const { return f__prize_target; }
 void set__prize_target(Variant value) { f__prize_target = static_cast<double>(value);  }
 double f__prize_pop;
 Variant get__prize_pop() const { return f__prize_pop; }
 void set__prize_pop(Variant value) { f__prize_pop = static_cast<double>(value);  }
 Array f__it_markers;
 Variant get__it_markers() const { return f__it_markers; }
 void set__it_markers(Variant value) { f__it_markers = static_cast<Array>(value);  }
 Dictionary f__tile_mats;
 Variant get__tile_mats() const { return f__tile_mats; }
 void set__tile_mats(Variant value) { f__tile_mats = static_cast<Dictionary>(value);  }
 Variant f__flag_texture;
 Variant get__flag_texture() const { return f__flag_texture; }
 void set__flag_texture(Variant value) { f__flag_texture = value;  }
 double f__clock;
 Variant get__clock() const { return f__clock; }
 void set__clock(Variant value) { f__clock = static_cast<double>(value);  }
 String f__board_text;
 Variant get__board_text() const { return f__board_text; }
 void set__board_text(Variant value) { f__board_text = static_cast<String>(value);  }
 Array f__animators;
 Variant get__animators() const { return f__animators; }
 void set__animators(Variant value) { f__animators = static_cast<Array>(value);  }
 Variant f__cone_mat;
 Variant get__cone_mat() const { return f__cone_mat; }
 void set__cone_mat(Variant value) { f__cone_mat = value;  }
 Variant f__band_mat;
 Variant get__band_mat() const { return f__band_mat; }
 void set__band_mat(Variant value) { f__band_mat = value;  }
 Variant f__puddle_mat;
 Variant get__puddle_mat() const { return f__puddle_mat; }
 void set__puddle_mat(Variant value) { f__puddle_mat = value;  }
 static V c_Tex() { return lastbell::script("res://src/world/voxel_textures.gd"); }
 static V c_Materials() { return lastbell::script("res://src/world/material_library.gd"); }
 static V c_UiKit() { return lastbell::script("res://src/ui/ui_kit.gd"); }
 static V c_Rules() { return lastbell::script("res://src/data/rules.gd"); }
 static V c_Balance() { return lastbell::script("res://src/game/match_balance.gd"); }
 static V c_ZONE_SHADER() { static V value = V(String::utf8("\nshader_type spatial;\nrender_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;\nuniform vec4 tint : source_color = vec4(1.0, 0.25, 0.55, 1.0);\nuniform float radius = 100.0;\nuniform float closing = 1.0;\nvarying vec3 world;\nvoid vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }\nvoid fragment() {\n\tfloat angle = atan(world.z - 0.5, world.x - 0.5);\n\tvec2 uv = vec2(angle * radius / 3.0, world.y / 3.0);\n\t// Hex-ish energy grid drifting upward, brighter at the base and pulsing as it closes in.\n\tvec2 g = abs(fract(uv + vec2(0.0, -TIME * 0.35)) - 0.5);\n\tfloat grid = smoothstep(0.44, 0.5, max(g.x, g.y));\n\tfloat scan = smoothstep(0.0, 1.0, fract(world.y * 0.08 - TIME * 0.6)) * 0.35;\n\tfloat base = exp(-max(world.y, 0.0) * 0.09);\n\tfloat rim = 1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);\n\tfloat pulse = 0.85 + 0.15 * sin(TIME * 4.0);\n\tALBEDO = tint.rgb;\n\tALPHA = clamp((0.16 + grid * 0.6 + scan * 0.3 + rim * 0.3) * (0.5 + base) * pulse * closing, 0.0, 0.9);\n\tEMISSION = tint.rgb * (1.0 + grid * 3.0 + base * 1.5);\n}\n")); return value; }
 static V c_LAVA_SHADER() { static V value = V(String::utf8("\nshader_type spatial;\nrender_mode cull_disabled, shadows_disabled;\nuniform float tiles = 40.0;\nvec2 hash2(vec2 p) { p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3))); return fract(sin(p) * 43758.5453); }\nfloat hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453); }\nfloat noise(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);\n\treturn mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }\nfloat fbm(vec2 p) { float v = 0.0; float a = 0.5; for (int i = 0; i < 4; i++) { v += noise(p) * a; p = p * 2.07 + 7.3; a *= 0.5; } return v; }\n// Distance to the nearest Voronoi edge: cooled crust plates separated by glowing cracks.\nvec2 cells(vec2 p) {\n\tvec2 g = floor(p); vec2 f = fract(p); float d1 = 8.0; float d2 = 8.0; float id = 0.0;\n\tfor (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {\n\t\tvec2 o = vec2(float(x), float(y)); vec2 h = hash2(g + o);\n\t\th = 0.5 + 0.42 * sin(TIME * 0.35 + 6.2831 * h);\n\t\tfloat d = length(o + h - f);\n\t\tif (d < d1) { d2 = d1; d1 = d; id = hash(g + o); } else if (d < d2) { d2 = d; }\n\t}\n\treturn vec2(d2 - d1, id);\n}\nvarying vec3 world;\nvoid vertex() {\n\tworld = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;\n\tVERTEX.y += (noise(world.xz * 0.35 + TIME * 0.3) - 0.5) * 0.12;\n}\nvoid fragment() {\n\tvec2 uv = world.xz * (tiles / 160.0);\n\tvec2 flow = vec2(fbm(uv * 0.6 + TIME * 0.08), fbm(uv * 0.6 - TIME * 0.07 + 3.1)) - 0.5;\n\tvec2 c = cells(uv * 0.9 + flow * 1.4);\n\tfloat crack = 1.0 - smoothstep(0.02, 0.16, c.x);\n\tfloat heat = fbm(uv * 1.7 + flow * 2.0 - vec2(TIME * 0.22, TIME * 0.1));\n\tfloat pulse = 0.5 + 0.5 * sin(TIME * 1.7 + c.y * 6.283);\n\tfloat molten = clamp(crack + smoothstep(0.62, 0.9, heat) * 0.7, 0.0, 1.0);\n\tvec3 crust = mix(vec3(0.09, 0.03, 0.04), vec3(0.24, 0.07, 0.05), heat) * (0.75 + 0.25 * c.y);\n\tvec3 glow = mix(vec3(1.0, 0.28, 0.04), vec3(1.0, 0.86, 0.32), crack * (0.6 + 0.4 * pulse));\n\tALBEDO = mix(crust, glow, molten);\n\tEMISSION = glow * molten * (2.4 + 1.4 * pulse) + vec3(0.5, 0.08, 0.02) * (1.0 - molten) * heat * 0.6;\n\tROUGHNESS = mix(0.9, 0.25, molten);\n\tSPECULAR = 0.3;\n}\n")); return value; }
 static V c_ICE_SHADER() { static V value = V(String::utf8("\nshader_type spatial;\nrender_mode cull_disabled, shadows_disabled, depth_draw_opaque;\nuniform float tiles = 96.0;\nfloat hash(vec2 p) { return fract(sin(dot(p, vec2(12.9, 78.2))) * 43758.5453); }\nvoid fragment() {\n\tvec2 uv = UV * tiles;\n\tvec2 cell = floor(uv);\n\tfloat crack = step(0.94, max(fract(uv.x + hash(cell.yy) * 0.5), fract(uv.y + hash(cell.xx) * 0.5)));\n\tfloat sparkle = step(0.985, hash(cell + floor(TIME * 2.0))) * 2.0;\n\tALBEDO = mix(vec3(0.72, 0.9, 1.0), vec3(1.0), crack * 0.6);\n\tALPHA = 0.62 + crack * 0.2;\n\tROUGHNESS = 0.05;\n\tMETALLIC = 0.1;\n\tSPECULAR = 0.9;\n\tEMISSION = vec3(0.6, 0.85, 1.0) * sparkle;\n}\n")); return value; }
 static V c_PUDDLE_SHADER() { static V value = V(String::utf8("\nshader_type spatial;\nrender_mode shadows_disabled;\nfloat hash(vec2 p) { return fract(sin(dot(p, vec2(12.9, 78.2))) * 43758.5453); }\nvoid fragment() {\n\tvec2 c = UV - 0.5;\n\tfloat r = length(c * vec2(1.0, 1.4));\n\tfloat edge = smoothstep(0.5, 0.36, r + hash(floor(UV * 10.0)) * 0.03);\n\tfloat ripple = sin(r * 60.0 - TIME * 3.0) * 0.5 + 0.5;\n\tALBEDO = vec3(0.18, 0.28, 0.42);\n\tROUGHNESS = 0.02;\n\tMETALLIC = 0.0;\n\tSPECULAR = 1.0;\n\tNORMAL_MAP = vec3(0.5 + ripple * 0.04, 0.5, 1.0);\n\tALPHA = edge * 0.85;\n}\n")); return value; }
 static V c_FLAG_SHADER() { static V value = V(String::utf8("\nshader_type spatial;\nrender_mode cull_disabled;\nuniform sampler2D art : source_color, filter_linear_mipmap;\nvoid vertex() {\n\tfloat w = UV.x;\n\tVERTEX.z += sin(TIME * 3.0 + UV.x * 6.0) * 0.18 * w;\n\tVERTEX.y += sin(TIME * 2.3 + UV.x * 4.0) * 0.05 * w;\n}\nvoid fragment() {\n\tvec4 c = texture(art, UV);\n\tALBEDO = c.rgb;\n\tROUGHNESS = 0.8;\n\tBACKLIGHT = c.rgb * 0.35;\n}\n")); return value; }
 Variant m_build(Variant l_game);
 Variant m_tile_mat(Variant l_t, Variant l_scale = V(1.0), Variant l_emission = V(0.0));
 static Variant m_flat_mat(Variant l_color, Variant l_emission = V(0.0), Variant l_roughness = V(0.6));
 Variant m_box(Variant l_size, Variant l_pos, Variant l_mat, Variant l_rot_deg = lastbell::get(lastbell::symbol("Vector3"), "ZERO"), Variant l_collide = V(false), Variant l_parent = V());
 Variant m_label3d(Variant l_text, Variant l_pos, Variant l_color, Variant l_pixel = V(0.01), Variant l_billboard = V(true), Variant l_size = V(int64_t(64)), Variant l_parent = V());
 static Variant m_paint_banner(Variant l_field, Variant l_crown);
 Variant m__build_shared();
 Variant m__build_bell(Variant l_at);
 Variant m__build_stoplight(Variant l_info);
 Variant m_facing_node(Variant l_pos, Variant l_yaw);
 Variant m_facing_label(Variant l_text, Variant l_pos, Variant l_yaw, Variant l_color, Variant l_pixel = V(0.012), Variant l_size = V(int64_t(96)));
 Variant m_animate(Variant l_fn);
 Variant m_cone(Variant l_pos, Variant l_yaw);
 Variant m_puddle(Variant l_p, Variant l_rng);
 Variant m_banner(Variant l_base, Variant l_field, Variant l_crown, Variant l_facing);
 Variant m_flag(Variant l_base, Variant l_height, Variant l_flag_size);
 Variant m_light_panel(Variant l_size, Variant l_pos, Variant l_color, Variant l_energy, Variant l_parent = V());
 Variant m_add_fire(Variant l_p);
 Variant m_chalk_decal(Variant l_kind, Variant l_pos, Variant l_size, Variant l_color, Variant l_rot_y = V(0.0));
 Variant m_chalk_text(Variant l_text, Variant l_pos, Variant l_color, Variant l_size = V(0.03), Variant l_rot_y = V(0.0));
 Variant m__build_prize_bank();
 Variant m_add_prize(Variant l_amount, Variant l_fraction);
 Variant m__update_prize_visual(Variant l_delta);
 Variant m__build_zone_wall();
 Variant m__update_zone_wall(Variant l_delta);
 Variant m__build_hazards();
 Variant m__build_potato();
 Variant m__build_it_marker();
 Variant m_set_chalkboard(Variant l_rules, Variant l_pending);
 Variant m_ring_bell();
 Variant m_update(Variant l_delta);
 Variant m__update_it_markers(Variant l_delta);
 Variant m_set_lava_level(Variant l_level, Variant l_visible_now);
 bool native_get(const StringName&,Variant&) const override;
 bool native_set(const StringName&,const Variant&) override;
 bool native_call(const StringName&,const std::vector<Variant>&,Variant&) override;
};
class LastBellProfileModel : public RefCounted, public NativeAccess {
 GDCLASS(LastBellProfileModel, RefCounted);
protected:
 static void _bind_methods();
public:
 LastBellProfileModel();
 ~LastBellProfileModel() { unregister_native(this); }
 Dictionary f_data;
 Variant get_data() const { return f_data; }
 void set_data(Variant value) { f_data = static_cast<Dictionary>(value);  }
 static V c_Catalog() { return lastbell::script("res://src/data/catalog.gd"); }
 static V c_Powers() { return lastbell::script("res://src/data/powers.gd"); }
 static V c_Ranks() { return lastbell::script("res://src/data/ranks.gd"); }
 static V c_Missions() { return lastbell::script("res://src/data/missions.gd"); }
 static V c_Modes() { return lastbell::script("res://src/data/modes.gd"); }
 static V c_Arenas() { return lastbell::script("res://src/data/arenas.gd"); }
 static V c_VERSION() { static V value = V(int64_t(1)); return value; }
 static V c_START_COINS() { static V value = V(int64_t(300)); return value; }
 Variant m__init();
 static Variant m_default_data();
 Variant m_load_from(Variant l_saved);
 static Variant m__coerce(Variant l_default_value, Variant l_value);
 Variant m_arena_choice();
 Variant m_set_arena(Variant l_id);
 Variant m_coins();
 Variant m_level();
 Variant m_xp();
 Variant m_rp();
 Variant m_rank();
 Variant m_look();
 static Variant m_xp_needed(Variant l_at_level);
 Variant m_add_coins(Variant l_amount);
 Variant m_spend(Variant l_amount);
 Variant m_add_xp(Variant l_amount);
 Variant m_owns(Variant l_id);
 Variant m_buy(Variant l_id, Variant l_price = lastbell::unary("-", V(int64_t(1))));
 Variant m_equip(Variant l_id);
 Variant m_set_appearance(Variant l_skin, Variant l_hair);
 Variant m_open_box(Variant l_box_id, Variant l_rng, Variant l_free = V(false));
 Variant m_power_level(Variant l_id);
 Variant m_unlocked_powers();
 Variant m_upgrade_power(Variant l_id);
 Variant m_loadout();
 Variant m_set_loadout(Variant l_slot, Variant l_id);
 Variant m_ensure_day(Variant l_today);
 Variant m_missions();
 Variant m_track(Variant l_event, Variant l_amount);
 Variant m_claim_mission(Variant l_index);
 static Variant m_day_number(Variant l_date);
 Variant m_daily_state(Variant l_today);
 Variant m_claim_daily(Variant l_today, Variant l_rng);
 Variant m_featured(Variant l_today);
 Variant m_apply_match(Variant l_report, Variant l_today);
 bool native_get(const StringName&,Variant&) const override;
 bool native_set(const StringName&,const Variant&) override;
 bool native_call(const StringName&,const std::vector<Variant>&,Variant&) override;
};
class LastBellSnapshot : public RefCounted, public NativeAccess {
 GDCLASS(LastBellSnapshot, RefCounted);
protected:
 static void _bind_methods();
public:
 LastBellSnapshot();
 ~LastBellSnapshot() { unregister_native(this); }
 static V c_Actor() { return lastbell::script("res://src/game/actor.gd"); }
 static V c_Rules() { return lastbell::script("res://src/data/rules.gd"); }
 static V c_HEADER() { static V value = V(int64_t(53)); return value; }
 static V c_PER_ACTOR() { static V value = V(int64_t(22)); return value; }
 static V c_PER_CHECKPOINT() { static V value = V(int64_t(7)); return value; }
 static V c_LOCAL_STATS() { static V value = V(int64_t(21)); return value; }
 static V c_PENALTIES() { static V value = lastbell::array({V(String::utf8("")), V(String::utf8("TAGGED!")), V(String::utf8("MOVED ON RED LIGHT!")), V(String::utf8("TOUCHED THE LAVA!")), V(String::utf8("OUTSIDE THE RECESS RING!")), V(String::utf8("FELL OUT OF THE YARD!")), V(String::utf8("STILL IT AT ZERO!"))}); return value; }
 static Variant m_pack(Variant l_g);
 static Variant m_for_player(Variant l_bytes, Variant l_g, Variant l_slot);
 static Variant m_apply(Variant l_g, Variant l_bytes);
 bool native_get(const StringName&,Variant&) const override;
 bool native_set(const StringName&,const Variant&) override;
 bool native_call(const StringName&,const std::vector<Variant>&,Variant&) override;
};
class LastBellRoomCode : public RefCounted, public NativeAccess {
 GDCLASS(LastBellRoomCode, RefCounted);
protected:
 static void _bind_methods();
public:
 LastBellRoomCode();
 ~LastBellRoomCode() { unregister_native(this); }
 static V c_ALPHABET() { static V value = V(String::utf8("ABCDEFGHJKLMNPQRSTUVWXYZ23456789")); return value; }
 static Variant m_encode(Variant l_address, Variant l_port, Variant l_nonce);
 static Variant m_decode(Variant l_code);
 static Variant m__checksum(Variant l_bytes);
 bool native_get(const StringName&,Variant&) const override;
 bool native_set(const StringName&,const Variant&) override;
 bool native_call(const StringName&,const std::vector<Variant>&,Variant&) override;
};
class LastBellUiKit : public RefCounted, public NativeAccess {
 GDCLASS(LastBellUiKit, RefCounted);
protected:
 static void _bind_methods();
public:
 LastBellUiKit();
 ~LastBellUiKit() { unregister_native(this); }
 static V& s__theme() {static V *value=new V(V());return *value;}
 static V& s__fonts() {static V *value=new V(lastbell::dictionary({}));return *value;}
 static V c_Icon() { return lastbell::script("res://src/ui/icon.gd"); }
 static V c_FONT_PATH() { static V value = V(String::utf8("res://assets/fonts/Fredoka.ttf")); return value; }
 static V c_BG() { static V value = lastbell::builtin("Color", {V(String::utf8("#211a36"))}); return value; }
 static V c_PANEL() { static V value = lastbell::builtin("Color", {V(0.15), V(0.12), V(0.27), V(0.97)}); return value; }
 static V c_PANEL_SOFT() { static V value = lastbell::builtin("Color", {V(0.15), V(0.12), V(0.27), V(0.94)}); return value; }
 static V c_PANEL_LIGHT() { static V value = lastbell::builtin("Color", {V(String::utf8("#44376c"))}); return value; }
 static V c_DARK() { static V value = lastbell::builtin("Color", {V(String::utf8("#19132a"))}); return value; }
 static V c_INK() { static V value = lastbell::builtin("Color", {V(String::utf8("#110d20"))}); return value; }
 static V c_PAPER() { static V value = lastbell::builtin("Color", {V(String::utf8("#fff4df"))}); return value; }
 static V c_GOLD() { static V value = lastbell::builtin("Color", {V(String::utf8("#ffd05b"))}); return value; }
 static V c_ORANGE() { static V value = lastbell::builtin("Color", {V(String::utf8("#efa35d"))}); return value; }
 static V c_RED() { static V value = lastbell::builtin("Color", {V(String::utf8("#f16d85"))}); return value; }
 static V c_BLUE() { static V value = lastbell::builtin("Color", {V(String::utf8("#6398ed"))}); return value; }
 static V c_GREEN() { static V value = lastbell::builtin("Color", {V(String::utf8("#44d397"))}); return value; }
 static V c_CYAN() { static V value = lastbell::builtin("Color", {V(String::utf8("#57d5ec"))}); return value; }
 static V c_PURPLE() { static V value = lastbell::builtin("Color", {V(String::utf8("#b397ea"))}); return value; }
 static V c_PINK() { static V value = lastbell::builtin("Color", {V(String::utf8("#ed93c2"))}); return value; }
 static V c_TEXT() { static V value = lastbell::builtin("Color", {V(String::utf8("#fff4df"))}); return value; }
 static V c_MUTED() { static V value = lastbell::builtin("Color", {V(String::utf8("#c0b7d7"))}); return value; }
 static Variant m_font(Variant l_weight = V(int64_t(600)));
 static Variant m_style(Variant l_color, Variant l_radius = V(int64_t(16)), Variant l_border = V(int64_t(0)), Variant l_border_color = lastbell::builtin("Color", {V(int64_t(1)), V(int64_t(1)), V(int64_t(1)), V(0.1)}), Variant l_padding = V(int64_t(12)));
 static Variant m_sticker(Variant l_color, Variant l_radius = V(int64_t(14)), Variant l_padding = V(int64_t(12)), Variant l_border = V(int64_t(1)), Variant l_border_color = c_MUTED());
 static Variant m_button_style(Variant l_color, Variant l_pressed = V(false), Variant l_radius = V(int64_t(14)));
 static Variant m_theme();
 static Variant m__circle_texture(Variant l_size, Variant l_color, Variant l_rim);
 static Variant m_label(Variant l_text, Variant l_size = V(int64_t(20)), Variant l_color = c_TEXT(), Variant l_weight = V(int64_t(600)), Variant l_outline = V(int64_t(0)));
 static Variant m_icon(Variant l_kind, Variant l_size = V(28.0), Variant l_color = c_TEXT());
 static Variant m_button(Variant l_text, Variant l_color = c_PANEL_LIGHT(), Variant l_min_size = lastbell::builtin("Vector2", {V(int64_t(0)), V(int64_t(58))}), Variant l_icon_kind = V(String::utf8("")), Variant l_font_size = V(int64_t(22)));
 static Variant m_paint_button(Variant l_b, Variant l_color);
 static Variant m_squash(Variant l_c, Variant l_target);
 static Variant m_panel(Variant l_color = c_PANEL(), Variant l_radius = V(int64_t(20)), Variant l_padding = V(int64_t(16)), Variant l_border = V(int64_t(2)), Variant l_border_color = lastbell::builtin("Color", {V(int64_t(1)), V(int64_t(1)), V(int64_t(1)), V(0.08)}));
 static Variant m_hbox(Variant l_separation = V(int64_t(10)));
 static Variant m_vbox(Variant l_separation = V(int64_t(10)));
 static Variant m_margin(Variant l_child, Variant l_left = V(int64_t(0)), Variant l_top = V(int64_t(0)), Variant l_right = V(int64_t(0)), Variant l_bottom = V(int64_t(0)));
 static Variant m_spacer(Variant l_width = V(0.0), Variant l_height = V(0.0), Variant l_expand = V(false));
 static Variant m_progress(Variant l_color = c_GOLD(), Variant l_height = V(14.0), Variant l_max_value = V(1.0));
 static Variant m_chip(Variant l_text, Variant l_color = c_PANEL(), Variant l_icon_kind = V(String::utf8("")), Variant l_icon_color = c_GOLD(), Variant l_size = V(int64_t(20)));
 static Variant m_chip_text(Variant l_chip_node, Variant l_text);
 static Variant m_title_label(Variant l_text, Variant l_size = V(int64_t(44)), Variant l_color = c_TEXT());
 static Variant m_pop(Variant l_c, Variant l_from = V(0.6), Variant l_duration = V(0.32));
 static Variant m_fade_in(Variant l_c, Variant l_duration = V(0.25), Variant l_delay = V(0.0));
 static Variant m_slide_in(Variant l_c, Variant l_offset = lastbell::builtin("Vector2", {V(int64_t(0)), V(int64_t(40))}), Variant l_duration = V(0.35), Variant l_delay = V(0.0));
 static Variant m_count_to(Variant l_l, Variant l_from, Variant l_to, Variant l_duration = V(1.0), Variant l_template = V(String::utf8("%d")), Variant l_sound = V(String::utf8("")));
 static Variant m_pulse(Variant l_c, Variant l_amount = V(1.08), Variant l_duration = V(0.6));
 static Variant m_format_number(Variant l_n);
 static Variant m_format_time(Variant l_seconds);
 bool native_get(const StringName&,Variant&) const override;
 bool native_set(const StringName&,const Variant&) override;
 bool native_call(const StringName&,const std::vector<Variant>&,Variant&) override;
};
class LastBellIcon : public Control, public NativeAccess {
 GDCLASS(LastBellIcon, Control);
protected:
 static void _bind_methods();
public:
 LastBellIcon();
 ~LastBellIcon() { unregister_native(this); }
 static V& s__cache() {static V *value=new V(lastbell::dictionary({}));return *value;}
 String f_kind;
 Variant get_kind() const { return f_kind; }
 void set_kind(Variant value) { f_kind = static_cast<String>(value); queue_redraw(); }
 Variant f_color;
 Variant get_color() const { return f_color; }
 void set_color(Variant value) { f_color = value; queue_redraw(); }
 static V c_INK() { static V value = lastbell::builtin("Color", {V(String::utf8("#0b0718"))}); return value; }
 Variant m__draw();
 Variant m__draw_shape(Variant l_shape, Variant l_o, Variant l_s, Variant l_c, Variant l_grow);
 static Variant m_cached_textures();
 static Variant m__shape_color(Variant l_shape, Variant l_base);
 static Variant m_texture(Variant l_kind_name, Variant l_px = V(int64_t(64)), Variant l_tint = lastbell::get(lastbell::symbol("Color"), "WHITE"));
 static Variant m__inside(Variant l_shape, Variant l_p);
 static Variant m__poly(Variant l_points, Variant l_extra = lastbell::dictionary({}));
 static Variant m__rect(Variant l_x, Variant l_y, Variant l_w, Variant l_h, Variant l_extra = lastbell::dictionary({}));
 static Variant m__circle(Variant l_x, Variant l_y, Variant l_r, Variant l_extra = lastbell::dictionary({}));
 static Variant m__ring(Variant l_x, Variant l_y, Variant l_r, Variant l_w, Variant l_extra = lastbell::dictionary({}));
 static Variant m__arc(Variant l_x, Variant l_y, Variant l_r, Variant l_w, Variant l_a0, Variant l_a1, Variant l_extra = lastbell::dictionary({}));
 static Variant m__line(Variant l_ax, Variant l_ay, Variant l_bx, Variant l_by, Variant l_w = V(0.12), Variant l_extra = lastbell::dictionary({}));
 static Variant m__star_points(Variant l_cx, Variant l_cy, Variant l_outer, Variant l_inner, Variant l_points = V(int64_t(5)));
 static Variant m__heart_points(Variant l_cx, Variant l_cy, Variant l_s);
 static Variant m_shapes(Variant l_name);
 bool native_get(const StringName&,Variant&) const override;
 bool native_set(const StringName&,const Variant&) override;
 bool native_call(const StringName&,const std::vector<Variant>&,Variant&) override; void _draw() override {m__draw();}
};
class LastBellItemThumb : public Control, public NativeAccess {
 GDCLASS(LastBellItemThumb, Control);
protected:
 static void _bind_methods();
public:
 LastBellItemThumb();
 ~LastBellItemThumb() { unregister_native(this); }
 String f_item_id;
 Variant get_item_id() const { return f_item_id; }
 void set_item_id(Variant value) { f_item_id = static_cast<String>(value);  }
 String f_box_id;
 Variant get_box_id() const { return f_box_id; }
 void set_box_id(Variant value) { f_box_id = static_cast<String>(value);  }
 Dictionary f_base_look;
 Variant get_base_look() const { return f_base_look; }
 void set_base_look(Variant value) { f_base_look = static_cast<Dictionary>(value);  }
 double f__clock;
 Variant get__clock() const { return f__clock; }
 void set__clock(Variant value) { f__clock = static_cast<double>(value);  }
 static V c_Catalog() { return lastbell::script("res://src/data/catalog.gd"); }
 static V c_Icon() { return lastbell::script("res://src/ui/icon.gd"); }
 Variant m__init();
 Variant m__process(Variant l_delta);
 Variant m__draw();
 Variant m__r(Variant l_o, Variant l_s, Variant l_x, Variant l_y, Variant l_w, Variant l_h, Variant l_color);
 Variant m__draw_kid(Variant l_o, Variant l_s, Variant l_look, Variant l_focus);
 Variant m__draw_hat(Variant l_o, Variant l_s, Variant l_kind, Variant l_color);
 Variant m__draw_trail(Variant l_o, Variant l_s, Variant l_colors);
 bool native_get(const StringName&,Variant&) const override;
 bool native_set(const StringName&,const Variant&) override;
 bool native_call(const StringName&,const std::vector<Variant>&,Variant&) override; void _draw() override {m__draw();} void _process(double delta) override {m__process(V(delta));}
};
}
