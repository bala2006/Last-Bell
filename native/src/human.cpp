#include "human.hpp"
#include <godot_cpp/classes/animation_library.hpp>
#include <godot_cpp/classes/animation_node_animation.hpp>
#include <godot_cpp/classes/animation_node_blend2.hpp>
#include <godot_cpp/classes/animation_node_blend_space1_d.hpp>
#include <godot_cpp/classes/animation_node_blend_tree.hpp>
#include <godot_cpp/classes/animation_node_one_shot.hpp>
#include <godot_cpp/classes/animation_node_time_scale.hpp>
#include <godot_cpp/classes/animation_node_transition.hpp>
#include <godot_cpp/classes/file_access.hpp>
#include <godot_cpp/classes/json.hpp>
#include <godot_cpp/classes/packed_scene.hpp>
#include <godot_cpp/classes/resource_loader.hpp>
#include <godot_cpp/classes/standard_material3d.hpp>
#include <godot_cpp/classes/gradient.hpp>
#include <godot_cpp/classes/curve.hpp>
#include <godot_cpp/classes/shader.hpp>
#include <godot_cpp/classes/sphere_mesh.hpp>
#include <godot_cpp/classes/array_mesh.hpp>
#include <godot_cpp/classes/cpu_particles3d.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <algorithm>
#include <cmath>
#include <map>

namespace lastbell {
namespace {
const char *ROOT = "res://assets/game/humans/";
const char *BUBBLE_SHADER = R"(shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, blend_add, shadows_disabled;
uniform vec4 tint : source_color = vec4(0.45, 0.75, 1.0, 1.0);
void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.6);
	float bands = 0.5 + 0.5 * sin(TIME * 4.0 + UV.y * 30.0);
	ALBEDO = tint.rgb * (0.03 + rim * (1.2 + bands * 0.4));
})";
// Upper-body bones receive tag and hurt reactions while the legs keep running.
const char *UPPER[] = {"Bip01 Spine1", "Bip01 Spine2", "Bip01 Neck", "Bip01 Head",
    "Bip01 L Clavicle", "Bip01 L UpperArm", "Bip01 L Forearm", "Bip01 L Hand",
    "Bip01 R Clavicle", "Bip01 R UpperArm", "Bip01 R Forearm", "Bip01 R Hand",
    "Bip01 L Finger0", "Bip01 L Finger01", "Bip01 L Finger02", "Bip01 L Finger1", "Bip01 L Finger11", "Bip01 L Finger12",
    "Bip01 L Finger2", "Bip01 L Finger21", "Bip01 L Finger22", "Bip01 L Finger3", "Bip01 L Finger31", "Bip01 L Finger32",
    "Bip01 L Finger4", "Bip01 L Finger41", "Bip01 L Finger42",
    "Bip01 R Finger0", "Bip01 R Finger01", "Bip01 R Finger02", "Bip01 R Finger1", "Bip01 R Finger11", "Bip01 R Finger12",
    "Bip01 R Finger2", "Bip01 R Finger21", "Bip01 R Finger22", "Bip01 R Finger3", "Bip01 R Finger31", "Bip01 R Finger32",
    "Bip01 R Finger4", "Bip01 R Finger41", "Bip01 R Finger42"};

struct Cache {
    PackedStringArray roster;
    Ref<AnimationNodeBlendTree> tree;
    Ref<Shader> opaque, cutout, bubble_shader;
    Ref<ShaderMaterial> bubble;
    std::map<String, Ref<ShaderMaterial>> materials;
    void clear() { roster.clear(); tree.unref(); opaque.unref(); cutout.unref(); bubble_shader.unref(); bubble.unref(); materials.clear(); }
};
Cache &cache() { static Cache value; return value; }

Ref<AnimationNodeAnimation> clip(const char *name) {
    Ref<AnimationNodeAnimation> node; node.instantiate();
    node->set_animation(name);
    return node;
}

Ref<AnimationNodeOneShot> shot(double fade_in, double fade_out, bool upper) {
    Ref<AnimationNodeOneShot> node; node.instantiate();
    node->set_fadein_time(fade_in);
    node->set_fadeout_time(fade_out);
    node->set_mix_mode(AnimationNodeOneShot::MIX_MODE_BLEND);
    if (upper) {
        node->set_filter_enabled(true);
        for (const char *bone : UPPER) node->set_filter_path(NodePath(String("Skeleton3D:") + bone), true);
    }
    return node;
}

// One shared graph for every character; per-character state lives in tree parameters.
Ref<AnimationNodeBlendTree> shared_tree() {
    Cache &c = cache();
    if (c.tree.is_valid()) return c.tree;
    Ref<AnimationNodeBlendTree> root; root.instantiate();
    Ref<AnimationNodeBlendSpace1D> loco; loco.instantiate();
    loco->set_min_space(0.0); loco->set_max_space(9.0);
    loco->add_blend_point(clip("idle"), 0.0, -1, "idle");
    loco->add_blend_point(clip("walk"), 1.7, -1, "walk");
    loco->add_blend_point(clip("jog"), 4.4, -1, "jog");
    loco->add_blend_point(clip("sprint"), 7.6, -1, "sprint");
    loco->set_use_sync(true);
    root->add_node("loco", loco, Vector2(0, 0));
    root->add_node("fall", clip("fall"), Vector2(0, 200));
    Ref<AnimationNodeBlend2> airblend; airblend.instantiate();
    root->add_node("airblend", airblend, Vector2(250, 0));
    root->add_node("land", shot(0.04, 0.22, false), Vector2(500, 0));
    root->add_node("land_clip", clip("land"), Vector2(250, 200));
    root->add_node("tag", shot(0.04, 0.16, true), Vector2(750, 0));
    root->add_node("tag_clip", clip("tag"), Vector2(500, 200));
    root->add_node("hurt", shot(0.03, 0.2, true), Vector2(1000, 0));
    root->add_node("hurt_clip", clip("hurt"), Vector2(750, 200));
    Ref<AnimationNodeTransition> mode; mode.instantiate();
    mode->set_input_count(3);
    mode->set_input_name(0, "play"); mode->set_input_name(1, "dance"); mode->set_input_name(2, "death");
    mode->set_xfade_time(0.25);
    root->add_node("mode", mode, Vector2(1250, 0));
    root->add_node("dance_clip", clip("dance"), Vector2(1000, 200));
    root->add_node("death_clip", clip("death"), Vector2(1000, 400));
    Ref<AnimationNodeTimeScale> time; time.instantiate();
    root->add_node("time", time, Vector2(1500, 0));
    root->connect_node("airblend", 0, "loco");
    root->connect_node("airblend", 1, "fall");
    root->connect_node("land", 0, "airblend");
    root->connect_node("land", 1, "land_clip");
    root->connect_node("tag", 0, "land");
    root->connect_node("tag", 1, "tag_clip");
    root->connect_node("hurt", 0, "tag");
    root->connect_node("hurt", 1, "hurt_clip");
    root->connect_node("mode", 0, "hurt");
    root->connect_node("mode", 1, "dance_clip");
    root->connect_node("mode", 2, "death_clip");
    root->connect_node("time", 0, "mode");
    root->connect_node("output", 0, "time");
    c.tree = root;
    return root;
}

Ref<Texture2D> texture(const String &path) {
    if (!ResourceLoader::get_singleton()->exists(path)) return Ref<Texture2D>();
    return ResourceLoader::get_singleton()->load(path);
}
}

CPUParticles3D *LastBellHuman::make_trail(const String &kind, const Array &colors) {
    if (kind.is_empty() || colors.is_empty()) return nullptr;
    auto particles = memnew(CPUParticles3D);
    particles->set_name("Trail");
    particles->set_amount(kind == "rainbow" ? 28 : 18);
    particles->set_lifetime(kind == "rainbow" ? 0.9 : 0.7);
    particles->set_emitting(false);
    particles->set_use_local_coordinates(false);
    particles->set_position(Vector3(0, 0.08, 0.12));
    particles->set_emission_shape(CPUParticles3D::EMISSION_SHAPE_BOX);
    particles->set_emission_box_extents(Vector3(0.16, 0.03, 0.08));
    particles->set_direction(Vector3(0, 1, 0));
    particles->set_spread(35.0);
    particles->set_param_min(CPUParticles3D::PARAM_INITIAL_LINEAR_VELOCITY, kind == "rainbow" ? 0.05 : 0.35);
    particles->set_param_max(CPUParticles3D::PARAM_INITIAL_LINEAR_VELOCITY, kind == "rainbow" ? 0.2 : 1.1);
    Vector3 gravity(0, -1.5, 0);
    if (kind == "bubbles") gravity = Vector3(0, 0.8, 0);
    else if (kind == "leaves") gravity = Vector3(0, -2.5, 0);
    else if (kind == "fire" || kind == "sparkle") gravity = Vector3(0, 1.4, 0);
    else if (kind == "rainbow") gravity = Vector3();
    particles->set_gravity(gravity);
    if (kind == "leaves") {
        particles->set_param_min(CPUParticles3D::PARAM_ANGULAR_VELOCITY, -200.0);
        particles->set_param_max(CPUParticles3D::PARAM_ANGULAR_VELOCITY, 200.0);
    }
    Ref<StandardMaterial3D> material; material.instantiate();
    material->set_flag(BaseMaterial3D::FLAG_ALBEDO_FROM_VERTEX_COLOR, true);
    material->set_shading_mode(BaseMaterial3D::SHADING_MODE_UNSHADED);
    material->set_transparency(BaseMaterial3D::TRANSPARENCY_ALPHA);
    material->set_billboard_mode(BaseMaterial3D::BILLBOARD_PARTICLES);
    if (kind == "fire" || kind == "sparkle") material->set_blend_mode(BaseMaterial3D::BLEND_MODE_ADD);
    Ref<SphereMesh> mesh; mesh.instantiate();
    mesh->set_radius(kind == "leaves" ? 0.05 : 0.06);
    mesh->set_height(kind == "leaves" ? 0.03 : 0.12);
    mesh->set_radial_segments(8); mesh->set_rings(4);
    mesh->set_material(material);
    particles->set_mesh(mesh);
    Ref<Gradient> start; start.instantiate();
    PackedColorArray ramp;
    for (int i = 0; i < colors.size(); ++i) ramp.push_back(Color::html(String(colors[i])));
    if (ramp.size() == 1) ramp.push_back(ramp[0]);
    PackedFloat32Array offsets;
    for (int i = 0; i < ramp.size(); ++i) offsets.push_back(float(i) / float(ramp.size() - 1));
    start->set_colors(ramp);
    start->set_offsets(offsets);
    particles->set_color_initial_ramp(start);
    Ref<Gradient> fade; fade.instantiate();
    fade->set_colors(PackedColorArray({Color(1, 1, 1, 0.9), Color(1, 1, 1, 0)}));
    fade->set_offsets(PackedFloat32Array({0.0f, 1.0f}));
    particles->set_color_ramp(fade);
    Ref<Curve> size; size.instantiate();
    size->add_point(Vector2(0, 1));
    size->add_point(Vector2(1, 0.25));
    particles->set_param_curve(CPUParticles3D::PARAM_SCALE, size);
    return particles;
}

void LastBellHuman::_bind_methods() {
    ClassDB::bind_static_method("LastBellHuman", D_METHOD("roster"), &LastBellHuman::roster);
    ClassDB::bind_static_method("LastBellHuman", D_METHOD("avatar_for", "look"), &LastBellHuman::avatar_for);
    ClassDB::bind_static_method("LastBellHuman", D_METHOD("clear_cache"), &LastBellHuman::clear_cache);
    ClassDB::bind_method(D_METHOD("build_look", "look", "cloth"), &LastBellHuman::build_look);
    ClassDB::bind_method(D_METHOD("apply_look", "look"), &LastBellHuman::apply_look);
    ClassDB::bind_method(D_METHOD("animate", "delta", "speed", "on_floor", "frozen"), &LastBellHuman::animate);
    ClassDB::bind_method(D_METHOD("swing"), &LastBellHuman::swing);
    ClassDB::bind_method(D_METHOD("prepare_attack", "duration"), &LastBellHuman::prepare_attack);
    ClassDB::bind_method(D_METHOD("hurt"), &LastBellHuman::hurt);
    ClassDB::bind_method(D_METHOD("celebrate"), &LastBellHuman::celebrate);
    ClassDB::bind_method(D_METHOD("set_protected", "enabled"), &LastBellHuman::set_protected);
    ClassDB::bind_method(D_METHOD("set_camera_faded", "enabled"), &LastBellHuman::set_camera_faded);
    ClassDB::bind_method(D_METHOD("set_ghost", "amount"), &LastBellHuman::set_ghost);
    ClassDB::bind_method(D_METHOD("set_bubble", "enabled"), &LastBellHuman::set_bubble);
    ClassDB::bind_method(D_METHOD("update_lod", "distance"), &LastBellHuman::update_lod);
    ClassDB::bind_method(D_METHOD("reset_pose"), &LastBellHuman::reset_pose);
    ClassDB::bind_method(D_METHOD("look_toward", "yaw", "pitch"), &LastBellHuman::look_toward);
    ClassDB::bind_method(D_METHOD("stop_looking"), &LastBellHuman::stop_looking);
    ClassDB::bind_method(D_METHOD("is_camera_faded"), &LastBellHuman::is_camera_faded);
    ClassDB::bind_method(D_METHOD("get_avatar_name"), &LastBellHuman::get_avatar_name);
    ClassDB::bind_method(D_METHOD("get_height"), &LastBellHuman::get_height);
    ClassDB::bind_method(D_METHOD("get_head_pitch"), &LastBellHuman::get_head_pitch);
    ClassDB::bind_method(D_METHOD("get_landing"), &LastBellHuman::get_landing);
    ClassDB::bind_method(D_METHOD("get_swing"), &LastBellHuman::get_swing);
    ClassDB::bind_method(D_METHOD("get_hurt"), &LastBellHuman::get_hurt);
    ClassDB::bind_method(D_METHOD("get_animation_divisor"), &LastBellHuman::get_animation_divisor);
    ClassDB::bind_method(D_METHOD("get_meshes"), &LastBellHuman::get_meshes);
    ClassDB::bind_method(D_METHOD("get_animation_tree"), &LastBellHuman::get_animation_tree);
    ClassDB::bind_method(D_METHOD("get_skeleton"), &LastBellHuman::get_skeleton);
    ClassDB::bind_method(D_METHOD("get_look"), &LastBellHuman::get_look);
    ClassDB::bind_method(D_METHOD("set_look", "value"), &LastBellHuman::set_look);
    ClassDB::bind_method(D_METHOD("get_detail_distance"), &LastBellHuman::get_detail_distance);
    ClassDB::bind_method(D_METHOD("set_detail_distance", "value"), &LastBellHuman::set_detail_distance);
    ClassDB::bind_method(D_METHOD("get_trail_enabled"), &LastBellHuman::get_trail_enabled);
    ClassDB::bind_method(D_METHOD("set_trail_enabled", "value"), &LastBellHuman::set_trail_enabled);
    ADD_PROPERTY(PropertyInfo(Variant::DICTIONARY, "look"), "set_look", "get_look");
    ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "detail_distance"), "set_detail_distance", "get_detail_distance");
    ADD_PROPERTY(PropertyInfo(Variant::BOOL, "trail_enabled"), "set_trail_enabled", "get_trail_enabled");
}

LastBellHuman::LastBellHuman() { set_process(true); }

PackedStringArray LastBellHuman::roster() {
    Cache &c = cache();
    if (c.roster.is_empty()) {
        Variant parsed = JSON::parse_string(FileAccess::get_file_as_string(String(ROOT) + String("roster.json")));
        Array entries = parsed;
        for (int i = 0; i < entries.size(); ++i) c.roster.push_back(Dictionary(entries[i])["name"]);
    }
    return c.roster;
}

String LastBellHuman::avatar_for(const Dictionary &look) {
    PackedStringArray names = roster();
    if (names.is_empty()) return String();
    String wanted = look.get("avatar", "");
    if (names.has(wanted)) return wanted;
    // Older looks without an avatar id map deterministically onto the default roster.
    const int64_t key = String(String(look.get("shirt", "")) + String(look.get("hair", ""))).hash();
    return names[int(((key % 16) + 16) % 16) % names.size()];
}

void LastBellHuman::clear_cache() { cache().clear(); }

Ref<ShaderMaterial> LastBellHuman::material_for(const String &avatar, const String &role) {
    Cache &c = cache();
    const String key = avatar + String("/") + role;
    auto found = c.materials.find(key);
    if (found != c.materials.end()) return found->second;
    if (c.opaque.is_null()) c.opaque = ResourceLoader::get_singleton()->load("res://assets/shaders/human.gdshader");
    if (c.cutout.is_null()) c.cutout = ResourceLoader::get_singleton()->load("res://assets/shaders/human_cutout.gdshader");
    Ref<ShaderMaterial> material; material.instantiate();
    const String folder = String(ROOT) + avatar + String("/");
    if (role == "opacity") {
        material->set_shader(c.cutout);
        material->set_shader_parameter("albedo_tex", texture(folder + String("opacity.png")));
    } else {
        material->set_shader(c.opaque);
        material->set_shader_parameter("albedo_tex", texture(folder + role + String("_color.jpg")));
        material->set_shader_parameter("normal_tex", texture(folder + role + String("_normal.png")));
        material->set_shader_parameter("spec_tex", texture(folder + role + String("_spec.jpg")));
        material->set_shader_parameter("skin", role == "head" ? 1.0 : 0.0);
    }
    c.materials[key] = material;
    return material;
}

void LastBellHuman::clear_model() {
    meshes.clear();
    skeleton = nullptr;
    tree = nullptr;
    trail = nullptr;
    if (model) { remove_child(model); model->queue_free(); model = nullptr; }
}

void LastBellHuman::build_model() {
    avatar_name = avatar_for(look);
    Ref<PackedScene> scene = ResourceLoader::get_singleton()->load(String(ROOT) + avatar_name + String("/human.scn"));
    if (scene.is_null()) return;
    model = Object::cast_to<Node3D>(scene->instantiate());
    model->set_name("Human");
    model->set_rotation(Vector3(0, Math::PI, 0)); // Rocketbox faces +Z; actors face -Z.
    add_child(model);
    height = double(model->get_meta("height", 1.7));
    skeleton = Object::cast_to<Skeleton3D>(model->get_node_or_null("Skeleton3D"));
    if (!skeleton) return;
    head_bone = skeleton->find_bone("Bip01 Head");
    neck_bone = skeleton->find_bone("Bip01 Neck");
    for (int i = 0; i < skeleton->get_child_count(); ++i) {
        auto mesh = Object::cast_to<MeshInstance3D>(skeleton->get_child(i));
        if (!mesh || mesh->get_mesh().is_null()) continue;
        Ref<Mesh> source = mesh->get_mesh();
        Ref<ArrayMesh> array = source;
        for (int s = 0; s < source->get_surface_count(); ++s) {
            const String role = array.is_valid() ? array->surface_get_name(s) : String("body");
            mesh->set_surface_override_material(s, material_for(avatar_name, role.is_empty() ? String("body") : role));
        }
        mesh->set_cast_shadows_setting(GeometryInstance3D::SHADOW_CASTING_SETTING_ON);
        meshes.push_back(mesh);
    }
    tree = memnew(AnimationTree);
    tree->set_name("Motion");
    Ref<AnimationLibrary> library = ResourceLoader::get_singleton()->load(String(ROOT) + avatar_name + String("/anims.res"));
    if (library.is_valid()) tree->add_animation_library("", library);
    tree->set_tree_root(shared_tree());
    model->add_child(tree);
    tree->set_root_node(NodePath(".."));
    tree->set_callback_mode_process(AnimationMixer::ANIMATION_CALLBACK_MODE_PROCESS_MANUAL);
    tree->set_active(true);
    tree->set("parameters/time/scale", 1.0);
    tree->set("parameters/mode/transition_request", "play");
    tree->advance(0.0);
    // Trail cosmetics: soft additive motes kicked up behind the feet.
    trail = make_trail(look.get("trail", ""), look.get("trail_colors", Array()));
    if (trail) add_child(trail);
    apply_transparency();
    if (protected_glow) { protected_glow = false; set_protected(true); }
}

void LastBellHuman::build_look(Dictionary new_look, Ref<Texture2D>) {
    look = new_look.duplicate();
    clear_model();
    build_model();
}

void LastBellHuman::apply_look(Dictionary new_look) {
    if (bubble) bubble->set_visible(false);
    build_look(new_look, Ref<Texture2D>());
}

TypedArray<MeshInstance3D> LastBellHuman::get_meshes() const {
    TypedArray<MeshInstance3D> result;
    for (auto mesh : meshes) result.push_back(mesh);
    return result;
}

void LastBellHuman::fire(const StringName &name) {
    if (tree) tree->set(String("parameters/") + String(name) + String("/request"), int(AnimationNodeOneShot::ONE_SHOT_REQUEST_FIRE));
}

void LastBellHuman::animate(double delta, double move_speed, bool floor, bool is_frozen) {
    speed = move_speed;
    frozen = is_frozen;
    if (floor && !was_floor && air > 0.35 && speed < 2.5) { landing = 1.0; fire("land"); }
    was_floor = floor;
    on_floor = floor;
    air = floor ? 0.0 : air + delta;
    landing = std::max(0.0, landing - delta * 5.5);
    windup = std::max(0.0, windup - delta);
    swing_time = std::max(0.0, swing_time - delta * 4.5);
    hurt_time = std::max(0.0, hurt_time - delta * 4.0);
    if (auto particles = Object::cast_to<CPUParticles3D>(trail))
        particles->set_emitting(trail_enabled && floor && move_speed > 2.0 && is_visible_in_tree());
}

void LastBellHuman::_process(double delta) {
    if (!tree || !skeleton || !is_visible_in_tree()) return;
    anim_accumulator += delta;
    if (++anim_frame % std::max(1, anim_divisor) != 0) return;
    const double step = anim_accumulator;
    anim_accumulator = 0.0;
    const double k = 1.0 - std::exp(-step * 12.0);
    double blend = double(tree->get("parameters/loco/blend_position"));
    blend += (std::clamp(speed, 0.0, 9.0) - blend) * k;
    tree->set("parameters/loco/blend_position", blend);
    double airborne = double(tree->get("parameters/airblend/blend_amount"));
    airborne += ((!on_floor && air > 0.12 ? 1.0 : 0.0) - airborne) * (1.0 - std::exp(-step * 9.0));
    tree->set("parameters/airblend/blend_amount", airborne);
    tree->set("parameters/time/scale", frozen ? 0.0 : 1.0);
    tree->advance(step);
    // Head follows the camera or target on top of the clip.
    const double target_yaw = tracking ? look_yaw : 0.0;
    const double target_pitch = tracking ? look_pitch : 0.0;
    head_yaw += (target_yaw - head_yaw) * (1.0 - std::exp(-step * 10.0));
    head_pitch += (target_pitch - head_pitch) * (1.0 - std::exp(-step * 10.0));
    if (head_bone >= 0 && neck_bone >= 0 && (std::abs(head_yaw) > 0.001 || std::abs(head_pitch) > 0.001)) {
        for (int bone : {neck_bone, head_bone}) {
            const int parent = skeleton->get_bone_parent(bone);
            const Basis parent_global = skeleton->get_bone_global_pose(parent).basis.orthonormalized();
            const Basis global = skeleton->get_bone_global_pose(bone).basis.orthonormalized();
            const Basis turn = Basis(Vector3(0, 1, 0), head_yaw * 0.5) * Basis(Vector3(1, 0, 0), -head_pitch * 0.5);
            skeleton->set_bone_pose_rotation(bone, (parent_global.inverse() * (turn * global)).get_rotation_quaternion());
        }
    }
}

void LastBellHuman::swing() { swing_time = 1.0; windup = 0.0; fire("tag"); }
void LastBellHuman::prepare_attack(double duration) { windup = duration; }
void LastBellHuman::hurt() { hurt_time = 1.0; fire("hurt"); }
void LastBellHuman::celebrate() { if (tree) tree->set("parameters/mode/transition_request", "dance"); }

void LastBellHuman::set_protected(bool enabled) {
    if (protected_glow == enabled) return;
    protected_glow = enabled;
    for (auto mesh : meshes) mesh->set_instance_shader_parameter("protection_glow", enabled ? 1.0 : 0.0);
}

void LastBellHuman::apply_transparency() {
    const double value = std::max(camera_faded ? 0.8 : 0.0, ghost);
    for (auto mesh : meshes) mesh->set_transparency(value);
}

void LastBellHuman::set_camera_faded(bool enabled) {
    if (camera_faded == enabled) return;
    camera_faded = enabled;
    apply_transparency();
}

void LastBellHuman::set_ghost(double amount) {
    if (std::abs(ghost - amount) < 0.0001) return;
    ghost = amount;
    apply_transparency();
}

void LastBellHuman::set_bubble(bool enabled) {
    Cache &c = cache();
    if (enabled && !bubble) {
        if (c.bubble.is_null()) {
            c.bubble_shader.instantiate();
            c.bubble_shader->set_code(BUBBLE_SHADER);
            c.bubble.instantiate();
            c.bubble->set_shader(c.bubble_shader);
        }
        bubble = memnew(MeshInstance3D);
        Ref<SphereMesh> sphere; sphere.instantiate();
        sphere->set_radius(0.75); sphere->set_height(2.1);
        bubble->set_mesh(sphere);
        bubble->set_position(Vector3(0, 0.95, 0));
        bubble->set_material_override(c.bubble);
        bubble->set_cast_shadows_setting(GeometryInstance3D::SHADOW_CASTING_SETTING_OFF);
        add_child(bubble);
    }
    if (bubble) bubble->set_visible(enabled);
}

void LastBellHuman::update_lod(double distance) {
    // Nearby characters animate every frame; distant crowds update at reduced rates.
    anim_divisor = distance < 16.0 ? 1 : (distance < 36.0 ? 2 : (distance < 70.0 ? 3 : 6));
    const bool cast = distance < 40.0;
    if (cast != shadows) {
        shadows = cast;
        for (auto mesh : meshes) mesh->set_cast_shadows_setting(cast ? GeometryInstance3D::SHADOW_CASTING_SETTING_ON : GeometryInstance3D::SHADOW_CASTING_SETTING_OFF);
    }
}

void LastBellHuman::reset_pose() {
    swing_time = windup = hurt_time = landing = air = 0.0;
    was_floor = on_floor = true;
    tracking = false;
    head_yaw = head_pitch = 0.0;
    set_ghost(0.0);
    set_bubble(false);
    if (tree) {
        tree->set("parameters/mode/transition_request", "play");
        tree->set("parameters/loco/blend_position", 0.0);
        tree->set("parameters/airblend/blend_amount", 0.0);
        for (const char *name : {"land", "tag", "hurt"}) tree->set(String("parameters/") + name + String("/request"), int(AnimationNodeOneShot::ONE_SHOT_REQUEST_ABORT));
        tree->advance(0.0);
    }
}

void LastBellHuman::look_toward(double yaw, double pitch) {
    tracking = true;
    double relative = std::fmod(yaw - get_rotation().y + Math::PI * 3.0, Math::PI * 2.0) - Math::PI;
    look_yaw = std::clamp(relative, -Math::PI * 0.5, Math::PI * 0.5);
    look_pitch = std::clamp(pitch, -0.65, 0.8);
}

void LastBellHuman::stop_looking() { tracking = false; }
}
