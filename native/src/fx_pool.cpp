#include "generated/gameplay.hpp"
#include <godot_cpp/classes/cpu_particles3d.hpp>
#include <godot_cpp/classes/curve.hpp>
#include <godot_cpp/classes/mesh.hpp>
#include <godot_cpp/classes/time.hpp>
#include <algorithm>

namespace lastbell {
// Typed engine calls keep emitter ownership and parameter updates out of Variant dispatch.
Variant fast_fx_poof(LastBellFx *fx, Variant position_value, Variant color_value, Variant amount_value) {
    if (fx->f_budget <= 0 || !bool(fx->m__visible_from_camera(position_value))) return {};
    const uint64_t now = Time::get_singleton()->get_ticks_msec();
    CPUParticles3D *particle = nullptr;
    for (int i = 0; i < fx->f__poof_pool.size(); ++i) {
        auto candidate = Object::cast_to<CPUParticles3D>((Object *)fx->f__poof_pool[i]);
        if (candidate && now >= uint64_t(int64_t(candidate->get_meta("busy_until", 0)))) {
            particle = candidate;
            break;
        }
    }
    if (!particle) {
        if (fx->f__poof_pool.size() >= (fx->f_budget < 1 ? 8 : 12)) return {};
        particle = memnew(CPUParticles3D);
        particle->set_emitting(false);
        particle->set_one_shot(true);
        particle->set_explosiveness_ratio(1.0);
        particle->set_lifetime(0.45);
        particle->set_mesh(fx->f__impact_mesh);
        particle->set_cast_shadows_setting(GeometryInstance3D::SHADOW_CASTING_SETTING_OFF);
        particle->set_direction(Vector3(0, 1, 0));
        particle->set_spread(180);
        particle->set_param_min(CPUParticles3D::PARAM_INITIAL_LINEAR_VELOCITY, 1.8);
        particle->set_param_max(CPUParticles3D::PARAM_INITIAL_LINEAR_VELOCITY, 4.5);
        particle->set_param_min(CPUParticles3D::PARAM_ANGULAR_VELOCITY, -180);
        particle->set_param_max(CPUParticles3D::PARAM_ANGULAR_VELOCITY, 180);
        particle->set_gravity(Vector3(0, -9, 0));
        Ref<Curve> curve;
        curve.instantiate();
        curve->add_point(Vector2(0, 1));
        curve->add_point(Vector2(1, 0));
        particle->set_param_curve(CPUParticles3D::PARAM_SCALE, curve);
        fx->add_child(particle);
        fx->f__poof_pool.append(particle);
    }
    particle->set_meta("busy_until", int64_t(now + 600));
    particle->set_position(position_value);
    particle->set_color(color_value);
    particle->set_amount(std::clamp(int(double(amount_value) * fx->f_budget), 4, 24));
    particle->restart();
    particle->set_emitting(true);
    return {};
}
}
