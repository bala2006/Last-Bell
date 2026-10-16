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
#include <godot_cpp/classes/character_body3d.hpp>
#include <godot_cpp/classes/time.hpp>

namespace lastbell {
Variant fast_camera_rig__update_actor_visuals(LastBellCameraRig *cam) {
    auto game = Object::cast_to<LastBellSimulation>((Object *)cam->f_g);
    auto camera = Object::cast_to<Node3D>((Object *)cam->f_camera);
    const Vector3 camera_position = camera->get_global_position();
    for (int i = 0; i < game->f_actors.size(); ++i) {
        auto actor = Object::cast_to<LastBellActor>((Object *)game->f_actors[i]);
        auto body = Object::cast_to<CharacterBody3D>((Object *)actor->f_body);
        if (!body->is_visible()) continue;
        auto rig = Object::cast_to<LastBellAvatar>((Object *)actor->f_rig);
        const double scale = actor->f_giant ? 1.6 : 1.0;
        const double distance = camera_position.distance_to(body->get_global_position() + Vector3(0, 1.3 * scale, 0));
        const bool faded = distance < 1.6 * scale;
        if (rig->f__camera_faded != faded) rig->m_set_camera_faded(faded);
        auto root = Object::cast_to<Node3D>((Object *)rig->f__root);
        const bool detailed = distance < rig->f_detail_distance;
        if (root->is_visible() != detailed) {
            root->set_visible(detailed);
            Object::cast_to<Node3D>((Object *)rig->f__distant)->set_visible(!detailed);
        }
    }
    return Variant();
}

// Preserve the map symbols and 20 Hz refresh, with typed reads and clipped draws.
Variant fast_minimap__draw_map(LastBellMinimap *map) {
    auto game = Object::cast_to<LastBellSimulation>((Object *)map->f_game);
    Ref<Texture2D> terrain = map->f_terrain;
    if (!game || terrain.is_null()) return Variant();
    auto canvas = Object::cast_to<Control>((Object *)map->f__map);
    auto watched = Object::cast_to<LastBellActor>((Object *)game->m_camera_actor());
    const Vector3 center = watched ? Object::cast_to<CharacterBody3D>((Object *)watched->f_body)->get_global_position() : Vector3();
    const Vector2 size = map->get_size();
    const double pixels = size.x / 72.0;
    auto point = [&](Vector3 position) { return size * 0.5 + Vector2(position.x - center.x, position.z - center.z) * pixels; };
    auto visible = [&](Vector2 p, double margin) { return p.x > -margin && p.y > -margin && p.x < size.x + margin && p.y < size.y + margin; };
    const Color ink = Color::html("#110d20");
    const Color gold = Color::html("#ffd05b");
    const Color cyan = Color::html("#57d5ec");
    const Color red = Color::html("#f16d85");
    canvas->draw_texture_rect_region(terrain, Rect2(Vector2(), size), Rect2(center.x + 80 - 36, center.z + 80 - 36, 72, 72));
    if (bool(map->m__zone_active())) {
        Vector2 ring = point(Vector3(0.5, 0, 0.5));
        double radius = game->f_ring_radius * pixels;
        if (radius < size.x * 3.0) {
            canvas->draw_arc(ring, radius + size.x * 1.5, 0, Math::TAU, 96, Color(0.75, 0.05, 0.2, 0.38), size.x * 3.0, true);
            canvas->draw_arc(ring, radius, 0, Math::TAU, 128, ink, 5.0, true);
            canvas->draw_arc(ring, radius, 0, Math::TAU, 128, Color::html("#ff7ac3"), 3.0, true);
        }
    }
    if (bool(game->m_lava_hot())) {
        Array spots = game->f_map_info.get("safe_spots", Array());
        for (int i = 0; i < spots.size(); ++i) {
            Vector2 p = point(spots[i]);
            if (!visible(p, 5)) continue;
            canvas->draw_circle(p, 4.5, ink);
            canvas->draw_circle(p, 3.2, Color::html("#44d397"));
        }
    }
    auto pickups = Object::cast_to<LastBellPickups>((Object *)game->f_pickups);
    for (int i = 0; i < pickups->f_coins.size(); ++i) {
        Dictionary coin = pickups->f_coins[i];
        if (!bool(coin["active"])) continue;
        Vector2 p = point(coin["position"]);
        if (visible(p, 2)) canvas->draw_circle(p, 2.0, gold);
    }
    for (int i = 0; i < pickups->f_checkpoints.size(); ++i) {
        Dictionary pickup = pickups->f_checkpoints[i];
        if (!bool(pickup["active"])) continue;
        Vector2 p = point(pickup["position"]);
        if (!visible(p, 5)) continue;
        canvas->draw_rect(Rect2(p - Vector2(5, 5), Vector2(10, 10)), ink);
        canvas->draw_rect(Rect2(p - Vector2(3.5, 3.5), Vector2(7, 7)), cyan);
    }
    auto props = Object::cast_to<LastBellArenaProps>((Object *)game->f_props);
    auto bank = Object::cast_to<Node3D>((Object *)props->f_prize_bank);
    if (bank) {
        Vector2 p = point(bank->get_global_position());
        if (visible(p, 6)) { canvas->draw_circle(p, 6.0, ink); canvas->draw_circle(p, 4.5, gold); }
    }
    auto state = Object::cast_to<LastBellMatchState>((Object *)game->f_match_state);
    const double beat = 1.0 + 0.25 * std::sin(Time::get_singleton()->get_ticks_msec() * 0.012);
    for (int i = 0; i < game->f_actors.size(); ++i) {
        auto actor = Object::cast_to<LastBellActor>((Object *)game->f_actors[i]);
        if (actor == watched || actor->f_id < 0 || actor->f_id >= state->f_alive.size() || !bool(state->f_alive[actor->f_id])) continue;
        Vector2 p = point(Object::cast_to<CharacterBody3D>((Object *)actor->f_body)->get_global_position());
        if (!visible(p, 8)) continue;
        if (game->f_it_ids.has(actor->f_id)) {
            canvas->draw_circle(p, 6.0 * beat, ink); canvas->draw_circle(p, 4.5 * beat, red);
        } else {
            canvas->draw_circle(p, 3.4, ink); canvas->draw_circle(p, 2.3, Color(1, 1, 1, 0.9));
        }
    }
    return Variant();
}

namespace {
struct Item { Transform3D transform; Color color; };
struct Group { std::string kind; std::vector<Item> items; };
std::map<const void *, std::map<std::string, Group>> &pending() { static auto *groups = new std::map<const void *, std::map<std::string, Group>>(); return *groups; }
constexpr int SX = 160, SY = 26, SZ = 160, OX = -80, OY = -1, OZ = -80;
constexpr int LEAVES = 8, GRASS = 1, PATH = 15, GRAVEL = 10;
// One MultiMeshInstance3D per kind is enough for the small scatter sets, and a 32 m
// spatial bucket for the dense ones: an arena's ~68k scatter instances then cost ~70
// draw calls instead of one node per kind per 16 m cell (491 measured before).
constexpr double GROUP_CELL = 32.0;
constexpr size_t GROUP_SINGLE_MAX = 1024;

void add(LastBellArenaArt *art, const std::string &kind, Vector3 pos, Vector3 scale, Vector3 rotation, Color color) {
    auto &group = pending()[art][kind];
    group.kind = kind;
    group.items.push_back({Transform3D(Basis::from_euler(rotation).scaled(scale), pos), color});
    art->f_instance_count += 1;
}

// Builds one MultiMeshInstance3D for the selected instance indices of a kind.
void emit_group(LastBellArenaArt *art, const std::string &kind, const std::vector<Item> &items, const std::vector<int> &indices) {
    if (indices.empty()) return;
    Ref<MultiMesh> multimesh; multimesh.instantiate();
    multimesh->set_transform_format(MultiMesh::TRANSFORM_3D);
    multimesh->set_use_colors(true);
    String kind_name = String::utf8(kind.c_str());
    multimesh->set_mesh(art->f__meshes[kind_name]);
    multimesh->set_instance_count(int(indices.size()));
    PackedFloat32Array buffer; buffer.resize(int(indices.size()) * 16);
    float *out = buffer.ptrw();
    for (size_t i = 0; i < indices.size(); ++i) {
        const Transform3D &t = items[indices[i]].transform; const Color &c = items[indices[i]].color;
        float *row = out + i * 16;
        row[0] = t.basis.rows[0].x; row[1] = t.basis.rows[0].y; row[2] = t.basis.rows[0].z; row[3] = t.origin.x;
        row[4] = t.basis.rows[1].x; row[5] = t.basis.rows[1].y; row[6] = t.basis.rows[1].z; row[7] = t.origin.y;
        row[8] = t.basis.rows[2].x; row[9] = t.basis.rows[2].y; row[10] = t.basis.rows[2].z; row[11] = t.origin.z;
        row[12] = c.r; row[13] = c.g; row[14] = c.b; row[15] = c.a;
    }
    multimesh->set_buffer(buffer);
    auto node = memnew(MultiMeshInstance3D);
    node->set_multimesh(multimesh);
    node->set_material_override(art->f__materials[kind_name]);
    node->set_meta("foliage_kind", kind_name);
    bool tree = kind == "leaf" || kind == "trunk";
    node->set_visibility_range_end(tree ? 110 : 70);
    node->set_cast_shadows_setting(tree ? GeometryInstance3D::SHADOW_CASTING_SETTING_ON : GeometryInstance3D::SHADOW_CASTING_SETTING_OFF);
    art->add_child(node);
    art->f_draw_batches += 1;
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
        std::vector<int> all(group.items.size());
        for (size_t i = 0; i < group.items.size(); ++i) all[i] = int(i);
        if (group.items.size() <= GROUP_SINGLE_MAX) {
            emit_group(art, group.kind, group.items, all);
            continue;
        }
        std::map<std::pair<int, int>, std::vector<int>> buckets;
        for (size_t i = 0; i < group.items.size(); ++i) {
            const Vector3 &position = group.items[i].transform.origin;
            buckets[{int(std::floor(position.x / GROUP_CELL)), int(std::floor(position.z / GROUP_CELL))}].push_back(int(i));
        }
        for (auto &bucket : buckets) emit_group(art, group.kind, group.items, bucket.second);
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
