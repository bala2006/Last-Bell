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
#include <godot_cpp/classes/cpu_particles3d.hpp>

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

// Mirrors the imported forest path declared in arena_art.gd.
Variant fast_arena_art_build(LastBellArenaArt *art, Variant world_value, Variant info_value) {
    art->set_name("ArenaDetails");
    Variant forest = invoke(script("res://src/world/forest_art.gd"), "build", {world_value});
    if (auto node = Object::cast_to<Node>((Object *)forest)) art->add_child(node);
    return {};
}

// Mirrors blocky_avatar.gd animate(); poses remain independent of simulation.
Variant fast_blocky_avatar_animate(LastBellAvatar *rig, Variant delta_value, Variant speed_value, Variant floor_value, Variant frozen_value) {
    const double delta = delta_value, speed = speed_value;
    const bool on_floor = floor_value, frozen = frozen_value;
    auto node = [](Variant value) { return Object::cast_to<Node3D>((Object *)value); };
    auto root = node(rig->f__root);
    if (auto trail = Object::cast_to<CPUParticles3D>((Object *)rig->f__trail))
        trail->set_emitting(rig->f_trail_enabled && on_floor && speed > 2.0 && rig->is_visible());
    if (auto spinner = node(rig->f__spinner)) {
        Vector3 rotation = spinner->get_rotation();
        rotation.y += delta * (6.0 + speed * 3.0);
        spinner->set_rotation(rotation);
    }
    const double ticks = Time::get_singleton()->get_ticks_msec();
    if (auto wings = node(rig->f__wings)) {
        const double flap = std::sin(ticks * (on_floor ? 0.004 : 0.02)) * (on_floor ? 0.15 : 0.55);
        for (int i = 0; i < wings->get_child_count(); ++i) {
            auto wing = Object::cast_to<Node3D>(wings->get_child(i));
            Vector3 rotation = wing->get_rotation();
            rotation.y = flap * (wing->get_name() == StringName("L") ? 1.0 : -1.0);
            wing->set_rotation(rotation);
        }
    }
    if (on_floor && !rig->f__was_grounded) rig->f__landing = 1.0;
    rig->f__was_grounded = on_floor;
    rig->f__landing = std::max(rig->f__landing - delta * 5.5, 0.0);
    if (!root->is_visible()) return {};
    const double moving = std::clamp(speed / 6.5, 0.0, 1.0);
    if (on_floor && !frozen) rig->f__phase += delta * (5.0 + speed * 1.5);
    const double leg = std::sin(rig->f__phase) * 0.95 * moving;
    double hip_l = leg, hip_r = -leg, arm_l = -leg * 0.85, arm_r = leg * 0.85, arm_out = 0.06;
    rig->f__windup = std::max(rig->f__windup - delta, 0.0);
    if (rig->f__windup > 0.0) arm_r = -1.25;
    if (!on_floor) { hip_l = 0.45; hip_r = -0.25; arm_l = arm_r = -0.6; arm_out = 0.45; }
    if (frozen) { hip_l = hip_r = arm_l = arm_r = 0.0; arm_out = 1.35; }
    if (moving < 0.05 && on_floor && !frozen && rig->f__windup <= 0.0) {
        const double idle = std::sin(ticks * 0.0021 + uint64_t(rig->get_instance_id()) % 7);
        arm_l = idle * 0.05; arm_r = -idle * 0.05;
    }
    rig->f__swing = std::max(rig->f__swing - delta * 4.5, 0.0);
    const double swing = std::sin(rig->f__swing * Math::PI) * 2.1;
    const double k = 1.0 - std::exp(-delta * 14.0);
    auto limb = [&](Variant value, double x, double z, bool snap_x) {
        auto part = node(value);
        Vector3 rotation = part->get_rotation();
        rotation.x = snap_x ? x : Math::lerp(double(rotation.x), x, k);
        rotation.z = Math::lerp(double(rotation.z), z, k);
        part->set_rotation(rotation);
    };
    // Hip Z is not animated; retain it exactly as the declarative rig does.
    limb(rig->f__hip_l, hip_l, node(rig->f__hip_l)->get_rotation().z, false);
    limb(rig->f__hip_r, hip_r, node(rig->f__hip_r)->get_rotation().z, false);
    limb(rig->f__shoulder_l, arm_l, -arm_out, false);
    limb(rig->f__shoulder_r, arm_r + (rig->f__swing > 0.0 ? swing : 0.0), arm_out, rig->f__swing > 0.0);
    auto head = node(rig->f__head);
    Vector3 rotation = head->get_rotation();
    rotation.x = Math::lerp(double(rotation.x), rig->f__tracking_look ? rig->f__look_pitch : (on_floor ? -0.12 * moving : 0.15), k);
    rotation.y = Math::lerp_angle(double(rotation.y), rig->f__tracking_look ? rig->f__look_yaw : 0.0, k);
    head->set_rotation(rotation);
    double bob = on_floor ? std::abs(std::sin(rig->f__phase)) * 0.06 * moving : 0.0;
    if (frozen) bob = std::sin(ticks * 0.06) * 0.01;
    else if (moving < 0.05 && on_floor) bob = std::sin(ticks * 0.0042) * 0.012;
    Vector3 position = root->get_position();
    position.y = bob - std::sin(rig->f__landing * Math::PI) * 0.06;
    root->set_position(position);
    rotation = root->get_rotation();
    rotation.x = Math::lerp(double(rotation.x), on_floor && !frozen ? -0.08 * moving : 0.0, k);
    rotation.z = Math::lerp(double(rotation.z), on_floor && !frozen ? std::sin(rig->f__phase) * 0.035 * moving : 0.0, k);
    root->set_rotation(rotation);
    rig->f__hurt = std::max(rig->f__hurt - delta * 4.0, 0.0);
    const double squash = std::sin(rig->f__hurt * Math::PI) * 0.22 + std::sin(rig->f__landing * Math::PI) * 0.12;
    root->set_scale(Vector3(1.0 + squash, 1.0 - squash, 1.0 + squash));
    return {};
}

}
