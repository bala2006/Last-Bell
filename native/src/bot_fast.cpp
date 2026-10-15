#include "generated/gameplay.hpp"
#include "voxel_kernel.hpp"
#include <godot_cpp/classes/character_body3d.hpp>
#include <godot_cpp/classes/random_number_generator.hpp>

namespace lastbell {
static CharacterBody3D *body(LastBellActor *a) {return Object::cast_to<CharacterBody3D>((Object*)a->f_body);}
static bool alive(LastBellMatchState *state,int64_t id) {return id>=0&&id<state->f_alive.size()&&bool(state->f_alive[id]);}
static bool it(LastBellSimulation *g,LastBellMatchState *state,int64_t id) {return g->f_it_ids.has(id)&&alive(state,id);}

Variant fast_bot_goal(Variant game_value,Variant actor_value,Variant me_value) {
    auto g=Object::cast_to<LastBellSimulation>((Object*)game_value);
    auto a=Object::cast_to<LastBellActor>((Object*)actor_value);
    auto state=Object::cast_to<LastBellMatchState>((Object*)g->f_match_state);
    auto pickups=Object::cast_to<LastBellPickups>((Object*)g->f_pickups);
    auto nav=Object::cast_to<LastBellNavigation>((Object*)g->f_navigation);
    Vector3 me=me_value;Vector2 center(0.5,0.5);double ring=g->f_ring_radius,best=INFINITY;Vector3 target(center.x,4,center.y);
    for(int i=0;i<pickups->f_checkpoints.size();++i){Dictionary checkpoint=pickups->f_checkpoints[i];if(!bool(checkpoint["active"]))continue;Vector3 spot=checkpoint["position"];double cost=me.distance_to(spot)+double((i+a->f_id)%7)*2.0;if(cost<best){best=cost;target=spot;}}
    for(int i=0;i<pickups->f_coins.size();++i){Dictionary coin=pickups->f_coins[i];if(!bool(coin["active"]))continue;Vector3 p=coin["position"];double d=me.distance_to(p);if(d>14)continue;double cost=d+UtilityFunctions::lerpf(9,3,a->f_skill)-(int64_t(coin["value"])>1?4:0);if(cost<best){best=cost;target=p-Vector3(0,0.75,0);}}
    if(g->f_rules.has(String("FLOOR IS LAVA"))&&me.y<0.9)return nav->m_nearest_safe(me,a->f_giant);
    if(Vector2(me.x,me.z).distance_to(center)>ring-2){Vector2 inward=(Vector2(me.x,me.z)-center).normalized()*std::max(0.0,ring-5)+center;return Vector3(inward.x,me.y,inward.y);}
    if(g->f_potato_holder==a->f_id||it(g,state,a->f_id)){Variant prey_value=g->m_nearest_target(actor_value);auto prey=Object::cast_to<LastBellActor>((Object*)prey_value);return prey?body(prey)->get_global_position():target;}
    Variant threat_value=g->m_nearest_it(actor_value,6.0);auto threat=Object::cast_to<LastBellActor>((Object*)threat_value);
    if(threat){Vector3 position=body(threat)->get_global_position();double d=position.distance_to(me);if(d<4+a->f_skill*1.5){Vector3 away=(me-position).normalized();if(d<2.5){auto rig=Object::cast_to<Node3D>((Object*)a->f_rig);Vector3 rotation=rig->get_rotation();rotation.y=std::atan2(away.x,away.z);rig->set_rotation(rotation);g->m_attack(actor_value);}return me+away*7;}}
    if(best==INFINITY&&!state->f_sudden_death)target+=Vector3(std::cos(a->f_id*2.4+g->f_round_clock*0.15),0,std::sin(a->f_id*2.4+g->f_round_clock*0.15))*std::min(12.0,ring*0.5);
    if(Vector2(target.x,target.z).distance_to(center)>ring-1)target=Vector3(center.x,4,center.y);
    return target;
}

Variant fast_bot_wish(Variant game_value,Variant actor_value,Variant delta_value) {
    auto g=Object::cast_to<LastBellSimulation>((Object*)game_value);
    auto a=Object::cast_to<LastBellActor>((Object*)actor_value);
    auto state=Object::cast_to<LastBellMatchState>((Object*)g->f_match_state);
    auto rng=Object::cast_to<RandomNumberGenerator>((Object*)g->f_rng);
    auto motor=body(a);Vector3 me=motor->get_global_position();double delta=delta_value;
    bool red_soon=g->f_rules.has(String("RED LIGHT"))&&(g->f_red_light||g->f_red_timer<=1);
    if(red_soon&&a->f_red_reaction<=0)return Vector3();
    a->f_think_timer-=delta;
    if(a->f_think_timer<=0){a->f_think_timer=rng->randf_range(0.3,0.55)*UtilityFunctions::lerpf(1.3,0.85,a->f_skill);a->f_ai_target=fast_bot_goal(game_value,actor_value,me);}
    Vector3 goal=a->f_ai_target,offset=goal-me;
    if(offset.length()<3.1&&(it(g,state,a->f_id)||g->f_potato_holder==a->f_id)){auto rig=Object::cast_to<Node3D>((Object*)a->f_rig);Vector3 rotation=rig->get_rotation();rotation.y=std::atan2(-offset.x,-offset.z);rig->set_rotation(rotation);if(g->f_potato_holder==a->f_id)g->m_try_pass_potato(actor_value);if(it(g,state,a->f_id))g->m_attack(actor_value);}
    a->f_repath-=delta;
    a->f_stuck=me.distance_to(a->f_previous_position)<0.012&&a->f_move_vel.length()>0.5?a->f_stuck+delta:0;
    a->f_previous_position=me;bool lava=g->m_lava_hot();a->f_direct_timer-=delta;
    if(a->f_direct_timer<=0||goal.distance_squared_to(a->f_direct_goal)>4||motor->is_on_wall()){a->f_direct_timer=0.2+double(a->f_id%5)*0.025;a->f_direct_goal=goal;a->f_direct_clear=false;if(std::abs(offset.y)<0.35&&offset.length_squared()<576&&!lava)a->f_direct_clear=g->m_clear_line(me+Vector3(0,0.8,0),goal+Vector3(0,0.8,0));}
    if(a->f_direct_clear&&std::abs(offset.y)<0.35&&!lava){offset.y=0;return offset.length_squared()>0.1225?offset.normalized():Vector3();}
    if((a->f_repath<=0||a->f_stuck>0.8)&&g->f_path_budget>0){--g->f_path_budget;auto nav=Object::cast_to<LastBellNavigation>((Object*)g->f_navigation);a->f_path=nav->m_route(me,goal,a->f_giant);a->f_path_index=0;a->f_repath=rng->randf_range(1.5,2.3);a->f_stuck=0;}
    while(a->f_path_index<a->f_path.size()){Vector3 waypoint=a->f_path[a->f_path_index];if(Vector2(waypoint.x-me.x,waypoint.z-me.z).length()>0.5||std::abs(waypoint.y-me.y)>0.6)break;++a->f_path_index;}
    if(a->f_path_index>=a->f_path.size())return Vector3();
    Vector3 next=a->f_path[a->f_path_index],steer=next-me;bool gap=false;
    if(motor->is_on_floor()&&steer.length()>1.3){Vector3 ahead=me+Vector3(steer.x,0,steer.z).normalized()*0.8;auto world=Object::cast_to<LastBellVoxelKernel>((Object*)g->f_world);gap=world->get_block(Math::floor(ahead.x),Math::floor(me.y)-1,Math::floor(ahead.z))==0;}
    if(motor->is_on_floor()&&(next.y>me.y+0.35||gap||motor->is_on_wall()))a->f_jump_buffer=0.12;
    steer.y=0;Vector3 separation;Array nearby=fast_game_nearby(g,me,1.2);
    for(int i=0;i<nearby.size();++i){auto other=Object::cast_to<LastBellActor>((Object*)nearby[i]);if(other==a)continue;Vector3 away=me-body(other)->get_global_position();away.y=0;double distance=away.length();if(distance>0.05&&distance<1.1)separation+=away.normalized()*0.35;}
    return steer.length()>0.1?(steer.normalized()+separation).limit_length(1):Vector3();
}
}
