#include "generated/gameplay.hpp"
#include <godot_cpp/classes/character_body3d.hpp>
#include <godot_cpp/classes/multi_mesh_instance3d.hpp>
#include <godot_cpp/classes/multi_mesh.hpp>
#include <godot_cpp/classes/random_number_generator.hpp>
#include <godot_cpp/classes/world3d.hpp>
#include <godot_cpp/classes/physics_direct_space_state3d.hpp>
#include "audio.hpp"
#include <godot_cpp/classes/input.hpp>

namespace lastbell {
static bool actor_alive(LastBellMatchState *state,int64_t id){return id>=0&&id<state->f_alive.size()&&bool(state->f_alive[id]);}
Variant fast_game_nearest_it(LastBellSimulation *g,Variant actor_value,Variant max_distance_value){
    auto a=Object::cast_to<LastBellActor>((Object*)actor_value);auto state=Object::cast_to<LastBellMatchState>((Object*)g->f_match_state);auto me=Object::cast_to<CharacterBody3D>((Object*)a->f_body)->get_global_position();double distance=max_distance_value;LastBellActor *best=nullptr;
    Array ids=g->f_it_ids.keys();
    for(int i=0;i<ids.size();++i){int64_t id=ids[i];if(!actor_alive(state,id))continue;auto other=Object::cast_to<LastBellActor>((Object*)g->f_actors[id]);if(other==a)continue;double d=Object::cast_to<CharacterBody3D>((Object*)other->f_body)->get_global_position().distance_to(me);if(d<distance){distance=d;best=other;}}
    return best?Variant(best):Variant();
}
Variant fast_game_nearest_target(LastBellSimulation *g,Variant actor_value){
    auto a=Object::cast_to<LastBellActor>((Object*)actor_value);auto state=Object::cast_to<LastBellMatchState>((Object*)g->f_match_state);auto me=Object::cast_to<CharacterBody3D>((Object*)a->f_body)->get_global_position();double distance=INFINITY;LastBellActor *best=nullptr;bool tag=g->f_it_ids.has(a->f_id)&&actor_alive(state,a->f_id);
    for(int i=0;i<g->f_actors.size();++i){auto other=Object::cast_to<LastBellActor>((Object*)g->f_actors[i]);if(other==a||!actor_alive(state,other->f_id)||other->f_protection>0)continue;if(a->f_is_bot&&(other->f_sneak_t>0||other->f_shield_t>0))continue;if(tag&&((g->f_it_ids.has(other->f_id)&&actor_alive(state,other->f_id))||(other->f_id==a->f_last_tagger&&a->f_no_tag_back>0)))continue;double d=Object::cast_to<CharacterBody3D>((Object*)other->f_body)->get_global_position().distance_squared_to(me);if(d<distance){distance=d;best=other;}}
    return best?Variant(best):Variant();
}
Variant fast_game_clear_line(LastBellSimulation *g,Variant from,Variant to,Variant exclude){
    if(g->ray_query.is_null()){g->ray_query.instantiate();g->ray_query->set_collision_mask(1);}
    g->ray_query->set_from(from);g->ray_query->set_to(to);g->ray_query->set_exclude(exclude);
    return g->get_world_3d()->get_direct_space_state()->intersect_ray(g->ray_query).is_empty();
}
Variant fast_game__update_actor(LastBellSimulation *g,Variant actor_value,Variant delta_value){
    auto a=Object::cast_to<LastBellActor>((Object*)actor_value);auto state=Object::cast_to<LastBellMatchState>((Object*)g->f_match_state);double delta=delta_value;
    auto alive=[&](){return a->f_id>=0&&a->f_id<state->f_alive.size()&&bool(state->f_alive[a->f_id]);};
    if(!alive())return Variant();
    double *timers[]={&a->f_checkpoint_cd,&a->f_hit_cd,&a->f_rule_cd,&a->f_stun,&a->f_no_tag_back,&a->f_jump_buffer,&a->f_protection,&a->f_impact_cd,&a->f_pass_cd,&a->f_pass_back_cd,&a->f_red_reaction};
    for(auto timer:timers)*timer=std::max(0.0,*timer-delta);
    if(a->f_combo_t>0){a->f_combo_t-=delta;if(a->f_combo_t<=0)a->f_combo=0;}
    auto powers=Object::cast_to<LastBellPowerSystem>((Object*)g->f_powers);fast_power_system_tick(powers,actor_value,delta_value);
    if(a->f_attack_windup>0){a->f_attack_windup=std::max(a->f_attack_windup-delta,0.0);if(a->f_attack_windup<=0)g->m__resolve_attack(actor_value);}
    auto body=Object::cast_to<CharacterBody3D>((Object*)a->f_body);auto rig=Object::cast_to<Node3D>((Object*)a->f_rig);
    bool frozen=g->m_is_frozen();Vector3 wish=(!a->f_is_player&&(a->f_peer_id<=1||String(get(g->f_network,"mode"))!=String("host")))?fast_bot_wish(Variant(g),actor_value,delta_value):g->m__control_wish(actor_value,delta_value);
    if(frozen){if((wish.length()>0.15||a->f_jump_buffer>0)&&!a->f_red_penalized){a->f_red_penalized=true;g->m__rule_break(actor_value,String("MOVED ON RED LIGHT!"),false);if(a->f_is_player)invoke(g->f_hud,"red_caught",{});}wish=Vector3();a->f_move_vel=Vector3();a->f_jump_buffer=0;if(!alive())return Variant();}
    else if(a->f_is_bot)powers->m_bot_think(actor_value,delta_value);
    bool floor=body->is_on_floor();bool ice=g->f_rules.has(String("ICE FLOOR"));bool it=g->f_it_ids.has(a->f_id)&&alive();
    double speed=7.2*(a->f_giant?0.62:1.0);if(it)speed*=1.08;if(a->f_sneak_t>0)speed*=1.2;
    // Ground: quick start, quicker stop, extra grip when reversing. Air: steerable but
    // momentum-preserving. Ice keeps its low traction in every case.
    Vector3 target=wish*speed;
    bool steering=target.length_squared()>0.01;
    double accel;
    if(floor){
        accel=steering?62.0:78.0;
        if(steering&&a->f_move_vel.length_squared()>1.0&&a->f_move_vel.normalized().dot(target.normalized())<-0.2)accel*=1.6;
        if(ice)accel=steering?5.5:3.0;
    } else accel=steering?26.0:6.0;
    if(a->f_stun>0)accel*=0.25;
    a->f_move_vel=a->f_move_vel.move_toward(target,accel*delta);a->f_knock=a->f_knock.move_toward(Vector3(),(ice&&a->f_dash_t<=0?5.0:(floor?20.0:9.0))*delta);
    a->f_mantle_cd=std::max(0.0,a->f_mantle_cd-delta);
    bool held=a->f_is_player?Input::get_singleton()->is_action_pressed("jump"):(a->f_peer_id>1?a->f_control_jump_held:true);
    double vy=body->get_velocity().y;
    if(floor){a->f_coyote=0.12;a->f_air_time=0;if(vy<=0)vy=-0.5;}
    else {
        a->f_coyote=std::max(a->f_coyote-delta,0.0);a->f_air_time+=delta;
        // Rising gravity is unchanged so jump height (and bot navigation) stays the same;
        // a softer apex and a faster fall make jumps feel snappier.
        double gravity=vy>0?26.0:34.0;if(std::abs(vy)<1.6)gravity*=0.72;
        vy=std::max(-42.0,vy-gravity*delta);
        // Releasing jump early cuts the arc for short hops.
        if(a->f_jump_held&&!held&&vy>3.0&&a->f_dash_t<=0)vy*=0.55;
    }
    a->f_jump_held=held&&(a->f_jump_held||vy>0);
    if(a->f_jump_buffer>0&&a->f_coyote>0&&!frozen){vy=9.4*(a->f_giant?1.15:1.0);a->f_jump_buffer=0;a->f_coyote=0;a->f_jump_held=held;if(a->f_is_player)invoke(autoload(g,"Sfx"),"play",{String("jump"),1.0,-10.0});}
    Vector3 horizontal(a->f_move_vel.x+a->f_knock.x,0,a->f_move_vel.z+a->f_knock.z);
    // Ledge assist: pushing into a one-block ledge near the top of a jump pulls you up.
    if(!floor&&!frozen&&a->f_mantle_cd<=0&&vy<3.5&&vy>-9.0&&steering&&body->is_on_wall()&&a->f_air_time>0.08) {
        Transform3D from=body->get_global_transform();
        Vector3 probe=target.normalized()*0.45;
        Transform3D raised=from;raised.origin.y+=1.05;
        if(bool(body->call("test_move",from,probe))&&!bool(body->call("test_move",from,Vector3(0,1.05,0)))&&!bool(body->call("test_move",raised,probe))){
            vy=6.2;a->f_mantle_cd=0.45;a->f_move_vel=a->f_move_vel.limit_length(speed*0.8);
        }
    }
    // Small curbs are traversable; full voxel ledges still require a jump.
    if(floor && vy<=0 && horizontal.length_squared()>.25 && a->f_knock.length_squared()<1 && !frozen) {
        Transform3D from=body->get_global_transform();
        Vector3 motion=horizontal*delta;
        if(bool(body->call("test_move",from,motion)) && !bool(body->call("test_move",from,Vector3(0,.38,0)))) {
            Transform3D raised=from; raised.origin.y+=.38;
            if(!bool(body->call("test_move",raised,motion)))body->set_global_position(raised.origin);
        }
    }
    body->set_velocity(horizontal+Vector3(0,vy,0));body->move_and_slide();Vector3 velocity=body->get_velocity(),hv(velocity.x,0,velocity.z);
    if(a->f_is_player) {
        auto audio=Object::cast_to<LastBellAudio>((Object*)autoload(g,"Sfx"));
        if(audio) {
            if(!floor&&body->is_on_floor()&&vy<-4){
                audio->play("land",std::clamp(1.15+vy*0.012,0.8,1.1),std::clamp(-22.0-vy*0.6,-18.0,-5.0));
                if(vy<-13)invoke(g->f_cam,"add_shake",{std::clamp(-vy*0.006,0.05,0.18)});
            }
            a->f_footstep_time-=delta;
            if(body->is_on_floor()&&hv.length_squared()>4&&!frozen&&a->f_footstep_time<=0) {
                a->f_footstep_time=std::clamp(2.2/double(hv.length()),.18,.4);
                audio->play("step",ice?1.25:1.0,-19.0);
            }
        }
    }
    Vector3 rotation=rig->get_rotation();
    if(a->f_is_player||a->f_peer_id>1){double yaw=a->f_is_player?double(get(g->f_cam,"yaw")):a->f_control_yaw;double pitch=a->f_is_player?-double(get(g->f_cam,"pitch")):a->f_control_pitch;double facing=wish.length_squared()>0.04?std::atan2(-wish.x,-wish.z):yaw;if(a->f_attack_windup>0)facing=yaw;if(a->f_dash_t<=0){rotation.y=UtilityFunctions::lerp_angle(rotation.y,facing,1.0-std::exp(-18.0*delta));rig->set_rotation(rotation);}a->f_control_yaw=yaw;a->f_control_pitch=pitch;invoke(a->f_rig,"look_toward",{yaw,pitch});}
    else if(a->f_move_vel.length()>0.4&&a->f_dash_t<=0){rotation.y=UtilityFunctions::lerp_angle(rotation.y,std::atan2(-a->f_move_vel.x,-a->f_move_vel.z),std::clamp(delta*12.0,0.0,1.0));rig->set_rotation(rotation);}
    invoke(a->f_rig,"animate",{delta,double(hv.length()),body->is_on_floor(),frozen});invoke(a->f_rig,"set_protected",{a->f_protection>0||(it&&a->f_no_tag_back>0)});
    Vector3 pos=body->get_global_position();if(body->is_on_floor()&&pos.y>=0.9)a->f_last_safe=pos;
    // IT countdown is shared per tag round (see game spec _update_tag_round).
    if(!g->f_practice_mode&&double(g->m_balance_time())>=120&&a->f_protection<=0){Vector2 center=get(LastBellSimulation::c_Balance(),"CENTER");if(Vector2(pos.x,pos.z).distance_to(center)>g->f_ring_radius){a->f_outside_time+=delta;double grace=invoke(LastBellSimulation::c_Balance(),"outside_grace",{state->f_sudden_death});if(a->f_outside_time>=grace){g->m__rule_break(actor_value,String("OUTSIDE THE RECESS RING!"),false);a->f_outside_time=0;}}else a->f_outside_time=0;}
    if(bool(g->m_lava_hot())&&body->is_on_floor()&&pos.y<g->f_lava_level+0.25)g->m__rule_break(actor_value,String("TOUCHED THE LAVA!"),true);
    if(pos.y<-8)g->m__rule_break(actor_value,String("FELL OUT OF THE YARD!"),true);
    if(!a->f_is_player&&body->is_visible()){auto camera=Object::cast_to<Node3D>((Object*)g->f_camera);double distance=camera->get_global_position().distance_to(pos);set(a->f_badge,"visible",distance<13&&distance>2.5);set(a->f_badge,"modulate",it?get(LastBellSimulation::c_UiKit(),"RED"):Variant(Color(1,1,1,0.92)));}
    return Variant();
}
Variant fast_game__rebuild_nearby(LastBellSimulation *g){
    g->f_nearby_cells.clear();auto state=Object::cast_to<LastBellMatchState>((Object*)g->f_match_state);
    for(int i=0;i<g->f_actors.size();++i){auto actor=Object::cast_to<LastBellActor>((Object*)g->f_actors[i]);if(!bool(state->m_is_alive(actor->f_id)))continue;auto body=Object::cast_to<CharacterBody3D>((Object*)actor->f_body);auto pos=body->get_position();Vector2i key(Math::floor(pos.x/8.0),Math::floor(pos.z/8.0));Array bucket=g->f_nearby_cells.get(key,Array());bucket.append(g->f_actors[i]);g->f_nearby_cells[key]=bucket;}
    return Variant();
}
Variant fast_game_nearby(LastBellSimulation *g,Variant position_value,Variant reach_value){
    Vector3 position=position_value;double reach=reach_value;int cx=Math::floor(position.x/8.0),cz=Math::floor(position.z/8.0),radius=std::ceil(reach/8.0);Array result;
    for(int x=cx-radius;x<=cx+radius;++x)for(int z=cz-radius;z<=cz+radius;++z){Array bucket=g->f_nearby_cells.get(Vector2i(x,z),Array());for(int i=0;i<bucket.size();++i)result.append(bucket[i]);}
    return result;
}
Variant fast_pickups__refresh_coin_mesh(LastBellPickups *p){
    auto node=Object::cast_to<MultiMeshInstance3D>((Object*)p->f__coin_mesh);auto mm=node->get_multimesh();Basis spin(Vector3(1,0,0),Math::PI/2.0);
    for(int i=0;i<mm->get_instance_count();++i){Dictionary coin=p->f_coins[i];if(!bool(coin["active"])){mm->set_instance_transform(i,Transform3D(Basis().scaled(Vector3()),Vector3()));continue;}double scale=int64_t(coin["value"])>1?1.5:1.0;Basis basis=Basis(Vector3(0,1,0),p->f__clock*3.0+i*0.7)*spin;double bob=std::sin(p->f__clock*4.0+i)*0.08;mm->set_instance_transform(i,Transform3D(basis.scaled(Vector3(scale,scale,scale)),Vector3(coin["position"])+Vector3(0,bob,0)));}
    return Variant();
}
Variant fast_pickups__update_coins(LastBellPickups *p,Variant delta_value){
    auto g=Object::cast_to<LastBellSimulation>((Object*)p->f_g);auto state=Object::cast_to<LastBellMatchState>((Object*)g->f_match_state);auto rng=Object::cast_to<RandomNumberGenerator>((Object*)g->f_rng);double delta=delta_value;p->f__group_timer-=delta;
    for(int i=0;i<p->f_coin_count;++i){Dictionary coin=p->f_coins[i];coin["delay"]=std::max(0.0,double(coin["delay"])-delta);}
    if(p->f__group_timer<=0){p->f__group_timer=rng->randf_range(0.8,1.6);p->m__spawn_group();}
    std::vector<LastBellActor*> magnets;
    for(int i=0;i<g->f_actors.size();++i){auto actor=Object::cast_to<LastBellActor>((Object*)g->f_actors[i]);if(actor->f_magnet_t>0&&actor_alive(state,actor->f_id))magnets.push_back(actor);}
    for(int i=0;i<p->f_coin_count;++i){Dictionary coin=p->f_coins[i];if(!bool(coin["active"]))continue;Vector3 position=coin["position"];
        for(auto actor:magnets){Vector3 target=Object::cast_to<CharacterBody3D>((Object*)actor->f_body)->get_global_position()+Vector3(0,0.9,0);if(target.distance_to(position)<9)position=position.move_toward(target,delta*14);}
        coin["position"]=position;Array nearby=fast_game_nearby(g,position,1.5);
        for(int j=0;j<nearby.size();++j){auto actor=Object::cast_to<LastBellActor>((Object*)nearby[j]);if(!actor_alive(state,actor->f_id))continue;double scale=actor->f_giant?1.6:1.0;Vector3 offset=Object::cast_to<CharacterBody3D>((Object*)actor->f_body)->get_global_position()+Vector3(0,0.75*scale,0)-position;if(Vector2(offset.x,offset.z).length()<0.95*scale&&std::abs(offset.y)<1.3*scale){coin["active"]=false;coin["delay"]=rng->randf_range(4,9);g->m_on_coin(Variant(actor),int64_t(coin["value"]),position);break;}}
    }
    return fast_pickups__refresh_coin_mesh(p);
}
Variant fast_power_system_tick(LastBellPowerSystem*,Variant actor_value,Variant delta_value){
    auto a=Object::cast_to<LastBellActor>((Object*)actor_value);double delta=delta_value;
    for(int i=0;i<a->f_power_cd.size();++i)a->f_power_cd[i]=std::max(0.0,double(a->f_power_cd[i])-delta);
    a->f_dash_t=std::max(0.0,a->f_dash_t-delta);a->f_magnet_t=std::max(0.0,a->f_magnet_t-delta);
    if(a->f_shield_t>0){a->f_shield_t=std::max(0.0,a->f_shield_t-delta);if(a->f_shield_t<=0)invoke(a->f_rig,"set_bubble",{Variant(false)});}
    if(a->f_sneak_t>0){a->f_sneak_t=std::max(0.0,a->f_sneak_t-delta);if(a->f_sneak_t<=0)invoke(a->f_rig,"set_ghost",{Variant(0.0)});}
    return Variant();
}
}
