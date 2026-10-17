#pragma once
#include <godot_cpp/classes/node3d.hpp>
#include <godot_cpp/classes/animation_tree.hpp>
#include <godot_cpp/classes/skeleton3d.hpp>
#include <godot_cpp/classes/mesh_instance3d.hpp>
#include <godot_cpp/classes/shader_material.hpp>
#include <godot_cpp/classes/texture2d.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/classes/cpu_particles3d.hpp>
#include <vector>

namespace lastbell {
using namespace godot;

// Realistic skinned character (Microsoft Rocketbox mesh + retargeted Quaternius UAL clips).
// Visual only: the CharacterBody3D owns movement, collision and network state. The
// public method set matches the avatar contract used by the simulation, HUD and tests.
class LastBellHuman : public Node3D {
    GDCLASS(LastBellHuman, Node3D);

    Dictionary look;
    String avatar_name;
    double detail_distance = 22.0;
    bool trail_enabled = true;

    Node3D *model = nullptr;
    Skeleton3D *skeleton = nullptr;
    AnimationTree *tree = nullptr;
    std::vector<MeshInstance3D *> meshes;
    MeshInstance3D *bubble = nullptr;
    Node *trail = nullptr;

    int head_bone = -1, neck_bone = -1;
    double speed = 0.0, air = 0.0, height = 1.7;
    bool on_floor = true, frozen = false, was_floor = true;
    bool protected_glow = false, camera_faded = false, tracking = false;
    double ghost = 0.0, windup = 0.0, landing = 0.0, hurt_time = 0.0, swing_time = 0.0;
    double look_yaw = 0.0, look_pitch = 0.0, head_yaw = 0.0, head_pitch = 0.0;
    double anim_accumulator = 0.0;
    int anim_divisor = 1, anim_frame = 0;
    bool shadows = true;

    void build_model();
    void clear_model();
    void apply_transparency();
    void fire(const StringName &shot);
    static Ref<ShaderMaterial> material_for(const String &avatar, const String &role);
    static CPUParticles3D *make_trail(const String &kind, const Array &colors);

protected:
    static void _bind_methods();

public:
    LastBellHuman();
    void _process(double delta) override;

    static PackedStringArray roster();
    static String avatar_for(const Dictionary &look);
    static void clear_cache();

    void build_look(Dictionary new_look, Ref<Texture2D> cloth);
    void apply_look(Dictionary new_look);
    void animate(double delta, double move_speed, bool floor, bool is_frozen);
    void swing();
    void prepare_attack(double duration);
    void hurt();
    void celebrate();
    void set_protected(bool enabled);
    void set_camera_faded(bool enabled);
    void set_ghost(double amount);
    void set_bubble(bool enabled);
    void update_lod(double distance);
    void reset_pose();
    void look_toward(double yaw, double pitch);
    void stop_looking();

    Dictionary get_look() const { return look; }
    void set_look(Dictionary value) { look = value; }
    double get_detail_distance() const { return detail_distance; }
    void set_detail_distance(double value) { detail_distance = value; }
    bool get_trail_enabled() const { return trail_enabled; }
    void set_trail_enabled(bool value) { trail_enabled = value; }
    bool is_camera_faded() const { return camera_faded; }
    String get_avatar_name() const { return avatar_name; }
    double get_height() const { return height; }
    double get_head_pitch() const { return head_pitch; }
    double get_landing() const { return landing; }
    double get_swing() const { return swing_time; }
    double get_hurt() const { return hurt_time; }
    int get_animation_divisor() const { return anim_divisor; }
    TypedArray<MeshInstance3D> get_meshes() const;
    AnimationTree *get_animation_tree() const { return tree; }
    Skeleton3D *get_skeleton() const { return skeleton; }
};
}
