#include "generated/gameplay.hpp"
#include "voxel_kernel.hpp"
#include <godot_cpp/classes/a_star3d.hpp>

namespace lastbell {
Variant closest_navigation_fast(LastBellNavigation *n,Variant position_value,Variant graph_value) {
    Vector3 position=position_value;auto graph=Object::cast_to<AStar3D>((Object*)graph_value);
    int x=Math::floor(position.x),z=Math::floor(position.z);int64_t best=-1;double distance=INFINITY;
    for(int radius=0;radius<5;++radius){
        for(int dx=-radius;dx<=radius;++dx)for(int dz=-radius;dz<=radius;++dz){
            if(radius>0&&std::abs(dx)!=radius&&std::abs(dz)!=radius)continue;
            for(int y=0;y<9;++y){int64_t id=n->f_cells.get(Vector3i(x+dx,y,z+dz),int64_t(-1));
                if(id<0||!graph->has_point(id)||graph->is_point_disabled(id))continue;
                double d=graph->get_point_position(id).distance_squared_to(position);if(d<distance){distance=d;best=id;}
            }
        }
        if(best>=0&&distance<double((radius+1)*(radius+1)))return best;
    }
    return best>=0?best:graph->get_closest_point(position);
}
// Toggling the lava rule enables/disables points across the whole graph. Running that in
// native code keeps a single rule change from walking every point through the generated
// Variant dispatch, which otherwise shows up as a multi-millisecond hitch.
Variant fast_schoolyard_navigation_set_lava(LastBellNavigation *n,Variant enabled_value) {
    bool enabled=enabled_value;
    if(n->f__lava==enabled)return Variant();
    n->f__lava=enabled;
    auto graph=Object::cast_to<AStar3D>((Object*)n->f_graph);
    auto giant=Object::cast_to<AStar3D>((Object*)n->f_giant_graph);
    PackedInt64Array ids=graph->get_point_ids();
    for(int i=0;i<ids.size();++i){
        int64_t id=ids[i];
        bool disabled=enabled&&graph->get_point_position(id).y<0.9;
        graph->set_point_disabled(id,disabled);
        if(giant->has_point(id))giant->set_point_disabled(id,disabled);
    }
    return Variant();
}
Variant build_navigation_fast(LastBellNavigation *n,Variant world_value) {
    auto world=Object::cast_to<LastBellVoxelKernel>((Object*)world_value);
    auto graph=Object::cast_to<AStar3D>((Object*)n->f_graph);
    auto giant=Object::cast_to<AStar3D>((Object*)n->f_giant_graph);
    graph->clear();giant->clear();n->f_cells.clear();n->f__safe_buckets.clear();
    n->m__build_room(world_value);
    const auto room=n->f__room.ptr();
    auto clear=[&](int x,int y,int z,int height) {x+=80;y+=1;z+=80;if(x<0||z<0||y<0||x>=160||z>=160||y>=26)return true;return room[(y*160+z)*160+x]>=height;};
    std::vector<Vector3i> cells;
    std::unordered_map<int64_t,int64_t> ids;
    auto key=[](Vector3i c) {return int64_t(c.x+80)+(int64_t(c.z+80)<<8)+(int64_t(c.y+1)<<16);};
    for(int x=-77;x<78;++x)for(int z=-77;z<78;++z)for(int y=0;y<9;++y) {
        int block=world->get_block(x,y-1,z);
        if(block==0||block==8||!clear(x,y,z,2))continue;
        Vector3i cell(x,y,z);int64_t id=graph->get_available_point_id();
        n->f_cells[cell]=id;cells.push_back(cell);ids[key(cell)]=id;
        Vector3 position(x+0.5,y,z+0.5);graph->add_point(id,position);
        if(y>=1&&y<=7) {Vector2i bucket(Math::floor(position.x/8.0),Math::floor(position.z/8.0));Array values=n->f__safe_buckets.get(bucket,Array());values.append(id);n->f__safe_buckets[bucket]=values;}
        if(clear(x,y,z,3))giant->add_point(id,position);
    }
    auto jump_clear=[&](Vector3i a,Vector3i b,int height) {
        int distance=std::max(std::abs(a.x-b.x),std::abs(a.z-b.z));int top=std::max(a.y,b.y);
        for(int step=1;step<distance;++step) {Vector3 p=Vector3(a).lerp(Vector3(b),double(step)/distance);if(!clear(Math::round(p.x),top,Math::round(p.z),height+1))return false;}
        return b.y<=a.y||clear(a.x,a.y,a.z,height+1);
    };
    constexpr int directions[4][2]={{1,0},{-1,0},{0,-1},{0,1}};
    for(const auto &cell:cells) {
        int64_t id=ids[key(cell)];
        for(const auto &direction:directions)for(int distance=1;distance<5;++distance)for(int rise=-2;rise<2;++rise) {
            Vector3i other=cell+Vector3i(direction[0]*distance,rise,direction[1]*distance);
            auto found=ids.find(key(other));if(found==ids.end()||!jump_clear(cell,other,2))continue;
            graph->connect_points(id,found->second,false);
            if(distance<=3&&giant->has_point(id)&&giant->has_point(found->second)&&jump_clear(cell,other,3))giant->connect_points(id,found->second,false);
        }
    }
    return Variant();
}
}
