#pragma once
#include "runtime.hpp"
#include <godot_cpp/classes/material.hpp>
#include <godot_cpp/classes/static_body3d.hpp>

namespace lastbell {
class LastBellVoxelKernel : public Node3D, public NativeAccess {
    GDCLASS(LastBellVoxelKernel,Node3D);
    PackedByteArray cells;
protected:
    static void _bind_methods();
public:
    LastBellVoxelKernel();
    ~LastBellVoxelKernel() {unregister_native(this);}
    PackedByteArray get_cells() const {return cells;}
    void set_cells(PackedByteArray value) {cells=value;}
    void set_block(int64_t x,int64_t y,int64_t z,int64_t block);
    int64_t get_block(int64_t x,int64_t y,int64_t z) const;
    void fill(Vector3i from,Vector3i to,int64_t block);
    int64_t top_surface(int64_t x,int64_t z) const;
    int64_t organize_ground(int64_t soft,Dictionary edges,int64_t foundation);
    Node3D *build_native_mesh(Ref<Material> opaque,Ref<Material> glass,PackedInt32Array tiles,PackedByteArray solid,PackedByteArray occludes,Array corners,Array uvs,Array aos,Dictionary tree_logs);
    StaticBody3D *build_native_collision();
    Node3D *build_asset_mesh(Array templates, Ref<Material> opaque, Ref<Material> glass, Dictionary tree_logs);
    bool native_get(const StringName&,Variant&) const override;
    bool native_set(const StringName&,const Variant&) override;
    bool native_call(const StringName&,const std::vector<Variant>&,Variant&) override;
};
}
