#include "voxel_kernel.hpp"
#include <godot_cpp/classes/array_mesh.hpp>
#include <godot_cpp/classes/mesh_instance3d.hpp>
#include <array>
#include <vector>

namespace lastbell {
namespace {
struct AssetTriangle { Vector3 p[3], n[3]; Color c[3]; int face; };
struct AssetSurface {
    PackedVector3Array positions, normals;
    PackedColorArray colors;
    PackedVector2Array block_ids;
    void append(const AssetTriangle &triangle, Vector3 origin, int block, const float *occlusion, float variation) {
        for (int k = 0; k < 3; ++k) {
            positions.append(triangle.p[k] + origin);
            normals.append(triangle.n[k]);
            const float shade = (0.82f + 0.18f * std::max(0.0f, triangle.n[k].y)) * occlusion[k] * variation;
            colors.append(triangle.c[k] * Color(shade, shade, shade));
            block_ids.append(Vector2(block, 0));
        }
    }
};
constexpr int directions[6][3] = {{1,0,0},{-1,0,0},{0,1,0},{0,-1,0},{0,0,1},{0,0,-1}};
}

Node3D *LastBellVoxelKernel::build_asset_mesh(Array templates, Ref<Material> opaque, Ref<Material> glass, Dictionary logs) {
    std::vector<std::vector<AssetTriangle>> shapes(45);
    for (int block = 1; block < 45 && block < templates.size(); ++block) {
        Ref<Mesh> mesh = templates[block];
        if (mesh.is_null()) continue;
        const AABB bounds = mesh->get_aabb();
        for (int s = 0; s < mesh->get_surface_count(); ++s) {
            Array arrays = mesh->surface_get_arrays(s);
            PackedVector3Array vertices = arrays[Mesh::ARRAY_VERTEX], normals = arrays[Mesh::ARRAY_NORMAL];
            PackedColorArray colors = arrays[Mesh::ARRAY_COLOR];
            PackedInt32Array indices = arrays[Mesh::ARRAY_INDEX];
            int count = indices.is_empty() ? vertices.size() : indices.size();
            for (int i = 0; i + 2 < count; i += 3) {
                AssetTriangle triangle;
                Vector3 normal;
                for (int k = 0; k < 3; ++k) {
                    int index = indices.is_empty() ? i + k : indices[i + k];
                    triangle.p[k] = (vertices[index] - bounds.position) / bounds.size;
                    triangle.n[k] = normals[index];
                    triangle.c[k] = colors.is_empty() ? Color(1,1,1) : colors[index];
                    normal += normals[index];
                }
                normal /= 3;
                int axis = normal.abs().max_axis_index();
                triangle.face = axis * 2 + (normal[axis] < 0 ? 1 : 0);
                shapes[block].push_back(triangle);
            }
        }
    }
    std::array<AssetSurface, 26> surfaces;
    auto occludes = [](int block) { return block > 0 && block != 8 && block != 12 && block != 35 && block != 36; };
    for (int y = -1; y < 25; ++y) for (int z = -80; z < 80; ++z) for (int x = -80; x < 80; ++x) {
        const int block = get_block(x, y, z);
        if (block <= 0 || block >= 45 || block == 8 || logs.has(Vector3i(x,y,z))) continue;
        bool visible[6], any = false;
        for (int face = 0; face < 6; ++face) {
            const auto &d = directions[face];
            int neighbor = get_block(x+d[0], y+d[1], z+d[2]);
            visible[face] = !occludes(neighbor) && !(block == 12 && neighbor == 12);
            any |= visible[face];
        }
        if (!any) continue;
        int slot = block == 12 ? 25 : ((z+80)/32)*5 + (x+80)/32;
        for (const auto &triangle : shapes[block]) if (visible[triangle.face]) {
            const int axis = triangle.face / 2;
            const int tangent_a = (axis + 1) % 3, tangent_b = (axis + 2) % 3;
            const auto &direction = directions[triangle.face];
            float occlusion[3];
            for (int k = 0; k < 3; ++k) {
                int cell[3] = {x + direction[0], y + direction[1], z + direction[2]};
                const int a = triangle.p[k][tangent_a] > 0.5f ? 1 : -1;
                const int b = triangle.p[k][tangent_b] > 0.5f ? 1 : -1;
                cell[tangent_a] += a;
                const bool side_a = occludes(get_block(cell[0], cell[1], cell[2]));
                cell[tangent_a] -= a;
                cell[tangent_b] += b;
                const bool side_b = occludes(get_block(cell[0], cell[1], cell[2]));
                cell[tangent_a] += a;
                const bool corner = occludes(get_block(cell[0], cell[1], cell[2]));
                occlusion[k] = side_a && side_b ? 0.58f : 1.0f - 0.14f * (side_a + side_b + corner);
            }
            const unsigned hash = unsigned(x) * 73856093u ^ unsigned(y) * 19349663u ^ unsigned(z) * 83492791u;
            const float variation = 0.96f + float(hash % 101) * 0.0008f;
            surfaces[slot].append(triangle, Vector3(x,y,z), block, occlusion, variation);
        }
    }
    auto root = memnew(Node3D);
    root->set_name("AssetArenaMesh");
    add_child(root);
    for (int slot = 0; slot < 26; ++slot) {
        auto &surface = surfaces[slot];
        if (surface.positions.is_empty()) continue;
        Array arrays; arrays.resize(Mesh::ARRAY_MAX);
        arrays[Mesh::ARRAY_VERTEX] = surface.positions;
        arrays[Mesh::ARRAY_NORMAL] = surface.normals;
        arrays[Mesh::ARRAY_COLOR] = surface.colors;
        arrays[Mesh::ARRAY_TEX_UV2] = surface.block_ids;
        Ref<ArrayMesh> mesh; mesh.instantiate();
        mesh->add_surface_from_arrays(Mesh::PRIMITIVE_TRIANGLES, arrays);
        mesh->surface_set_material(0, slot == 25 ? glass : opaque);
        auto instance = memnew(MeshInstance3D);
        instance->set_mesh(mesh);
        instance->set_name(slot == 25 ? String("Glass") : String("AssetChunk_") + String::num_int64(slot));
        instance->set_cast_shadows_setting(GeometryInstance3D::SHADOW_CASTING_SETTING_OFF);
        root->add_child(instance);
    }
    return root;
}
}
