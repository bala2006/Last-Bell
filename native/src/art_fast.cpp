// Hand-written hot paths for LastBellArenaArt: foliage/ground scatter and MultiMesh flush.
// The generated Variant code for these loops was slower than GDScript (100k+ instances).
#include "generated/gameplay.hpp"
#include "voxel_kernel.hpp"
#include <godot_cpp/classes/multi_mesh.hpp>
#include <godot_cpp/classes/multi_mesh_instance3d.hpp>
#include <godot_cpp/classes/random_number_generator.hpp>
#include <godot_cpp/classes/mesh.hpp>
#include <map>
#include <godot_cpp/classes/image.hpp>

namespace lastbell {
namespace {
struct Item { Transform3D transform; Color color; };
struct Group { std::string kind; std::vector<Item> items; };
std::map<const void *, std::map<std::string, Group>> &pending() { static auto *groups = new std::map<const void *, std::map<std::string, Group>>(); return *groups; }
constexpr int SX = 160, SY = 26, SZ = 160, OX = -80, OY = -1, OZ = -80;
constexpr int LEAVES = 8, GRASS = 1, PATH = 15, GRAVEL = 10;

void add(LastBellArenaArt *art, const std::string &kind, Vector3 pos, Vector3 scale, Vector3 rotation, Color color) {
    char key[96];
    snprintf(key, sizeof(key), "%s/%d/%d", kind.c_str(), int(std::floor(pos.x / 16.0)), int(std::floor(pos.z / 16.0)));
    auto &group = pending()[art][key];
    group.kind = kind;
    group.items.push_back({Transform3D(Basis::from_euler(rotation).scaled(scale), pos), color});
    art->f_instance_count += 1;
}
}

// Top-down minimap colours: one pixel per column, tinted by height.
Variant fast_minimap_terrain(Variant world_value, Variant palette_value) {
    auto world = Object::cast_to<LastBellVoxelKernel>((Object *)world_value);
    Dictionary palette = palette_value;
    if (!world) return Variant();
    PackedByteArray cells = world->get_cells();
    const uint8_t *raw = cells.ptr();
    Color fallback = Color::html("#5f9a46");
    Color table[256];
    for (int b = 0; b < 256; ++b) table[b] = palette.has(b) ? Color(palette[b]) : fallback;
    PackedByteArray rgb; rgb.resize(SX * SZ * 3);
    uint8_t *out = rgb.ptrw();
    for (int z = 0; z < SZ; ++z) for (int x = 0; x < SX; ++x) {
        int top = -1;
        for (int y = SY - 1; y >= 0; --y) if (raw[(y * SZ + z) * SX + x]) { top = y; break; }
        int block = top >= 0 ? raw[(top * SZ + z) * SX + x] : 0;
        double surface = top >= 0 ? top + OY + 1 : OY;
        Color c = table[block].lightened(std::clamp(surface * 0.03, 0.0, 0.3));
        uint8_t *p = out + (z * SX + x) * 3;
        p[0] = uint8_t(std::clamp(c.r, 0.0f, 1.0f) * 255); p[1] = uint8_t(std::clamp(c.g, 0.0f, 1.0f) * 255); p[2] = uint8_t(std::clamp(c.b, 0.0f, 1.0f) * 255);
    }
    return Image::create_from_data(SX, SZ, false, Image::FORMAT_RGB8, rgb);
}

Variant fast_arena_art__instance(LastBellArenaArt *art, Variant kind, Variant position, Variant scale, Variant rotation, Variant color) {
    add(art, String(kind).utf8().get_data(), position, scale, rotation, color);
    return Variant();
}

Variant fast_arena_art__flush(LastBellArenaArt *art) {
    auto &groups = pending()[art];
    for (auto &entry : groups) {
        Group &group = entry.second;
        Ref<MultiMesh> multimesh; multimesh.instantiate();
        multimesh->set_transform_format(MultiMesh::TRANSFORM_3D);
        multimesh->set_use_colors(true);
        String kind = String::utf8(group.kind.c_str());
        multimesh->set_mesh(art->f__meshes[kind]);
        multimesh->set_instance_count(int(group.items.size()));
        PackedFloat32Array buffer; buffer.resize(group.items.size() * 16);
        float *out = buffer.ptrw();
        for (size_t i = 0; i < group.items.size(); ++i) {
            const Transform3D &t = group.items[i].transform; const Color &c = group.items[i].color;
            float *row = out + i * 16;
            row[0] = t.basis.rows[0].x; row[1] = t.basis.rows[0].y; row[2] = t.basis.rows[0].z; row[3] = t.origin.x;
            row[4] = t.basis.rows[1].x; row[5] = t.basis.rows[1].y; row[6] = t.basis.rows[1].z; row[7] = t.origin.y;
            row[8] = t.basis.rows[2].x; row[9] = t.basis.rows[2].y; row[10] = t.basis.rows[2].z; row[11] = t.origin.z;
            row[12] = c.r; row[13] = c.g; row[14] = c.b; row[15] = c.a;
        }
        multimesh->set_buffer(buffer);
        auto node = memnew(MultiMeshInstance3D);
        node->set_multimesh(multimesh);
        node->set_material_override(art->f__materials[kind]);
        bool tree = group.kind == "leaf" || group.kind == "trunk";
        node->set_visibility_range_end(tree ? 110 : 70);
        node->set_cast_shadows_setting(tree ? GeometryInstance3D::SHADOW_CASTING_SETTING_ON : GeometryInstance3D::SHADOW_CASTING_SETTING_OFF);
        art->add_child(node);
        art->f_draw_batches += 1;
    }
    pending().erase(art);
    art->f__groups.clear();
    return Variant();
}

// Mirrors arena_art.gd build(): folded leaves, trunk branches and ground scatter.
Variant fast_arena_art_build(LastBellArenaArt *art, Variant world_value, Variant info_value) {
    auto world = Object::cast_to<LastBellVoxelKernel>((Object *)world_value);
    Dictionary info = info_value;
    art->set_name("ArenaDetails");
    Ref<RandomNumberGenerator> rng; rng.instantiate(); rng->set_seed(4815);
    art->m__build_resources();
    if (!world) return Variant();
    PackedByteArray cells = world->get_cells();
    const uint8_t *raw = cells.ptr();
    int leaf_count = 0;
    for (int i = 0; i < cells.size(); ++i) if (raw[i] == LEAVES) ++leaf_count;
    const int per_block = std::clamp(60000 / std::max(1, leaf_count), 4, 18);
    const Color leaf_a = Color::html("#3e722a"), leaf_b = Color::html("#729639");
    for (int i = 0; i < cells.size(); ++i) {
        if (raw[i] != LEAVES) continue;
        int x = i % SX + OX, z = (i / SX) % SZ + OZ, y = i / (SX * SZ) + OY;
        for (int j = 0; j < per_block; ++j) {
            double px = rng->randf(), py = rng->randf(), pz = rng->randf();
            Vector3 pos = Vector3(x, y, z) + Vector3(px, py, pz);
            double s = rng->randf_range(0.9, 1.5);
            double mix = rng->randf() * 0.6, dark = rng->randf() * 0.3;
            Color tint = leaf_a.lerp(leaf_b, mix).darkened(dark);
            double rx = rng->randf_range(-0.8, 0.8), ry = rng->randf() * Math::TAU, rz = rng->randf_range(-1, 1);
            Vector3 rot(rx, ry, rz);
            add(art, "leaf", pos, Vector3(s, s, s), rot, tint);
        }
    }
    Array trees = world->get("trees");
    for (int i = 0; i < trees.size(); ++i) {
        Dictionary tree = trees[i];
        Vector3 start = tree["position"]; double height = tree["height"];
        add(art, "trunk", start + Vector3(0, height * 0.5, 0), Vector3(0.92, height, 0.92), Vector3(), Color(1, 1, 1));
        for (int side : {-1, 1}) {
            Vector3 a = start + Vector3(0, height - 1.8, 0), b = start + Vector3(side * 1.2, height - 0.4, 0.4), offset = b - a;
            Basis basis(Quaternion(Vector3(0, 1, 0), offset.normalized()));
            add(art, "trunk", (a + b) * 0.5, Vector3(0.24, offset.length(), 0.24), basis.get_euler(), Color(1, 1, 1));
        }
    }
    const Color grass = Color::html("#849549"), pebble = Color::html("#aaa08a");
    const char *flowers[3] = {"white_flower", "gold_flower", "red_flower"};
    for (int x = OX + 2; x < OX + SX - 2; ++x) for (int z = OZ + 2; z < OZ + SZ - 2; ++z) {
        int y = int(world->top_surface(x, z));
        int block = int(world->get_block(x, y - 1, z));
        if (y > 7 || (block != GRASS && block != PATH && block != GRAVEL)) continue;
        double jx = rng->randf(), jz = rng->randf();
        Vector3 pos(x + jx, y + 0.02, z + jz);
        bool path_edge = world->get_block(x - 1, y - 1, z) == PATH || world->get_block(x + 1, y - 1, z) == PATH ||
                         world->get_block(x, y - 1, z - 1) == PATH || world->get_block(x, y - 1, z + 1) == PATH;
        if (block == GRASS && rng->randf() < (path_edge ? 0.8 : 0.34)) {
            double s = rng->randf_range(0.55, 1.1);
            double yaw = rng->randf() * Math::TAU;
            Color tint = grass.darkened(rng->randf() * 0.25);
            add(art, "grass", pos, Vector3(s, s, s), Vector3(0, yaw, 0), tint);
            if (rng->randf() < (path_edge ? 0.4 : 0.15)) {
                const char *kind = flowers[rng->randi_range(0, 2)];
                double f = rng->randf_range(0.65, 1.2);
                double yaw = rng->randf() * Math::TAU;
                add(art, kind, pos + Vector3(0.2, 0, 0.1), Vector3(f, f, f), Vector3(0, yaw, 0), Color(1, 1, 1));
            }
        }
        if ((block == PATH || block == GRAVEL) && rng->randf() < 0.2)
        {
            double sx = rng->randf_range(0.1, 0.24), sy = rng->randf_range(0.04, 0.09), sz = rng->randf_range(0.1, 0.2);
            double yaw = rng->randf() * Math::TAU;
            Color tint = pebble.darkened(rng->randf() * 0.25);
            add(art, "pebble", pos, Vector3(sx, sy, sz), Vector3(0, yaw, 0), tint);
        }
    }
    Array bunting = info.get("bunting", Array());
    for (int i = 0; i < bunting.size(); ++i) { Array span = bunting[i]; art->m__bunting(span[0], span[1]); }
    Array nets = info.get("nets", Array());
    for (int i = 0; i < nets.size(); ++i) art->m__net(nets[i]);
    return fast_arena_art__flush(art);
}
}
