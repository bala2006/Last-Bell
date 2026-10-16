#pragma once
#include "runtime.hpp"
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/classes/mesh_instance3d.hpp>
#include <godot_cpp/classes/node3d.hpp>

namespace lastbell {
// Native box mesher behind src/characters/cosmetics.gd. The accessory definitions stay
// declarative GDScript, but the per-piece vertex work (BoxMesh face transform, flat
// normals, SurfaceTool calls - three Variant dispatches per vertex) runs here. Building
// 50 classmates' hats, packs and emblems cost ~158 ms in GDScript for the same geometry.
// The unit BoxMesh faces are handed in by GDScript because the trimmed godot-cpp build
// profile does not bind BoxMesh; a BoxMesh face set is just the unit set scaled per axis.
class LastBellMeshKit : public godot::RefCounted {
    GDCLASS(LastBellMeshKit, godot::RefCounted);
public:
    struct Piece {
        godot::Vector3 size;
        godot::Vector3 center;
        godot::Color color;
        godot::Vector3 rotation;
        bool emissive;
    };
protected:
    static void _bind_methods();
public:
    void reset();
    void box(godot::Vector3 size, godot::Vector3 center, godot::Color color, bool emissive, godot::Vector3 rotation_deg);
    int64_t box_count() const { return int64_t(pieces.size()); }
    godot::MeshInstance3D *commit(godot::Node3D *parent, bool emissive, const godot::PackedVector3Array &unit_faces);
    std::vector<Piece> pieces;
};
}
