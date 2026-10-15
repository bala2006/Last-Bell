#include "generated/gameplay.hpp"
#include <godot_cpp/classes/a_star3d.hpp>

namespace lastbell {
Variant restore_navigation_bake(LastBellNavigation *nav,Variant data_value){
    Dictionary data=data_value;nav->f_cells=data["cells"];nav->f__room=data["room"];nav->f__safe_buckets=data["safe_buckets"];nav->f__lava=false;
    // Reserve the node capacity up front: AStar3D grows its internal hash maps as points are
    // added, and rehashing a multi-thousand-point graph dominates arena load time otherwise.
    auto restore=[](AStar3D *graph,Dictionary saved){graph->clear();PackedInt64Array ids=saved["ids"];PackedVector3Array positions=saved["positions"];Array connections=saved["connections"];graph->reserve_space(ids.size());for(int i=0;i<ids.size();++i)graph->add_point(ids[i],positions[i]);for(int i=0;i<ids.size();++i){PackedInt64Array neighbors=connections[i];for(int j=0;j<neighbors.size();++j)graph->connect_points(ids[i],neighbors[j],false);}};
    restore(Object::cast_to<AStar3D>((Object*)nav->f_graph),data["normal"]);restore(Object::cast_to<AStar3D>((Object*)nav->f_giant_graph),data["giant"]);return Variant();
}
}
